# tools/test_eve_score.py — M6+ score HUD (kill-counter odometer).
# _ct_kill bumps SCORE_ONES/TENS/HUND ($32-$34) with a carry chain; the
# _commit_eve HUD section draws them as white digits (tiles 55-64, OAM slots
# 21-23 = $0254-$025F) top-right (Y=16, X=216/224/232) with leading-zero
# blanking (tens hidden <10, hundreds hidden <100). Digits show on hub AND
# arena, hide on TITLE/game-over. Score persists across arena<->hub trips;
# a new game (TITLE->START) zeroes it.
# Census band: y16-24 x216-240, white px only; expected counts are COMPUTED
# by tools/eve_digits.py (never hand-counted — skill rule).
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu
from eve_digits import white_count
from eve_nav import to_arena

BTN_START = 0x08; BTN_SELECT = 0x04; BTN_RIGHT = 0x80
EVE_HP = 0x19; E_DEFEATS = 0x1B; GAME_STATE = 0x0F
SCORE_ONES = 0x32; SCORE_TENS = 0x33; SCORE_HUND = 0x34
ONES_Y = 0x025C; ONES_TILE = 0x025D; ONES_ATTR = 0x025E; ONES_X = 0x025F
TENS_Y = 0x0258; TENS_TILE = 0x0259; TENS_ATTR = 0x025A; TENS_X = 0x025B
HUND_Y = 0x0254; HUND_TILE = 0x0255; HUND_ATTR = 0x0256; HUND_X = 0x0257
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
pal = nesemu.load_palette()
WHITE = (255, 255, 255)
T_DIG0 = 55

def digit_census(s):
    """White px in the top-right score band (nothing else lives there:
    clouds start at y40, hearts end at x39, gate/road are y192+)."""
    fb = s.bus.ppu.render(pal)
    n = 0
    for y in range(16, 25):
        for x in range(216, 241):
            i = (y*256 + x)*3
            if (fb[i], fb[i+1], fb[i+2]) == WHITE:
                n += 1
    return n

s = Sim(ROM); s.run(30); s.run(3, BTN_START)
assert to_arena(s), "never reached the arena"
s.run(5)

# --- new game: score zeroed, ones "0" committed, tens/hundreds hidden ---
zero_ok = (s.rd(SCORE_ONES) == 0 and s.rd(SCORE_TENS) == 0 and s.rd(SCORE_HUND) == 0
           and s.rd(ONES_TILE) == T_DIG0 + 0 and s.rd(ONES_ATTR) == 0
           and s.rd(ONES_Y) == 16 and s.rd(ONES_X) == 232
           and s.rd(TENS_Y) == 0xF0 and s.rd(HUND_Y) == 0xF0)
c0 = digit_census(s)
c0_ok = (c0 == white_count(0))

# --- four laser kills -> score 4 (ones "4"; tens/hundreds still hidden) ---
kill4 = None
for cyc in range(40):
    s.run(3, BTN_SELECT)
    s.run(22)
    if s.rd(E_DEFEATS) >= 4:
        kill4 = cyc
        break
four_ok = (kill4 is not None and s.rd(EVE_HP) == 3
           and s.rd(SCORE_ONES) == 4 and s.rd(SCORE_TENS) == 0 and s.rd(SCORE_HUND) == 0
           and s.rd(ONES_TILE) == T_DIG0 + 4 and s.rd(TENS_Y) == 0xF0
           and s.rd(HUND_Y) == 0xF0)
c4 = digit_census(s)
c4_ok = (c4 == white_count(4))

# --- keep killing to 10 -> carry fires: ones 0, tens 1, hundreds hidden ---
kill10 = None
for cyc in range(200):
    s.run(3, BTN_SELECT)
    s.run(22)
    if s.rd(E_DEFEATS) >= 10:
        kill10 = cyc
        break
ten_ok = (kill10 is not None and s.rd(EVE_HP) == 4   # M7b: level 2 @ 10 kills
                                                 # full-heals to MAX_HP=4
          and s.rd(SCORE_ONES) == 0 and s.rd(SCORE_TENS) == 1 and s.rd(SCORE_HUND) == 0
          and s.rd(ONES_TILE) == T_DIG0 + 0 and s.rd(TENS_TILE) == T_DIG0 + 1
          and s.rd(TENS_ATTR) == 0 and s.rd(TENS_Y) == 16 and s.rd(TENS_X) == 224
          and s.rd(HUND_Y) == 0xF0)
c10 = digit_census(s)
c10_ok = (c10 == white_count(1) + white_count(0))

# --- score persists: arena -> hub -> back into the arena ---
s.run(2, BTN_START)
hub_ok = (s.rd(GAME_STATE) == 2 and s.rd(SCORE_ONES) == 0 and s.rd(SCORE_TENS) == 1)
f = 0
while s.rd(GAME_STATE) != 1 and f < 300:
    s.run(1, BTN_RIGHT)
    f += 1
persist_ok = (s.rd(GAME_STATE) == 1 and s.rd(SCORE_ONES) == 0
              and s.rd(SCORE_TENS) == 1 and s.rd(SCORE_HUND) == 0)

checks = [("zero+OAM init", zero_ok), ("census @0", c0_ok),
          ("4 kills -> 4", four_ok), ("census @4", c4_ok),
          ("carry @10", ten_ok), ("census @10", c10_ok),
          ("hub keeps score", hub_ok), ("arena keeps score", persist_ok)]
for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
print("censuses: @0=%d (exp %d)  @4=%d (exp %d)  @10=%d (exp %d)"
      % (c0, white_count(0), c4, white_count(4), c10, white_count(1) + white_count(0)))
print("kill cycles: 4@%s  10@%s   re-entry frames=%d" % (kill4, kill10, f))
ok = all(o for _, o in checks)
print("RESULT:", "SCORE OK" if ok else "SCORE ISSUE")
sys.exit(0 if ok else 1)