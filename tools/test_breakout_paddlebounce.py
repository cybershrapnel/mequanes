# tools/test_breakout_paddlebounce.py — breakout v3: the ball bounces off the
# paddle (the core Breakout interaction).  Only a DESCENDING ball overlapping the
# paddle in X (|dx| < 8) is caught; a ball clear of the paddle, or merely adjacent
# (|dx| = 8), falls through.  Run:  python tools/test_breakout_paddlebounce.py
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "breakout.nes")

PADDLE_X=0x0F; BALL_X=0x10; BALL_Y=0x11; BALL_DIRX=0x12; BALL_DIRY=0x13

s = NesSession(ROM)
fails = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

s.run(30)  # boot

# POSITIVE: a descending ball over the paddle must bounce up
s.poke(PADDLE_X, 120); s.poke(BALL_X, 120); s.poke(BALL_Y, 185)
s.poke(BALL_DIRX, 0);  s.poke(BALL_DIRY, 0)
bounced = False
for i in range(15):
    s.run(1)
    if s.zp(BALL_DIRY) == 1:
        bounced = True; break
check("descending ball over the paddle bounces up", bounced, True)

# NEGATIVE: a descending ball clear of the paddle must NOT bounce
s.poke(PADDLE_X, 200); s.poke(BALL_X, 120); s.poke(BALL_Y, 185)
s.poke(BALL_DIRX, 0);  s.poke(BALL_DIRY, 0)
s.run(10)
check("ball clear of the paddle does not bounce", s.zp(BALL_DIRY), 0)

# EDGE: |dx| = 8 (adjacent, not overlapping) must NOT bounce
s.poke(PADDLE_X, 120); s.poke(BALL_X, 128); s.poke(BALL_Y, 190)
s.poke(BALL_DIRX, 0);  s.poke(BALL_DIRY, 0)
s.run(6)
check("adjacent ball (|dx|=8) does not bounce", s.zp(BALL_DIRY), 0)

print()
print("RESULT:", "ALL PASS" if not fails else ("FAILS: " + ", ".join(fails)))
sys.exit(1 if fails else 0)