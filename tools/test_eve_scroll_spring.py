# tools/test_eve_scroll_spring.py — M14 springboard + bonus coin.
# A bounce pad on flat col 28 (level 224-231) launches grounded Eve with
# P_VY=-12 (apex ~114 vs a normal jump's ~156).  A bonus coin sits above it at
# (level 228, Y=136) — reachable ONLY by the bounce: a normal jump's apex 156
# stays outside the coin's |P_Y-136|<16 window (P_Y in 120..152).  OAM slot 39
# ($029C-$029F), CHR tile 87 (reused).  ZP: GAME_STATE $0F, P_Y $11, P_GR $13,
# SCRL_PX $53/$54, SCORE_ONES $32, BONUS_GOT $60.  Verified on nesemu here.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
BTN_START = 0x08; BTN_UP = 0x10
GAME_STATE = 0x0F; P_Y = 0x11; P_GR = 0x13; SCRL_PX = 0x53; SCORE_ONES = 0x32; BONUS_GOT = 0x60
BONUS_OAM_Y = 0x029C
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")

def enter():
    s = Sim(ROM); s.run(30); s.run(3, BTN_START); s.run(5); s.run(3, BTN_UP); s.run(20)
    return s

s = enter()
enter_ok = s.rd(GAME_STATE) == 5
# bonus coin rendered ahead at the start (Eve @40, camera 0; coin @228 -> screenX 228)
rendered_ok = s.rd(BONUS_OAM_Y) != 0xF0
# park Eve on the springboard (level 226, grounded) and let her bounce
s.cpu.wr(SCRL_PX, 226); s.cpu.wr(SCRL_PX+1, 0)
s.cpu.wr(P_GR, 1); s.cpu.wr(P_Y, 192)
s.cpu.wr(SCORE_ONES, 0)
min_py = 192
for _ in range(30):
    s.run(1)
    py = s.rd(P_Y)
    if py < min_py: min_py = py
bounce_ok = min_py < 150          # normal-jump apex ~156; springboard apex ~114
bonus_ok = s.rd(BONUS_GOT) == 1
score = s.rd(SCORE_ONES)
score_ok = score >= 1
hidden_ok = s.rd(BONUS_OAM_Y) == 0xF0
# exit
s.run(3, BTN_START); s.run(5)
exit_ok = s.rd(GAME_STATE) == 2

checks = [
    ("enter scroll stage (state 5)", enter_ok),
    ("bonus coin rendered at start", rendered_ok),
    ("springboard bounce apex < 150 (min P_Y=%d)" % min_py, bounce_ok),
    ("bounce collects the bonus coin (BONUS_GOT=1)", bonus_ok),
    ("bonus coin scores (+%d)" % score, score_ok),
    ("collected bonus coin hidden (OAM Y == $F0)", hidden_ok),
    ("exit (START -> state 2)", exit_ok),
]
allok = True
for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
    allok = allok and ok
print("RESULT:", "SPRING OK" if allok else "SPRING FAIL")
sys.exit(0 if allok else 1)