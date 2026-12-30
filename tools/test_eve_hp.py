# tools/test_eve_hp.py — M3+ HP/contact-damage logic test (nesemu via plat_sim.Sim).
# Eve is parked on the ground; the crawler patrols 40..240 and walks through her.
# Verifies: HP starts at 3, contact damage fires, invincibility frames gate repeats,
# and HP draining to 0 triggers game-over (GAME_STATE -> 0 / TITLE).
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim

GAME_STATE=0x0F; P_X=0x10; P_GR=0x13; E_X=0x16; E_ALIVE=0x18; EVE_HP=0x19; INVNC_T=0x1A
START=0x08
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")

s = Sim(ROM)
s.run(6)
s.run(3, START)          # TITLE -> OVERWORLD
from eve_nav import to_arena
assert to_arena(s), "never reached the arena"
results = []
def check(name, got, exp):
    ok = (got == exp)
    results.append(ok)
    print(("PASS " if ok else "FAIL ") + "%-42s got %r exp %r" % (name, got, exp))

check("GAME_STATE = PLAY", s.rd(GAME_STATE), 1)
check("EVE_HP starts at 3", s.rd(EVE_HP), 3)
check("INVNC_T starts 0", s.rd(INVNC_T), 0)
check("Eve grounded (P_GR=1)", s.rd(P_GR), 1)

# step until game over (or 900 frames); trace every HP change
saw_damage = False
saw_invc = False
hp_trace = []
last_hp = s.rd(EVE_HP)
game_over_frame = None
for f in range(1, 901):
    s.step_frame()
    hp = s.rd(EVE_HP); inv = s.rd(INVNC_T); gs = s.rd(GAME_STATE)
    if hp != last_hp:
        hp_trace.append((f, hp)); last_hp = hp
    if hp < 3: saw_damage = True
    if inv > 0: saw_invc = True
    if gs == 0:
        game_over_frame = f
        break

print("HP trace (frame, hp):", hp_trace)
check("contact damage occurred (HP<3)", saw_damage, True)
check("invincibility frames observed", saw_invc, True)
check("game over reached (GAME_STATE=0)", game_over_frame is not None, True)
if game_over_frame is not None:
    check("EVE_HP == 0 at game over", s.rd(EVE_HP), 0)
    print("game over at frame %d (Eve x=%d, enemy x=%d)" % (game_over_frame, s.rd(P_X), s.rd(E_X)))

ok = all(results)
print("RESULT:", "ALL PASS" if ok else "SOME FAIL")
sys.exit(0 if ok else 1)