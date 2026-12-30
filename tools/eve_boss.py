# tools/eve_boss.py — M8 boss art + HP-bar segment + font glyphs G/C/L.
# Prints CHRDATA .byte lines for tiles 65-77 plus computed pixel counts for
# the test harness. Boss = 24x24 demon crawler in pal1 (B blue / P purple /
# G green — same palette language as the 2x2 crawler), 3x3 = tiles 66-74.
# Tile 65 = solid-white HP-bar segment (BG pal0 cid1). Glyphs: G copied from
# the platformer font (verified in-game), C/L drawn in the blocky E style.
import sys

BOSS = [
    ".....BB........BB.......",  # 0  horn tips
    "....BBBB........BBBB....",  # 1  horn bases
    "....BPPPPPPPPPPPPPPB....",  # 2  head top
    "...BPPPPPPPPPPPPPPPPB...",  # 3
    "..BPPPPPPPPPPPPPPPPPPB..",  # 4
    "..BPPPPPPPPPPPPPPPPPPB..",  # 5
    "..BPPGGGPPPPPPPPGGGPPB..",  # 6  eyes
    "..BPPGGGPPPPPPPPGGGPPB..",  # 7
    "..BPPGGGPPPPPPPPGGGPPB..",  # 8
    "..BPPPPPPPPPPPPPPPPPPB..",  # 9
    "..BPPPPPPBBBBBBPPPPPPB..",  # 10 mouth
    "..BPPPPPPPPPPPPPPPPPPB..",  # 11
    "..BPPPPPPPPPPPPPPPPPPB..",  # 12
    "...BPPPPPPPPPPPPPPPPB...",  # 13
    "....BPPPPPPPPPPPPPPB....",  # 14
    ".....BPPPPPPPPPPPPB.....",  # 15
    "......BPPPPPPPPPPB......",  # 16
    ".......BPPPPPPPPB.......",  # 17
    "......BBBB....BBBB......",  # 18 legs
    "......BBBB....BBBB......",  # 19
    ".....BBBBBB..BBBBBB.....",  # 20 feet
    ".....BBBBBB..BBBBBB.....",  # 21
    "........................",  # 22
    "........................",  # 23
]

LETTER = {
    'B': (1, 1), 'P': (1, 2), 'G': (1, 3),   # pal1: blue / purple / green
    '.': None,
}

def encode_tile(grid):
    p0, p1 = [], []
    for row in grid:
        b0 = b1 = 0
        for x, ch in enumerate(row):
            m = LETTER.get(ch)
            if m is None:
                continue
            wpal, ci = m
            assert wpal == 1, f"letter {ch} outside pal1"
            bit = 1 << (7 - x)
            if ci & 1:
                b0 |= bit
            if ci & 2:
                b1 |= bit
        p0.append(b0)
        p1.append(b1)
    return p0 + p1

def px(tiles_bytes):
    """opaque px across a list of 16-byte tiles (either plane set)"""
    n = 0
    for t in tiles_bytes:
        for r in range(8):
            for c in range(8):
                bit = 7 - c
                if ((t[r] >> bit) & 1) or ((t[8+r] >> bit) & 1):
                    n += 1
    return n

def color_counts(tiles_bytes):
    """per-letter pixel counts straight from the grid"""
    from collections import Counter
    return Counter(ch for row in BOSS for ch in row if ch != '.')

def main():
    assert len(BOSS) == 24, f"{len(BOSS)} rows != 24"
    for i, row in enumerate(BOSS):
        assert len(row) == 24, f"row {i} is {len(row)} wide != 24"

    tiles = []
    for tr in range(3):
        for tc in range(3):
            grid = [BOSS[tr*8+r][tc*8:tc*8+8] for r in range(8)]
            tiles.append(encode_tile(grid))
    cc = color_counts(tiles)
    print("; ---- M8 boss: tile 65 = HP-bar segment (solid white, BG pal0) ----")
    bar = []
    for r in range(8):
        bar.append(0xFF)
    for r in range(8):
        bar.append(0x00)
    print("; tile 65: bar segment")
    for i in range(0, 16, 8):
        print("  .byte " + ",".join("$%02X" % b for b in bar[i:i+8]))
    print("; ---- M8 boss: tiles 66-74 (3x3 = 24x24, pal1 B/P/G) ----")
    for i, t in enumerate(tiles):
        print("; tile %d: boss r%d c%d" % (66+i, i//3, i%3))
        print("  .byte " + ",".join("$%02X" % b for b in t[:8]))
        print("  .byte " + ",".join("$%02X" % b for b in t[8:]))
    print("; ---- M8 glyphs: 75=G (platformer verbatim) 76=C 77=L (blocky E style) ----")
    glyphs = {
        75: [0x3E,0x41,0x40,0x5E,0x41,0x41,0x3E,0x00],  # G platformer
        76: [0x7F,0x40,0x40,0x40,0x40,0x40,0x7F,0x00],  # C
        77: [0x40,0x40,0x40,0x40,0x40,0x40,0x7F,0x00],  # L
    }
    for idx in (75, 76, 77):
        g = glyphs[idx]
        print("; tile %d" % idx)
        print("  .byte " + ",".join("$%02X" % b for b in g))
        print("  .byte " + ",".join("$00" for _ in range(8)))
    # ---- computed counts for tests ----
    print("; ---- counts ----")
    print("; boss total opaque px:", px(tiles))
    print("; boss B/P/G grid counts:", dict(cc))
    print("; bar segment white px: 64")
    # glyph white px (plane0 bits)
    for idx in (75, 76, 77):
        g = glyphs[idx]
        n = sum(bin(b).count("1") for b in g)
        print("; glyph %d white px: %d" % (idx, n))

if __name__ == "__main__":
    main()