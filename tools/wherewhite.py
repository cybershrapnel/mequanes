#!/usr/bin/env python3
"""Fine geometry of near-white / gray pixels in a PNG: bbox + row/col profiles."""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from pngpeek import load_png

path = sys.argv[1]
w, h, nch, px = load_png(path)

def near(c, t, tol=24):
    return all(abs(c[i]-t[i]) <= tol for i in range(3))

white_rows, white_cols = {}, {}
gray_rows = {}
for y in range(h):
    for x in range(w):
        i = (y*w + x) * nch
        r, g, b = px[i], px[i+1], px[i+2]
        if near((r, g, b), (255, 255, 255)):
            white_rows[y] = white_rows.get(y, 0) + 1
            white_cols[x] = white_cols.get(x, 0) + 1
        elif near((r, g, b), (117, 117, 117), 12):
            gray_rows[y] = gray_rows.get(y, 0) + 1

print('WHITE rows (y: count):', dict(sorted(white_rows.items())))
print('WHITE cols (x: count):', dict(sorted(white_cols.items())))
print('GRAY rows (y: count):', dict(sorted(gray_rows.items())))