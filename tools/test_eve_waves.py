# tools/test_eve_waves.py — M4 wave system: the crawler RESPAWNS after each kill and
# gets FASTER as the kill count climbs. Verifies the loop is real (no more empty arena).
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim

ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
GAME_STATE=0x0F; P_X=0x10; E_X=0x16; E_VX=0x17; E_ALIVE=0x18; EVE_HP=0x19
E_DEFEATS=0x1B; RESPAWN_T=0x1C          # M4 ZP, right after INVNC_T @$1A (big-ZP eve.cfg)
BTN_B=0x02; BTN_START=0x08

s = Sim(ROM)
fails=[]
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok: fails.append(name)
def mag(v):                              # magnitude of a signed byte
    return v if v < 128 else 256 - v

s.run(10); s.run(3, BTN_START)
from eve_nav import to_arena
check("walked east into arena", to_arena(s), True)
check("START enters PLAY", s.rd(GAME_STATE), 1)
check("E_DEFEATS starts at 0", s.rd(E_DEFEATS), 0)

mags=[]
for i in range(1, 7):
    ok, n = s.hold_until(lambda: 122 <= s.rd(E_X) <= 158, 0, 600)
    check(f"wave {i}: enemy walks into whip range", ok, True)
    s.run(3, BTN_B)                                  # crack the whip
    check(f"wave {i}: kill lands (E_ALIVE=0)", s.rd(E_ALIVE), 0)
    check(f"wave {i}: E_DEFEATS == {i}", s.rd(E_DEFEATS), i)
    check(f"wave {i}: respawn scheduled (RESPAWN_T>0)", s.rd(RESPAWN_T) > 0, True)
    s.run(70)                                       # wait out the 60f respawn
    check(f"wave {i}: enemy RESPAWNED (E_ALIVE=1)", s.rd(E_ALIVE), 1)
    mags.append(mag(s.rd(E_VX)))
    print(f"   wave {i}: respawn E_X={s.rd(E_X)} E_VX={s.rd(E_VX)} (speed {mags[-1]})")

print("   respawn speeds per wave:", mags)
check("difficulty ramps (max speed >= 2)", max(mags) >= 2, True)
check("Eve untouched all wave (HP=3)", s.rd(EVE_HP), 3)

print()
print("RESULT:", "ALL PASS" if not fails else ("FAILS: " + ", ".join(fails)))
sys.exit(1 if fails else 0)