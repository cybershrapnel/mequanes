#!/usr/bin/env python3
"""pxdump.py — print exact RGB of a vertical pixel column (or horizontal row)
from a raw framebuffer.

Usage: python tools/pxdump.py <raw> <x> <y0> <y1>          (vertical column)
       python tools/pxdump.py <raw> --row <y> <x0> <x1>     (horizontal row)
Raw format: 11-byte header + 256*240 pixels x 4 bytes (A,R,G,B).
"""
import sys
from pathlib import Path

raw = Path(sys.argv[1]).read_bytes()
HDR = 11
W = 256
if len(sys.argv) > 2 and sys.argv[2] == "--row":
    y = int(sys.argv[3]); x0 = int(sys.argv[4]); x1 = int(sys.argv[5])
    cells = []
    for x in range(x0, x1 + 1):
        o = HDR + (y * W + x) * 4
        a, r, g, b = raw[o], raw[o + 1], raw[o + 2], raw[o + 3]
        cells.append(f"{x:3d}:({r:3d},{g:3d},{b:3d})")
    # print compact: one entry per line, but also an 8px-block summary
    print(" | ".join(cells))
    print("8px blocks:", end=" ")
    for bx in range(0, 256, 8):
        if not (x0 <= bx <= x1):
            continue
        o = HDR + (y * W + bx) * 4
        r0, g0, b0 = raw[o + 1], raw[o + 2], raw[o + 3]
        print(f"{bx // 8}:({r0},{g0},{b0})", end=" ")
    print()
else:
    x = int(sys.argv[2])
    y0 = int(sys.argv[3]); y1 = int(sys.argv[4])
    for y in range(y0, y1 + 1):
        o = HDR + (y * W + x) * 4
        a, r, g, b = raw[o], raw[o + 1], raw[o + 2], raw[o + 3]
        print(f"y={y:3d}  ({r:3d},{g:3d},{b:3d})  a={a}")