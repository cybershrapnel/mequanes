# tools/analyze_eve_scroll_fceux.py — FCEUX sign-off for the M12 scroll stage.
# Confirms on real HW: GAME_STATE==5, the WRAM-buffered ROLLING-HILLS+PITS level
# rendered into NT0 (grass-green census in the ground rows + hill crests + the
# pit column showing through as a sky gap), and the column-shift redraw moved
# the level (the two framebuffer dumps differ beyond Eve's own sprite motion).
# FCEUX .raw = 11-byte header + 256x240x4 [A,R,G,B].  Grass matched palette-
# robustly (green-dominant px); sky = the exact backdrop triple.
import sys, os, re
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
BUILD = os.path.join(ROOT, "rom", "build")
SKY = (93, 150, 255)

def load(name): return open(os.path.join(BUILD, name), "rb").read()[11:]
def greenish(fb, y0, y1):
    n = 0
    for y in range(y0, y1):
        for x in range(0, 256):
            i = (y*256 + x)*4
            r, g, b = fb[i+1], fb[i+2], fb[i+3]
            if g > r and g > b and g > 100:
                n += 1
    return n
def sky_in(fb, x0, y0, x1, y1):
    n = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            i = (y*256 + x)*4
            if (fb[i+1], fb[i+2], fb[i+3]) == SKY:
                n += 1
    return n
def nonsky_in(fb, x0, y0, x1, y1):
    n = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            i = (y*256 + x)*4
            if (fb[i+1], fb[i+2], fb[i+3]) != SKY:
                n += 1
    return n
def diff(a, b):
    n = 0
    for i in range(0, len(a), 4):
        if (a[i+1], a[i+2], a[i+3]) != (b[i+1], b[i+2], b[i+3]):
            n += 1
    return n

log = open(os.path.join(BUILD, "probe_fceux_scroll.txt")).read()
print("log:", " | ".join(l for l in log.splitlines() if "GS=" in l or "dumped" in l))
gs = -1
m = re.search(r"SCROLL GS=(\d+)", log)
if m: gs = int(m.group(1))
fb0 = load("fb_eve_scroll0.raw")
fb1 = load("fb_eve_scroll1.raw")
ground = greenish(fb0, 216, 240)     # rows 27-29 grass tops
hills = greenish(fb0, 200, 216)      # rows 25-26 hill crests
pit = sky_in(fb0, 104, 216, 120, 240)  # cols 13-14 rows 27-29: the pit hole (sky)
crawler = nonsky_in(fb0, 134, 197, 176, 216)  # M12e: crawler patrols [148,160] -> sprite spans to x~175
heart = nonsky_in(fb0, 214, 180, 230, 196)   # M12f: heart collectible @ level 220 (screen X 220, Y 184)
coins = nonsky_in(fb0, 80, 192, 106, 208)    # M13: 3 coins @ screenX 82/90/98, Y 196
bonus = nonsky_in(fb0, 224, 132, 240, 148)   # M14: bonus coin @ level 228 (screen X 228, Y 136)
treasure = nonsky_in(fb0, 244, 180, 255, 191)  # M16: gem @ level 250 (screen X 250, Y 184)
delta = diff(fb0, fb1)               # level + Eve moved
print("GAME_STATE=%d (5)  ground grass=%d (>800)  hill grass=%d (>0)  "
      "pit-hole sky=%d (>200)  crawler px=%d (>20)  heart px=%d (>8)  "
      "coins px=%d (>30)  bonus px=%d (>30)  treasure px=%d (>8)  delta=%d (>1000)"
      % (gs, ground, hills, pit, crawler, heart, coins, bonus, treasure, delta))
ok = (gs == 5 and ground > 800 and hills > 0 and pit > 200 and crawler > 20
      and heart > 8 and coins > 30 and bonus > 30 and treasure > 8 and delta > 1000)
print("RESULT:", "FCEUX SCROLL OK" if ok else "FCEUX SCROLL ISSUE")
sys.exit(0 if ok else 1)