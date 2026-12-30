# tools/diag_boss.py — M8 boss-fight diagnostic v2: full 8-hit sequence with
# the keep-alive cheat; logs every HP / BOSS_ST / GAME_STATE transition plus
# the bar census at each hit.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu
from eve_nav import to_arena

BTN_START = 0x08; BTN_SELECT = 0x04
GAME_STATE = 0x0F; E_DEFEATS = 0x1B; EVE_HP = 0x19
BOSS_ST = 0x39; BOSS_HP = 0x3A; BOSS_X = 0x3B; LASER_T = 0x24
pal = nesemu.load_palette()
WHITE = (255, 255, 255)
s = Sim(os.path.join(ROOT, "rom", "build", "eve.nes"))
s.run(30)
s.run(3, BTN_START)
assert to_arena(s)
s.run(5)
for _ in range(100):
    s.run(3, BTN_SELECT)
    s.run(22)
    if s.rd(E_DEFEATS) >= 15:
        break
s.run(3)
print("after kills: ST=%d bHP=%d eve=%d state=%d" %
      (s.rd(BOSS_ST), s.rd(BOSS_HP), s.rd(EVE_HP), s.rd(GAME_STATE)))

def bar_census():
    fb = s.bus.ppu.render(pal)
    n = 0
    for y in range(8, 16):
        for x in range(96, 160):
            i = (y * 256 + x) * 3
            if (fb[i], fb[i+1], fb[i+2]) == WHITE:
                n += 1
    return n

last_hp = s.rd(BOSS_HP); last_st = s.rd(BOSS_ST); last_gs = s.rd(GAME_STATE)
for f in range(4000):
    s.run(1)
    if s.rd(BOSS_HP) != last_hp:
        print("f=%4d HP %d->%d  bar=%d  ST=%d GS=%d bX=%d" %
              (f, last_hp, s.rd(BOSS_HP), bar_census(), s.rd(BOSS_ST),
               s.rd(GAME_STATE), s.rd(BOSS_X)))
        last_hp = s.rd(BOSS_HP)
    if s.rd(BOSS_ST) != last_st:
        print("f=%4d BOSS_ST %d->%d (HP=%d bar=%d)" %
              (f, last_st, s.rd(BOSS_ST), s.rd(BOSS_HP), bar_census()))
        last_st = s.rd(BOSS_ST)
    if s.rd(GAME_STATE) != last_gs:
        print("f=%4d GAME_STATE %d->%d (ST=%d HP=%d)" %
              (f, last_gs, s.rd(GAME_STATE), s.rd(BOSS_ST), s.rd(BOSS_HP)))
        last_gs = s.rd(GAME_STATE)
    if s.rd(GAME_STATE) == 1 and s.rd(EVE_HP) < 3:
        s.cpu.wr(EVE_HP, 3)
    if s.rd(LASER_T) == 0 and s.rd(GAME_STATE) == 1 and s.rd(BOSS_ST) == 1:
        s.run(3, BTN_SELECT)
    if last_st == 2 or s.rd(BOSS_ST) == 2:
        print("fight over at f=%d" % f)
        break
print("final: ST=%d HP=%d bar=%d GS=%d" %
      (s.rd(BOSS_ST), s.rd(BOSS_HP), bar_census(), s.rd(GAME_STATE)))