# tools/test_breakout_ball.py — breakout v2: the ball moves diagonally and bounces
# off the four walls, staying on screen.  Locks in the ball physics (direction-flag
# bounce — the proven pattern from Defender's oscillating invaders).
# Run:  python tools/test_breakout_ball.py
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "breakout.nes")

BALL_X=0x10; BALL_Y=0x11; BALL_DIRX=0x12; BALL_DIRY=0x13

s = NesSession(ROM)
fails = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

s.run(30)  # boot

# the ball is OAM sprite 1 on tile 3
check("ball tile = 3", s.sprite(1)["tile"], 3)

# the ball moves (position changes over 20 frames)
x0, y0 = s.zp(BALL_X), s.zp(BALL_Y)
s.run(20)
check("ball is moving", (s.zp(BALL_X), s.zp(BALL_Y)) != (x0, y0), True)

# over a long run: the ball must stay on screen AND actually bounce (a direction
# flag must flip).  No-bounce => it exits the screen => in_bounds fails.
in_bounds = True
flipped = False
prev = (s.zp(BALL_DIRX), s.zp(BALL_DIRY))
for i in range(16):
    s.run(25)
    x, y = s.zp(BALL_X), s.zp(BALL_Y)
    if not (0 <= x <= 247 and 0 <= y <= 231):
        in_bounds = False
    cur = (s.zp(BALL_DIRX), s.zp(BALL_DIRY))
    if cur != prev:
        flipped = True
    prev = cur
check("ball stays in bounds over 400 frames", in_bounds, True)
check("ball bounces (a direction flipped)", flipped, True)

print()
print("RESULT:", "ALL PASS" if not fails else ("FAILS: " + ", ".join(fails)))
sys.exit(1 if fails else 0)