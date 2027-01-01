# tools/test_defender_title.py — boot -> TITLE card, START -> PLAY.
# Verifies: the ROM boots to the title state (GSTATE=2) with the title text in
# the nametable; holding START enters gameplay (GSTATE=0) and the run state is
# initialized (lives/score/ship spawn).
# Run:  python tools/test_defender_title.py
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "defender.nes")

# defender ZP (defender.cfg ZEROPAGE @ $0002, sequential .res order)
P_X    = 0x0F
P_Y    = 0x10
SCORE  = 0x18
LIVES  = 0x1C
GSTATE = 0x1D

# nesemu joy1 encoding (bit0=A 1=B 2=Sel 3=Start 4=Up 5=Down 6=Left 7=Right)
BTN_START = 0x08

s = NesSession(ROM)
fails = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

# boot -> TITLE
s.run(30)
check("boot lands on TITLE (GSTATE=2)", s.zp(GSTATE), 2)
check("title text drawn (row 12 has pixels)", s.count_pixels(96, 104, 8, 248) > 0, True)

# START -> PLAY, run state initialized
s.run(6, input_fn=lambda f: BTN_START)
check("START enters PLAY (GSTATE=0)", s.zp(GSTATE), 0)
check("play resets LIVES=3", s.zp(LIVES), 3)
check("play resets SCORE=0", s.zp(SCORE), 0)
check("ship spawn P_X=120", s.zp(P_X), 120)
check("ship spawn P_Y=112", s.zp(P_Y), 112)

print()
print("RESULT:", "ALL PASS" if not fails else ("FAILS: " + ", ".join(fails)))
sys.exit(1 if fails else 0)