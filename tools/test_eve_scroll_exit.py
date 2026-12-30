# tools/test_eve_scroll_exit.py — M15 exit flag (stage completion).
# The goal flag sits on flat col 31 (level 250, OAM slot 40 $02A0, CHR tile 88).
# _scroll_exit renders it while on-screen; the completion trigger lives in
# _scroll_tick (SCRL_PX>=248) and reuses the clean START-exit path: +1 score,
# GAME_STATE=2 (overworld) + _ow_load.  ZP: GAME_STATE $0F, SCRL_PX $53/$54,
# SCORE_ONES $32.  Verified on nesemu here; FCEUX census next.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
BTN_START = 0x08; BTN_UP = 0x10
GAME_STATE = 0x0F; SCRL_PX = 0x53; SCORE_ONES = 0x32
FLAG_OAM_Y = 0x02A0
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")

def enter():
    s = Sim(ROM); s.run(30); s.run(3, BTN_START); s.run(5); s.run(3, BTN_UP); s.run(20)
    return s

s = enter()
enter_ok = s.rd(GAME_STATE) == 5
# exit flag rendered ahead at the start (Eve @40, camera 0; flag @250 -> screenX 250)
flag_ok = s.rd(FLAG_OAM_Y) != 0xF0
# park Eve on the flat col-31 ground at the flag; trigger threshold is SCRL_PX>=248
s.cpu.wr(SCRL_PX, 248); s.cpu.wr(SCRL_PX+1, 0)
s.cpu.wr(SCORE_ONES, 0)
s.run(3)
exit_ok = s.rd(GAME_STATE) == 2       # back to the overworld (same as START-exit)
score = s.rd(SCORE_ONES)
bonus_ok = score >= 1                 # clear bonus (+1)

checks = [
    ("enter scroll stage (state 5)", enter_ok),
    ("exit flag rendered at start (OAM slot 40)", flag_ok),
    ("reaching the flag completes the stage (GAME_STATE=2 overworld)", exit_ok),
    ("clear bonus scored (+%d)" % score, bonus_ok),
]
allok = True
for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
    allok = allok and ok
print("RESULT:", "EXIT OK" if allok else "EXIT FAIL")
sys.exit(0 if allok else 1)