# tools/analyze_eve_bomb_fceux.py — census the FCEUX black-hole vortex dump.
# Log-derived window (position-independent): x = BOMB_X..BOMB_X+7, y = 209..217
# (vortex OAM Y=208 -> screen rows 209-216; art rows 1-6 -> 210-215). Tile 47 =
# purple 16 + blue 4; tile 48 (pulse) = purple 12 + blue 4 — the dump may show
# either frame, so accept total 16 or 20 with blue == 4. Exact pal1 RGBs only:
# purple (130,0,243), blue (0,113,239) — sky (93,150,255) and hills (green) excluded.
# FCEUX .raw = 11-byte header + 256x240x4 [A,R,G,B].
import sys, os, re
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
BUILD = os.path.join(ROOT, "rom", "build")
data = open(os.path.join(BUILD, "fb_eve_bomb.raw"), "rb").read()[11:]
log = open(os.path.join(BUILD, "probe_fceux_bomb.txt")).read()

m = re.search(r"BOMB_ST=(\d+) BOMB_X=(\d+) BOMB_Y=(\d+) BH_T=(\d+) E_ALIVE=(\d+)", log)
assert m, "no ground-truth log line found"
st, bx, by, bt, ea = (int(g) for g in m.groups())
print("ground truth: BOMB_ST=%d BOMB_X=%d BOMB_Y=%d BH_T=%d E_ALIVE=%d" % (st, bx, by, bt, ea))

PURPLE = (130, 0, 243); BLUE = (0, 113, 239)
purp = blue = 0
for y in range(209, 218):
    for x in range(bx, bx + 8):
        i = (y*256 + x)*4
        c = (data[i+1], data[i+2], data[i+3])
        if c == PURPLE: purp += 1
        elif c == BLUE: blue += 1

print("vortex census @x%d- %d: purple=%d blue=%d (expect P+B 16/20, B=4)"
      % (bx, bx + 7, purp, blue))

# diagnostic: ASCII map around the vortex (P=purple B=blue '.'=other)
x0 = max(0, bx - 10)
print("region x%d-%d, y206-219:" % (x0, x0 + 34))
for y in range(206, 220):
    row = ""
    for x in range(x0, x0 + 35):
        i = (y*256 + x)*4
        c = (data[i+1], data[i+2], data[i+3])
        if c == PURPLE: row += "P"
        elif c == BLUE: row += "B"
        else: row += "."
    print("%3d %s" % (y, row))

ok = (st == 2 and blue == 4 and purp + blue in (16, 20))
print("RESULT:", "FCEUX BOMB OK" if ok
      else "FCEUX BOMB ISSUE st=%d purple=%d blue=%d" % (st, purp, blue))
sys.exit(0 if ok else 1)