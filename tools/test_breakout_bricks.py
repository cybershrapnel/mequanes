# tools/test_breakout_bricks.py — breakout v4: the brick wall + the ball breaking
# bricks.  The wall (rows 3-6, cols 4-27) is drawn as BG tiles and tracked in the
# RAM array at $0300 (the collision source of truth).  A ball hit on a live brick
# kills it (array=0), scores, bounces the ball, and queues the blank for the NMI.
# Run:  python tools/test_breakout_bricks.py
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "breakout.nes")
BALL_X=0x10; BALL_Y=0x11; BALL_DIRX=0x12; BALL_DIRY=0x13
SCORE=0x14; REMOVE=0x15; RMV=0x16

s = NesSession(ROM)
fails = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

s.run(30)  # boot

# the wall is drawn and the array marks it alive
nt = s.nt_range(0x2064, 24)
check("wall row 3 is all bricks", all(b==4 for b in nt), True)
alive = sum(1 for i in range(100,220) if s.ram[0x0300+i]==1)
check("wall array has 96 alive cells", alive, 96)

# a ball hit on a live brick kills it, scores, bounces, and queues the blank
s0 = s.zp(SCORE)
s.poke(BALL_X, 80); s.poke(BALL_Y, 39); s.poke(BALL_DIRX, 0); s.poke(BALL_DIRY, 0)
s.run(1)
check("brick at row5/col10 is killed", s.ram[0x0300+170], 0)
check("score increments", s.zp(SCORE), s0+1)
check("ball bounces (DIRY flips)", s.zp(BALL_DIRY), 1)
check("blank queued for the NMI (RMV_LO=170)", s.zp(RMV), 170)
check("NMI blanks the nametable cell", s.nt_range(0x20AA,1)[0], 0)

# a dead cell does not score again
s.poke(BALL_X, 80); s.poke(BALL_Y, 39); s.poke(BALL_DIRX, 0); s.poke(BALL_DIRY, 0)
s.run(1)
check("re-hitting a dead cell does not score", s.zp(SCORE), s0+1)

print()
print("RESULT:", "ALL PASS" if not fails else ("FAILS: " + ", ".join(fails)))
sys.exit(1 if fails else 0)