# tools/test_eve_scroll.py — M12 scroll stage (column-shift scrolling level).
# UP on the overworld enters GAME_STATE 5: a 3-screen-wide level in a WRAM
# buffer with ROLLING HILLS + PITS.  NT0 is the visible 32-column window,
# column-shift re-rendered every 8 px of camera travel; SCROLL_X = CAM & 7 gives
# sub-tile smoothness.  Eve's Y follows the terrain, she jumps (A) with
# level-space gravity, and HILL_PAT==5 columns are pits: fall in and you respawn
# at the last safe spot (the Y=212 threshold fires before horizontal drift can
# carry you across), so pits must be JUMPED.  Verified on nesemu here and FCEUX
# via probe_fceux_scroll.lua + analyze_eve_scroll_fceux.py.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu
BTN_START = 0x08; BTN_UP = 0x10; BTN_RIGHT = 0x80; BTN_A = 0x01
GAME_STATE = 0x0F
OAM_Y = 0x0200; OAM_X = 0x0203          # Eve's committed screen Y / X
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
pal = nesemu.load_palette()
SKY = (93, 150, 255); GRN = (0, 170, 0); DIRT = (65, 44, 0)

def census(s, x0, x1, y0, y1, rgb):
    fb = s.bus.ppu.render(pal)
    n = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            i = (y*256 + x)*3
            if (fb[i], fb[i+1], fb[i+2]) == rgb:
                n += 1
    return n

def enter():
    s = Sim(ROM); s.run(30); s.run(3, BTN_START); s.run(5)
    s.run(3, BTN_UP); s.run(20)                    # UP -> scroll stage
    return s

s = enter()
enter_ok = s.rd(GAME_STATE) == 5
y0 = s.rd(OAM_Y); x0 = s.rd(OAM_X)
start_ok = (y0 == 192 and x0 == 40)                # flat start: Y=GROUND_Y, X=40

# level renders: ground rows 27-29 (grass+dirt; pits punch a few columns) + crests
ground_g = census(s, 0, 256, 216, 240, GRN)
ground_d = census(s, 0, 256, 216, 240, DIRT)
hills = census(s, 0, 256, 200, 216, GRN)

# terrain-follow: run east 24f (cols 5-11, before the col-13 pit) — Y dips on the hill
miny = 192
for _ in range(24):
    s.run(1, BTN_RIGHT)
    yv = s.rd(OAM_Y)
    if yv < miny:
        miny = yv
follow_ok = miny <= 176

# pit hazard: keep running right into the pit — Y must spike (fall) past 200
maxy = 0
for _ in range(22):
    s.run(1, BTN_RIGHT)
    yv = s.rd(OAM_Y)
    if yv > maxy:
        maxy = yv
hazard_ok = maxy > 200

# pit solution + camera: fresh run, jump the pit, land past it (screen X -> 120)
s2 = enter()
s2.run(27, BTN_RIGHT)                              # approach the col-12 pit edge
s2.run(2, BTN_A | BTN_RIGHT)                       # jump while running
jy = []
for _ in range(18):
    s2.run(1, BTN_RIGHT)
    jy.append(s2.rd(OAM_Y))
jump_ok = max(jy) < 212 and jy[-1] <= 200          # clean arc, landed on terrain
cam_x = s2.rd(OAM_X)
cam_ok = cam_x == 120                              # camera following past the pit

s.run(3, BTN_START); s.run(5)                      # START -> overworld
exit_ok = s.rd(GAME_STATE) == 2

checks = [
    ("enter scroll stage (UP -> state 5)", enter_ok),
    ("Eve starts flat Y=192 X=40 (%d,%d)" % (y0, x0), start_ok),
    ("ground renders rows 27-29 (green=%d dirt=%d)" % (ground_g, ground_d),
     ground_g > 1000 and ground_d > 3500),
    ("hill crests render rows 25-26 green=%d" % hills, hills > 100),
    ("terrain-follow: hill min Y=%d <= 176" % miny, follow_ok),
    ("pit hazard: fall spikes Y=%d > 200 (respawn)" % maxy, hazard_ok),
    ("pit jump-over: clean arc (max Y=%d < 212) + landed" % max(jy), jump_ok),
    ("camera follow past pit screenX==120 (%d)" % cam_x, cam_ok),
    ("exit (START -> state 2)", exit_ok),
]
allok = True
for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
    allok = allok and ok
print("RESULT:", "SCROLL OK" if allok else "SCROLL FAIL")
sys.exit(0 if allok else 1)