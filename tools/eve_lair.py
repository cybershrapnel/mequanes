# tools/eve_lair.py — M10 boss-lair scenery: CHR tiles 78 (rock spire),
# 79 (bone pile), 80 (skull).  BG palette 0 (attr tables stay all-zero):
# c1 white $30, c3 dark brown $08.  The lair screen (OW_SCR 2) is a rocky
# badlands: brown spires + white bones + a skull centerpiece on the row-26
# horizon.  "." pixels = index 0 = sky backdrop (blends, same as trees).
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import eve_art
eve_art.LETTER = {"W": (0, 1), "G": (0, 2), "B": (0, 3)}
from eve_art import encode_tile

ROCK = [          # jagged brown spire
    "...B....",
    "...BB...",
    "...BB...",
    "..BBB...",
    "..BBB...",
    ".BBBBB..",
    "BBBBBBB.",
    "........",
]
BONE = [          # white crossed bones
    "........",
    "W.....W.",
    ".WW.WW..",
    "..WWW...",
    "..WWW...",
    ".WW.WW..",
    "W.....W.",
    "........",
]
SKULL = [         # white cranium + brown eye sockets + teeth
    "........",
    ".WWWW...",
    "WWWWWW..",
    "WBWBWW..",
    "WWWWWW..",
    ".WWWW...",
    ".W.W.W..",
    "........",
]

for name, art, chs in (("78 (rock spire)", ROCK, "B"),
                       ("79 (bone pile)", BONE, "W"),
                       ("80 (skull)", SKULL, "WB")):
    for r in art:
        assert len(r) == 8, (name, r)
    assert len(art) == 8, name
    data, clash = encode_tile(art, 0)
    assert clash is None, clash
    print("; tile %s: %s" % (name, "+".join("%s=%d" % (c, sum(r.count(c) for r in art)) for c in chs)))
    print("  .byte " + ", ".join("$%02X" % x for x in data[:8]))
    print("         " + ", ".join("$%02X" % x for x in data[8:]))

# on-screen expectations (lair screen, per-column census bands row 26 = y208-215):
rock_b = sum(r.count("B") for r in ROCK)
bone_w = sum(r.count("W") for r in BONE)
skull_w = sum(r.count("W") for r in SKULL)
skull_b = sum(r.count("B") for r in SKULL)
print("; lair screen2: 3 rocks brown 3x%d=%d + 2 bones white 2x%d=%d + skull white %d brown %d"
      % (rock_b, 3*rock_b, bone_w, 2*bone_w, skull_w, skull_b))