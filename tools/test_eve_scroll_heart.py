# tools/test_eve_scroll_heart.py — M12f scroll-stage heart collectible.
# A level-space heart sits at level X=220 (flat col 27) and is rendered through
# the arena's DROP_ heart path (CHR tile 23, OAM slot 24 = $0260).  Touching it
# while damaged heals +1 (Zelda rule: a full-HP Eve leaves it on the ground).
# _scroll_collect (jsr'd from _sc_commit) converts level X -> screen X each frame.
# ZP (actual = ca65 listing offset + $02, ZEROPAGE loads at $0002):
#   GAME_STATE $0F, EVE_HP $19, DROP_ST $35, SCRL_PX $53, H_GOT $5E.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
BTN_START = 0x08; BTN_UP = 0x10
GAME_STATE = 0x0F; EVE_HP = 0x19; DROP_ST = 0x35; SCRL_PX = 0x53; H_GOT = 0x5E
HEART_OAM_Y = 0x0260                        # OAM slot 24 Y byte ($F0 = hidden)
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")

def enter():
    s = Sim(ROM); s.run(30); s.run(3, BTN_START); s.run(5); s.run(3, BTN_UP); s.run(20)
    return s

# --- damaged Eve stands on the heart -> heal +1, collected, hidden ---
s = enter()
enter_ok = s.rd(GAME_STATE) == 5
s.cpu.wr(EVE_HP, 2)                                  # take a hit first
s.cpu.wr(SCRL_PX, 220); s.cpu.wr(SCRL_PX + 1, 0)     # stand on the heart (level 220)
s.run(3)
heal_ok = (s.rd(EVE_HP) == 3 and s.rd(H_GOT) == 1 and s.rd(DROP_ST) == 0)

# --- full-HP Eve: the heart stays on the ground (not consumed) + renders ---
s2 = enter()
s2.cpu.wr(SCRL_PX, 220); s2.cpu.wr(SCRL_PX + 1, 0)
s2.run(3)
stay_ok = (s2.rd(EVE_HP) == 3 and s2.rd(H_GOT) == 0 and s2.rd(DROP_ST) == 1)
render_ok = s2.rd(HEART_OAM_Y) != 0xF0               # heart sprite is visible

# --- exit ---
s.run(3, BTN_START); s.run(5)
exit_ok = s.rd(GAME_STATE) == 2

checks = [
    ("enter scroll stage (state 5)", enter_ok),
    ("damaged Eve heals at heart (HP 2->3, H_GOT=1, DROP_ST=0)", heal_ok),
    ("full-HP Eve leaves the heart (HP=3, H_GOT=0, DROP_ST=1)", stay_ok),
    ("heart rendered to OAM slot 24 (Y != $F0)", render_ok),
    ("exit (START -> state 2)", exit_ok),
]
allok = True
for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
    allok = allok and ok
print("RESULT:", "HEART OK" if allok else "HEART FAIL")
sys.exit(0 if allok else 1)