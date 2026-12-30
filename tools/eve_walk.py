#!/usr/bin/env python3
"""eve_walk.py — author Eve's SIDE-VIEW walk frames, emit planar CHR .byte lines
for the 16 tiles (right/left x head/torso/legsA/legsB) + expected pixel counts.

Reuses eve_art's LETTER map + planar encoder so the side frames obey the exact
same palette split as the front idle sprite:
  tile-row 0 (head)  -> pal0 (R red hair / S skin / W white)   OAM attr bit0=0
  tile-row 1-2 (body)-> pal1 (P purple / B blue / G green)      OAM attr bit0=1

Facing: art is authored RIGHT-facing; LEFT frames are the per-row mirror.
Walk cycle: frame A = stride (legs apart), frame B = passing (legs together).

Tile index map (CHRDATA appends after tile 26):
  right: head 27,28 | torso 29,30 | legsA 31,32 | legsB 33,34
  left : head 35,36 | torso 37,38 | legsA 39,40 | legsB 41,42
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from eve_art import LETTER, encode_tile, tile_rows   # noqa: E402

# ---- right-facing side view, 16 wide ----
SIDE_HEAD = [                      # rows 0-7 (pal0)
    "....RRRRRR......",
    "...RRRRRRRRR....",
    "..RRRRRRRRRRR...",
    "..RRRSSSSSSSS...",
    "..RRRSSSSSSSSS..",
    "..RRRSSSSRSSSS..",   # eye (R) toward the front (col 9)
    "..RRRSSSSSSSSS..",
    "..RR...SSSSSS...",
]
SIDE_TORSO = [                     # rows 8-15 (pal1)
    "....PPPPPP......",
    "...PPPPPPPPP....",
    "...PPPPPPPPP....",
    "...PPPPPPPPP....",
    "....PPPPPP......",
    "...BBBBBBBBB....",
    "..BBBBBBBBBBB...",
    "..BBBBBBBBBBB...",
]
SIDE_HEM = ["..BBBBBBBBBBB..."]   # row 16 (pal1) — first row of the legs tile-row
LEGS_A = [                        # rows 17-23, STRIDE (pal1)
    "....GG..GG......",
    "...GG....GG.....",
    "..GG......GG....",
    "..GG......GG....",
    ".GG........GG...",
    ".GGG......GGG...",
    "................",
]
LEGS_B = [                        # rows 17-23, PASSING (pal1)
    "....GGGG........",
    "....GG.GG.......",
    "....GG.GG.......",
    "....GG.GG.......",
    "....GG.GG.......",
    "...GGG.GGG......",
    "................",
]

def check(spr, name):
    for i, r in enumerate(spr):
        assert len(r) == 16, f"{name} row {i} width {len(r)} != 16: {r!r}"

def mirror(spr):
    return [row[::-1] for row in spr]

SIDE_RA = SIDE_HEAD + SIDE_TORSO + SIDE_HEM + LEGS_A     # 24 rows
SIDE_RB = SIDE_HEAD + SIDE_TORSO + SIDE_HEM + LEGS_B
check(SIDE_HEAD, "HEAD"); check(SIDE_TORSO, "TORSO"); check(SIDE_HEM, "HEM")
check(LEGS_A, "LEGS_A"); check(LEGS_B, "LEGS_B")
assert len(SIDE_RA) == 24 and len(SIDE_RB) == 24

SIDE_LA = mirror(SIDE_RA)
SIDE_LB = mirror(SIDE_RB)

def emit_tiles(spr, base, trs, label):
    """Emit the 6 tiles (3 tile-rows x 2 cols) of a full 24-row sprite."""
    out = []
    idx = base
    from collections import Counter
    tot = Counter()
    for tr in trs:
        pal = 0 if tr == 0 else 1
        for tc in range(2):
            grid = tile_rows(spr, tr, tc)
            data, clash = encode_tile(grid, pal)
            if clash:
                print(f"; !! CLASH {label} tile({tr},{tc}) pal{pal}: {clash[0]} wants pal{clash[1]}")
            out.append(f"; {label} tile {idx} (row {tr} col {tc}, attr{pal}):")
            out.append("    .byte " + ", ".join(f"#{b:02X}" for b in data))
            for ch, n in Counter(c for row in grid for c in row if c != '.').items():
                tot[ch] += n
            idx += 1
    return out, tot, idx

def main():
    lines = []
    grand = {}
    # right: head+torso from RA (shared by both frames), legsA from RA, legsB from RB
    for spr, base, trs, label in [
        (SIDE_RA, 27, [0, 1], "R head/torso"),   # 27,28 head + 29,30 torso
        (SIDE_RA, 31, [2], "R legsA"),           # 31,32
        (SIDE_RB, 33, [2], "R legsB"),           # 33,34
        (SIDE_LA, 35, [0, 1], "L head/torso"),   # 35-38
        (SIDE_LA, 39, [2], "L legsA"),           # 39,40
        (SIDE_LB, 41, [2], "L legsB"),           # 41,42
    ]:
        t, tot, _ = emit_tiles(spr, base, trs, label)
        lines += t
        for ch, n in tot.items():
            grand[ch] = grand.get(ch, 0) + n
    print("\n".join(lines))
    print(";")
    print("; expected per-frame non-transparent px (each frame = head+torso+one legs set):")
    name = {'R':'red','S':'skin','W':'white','B':'blue','P':'purple','G':'green'}
    # per-frame totals: head+torso (from the head/torso emit) + legs (from a legs emit)
    print(";   (sum all 16 tiles above; a rendered frame shows head+torso+legsA or legsB)")
    for ch, n in sorted(grand.items()):
        print(f";   {name.get(ch,ch)} ({ch}): {n}")

if __name__ == '__main__':
    main()