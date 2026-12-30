# tools/test_eve_madness.py — M6 ability #3: Magenta Madness.
# Every 4th kill drops an orb (tile 51) at (40,176); walking into it sets
# MADNESS_T=150 (quarter-rate ticks ~= 600 frames). During madness a pulsing
# purple aura (tiles 49/50, slot 19) floats above Eve and crawler contact
# DEVOURS the enemy instead of hurting her (HP unchanged). Orb census: P20+B6.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu

BTN_START = 0x08; BTN_SELECT = 0x04; BTN_LEFT = 0x40; BTN_RIGHT = 0x80
P_X = 0x10; P_Y = 0x11; EVE_HP = 0x19; E_ALIVE = 0x18; E_DEFEATS = 0x1B
ORB_ST = 0x2E; ORB_X = 0x2F; ORB_Y = 0x30; MADNESS_T = 0x31
ORB_Y_S = 0x0250; ORB_TILE = 0x0251; ORB_ATTR = 0x0252; ORB_X_S = 0x0253
AURA_Y = 0x024C; AURA_TILE = 0x024D; AURA_ATTR = 0x024E; AURA_X = 0x024F
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
BUILD = os.path.join(ROOT, "rom", "build")
pal = nesemu.load_palette()
PURPLE = (130, 0, 243); BLUE = (0, 113, 239)

s = Sim(ROM); s.run(30); s.run(3, BTN_START)
from eve_nav import to_arena
assert to_arena(s), "never reached the arena"
s.run(5)
orb0 = s.rd(ORB_ST) == 0 and s.rd(AURA_Y) == 0xF0

# four laser kills — the beam intercepts each crawler near x=200..150, far from
# Eve (no contact risk); the 4th kill drops the orb
kill_cyc = None
for cyc in range(40):
    s.run(3, BTN_SELECT)
    s.run(22)
    if s.rd(E_DEFEATS) >= 4:
        kill_cyc = cyc
        break
drop_ok = (kill_cyc is not None and s.rd(ORB_ST) == 1
           and s.rd(ORB_X) == 40 and s.rd(ORB_Y) == 176
           and s.rd(ORB_Y_S) == 176 and s.rd(ORB_TILE) == 51
           and s.rd(ORB_ATTR) == 1 and s.rd(ORB_X_S) == 40)

# orb census (window from fixed spawn point; nothing else lives there)
fb = s.bus.ppu.render(pal)
purp = blue = 0
for y in range(177, 185):
    for x in range(40, 48):
        i = (y*256 + x)*3
        c = (fb[i], fb[i+1], fb[i+2])
        if c == PURPLE: purp += 1
        elif c == BLUE: blue += 1
orb_census_ok = (purp == 20 and blue == 6)

# walk left into the orb -> madness
pick_f = None
for f in range(1, 121):
    s.run(1, BTN_LEFT)
    if s.rd(MADNESS_T) > 0:
        pick_f = f
        break
madness_on = (pick_f is not None and 140 <= s.rd(MADNESS_T) <= 150
              and s.rd(ORB_ST) == 0)
mad_t = s.rd(MADNESS_T)   # capture NOW — the expiry loop later drains it to 0
px = s.rd(P_X)
aura_oam_ok = (s.rd(AURA_Y) == s.rd(P_Y) - 8 and s.rd(AURA_X) == px + 4
               and s.rd(AURA_TILE) in (49, 50) and s.rd(AURA_ATTR) == 1)

# aura census: purple-only window above Eve's head (sky blue is NOT pal1 blue)
fb = s.bus.ppu.render(pal)
ap = ab = 0
for y in range(185, 193):
    for x in range(px + 4, px + 12):
        i = (y*256 + x)*3
        c = (fb[i], fb[i+1], fb[i+2])
        if c == PURPLE: ap += 1
        elif c == BLUE: ab += 1
aura_census_ok = (ab == 0 and ap in (8, 12))
nesemu.write_png(os.path.join(BUILD, "eve_madness.png"), 256, 240, fb)

# contact-kill: let the respawning crawler walk into madness-Eve — she loses NO hp
hp0 = s.rd(EVE_HP)
wait_alive = None
for f in range(1, 151):
    s.run(1)
    if s.rd(E_ALIVE) == 1:
        wait_alive = f
        break
dev_f = None
for f in range(1, 251):
    s.run(1)
    if s.rd(E_ALIVE) == 0:
        dev_f = f
        break
contact_ok = (wait_alive is not None and dev_f is not None
              and s.rd(EVE_HP) == hp0 and s.rd(E_DEFEATS) >= 5)

# expiry: walk right (away from the orb drop zone), then wait out the madness
for f in range(1, 101):
    s.run(1, BTN_RIGHT)
    if s.rd(P_X) >= 140:
        break
exp_f = None
for f in range(1, 701):
    s.run(1)
    if s.rd(MADNESS_T) == 0:
        exp_f = f
        break
expire_ok = exp_f is not None and s.rd(AURA_Y) == 0xF0

print("orb idle:  hidden at arena start            -> %s" % orb0)
print("drop:      4th kill (cyc %s) drops orb @40,176 tile 51 -> %s" % (kill_cyc, drop_ok))
print("orb cens:  purple=%d blue=%d (expect 20/6)  -> %s" % (purp, blue, orb_census_ok))
print("pickup:    madness at f+%s MADNESS_T=%d      -> %s" % (pick_f, mad_t, madness_on))
print("aura OAM:  Y=P_Y-8 X=P_X+4 tile 49/50 attr1 -> %s" % aura_oam_ok)
print("aura cens: purple=%d blue=%d (expect 8/12 + 0) -> %s" % (ap, ab, aura_census_ok))
print("contact:   crawler devoured at f+%s, HP %d->%d  -> %s"
      % (dev_f, hp0, s.rd(EVE_HP), contact_ok))
print("expire:    madness over at f+%s, aura hidden -> %s" % (exp_f, expire_ok))
ok = orb0 and drop_ok and orb_census_ok and madness_on and aura_oam_ok and aura_census_ok and contact_ok and expire_ok
print("RESULT:", "MADNESS OK" if ok else "MADNESS ISSUE")
sys.exit(0 if ok else 1)