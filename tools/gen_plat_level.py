#!/usr/bin/env python3
"""gen_plat_level.py — generate + validate the platform.nes level data.

Emits the RODATA block for the platformer: one 32-row x 32-col tile table per
level (LEVEL_DATA, LEVEL2_DATA; rows 30-31 exist only so collision row math can
never read out of bounds), the per-level FLAG_TBL / COIN_TBL, and the LEVELS
pointer table.  Validates every geometric claim the game code makes (jump
reachability, coin/flag/enemy/spawn placement) for EVERY level.

    python tools/gen_plat_level.py             # print the RODATA block
    python tools/gen_plat_level.py --validate  # validate only (exit 0 = ok)
    python tools/gen_plat_level.py --win0-flags# win0-variant flags at spawn

Tile values: 0=sky 1=ground(solid) 2=platform(solid).  Everything nonzero is
solid — the game's collision test is literally `tile != 0`.
"""
import sys

W, H = 32, 30          # visible screen tiles
ROWS = 32              # table depth (30 visible + 2 guard rows)

# Level designs (all coordinates in tiles, y down).  Ground rows 28-29 with a
# 3-tile pit; ascending staircase, 32px (4-tile) rises, platforms ADJACENT
# (gap 0) so every hop is a near-vertical jump (jump apex = 36px, drift 2px/f).
#   level 1 "STAIRCASE": climb up-RIGHT (P1..P5 shift +5 cols each rise)
#   level 2 "ZIGZAG":    climb up-right to P1, then switch back LEFT each rise
LEVELS = [
    {
        "name": "LEVEL_DATA",
        "platforms": {24: (6, 10), 20: (11, 15), 16: (16, 20),
                      12: (21, 25), 8: (26, 30)},
        "coins": [(4, 27), (8, 23), (12, 19), (15, 22), (18, 15),
                  (23, 11), (27, 7), (29, 27)],
        "flag_col": 28, "flag_row": 8,
        "enemy": (32, 104, 64),   # patrol lo, hi, spawn (px) — left ground
    },
    {
        "name": "LEVEL2_DATA",
        "platforms": {24: (21, 25), 20: (16, 20), 16: (11, 15),
                      12: (6, 10), 8: (1, 5)},
        "coins": [(27, 27), (23, 23), (19, 19), (16, 22), (13, 15),
                  (8, 11), (4, 7), (2, 27)],
        "flag_col": 2, "flag_row": 8,
        # patrol RIGHT ground: level 2's route (spawn -> pit -> P1 climb)
        # crosses the LEFT ground, so the enemy must stay out of it — a
        # jump-over there would land the player in the pit (cols 14-16).
        "enemy": (176, 248, 184),
    },
    {
        "name": "LEVEL3_DATA",
        # "island staircase": rightward climb with 8px (1-tile) gaps between
        # platforms — every hop is a committed jump.  P1 sits almost directly
        # above the spawn, so level 3 opens with an immediate hop.
        "platforms": {24: (2, 6), 20: (8, 12), 16: (14, 18),
                      12: (20, 24), 8: (26, 30)},
        "coins": [(4, 23), (10, 19), (16, 15), (22, 11), (29, 7),
                  (2, 27), (12, 27), (30, 27)],
        "flag_col": 28, "flag_row": 8,
        "enemy": (176, 248, 184),   # right ground (route is all platforms)
    },
]
GROUND_ROWS = (28, 29)
PIT_COLS = (14, 15, 16)
SPAWN_COL = 1


def build(lv):
    g = [[0] * W for _ in range(ROWS)]
    for r in GROUND_ROWS:
        for c in range(W):
            if c not in PIT_COLS:
                g[r][c] = 1
    for row, (c0, c1) in lv["platforms"].items():
        for c in range(c0, c1 + 1):
            g[row][c] = 2
    return g


def validate(lv):
    errs = []
    g = build(lv)
    plats = lv["platforms"]

    def chk(cond, msg):
        if not cond:
            errs.append(f"[{lv['name']}] " + msg)

    # ground + pit
    for r in GROUND_ROWS:
        for c in range(W):
            want = 0 if c in PIT_COLS else 1
            chk(g[r][c] == want, f"row {r} col {c}: want {want} got {g[r][c]}")
    # pit width must be jumpable: reach ~32px (16 air frames * 2px/f), gap 24px
    pit_w = len(PIT_COLS) * 8
    chk(pit_w <= 24, f"pit {pit_w}px too wide to jump (max 24)")
    # staircase: 32px rises (<= 36px apex), platforms ADJACENT in either
    # direction (next platform's edge touches the previous one's edge)
    order = sorted(plats.keys(), reverse=True)   # bottom row -> top row
    prev = None
    for row in order:
        c0, c1 = plats[row]
        chk(0 <= c0 and c1 < W, f"row {row}: platform off-screen")
        if prev is not None:
            prow, (pc0, pc1) = prev
            rise = (prow - row) * 8
            chk(rise == 32, f"rows {prow}->{row}: rise {rise}px (need 32)")
            # horizontal gap between facing edges: 0 (adjacent) or 8px
            # (1-tile island gap — jumpable); overlapping columns rejected
            if c0 >= pc1:
                gap = (c0 - pc1 - 1) * 8
            elif pc0 >= c1:
                gap = (pc0 - c1 - 1) * 8
            else:
                gap = -1
            chk(0 <= gap <= 8, f"rows {prow}->{row}: horiz gap {gap}px "
                               f"(need 0..8)")
        prev = (row, (c0, c1))
    # ground -> P1 reachable (rise 32)
    lowest = max(plats.keys())
    chk((GROUND_ROWS[0] - lowest) * 8 == 32, "ground->P1 rise must be 32px")
    # coins float in air tiles (8px sprite == exactly tile row r; the player
    # collects by overlapping it, so the tile must be reachable air)
    for (c, r) in lv["coins"]:
        chk(0 <= c < W and 0 <= r < H, f"coin ({c},{r}) off-screen")
        chk(g[r][c] == 0, f"coin ({c},{r}) inside solid tile {g[r][c]}")
    # flag stands on a platform, flag rect (rows FLAG_ROW-2 .. -1, i.e.
    # sprite occupies the 16px ABOVE the platform top) is clear air
    frow = lv["flag_row"]
    fcol = lv["flag_col"]
    chk(frow in plats, "flag row must be a platform row")
    c0, c1 = plats[frow]
    chk(c0 <= fcol <= c1, "flag col not on its platform")
    for r in (frow - 2, frow - 1):
        chk(0 <= r < H and g[r][fcol] == 0, f"flag rect row {r} not air")
    # enemy patrol entirely on ground (px bounds -> cols), spawn within bounds
    lo, hi, spawn = lv["enemy"]
    chk(lo % 8 == 0 and hi % 8 == 0, "enemy patrol bounds not 8px-aligned")
    chk(lo <= spawn <= hi, "enemy spawn outside its patrol bounds")
    for c in range(lo // 8, hi // 8 + 1):
        chk(g[GROUND_ROWS[0]][c] == 1, f"enemy patrol col {c} not ground")
        chk(c not in PIT_COLS, f"enemy patrol col {c} is the pit")
    # spawn: air at body rows, ground under feet
    chk(g[26][SPAWN_COL] == 0 and g[27][SPAWN_COL] == 0, "spawn body not air")
    chk(g[GROUND_ROWS[0]][SPAWN_COL] == 1, "spawn has no ground under feet")
    return errs


def emit_grid(lv, g):
    out = []
    out.append(f"; {lv['name']} — generated by tools/gen_plat_level.py "
               f"(32 rows x 32 cols)")
    out.append("; rows 0-29 = visible screen; rows 30-31 = guard (collision row math)")
    out.append("; 0=sky 1=ground 2=platform (any nonzero = solid)")
    out.append(f"; {lv['name']}")
    out.append(f"{lv['name']}:")
    for r in range(ROWS):
        tag = f"row {r:2d}"
        if r in GROUND_ROWS:
            tag += " ground" + (" (pit 14-16)" if r == GROUND_ROWS[0] else "")
        for row, (c0, c1) in lv["platforms"].items():
            if row == r:
                tag += f" P row{row} cols {c0}-{c1}"
        vals = ", ".join(f"${v:02X}" if v else "$00" for v in g[r])
        out.append(f"  .byte {vals}    ; {tag}")
    return out


def emit(lv_list, win0_flags=False):
    out = []
    for lv in lv_list:
        out.extend(emit_grid(lv, build(lv)))
        out.append("")
    # ---- per-level flag / coin tables + level pointer table ----
    out.append("; FLAG_TBL: flag (x, y) per level — rect [x,x+7] x [y,y+15]")
    out.append("FLAG_TBL:")
    for lv in lv_list:
        if win0_flags:
            fx, fy = 8, 208          # win0 variant: flag overlaps the spawn
        else:
            fx = lv["flag_col"] * 8
            fy = (lv["flag_row"] - 2) * 8
        out.append(f"  .byte {fx}, {fy}" + "       ; level flag (x, y)")
    out.append("")
    out.append("; COIN_TBL: 16 bytes per level: [x0..x7][y0..y7] (sprite top-left px)")
    out.append("COIN_TBL:")
    for lv in lv_list:
        xs = ", ".join(str(c * 8) for (c, r) in lv["coins"])
        ys = ", ".join(str(r * 8) for (c, r) in lv["coins"])
        out.append(f"  .byte {xs}    ; level coin x")
        out.append(f"  .byte {ys}   ; level coin y")
    out.append("COIN_BIT: .byte 1, 2, 4, 8, 16, 32, 64, 128")
    out.append("")
    out.append("; ENEMY_TBL: patrol lo, hi, spawn (px) + pad per level — _enemy")
    out.append("; clamps E_X to [E_LO, E_HI]; spawn loaded into E_X by")
    out.append("; _load_level_ptrs.  ENTRIES ARE 4 BYTES (the ROM indexes them")
    out.append("; LEVEL_NUM*4 — a 3-byte entry would misalign every level after 0)")
    out.append("ENEMY_TBL:")
    for lv in lv_list:
        lo, hi, spawn = lv["enemy"]
        out.append(f"  .byte {lo}, {hi}, {spawn}, 0    ; level enemy (lo, hi, spawn, pad)")
    out.append("")
    out.append("; LEVELS: per-level tile-table pointers (LEVEL_NUM indexes these)")
    out.append("LEVELS:     .word " + ", ".join(lv["name"] for lv in lv_list))
    return "\n".join(out)


if __name__ == "__main__":
    errs = []
    for lv in LEVELS:
        errs.extend(validate(lv))
    errs = [e for e in errs if e]
    if "--validate" in sys.argv:
        if errs:
            print("VALIDATION FAILED:")
            for e in errs:
                print("  " + e)
            sys.exit(1)
        print("ALL LEVELS VALIDATION OK")
        sys.exit(0)
    if errs:
        print("VALIDATION FAILED:")
        for e in errs:
            print("  " + e)
        sys.exit(1)
    print(emit(LEVELS, win0_flags="--win0-flags" in sys.argv))
    for lv in LEVELS:
        print(f"; -- {lv['name']}: validated: {len(lv['coins'])} coins, "
              f"staircase {len(lv['platforms'])} platforms, flag col "
              f"{lv['flag_col']}, enemy {lv['enemy']}",
              file=sys.stderr)