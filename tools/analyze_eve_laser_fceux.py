# tools/analyze_eve_laser_fceux.py — census the FCEUX laser dump, POSITION-INDEPENDENT.
# Reads LASER_X from the probe's ground-truth log and counts exactly the beam extent
# (x = LASER_X..LASER_X+15, y = 195..198 = OAM Y+1 + tile rows 2-5). Tile 43 x2 slots
# from art: white 24 (core), red 32 (glow). Eve stays far left (x<=138) — no overlap.
# FCEUX .raw = 11-byte header + 256x240x4 [A,R,G,B].
import sys, os, re
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
BUILD = os.path.join(ROOT, "rom", "build")
data = open(os.path.join(BUILD, "fb_eve_laser.raw"), "rb").read()[11:]
log = open(os.path.join(BUILD, "probe_fceux_laser.txt")).read()

m = re.search(r"LASER_T=(\d+) LASER_X=(\d+) E_X=(\d+) E_ALIVE=(\d+)", log)
assert m, "no ground-truth log line found"
lt, lx, ex, ea = (int(g) for g in m.groups())
print("ground truth: LASER_T=%d LASER_X=%d E_X=%d E_ALIVE=%d" % (lt, lx, ex, ea))

white = red = 0
for y in range(195, 199):
    for x in range(128, 256):           # whole beam band right of the title area
        i = (y*256 + x)*4
        r, g, b = data[i+1], data[i+2], data[i+3]
        if r > 240 and g > 240 and b > 240: white += 1
for y in range(195, 199):               # red glow: exact beam extent from the log
    for x in range(lx, lx + 16):
        i = (y*256 + x)*4
        r, g, b = data[i+1], data[i+2], data[i+3]
        if r > 180 and g < 90 and b < 90: red += 1

# White is the robust signal: front-idle Eve, the crawler and the hearts contain NO
# white px, so white==24 (tile-43 cores) anywhere in the band is beam-only. The red
# window (log-derived) catches a stale screenshot (beam rendered 1 move off its ZP).
print("beam census: band white=%d (expect 24), red@x%d- %d=%d (expect 32)"
      % (white, lx, lx+15, red))

# diagnostic: ASCII map around the beam (W=white R=red '.'=other, '|' = beam left edge)
x0 = max(0, lx - 12)
print("region x%d-%d, y192-201:" % (x0, x0 + 48))
for y in range(192, 202):
    row = ""
    for x in range(x0, x0 + 49):
        i = (y*256 + x)*4
        r, g, b = data[i+1], data[i+2], data[i+3]
        if r > 240 and g > 240 and b > 240: row += "W"
        elif r > 180 and g < 90 and b < 90: row += "R"
        elif x == lx: row += "|"
        else: row += "."
    print("%3d %s" % (y, row))

ok = (lt > 0 and white == 24 and red == 32)
print("RESULT:", "FCEUX LASER OK" if ok else "FCEUX LASER ISSUE white=%d red=%d" % (white, red))
sys.exit(0 if ok else 1)