# tools/test_defender_bombs.py — the bomb system: invaders drop bombs on their
# own timer, and a bomb that reaches a vulnerable ship costs a life + grants
# invincibility blink.  The ship is blink-protected while waiting for a natural
# drop, then made vulnerable for the forced hit.
# Run:  python tools/test_defender_bombs.py
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "defender.nes")

# defender ZP
P_X=0x0F; P_Y=0x10
BOMB_X=0x19; BOMB_Y=0x1A; BOMB_ON=0x1B
LIVES=0x1C; GSTATE=0x1D; BLINK=0x21
BTN_START=0x08

s = NesSession(ROM)
fails = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

# boot -> play, protect the parked ship while we wait for a natural drop
s.run(30)
s.run(6, input_fn=lambda f: BTN_START)
s.poke(BLINK, 255)
check("in PLAY", s.zp(GSTATE), 0)
check("starts with 3 lives", s.zp(LIVES), 3)

# invaders drop bombs on their own timer — wait for one
dropped = False
for i in range(300):
    s.run(1)
    if s.zp(BOMB_ON) == 1:
        dropped = True
        break
check("invader drops a bomb (BOMB_ON=1)", dropped, True)
check("protected ship lost no lives while waiting", s.zp(LIVES), 3)

# now make the ship vulnerable + plant the bomb on it -> life lost + blink
s.poke(BLINK, 0)
s.poke(BOMB_ON, 1)
s.poke(BOMB_X, s.zp(P_X))
s.poke(BOMB_Y, s.zp(P_Y))
s.run(1)
check("bomb hits ship (LIVES 3->2)", s.zp(LIVES), 2)
check("hit grants invincibility (BLINK>0)", s.zp(BLINK) > 0, True)

print()
print("RESULT:", "ALL PASS" if not fails else ("FAILS: " + ", ".join(fails)))
sys.exit(1 if fails else 0)