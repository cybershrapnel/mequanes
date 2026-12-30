# tools/test_eve_laser.py — M6 red eye laser (SELECT): beam spawns at eye height,
# flies 6 px/frame, eats the crawler via the shared kill path, hides when idle.
# Reads the OAM shadow (slots 16-17, $0240-$024F) + ZP state, then a pixel census
# of the beam core (expect white 24 / red 32 from tile 43 x2 slots).
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu

BTN_START = 0x08; BTN_SELECT = 0x04
LASER_Y = 0x0240; LASER_TILE = 0x0241; LASER_X16 = 0x0243
LASER_T = 0x24; E_ALIVE = 0x18; E_DEFEATS = 0x1B; P_X = 0x10
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
BUILD = os.path.join(ROOT, "rom", "build")
pal = nesemu.load_palette()

s = Sim(ROM); s.run(30); s.run(3, BTN_START)
from eve_nav import to_arena
assert to_arena(s), "never reached the arena"
s.run(5)
hidden0 = s.rd(LASER_Y) == 0xF0

# fire (SELECT tap held 3f for the input-latency margin)
s.run(3, BTN_SELECT)
spawn_t, spawn_tile, spawn_y = s.rd(LASER_T), s.rd(LASER_TILE), s.rd(LASER_Y)
x0 = s.rd(LASER_X16)

# flies right at 6 px/frame
s.run(1); x1 = s.rd(LASER_X16)
fly_ok = (x1 - x0) % 256 == 6

# keeps flying until it eats the patrolling crawler
kill_f = None
for f in range(1, 26):
    s.run(1)
    if s.rd(E_ALIVE) == 0:
        kill_f = f
        break
kill_ok = (kill_f is not None and s.rd(E_DEFEATS) >= 1
           and s.rd(LASER_T) == 0 and s.rd(LASER_Y) == 0xF0)

# census: refire with the arena empty (respawn pending), beam clear of Eve's sprite
s.run(3, BTN_SELECT)
s.run(4)
fb = s.bus.ppu.render(pal)
px = s.rd(P_X)
white = red = 0
for y in range(194, 200):
    for x in range(px + 20, 256):     # Eve spans P_X..P_X+16 — stay clear of her hair
        i = (y*256 + x)*3
        if (fb[i], fb[i+1], fb[i+2]) == (255, 255, 255): white += 1
        elif (fb[i], fb[i+1], fb[i+2]) == (219, 40, 0): red += 1
census_ok = (white == 24 and red == 32)
nesemu.write_png(os.path.join(BUILD, "eve_laser.png"), 256, 240, fb)

print("hidden: $0240=0xF0 at PLAY start -> %s" % hidden0)
print("spawn:  T=%d tile=%d Y=%d (expect T>0, tile=43, Y=192)" % (spawn_t, spawn_tile, spawn_y))
print("fly:    x %d -> %d (+%d, expect +6)" % (x0, x1, (x1 - x0) % 256))
print("kill:   enemy down after %s beam frames, defeats=%d, beam consumed+hidden=%s"
      % (kill_f, s.rd(E_DEFEATS), kill_ok))
print("census: white=%d red=%d (expect 24/32), P_X=%d" % (white, red, px))
ok = hidden0 and spawn_tile == 43 and spawn_t > 0 and spawn_y == 192 and fly_ok and kill_ok and census_ok
print("RESULT:", "LASER OK" if ok else "LASER ISSUE")
sys.exit(0 if ok else 1)