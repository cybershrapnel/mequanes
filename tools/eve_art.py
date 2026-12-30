#!/usr/bin/env python3
"""eve_art.py — author Eve's sprites as ASCII art, emit planar CHR .byte lines
+ expected per-color pixel counts (so FCEUX/nesemu verification is computed,
never eyeballed — skill rule).

Color letters map to (sprite-palette, color-index):
  pal0 (OAM attr bit0=0, RAM $3F11/$3F12/$3F13):  R=red  S=skin  W=white
  pal1 (OAM attr bit0=1, RAM $3F15/$3F16/$3F17):  B=blue P=purple G=green
  '.' = transparent (color 0)

Tile layout: the sprite is split into 8x8 tiles; each tile carries ONE attr
byte (one palette), so a tile may only use that palette's letters. The tool
checks this and reports clashes.

Usage:  python tools/eve_art.py            -> prints CHR .byte lines + counts
        (edit EVE_IDLE below to change art)
"""
import sys

# ---- palette letter -> (which palette 0/1, color index 1/2/3) ----
LETTER = {
    'R': (0, 1), 'S': (0, 2), 'W': (0, 3),   # pal0: red / skin / white
    'B': (1, 1), 'P': (1, 2), 'G': (1, 3),   # pal1: blue / purple / green
    '.': None,
}
# which palette each 8px tile-row belongs to (head=0, body=1)
ROW_PAL = None  # set per-sprite

# ---- Eve idle, front-facing, 16 wide x 24 tall ----
# head rows 0-7 (pal0: R/S/W), body rows 8-23 (pal1: B/P/G)
EVE_IDLE = [
    "....RRRRRRRR....",  # 0  hair top
    "...RRRRRRRRRR...",  # 1  hair
    "..RRRRRRRRRRRR..",  # 2  hair + pigtail roots
    ".RRR.SSSSSS.RRR.",  # 3  pigtails + face top
    ".RR.SSSSSSSS.RR.",  # 4  pigtails + face
    ".RR.SSRSSRSS.RR.",  # 5  glowing RED eyes (R on skin)
    ".RR.SSSSSSSS.RR.",  # 6  face
    "..R...SSSS...R..",  # 7  chin + pigtail tips
    "....PPPPPPPP....",  # 8  purple top (NCZ suggested later)
    "...PPPPPPPPPP...",  # 9  top
    "...PPPPPPPPPP...",  # 10 top
    "...PPPPPPPPPP...",  # 11 top
    "....PPPPPPPP....",  # 12 waist
    "...BBBBBBBBBB...",  # 13 blue cheer skirt
    "..BBBBBBBBBBBB..",  # 14 skirt flare
    "..BBBBBBBBBBBB..",  # 15 skirt
    "..BBBBBBBBBBBB..",  # 16 skirt hem
    "...GG......GG...",  # 17 green boots (two legs)
    "...GG......GG...",  # 18 boots
    "...GG......GG...",  # 19 boots
    "...GG......GG...",  # 20 boots
    "..GGGG....GGGG..",  # 21 boot flare
    "..GGGG....GGGG..",  # 22 boot soles
    "................",  # 23 (stand gap)
]

TILE_PAL = [[0]*3 for _ in range(1)]  # placeholder


def tile_rows(spr, tr, tc):
    """Extract the 8x8 char grid for tile at (tile-row tr, tile-col tc)."""
    r0, c0 = tr*8, tc*8
    return [spr[r0+r][c0:c0+8] for r in range(8)]


def pal_of_row(tr):
    return 0 if tr == 0 else 1   # head tile-row -> pal0, else pal1


def encode_tile(grid, pal):
    """8x8 char grid -> 16 planar bytes (plane0 rows 0-7, then plane1 rows)."""
    p0 = []
    p1 = []
    clash = None
    for row in grid:
        b0 = b1 = 0
        for x, ch in enumerate(row):
            m = LETTER.get(ch)
            if m is None:
                continue
            wpal, ci = m
            if wpal != pal:
                clash = (ch, wpal, pal)
            bit = 1 << (7 - x)
            if ci & 1:
                b0 |= bit
            if ci & 2:
                b1 |= bit
        p0.append(b0)
        p1.append(b1)
    return p0 + p1, clash


def counts(spr):
    from collections import Counter
    c = Counter(ch for row in spr for ch in row if ch != '.')
    return c


def main():
    spr = EVE_IDLE
    H, W = len(spr), len(spr[0])
    assert W == 16, f"width {W} != 16"
    assert H % 8 == 0, f"height {H} not multiple of 8"
    print(f"; --- Eve idle sprite: {W}x{H} = {(H//8)*2} tiles ---")
    total = {}
    tile_idx = 0
    for tr in range(H//8):
        pal = pal_of_row(tr)
        for tc in range(2):
            grid = tile_rows(spr, tr, tc)
            data, clash = encode_tile(grid, pal)
            if clash:
                print(f"; !! CLASH tile({tr},{tc}) pal{pal}: letter {clash[0]} wants pal{clash[1]}")
            print(f"; tile {tile_idx} (row {tr} col {tc}, attr{pal}):")
            hexes = ", ".join(f"#{b:02X}" for b in data)
            print(f"    .byte {hexes}")
            # per-tile counts
            from collections import Counter
            cc = Counter(ch for row in grid for ch in row if ch != '.')
            for ch, n in sorted(cc.items()):
                total[ch] = total.get(ch, 0) + n
            tile_idx += 1
    print(";")
    print("; expected non-transparent pixel counts (verify vs render):")
    name = {'R':'red','S':'skin','W':'white','B':'blue','P':'purple','G':'green'}
    for ch, n in sorted(total.items()):
        print(f";   {name.get(ch,ch)} ({ch}): {n}")
    print(f";   TOTAL non-transparent: {sum(total.values())}")


if __name__ == '__main__':
    main()