# tools/analyze_eve_map_fceux.py — FCEUX sign-off for the M11 world map.  Same
# censuses as tools/test_eve_map.py: GAME_STATE==4, marker cell 0 solid white
# (16 * T_BAR px), black backdrop rows 0-1, PRESS START text present.  FCEUX
# .raw = 11-byte header + 256x240x4 [A,R,G,B].
import sys, os, re
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
BUILD = os.path.join(ROOT, "rom", "build")
WHITE = (255, 255, 255); BLACK = (0, 0, 0)
T_BAR = 65

rom = open(os.path.join(ROOT, "rom", "build", "eve.nes"), "rb").read()
chr_base = len(rom) - 8192
def tile_px(t):
    d = rom[chr_base + t*16 : chr_base + t*16 + 16]
    n = 0
    for r in range(8):
        for c in range(8):
            bit = 7 - c
            if ((d[r] >> bit) & 1) or ((d[8+r] >> bit) & 1):
                n += 1
    return n
MARKER_W = 16 * tile_px(T_BAR)

def load(name): return open(os.path.join(BUILD, name), "rb").read()[11:]
def count(fb, x0, y0, x1, y1, rgb):
    n = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            i = (y*256 + x)*4
            if (fb[i+1], fb[i+2], fb[i+3]) == rgb:
                n += 1
    return n

log = open(os.path.join(BUILD, "probe_fceux_map.txt")).read()
print("log:", " | ".join(l for l in log.splitlines() if "GS=" in l or "dumped" in l))
gs = -1
m = re.search(r"MAP GS=(\d+)", log)
if m: gs = int(m.group(1))
fb = load("fb_eve_map.raw")
marker = count(fb, 0, 96, 32, 128, WHITE)      # cell 0 (cols 0-3, rows 12-15)
bg = count(fb, 0, 0, 256, 16, BLACK)           # rows 0-1 backdrop
press = count(fb, 80, 160, 168, 168, WHITE)    # PRESS START row 20
print("GAME_STATE=%d (expect 4)  marker_white=%d (expect %d)  bg_black=%d (expect %d)  press=%d"
      % (gs, marker, MARKER_W, bg, 256*16, press))
ok = (gs == 4 and marker == MARKER_W and bg == 256*16 and press > 0)
print("RESULT:", "FCEUX MAP OK" if ok else "FCEUX MAP ISSUE")
sys.exit(0 if ok else 1)