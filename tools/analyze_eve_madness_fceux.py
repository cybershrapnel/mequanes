# tools/analyze_eve_madness_fceux.py — census the FCEUX madness-aura dump.
# Log-derived window (position-independent): purple aura above Eve's head at
# x=P_X+4..+11, y=185..192 (aura OAM Y=P_Y-8 -> rows 185-192; tile 49 = P12,
# tile 50 = P8 — the pulse frame may differ, accept 8 or 12; blue must be 0 —
# the aura tiles carry no blue, and sky (93,150,255) != pal1 blue (0,113,239)).
# FCEUX .raw = 11-byte header + 256x240x4 [A,R,G,B].
import sys, os, re
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
BUILD = os.path.join(ROOT, "rom", "build")
data = open(os.path.join(BUILD, "fb_eve_madness.raw"), "rb").read()[11:]
log = open(os.path.join(BUILD, "probe_fceux_madness.txt")).read()

m = re.search(r"ORB_ST=(\d+) MADNESS_T=(\d+) P_X=(\d+) P_Y=(\d+) E_DEFEATS=(\d+) EVE_HP=(\d+)", log)
assert m, "no ground-truth log line found"
orb_st, mad, px, py, defs, hp = (int(g) for g in m.groups())
print("ground truth: ORB_ST=%d MADNESS_T=%d P_X=%d P_Y=%d E_DEFEATS=%d EVE_HP=%d"
      % (orb_st, mad, px, py, defs, hp))

PURPLE = (130, 0, 243); BLUE = (0, 113, 239)
purp = blue = 0
for y in range(185, 193):
    for x in range(px + 4, px + 12):
        i = (y*256 + x)*4
        c = (data[i+1], data[i+2], data[i+3])
        if c == PURPLE: purp += 1
        elif c == BLUE: blue += 1

print("aura census @x%d- %d: purple=%d blue=%d (expect 8/12 + 0)"
      % (px + 4, px + 11, purp, blue))

# diagnostic: ASCII map around the aura (P=purple B=blue '.'=other)
x0 = max(0, px - 4)
print("region x%d-%d, y182-196:" % (x0, x0 + 28))
for y in range(182, 197):
    row = ""
    for x in range(x0, x0 + 29):
        i = (y*256 + x)*4
        c = (data[i+1], data[i+2], data[i+3])
        if c == PURPLE: row += "P"
        elif c == BLUE: row += "B"
        else: row += "."
    print("%3d %s" % (y, row))

ok = (mad > 0 and orb_st == 0 and blue == 0 and purp in (8, 12))
print("RESULT:", "FCEUX MADNESS OK" if ok
      else "FCEUX MADNESS ISSUE mad=%d orb=%d purple=%d blue=%d" % (mad, orb_st, purp, blue))
sys.exit(0 if ok else 1)