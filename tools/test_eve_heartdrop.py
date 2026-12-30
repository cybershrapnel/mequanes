# tools/test_eve_heartdrop.py — M7a: heart item drop.
# Every 4th kill offset (kills 2, 6, 10...) drops a heart at the crawler's death
# spot (DROP_X, y=208 — sits on the ground line); a DAMAGED Eve (HP<3) picks it
# up walking over it (heal +1, cap 3); a full-HP Eve leaves it for later.
# Expected heart red-px count is COMPUTED from the ROM's CHR bytes (tile 23),
# never hand-counted.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu
from eve_nav import to_arena

BTN_START = 0x08; BTN_SELECT = 0x04; BTN_RIGHT = 0x80; BTN_LEFT = 0x40
EVE_HP = 0x19; E_DEFEATS = 0x1B; P_X = 0x10; DROP_ST = 0x35; DROP_X = 0x36; DROP_Y = 0x37
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
pal = nesemu.load_palette()
RED = (219, 40, 0)

# --- expected red px of the dropped heart (tile 23, CHR offset 23*16) ---
rom = open(ROM, "rb").read()
chr_base = len(rom) - 8192            # NROM: header 16 + PRG 16K + CHR 8K
t23 = rom[chr_base + 23*16 : chr_base + 24*16]
exp_red = 0
for r in range(8):
    for c in range(8):
        bit = 7 - c
        cid = (((t23[8+r] >> bit) & 1) << 1) | ((t23[r] >> bit) & 1)
        if cid == 1:                  # pal0 c1 = red, opaque
            exp_red += 1

def red_census(s, x0, y0):
    fb = s.bus.ppu.render(pal)
    n = 0
    for y in range(y0, y0 + 8):
        for x in range(x0, x0 + 8):
            i = (y * 256 + x) * 3
            if (fb[i], fb[i+1], fb[i+2]) == RED:
                n += 1
    return n

s = Sim(ROM); s.run(30)
s.run(3, BTN_START)
assert to_arena(s), "never reached the arena"
s.run(5)
assert s.rd(EVE_HP) == 3

def kill_to(n, cap=60):
    for _ in range(cap):
        s.run(3, BTN_SELECT)
        s.run(22)
        if s.rd(E_DEFEATS) >= n:
            return True
    return False

# --- kill 1: no drop (1 & 3 == 1) ---
k1 = kill_to(1)
no_drop_1 = k1 and s.rd(DROP_ST) == 0

# --- kill 2: heart drops at the death spot ---
k2 = kill_to(2)
s.run(2)                              # let the commit land slot 24
drop_ok = (k2 and s.rd(DROP_ST) == 1 and s.rd(DROP_Y) == 208
           and s.rd(0x0260) == 208 and s.rd(0x0261) == 23
           and s.rd(0x0262) == 0 and s.rd(0x0263) == s.rd(DROP_X))
dx = s.rd(DROP_X)

# --- pixel census RIGHT AFTER the drop: the next crawler is still inside its
#     60-frame respawn window, so nothing overlaps the heart. (The heart is the
#     LAST OAM slot = drawn behind everything; a respawned crawler standing on
#     it masks it to the transparent gaps — learned via the colour-map dump.)
census = red_census(s, dx, 209)
census_ok = census == exp_red
if not census_ok:                      # debug: dump the window colour map
    fb = s.bus.ppu.render(pal)
    name = {RED: "R", (255,255,255): "W", (0,170,0): "G", (130,0,243): "P",
            (0,113,239): "B", (93,150,255): "S", (65,44,0): "D", (255,190,178): "K"}
    print("window map x%d-%d y%d-%d:" % (dx, dx+7, 205, 220))
    for y in range(205, 221):
        row = ""
        for x in range(dx - 2, dx + 10):
            i = (y * 256 + x) * 3
            row += name.get((fb[i], fb[i+1], fb[i+2]), "?")
        print("  y%d %s" % (y, row))
    print("OAM rows 200-216:", [(i, s.rd(0x0200+4*i), s.rd(0x0201+4*i), s.rd(0x0203+4*i))
                                 for i in range(64) if 200 <= s.rd(0x0200+4*i) <= 216])

# --- full-HP Eve does NOT pick it up ---
s.run(60)
no_pick_full = s.rd(DROP_ST) == 1 and s.rd(EVE_HP) == 3

# --- walk over it: the crawler respawn zone guarantees a contact hit, then
#     the damaged Eve picks the heart up on arrival (heal back to 3) ---
dirbtn = BTN_RIGHT if dx > s.rd(P_X) + 4 else BTN_LEFT
ok, _ = s.hold_until(lambda: abs(s.rd(P_X) + 4 - dx) < 10, dirbtn, 400)
picked = False
for _ in range(400):                  # crawler patrol guarantees contact eventually
    s.run(1)
    if s.rd(DROP_ST) == 0 and s.rd(EVE_HP) == 3:
        picked = True
        break
walk_ok = ok and picked and s.rd(0x0260) == 0xF0

# --- START back to the hub: the drop never carries over ---
s.run(3, BTN_START)
s.run(5)
hub_ok = (s.rd(GAME_STATE := 0x0F) == 2 and s.rd(DROP_ST) == 0 and s.rd(0x0260) == 0xF0)

checks = [
    ("expected red from CHR == 32-ish", exp_red > 20),
    ("kill1 no drop", no_drop_1),
    ("kill2 heart drops + OAM slot24", drop_ok),
    ("full HP: no pickup", no_pick_full),
    ("heart census red==%d" % exp_red, census_ok),
    ("walk+contact -> pickup heal", walk_ok),
    ("hub clears the drop", hub_ok),
]
for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
print("drop@(%d,%d) census=%d exp=%d hp=%d defeats=%d" % (dx, s.rd(DROP_Y), census, exp_red,
      s.rd(EVE_HP), s.rd(E_DEFEATS)))
ok = all(o for _, o in checks)
print("RESULT:", "HEARTDROP OK" if ok else "HEARTDROP ISSUE")
sys.exit(0 if ok else 1)