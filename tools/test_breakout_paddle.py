# tools/test_breakout_paddle.py — breakout v1: the paddle sprite exists and the
# D-pad moves it, clamped to the screen.  Locks in the first real mechanic of the
# new brick-breaker game (scaffolded from template.nes.asm).
# Run:  python tools/test_breakout_paddle.py
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "breakout.nes")

PADDLE_X   = 0x0F      # ZP (nes.cfg ZEROPAGE @ $0002; PADDLE_X is the 14th var)
BTN_RIGHT  = 0x80      # nesemu joy masks: A=01 Sel=04 Start=08 Up=10 Dn=20 L=40 R=80
BTN_LEFT   = 0x40

s = NesSession(ROM)
fails = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

s.run(30)  # boot

# the paddle is OAM sprite 0, near the bottom, on tile 2
sp = s.sprite(0)
check("paddle Y near the bottom", sp["y"], 200)
check("paddle tile = 2", sp["tile"], 2)
check("paddle starts centered", s.zp(PADDLE_X), 120)

# D-pad right moves it right, left moves it back (directional — frame-accurate
# pixel counts vary with the 1-frame input-sample lag, so compare direction)
x0 = s.zp(PADDLE_X)
s.run(10, input_fn=lambda f: BTN_RIGHT)
check("Right moves the paddle right", s.zp(PADDLE_X) > x0, True)
x1 = s.zp(PADDLE_X)
s.run(10, input_fn=lambda f: BTN_LEFT)
check("Left moves the paddle left", s.zp(PADDLE_X) < x1, True)

# right-edge clamp holds at 248 no matter how long Right is held
s.run(80, input_fn=lambda f: BTN_RIGHT)
check("paddle clamps at the right edge", s.zp(PADDLE_X), 248)

print()
print("RESULT:", "ALL PASS" if not fails else ("FAILS: " + ", ".join(fails)))
sys.exit(1 if fails else 0)