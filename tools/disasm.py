#!/usr/bin/env python3
"""disasm.py — 6502 recursive-descent disassembler for iNES ROMs (mequanes RE tool).

Opcode table derived from FCEUX's own disassembler (emulator/src/asm.cpp Disassemble()),
so mnemonics/modes match the emulator we verify against.

Usage:
    python tools/disasm.py <rom.nes> [-o output.asm] [--map mapfile.txt]

Mapper 0 (NROM) assumed for code mapping: PRG bank(s) at $8000+, vectors from the
last bank. Output: full listing (code + data) + a summary map (entry points,
routine sizes, call-graph edges, PPU/APU touch points).
"""
import sys, argparse

# ---------------------------------------------------------------- opcode table
# mode: imp acc imm abs zpx zpy ax ay izx izy ind rel brk2
# size includes opcode byte.
IMP = {0x00:("BRK","brk2"),0x08:("PHP","imp"),0x0A:("ASL","acc"),0x18:("CLC","imp"),
       0x28:("PLP","imp"),0x2A:("ROL","acc"),0x38:("SEC","imp"),0x40:("RTI","imp"),
       0x48:("PHA","imp"),0x4A:("LSR","acc"),0x58:("CLI","imp"),0x60:("RTS","imp"),
       0x68:("PLA","imp"),0x6A:("ROR","acc"),0x78:("SEI","imp"),0x88:("DEY","imp"),
       0x8A:("TXA","imp"),0x98:("TYA","imp"),0x9A:("TXS","imp"),0xA8:("TAY","imp"),
       0xAA:("TAX","imp"),0xB8:("CLV","imp"),0xBA:("TSX","imp"),0xC8:("INY","imp"),
       0xCA:("DEX","imp"),0xD8:("CLD","imp"),0xE8:("INX","imp"),0xEA:("NOP","imp"),
       0xF8:("SED","imp")}

def _mk(opcodes, mnem, mode):
    d = {}
    for op in opcodes:
        d[op] = (mnem, mode)
    return d

TABLE = dict(IMP)
TABLE.update(_mk([0x01,0x21,0x41,0x61,0x81,0xA1,0xC1,0xE1], "x", "izx"))   # mnemonic per-op below
# The izx/izy/zpx/zpy/abs families share mnemonics per opcode; build explicitly:
FAMILIES = {
    "ORA": {"izx":0x01,"zpx":0x05,"imm":0x09,"abs":0x0D,"rel":None,"izy":0x11,"zx":0x15,"absy":0x19,"absx":0x1D},
    "AND": {"izx":0x21,"zpx":0x25,"imm":0x29,"abs":0x2D,"izy":0x31,"zx":0x35,"absy":0x39,"absx":0x3D},
    "EOR": {"izx":0x41,"zpx":0x45,"imm":0x49,"abs":0x4D,"izy":0x51,"zx":0x55,"absy":0x59,"absx":0x5D},
    "ADC": {"izx":0x61,"zpx":0x65,"imm":0x69,"abs":0x6D,"izy":0x71,"zx":0x75,"absy":0x79,"absx":0x7D},
    "STA": {"izx":0x81,"zpx":0x85,"abs":0x8D,"izy":0x91,"zx":0x95,"absy":0x99,"absx":0x9D},
    "LDA": {"izx":0xA1,"zpx":0xA5,"imm":0xA9,"abs":0xAD,"izy":0xB1,"zx":0xB5,"absy":0xB9,"absx":0xBD},
    "CMP": {"izx":0xC1,"zpx":0xC5,"imm":0xC9,"abs":0xCD,"izy":0xD1,"zx":0xD5,"absy":0xD9,"absx":0xDD},
    "SBC": {"izx":0xE1,"zpx":0xE5,"imm":0xE9,"abs":0xED,"izy":0xF1,"zx":0xF5,"absy":0xF9,"absx":0xFD},
    "LDX": {"zpx":0xA6,"imm":0xA2,"abs":0xAE,"zpy":0xB6,"absy":0xBE},
    "LDY": {"zpx":0xA4,"zx":0xB4,"imm":0xA0,"abs":0xAC,"absx":0xBC},
    "STX": {"zpx":0x86,"abs":0x8E,"zpy":0x96},
    "STY": {"zpx":0x84,"abs":0x8C,"zx":0x94},
    "CPX": {"imm":0xE0,"zpx":0xE4,"abs":0xEC},
    "CPY": {"imm":0xC0,"zpx":0xC4,"abs":0xCC},
    "ASL": {"zpx":0x06,"abs":0x0E,"zx":0x16,"absx":0x1E},
    "ROL": {"zpx":0x26,"abs":0x2E,"zx":0x36,"absx":0x3E},
    "LSR": {"zpx":0x46,"abs":0x4E,"zx":0x56,"absx":0x5E},
    "ROR": {"zpx":0x66,"abs":0x6E,"zx":0x76,"absx":0x7E},
    "INC": {"zpx":0xE6,"abs":0xEE,"zx":0xF6,"absx":0xFE},
    "DEC": {"zpx":0xC6,"abs":0xCE,"zx":0xD6,"absx":0xDE},
    "BIT": {"zpx":0x24,"abs":0x2C},
}
MODE_OF = {"izx":"izx","zpx":"zpx","imm":"imm","abs":"abs","izy":"izy","zx":"zx","absy":"ay","absx":"ax","zpy":"zpy","zp":"zp"}
# FAMILIES uses "zpx" for the 0x05-family which is actually plain zero-page;
# relabel those entries to "zp" (0x15-family "zx" = zero-page,X).
_ZP_FIX = {"zpx": "zp"}
for mnem, modes in FAMILIES.items():
    for m, op in modes.items():
        if op is not None:
            mm = "zp" if (m == "zpx" and mnem in ("ORA","AND","EOR","ADC","STA","LDA","CMP","SBC","BIT","LDY","LDX","STY","STX","CPY","CPX","ASL","ROL","LSR","ROR","INC","DEC")) else MODE_OF[m]
            TABLE[op] = (mnem, mm)
# branches
for op, mnem in [(0x10,"BPL"),(0x30,"BMI"),(0x50,"BVC"),(0x70,"BVS"),
                 (0x90,"BCC"),(0xB0,"BCS"),(0xD0,"BNE"),(0xF0,"BEQ")]:
    TABLE[op] = (mnem, "rel")
# jumps
TABLE[0x20] = ("JSR", "abs")
TABLE[0x4C] = ("JMP", "abs")
TABLE[0x6C] = ("JMP", "ind")

SIZE = {"imp":1,"acc":1,"brk2":2,"imm":2,"rel":2,"izx":2,"izy":2,"zpx":2,"zpy":2,"zp":2,"zx":2,"abs":3,"ax":3,"ay":3,"ind":3}

# operand interpretation per mode: (operand_bytes, is_addr, is_rel)
def decode(rom, addr, base):
    """Decode one instruction at `addr` (offset into rom bytes). Returns dict."""
    op = rom[addr]
    if op not in TABLE:
        return {"addr": base+addr, "size": 1, "mnem": ".byte", "bytes": [op], "comment": "undefined opcode"}
    mnem, mode = TABLE[op]
    n = SIZE[mode]
    b = rom[addr:addr+n]
    if len(b) < n:
        return {"addr": base+addr, "size": 1, "mnem": ".byte", "bytes": list(b), "comment": "truncated"}
    d = {"addr": base+addr, "size": n, "mnem": mnem, "mode": mode, "bytes": list(b)}
    if n < 2:
        return d
    lo = b[1]
    hi = b[2] if (n >= 3 and len(b) >= 3) else None
    if mode in ("abs","ax","ay","ind"):
        d["operand"] = lo | (hi << 8)
    elif mode in ("zpx","zpy","izx","izy","zp","zx"):
        d["operand"] = lo
    elif mode == "imm":
        d["operand"] = lo
    elif mode == "rel":
        d["operand"] = (base+addr+n) + (lo-256 if lo & 0x80 else lo)
        d["target"] = d["operand"]
    return d

def fmt_operand(d):
    mnem, mode = d["mnem"], d.get("mode")
    if mode in ("imp","acc"):
        return ""
    if mode == "imm":
        return "#$%02X" % d["operand"]
    if mode == "rel":
        return "->$%04X" % d["target"]
    if mode in ("abs","ind"):
        return "$%04X" % d["operand"]
    if mode == "izx":
        return "($%02X,X)" % d["operand"]
    if mode == "izy":
        return "($%02X),Y" % d["operand"]
    if mode == "zp":
        return "$%02X" % d["operand"]
    if mode in ("zpx", "zx"):
        return "$%02X,X" % d["operand"]
    if mode == "zpy":
        return "$%02X,Y" % d["operand"]
    if mode == "ax":
        return "$%04X,X" % d["operand"]
    if mode == "ay":
        return "$%04X,Y" % d["operand"]
    return ""

def annotate(d):
    """Comment for PPU/APU/I-O references in the operand."""
    mode = d.get("mode")
    if mode not in ("abs","ax","ay","ind","zpx","zpy","izx","izy","zp","zx"):
        return ""
    a = d["operand"]
    if 0x2000 <= a <= 0x2007:
        return {0x2000:"PPUCTRL",0x2001:"PPUMASK",0x2002:"PPUSTATUS",0x2003:"OAMADDR",
                0x2004:"OAMDATA",0x2005:"PPUSCROLL",0x2006:"PPUADDR",0x2007:"PPUDATA"}.get(a, "PPU")
    if 0x4000 <= a <= 0x4017:
        return {0x4014:"OAMDMA",0x4015:"APU-STATUS",0x4016:"CTRL1",0x4017:"CTRL2"}.get(a, "APU/IO")
    if 0x4002 <= a <= 0x4013:
        return "APU"
    return ""

# ---------------------------------------------------------------- ROM loading
def load_rom(path):
    d = open(path, "rb").read()
    assert d[:4] == b"NES\x1a", "not an iNES file"
    prg_banks, chr_banks = d[4], d[5]
    flags6, flags7 = d[6], d[7]
    mapper = (flags7 >> 4) | (flags6 >> 4)
    info = {"prg": prg_banks*16384, "chr": chr_banks*8192, "mapper": mapper,
            "mirror": "vertical" if flags6 & 1 else "horizontal"}
    off = 16
    if flags6 & 4:
        off += 512  # trainer
    prg = d[off:off+prg_banks*16384]
    return info, prg, d

def map_addr(bank_off, prg_size):
    """File offset within PRG -> CPU address (mapper 0: last bank at $C000 mirrored down)."""
    # NROM: PRG size 16/32k. $8000 start; if 32k, $8000-$BFFF = first half.
    # Vectors live at $FFFC-$FFFF = last 4 bytes of the PRG image.
    # General mapper-0: address = $8000 + (offset % $4000) for 16k... but for
    # disassembly we treat the whole PRG linearly at $8000 and fix vectors.
    return 0x8000 + bank_off

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom")
    ap.add_argument("-o", "--out", default=None)
    ap.add_argument("--map", default=None)
    ap.add_argument("--no-tables", action="store_true",
                    help="skip pass-2 jump-table following (clean skeleton only)")
    ap.add_argument("--linear", metavar="START,END", default=None,
                    help="also linearly disassemble this $8000-space range, e.g. --linear 8696,8949")
    args = ap.parse_args()

    info, prg, raw = load_rom(args.rom)
    prg_size = len(prg)
    print("ROM: %s  PRG=%d CHR=%d mapper=%d mirror=%s" %
          (args.rom, info["prg"], info["chr"], info["mapper"], info["mirror"]))

    # mapper 0: $C000-$FFFF mirrors the last $4000 of PRG.
    # Disassemble the full PRG linearly at $8000..; vectors:
    vec_nmi  = prg[prg_size-4] | (prg[prg_size-3] << 8)   # $FFFA -> last bank
    vec_rst  = prg[prg_size-2] | (prg[prg_size-1] << 8)   # $FFFC
    vec_irq  = prg[prg_size-2] | (prg[prg_size-1] << 8) if False else None
    # IRQ vector is $FFFE: last 2 bytes... careful: $FFFC=reset, $FFFE=irq.
    # PRG layout: ... $BFFA=nmi, $BFFC=reset, $BFFE=irq  => last 6 bytes:
    #   prg[-6:-4]=nmi, prg[-4:-2]=reset, prg[-2:]=irq  (for 16k/32k NROM)
    vec_nmi = prg[prg_size-6] | (prg[prg_size-5] << 8)
    vec_rst = prg[prg_size-4] | (prg[prg_size-3] << 8)
    vec_irq = prg[prg_size-2] | (prg[prg_size-1] << 8)
    print("vectors: NMI=$%04X RESET=$%04X IRQ=$%04X" % (vec_nmi, vec_rst, vec_irq))

    def off_of(addr):
        # CPU addr -> PRG offset (linear $8000 mapping; $C000+ mirrors handled by caller)
        if 0x8000 <= addr < 0x8000 + prg_size:
            return addr - 0x8000
        if 0xC000 <= addr <= 0xFFFF:
            # mirrored region: map into last $4000
            src = 0x8000 + ((addr - 0xC000) % (prg_size & 0x3FFF if prg_size > 0x4000 else prg_size))
            # simpler: last-bank mirror
            off = (prg_size - 0x4000) + (addr - 0xC000)
            if 0 <= off < prg_size:
                return off
        return None

    # ---------------------------------------------------------------- traversal
    visited = bytearray(prg_size)
    in_q = bytearray(prg_size)
    labels = {}          # addr -> label
    refs = {}            # target addr -> count of jsr/jmp refs
    calls = []           # (caller, target) edges
    ppu_touch = []       # (addr, reg) PPU/APU accesses from code
    io_touch = []

    def label(addr, name):
        labels.setdefault(addr, name)

    label(vec_rst & 0x3FFF | 0x8000 if vec_rst >= 0x8000 else vec_rst, "reset_entry") if False else None
    # normalize vector targets to the $8000-linear space used here:
    def norm(a):
        if a >= 0xC000:
            off = (prg_size - 0x4000) + (a - 0xC000)
            if 0 <= off < prg_size:
                return 0x8000 + off
        return a
    def nops(a):
        """Normalize an operand address to linear $8000 space (mirror view)."""
        if a >= 0xC000:
            off = (prg_size - 0x4000) + (a - 0xC000)
            if 0 <= off < prg_size:
                return 0x8000 + off
        return a

    rst_e, nmi_e, irq_e = norm(vec_rst), norm(vec_nmi), norm(vec_irq)
    label(rst_e, "reset_entry")
    label(nmi_e, "nmi_handler")
    label(irq_e, "irq_handler")

    q = [(rst_e, None), (nmi_e, None), (irq_e, None)]
    for a, _ in q:
        o = off_of(a)
        if o is not None:
            in_q[o] = 1

    def push(addr, continuation=None):
        o = off_of(addr)
        if o is None or in_q[o]:
            return
        in_q[o] = 1
        q.append((addr, continuation))

    instr_count = 0
    while q:
        addr, cont = q.pop()
        o = off_of(addr)
        if o is None or visited[o]:
            continue
        d = decode(prg, o, 0x8000)
        visited[o] = 1
        instr_count += 1
        d["line"] = None  # filled in emit pass
        d["_cont"] = cont
        # control flow
        mnem, mode = d["mnem"], d.get("mode")
        if mnem == "JMP" and mode == "abs":
            t = nops(d["operand"])
            push(t)
            refs[t] = refs.get(t, 0) + 1
            calls.append((addr, t))
        elif mnem == "JSR":
            t = nops(d["operand"])
            push(t)
            refs[t] = refs.get(t, 0) + 1
            calls.append((addr, t))
            push(addr + d["size"])   # RTS returns here (conservative)
        elif mode == "rel":
            push(d["target"])
            push(addr + d["size"])   # fall-through
        elif mnem in ("RTS", "RTI", "BRK"):
            pass  # end of path
        elif mnem == "JMP":
            pass  # JMP (abs/ind) — no fall-through; target pushed above (abs) or annotate-only (ind)
        elif mnem != "JSR":
            push(addr + d["size"])   # straight-line fall-through
        # (JSR fall-through = return address, pushed above)
        # annotate operand touches
        note = annotate(d)
        if note:
            (ppu_touch if note.startswith("PPU") else io_touch).append((addr, note))
        # store for emit
        d["_off"] = o
        INSTRS.append(d)

    # ---------------------------------------------------------------- pass 2:
    # Jump tables / computed entry points: scan data regions for 16-bit LE
    # pointers into code space; traverse from unvisited targets.  Repeat until
    # no new code is found (tables can point at tables).
    table_hits = 0
    for round_no in range(0 if args.no_tables else 4):
        new = 0
        for o in range(prg_size):
            if visited[o]:
                continue
            if o + 1 >= prg_size:
                break
            ptr = prg[o] | (prg[o + 1] << 8)
            if not (0x8000 <= ptr <= 0xFFFF):
                continue
            t = nops(ptr)
            to = off_of(t)
            if to is None or visited[to]:
                continue
            # candidate: only accept if the target looks like code start —
            # require the byte AFTER a plausible instruction stream... keep it
            # simple: accept all, but record provenance
            in_q[to] = 1
            q.append((t, "table@%04X" % (0x8000 + o)))
            table_hits += 1
        # drain the queue
        while q:
            addr, cont = q.pop()
            o = off_of(addr)
            if o is None or visited[o]:
                continue
            d = decode(prg, o, 0x8000)
            visited[o] = 1
            instr_count += 1
            d["_cont"] = cont
            d["_table"] = True
            mnem, mode = d["mnem"], d.get("mode")
            if mnem == "JMP" and mode == "abs":
                t = nops(d["operand"]); push(t)
                refs[t] = refs.get(t, 0) + 1; calls.append((addr, t))
            elif mnem == "JSR":
                t = nops(d["operand"]); push(t)
                refs[t] = refs.get(t, 0) + 1; calls.append((addr, t))
                push(addr + d["size"])
            elif mode == "rel":
                push(d["target"]); push(addr + d["size"])
            elif mnem in ("RTS", "RTI", "BRK"):
                pass
            elif mnem == "JMP":
                pass
            elif mnem != "JSR":
                push(addr + d["size"])
            note = annotate(d)
            if note:
                (ppu_touch if note.startswith("PPU") else io_touch).append((addr, note))
            d["_off"] = o
            INSTRS.append(d)
            new += 1
        if new == 0:
            break
    print("pass2: %d table candidates, %d total instructions" % (table_hits, instr_count))

    # ---------------------------------------------------------------- linear regions
    if args.linear:
        a, b = [int(x, 16) for x in args.linear.split(",")]
        n = 0
        o = a - 0x8000
        while o < b - 0x8000 and o < prg_size:
            d = decode(prg, o, 0x8000)
            d["_off"] = o
            d["_linear"] = True
            INSTRS.append(d)
            o += d["size"]
            n += 1
        print("linear %s: %d instructions" % (args.linear, n))

    # ---------------------------------------------------------------- emit
    out = args.out or (args.rom.rsplit(".", 1)[0] + "_disasm.asm")
    lines = []
    lines.append("; %s — disassembled by tools/disasm.py" % args.rom.split("/")[-1].split("\\")[-1])
    lines.append("; PRG=%d CHR=%d mapper=%d mirror=%s" % (info["prg"], info["chr"], info["mapper"], info["mirror"]))
    lines.append("; NMI=$%04X RESET=$%04X IRQ=$%04X" % (vec_nmi, vec_rst, vec_irq))
    lines.append("")
    # label table
    lines.append("; ---- entry points & called routines ----")
    for a in sorted(labels):
        lines.append(";   $%04X: %s" % (a, labels[a]))
    lines.append("; ---- most-referenced JSR/JMP targets ----")
    for t, n in sorted(refs.items(), key=lambda kv: -kv[1])[:25]:
        lines.append(";   $%04X: %d refs" % (t, n))
    lines.append("")

    # emit instructions in address order, then data gaps (linear-region
    # instructions are emitted in a trailing section instead)
    lin = [d for d in INSTRS if d.get("_linear")]
    core = [d for d in INSTRS if not d.get("_linear")]
    core.sort(key=lambda d: d["_off"])
    pos = 0
    data_buf = []
    def flush_data():
        if data_buf:
            lines.append("; --- data $%04X (%d bytes) ---" % (0x8000 + data_buf[0][0], len(data_buf)))
            for i in range(0, len(data_buf), 16):
                chunk = data_buf[i:i+16]
                hx = " ".join("%02X" % b for _, b in chunk)
                lines.append(";   $%04X: %s" % (0x8000 + chunk[0][0], hx))
            data_buf.clear()

    if lin:
        lines.append("")
        lines.append("; ==== linear sweep %s (manual/code-region inspection) ====" % args.linear)
        for d in sorted(lin, key=lambda d: d["_off"]):
            hx = " ".join("%02X" % b for b in d["bytes"])
            opnd = fmt_operand(d)
            note = annotate(d)
            lines.append("  %04X: %-6s %-16s %s%s" % (d["addr"], d["mnem"], hx, opnd, ("; " + note) if note else ""))
    lab_by_off = {off_of(a): n for a, n in labels.items() if off_of(a) is not None}
    ref_by_off = {off_of(t): n for t, n in refs.items() if off_of(t) is not None}
    for d in core:
        o = d["_off"]
        while pos < o:
            data_buf.append((pos, prg[pos]))
            pos += 1
        flush_data()
        addr = d["addr"]
        pre = ""
        if o in lab_by_off:
            pre += "%s:\n" % lab_by_off[o]
        if o in ref_by_off:
            pre += "sub_%04X = *  ; %d refs\n" % (addr, ref_by_off[o]) if o not in lab_by_off else ""
        hx = " ".join("%02X" % b for b in d["bytes"])
        d2 = dict(d)
        if d.get("mode") in ("abs","ax","ay","ind") and d["operand"] >= 0xC000:
            d2["operand"] = nops(d["operand"])
        if d.get("mode") == "rel":
            d2["target"] = d["target"]  # branches computed in linear space already
        opnd = fmt_operand(d2)
        note = annotate(d)
        cmt = ("; " + note) if note else ""
        tail = ""
        if d["mnem"] == "JSR" or (d["mnem"] == "JMP" and d.get("mode") == "abs"):
            t = nops(d["operand"])
            tail = "   ; -> $%04X%s" % (t, " (%s)" % labels[t] if t in labels else "")
        lines.append("%s  %s%-16s %s %-14s %s%s" % (pre, "%04X:" % addr, d["mnem"], hx, opnd, cmt, tail))
        pos = o + d["size"]
    flush_data()

    open(out, "w").write("\n".join(lines) + "\n")
    print("wrote %s (%d lines, %d instructions)" % (out, len(lines), instr_count))

    if args.map:
        m = []
        m.append("ENTRY POINTS")
        for a in sorted(labels):
            m.append("  $%04X %s" % (a, labels[a]))
        m.append("")
        m.append("MOST-REFERENCED ROUTINES (JSR/JMP targets)")
        for t, n in sorted(refs.items(), key=lambda kv: -kv[1])[:30]:
            m.append("  $%04X %d refs" % (t, n))
        m.append("")
        m.append("CALL GRAPH EDGES (first 60)")
        for c, t in calls[:60]:
            m.append("  $%04X -> $%04X" % (c, t))
        m.append("")
        m.append("PPU TOUCHPOINTS (%d)" % len(ppu_touch))
        seen = {}
        for a, n in ppu_touch:
            seen.setdefault(n, []).append(a)
        for n in sorted(seen):
            m.append("  %s: %d hits, first $%04X" % (n, len(seen[n]), seen[n][0]))
        m.append("")
        m.append("IO/APU TOUCHPOINTS (%d)" % len(io_touch))
        seen = {}
        for a, n in io_touch:
            seen.setdefault(n, []).append(a)
        for n in sorted(seen):
            m.append("  %s: %d hits, first $%04X" % (n, len(seen[n]), seen[n][0]))
        open(args.map, "w").write("\n".join(m) + "\n")
        print("wrote %s" % args.map)

INSTRS = []  # module-level list used by main() traversal

if __name__ == "__main__":
    main()