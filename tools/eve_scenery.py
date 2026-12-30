# tools/eve_scenery.py — M6 screen variety: CHR tiles 52 (tree canopy),
# 53 (trunk), 54 (road stone). BG palette 0 (attr tables stay all-zero):
# c1 white $30, c2 green $1A, c3 dark brown $08.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import eve_art
eve_art.LETTER = {"W": (0, 1), "G": (0, 2), "B": (0, 3)}
from eve_art import encode_tile

CANOPY = [
    "...GG...",
    "..GGGG..",
    ".GGGGGG.",
    ".GGGGGG.",
    "..GGGG..",
    "...GG...",
    "........",
    "........",
]
TRUNK = [
    "...BB...",
    "...BB...",
    "...BB...",
    "...BB...",
    "...BB...",
    "...BB...",
    "...BB...",
    "...BB...",
]
STONE = [
    "WWWWWWWW",
    "WWWWWWWW",
    "WWWWWWWW",
    "WWWWWWWW",
    "WWWWWWWW",
    "WWWWWWWW",
    "WWWWWWWW",
    "WWWWWWWW",
]

for name, art, ch in (("52 (tree canopy)", CANOPY, "G"),
                      ("53 (tree trunk)", TRUNK, "B"),
                      ("54 (road stone)", STONE, "W")):
    for r in art:
        assert len(r) == 8, (name, r)
    assert len(art) == 8, name
    data, clash = encode_tile(art, 0)
    assert clash is None, clash
    n = sum(r.count(ch) for r in art)
    print("; tile %s: %s=%d" % (name, ch, n))
    print("  .byte " + ",".join("$%02X" % x for x in data))

# on-screen expectations (NT0 only is displayed — clouds census proved it):
# road = row 27 full width = 256x8 = 2048 white px (band y216-223)
# canopy box (col*8, y200-207): 24 green/tree; trunk box (col*8, y208-215): 16 brown/tree
print("; screen1: road 2048 + canopy 3x24=72 + trunk 3x16=48")
print("; screen2: road 2048 + canopy 2x24=48 + trunk 2x16=32 + gate 54 (y192-215)")