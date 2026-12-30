# tools/test_eve_levelup.py — M7b: XP/leveling = max-HP growth.
# Level 2 at 10 kills, level 3 at 25: MAX_HP +1, full heal, 60-frame
# invincibility flash. The hearts HUD grows with MAX_HP (slots 25/26 at
# X=40/48, hidden while MAX_HP < 4/5). Expected heart px counts are COMPUTED
# from the ROM's CHR bytes (tile 23 full = 32 px, tile 24 empty = 14 px).
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu
from eve_nav import to_arena

BTN_START = 0x08; BTN_SELECT = 0x04
EVE_HP = 0x19; INVNC_T = 0x1A; E_DEFEATS = 0x1B; MAX_HP = 0x38
GAME_STATE = 0x0F
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
pal = nesemu.load_palette()
RED = (219, 40, 0)

# --- heart tile pixel counts, computed from the ROM's CHR ---
rom = open(ROM, "rb").read()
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
FULL, EMPTY = tile_px(23), tile_px(24)   # 32, 14

def heart_census(s):
    fb = s.bus.ppu.render(pal)
    n = 0
    for y in range(17, 25):
        for x in range(16, 56):
            i = (y * 256 + x) * 3
            if (fb[i], fb[i+1], fb[i+2]) == RED:
                n += 1
    return n

s = Sim(ROM); s.run(30)
s.run(3, BTN_START)
assert to_arena(s), "never reached the arena"
s.run(5)

# --- level 1 baseline ---
base_ok = (s.rd(MAX_HP) == 3 and s.rd(EVE_HP) == 3
           and s.rd(0x0264) == 0xF0 and s.rd(0x0268) == 0xF0)
c_base = heart_census(s)

def kill_to(n, cap=80):
    for _ in range(cap):
        s.run(3, BTN_SELECT)
        s.run(22)
        if s.rd(E_DEFEATS) >= n:
            return True
    return False

# --- level 2 at 10 kills: MAX 4, full heal, flash, heart 3 appears ---
k10 = kill_to(10)
s.run(2)
inv = s.rd(INVNC_T)
lvl2_ok = (k10 and s.rd(MAX_HP) == 4 and s.rd(EVE_HP) == 4
           and 30 <= inv <= 60
           and s.rd(0x0264) == 16 and s.rd(0x0265) == 23
           and s.rd(0x0266) == 0 and s.rd(0x0267) == 40
           and s.rd(0x0268) == 0xF0)
c_lvl2 = heart_census(s)

# --- damaged at level 2: heart 3 shows EMPTY (3 full + 1 empty) ---
hit = False
for _ in range(900):                  # crawler respawn zone -> contact hit
    s.run(1)
    if s.rd(EVE_HP) == 3:
        hit = True
        break
s.run(2)
dmg_ok = hit and s.rd(0x0265) == 24   # heart 3 tile = empty outline
c_dmg = heart_census(s)

# --- level 3 at 25 kills: MAX 5, full heal, heart 4 appears ---
k25 = kill_to(25)
s.run(2)
lvl3_ok = (k25 and s.rd(MAX_HP) == 5 and s.rd(EVE_HP) == 5
           and s.rd(0x0268) == 16 and s.rd(0x0269) == 23
           and s.rd(0x026A) == 0 and s.rd(0x026B) == 48)
c_lvl3 = heart_census(s)

# --- MAX_HP persists across the arena->hub trip ---
s.run(3, BTN_START)
s.run(5)
persist_ok = s.rd(GAME_STATE) == 2 and s.rd(MAX_HP) == 5

checks = [
    ("level1 baseline (MAX3, slots hidden)", base_ok),
    ("level1 census == 3*%d" % FULL, c_base == 3*FULL),
    ("level2 @10: MAX4 heal flash + slot25", lvl2_ok),
    ("level2 census == 4*%d" % FULL, c_lvl2 == 4*FULL),
    ("damaged: heart3 empty", dmg_ok),
    ("damaged census == 3F+1E", c_dmg == 3*FULL + EMPTY),
    ("level3 @25: MAX5 + slot26", lvl3_ok),
    ("level3 census == 5*%d" % FULL, c_lvl3 == 5*FULL),
    ("hub keeps MAX5", persist_ok),
]
for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
print("censuses: base=%d lvl2=%d dmg=%d lvl3=%d (exp %d/%d/%d/%d) inv=%d hp=%d max=%d"
      % (c_base, c_lvl2, c_dmg, c_lvl3, 3*FULL, 4*FULL, 3*FULL+EMPTY, 5*FULL, inv,
         s.rd(EVE_HP), s.rd(MAX_HP)))
ok = all(o for _, o in checks)
print("RESULT:", "LEVELUP OK" if ok else "LEVELUP ISSUE")
sys.exit(0 if ok else 1)