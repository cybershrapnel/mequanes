# tools/eve_digits.py — M6+ score HUD: CHR tiles 55-64, white digits 0-9.
# Sprite palette 0 (OAM attr 0): cid 3 = $3F13 = white.  Each digit is a 5x7
# glyph in cols 1-5, rows 1-7 of the 8x8 tile (row 0 + cols 0/6/7 clear).
# Expected white-px counts are COMPUTED from the art (skill rule: never
# hand-count) — tests/analyzers import white_count(d).
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import eve_art
from eve_art import encode_tile

GLYPHS = [
    [".###.",     # 0
     "#...#",
     "#..##",
     "#.#.#",
     "##..#",
     "#...#",
     ".###."],
    ["..#..",     # 1
     ".##..",
     "..#..",
     "..#..",
     "..#..",
     "..#..",
     ".###."],
    [".###.",     # 2
     "#...#",
     "....#",
     "...#.",
     "..#..",
     ".#...",
     "#####"],
    [".###.",     # 3
     "#...#",
     "....#",
     "..##.",
     "....#",
     "#...#",
     ".###."],
    ["...#.",     # 4
     "..##.",
     ".#.#.",
     "#..#.",
     "#####",
     "...#.",
     "...#."],
    ["#####",     # 5
     "#....",
     "####.",
     "....#",
     "....#",
     "#...#",
     ".###."],
    ["..##.",     # 6
     ".#...",
     "#....",
     "####.",
     "#...#",
     "#...#",
     ".###."],
    ["#####",     # 7
     "....#",
     "...#.",
     "..#..",
     "..#..",
     "..#..",
     "..#.."],
    [".###.",     # 8
     "#...#",
     "#...#",
     ".###.",
     "#...#",
     "#...#",
     ".###."],
    [".###.",     # 9
     "#...#",
     "#...#",
     ".####",
     "....#",
     "...#.",
     ".##.."],
]

def art(d):
    """8x8 char grid for digit d ('W' = sprite pal0 white)."""
    return ["........"] + ["." + r.replace("#", "W") + ".." for r in GLYPHS[d]]

def white_count(d):
    return sum(r.count("W") for r in art(d))

def main():
    for d in range(10):
        a = art(d)
        assert len(a) == 8 and all(len(r) == 8 for r in a), d
        data, clash = encode_tile(a, 0)
        assert clash is None, clash
        assert len(data) == 16
        print("; tile %d (M6+ digit %d, sprite pal0 white; %d px):"
              % (55 + d, d, white_count(d)))
        print("  .byte " + ",".join("$%02X" % b for b in data))
    # on-screen census reference: score digits sit at Y=16 (rows 17-24),
    # ones X=232, tens X=224, hundreds X=216; band = y16-24 x216-240.
    print("; counts: " + " ".join("%d=%d" % (d, white_count(d)) for d in range(10)))
    print("; e.g. score 10 census = count(1)+count(0) = %d+%d = %d"
          % (white_count(1), white_count(0), white_count(1) + white_count(0)))

if __name__ == "__main__":
    main()