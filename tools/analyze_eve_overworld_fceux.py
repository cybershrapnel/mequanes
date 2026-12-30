# tools/analyze_eve_overworld_fceux.py — FCEUX sign-off for the overworld hub +
# M6 screen variety + M10 lair + M10+ lake + cave. Same censuses as
# tools/test_eve_overworld.py:
#   screen 0: open plains — gate/road/canopy all 0
#   screen 1: road rows 217-223 = 1792 white, canopy cols 4/13/22 = 72 green,
#             trunks = 48 brown
#   screen 2: M10 BOSS LAIR — rock spires cols 3/12/21 = 3x23 = 69 brown,
#             bone piles cols 7/17 = 2x18 = 36 white, skull col 27 = 27 white
#             + 2 brown eyes, no road (0)
#   screen 3: M10+ LAKE — deep band y216-239 = 6144 (NES $12), surface
#             x64-255 y208-215 = 1344 (NES $21) + 192 white ripple, no gate
#   screen 4: M10+ CAVE — black void y32-191 = 40960 (backdrop switched to
#             $2F + clouds erased), stalactites = 176 brown, floor detail
#             = 109 white + 2 brown, floor rock y216-239 = 5856 brown
#   screen 5: gate window x240-247 y192-215 = 54 white, road = 1792,
#             canopy cols 24/26 = 48 green, trunks = 32 brown
# BG pal0 RGBs: white (255,255,255), green (0,170,0), brown (65,44,0), black (0,0,0).
# Water pal2 RGBs: deep (32,56,239)=$12, surface (60,190,255)=$21.
# FCEUX .raw = 11-byte header + 256x240x4 [A,R,G,B].
import sys, os, re
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
BUILD = os.path.join(ROOT, "rom", "build")
WHITE = (255, 255, 255); GREEN = (0, 170, 0); BROWN = (65, 44, 0); BLACK = (0, 0, 0)
DEEPBLUE = (32, 56, 239); SURFBLUE = (60, 190, 255)   # NES $12 / $21

def load(name):
    return open(os.path.join(BUILD, name), "rb").read()[11:]

def count(fb, x0, y0, x1, y1, rgb):
    n = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            i = (y*256 + x)*4
            if (fb[i+1], fb[i+2], fb[i+3]) == rgb:
                n += 1
    return n

def gate_white(fb): return count(fb, 240, 192, 248, 216, WHITE)
def road_white(fb): return count(fb, 0, 217, 256, 224, WHITE)
def canopy_green(fb, col): return count(fb, col*8, 200, col*8+8, 208, GREEN)
def trunk_brown(fb, col): return count(fb, col*8, 208, col*8+8, 216, BROWN)
def row26_white(fb, col): return count(fb, col*8, 208, col*8+8, 216, WHITE)

log = open(os.path.join(BUILD, "probe_fceux_overworld.txt")).read()
scr = {}
for m in re.finditer(r"(SCR\d): OW_SCR=(\d+) P_X=(\d+) GAME_STATE=(\d+)", log):
    scr[m.group(1)] = (int(m.group(2)), int(m.group(3)), int(m.group(4)))
print("log:", scr)

fb0 = load("fb_eve_ow0.raw"); fb1 = load("fb_eve_ow1.raw")
fb2 = load("fb_eve_ow2.raw"); fb3 = load("fb_eve_ow3.raw")
fb4 = load("fb_eve_ow4.raw"); fb5 = load("fb_eve_ow5.raw")
g0, r0, c0 = gate_white(fb0), road_white(fb0), canopy_green(fb0, 4)
r1 = road_white(fb1)
can1 = sum(canopy_green(fb1, c) for c in (4, 13, 22))
tru1 = sum(trunk_brown(fb1, c) for c in (4, 13, 22))
# screen 2: the lair
rock2 = sum(trunk_brown(fb2, c) for c in (3, 12, 21))
bone2 = sum(row26_white(fb2, c) for c in (7, 17))
skullw2 = row26_white(fb2, 27)
skullb2 = trunk_brown(fb2, 27)
lair_road2 = road_white(fb2)
# screen 3: the LAKE (M10+)
lake_deep = count(fb3, 0, 216, 256, 240, DEEPBLUE)
lake_surf = count(fb3, 64, 208, 256, 216, SURFBLUE)
lake_ripple = count(fb3, 64, 208, 256, 216, WHITE)
lake_gate = gate_white(fb3)
# screen 4: the CAVE (M10+)
cave_void  = count(fb4, 0, 32, 256, 192, BLACK)
cave_stal  = sum(count(fb4, c*8, 24, c*8+8, 32, BROWN) for c in (5, 12, 19, 26))
cave_detw  = (count(fb4, 64, 208, 72, 216, WHITE) + count(fb4, 96, 208, 104, 216, WHITE)
              + count(fb4, 128, 208, 136, 216, WHITE) + count(fb4, 160, 208, 168, 216, WHITE))
cave_detb  = count(fb4, 128, 208, 136, 216, BROWN)
cave_floor = count(fb4, 0, 216, 256, 240, BROWN)
# screen 5: the gate (moved east in M10+)
g5, r5 = gate_white(fb5), road_white(fb5)
can5 = sum(canopy_green(fb5, c) for c in (24, 26))
tru5 = sum(trunk_brown(fb5, c) for c in (24, 26))

print("screen0:  gate=%d road=%d canopy=%d (expect 0/0/0)" % (g0, r0, c0))
print("screen1:  road=%d (1792) canopy=%d (72) trunk=%d (48)" % (r1, can1, tru1))
print("screen2:  ROCK=%d (69) bone=%d (36) skullW=%d (27) skullB=%d (2) road=%d (0)"
      % (rock2, bone2, skullw2, skullb2, lair_road2))
print("screen3:  LAKE deep=%d (6144) surf=%d (1344) ripple=%d (192) gatewin=%d (<=8)"
      % (lake_deep, lake_surf, lake_ripple, lake_gate))
print("screen4:  CAVE void=%d (40960) stal=%d (176) detW=%d (109) detB=%d (2) floor=%d (5856)"
      % (cave_void, cave_stal, cave_detw, cave_detb, cave_floor))
print("screen5:  gate=%d (54) road=%d (1792) canopy=%d (48) trunk=%d (32)"
      % (g5, r5, can5, tru5))

ok = (scr.get("SCR0", (2,))[0] == 0 and scr.get("SCR1", (1,))[0] == 1
      and scr.get("SCR2", (2,))[0] == 2 and scr.get("SCR3", (3,))[0] == 3
      and scr.get("SCR4", (4,))[0] == 4 and scr.get("SCR5", (5,))[0] == 5
      and g0 == 0 and r0 == 0 and c0 == 0
      and r1 == 1792 and can1 == 72 and tru1 == 48
      and rock2 == 69 and bone2 == 36 and skullw2 == 27 and skullb2 == 2
      and lair_road2 == 0
      and lake_deep == 6144 and lake_surf == 1344 and lake_ripple == 192
      and lake_gate <= 8
      and cave_void == 40960 and cave_stal == 176 and cave_detw == 109
      and cave_detb == 2 and cave_floor == 5856
      and g5 == 54 and r5 == 1792 and can5 == 48 and tru5 == 32)
print("RESULT:", "FCEUX OVERWORLD OK" if ok else "FCEUX OVERWORLD ISSUE")
sys.exit(0 if ok else 1)