# tools/test_breakout_lives.py — breakout v5: lives + game-over.  A descending
# ball that reaches the bottom (BALL_Y >= 231) without the paddle catching it is
# a MISS: LIVES decrements and the ball respawns upper-center.  At zero lives the
# GAME_OVER flag latches and the MAIN loop freezes all game logic.  Run:
#   python tools/test_breakout_lives.py
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "breakout.nes")
BALL_X=0x10; BALL_Y=0x11; BALL_DIRX=0x12; BALL_DIRY=0x13
LIVES=0x17; GAME_OVER=0x18

s = NesSession(ROM)
fails = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

s.run(30)  # boot

# the game starts with 3 lives and is running
check("starts with 3 lives", s.zp(LIVES), 3)
check("game is running at boot", s.zp(GAME_OVER), 0)

# a ball the paddle CATCHES does not cost a life (descending, over the paddle)
s.poke(BALL_X, 120); s.poke(BALL_Y, 192); s.poke(BALL_DIRX, 0); s.poke(BALL_DIRY, 0)
s.run(1)
check("paddle catch does not cost a life", s.zp(LIVES), 3)
check("paddle catch bounces the ball (DIRY=1)", s.zp(BALL_DIRY), 1)

# three clean misses (ball at the bottom, clear of the paddle) drain 3 -> 2 -> 1 -> 0
for i in range(1, 4):
    s.poke(BALL_X, 200); s.poke(BALL_Y, 231); s.poke(BALL_DIRX, 0); s.poke(BALL_DIRY, 0)
    s.run(2)
    check("miss %d -> LIVES == %d" % (i, 3 - i), s.zp(LIVES), 3 - i)
    if i < 3:
        check("miss %d respawns the ball to the top" % i, s.zp(BALL_Y) < 150, True)

# at zero lives the game is over and the ball is frozen
check("game over latches at 0 lives", s.zp(GAME_OVER), 1)
y_frozen = s.zp(BALL_Y)
s.run(5)
check("ball stays frozen after game over", s.zp(BALL_Y), y_frozen)
check("LIVES stays 0 after game over", s.zp(LIVES), 0)

print()
print("RESULT:", "ALL PASS" if not fails else ("FAILS: " + ", ".join(fails)))
sys.exit(1 if fails else 0)