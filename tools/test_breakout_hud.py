# tools/test_breakout_hud.py — breakout v7: the score HUD.  SCORE is drawn as two
# digits (tens, ones) into nametable row 1, cells $202F / $2030, by RenderScore
# (called from the NMI when HUD_DIRTY is set, so the $2006/$2007 writes stay
# vblank-safe).  Checked by reading the nametable back.  Run:
#   python tools/test_breakout_hud.py
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "breakout.nes")
BALL_X=0x10; BALL_Y=0x11; BALL_DIRX=0x12; BALL_DIRY=0x13
SCORE=0x14; HUD_DIRTY=0x1A
S0=0x202F          # nametable row 1, col 15 (tens digit); ones is $2030
DIG0=5             # CHR tile index of the digit '0' (tiles 5..14 are '0'..'9')

s = NesSession(ROM)
fails = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

s.run(30)  # boot
check("boot draws '00' (tiles 5,5)", s.nt_range(S0, 2), [DIG0, DIG0])

# park the ball below the wall so it can't bump SCORE during the test
s.poke(BALL_X, 120); s.poke(BALL_Y, 200); s.poke(BALL_DIRX, 0); s.poke(BALL_DIRY, 0)

# set SCORE=42 and flag the HUD dirty; the NMI re-draws '42' (tiles 9,7)
s.poke(SCORE, 42)
s.poke(HUD_DIRTY, 1)
s.run(2)
check("SCORE=42 draws '42' (tiles 9,7)", s.nt_range(S0, 2), [DIG0+4, DIG0+2])

print()
print("RESULT:", "ALL PASS" if not fails else ("FAILS: " + ", ".join(fails)))
sys.exit(1 if fails else 0)