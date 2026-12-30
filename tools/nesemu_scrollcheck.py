#!/usr/bin/env python3
"""nesemu_scrollcheck.py: verify nesemu's renderer applies the $2005 scroll.

Runs nesemu on scroll.nes, then compares two frames N apart on a center scanline
using the same shift-matching method as scrollcheck.py (b[x] == a[x+d]).
scroll.nes scrolls 1 px/frame, so frames 10 apart should give BEST shift = 10 --
proving nesemu offsets the BG by the scroll value.  A coarse-only 8px-jump scroll
would instead peak at a multiple of 8 or 0.
"""
import sys, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
import nesemu

W = 256


def main():
    rom = os.path.join(ROOT, "rom", "build", "scroll.nes")
    outdir = os.path.join(ROOT, "rom", "build", "scrollcheck_frames")
    N = 40           # frames to simulate
    A, B = 10, 20    # two frames 10 apart
    captured, paths, cpu, bus = nesemu.run(rom, N, outdir)
    print("nesemu scroll check: %s" % rom)
    print("simulated %d frames, captured %d, bad opcodes: %s"
          % (N, len(captured), sorted(hex(b) for b in cpu.bad_ops)))
    missing = [f for f in (A, B) if f not in captured]
    if missing:
        print("ERROR: frames %s not captured (have %s)"
              % (missing, sorted(captured)[:5]))
        sys.exit(1)
    a = captured[A]
    b = captured[B]
    y = 120

    def px(buf, x):
        o = (y * W + x) * 3
        return buf[o:o + 3]

    best_d, best = None, -1.0
    for d in range(0, 25):
        m = t = 0
        for x in range(16, 233):
            if px(b, x) == px(a, x + d):
                m += 1
            t += 1
        frac = m / t
        if frac > best:
            best, best_d = frac, d
        print("  shift %2d: %5.1f%%" % (d, frac * 100))
    print("BEST shift = %d px (%.1f%% match)  [frames %d vs %d]"
          % (best_d, best * 100, A, B))
    print("nesemu PPU scroll_x=%d scroll_y=%d (end state)"
          % (bus.ppu.scroll_x, bus.ppu.scroll_y))


if __name__ == "__main__":
    main()