#!/usr/bin/env python3
"""cmpfb.py — pixel-diff a nesemu render against an FCEUX raw framebuffer.

Usage: python tools/cmpfb.py <rom.nes> <fceu.raw> [frame]

nesemu renders RGB (3 bytes/px); the FCEUX raw dump is an 11-byte header +
256*240 pixels of A,R,G,B (4 bytes/px).  The ROM scene must be static (no
animation) so any nesemu frame equals the FCEUX captured frame.  Prints the
total mismatch count plus the first 25 differing pixels.
"""
import sys
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
import nesemu  # noqa: E402

rom = sys.argv[1]
fceu_raw = sys.argv[2]
frame = int(sys.argv[3]) if len(sys.argv) > 3 else 40

outdir = os.path.join(ROOT, "rom", "build", "cmp_frames")
captured, paths, cpu, bus = nesemu.run(rom, frame, outdir)
nes_px = captured[frame] if frame in captured else captured[max(captured)]

raw = open(fceu_raw, "rb").read()
HDR = 11
if len(raw) != HDR + 256 * 240 * 4:
    print("WARN: FCEUX raw size %d (expected %d)" % (len(raw), HDR + 256 * 240 * 4))

diffs = 0
first = []
for y in range(240):
    for x in range(256):
        no = (y * 256 + x) * 3
        fo = HDR + (y * 256 + x) * 4
        n = (nes_px[no], nes_px[no + 1], nes_px[no + 2])
        f = (raw[fo + 1], raw[fo + 2], raw[fo + 3])
        if n != f:
            diffs += 1
            if len(first) < 25:
                first.append((x, y, n, f))

print("nesemu vs FCEUX [%s]: %d / %d pixel diffs" % (os.path.basename(rom), diffs, 256 * 240))
for x, y, n, f in first:
    print("  (%3d,%3d)  nes=%s  fceu=%s" % (x, y, n, f))