# diag_save.py — observe the save flow step by step.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu
from eve_nav import to_arena

BTN_START = 0x08; BTN_SELECT = 0x04; BTN_UP = 0x10; BTN_DOWN = 0x20; BTN_A = 0x01
GAME_STATE = 0x0F; P_X = 0x10; EVE_HP = 0x19; OW_SCR = 0x27
SCORE_ONES = 0x32; MAX_HP = 0x38; SAVE_SLOT = 0x3F; SAVE_T = 0x40
E_DEFEATS = 0x1B
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")

s = Sim(ROM); s.run(30)
print("boot: SAVE_SLOT=%d GS=%d" % (s.rd(SAVE_SLOT), s.rd(GAME_STATE)))
s.run(3, BTN_DOWN); s.run(3)
print("DOWN1: SAVE_SLOT=%d" % s.rd(SAVE_SLOT))
s.run(3, BTN_DOWN); s.run(3)
print("DOWN2: SAVE_SLOT=%d" % s.rd(SAVE_SLOT))
s.run(3, BTN_A); s.run(5)
print("A(empty): SAVE_SLOT=%d GS=%d" % (s.rd(SAVE_SLOT), s.rd(GAME_STATE)))
s.run(3, BTN_UP); s.run(3)
print("UP1: SAVE_SLOT=%d" % s.rd(SAVE_SLOT))
s.run(3, BTN_UP); s.run(3)
print("UP2: SAVE_SLOT=%d" % s.rd(SAVE_SLOT))
s.run(3, BTN_START); s.run(5)
print("START: GS=%d" % s.rd(GAME_STATE))
assert to_arena(s)
s.run(5)
for _ in range(300):
    s.run(3, BTN_SELECT)
    s.run(22)
    if s.rd(E_DEFEATS) >= 2:
        break
s.cpu.wr(EVE_HP, 2)
print("arena: defeats=%d ones=%d hp=%d GS=%d" % (s.rd(E_DEFEATS), s.rd(SCORE_ONES), s.rd(EVE_HP), s.rd(GAME_STATE)))
s.run(3, BTN_START); s.run(5)
print("back hub: GS=%d ones=%d hp=%d px=%d" % (s.rd(GAME_STATE), s.rd(SCORE_ONES), s.rd(EVE_HP), s.rd(P_X)))
s.run(3, BTN_SELECT); s.run(5)
sr = s.bus.sram
print("after SELECT: SAVE_SLOT=%d SAVE_T=%d" % (s.rd(SAVE_SLOT), s.rd(SAVE_T)))
print("sram[0:16]: %s" % " ".join("%02X" % b for b in sr[0:16]))
print("sram[16:32]: %s" % " ".join("%02X" % b for b in sr[16:32]))
print("sram[32:48]: %s" % " ".join("%02X" % b for b in sr[32:48]))

# --- steps 7-10: die -> corrupt -> repair/load -> persist ---
assert to_arena(s)
s.run(5)
s.cpu.wr(EVE_HP, 1)
for _ in range(900):
    s.run(1)
    if s.rd(GAME_STATE) == 0:
        break
s.run(5)
print("after death: GS=%d ones=%d" % (s.rd(GAME_STATE), s.rd(SCORE_ONES)))
sr[1] ^= 0xFF
print("corrupted sram[1]=%02X" % sr[1])
s.run(3, BTN_A); s.run(5)
print("A(corrupt): GS=%d SAVE_SLOT=%d" % (s.rd(GAME_STATE), s.rd(SAVE_SLOT)))
s.bus.sram[1] = 2
s.run(3, BTN_A); s.run(5)
print("A(repaired): GS=%d ones=%d maxhp=%d hp=%d owscr=%d px=%d bossst=%d"
      % (s.rd(GAME_STATE), s.rd(SCORE_ONES), s.rd(MAX_HP), s.rd(EVE_HP),
         s.rd(OW_SCR), s.rd(P_X), s.rd(0x39)))
assert to_arena(s)
s.run(5)
for _ in range(300):
    s.run(3, BTN_SELECT)
    s.run(22)
    if s.rd(E_DEFEATS) >= 3:
        break
s.cpu.wr(EVE_HP, 1)
for _ in range(900):
    s.run(1)
    if s.rd(GAME_STATE) == 0:
        break
s.run(5)
print("2nd death: GS=%d ones=%d" % (s.rd(GAME_STATE), s.rd(SCORE_ONES)))
s.run(3, BTN_A); s.run(5)
print("A(persist): GS=%d ones=%d hp=%d" % (s.rd(GAME_STATE), s.rd(SCORE_ONES), s.rd(EVE_HP)))