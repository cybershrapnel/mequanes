# tools/test_eve_scroll_coins.py — M13 coin trail (run-through collectibles).
# Three coins sit at level X 82/90/98 (flat cols 10-12, before the col-13 pit),
# OAM Y=196 (Eve's torso height on flat ground).  _scroll_coins (jsr'd from
# _sc_commit) converts each to screen X (level - camera), renders it to OAM
# slots 36-38 ($0290/$0294/$0298, CHR tile 87), and collects on touch
# (|P_X+4 - screenX| < 16-ish && |P_Y - 196| < 16) -> +score odometer + hide.
# COIN_GOT is a ZP bitmask (bit i = coin i taken) so a coin is never re-scored.
# ZP: GAME_STATE $0F, SCORE_ONES $32.  Verified on nesemu here; FCEUX census next.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
BTN_START = 0x08; BTN_UP = 0x10; BTN_RIGHT = 0x80
GAME_STATE = 0x0F; SCORE_ONES = 0x32
SLOT_Y = [0x0290, 0x0294, 0x0298]        # OAM slots 36-38 Y bytes (coins)
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")

def enter():
    s = Sim(ROM); s.run(30); s.run(3, BTN_START); s.run(5); s.run(3, BTN_UP); s.run(20)
    return s

s = enter()
enter_ok = s.rd(GAME_STATE) == 5
# coins rendered ahead of Eve at the start (Eve @40, camera 0; coins 82/90/98 on-screen)
rendered_ok = all(s.rd(y) != 0xF0 for y in SLOT_Y)
# run east through the trail (30f -> SCRL_PX 40->100, past all 3 coins, short of the pit @104)
s.run(30, BTN_RIGHT)
score = s.rd(SCORE_ONES)
score_ok = (score == 3)
# collected coins are hidden (OAM Y == $F0)
hidden_ok = all(s.rd(y) == 0xF0 for y in SLOT_Y)
# exit
s.run(3, BTN_START); s.run(5)
exit_ok = s.rd(GAME_STATE) == 2

checks = [
    ("enter scroll stage (state 5)", enter_ok),
    ("3 coins rendered to OAM slots 36-38 at start", rendered_ok),
    ("run-through collects all 3 (SCORE_ONES=%d == 3)" % score, score_ok),
    ("collected coins hidden (OAM Y == $F0)", hidden_ok),
    ("exit (START -> state 2)", exit_ok),
]
allok = True
for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
    allok = allok and ok
print("RESULT:", "COINS OK" if allok else "COINS FAIL")
sys.exit(0 if allok else 1)