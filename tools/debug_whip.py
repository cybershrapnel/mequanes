# tools/debug_whip.py — step frames around a B press to see whip timing.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
GAME_STATE=0x0F; P_X=0x10; P_FACE=0x14; WHIP_T=0x15; E_X=0x16; E_VX=0x17; E_ALIVE=0x18
PAD_STATE=0x0A; PAD_EDGE=0x0B
B=0x02; START=0x08
s = Sim(os.path.join(ROOT, "rom", "build", "eve.nes"))
s.run(6)
s.run(3, START)
s.hold_until(lambda: 122 <= s.rd(E_X) <= 158, 0, 400)
print("pre-B: E_X=%d WHIP_T=%d PAD_STATE=$%02X PAD_EDGE=$%02X"
      % (s.rd(E_X), s.rd(WHIP_T), s.rd(PAD_STATE), s.rd(PAD_EDGE)))
s.bus.ppu.joy1 = B          # hold B down
for i in range(6):
    s.step_frame()
    print(" f+%d: PAD_STATE=$%02X PAD_EDGE=$%02X WHIP_T=%2d E_ALIVE=%d E_X=%d"
          % (i+1, s.rd(PAD_STATE), s.rd(PAD_EDGE), s.rd(WHIP_T), s.rd(E_ALIVE), s.rd(E_X)))