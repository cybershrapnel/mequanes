# tools/eve_madness.py — M6 ability #3: CHR tiles 49/50 (madness aura pulse
# frames) and 51 (magenta orb). Sprite palette 1 (attr bit0=1 -> $3F15-17):
# c1 blue $11, c2 purple $13. Monkey-patches eve_art.LETTER for pal1 chars.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import eve_art
eve_art.LETTER = {"B": (1, 1), "P": (1, 2)}   # pal1: c1 blue, c2 purple
from eve_art import encode_tile

AURA_A = [
    "........",
    ".P....P.",
    "..P..P..",
    "...PP...",
    "...PP...",
    "..P..P..",
    ".P....P.",
    "........",
]
AURA_B = [
    "........",
    "........",
    "...PP...",
    "..P..P..",
    "..P..P..",
    "...PP...",
    "........",
    "........",
]
ORB = [
    "........",
    "..PPPP..",
    ".PPBBPP.",
    ".PPBBPP.",
    ".PPBBPP.",
    "..PPPP..",
    "........",
    "........",
]

out = []
for name, art in (("49 (aura frame A)", AURA_A),
                  ("50 (aura frame B)", AURA_B),
                  ("51 (madness orb)", ORB)):
    for r in art:
        assert len(r) == 8, (name, r)
    assert len(art) == 8, name
    data, clash = encode_tile(art, 1)
    assert clash is None, clash
    b = sum(r.count("B") for r in art)
    p = sum(r.count("P") for r in art)
    print("; tile %s: blue=%d purple=%d total=%d" % (name, b, p, b + p))
    print("  .byte " + ",".join("$%02X" % x for x in data))