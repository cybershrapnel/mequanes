#!/usr/bin/env python3
"""Analyze FCEUX gui.gdscreenshot raw dump: 11-byte header + 256x240x4 pixels.
Tries layout guesses, prints histogram + 8x8 dominant-color block map."""
import sys
from collections import Counter

path = sys.argv[1]
data = open(path, 'rb').read()
HDR = len(data) - 256 * 240 * 4
print(f'size={len(data)} hdr={HDR}')
px = data[HDR:]

def analyze(off, order, label):
    # order: 'rgb' -> bytes (r,g,b,a); 'bgr' -> (b,g,r,a)
    hist = Counter()
    W, H = 256, 240
    for y in range(H):
        for x in range(W):
            i = off + (y * W + x) * 4
            if order == 'rgb':
                r, g, b = px[i], px[i+1], px[i+2]
            else:
                b, g, r = px[i], px[i+1], px[i+2]
            hist[(r >> 4, g >> 4, b >> 4)] += 1
    top = hist.most_common(12)
    print(f'\n== {label} (off={off}, order={order}) ==')
    for c, n in top:
        print(f'  #{c[0]:X}{c[1]:X}{c[2]:X}  {n}')
    # block map with top-16
    keys = [c for c, _ in hist.most_common(16)]
    idx = {c: '0123456789abcdef'[i] for i, c in enumerate(keys)}
    print('  block map (8x8, 16 colors):')
    for by in range(0, H, 8):
        row = ''
        for bx in range(0, W, 8):
            bh = Counter()
            for y in range(by, by + 8):
                for x in range(bx, bx + 8):
                    i = off + (y * W + x) * 4
                    if order == 'rgb':
                        r, g, b = px[i], px[i+1], px[i+2]
                    else:
                        b, g, r = px[i], px[i+1], px[i+2]
                    bh[(r >> 4, g >> 4, b >> 4)] += 1
            dom = bh.most_common(1)[0][0]
            row += idx.get(dom, '.')
        print('  ' + row)
    return top

print('first 32 px bytes:', px[:32].hex(' '))
analyze(0, 'rgb', 'A: start, RGB order')
analyze(1, 'rgb', 'B: +1, RGB order')
analyze(0, 'bgr', 'C: start, BGR order')