#!/usr/bin/env python3
"""Inspect a PNG: decode pixels (pure stdlib), report color stats + coarse map.

Usage: python tools/pngpeek.py FILE.png [--grid WxH]
Prints: size, grayscale?, top colors, and a coarse ASCII/color map of the image.
"""
import sys, zlib, struct
from collections import Counter

def load_png(path):
    data = open(path, 'rb').read()
    assert data[:8] == b'\x89PNG\r\n\x1a\n', 'not a PNG'
    pos = 8
    idat = b''
    w = h = depth = ctype = None
    while pos < len(data):
        ln = struct.unpack('>I', data[pos:pos+4])[0]
        typ = data[pos+4:pos+8]
        chunk = data[pos+8:pos+8+ln]
        if typ == b'IHDR':
            w, h, depth, ctype = struct.unpack('>IIBB', chunk[:10])
        elif typ == b'IDAT':
            idat += chunk
        elif typ == b'IEND':
            break
        pos += 12 + ln
    assert depth == 8, f'bit depth {depth} unsupported'
    nch = {0:1, 2:3, 3:1, 4:2, 6:4}[ctype]
    raw = zlib.decompress(idat)
    stride = w * nch
    out = bytearray(h * stride)
    prev = bytearray(stride)
    p = 0
    for y in range(h):
        f = raw[p]; p += 1
        line = bytearray(raw[p:p+stride]); p += stride
        if f == 1:
            for i in range(nch, stride): line[i] = (line[i] + line[i-nch]) & 255
        elif f == 2:
            for i in range(stride): line[i] = (line[i] + prev[i]) & 255
        elif f == 3:
            for i in range(stride):
                a = line[i-nch] if i >= nch else 0
                line[i] = (line[i] + ((a + prev[i]) >> 1)) & 255
        elif f == 4:
            for i in range(stride):
                a = line[i-nch] if i >= nch else 0
                b = prev[i]
                c = prev[i-nch] if i >= nch else 0
                pa, pb, pc = abs(b-c), abs(a-c), abs(a+b-2*c)
                pr = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                line[i] = (line[i] + pr) & 255
        out[y*stride:(y+1)*stride] = line
        prev = line
    return w, h, nch, out

def main():
    path = sys.argv[1]
    w, h, nch, px = load_png(path)
    print(f'{path}: {w}x{h}, {nch} channels')
    # sample colors
    cols = Counter()
    gray = grayish = 0
    for y in range(0, h, 2):
        for x in range(0, w, 2):
            i = (y*w + x) * nch
            r, g, b = px[i], px[i+1], px[i+2]
            cols[(r, g, b)] += 1
            if r == g == b: gray += 1
            if max(r,g,b) - min(r,g,b) <= 8: grayish += 1
    tot = gray + grayish
    print(f'gray-ish pixels: {tot} / {2 * ((h+1)//2) * ((w+1)//2)}')
    print('top 12 colors (rgb, count):')
    for c, n in cols.most_common(12):
        print(f'  #{c[0]:02x}{c[1]:02x}{c[2]:02x}  {n}')
    if '--map' in sys.argv:
        # coarse block map: dominant color per 8x8 block, as a hex digit index
        # into the top-color list (0-9a-f...), '.' for black
        top = [c for c, n in cols.most_common(36)]
        chars = '0123456789abcdefghijklmnopqrstuvwxyz'
        print('block map (8x8 blocks, top-36 colors):')
        for by in range(0, h, 8):
            row = ''
            for bx in range(0, w, 8):
                cc = Counter()
                for y in range(by, min(by+8, h)):
                    for x in range(bx, min(bx+8, w)):
                        i = (y*w + x) * nch
                        cc[(px[i], px[i+1], px[i+2])] += 1
                dom = cc.most_common(1)[0][0]
                if dom == (0, 0, 0):
                    row += '.'
                else:
                    try:
                        row += chars[top.index(dom)]
                    except ValueError:
                        row += '?'
            print('  ' + row)

if __name__ == '__main__':
    main()