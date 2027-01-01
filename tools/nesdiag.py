#!/usr/bin/env python3
"""nesdiag.py — reusable NES diagnostic session (mequanes tool).

Every verification keeps needing the same scaffold: boot a ROM, run frames with
per-frame input control, then read zero-page / OAM / nametable / pixels.  This
packages that scaffold as a reusable library so the throwaway diag_*.py scripts
are never hand-written again — plus a thin CLI for quick one-off checks.

Library use:
    import sys; sys.path.insert(0, "tools")
    from nesdiag import NesSession
    s = NesSession("rom/build/defender.nes")
    s.run(5)                                    # boot into the title
    s.zp(0x1D)                                  # -> GSTATE
    s.run(6, input_fn=lambda f: 0x08)           # hold Start (nesemu bit3)
    s.poke(0x1C, 1)                             # force LIVES = 1
    s.sprite(0)                                 # -> {'y','tile','attr','x'}
    s.nt_range(0x218C, 8)                       # nametable bytes
    s.count_pixels(96, 104, 90, 165)            # non-black pixels in a box

CLI use:
    python tools/nesdiag.py <rom> --frames 60 [--hold MASK]
         [--oam] [--zp ADDR]... [--nt ADDR N] [--box Y0 Y1 X0 X1]
"""
import sys, os, argparse
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from nesemu import Bus, CPU, parse_ines, FRAME_CYCLES, VBLANK_START, load_palette

try:
    from nesemu import nt_phys
    _NT0 = nt_phys(0)
except ImportError:
    _NT0 = 0


class NesSession:
    """Boot a ROM and drive it frame by frame, exposing live state."""

    def __init__(self, rom_path):
        self.path = rom_path
        prg, chr_rom, mirror = parse_ines(rom_path)
        self.bus = Bus(prg, chr_rom, mirror)
        self.cpu = CPU(self.bus)
        self.bus.cpu = self.cpu
        self.cpu.reset()
        self.frame = 0
        self._cyc = 0
        self._in_vblank = False

    # ---- execution ----
    def _frame(self, buttons):
        self.bus.ppu.joy1 = buttons
        cost = self.cpu.step()
        self._cyc += cost
        if self._cyc >= FRAME_CYCLES:
            self._cyc -= FRAME_CYCLES
            self.frame += 1
        vb = VBLANK_START <= self._cyc < FRAME_CYCLES
        if vb and not self._in_vblank:
            if self.bus.ppu.ctrl & 0x80:
                cpu_nmi = self.cpu
                cpu_nmi.nmi_pending = True
        self._in_vblank = vb
        self.bus.cyc_in_frame = self._cyc

    def run(self, nframes, input_fn=None):
        """Advance nframes.  input_fn(frame)->button-mask gives per-frame input.
        NB: _frame steps the CPU ONE instruction, so this loops until the frame
        counter actually reaches target (a frame is ~29780 cycles / thousands of
        step() calls) — it must NOT be a single _frame per requested frame."""
        target = self.frame + nframes
        while self.frame < target:
            self._frame(input_fn(self.frame) if input_fn else 0)

    def reset(self):
        self.cpu.reset()
        self.frame = 0
        self._cyc = 0
        self._in_vblank = False

    # ---- RAM / zero page ----
    @property
    def ram(self):
        return self.bus.ram

    def zp(self, addr):
        return self.bus.ram[addr]

    def poke(self, addr, val):
        self.bus.ram[addr] = val & 0xFF

    # ---- OAM ----
    # This codebase's slot layout (nesemu.py + platform/defender): +0=Y +1=tile
    # +2=attr +3=X  (NOT the raw-hardware Y,X,tile,attr order).
    def sprite(self, n):
        o = self.bus.ppu.oam
        b = n * 4
        return {"y": o[b], "tile": o[b + 1], "attr": o[b + 2], "x": o[b + 3]}

    def sprites(self, count=8):
        return [self.sprite(i) for i in range(count)]

    def active_sprites(self, count=64):
        out = []
        for i in range(count):
            sp = self.sprite(i)
            if 0 < sp["y"] < 240:
                out.append((i, sp))
        return out

    # ---- nametable ----
    def nt(self, addr):
        return self.bus.ppu.nt[_NT0][addr & 0x3FF]

    def nt_range(self, base, n):
        return [self.nt(base + i) for i in range(n)]

    # ---- pixels ----
    def render(self):
        return self.bus.ppu.render(load_palette())

    def count_pixels(self, y0, y1, x0, x1):
        px = self.render()
        n = 0
        for y in range(y0, y1):
            for x in range(x0, x1):
                i = (y * 256 + x) * 3
                if px[i] or px[i + 1] or px[i + 2]:
                    n += 1
        return n

    # ---- palette ----
    def pal(self, addr):
        return self.bus.ppu.palram[addr & 0x1F]


def main():
    ap = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("rom")
    ap.add_argument("--frames", type=int, default=5)
    ap.add_argument("--hold", type=lambda x: int(x, 0), default=0,
                    help="nesemu joy1 button mask held every frame")
    ap.add_argument("--oam", action="store_true", help="dump the first 8 sprites")
    ap.add_argument("--zp", action="append", type=lambda x: int(x, 0), default=[],
                    help="read a zero-page address (repeatable)")
    ap.add_argument("--nt", nargs=2, type=lambda x: int(x, 0), action="append",
                    default=[], metavar=("ADDR", "N"), help="read N nametable bytes")
    ap.add_argument("--box", nargs=4, type=int, metavar=("Y0", "Y1", "X0", "X1"),
                    help="count non-black pixels in a box")
    ap.add_argument("--ascii", action="store_true", help="print the frame as ASCII")
    a = ap.parse_args()

    s = NesSession(a.rom)
    s.run(a.frames, input_fn=lambda f: a.hold)
    print("frames run: %d" % s.frame)
    for addr in a.zp:
        print("  ZP $%04X = $%02X (%d)" % (addr, s.zp(addr), s.zp(addr)))
    if a.oam:
        for i, sp in enumerate(s.sprites(8)):
            if sp["y"] or sp["x"]:
                print("  sprite %d: y=%d tile=$%02X attr=$%02X x=%d"
                      % (i, sp["y"], sp["tile"], sp["attr"], sp["x"]))
    for addr, n in a.nt:
        print("  NT $%04X..%04X: %s" % (addr, addr + n - 1,
              " ".join("%02X" % b for b in s.nt_range(addr, n))))
    if a.box:
        y0, y1, x0, x1 = a.box
        print("  non-black pixels in box [%d,%d)x[%d,%d): %d"
              % (y0, y1, x0, x1, s.count_pixels(y0, y1, x0, x1)))
    if a.ascii:
        from nesemu import ascii_frame
        print(ascii_frame(s.render()))


if __name__ == "__main__":
    main()