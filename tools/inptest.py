#!/usr/bin/env python3
"""inptest.py — verify controller input moves the player sprite.

Usage: python tools/inptest.py <rom.nes> <buttons_hex> [nframes]

Runs nesemu with player-1 buttons held (see nesemu PPU bit layout:
bit0=A bit1=B bit2=Select bit3=Start bit4=Up bit5=Down bit6=Left bit7=Right),
renders nframes, and reports the bounding box of sprite (non-backdrop) pixels.
Compare across button states to confirm the D-pad moves the sprite.
"""
import sys
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
import nesemu  # noqa: E402

rom = sys.argv[1]
buttons = int(sys.argv[2], 0)
nframes = int(sys.argv[3]) if len(sys.argv) > 3 else 30

outdir = os.path.join(ROOT, "rom", "build", "inptest_frames")
captured, paths, cpu, bus = nesemu.run(rom, nframes, outdir, buttons=buttons)
px = captured[max(captured)]

W, H = 256, 240
bg = (px[0], px[1], px[2])          # corner pixel = backdrop
minx, miny, maxx, maxy = W, H, -1, -1
count = 0
for y in range(H):
    for x in range(W):
        o = (y * 256 + x) * 3
        if (px[o], px[o + 1], px[o + 2]) != bg:
            count += 1
            if x < minx: minx = x
            if x > maxx: maxx = x
            if y < miny: miny = y
            if y > maxy: maxy = y

if count == 0:
    print("buttons=$%02X frames=%d: NO sprite pixels (bg=%s)" % (buttons, nframes, bg))
else:
    print("buttons=$%02X frames=%d: sprite bbox x=[%d..%d] y=[%d..%d] (%d px) bg=%s"
          % (buttons, nframes, minx, maxx, miny, maxy, count, bg))