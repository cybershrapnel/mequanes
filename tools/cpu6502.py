#!/usr/bin/env python3
"""cpu6502.py — 6502 debugger for mequanes (step / breakpoints / live disasm).

The "better debug tools" piece: single-step the CPU, set breakpoints, and read
live disassembly at the program counter — all on top of nesemu so the system
(cycles, PPU, NMI) advances correctly while you step.

Library use:
    from cpu6502 import Cpu6502
    d = Cpu6502("rom/build/defender.nes")
    d.run_frames(5)                 # boot into the title (frame-level)
    d.set_bp(0xC6A0)                # break here
    d.state()                       # {'a','x','y','sp','pc','steps','flags',...}
    d.disasm()                      # live disasm at PC (uses disasm.py's table)
    d.step()                        # ONE instruction (+ system advance)
    d.run_until_bp()                # step until a breakpoint hits

CLI use:
    python tools/cpu6502.py <rom> --frames 5 --disasm 8      # boot, disasm at PC
    python tools/cpu6502.py <rom> --frames 5 --step 20       # boot, step 20 instrs
    python tools/cpu6502.py <rom> --bp 0xC6A0 --run          # run until breakpoint
"""
import sys, os, argparse
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nesdiag import NesSession
import disasm as D

# status-register bit order, most-significant first: N V U B D I Z C
FLAG_ORDER = [(0x80, "N"), (0x40, "V"), (0x20, "U"), (0x10, "B"),
              (0x08, "D"), (0x04, "I"), (0x02, "Z"), (0x01, "C")]


class Cpu6502:
    """6502 debugger wrapping a NesSession: step, breakpoints, live disasm."""

    def __init__(self, rom, session=None):
        self.s = session if session is not None else NesSession(rom)
        self.cpu = self.s.cpu
        self.breakpoints = set()
        self.hold = 0                      # controller mask applied while stepping
        info, self._prg, _full = D.load_rom(rom)
        self._prg_size = info["prg"]

    # ---- state ----
    def state(self):
        c = self.cpu
        return {"a": c.a, "x": c.x, "y": c.y,
                "sp": c.sp, "sp_abs": 0x100 + c.sp,
                "pc": c.pc, "steps": c.steps,
                "flags": c.flags,
                "flags_str": "".join(ch for bit, ch in FLAG_ORDER if c.flags & bit)}

    # ---- execution ----
    def step(self):
        """Execute ONE instruction (system/cycles/NMI advance too)."""
        self.s._frame(self.hold)
        return self.state()

    def run(self, nsteps):
        for _ in range(nsteps):
            if self.cpu.pc in self.breakpoints:
                break
            self.s._frame(self.hold)
        return self.state()

    def run_until_bp(self, max_steps=500000):
        n = 0
        while n < max_steps:
            if self.cpu.pc in self.breakpoints:
                break
            self.s._frame(self.hold)
            n += 1
        return {"steps": n, "hit": self.cpu.pc in self.breakpoints,
                "state": self.state()}

    def run_frames(self, nframes, input_fn=None):
        """Frame-level run (to reach a game state before stepping)."""
        self.s.run(nframes, input_fn=input_fn)
        return self.state()

    # ---- breakpoints ----
    def set_bp(self, addr):
        self.breakpoints.add(addr & 0xFFFF)

    def del_bp(self, addr):
        self.breakpoints.discard(addr & 0xFFFF)

    def bp_list(self):
        return sorted("0x%04X" % a for a in self.breakpoints)

    # ---- disassembly ----
    def _addr_to_off(self, addr):
        if addr < 0x8000 or self._prg_size == 0:
            return None                       # RAM / IO / CHR — not PRG code
        return (addr - 0x8000) % self._prg_size

    def disasm(self, addr=None, count=1):
        """Disassemble `count` instructions starting at addr (default: PC)."""
        a = self.cpu.pc if addr is None else (addr & 0xFFFF)
        out = []
        for _ in range(count):
            off = self._addr_to_off(a)
            if off is None or off >= len(self._prg):
                out.append({"addr": a, "mnem": ".??? ", "operand": "",
                            "bytes": [], "text": "???  (not PRG code)", "note": ""})
                break
            d = D.decode(self._prg, off, 0x8000)
            operand = D.fmt_operand(d)
            note = D.annotate(d)
            text = ("%s %s" % (d["mnem"], operand)).strip()
            if note:
                text += "  ;%s" % note
            out.append({"addr": d["addr"], "mnem": d["mnem"], "operand": operand,
                        "bytes": d.get("bytes", []), "text": text, "note": note})
            a = (a + d["size"]) & 0xFFFF
        return out


def _fmt_state(st):
    return ("A=$%02X X=$%02X Y=$%02X SP=$%02X(%d) PC=$%04X flags=%s steps=%d"
            % (st["a"], st["x"], st["y"], st["sp"], st["sp_abs"], st["pc"],
               st["flags_str"], st["steps"]))


def main():
    ap = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("rom")
    ap.add_argument("--frames", type=int, default=0, help="run N frames first")
    ap.add_argument("--hold", type=lambda x: int(x, 0), default=0)
    ap.add_argument("--bp", action="append", type=lambda x: int(x, 0), default=[])
    ap.add_argument("--step", type=int, default=0, help="step N instructions")
    ap.add_argument("--run", action="store_true", help="run until breakpoint")
    ap.add_argument("--disasm", type=int, default=0, help="disasm N at PC")
    a = ap.parse_args()

    d = Cpu6502(a.rom)
    for bp in a.bp:
        d.set_bp(bp)
    if a.frames:
        d.run_frames(a.frames, input_fn=lambda f: a.hold)
        print("after %d frames: %s" % (a.frames, _fmt_state(d.state())))
    if a.run:
        r = d.run_until_bp()
        print("ran %d steps, breakpoint %s: %s"
              % (r["steps"], "HIT" if r["hit"] else "not hit", _fmt_state(r["state"])))
    if a.step:
        for i in range(a.step):
            st = d.step()
            dis = d.disasm(count=1)[0]
            print("%3d  %s\n     > %s" % (i + 1, _fmt_state(st), dis["text"]))
    if a.disasm:
        st = d.state()
        print("PC=$%04X  %s" % (st["pc"], _fmt_state(st)))
        for ins in d.disasm(count=a.disasm):
            mark = ">>" if ins["addr"] == st["pc"] else "  "
            print("%s $%04X: %-24s %s" % (mark, ins["addr"],
                  " ".join("%02X" % b for b in ins["bytes"]), ins["text"]))


if __name__ == "__main__":
    main()