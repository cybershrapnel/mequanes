# tools/test_defender_enemies.py — both invaders: alive on their OAM slots,
# oscillating independently, killable by the bullet with independent collision /
# explosion / respawn.  Uses the nesdiag forced-kill technique (plant the bullet
# on the invader's row and advance one frame — the carry-based collision catches
# the overlap).  The ship is blink-protected so stray bombs can't end the run.
# Run:  python tools/test_defender_enemies.py
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "defender.nes")

# defender ZP
BUL_X=0x11; BUL_Y=0x12; BUL_ON=0x13
ENE_ON=0x14; ETIMER=0x15; ENE_Xv=0x16
SCORE=0x18; GSTATE=0x1D; BLINK=0x21
EXP_TIMER=0x24
E2_Xv=0x28; E2_ON=0x2A; E2_RT=0x2B; E2_ET=0x2E
BTN_START=0x08

s = NesSession(ROM)
fails = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

# boot -> play, ship invincible for the long run
s.run(30)
s.run(6, input_fn=lambda f: BTN_START)
s.poke(BLINK, 255)
check("in PLAY", s.zp(GSTATE), 0)

# both invaders alive, on OAM slots 2 (E1) and 4 (E2), ENEMY tile $04
check("invader 1 alive (ENE_ON=1)", s.zp(ENE_ON), 1)
check("invader 2 alive (E2_ON=1)", s.zp(E2_ON), 1)
check("E1 on OAM slot 2 (ENEMY tile)", s.sprite(2)["tile"], 0x04)
check("E2 on OAM slot 4 (ENEMY tile)", s.sprite(4)["tile"], 0x04)

# both oscillate independently over 20 frames
e1a, e2a = s.zp(ENE_Xv), s.zp(E2_Xv)
s.run(20)
check("E1 oscillates (ENE_Xv changes)", s.zp(ENE_Xv) != e1a, True)
check("E2 oscillates (E2_Xv changes)", s.zp(E2_Xv) != e2a, True)

# forced kill of E1: bullet on its row (y=40), one frame
s.poke(BUL_X, s.zp(ENE_Xv)); s.poke(BUL_Y, 40); s.poke(BUL_ON, 1)
s.run(1)
check("bullet kills E1 (ENE_ON=0)", s.zp(ENE_ON), 0)
check("kill scores (SCORE=1)", s.zp(SCORE), 1)
check("E1 explosion armed (EXP_TIMER=14)", s.zp(EXP_TIMER), 14)
check("E1 respawn timer set (ETIMER=90)", s.zp(ETIMER), 90)
check("E2 untouched by E1 kill", s.zp(E2_ON), 1)

# forced kill of E2: bullet on its row (y=56), one frame
s.poke(BUL_X, s.zp(E2_Xv)); s.poke(BUL_Y, 56); s.poke(BUL_ON, 1)
s.run(1)
check("bullet kills E2 (E2_ON=0)", s.zp(E2_ON), 0)
check("second kill scores (SCORE=2)", s.zp(SCORE), 2)
check("E2 explosion armed (E2_ET=14)", s.zp(E2_ET), 14)
check("E2 respawn timer set (E2_RT=90)", s.zp(E2_RT), 90)

# both respawn after their timers run out
s.run(95)
check("E1 respawns (ENE_ON=1)", s.zp(ENE_ON), 1)
check("E2 respawns (E2_ON=1)", s.zp(E2_ON), 1)

print()
print("RESULT:", "ALL PASS" if not fails else ("FAILS: " + ", ".join(fails)))
sys.exit(1 if fails else 0)