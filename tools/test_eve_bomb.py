# tools/test_eve_bomb.py — M6 ability #2: black-hole bomb (DOWN+B).
# Throw arcs (VY=-6, gravity +1, VX=±4), lands at OAM Y=208, opens a 90-frame
# vortex (tiles 47/48 pulse) that devours the crawler via the shared kill path.
# Reads ZP + OAM shadow (slot 18, $0248-$024B), then a pixel census of the landed
# vortex: tile 47 = purple16+blue4, tile 48 = purple12+blue4 (tools/eve_bomb.py).
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu

BTN_START = 0x08; BTN_B = 0x02; BTN_DOWN = 0x20
GAME_STATE = 0x0F; P_X = 0x10; E_ALIVE = 0x18; E_DEFEATS = 0x1B
BOMB_ST = 0x28; BOMB_X = 0x29; BOMB_Y = 0x2A; BH_T = 0x2D
BOMB_YS = 0x0248; BOMB_TILE = 0x0249; BOMB_ATTR = 0x024A
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
BUILD = os.path.join(ROOT, "rom", "build")
pal = nesemu.load_palette()
PURPLE = (130, 0, 243); BLUE = (0, 113, 239)   # sprite pal1 c2 / c1

s = Sim(ROM); s.run(30); s.run(3, BTN_START)

# the hub must NOT throw bombs (abilities are arena-only)
s.run(3, BTN_DOWN | BTN_B)
hub_safe = s.rd(BOMB_ST) == 0 and s.rd(BOMB_YS) == 0xF0

from eve_nav import to_arena
assert to_arena(s), "never reached the arena"
s.run(5)

# throw: DOWN held + B tap -> in flight, sphere tile 46, pal1 attr
s.run(3, BTN_DOWN | BTN_B)
spawn = (s.rd(BOMB_ST) == 1 and s.rd(BOMB_TILE) == 46
         and s.rd(BOMB_ATTR) == 1 and s.rd(BOMB_Y) < 208)

# arc: +4 px/frame right, still rising (checked on the frame right after capture)
x0 = s.rd(BOMB_X); y0 = s.rd(BOMB_Y)
s.run(1)
fly_ok = ((s.rd(BOMB_X) - x0) % 256 == 4 and s.rd(BOMB_Y) < y0)

# re-throw while one is active is blocked (and cracks no whip)
s.run(3, BTN_DOWN | BTN_B)
block_ok = s.rd(BOMB_ST) == 1

# lands -> vortex (state 2), Y pinned to 208, BH_T=90, pulse tile 47/48
land_f = None
for f in range(1, 31):
    s.run(1)
    if s.rd(BOMB_ST) == 2:
        land_f = f
        break
land_ok = (land_f is not None and s.rd(BOMB_Y) == 208
           and 85 <= s.rd(BH_T) <= 90 and s.rd(BOMB_TILE) in (47, 48))
land_bh = s.rd(BH_T)   # capture NOW — prints run after later loops

# the crawler (patrolling left from 200) walks into the vortex and is devoured;
# the vortex itself persists (chain-kill potential)
dev_f = None
for f in range(1, 41):
    s.run(1)
    if s.rd(E_ALIVE) == 0:
        dev_f = f
        break
devour_ok = (dev_f is not None and s.rd(E_DEFEATS) >= 1 and s.rd(BOMB_ST) == 2)
dev_st = s.rd(BOMB_ST)  # capture NOW (the vortex may expire before the prints)

# census: landed vortex pixels (window from live ZP — position-independent)
bx = s.rd(BOMB_X)
fb = s.bus.ppu.render(pal)
purp = blue = 0
for y in range(209, 218):
    for x in range(bx, bx + 8):
        i = (y*256 + x)*3
        c = (fb[i], fb[i+1], fb[i+2])
        if c == PURPLE: purp += 1
        elif c == BLUE: blue += 1
census_ok = (blue == 4 and purp + blue in (16, 20))
nesemu.write_png(os.path.join(BUILD, "eve_bomb.png"), 256, 240, fb)

# expiry: vortex closes, slot hidden again
exp_f = None
for f in range(1, 101):
    s.run(1)
    if s.rd(BOMB_ST) == 0:
        exp_f = f
        break
expire_ok = exp_f is not None and s.rd(BOMB_YS) == 0xF0

print("hub safe:  DOWN+B on the hub throws nothing -> %s" % hub_safe)
print("spawn:     ST=1 tile=46 attr=1 in the air -> %s" % spawn)
print("block:     re-throw while active ignored  -> %s" % block_ok)
print("arc:       x %d->%d (+%d), y %d->%d (rising) -> %s"
      % (x0, s.rd(BOMB_X), (s.rd(BOMB_X) - x0) % 256, y0, s.rd(BOMB_Y), fly_ok))
print("land:      state 2 at f+%s, Y=208 BH_T=%d tile=%d -> %s"
      % (land_f, land_bh, s.rd(BOMB_TILE), land_ok))
print("devour:    crawler down at f+%s defeats=%d vortex persists=%s -> %s"
      % (dev_f, s.rd(E_DEFEATS), dev_st == 2, devour_ok))
print("census:    purple=%d blue=%d (expect P+B 16/20, B=4) @x%d -> %s"
      % (purp, blue, bx, census_ok))
print("expire:    vortex closed at f+%s, slot hidden -> %s" % (exp_f, expire_ok))
ok = hub_safe and spawn and block_ok and fly_ok and land_ok and devour_ok and census_ok and expire_ok
print("RESULT:", "BOMB OK" if ok else "BOMB ISSUE")
sys.exit(0 if ok else 1)