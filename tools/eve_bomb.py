# tools/eve_bomb.py — M6 ability #2: CHR tiles 46 (bomb sphere), 47/48 (black-hole
# vortex pulse frames). Sprite palette 1 (attr bit0=1 -> $3F15-17): c1 blue $11,
# c2 purple $13. Monkey-patches eve_art.LETTER for pal1 chars, reuses the encoder.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import eve_art
eve_art.LETTER = {"B": (1, 1), "P": (1, 2)}   # pal1: c1 blue, c2 purple
from eve_art import encode_tile

SPHERE = [
    "........",
    "..BBBB..",
    ".BPPPPB.",
    ".BPPPPB.",
    ".BPPPPB.",
    "..BBBB..",
    "........",
    "........",
]
VORTEX_A = [
    "........",
    "..PPPP..",
    ".P....P.",
    "P..BB..P",
    "P..BB..P",
    ".P....P.",
    "..PPPP..",
    "........",
]
VORTEX_B = [
    "........",
    "........",
    "..PPPP..",
    ".PB..BP.",
    ".PB..BP.",
    "..PPPP..",
    "........",
    "........",
]

out = []
for name, art in (("46 (bomb sphere)", SPHERE),
                  ("47 (vortex frame A)", VORTEX_A),
                  ("48 (vortex frame B)", VORTEX_B)):
    for r in art:
        assert len(r) == 8, (name, r)
    assert len(art) == 8, name
    data, clash = encode_tile(art, 1)
    assert clash is None, clash
    b = sum(r.count("B") for r in art)
    p = sum(r.count("P") for r in art)
    print("; tile %s: blue=%d purple=%d total=%d" % (name, b, p, b + p))
    print("  .byte " + ",".join("$%02X" % x for x in data))