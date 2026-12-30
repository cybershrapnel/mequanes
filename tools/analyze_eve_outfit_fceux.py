# tools/analyze_eve_outfit_fceux.py — census the FCEUX outfit dumps.
# Log-derived windows (position-independent): torso band = P_Y+9..P_Y+16,
# leg band = P_Y+17..P_Y+23, both x = P_X..P_X+15; boot-green sub-windows
# (hills share green, so only opaque sprite px are counted): x P_X+2..+5 and
# P_X+10..+13, y P_Y+22..P_Y+23. Expected counts from tools/eve_outfit.py:
# idle torso W19/P20/B31, legs R24/W4/G16; walk torso W19, legs R23/W4.
# FCEUX .raw = 11-byte header + 256x240x4 [A,R,G,B].
import sys, os, re
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
BUILD = os.path.join(ROOT, "rom", "build")
log = open(os.path.join(BUILD, "probe_fceux_outfit.txt")).read()

m = re.search(r"TITLE_ATTRS torso=(\d+),(\d+) legs=(\d+),(\d+) head=(\d+),(\d+)", log)
assert m, "no title-attrs line"
ta = tuple(int(g) for g in m.groups())
title_ok = ta == (3, 3, 2, 2, 0, 0)

def parse(tag):
    m = re.search(tag + r" P_X=(\d+) P_Y=(\d+) E_X=(\d+) attrs=(\d+),(\d+),(\d+),(\d+) "
                       r"tiles=(\d+),(\d+),(\d+),(\d+),(\d+),(\d+)", log)
    assert m, "no %s line" % tag
    return [int(g) for g in m.groups()]

def census(raw, px, py, x0, x1, y0, y1, color):
    data = open(os.path.join(BUILD, raw), "rb").read()[11:]
    n = 0
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            i = (y * 256 + x) * 4
            if (data[i+1], data[i+2], data[i+3]) == color:
                n += 1
    return n

RED = (219, 40, 0); WHITE = (255, 255, 255); GREEN = (0, 170, 0)
PURPLE = (130, 0, 243); BLUE = (0, 113, 239)

it = parse("IDLE")
px, py, ex = it[0], it[1], it[2]
idle_attrs_ok = it[3:7] == [3, 3, 2, 2]
idle_tiles_ok = it[7:13] == [2, 3, 4, 5, 6, 7]
i_tw = census("fb_eve_outfit_idle.raw", px, py, px, px+15, py+9, py+16, WHITE)
i_tp = census("fb_eve_outfit_idle.raw", px, py, px, px+15, py+9, py+16, PURPLE)
i_tb = census("fb_eve_outfit_idle.raw", px, py, px, py+15, py+9, py+16, BLUE)
i_lr = census("fb_eve_outfit_idle.raw", px, py, px, px+15, py+17, py+23, RED)
i_lw = census("fb_eve_outfit_idle.raw", px, py, px, px+15, py+17, py+23, WHITE)
i_bg = (census("fb_eve_outfit_idle.raw", px, py, px+2, px+5, py+22, py+23, GREEN)
        + census("fb_eve_outfit_idle.raw", px, py, px+10, px+13, py+22, py+23, GREEN))
idle_ok = (i_tw, i_tp, i_tb, i_lr, i_lw, i_bg) == (19, 20, 31, 24, 4, 16)
print("idle: attrs_ok=%s tiles_ok=%s W%d P%d B%d R%d W%d G%d (exp 19/20/31 24/4/16)"
      % (idle_attrs_ok, idle_tiles_ok, i_tw, i_tp, i_tb, i_lr, i_lw, i_bg))

wt = parse("WALK")
px, py, ex = wt[0], wt[1], wt[2]
walk_attrs_ok = wt[3:7] == [3, 3, 2, 2]
walk_tiles_ok = (wt[7] in (27, 28) and wt[8] in (27, 28) and wt[9] == 29
                 and wt[10] == 30 and wt[11] in (31, 33) and wt[12] in (32, 34))
w_tw = census("fb_eve_outfit_walk.raw", px, py, px, px+15, py+9, py+16, WHITE)
w_lr = census("fb_eve_outfit_walk.raw", px, py, px, px+15, py+17, py+23, RED)
w_lw = census("fb_eve_outfit_walk.raw", px, py, px, px+15, py+17, py+23, WHITE)
walk_ok = (w_tw, w_lr, w_lw) == (19, 23, 4) and ex >= 150
print("walk: attrs_ok=%s tiles_ok=%s W%d R%d W(lace)%d (exp 19/23/4) E_X=%d"
      % (walk_attrs_ok, walk_tiles_ok, w_tw, w_lr, w_lw, ex))

ok = title_ok and idle_attrs_ok and idle_tiles_ok and idle_ok \
     and walk_attrs_ok and walk_tiles_ok and walk_ok
print("RESULT:", "FCEUX OUTFIT OK" if ok else "FCEUX OUTFIT ISSUE")
sys.exit(0 if ok else 1)