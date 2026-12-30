# tools/test_eve_scroll_treasure.py — M16 end-of-trail treasure/goal.
# A gem (CHR tile 86, T_CRY) sits at level 250 — the trail's end — in OAM slot 40
# ($02A0-$02A3).  Touching it pays +5 (SCORE_ONES odometer) + latches TRG_GOT $61.
# M17: touching the treasure ALSO CLEARS THE STAGE (GAME_STATE=2 via the
# proven START-exit/_ow_load path) — the trail's end is now a real goal.  ZP:
# $53/$54, SCORE_ONES $32, TRG_GOT $61.  Verified on nesemu here.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
BTN_START = 0x08; BTN_UP = 0x10
GAME_STATE = 0x0F; P_Y = 0x11; P_GR = 0x13; SCRL_PX = 0x53; SCORE_ONES = 0x32; TRG_GOT = 0x61
TREA_OAM_Y = 0x02A0; TREA_OAM_TILE = 0x02A1
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")

def enter():
    s = Sim(ROM); s.run(30); s.run(3, BTN_START); s.run(5); s.run(3, BTN_UP); s.run(20)
    return s

s = enter()
enter_ok = s.rd(GAME_STATE) == 5
# treasure rendered ahead at the start (Eve @40, camera 0; gem @250 -> screenX 250)
rendered_ok = s.rd(TREA_OAM_Y) != 0xF0
tile_ok = s.rd(TREA_OAM_TILE) == 86
# park Eve on the treasure (level 250, grounded) and let the touch fire
s.cpu.wr(SCRL_PX, 250); s.cpu.wr(SCRL_PX+1, 0)
s.cpu.wr(P_GR, 1); s.cpu.wr(P_Y, 192)
s.cpu.wr(SCORE_ONES, 0)
s.run(10)
trg_ok = s.rd(TRG_GOT) == 1
score = s.rd(SCORE_ONES)
score_ok = score >= 5
cleared_ok = s.rd(GAME_STATE) == 2   # M17: touching the treasure clears the stage

checks = [
    ("enter scroll stage (state 5)", enter_ok),
    ("treasure rendered at start (Y != $F0)", rendered_ok),
    ("treasure uses gem tile 86", tile_ok),
    ("touch collects the treasure (TRG_GOT=1)", trg_ok),
    ("treasure pays +5 (SCORE_ONES=%d)" % score, score_ok),
    ("touching the treasure clears the stage (state 2)", cleared_ok),
]
allok = True
for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
    allok = allok and ok
print("RESULT:", "TREASURE OK" if allok else "TREASURE FAIL")
sys.exit(0 if allok else 1)