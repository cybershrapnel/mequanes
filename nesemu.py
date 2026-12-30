#!/usr/bin/env python3
"""nesemu.py — self-contained 6502 + NES PPU emulator for rendering iNES ROMs to PNG.

No external dependencies (PNG written via zlib/struct).
Usage: python nesemu.py <rom.nes> [num_frames] [outdir]

Renders at every vblank start (the frame that was just on screen).
Palette = FCEUX default NTSC palette parsed from emulator/src/palettes/palettes.h.
"""
import sys, os, re, zlib, struct

HERE = os.path.dirname(os.path.abspath(__file__))

# ---------------------------------------------------------------- palette ----
def p64(x):
    return ((x << 2) | ((x >> 4) & 3)) & 0xFF

def load_palette():
    """Return list of 64 (r,g,b) from FCEUX default NTSC palette (first 64 of palette[512])."""
    path = os.path.join(HERE, "emulator", "src", "palettes", "palettes.h")
    try:
        txt = open(path, "r", errors="ignore").read()
    except OSError:
        txt = ""
    i = txt.find("pal palette[512]")
    if i < 0:
        raise RuntimeError("palette table not found in palettes.h")
    seg = txt[i:i + 20000]
    vals = re.findall(r"P64\(\s*(0x[0-9A-Fa-f]+|\d+)\s*\)", seg)
    out = []
    for k in range(0, min(192, len(vals)), 3):
        r, g, b = (int(v, 0) for v in vals[k:k + 3])
        out.append((p64(r), p64(g), p64(b)))
        if len(out) == 64:
            break
    if len(out) != 64:
        raise RuntimeError("only parsed %d palette entries" % len(out))
    return out

# ---------------------------------------------------------------- PNG --------
def write_png(path, w, h, rgb):
    def chunk(typ, data):
        c = struct.pack(">I", len(data)) + typ + data
        return c + struct.pack(">I", zlib.crc32(typ + data) & 0xFFFFFFFF)
    raw = b"".join(b"\x00" + bytes(rgb[y * w * 3:(y + 1) * w * 3]) for y in range(h))
    png = (b"\x89PNG\r\n\x1a\n"
           + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(raw, 9))
           + chunk(b"IEND", b""))
    with open(path, "wb") as f:
        f.write(png)

# ---------------------------------------------------------------- iNES -------
def parse_ines(path):
    d = open(path, "rb").read()
    if d[:4] != b"NES\x1a":
        raise RuntimeError("not an iNES file")
    prg_banks, chr_banks = d[4], d[5]
    f6 = d[6]
    mirror = "horizontal" if (f6 & 1) else ("vertical" if (f6 & 2) else "single")
    prg = bytearray(d[16:16 + prg_banks * 16384])
    off = 16 + prg_banks * 16384
    if d[6] & 4:  # trainer
        off += 512
    chr_rom = bytearray(d[off:off + chr_banks * 8192])
    chr_rom += bytearray(8192 - len(chr_rom))
    if len(prg) == 16384:  # map 16K PRG to both halves
        prg = prg + prg
    return bytes(prg), bytes(chr_rom), mirror

# ---------------------------------------------------------------- 6502 -------
F_C, F_Z, F_I, F_D, F_B, F_U, F_V, F_N = 1, 2, 4, 8, 0x10, 0x20, 0x40, 0x80

class CPU:
    def __init__(self, bus):
        self.bus = bus
        self.a = self.x = self.y = 0
        self.sp = 0xFD
        self.pc = 0
        self.flags = F_U | F_I
        self.nmi_pending = False
        self.irq_pending = False
        self.steps = 0
        self.bad_ops = set()

    # -- memory helpers (PRG RAM only for stack; use bus for everything) --
    def rd(self, a):  return self.bus.read(a & 0xFFFF)
    def rd16(self, a): return self.rd(a) | (self.rd((a + 1) & 0xFFFF) << 8)
    def wr(self, a, v): self.bus.write(a & 0xFFFF, v & 0xFF)
    def push8(self, v):
        self.wr(0x0100 | self.sp, v); self.sp = (self.sp - 1) & 0xFF
    def pull8(self):
        self.sp = (self.sp + 1) & 0xFF; return self.rd(0x0100 | self.sp)
    def push16(self, v):
        self.push8(v >> 8); self.push8(v & 0xFF)
    def pull16(self):
        return self.pull8() | (self.pull8() << 8)

    def reset(self):
        self.pc = self.rd16(0xFFFC)

    def set_zn(self, v):
        v &= 0xFF
        f = self.flags & ~(F_Z | F_N)
        if v == 0: f |= F_Z
        if v & 0x80: f |= F_N
        self.flags = f

    def interrupt(self, vector, maskable):
        if maskable and (self.flags & F_I):
            return
        self.push16(self.pc)
        f = (self.flags | F_U) & ~F_B
        if maskable: f |= F_I
        self.push8(f)
        self.pc = self.rd16(vector)

    # -- ALU --
    def adc(self, v):
        c = self.flags & F_C
        s = self.a + v + c
        ov = (~(self.a ^ v) & (self.a ^ s)) & 0x80
        self.a = s & 0xFF
        f = self.flags & ~(F_C | F_V | F_Z | F_N)
        if s > 0xFF: f |= F_C
        if ov: f |= F_V
        self.flags = f
        self.set_zn(self.a)

    def cmp(self, reg, v):
        s = (reg - v) & 0xFF
        f = self.flags & ~(F_C | F_Z | F_N)
        if reg >= v: f |= F_C
        self.flags = f
        self.set_zn(s)

    def bit(self, v):
        f = self.flags & ~(F_Z | F_V | F_N)
        if (self.a & v) == 0: f |= F_Z
        if v & 0x40: f |= F_V
        if v & 0x80: f |= F_N
        self.flags = f

    def shift(self, v, op):
        """op: 'asl','lsr','rol','ror' on memory value; returns new value."""
        cin = self.flags & F_C
        if op == "asl":
            c_out = (v >> 7) & 1; s = (v << 1) & 0xFF
        elif op == "lsr":
            c_out = v & 1; s = v >> 1
        elif op == "rol":
            c_out = (v >> 7) & 1; s = ((v << 1) | cin) & 0xFF
        else:  # ror
            c_out = v & 1; s = ((v >> 1) | (cin << 7)) & 0xFF
        f = self.flags & ~(F_C | F_Z | F_N)
        if c_out: f |= F_C
        self.flags = f
        self.set_zn(s)
        return s

    # -- main step: returns cycle cost --
    def step(self):
        if self.nmi_pending:
            self.nmi_pending = False
            self.interrupt(0xFFFA, False)
            self.steps += 1
            return 7

        op = self.rd(self.pc); self.pc = (self.pc + 1) & 0xFFFF
        self.steps += 1
        m, a = OPS[op] if op in OPS else ("nop", None)
        if op not in OPS and op not in self.bad_ops:
            self.bad_ops.add(op)
            sys.stderr.write("warn: unimplemented opcode $%02X at $%04X\n" % (op, self.pc - 1))

        cost = 2
        addr = 0; val = 0; rel = 0
        if m == "imp":
            pass
        elif m == "acc":
            pass
        elif m == "imm":
            val = self.rd(self.pc); self.pc = (self.pc + 1) & 0xFFFF
        elif m == "zp":
            addr = self.rd(self.pc); self.pc = (self.pc + 1) & 0xFFFF; cost = 3
        elif m == "zpx":
            addr = (self.rd(self.pc) + self.x) & 0xFF; self.pc = (self.pc + 1) & 0xFFFF; cost = 4
        elif m == "zpy":
            addr = (self.rd(self.pc) + self.y) & 0xFF; self.pc = (self.pc + 1) & 0xFFFF; cost = 4
        elif m == "abs":
            addr = self.rd16(self.pc); self.pc = (self.pc + 2) & 0xFFFF; cost = 4
        elif m == "abx":
            base = self.rd16(self.pc); self.pc = (self.pc + 2) & 0xFFFF
            addr = (base + self.x) & 0xFFFF; cost = 4
            if (addr & 0xFF00) != (base & 0xFF00): cost += 1
        elif m == "aby":
            base = self.rd16(self.pc); self.pc = (self.pc + 2) & 0xFFFF
            addr = (base + self.y) & 0xFFFF; cost = 4
            if (addr & 0xFF00) != (base & 0xFF00): cost += 1
        elif m == "ind":  # JMP (abs) with page-boundary bug
            aa = self.rd16(self.pc); self.pc = (self.pc + 2) & 0xFFFF
            lo = self.rd(aa)
            hi = self.rd((aa & 0xFF00) | ((aa + 1) & 0xFF))
            addr = (hi << 8) | lo; cost = 5
        elif m == "izx":
            p = self.rd(self.pc); self.pc = (self.pc + 1) & 0xFFFF
            addr = self.rd16((p + self.x) & 0xFF); cost = 6
        elif m == "izy":
            p = self.rd(self.pc); self.pc = (self.pc + 1) & 0xFFFF
            base = self.rd16(p)
            addr = (base + self.y) & 0xFFFF; cost = 5
            if (addr & 0xFF00) != (base & 0xFF00): cost += 1
        elif m == "rel":
            rel = self.rd(self.pc); self.pc = (self.pc + 1) & 0xFFFF
            if rel & 0x80: rel -= 256

        # ---- execute ----
        if m == "imp" or m == "acc" or m == "imm":
            pass  # handled below by mnemonic
        if m == "rel":
            taken = False
            if self.cond(mn_of(op)):
                taken = True; cost += 1
                np = (self.pc + rel) & 0xFFFF
                if (np & 0xFF00) != (self.pc & 0xFF00): cost += 1
                self.pc = np
            return cost

        if mn == "lda" or mn == "ldx" or mn == "ldy":
            v = val if m == "imm" else self.rd(addr)
            if mn == "lda": self.a = v
            elif mn == "ldx": self.x = v
            else: self.y = v
            self.set_zn(v)
        elif mn == "sta": self.wr(addr, self.a)
        elif mn == "stx": self.wr(addr, self.x)
        elif mn == "sty": self.wr(addr, self.y)
        elif mn == "tax": self.x = self.a; self.set_zn(self.x)
        elif mn == "tay": self.y = self.a; self.set_zn(self.y)
        elif mn == "txa": self.a = self.x; self.set_zn(self.a)
        elif mn == "tya": self.a = self.y; self.set_zn(self.a)
        elif mn == "tsx": self.x = self.sp; self.set_zn(self.x)
        elif mn == "txs": self.sp = self.x
        elif mn == "inx": self.x = (self.x + 1) & 0xFF; self.set_zn(self.x)
        elif mn == "dex": self.x = (self.x - 1) & 0xFF; self.set_zn(self.x)
        elif mn == "iny": self.y = (self.y + 1) & 0xFF; self.set_zn(self.y)
        elif mn == "dey": self.y = (self.y - 1) & 0xFF; self.set_zn(self.y)
        elif mn == "and":
            v = val if m == "imm" else self.rd(addr); self.a &= v; self.set_zn(self.a)
        elif mn == "ora":
            v = val if m == "imm" else self.rd(addr); self.a |= v; self.set_zn(self.a)
        elif mn == "eor":
            v = val if m == "imm" else self.rd(addr); self.a ^= v; self.set_zn(self.a)
        elif mn == "adc":
            self.adc(val if m == "imm" else self.rd(addr))
        elif mn == "sbc":
            self.adc((val if m == "imm" else self.rd(addr)) ^ 0xFF)
        elif mn == "cmp": self.cmp(self.a, val if m == "imm" else self.rd(addr))
        elif mn == "cpx": self.cmp(self.x, val if m == "imm" else self.rd(addr))
        elif mn == "cpy": self.cmp(self.y, val if m == "imm" else self.rd(addr))
        elif mn == "bit": self.bit(val if m == "imm" else self.rd(addr))
        elif mn == "inc" or mn == "dec":
            v = (self.rd(addr) + (1 if mn == "inc" else -1)) & 0xFF
            self.wr(addr, v); self.set_zn(v); cost += 2
        elif mn == "asl" or mn == "lsr" or mn == "rol" or mn == "ror":
            if m == "acc":
                nv = self.shift(self.a, mn); self.a = nv
            else:
                nv = self.shift(self.rd(addr), mn); self.wr(addr, nv); cost += 2
        elif mn == "jmp": self.pc = addr
        elif mn == "jsr":
            self.push16((self.pc - 1) & 0xFFFF); self.pc = addr; cost = 6
        elif mn == "rts":
            self.pc = (self.pull16() + 1) & 0xFFFF; cost = 6
        elif mn == "rti":
            self.flags = (self.pull8() & ~F_B) | F_U; self.pc = self.pull16(); cost = 6
        elif mn == "pha": self.push8(self.a)
        elif mn == "pla": self.a = self.pull8(); self.set_zn(self.a)
        elif mn == "php": self.push8(self.flags | F_B | F_U)
        elif mn == "plp": self.flags = (self.pull8() & ~F_B) | F_U
        elif mn == "clc": self.flags &= ~F_C
        elif mn == "sec": self.flags |= F_C
        elif mn == "cli": self.flags &= ~F_I
        elif mn == "sei": self.flags |= F_I
        elif mn == "clv": self.flags &= ~F_V
        elif mn == "cld": self.flags &= ~F_D
        elif mn == "sed": self.flags |= F_D
        elif mn == "nop": pass
        elif mn == "brk":
            self.push16((self.pc + 1) & 0xFFFF)
            self.push8((self.flags | F_B | F_U) & ~F_D)
            self.pc = self.rd16(0xFFFE); cost = 7
        else:
            sys.stderr.write("warn: unhandled mn %s op $%02X\n" % (mn, op))
        return cost

    def cond(self, mn):
        f = self.flags
        return {
            "bcc": not (f & F_C), "bcs": bool(f & F_C),
            "beq": bool(f & F_Z), "bne": not (f & F_Z),
            "bmi": bool(f & F_N), "bpl": not (f & F_N),
            "bvc": not (f & F_V), "bvs": bool(f & F_V),
        }[mn]

# ---- opcode table: op -> (mnemonic, mode) ----
def _build_ops():
    T = {}
    def o(op, mn, m): T[op] = (mn, m)
    # logic/arith rows (standard official 6502 map)
    row = [
        # (op, mn, mode) — indexed [x0..xF] per high nibble
    ]
    # ORA
    o(0x01, "ora", "izx"); o(0x05, "ora", "zp"); o(0x09, "ora", "imm")
    o(0x0D, "ora", "abs"); o(0x11, "ora", "izy"); o(0x15, "ora", "zpx")
    o(0x19, "ora", "aby"); o(0x1D, "ora", "abx")
    # AND
    o(0x21, "and", "izx"); o(0x24, "bit", "zp"); o(0x25, "and", "zp")
    o(0x29, "and", "imm"); o(0x2C, "bit", "abs"); o(0x2D, "and", "abs")
    o(0x31, "and", "izy"); o(0x35, "and", "zpx"); o(0x39, "and", "aby")
    o(0x3D, "and", "abx")
    # EOR
    o(0x41, "eor", "izx"); o(0x45, "eor", "zp"); o(0x49, "eor", "imm")
    o(0x4D, "eor", "abs"); o(0x51, "eor", "izy"); o(0x55, "eor", "zpx")
    o(0x59, "eor", "aby"); o(0x5D, "eor", "abx")
    # ADC
    o(0x61, "adc", "izx"); o(0x65, "adc", "zp"); o(0x69, "adc", "imm")
    o(0x6D, "adc", "abs"); o(0x71, "adc", "izy"); o(0x75, "adc", "zpx")
    o(0x79, "adc", "aby"); o(0x7D, "adc", "abx")
    # STA
    o(0x81, "sta", "izx"); o(0x85, "sta", "zp"); o(0x8D, "sta", "abs")
    o(0x91, "sta", "izy"); o(0x95, "sta", "zpx"); o(0x99, "sta", "aby")
    o(0x9D, "sta", "abx")
    # LDx
    o(0xA0, "ldy", "imm"); o(0xA1, "lda", "izx"); o(0xA2, "ldx", "imm")
    o(0xA4, "ldy", "zp"); o(0xA5, "lda", "zp"); o(0xA6, "ldx", "zp")
    o(0xA9, "lda", "imm"); o(0xAC, "ldy", "abs"); o(0xAD, "lda", "abs")
    o(0xAE, "ldx", "abs"); o(0xB1, "lda", "izy"); o(0xB4, "ldy", "zpx")
    o(0xB5, "lda", "zpx"); o(0xB6, "ldx", "zpy"); o(0xB9, "lda", "aby")
    o(0xBC, "ldy", "abx"); o(0xBD, "lda", "abx"); o(0xBE, "ldx", "aby")
    # STx/STY
    o(0x84, "sty", "zp"); o(0x86, "stx", "zp"); o(0x8C, "sty", "abs")
    o(0x8E, "stx", "abs"); o(0x94, "sty", "zpx"); o(0x96, "stx", "zpy")
    # CMP
    o(0xC1, "cmp", "izx"); o(0xC5, "cmp", "zp"); o(0xC9, "cmp", "imm")
    o(0xCC, "cpy", "abs"); o(0xCD, "cmp", "abs"); o(0xD1, "cmp", "izy")
    o(0xD5, "cmp", "zpx"); o(0xD9, "cmp", "aby"); o(0xDD, "cmp", "abx")
    o(0xC0, "cpy", "imm"); o(0xE0, "cpx", "imm"); o(0xE4, "cpx", "zp")
    o(0xEC, "cpx", "abs")
    # SBC
    o(0xE1, "sbc", "izx"); o(0xE5, "sbc", "zp"); o(0xE9, "sbc", "imm")
    o(0xED, "sbc", "abs"); o(0xF1, "sbc", "izy"); o(0xF5, "sbc", "zpx")
    o(0xF9, "sbc", "aby"); o(0xFD, "sbc", "abx")
    # INC/DEC
    o(0xE6, "inc", "zp"); o(0xEE, "inc", "abs"); o(0xF6, "inc", "zpx")
    o(0xFE, "inc", "abx"); o(0xC6, "dec", "zp"); o(0xCE, "dec", "abs")
    o(0xD6, "dec", "zpx"); o(0xDE, "dec", "abx")
    # shifts
    for op, mn, m in [
        (0x06, "asl", "zp"), (0x0E, "asl", "abs"), (0x16, "asl", "zpx"), (0x1E, "asl", "abx"),
        (0x46, "lsr", "zp"), (0x4E, "lsr", "abs"), (0x56, "lsr", "zpx"), (0x5E, "lsr", "abx"),
        (0x26, "rol", "zp"), (0x2E, "rol", "abs"), (0x36, "rol", "zpx"), (0x3E, "rol", "abx"),
        (0x66, "ror", "zp"), (0x6E, "ror", "abs"), (0x76, "ror", "zpx"), (0x7E, "ror", "abx"),
        (0x0A, "asl", "acc"), (0x4A, "lsr", "acc"), (0x2A, "rol", "acc"), (0x6A, "ror", "acc"),
    ]:
        o(op, mn, m)
    # transfers / flag ops / stack / jumps
    o(0xAA, "tax", "imp"); o(0xA8, "tay", "imp"); o(0x8A, "txa", "imp")
    o(0x98, "tya", "imp"); o(0xBA, "tsx", "imp"); o(0x9A, "txs", "imp")
    o(0xE8, "inx", "imp"); o(0xCA, "dex", "imp"); o(0xE0, "cpx", "imm")  # cpx already; keep
    o(0xC8, "iny", "imp"); o(0x88, "dey", "imp")
    o(0x18, "clc", "imp"); o(0x38, "sec", "imp"); o(0x58, "cli", "imp")
    o(0x78, "sei", "imp"); o(0xB8, "clv", "imp"); o(0xD8, "cld", "imp")
    o(0xF8, "sed", "imp")
    o(0x48, "pha", "imp"); o(0x68, "pla", "imp"); o(0x08, "php", "imp")
    o(0x28, "plp", "imp")
    o(0x4C, "jmp", "abs"); o(0x6C, "jmp", "ind")
    o(0x20, "jsr", "abs"); o(0x60, "rts", "imp"); o(0x40, "rti", "imp")
    o(0x00, "brk", "imm"); o(0xEA, "nop", "imp")
    o(0x02, "nop", "imp"); o(0x12, "nop", "imp"); o(0x22, "nop", "imp")
    o(0x32, "nop", "imp"); o(0x42, "nop", "imp"); o(0x52, "nop", "imp")
    o(0x62, "nop", "imp"); o(0x72, "nop", "imp"); o(0x80, "nop", "imm")
    o(0x82, "nop", "imm"); o(0x89, "nop", "imm"); o(0x92, "nop", "imp")
    o(0x9C, "nop", "abs"); o(0x9E, "nop", "abx"); o(0xC2, "nop", "imm")
    o(0xD4, "nop", "zpx"); o(0xDC, "nop", "abs"); o(0xFC, "nop", "abx")
    o(0xF4, "nop", "zpx")
    # branches
    for op, mn in [(0x10, "bpl"), (0x30, "bmi"), (0x50, "bvc"), (0x70, "bvs"),
                   (0x90, "bcc"), (0xB0, "bcs"), (0xD0, "bne"), (0xF0, "beq")]:
        o(op, mn, "rel")
    return T

OPS = _build_ops()
BRANCH_OPS = {op for op, (mn, m) in OPS.items() if m == "rel"}

# fix: step() references mn/m before assignment for branches — patch via wrapper
_orig_step = CPU.step
def _step2(self):
    # peek opcode for branch cond before generic handling
    if self.nmi_pending:
        self.nmi_pending = False
        self.interrupt(0xFFFA, False)
        self.steps += 1
        return 7
    op = self.rd(self.pc)
    if op in BRANCH_OPS:
        mn, m = OPS[op]
        self.pc = (self.pc + 1) & 0xFFFF
        rel = self.rd(self.pc); self.pc = (self.pc + 1) & 0xFFFF
        if rel & 0x80: rel -= 256
        cost = 2
        if self.cond(mn):
            cost += 1
            np = (self.pc + rel) & 0xFFFF
            if (np & 0xFF00) != (self.pc & 0xFF00): cost += 1
            self.pc = np
        self.steps += 1
        return cost
    # non-branch: replicate generic path (avoid double-increment)
    self.pc = (self.pc + 1) & 0xFFFF
    self.steps += 1
    mn, m = OPS.get(op, ("nop", None))
    if op not in OPS and op not in self.bad_ops:
        self.bad_ops.add(op)
        sys.stderr.write("warn: unimplemented opcode $%02X\n" % op)
    cost = 2; addr = 0; val = 0
    if m == "imm":
        val = self.rd(self.pc); self.pc = (self.pc + 1) & 0xFFFF
    elif m == "zp":
        addr = self.rd(self.pc); self.pc = (self.pc + 1) & 0xFFFF; cost = 3
    elif m == "zpx":
        addr = (self.rd(self.pc) + self.x) & 0xFF; self.pc = (self.pc + 1) & 0xFFFF; cost = 4
    elif m == "zpy":
        addr = (self.rd(self.pc) + self.y) & 0xFF; self.pc = (self.pc + 1) & 0xFFFF; cost = 4
    elif m == "abs":
        addr = self.rd16(self.pc); self.pc = (self.pc + 2) & 0xFFFF; cost = 4
    elif m == "abx":
        base = self.rd16(self.pc); self.pc = (self.pc + 2) & 0xFFFF
        addr = (base + self.x) & 0xFFFF; cost = 4
        if (addr & 0xFF00) != (base & 0xFF00): cost += 1
    elif m == "aby":
        base = self.rd16(self.pc); self.pc = (self.pc + 2) & 0xFFFF
        addr = (base + self.y) & 0xFFFF; cost = 4
        if (addr & 0xFF00) != (base & 0xFF00): cost += 1
    elif m == "ind":
        aa = self.rd16(self.pc); self.pc = (self.pc + 2) & 0xFFFF
        lo = self.rd(aa); hi = self.rd((aa & 0xFF00) | ((aa + 1) & 0xFF))
        addr = (hi << 8) | lo; cost = 5
    elif m == "izx":
        p = self.rd(self.pc); self.pc = (self.pc + 1) & 0xFFFF
        addr = self.rd16((p + self.x) & 0xFF); cost = 6
    elif m == "izy":
        p = self.rd(self.pc); self.pc = (self.pc + 1) & 0xFFFF
        base = self.rd16(p); addr = (base + self.y) & 0xFFFF; cost = 5
        if (addr & 0xFF00) != (base & 0xFF00): cost += 1

    mn = OPS[op][0] if op in OPS else "nop"
    if mn in ("lda", "ldx", "ldy"):
        v = val if m == "imm" else self.rd(addr)
        if mn == "lda": self.a = v
        elif mn == "ldx": self.x = v
        else: self.y = v
        self.set_zn(v)
    elif mn == "sta": self.wr(addr, self.a)
    elif mn == "stx": self.wr(addr, self.x)
    elif mn == "sty": self.wr(addr, self.y)
    elif mn == "tax": self.x = self.a; self.set_zn(self.x)
    elif mn == "tay": self.y = self.a; self.set_zn(self.y)
    elif mn == "txa": self.a = self.x; self.set_zn(self.a)
    elif mn == "tya": self.a = self.y; self.set_zn(self.a)
    elif mn == "tsx": self.x = self.sp; self.set_zn(self.x)
    elif mn == "txs": self.sp = self.x
    elif mn == "inx": self.x = (self.x + 1) & 0xFF; self.set_zn(self.x)
    elif mn == "dex": self.x = (self.x - 1) & 0xFF; self.set_zn(self.x)
    elif mn == "iny": self.y = (self.y + 1) & 0xFF; self.set_zn(self.y)
    elif mn == "dey": self.y = (self.y - 1) & 0xFF; self.set_zn(self.y)
    elif mn == "and":
        v = val if m == "imm" else self.rd(addr); self.a &= v; self.set_zn(self.a)
    elif mn == "ora":
        v = val if m == "imm" else self.rd(addr); self.a |= v; self.set_zn(self.a)
    elif mn == "eor":
        v = val if m == "imm" else self.rd(addr); self.a ^= v; self.set_zn(self.a)
    elif mn == "adc": self.adc(val if m == "imm" else self.rd(addr))
    elif mn == "sbc": self.adc((val if m == "imm" else self.rd(addr)) ^ 0xFF)
    elif mn == "cmp": self.cmp(self.a, val if m == "imm" else self.rd(addr))
    elif mn == "cpx": self.cmp(self.x, val if m == "imm" else self.rd(addr))
    elif mn == "cpy": self.cmp(self.y, val if m == "imm" else self.rd(addr))
    elif mn == "bit": self.bit(val if m == "imm" else self.rd(addr))
    elif mn in ("inc", "dec"):
        v = (self.rd(addr) + (1 if mn == "inc" else -1)) & 0xFF
        self.wr(addr, v); self.set_zn(v); cost += 2
    elif mn in ("asl", "lsr", "rol", "ror"):
        if m == "acc":
            self.a = self.shift(self.a, mn)
        else:
            nv = self.shift(self.rd(addr), mn); self.wr(addr, nv); cost += 2
    elif mn == "jmp": self.pc = addr
    elif mn == "jsr":
        self.push16((self.pc - 1) & 0xFFFF); self.pc = addr; cost = 6
    elif mn == "rts":
        self.pc = (self.pull16() + 1) & 0xFFFF; cost = 6
    elif mn == "rti":
        self.flags = (self.pull8() & ~F_B) | F_U; self.pc = self.pull16(); cost = 6
    elif mn == "pha": self.push8(self.a)
    elif mn == "pla": self.a = self.pull8(); self.set_zn(self.a)
    elif mn == "php": self.push8(self.flags | F_B | F_U)
    elif mn == "plp": self.flags = (self.pull8() & ~F_B) | F_U
    elif mn == "clc": self.flags &= ~F_C
    elif mn == "sec": self.flags |= F_C
    elif mn == "cli": self.flags &= ~F_I
    elif mn == "sei": self.flags |= F_I
    elif mn == "clv": self.flags &= ~F_V
    elif mn == "cld": self.flags &= ~F_D
    elif mn == "sed": self.flags |= F_D
    elif mn == "nop": pass
    elif mn == "brk":
        self.push16((self.pc + 1) & 0xFFFF)
        self.push8((self.flags | F_B | F_U) & ~F_D)
        self.pc = self.rd16(0xFFFE); cost = 7
    else:
        sys.stderr.write("warn: unhandled mn %s op $%02X\n" % (mn, op))
    return cost
CPU.step = _step2

# ---------------------------------------------------------------- PPU --------
FRAME_CYCLES = 29780
VBLANK_START = FRAME_CYCLES - 2046  # ~2 scanlines of vblank window

class PPU:
    def __init__(self, bus, chr_rom, mirror):
        self.bus = bus
        self.chr = chr_rom
        self.mirror = mirror
        self.ctrl = 0; self.mask = 0
        self.v = 0; self.t = 0
        self.write_seq = 0
        self.scroll_phase = 0
        self.fine_x = 0
        self.scroll_x = 0   # pixel scroll from $2005; applied in render()
        self.scroll_y = 0
        self.palram = bytearray(32)
        self.nt = [bytearray(1024) for _ in range(4)]
        self.oam = bytearray(256)
        self.oamaddr = 0
        # Controller state ($4016/$4017).  Button mask bits in read order
        # (A,B,Select,Start,Up,Down,Left,Right = bit 0..7):
        #   bit0=A bit1=B bit2=Select bit3=Start bit4=Up bit5=Down
        #   bit6=Left bit7=Right
        self.joy1 = 0
        self.joy2 = 0
        self.joy_rd = [0, 0]   # read-bit pointer per port

    def nt_phys(self, page):
        if self.mirror == "horizontal":
            return page & 1        # $2200->$2000, $2300->$2100
        elif self.mirror == "vertical":
            return 0 if page < 2 else 1
        return page

    @property
    def vblank(self):
        return VBLANK_START <= self.bus.cyc_in_frame < FRAME_CYCLES

    def reg_read(self, r):
        if r == 0: return self.ctrl
        if r == 1: return self.mask
        if r == 2:
            self.write_seq = 0
            return (0x80 if self.vblank else 0)
        if r == 3: return self.oamaddr
        if r == 4: return self.oam[self.oamaddr]
        if r == 6:  # PPUSTATUS-ish read of addr? not a thing; return 0
            return 0
        if r == 7:  # PPUDATA read (buffered on HW; ROM never reads — simple path)
            a = self.v
            if a >= 0x3F00:
                d = self.palram[a & 0x1F]
            elif a >= 0x2000:
                d = self.nt[self.nt_phys((a >> 10) & 3)][a & 0x3FF]
            else:
                d = self.chr[a & 0x1FFF]
            self.v += 32 if (self.ctrl & 4) else 1
            return d
        return 0

    def reg_write(self, r, v):
        if r == 0:
            self.ctrl = v
        elif r == 1:
            self.mask = v
        elif r == 2:
            pass
        elif r == 3:
            self.oamaddr = v
        elif r == 4:
            self.oam[self.oamaddr] = v
            self.oamaddr = (self.oamaddr + 1) & 0xFF
        elif r == 5:
            if self.scroll_phase == 0:
                # X: v = (coarse_x<<3)|fine_x, so the pixel scroll == v
                self.scroll_x = v
                self.fine_x = v & 7
            else:
                self.scroll_y = v
            self.scroll_phase ^= 1
        elif r == 6:
            if self.write_seq == 0:
                self.t = (self.t & 0x00FF) | (v << 8)
                self.write_seq = 1
            else:
                self.t = (self.t & 0xFF00) | v
                self.v = self.t
                self.write_seq = 0
        elif r == 7:
            a = self.v
            if a >= 0x3F00:
                o = a & 0x1F
                self.palram[o] = v
                if o == 0x10:
                    self.palram[0] = v  # $3F10 mirrors backdrop
            else:
                self.nt[self.nt_phys((a >> 10) & 3)][a & 0x3FF] = v
            self.v += 32 if (self.ctrl & 4) else 1

    def oamdma(self, page):
        src = page << 8
        for i in range(256):
            self.oam[i] = self.bus.ram[(src + i) & 0x7FF]

    def joy_write(self, v):
        # $4016 write: bit0=1 strobes (latches) both pads, resets read seq
        if v & 1:
            self.joy_rd[0] = 0
            self.joy_rd[1] = 0

    def joy_read(self, port):
        # $4016 (port 0) / $4017 (port 1): one button per read, in bit 0.
        # Order: A,B,Select,Start,Up,Down,Left,Right.  Reads past the 8th
        # return 1 (official hardware + FCEUX ReadGP behavior).
        rd = self.joy_rd[port]
        buttons = self.joy1 if port == 0 else self.joy2
        ret = 1 if rd >= 8 else (buttons >> rd) & 1
        self.joy_rd[port] = rd + 1
        return ret

    # ---- rendering ----
    def render(self, palette64):
        out = bytearray(256 * 240 * 3)
        bg_on = bool(self.mask & 0x02)
        spr_on = bool(self.mask & 0x10)
        pat_base = 0x1000 if (self.ctrl & 0x10) else 0x0000
        nt_page = (self.ctrl >> 0) & 3
        phys = self.nt_phys(nt_page)
        nt = self.nt[phys]
        backdrop = palette64[self.palram[0] & 0x3F]
        bg_cid = bytearray(256 * 240)   # BG color indices (sprite priority)
        if bg_on:
            # precompute palette RAM lookups for BG palettes 0-3
            pal = [0] * 64
            for p in range(4):
                for c in range(4):
                    pal[p * 4 + c] = palette64[self.palram[p * 4 + c] & 0x3F]
            for y in range(240):
                sy = y + self.scroll_y          # source pixel row (scroll)
                ty = (sy >> 3) & 31
                fine_y = sy & 7
                row_off = y * 256 * 3
                attr_row = 0x23C0 + (ty >> 2) * 8
                nt_row = ty * 32
                for x in range(256):
                    sx = x + self.scroll_x      # source pixel column (scroll)
                    tx = (sx >> 3) & 31         # wrap at 32-tile nametable width
                    tile = nt[(nt_row + tx) & 0x3FF]
                    attr = nt[(attr_row + (tx >> 2)) & 0x3FF]
                    pal_sel = (attr >> ((tx & 2) | ((ty & 2) << 1))) & 3
                    # NES CHR tiles are 8+8 planar (hardware-accurate; FCEUX
                    # pputile.inc reads C[0] and C[8], newppu uses |8): bytes
                    # 0-7 = plane 0 rows 0-7, bytes 8-15 = plane 1 rows 0-7.
                    taddr = pat_base + tile * 16 + fine_y
                    p0 = self.chr[taddr]; p1 = self.chr[taddr + 8]
                    bit = 7 - (sx & 7)
                    cid = (((p1 >> bit) & 1) << 1) | ((p0 >> bit) & 1)
                    bg_cid[y * 256 + x] = cid
                    col = backdrop if cid == 0 else pal[pal_sel * 4 + cid]
                    o = row_off + x * 3
                    out[o] = col[0]; out[o + 1] = col[1]; out[o + 2] = col[2]
        else:
            r, g, b = backdrop
            for i in range(0, len(out), 3):
                out[i] = r; out[i + 1] = g; out[i + 2] = b
        # ---- sprites ----
        # Placement calibrated against FCEUX (sprite.nes): leftmost pixel =
        # OAM_X (offset 0), topmost row = OAM_Y + 1.  Sprite palette base =
        # $3F10 + (attr&3)*4 (FCEUX ppu.cpp:1595), colors 1-3 at +1..+3.
        # 8+8 planar pattern fetch, same as BG.  Max 8 sprites/scanline in OAM
        # order; lower OAM index renders in front (drawn last).
        if spr_on:
            spr_h = 16 if (self.ctrl & 0x08) else 8
            spr_pat = 0x1000 if (self.ctrl & 0x20) else 0x0000
            for y in range(240):
                line = []
                for i in range(64):
                    top = self.oam[i * 4] + 1
                    if top <= y < top + spr_h:
                        line.append(i)
                        if len(line) == 8:
                            break
                for i in reversed(line):
                    oy = self.oam[i * 4]
                    tile = self.oam[i * 4 + 1]
                    atr = self.oam[i * 4 + 2]
                    sx = self.oam[i * 4 + 3]
                    row = y - (oy + 1)
                    if atr & 0x80:                    # flip vertical
                        row = spr_h - 1 - row
                    if spr_h == 16 and row >= 8:      # 8x16: bottom half
                        tile += 1
                        row -= 8
                    taddr = spr_pat + tile * 16 + row
                    p0 = self.chr[taddr]; p1 = self.chr[taddr + 8]
                    vb = 0x10 + ((atr & 3) << 2)      # sprite palette base
                    bgp = bool(atr & 0x20)            # behind-BG flag
                    hflip = bool(atr & 0x40)
                    row_off = y * 256 * 3
                    for px in range(8):
                        x = sx + px
                        if x >= 256:
                            continue
                        bit = px if hflip else (7 - px)
                        cid = (((p1 >> bit) & 1) << 1) | ((p0 >> bit) & 1)
                        if cid == 0:
                            continue                  # transparent
                        if bgp and bg_cid[y * 256 + x] != 0:
                            continue                  # BG wins
                        col = palette64[self.palram[vb | cid] & 0x3F]
                        o = row_off + x * 3
                        out[o] = col[0]; out[o + 1] = col[1]; out[o + 2] = col[2]
        return out

# ---------------------------------------------------------------- bus --------
class Bus:
    def __init__(self, prg, chr_rom, mirror, sav_path=None):
        self.prg = prg
        self.ram = bytearray(2048)
        # M9: battery SRAM $6000-$7FFF (mapper 1).  Unconditional mapping —
        # the MMC1 reset defaults already enable WRAM, and this ROM never
        # bank-switches, so no MMC1 state machine is needed here.  With
        # sav_path, the array is loaded from / written back to that file so
        # saves survive between runs (mirrors FCEUX's .sav behaviour).
        self.sram = bytearray(8192)
        self.sav_path = sav_path
        if sav_path and os.path.exists(sav_path):
            with open(sav_path, "rb") as f:
                data = f.read(8192)
            self.sram[:len(data)] = data
        self.ppu = PPU(self, chr_rom, mirror)
        self.cpu = None
        self.cyc_in_frame = 0

    def read(self, a):
        if a < 0x2000:
            return self.ram[a & 0x7FF]
        if a < 0x4000:
            return self.ppu.reg_read(a & 7)
        if a == 0x4014:
            return 0
        if a == 0x4016:
            return self.ppu.joy_read(0)
        if a == 0x4017:
            return self.ppu.joy_read(1)
        if 0x4015 <= a < 0x4018:
            return 0
        if 0x6000 <= a < 0x8000:
            return self.sram[a - 0x6000]
        if a >= 0x8000:
            return self.prg[(a - 0x8000) & 0x7FFF]
        return 0

    def write(self, a, v):
        if a < 0x2000:
            self.ram[a & 0x7FF] = v; return
        if a < 0x4000:
            self.ppu.reg_write(a & 7, v); return
        if a == 0x4014:
            self.ppu.oamdma(v); return
        if a == 0x4016:
            self.ppu.joy_write(v); return
        if 0x4015 <= a < 0x4018:
            return  # APU: ignored (no audio IRQs in this model)
        if 0x6000 <= a < 0x8000:
            self.sram[a - 0x6000] = v
            if self.sav_path:
                with open(self.sav_path, "wb") as f:
                    f.write(self.sram)
            return
        # PRG ROM / expansion: ignore

# ---------------------------------------------------------------- driver -----
def run(rom_path, nframes, outdir, render_every=1, buttons=0):
    prg, chr_rom, mirror = parse_ines(rom_path)
    palette = load_palette()
    # M9: battery-save persistence (same .sav convention as FCEUX)
    sav_path = os.path.splitext(rom_path)[0] + ".sav"
    bus = Bus(prg, chr_rom, mirror, sav_path)
    cpu = CPU(bus); bus.cpu = cpu
    cpu.reset()
    bus.ppu.joy1 = buttons   # held player-1 controller state (for testing)

    os.makedirs(outdir, exist_ok=True)
    frame_no = 0
    cyc = 0
    in_vblank = False
    captured = {}
    max_steps = nframes * FRAME_CYCLES + 100000
    steps = 0
    while frame_no < nframes and steps < max_steps:
        cost = cpu.step()
        steps += 1
        cyc += cost
        if cyc >= FRAME_CYCLES:
            cyc -= FRAME_CYCLES
            frame_no += 1
        vb = VBLANK_START <= cyc < FRAME_CYCLES
        if vb and not in_vblank:
            if cpu.flags & F_I or True:
                pass
            if bus.ppu.ctrl & 0x80:
                cpu.nmi_pending = True
            captured[frame_no] = bus.ppu.render(palette)
        in_vblank = vb
        bus.cyc_in_frame = cyc

    # write PNGs
    paths = []
    for fn, px in sorted(captured.items()):
        if fn % render_every == 0:
            p = os.path.join(outdir, "frame_%03d.png" % fn)
            write_png(p, 256, 240, px)
            paths.append((fn, p))
    return captured, paths, cpu, bus

def ascii_frame(px, cols=64, rows=30):
    """Downsample to chars for terminal verification."""
    lines = []
    for ry in range(rows):
        line = []
        for rx in range(cols):
            x = rx * 4 + 2; y = ry * 8 + 4
            o = (y * 256 + x) * 3
            r, g, b = px[o], px[o + 1], px[o + 2]
            if r + g + b < 30:
                line.append(" ")
            else:
                # classify hue roughly
                mx = max(r, g, b)
                if mx - min(r, g, b) < 30:
                    line.append(".")  # gray/white
                elif r >= g and r >= b:
                    line.append("R" if g < 100 else "Y")
                elif g >= r and g >= b:
                    line.append("G")
                else:
                    line.append("B" if b > 150 else "C")
        lines.append("".join(line))
    return "\n".join(lines)

def distinct_colors(px):
    s = set()
    for i in range(0, len(px), 3 * 97):  # sample
        s.add((px[i], px[i + 1], px[i + 2]))
    return sorted(s)

if __name__ == "__main__":
    rom = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "rom", "build", "hello.nes")
    nframes = int(sys.argv[2]) if len(sys.argv) > 2 else 80
    outdir = sys.argv[3] if len(sys.argv) > 3 else os.path.join(HERE, "rom", "build", "frames")
    captured, paths, cpu, bus = run(rom, nframes, outdir)
    print("frames captured: %d, cpu steps: %d, bad opcodes: %s" % (len(captured), cpu.steps, sorted(hex(b) for b in cpu.bad_ops)))
    p = bus.ppu
    print("PPU end-state: mask=%02X ctrl=%02X palram=%s" % (p.mask, p.ctrl, p.palram.hex()))
    nt0 = p.nt[0]
    nz = sum(1 for b in nt0 if b != 0)
    print("NT0 nonzero=%d row0=%s row14=%s" % (nz, nt0[0:32].hex(), nt0[448:480].hex()))
    for fn in sorted(captured):
        if fn in (2, 3, 40, 72):
            print("--- frame %d distinct colors: %s" % (fn, distinct_colors(captured[fn])))
            px = captured[fn]
            for (x, y, tag) in [(128, 116, "text-center"), (128, 40, "interior"), (4, 4, "border-tl"), (128, 4, "top-border")]:
                o = (y * 256 + x) * 3
                print("    px(%3d,%3d) %-12s = %s" % (x, y, tag, (px[o], px[o + 1], px[o + 2])))
            # pixel-exact check of the MEQUANES text region (row 14, cols 12-19)
            GLYPHS = {
                'M': [0x41, 0x63, 0x55, 0x49, 0x41, 0x41, 0x41, 0x00],
                'E': [0x7F, 0x40, 0x40, 0x7E, 0x40, 0x40, 0x7F, 0x00],
                'Q': [0x3E, 0x41, 0x41, 0x41, 0x41, 0x41, 0x3E, 0x03],
                'U': [0x41, 0x41, 0x41, 0x41, 0x41, 0x41, 0x3E, 0x00],
                'A': [0x3E, 0x41, 0x41, 0x7F, 0x41, 0x41, 0x41, 0x00],
                'N': [0x41, 0x61, 0x51, 0x49, 0x45, 0x43, 0x41, 0x00],
                'S': [0x3F, 0x60, 0x60, 0x3E, 0x03, 0x03, 0x7E, 0x00],
            }
            mism = 0
            bad = []
            for i, ch in enumerate("MEQUANES"):
                g = GLYPHS[ch]
                for gy in range(8):
                    row = g[gy]
                    for gx in range(8):
                        on = (row >> (7 - gx)) & 1
                        x = (12 + i) * 8 + gx
                        y = 14 * 8 + gy
                        o = (y * 256 + x) * 3
                        lit = (px[o] + px[o + 1] + px[o + 2]) > 30
                        if lit != bool(on):
                            mism += 1
                            if len(bad) < 20:
                                bad.append((x, y, ch, on, lit))
            print("    text-region mismatches: %d/512" % mism)
            if bad:
                print("    first bad (x,y,letter,expected,lit): %s" % bad)
            if fn == 40:
                print("    rendered text region (y=112..119, x=96..159):")
                for y in range(112, 120):
                    line = ""
                    for x in range(96, 160):
                        o = (y * 256 + x) * 3
                        line += "#" if (px[o] + px[o + 1] + px[o + 2]) > 30 else "."
                    print("      %s" % line)
    if len(sys.argv) > 4 and sys.argv[4] == "ascii":
        for fn in sorted(captured):
            if fn in (2, 40, 72):
                print("=== frame %d ===" % fn)
                print(ascii_frame(captured[fn]))
    print("PNGs:", len(paths))