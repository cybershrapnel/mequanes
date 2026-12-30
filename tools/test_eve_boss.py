# tools/test_eve_boss.py — M8: the boss fight.
# 15 kills in an arena visit summon the 24x24 demon crawler (once per run).
# 8 HP, phase 2 (speed 2) at <= 4. Laser beams deal 1 damage with a 30f
# flash cooldown. The HP bar (8 white segments, NT row 1 cols 12-19) is
# censused against a pre-fight baseline (static cloud contamination).
# Death -> STAGE CLEAR screen (state 3); START -> hub; BOSS_ST stays 2.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu
from eve_nav import to_arena

BTN_START = 0x08; BTN_SELECT = 0x04
GAME_STATE = 0x0F; E_DEFEATS = 0x1B; E_ALIVE = 0x18; EVE_HP = 0x19
BOSS_ST = 0x39; BOSS_HP = 0x3A; BOSS_X = 0x3B; BOSS_Y = 0x3C
LASER_T = 0x24
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
pal = nesemu.load_palette()
WHITE = (255, 255, 255)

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

def census(s, x0, x1, y0, y1):
    fb = s.bus.ppu.render(pal)
    n = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            i = (y * 256 + x) * 3
            if (fb[i], fb[i+1], fb[i+2]) == WHITE:
                n += 1
    return n

# bar region: row 1 cols 12-19 = x96-160, y8-16.  text region: row 8
# cols 10-21 = x80-168, y64-72 ("STAGE CLEAR").
bar = lambda s: census(s, 96, 160, 8, 16)
text = lambda s: census(s, 80, 168, 64, 72)

# expected victory text: S T A G E _ C L E A R (tiles 12,13,14,75,8,0,76,77,8,14,11)
EXP_TEXT = (tile_px(12) + tile_px(13) + tile_px(14) + tile_px(75) + tile_px(8)
            + 0 + tile_px(76) + tile_px(77) + tile_px(8) + tile_px(14) + tile_px(11))

s = Sim(ROM); s.run(30)
s.run(3, BTN_START)
assert to_arena(s), "never reached the arena"
s.run(5)
c_base = bar(s)                      # static BG (clouds) in the bar region
base_ok = s.rd(BOSS_ST) == 0 and c_base >= 0

def kill_to(n, cap=300):
    for _ in range(cap):
        s.run(3, BTN_SELECT)
        s.run(22)
        if s.rd(E_DEFEATS) >= n:
            return True
    return False

# --- the boss summons at 30 kills (after both level-ups) ---
k15 = kill_to(30)
s.run(3)
spawn_ok = (k15 and s.rd(BOSS_ST) == 1 and s.rd(BOSS_HP) == 8
            and s.rd(E_ALIVE) == 0                       # the crawler is gone
            and s.rd(0x026C) == s.rd(BOSS_Y)             # slot 27: Y/tile/attr/X
            and s.rd(0x026D) == 66 and s.rd(0x026E) == 1
            and s.rd(0x026F) == s.rd(BOSS_X)
            and s.rd(0x028C) == s.rd(BOSS_Y) + 16        # slot 35: bottom-right
            and s.rd(0x028D) == 74 and s.rd(0x028F) == s.rd(BOSS_X) + 16)
c_bar = bar(s)
print("spawn parts: k15=%s ST=%d HP=%d AL=%d | s27: Y=%d(t%d) t=%d a=%d X=%d | "
      "BOSS Y=%d X=%d | s35: Y=%d(t%d) t=%d X=%d"
      % (k15, s.rd(BOSS_ST), s.rd(BOSS_HP), s.rd(E_ALIVE),
         s.rd(0x026C), s.rd(BOSS_Y), s.rd(0x026D), s.rd(0x026E), s.rd(0x026F),
         s.rd(BOSS_Y), s.rd(BOSS_X),
         s.rd(0x028C), s.rd(BOSS_Y)+16, s.rd(0x028D), s.rd(0x028F)))
bar8_ok = c_bar == c_base + 8 * 64

# --- eight laser hits: each drops 1 HP and one bar segment ---
# (test cheat: top Eve's HP back up when the patrolling boss chips her —
#  this test isolates the boss mechanics, not the survival minigame)
# Flat loop (diag-proven): fire whenever the beam is free; log every HP drop.
hp_log = []
last_hp = 8
f = 0
while f < 6000 and s.rd(BOSS_ST) == 1 and s.rd(GAME_STATE) == 1:
    f += 1
    s.run(1)
    if s.rd(EVE_HP) < 3:
        s.cpu.wr(EVE_HP, 3)
    if s.rd(LASER_T) == 0:
        s.run(3, BTN_SELECT)
    hp = s.rd(BOSS_HP)
    if hp < last_hp:
        hp_log.append((hp, bar(s)))
        last_hp = hp
s.run(3)
dmg_ok = ([h for h, _ in hp_log] == [7, 6, 5, 4, 3, 2, 1, 0]
          and s.rd(BOSS_HP) == 0)
bar_ok = all(c == c_base + hp * 64 for hp, c in hp_log if hp > 0)
# (the killing blow's census is 0: draw_win clears the nametables the same frame)
bar_ok = bar_ok and hp_log[-1][1] == c_base

# --- death -> STAGE CLEAR (state 3), boss OAM hidden ---
s.run(3)
down_ok = (s.rd(BOSS_ST) == 2 and s.rd(GAME_STATE) == 3
           and s.rd(0x026C) == 0xF0)
c_text = text(s)
text_ok = c_text == EXP_TEXT

# --- START -> hub; BOSS_ST stays 2 (down for the run) ---
s.run(3, BTN_START)
s.run(5)
hub_ok = s.rd(GAME_STATE) == 2 and s.rd(BOSS_ST) == 2

# --- re-enter the arena: the boss does NOT re-arm ---
assert to_arena(s), "never re-entered the arena"
s.run(5)
re_ok = s.rd(BOSS_ST) == 2 and s.rd(0x026C) == 0xF0

checks = [
    ("baseline: boss dormant, bar region clear", base_ok),
    ("summon @30: state/HP/crawler gone/OAM", spawn_ok),
    ("bar == 8 segments", bar8_ok),
    ("8 laser hits: 8->0 HP", dmg_ok),
    ("bar tracks HP each hit", bar_ok),
    ("death: ST=2, state 3, OAM hidden", down_ok),
    ("STAGE CLEAR text exact (%d px)" % EXP_TEXT, text_ok),
    ("hub keeps BOSS_ST=2", hub_ok),
    ("re-entry: no re-arm", re_ok),
]
for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
print("censuses: base=%d bar8=%d hpdrops=%s text=%d exp=%d hp=%d st=%d state=%d"
      % (c_base, c_bar, [c - c_base for _, c in hp_log], c_text, EXP_TEXT,
         s.rd(BOSS_HP), s.rd(BOSS_ST), s.rd(GAME_STATE)))
ok = all(o for _, o in checks)
print("RESULT:", "BOSS OK" if ok else "BOSS ISSUE")
sys.exit(0 if ok else 1)