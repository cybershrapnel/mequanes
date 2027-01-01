# tools/test_defender_dive.py — enemy-1 dive attack: the invader periodically
# leaves its patrol row (E1_Yv rises to the dive depth ~88), then returns.
# Verifies the DiveTick state machine (E1_DST 0->1->2->0) AND that the carry-
# based collision still hits the enemy at its DYNAMIC Y (not just the patrol
# row) — the key risk introduced by making the enemy Y dynamic.  The ship is
# blink-protected so stray bombs can't end the long watch.
# Run:  python tools/test_defender_dive.py
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "defender.nes")

# defender ZP
BUL_X=0x11; BUL_Y=0x12; BUL_ON=0x13
ENE_ON=0x14; ENE_Xv=0x16; SCORE=0x18; GSTATE=0x1D; BLINK=0x21
E1_Yv=0x2F; E1_DST=0x30; E1_DTT=0x31
BTN_START=0x08

s = NesSession(ROM)
fails = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

# boot -> play, ship invincible for the long watch
s.run(30)
s.run(6, input_fn=lambda f: BTN_START)
s.poke(BLINK, 255)
check("in PLAY", s.zp(GSTATE), 0)
check("dive idle at start (E1_DST=0)", s.zp(E1_DST), 0)
check("E1 starts at the patrol row (E1_Yv=40)", s.zp(E1_Yv), 40)

# watch the dive state machine for up to 400 frames (first dive ~frame 240)
saw_dive = saw_return = False
max_y = s.zp(E1_Yv)
for i in range(80):
    s.run(5)
    s.poke(BLINK, 255)
    dst = s.zp(E1_DST); y = s.zp(E1_Yv)
    if y > max_y: max_y = y
    if dst == 1: saw_dive = True
    if dst == 2: saw_return = True
check("enemy starts diving (E1_DST hit 1)", saw_dive, True)
check("enemy turns back (E1_DST hit 2)", saw_return, True)
check("E1 dove deep (max E1_Yv >= 70)", max_y >= 70, True)

# the enemy is shootable at its DYNAMIC Y: force a dive at y=64, kill it there
s.poke(E1_DST, 1)     # force the diving state
s.poke(E1_Yv, 64)     # force a Y well below the patrol row
s.run(2)              # DiveTick advances it
s.poke(BLINK, 255)
dy = s.zp(E1_Yv)
check("forced dive sits below patrol (E1_Yv > 40)", dy > 40, True)
s.poke(BUL_X, s.zp(ENE_Xv)); s.poke(BUL_Y, dy); s.poke(BUL_ON, 1)
s.run(1)
check("bullet kills the enemy at its dynamic Y (ENE_ON=0)", s.zp(ENE_ON), 0)
check("the dive kill scored (SCORE >= 1)", s.zp(SCORE) >= 1, True)

print()
print("RESULT:", "ALL PASS" if not fails else ("FAILS: " + ", ".join(fails)))
sys.exit(1 if fails else 0)