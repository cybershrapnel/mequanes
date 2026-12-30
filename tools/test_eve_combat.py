# tools/test_eve_combat.py — M3 combat logic verification (whip + enemy) via nesemu Sim.
# Verifies: START->PLAY spawns a patrolling enemy; a B-tap whip defeats it when in reach.
# Run:  python tools/test_eve_combat.py
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
sys.path.insert(0, ROOT)
from plat_sim import Sim

ROM = os.path.join(ROOT, "rom", "build", "eve.nes")

# eve ZP (nes.cfg ZEROPAGE @ $0002, sequential .res order)
GAME_STATE = 0x0F
P_X        = 0x10
P_FACE     = 0x14
WHIP_T     = 0x15
E_X        = 0x16
E_VX       = 0x17
E_ALIVE    = 0x18

# nesemu joy1 encoding (bit0=A 1=B 2=Sel 3=Start 4=Up 5=Down 6=Left 7=Right)
BTN_A     = 0x01
BTN_B     = 0x02
BTN_START = 0x08
BTN_RIGHT = 0x80
BTN_LEFT  = 0x40

s = Sim(ROM)
fails = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

# boot -> TITLE
s.run(10)
check("boot lands on TITLE", s.rd(GAME_STATE), 0)

# START -> PLAY, enemy spawns
s.run(3, BTN_START)
check("START enters OVERWORLD", s.rd(GAME_STATE), 2)
from eve_nav import to_arena
check("walked east into arena", to_arena(s), True)
check("enemy alive after START", s.rd(E_ALIVE), 1)
check("eve x = 120", s.rd(P_X), 120)
ex0 = s.rd(E_X)
check("enemy x near spawn (195..200)", 195 <= ex0 <= 200, True)
print("   enemy spawn E_X =", ex0, " E_VX =", s.rd(E_VX), "(255 = -1, patrols left)")

# patrol: enemy drifts left over 20 frames
s.run(20)
ex1 = s.rd(E_X)
check("enemy patrols (E_X decreases)", ex1 < ex0, True)
print("   patrol E_X", ex0, "->", ex1)

# enemy walks into right-facing Eve's whip reach (hit window: P_X..P_X+43)
ok, n = s.hold_until(lambda: 122 <= s.rd(E_X) <= 158, 0, 400)
check("enemy enters whip range", ok, True)
print("   enemy in range after", n, "frames: E_X =", s.rd(E_X), " P_X =", s.rd(P_X),
      " P_FACE =", s.rd(P_FACE))

# crack the whip (B tap).  The template samples input in the NMI and the
# gated main-loop tick consumes it on the NEXT frame (1-frame latency, same
# as the platformer jump), so hold B a few frames to let it register.
s.run(3, BTN_B)
check("whip armed (WHIP_T > 0)", s.rd(WHIP_T) > 0, True)
print("   WHIP_T =", s.rd(WHIP_T))
check("whip defeats enemy (E_ALIVE = 0)", s.rd(E_ALIVE), 0)

# whip is transient: it expires after ~16 frames
s.run(20)
check("whip expires (WHIP_T = 0)", s.rd(WHIP_T), 0)

print()
print("RESULT:", "ALL PASS" if not fails else ("FAILS: " + ", ".join(fails)))
sys.exit(1 if fails else 0)