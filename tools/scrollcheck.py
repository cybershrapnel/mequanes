#!/usr/bin/env python3
"""scrollcheck.py: measure the horizontal scroll shift between two raw NES
framebuffers captured by gui.gdscreenshot(true)  (11-byte header + 256*240*4).

Usage:  python tools/scrollcheck.py frameA.raw frameB.raw

For a center scanline it prints the match % at each candidate horizontal shift
and the best one.  scroll.nes scrolls 1 px/frame, so two frames 10 apart should
give BEST shift = 10 (a smooth scroll).  An 8px-jump (coarse-only) scroll would
instead peak at a multiple of 8 or 0.
"""
import sys

W, H, BPP, HDR = 256, 240, 4, 11


def load(path):
    with open(path, 'rb') as f:
        return f.read()[HDR:]


def px(buf, x, y):
    o = (y * W + x) * BPP
    return buf[o:o + BPP]


def main():
    a = load(sys.argv[1])
    b = load(sys.argv[2])
    y = 120
    print("comparing %s vs %s on row y=%d" % (sys.argv[1], sys.argv[2], y))
    best_d, best = None, -1.0
    for d in range(0, 25):
        m = t = 0
        for x in range(16, 233):
            if px(b, x, y) == px(a, x + d, y):
                m += 1
            t += 1
        frac = m / t
        if frac > best:
            best, best_d = frac, d
        print("  shift %2d: %5.1f%%" % (d, frac * 100))
    print("BEST shift = %d px (%.1f%% match)" % (best_d, best * 100))


if __name__ == "__main__":
    main()