# tools/test_defender_waves.py — wave progression: every 5 kills the wave rises,
# the respawn floor tightens, and the wave HUD updates.  Uses the forced-kill
# technique; the ship is blink-protected so stray bombs can't end the run.
# Run:  python tools/test_defender_waves.py
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "defender.nes")

# defender ZP
BUL_X=0x11; BUL_Y=0x12; BUL_ON=0x13
ENE_Xv=0x16
GSTATE=0x1D; BLINK=0x21
WAVE=0x25; WCTIMER=0x26; RESPAWN=0x27
E2_Xv=0x28
BTN_START=0x08

s = NesSession(ROM)
fails = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

def kill_e1():
    s.poke(BUL_X, s.zp(ENE_Xv)); s.poke(BUL_Y, 40); s.poke(BUL_ON, 1); s.run(1)
def kill_e2():
    s.poke(BUL_X, s.zp(E2_Xv)); s.poke(BUL_Y, 56); s.poke(BUL_ON, 1); s.run(1)

# boot -> play, ship invincible for the long run
s.run(30)
s.run(6, input_fn=lambda f: BTN_START)
s.poke(BLINK, 255)
check("in PLAY", s.zp(GSTATE), 0)
check("wave starts at 1", s.zp(WAVE), 1)
check("WCTIMER starts at 5", s.zp(WCTIMER), 5)
check("RESPAWN starts at 90", s.zp(RESPAWN), 90)

# 4 kills (E1,E2,E1,E2) with a respawn wait between pairs — no wave-up yet
kill_e1(); kill_e2()
s.run(95)
kill_e1(); kill_e2()
check("after 4 kills still wave 1", s.zp(WAVE), 1)
s.run(95)

# 5th kill raises the wave
kill_e1()
check("5th kill raises wave (WAVE=2)", s.zp(WAVE), 2)
check("wave-up resets WCTIMER=5", s.zp(WCTIMER), 5)
check("wave-up tightens RESPAWN to 80", s.zp(RESPAWN), 80)
s.run(2)   # let the RenderWave nametable writes land
check("wave HUD reads 002", s.nt_range(0x2022, 3), [0x05, 0x05, 0x07])

print()
print("RESULT:", "ALL PASS" if not fails else ("FAILS: " + ", ".join(fails)))
sys.exit(1 if fails else 0)