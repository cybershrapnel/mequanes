# tools/capture_eve_lwhip.py — verify the LEFT-facing whip renders (mirrored, attr $40).
# Faces Eve left (hold LEFT), cracks the whip (B), renders, counts pal0-red px in the
# whip region to her LEFT. Right-facing whip was already verified (28 px); this closes
# the last unrendered combat case.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu

GAME_STATE=0x0F; P_X=0x10; P_FACE=0x14; WHIP_T=0x15
START=0x08; BTN_LEFT=0x40; BTN_B=0x02
RED=(219,40,0)
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
BUILD = os.path.join(ROOT, "rom", "build")
pal = nesemu.load_palette()

s = Sim(ROM)
s.run(6); s.run(3, START)            # -> PLAY
s.run(3, BTN_LEFT|BTN_B)             # face left + crack the whip
s.run(2, 0)                          # release; whip active (WHIP_T counts down)
fb = s.bus.ppu.render(pal)
nesemu.write_png(os.path.join(BUILD, "eve_lwhip.png"), 256, 240, fb)
px = s.rd(P_X)

def isred(x, y):
    i = (y*256 + x)*3
    return (fb[i], fb[i+1], fb[i+2]) == RED

# left-facing whip spans P_X-24 .. P_X-1 (3 tiles), waist band y=199..209
left  = sum(1 for y in range(199,210) for x in range(max(0,px-26), px) if isred(x,y))
# control: same-width band to her RIGHT should have no whip (Eve body is px..px+15)
right = sum(1 for y in range(199,210) for x in range(px+16, min(256,px+42)) if isred(x,y))

print("P_X=%d  P_FACE=%d (want 1)  WHIP_T=%d (want >0)" % (px, s.rd(P_FACE), s.rd(WHIP_T)))
print("red px LEFT of Eve (whip):", left, "  RIGHT control:", right)
ok = s.rd(P_FACE)==1 and s.rd(WHIP_T)>0 and left > 15 and right < 5
print("RESULT:", "LWHIP OK" if ok else "LWHIP ISSUE left=%d right=%d face=%d whipT=%d"
      % (left, right, s.rd(P_FACE), s.rd(WHIP_T)))
sys.exit(0 if ok else 1)