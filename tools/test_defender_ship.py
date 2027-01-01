# tools/test_defender_ship.py — ship handling: D-pad movement + A to fire.
# Run:  python tools/test_defender_ship.py
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "defender.nes")

# defender ZP (defender.cfg ZEROPAGE @ $0002, sequential .res order)
P_X    = 0x0F
P_Y    = 0x10
BUL_Y  = 0x12
BUL_ON = 0x13
GSTATE = 0x1D

# nesemu joy1 encoding (bit0=A 1=B 2=Sel 3=Start 4=Up 5=Down 6=Left 7=Right)
BTN_A     = 0x01
BTN_START = 0x08
BTN_LEFT  = 0x40
BTN_RIGHT = 0x80

s = NesSession(ROM)
fails = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

# boot -> play
s.run(30)
s.run(6, input_fn=lambda f: BTN_START)
check("in PLAY", s.zp(GSTATE), 0)

# D-pad moves the ship horizontally
x0 = s.zp(P_X)
s.run(10, input_fn=lambda f: BTN_RIGHT)
check("right moves ship (P_X up)", s.zp(P_X) > x0, True)
print("   right: P_X", x0, "->", s.zp(P_X))
x1 = s.zp(P_X)
s.run(10, input_fn=lambda f: BTN_LEFT)
check("left moves ship (P_X down)", s.zp(P_X) < x1, True)
print("   left:  P_X", x1, "->", s.zp(P_X))

# A fires: bullet appears, then climbs
check("no bullet before firing", s.zp(BUL_ON), 0)
s.run(4, input_fn=lambda f: BTN_A)
check("A fires (BUL_ON=1)", s.zp(BUL_ON), 1)
by0 = s.zp(BUL_Y)
s.run(6)
check("bullet climbs (BUL_Y down)", s.zp(BUL_Y) < by0, True)
print("   bullet BUL_Y", by0, "->", s.zp(BUL_Y))

print()
print("RESULT:", "ALL PASS" if not fails else ("FAILS: " + ", ".join(fails)))
sys.exit(1 if fails else 0)