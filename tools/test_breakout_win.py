# tools/test_breakout_win.py — breakout v6: the win-state.  SCORE counts broken
# bricks; when the 96th (last) brick is broken SCORE hits 96 and the WIN flag
# (ZP $19) latches, which freezes the MAIN loop (the game is won).  Below the
# threshold, breaking bricks must NOT win.  Run:
#   python tools/test_breakout_win.py
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "breakout.nes")
BALL_X=0x10; BALL_Y=0x11; BALL_DIRX=0x12; BALL_DIRY=0x13
SCORE=0x14; WIN=0x19

s = NesSession(ROM)
fails = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

s.run(30)  # boot
check("WIN starts at 0", s.zp(WIN), 0)

# below the threshold: breaking a brick scores but does not win
s.poke(BALL_X, 80); s.poke(BALL_Y, 39); s.poke(BALL_DIRX, 0); s.poke(BALL_DIRY, 0)
s.run(1)
check("one brick broken -> SCORE = 1", s.zp(SCORE), 1)
check("WIN stays 0 below the threshold", s.zp(WIN), 0)

# set up the win: exactly one brick left (row5/col10 = index 170), SCORE at 95
for i in range(100, 220):
    s.poke(0x0300 + i, 1 if i == 170 else 0)
s.poke(SCORE, 95)

# break the last brick -> SCORE 96 -> WIN latches
s.poke(BALL_X, 80); s.poke(BALL_Y, 39); s.poke(BALL_DIRX, 0); s.poke(BALL_DIRY, 0)
s.run(1)
check("last brick broken -> SCORE = 96", s.zp(SCORE), 96)
check("WIN latches when the wall is cleared", s.zp(WIN), 1)

# the win freezes the game: the ball stops moving
y0 = s.zp(BALL_Y)
s.run(5)
check("ball frozen after the win", s.zp(BALL_Y), y0)
check("WIN stays latched", s.zp(WIN), 1)

print()
print("RESULT:", "ALL PASS" if not fails else ("FAILS: " + ", ".join(fails)))
sys.exit(1 if fails else 0)