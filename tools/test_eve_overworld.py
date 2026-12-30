# tools/test_eve_overworld.py — M6 overworld hub + M10 lair + M10+ lake + cave.
# 6 discrete screens: START -> screen 0 (open plains: NO gate/road/trees);
# east -> screen 1 (forest road: white stripe rows 217-223 = 1792 px, 3 trees
# canopy 24 green + trunk 16 brown each); east -> screen 2 (M10 BOSS LAIR —
# rocky badlands: 3 rock spires 23 brown, 2 bone piles 18 white, skull 27W+2B);
# east -> screen 3 (M10+ LAKE — water rows 26-29 in BG pal2: deep band 6144,
# surface 1344 + 192 ripple in the x64-255 window, no gate); east -> screen 4
# (M10+ CAVE — black-void backdrop, rock ceiling/floor, 4 stalactites 176 brown,
# floor detail 109 white + 2 brown, floor rock 5856 brown); east -> screen 5
# (gate approach: gate white 54, road 1792, 2 trees canopy 48 + trunk 32); into
# the gate -> arena (state 1); START in the arena -> hub (screen 5 kept).
#
# SETTLING: census renders after s.run(3) idle frames (1-frame OAM lag is
# inherent to the NES; see git history).  Art expectations computed from
# tools/eve_gate.py + eve_scenery.py + eve_lair.py + eve_ow2.py.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu

BTN_START = 0x08; BTN_RIGHT = 0x80
GAME_STATE = 0x0F; OW_SCR = 0x27; E_ALIVE = 0x18
HEART0 = 0x0235; ENEMY_Y = 0x0218
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
BUILD = os.path.join(ROOT, "rom", "build")
pal = nesemu.load_palette()
WHITE = (255, 255, 255); GREEN = (0, 170, 0); BROWN = (65, 44, 0)
DEEPBLUE = (32, 56, 239); SURFBLUE = (60, 190, 255); BLACK = (0, 0, 0)  # $12/$21/cave

def count(fb, x0, y0, x1, y1, rgb):
    n = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            i = (y*256 + x)*3
            if (fb[i], fb[i+1], fb[i+2]) == rgb:
                n += 1
    return n

def gate_white(fb):    # gate tiles: col 30 rows 24-26 -> x240-247, y192-215
    return count(fb, 240, 192, 248, 216, WHITE)

def road_white(fb):    # road stripe below the sprite boot row: y217-223
    return count(fb, 0, 217, 256, 224, WHITE)

def canopy_green(fb, col):   # canopy tile: row 25 -> y200-207 (24 px/tree)
    return count(fb, col*8, 200, col*8+8, 208, GREEN)

def trunk_brown(fb, col):    # row 26 -> y208-215: tree trunk (16) / rock (23)
    return count(fb, col*8, 208, col*8+8, 216, BROWN)

def row26_white(fb, col):    # row 26 -> y208-215: bone pile (18) / skull (27)
    return count(fb, col*8, 208, col*8+8, 216, WHITE)

s = Sim(ROM); s.run(30); s.run(3, BTN_START); s.run(3)
st = s.rd(GAME_STATE); ow0 = s.rd(OW_SCR)
heart = s.rd(HEART0); enemy_hidden = s.rd(ENEMY_Y) == 0xF0
fb0 = s.bus.ppu.render(pal)                    # screen 0: open plains only
g0 = gate_white(fb0); r0 = road_white(fb0); c0 = canopy_green(fb0, 4)

def east_to(target):
    f = 0
    while s.rd(OW_SCR) != target and f < 300:
        s.run(1, BTN_RIGHT); f += 1
    s.run(3)                                   # settle: fresh OAM + idle pose
    return s.rd(OW_SCR) == target

on1 = east_to(1)
fb1 = s.bus.ppu.render(pal)                    # screen 1: forest road
nesemu.write_png(os.path.join(BUILD, "eve_road.png"), 256, 240, fb1)
r1 = road_white(fb1)
can1 = sum(canopy_green(fb1, c) for c in (4, 13, 22))
tru1 = sum(trunk_brown(fb1, c) for c in (4, 13, 22))

on2 = east_to(2)
fb2 = s.bus.ppu.render(pal)                    # screen 2: boss-lair badlands
nesemu.write_png(os.path.join(BUILD, "eve_lair.png"), 256, 240, fb2)
rock2 = sum(trunk_brown(fb2, c) for c in (3, 12, 21))     # 3 x 23 = 69
bone2 = sum(row26_white(fb2, c) for c in (7, 17))         # 2 x 18 = 36
skullw2 = row26_white(fb2, 27)                           # 27
skullb2 = trunk_brown(fb2, 27)                           # 2 (eyes)
lair_road2 = road_white(fb2)                             # 0 (no road on the lair)

# --- M10+ lake (screen 3): water replaces the hills+ground rows 26-29 ---
on3 = east_to(3)
fb3 = s.bus.ppu.render(pal)                    # screen 3: lake crossing
nesemu.write_png(os.path.join(BUILD, "eve_lake.png"), 256, 240, fb3)
lake_deep   = count(fb3, 0, 216, 256, 240, DEEPBLUE)    # rows 27-29 = 6144
lake_surf   = count(fb3, 64, 208, 256, 216, SURFBLUE)   # surface x64-255 = 1344
lake_ripple = count(fb3, 64, 208, 256, 216, WHITE)      # surface ripple  = 192
lake_gate   = gate_white(fb3)                           # ~8 = ripple only, no gate

# --- M10+ cave (screen 4): black-void backdrop + rock/stalactite/crystal ---
on4 = east_to(4)
fb4 = s.bus.ppu.render(pal)                    # screen 4: cave interior
nesemu.write_png(os.path.join(BUILD, "eve_cave.png"), 256, 240, fb4)
cave_void   = count(fb4, 0, 32, 256, 192, BLACK)        # rows 4-23 = 40960 (backdrop+cloud erase)
cave_stal   = sum(count(fb4, c*8, 24, c*8+8, 32, BROWN) for c in (5, 12, 19, 26))  # 4x44 = 176
cave_detw   = (count(fb4, 64, 208, 72, 216, WHITE) + count(fb4, 96, 208, 104, 216, WHITE)
               + count(fb4, 128, 208, 136, 216, WHITE) + count(fb4, 160, 208, 168, 216, WHITE))  # 109
cave_detb   = count(fb4, 128, 208, 136, 216, BROWN)    # skull eyes = 2
cave_floor  = count(fb4, 0, 216, 256, 240, BROWN)      # rows 27-29 = 96x61 = 5856

# --- M10+ gate moved to screen 5 ---
on5 = east_to(5)
fb5 = s.bus.ppu.render(pal)                    # screen 5: gate approach
nesemu.write_png(os.path.join(BUILD, "eve_overworld.png"), 256, 240, fb5)
g5 = gate_white(fb5); r5 = road_white(fb5)
can5 = sum(canopy_green(fb5, c) for c in (24, 26))
tru5 = sum(trunk_brown(fb5, c) for c in (24, 26))

f = 0
while s.rd(GAME_STATE) != 1 and f < 300:       # into the gate -> arena
    s.run(1, BTN_RIGHT); f += 1
in_arena = s.rd(GAME_STATE) == 1 and s.rd(E_ALIVE) == 1 and s.rd(ENEMY_Y) != 0xF0

s.run(2, BTN_START)                            # START in arena -> hub
back = s.rd(GAME_STATE) == 2 and s.rd(OW_SCR) == 5

print("start:    state=%d ow_scr=%d (expect 2 / 0)" % (st, ow0))
print("hub hud:  heart0=%d (expect 23)  crawler hidden=%s" % (heart, enemy_hidden))
print("screen0:  gate=%d road=%d canopy=%d (all expect 0 — open plains)" % (g0, r0, c0))
print("screen1:  on=%s road=%d (1792) canopy=%d (72) trunk=%d (48)" % (on1, r1, can1, tru1))
print("screen2:  on=%s ROCK=%d (69) bone=%d (36) skullW=%d (27) skullB=%d (2) road=%d (0)"
      % (on2, rock2, bone2, skullw2, skullb2, lair_road2))
print("screen3:  on=%s LAKE deep=%d (6144) surf=%d (1344) ripple=%d (192) gatewin=%d (<=8)"
      % (on3, lake_deep, lake_surf, lake_ripple, lake_gate))
print("screen4:  on=%s CAVE void=%d (40960) stal=%d (176) detW=%d (109) detB=%d (2) floor=%d (5856)"
      % (on4, cave_void, cave_stal, cave_detw, cave_detb, cave_floor))
print("screen5:  on=%s gate=%d (54) road=%d (1792) canopy=%d (48) trunk=%d (32)"
      % (on5, g5, r5, can5, tru5))
print("arena:    entered=%s   START-back-to-hub=%s" % (in_arena, back))
ok = (st == 2 and ow0 == 0 and heart == 23 and enemy_hidden
      and g0 == 0 and r0 == 0 and c0 == 0
      and on1 and r1 == 1792 and can1 == 72 and tru1 == 48
      and on2 and rock2 == 69 and bone2 == 36 and skullw2 == 27
      and skullb2 == 2 and lair_road2 == 0
      and on3 and lake_deep == 6144 and lake_surf == 1344 and lake_ripple == 192
      and lake_gate <= 8
      and on4 and cave_void == 40960 and cave_stal == 176 and cave_detw == 109
      and cave_detb == 2 and cave_floor == 5856
      and on5 and g5 == 54 and r5 == 1792 and can5 == 48 and tru5 == 32
      and in_arena and back)
print("RESULT:", "OVERWORLD OK" if ok else "OVERWORLD ISSUE")
sys.exit(0 if ok else 1)