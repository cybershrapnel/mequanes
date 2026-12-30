# tools/render_eve_hearts.py — verify the heart HUD renders (PLAY only) and tracks HP.
# Counts pal0-red (219,40,0) pixels in the HUD region over the 3 heart slots.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu

GAME_STATE=0x0F; EVE_HP=0x19
START=0x08
RED=(219,40,0)
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
BUILD = os.path.join(ROOT, "rom", "build")
pal = nesemu.load_palette()
HX0,HX1,HY0,HY1 = 14,42,15,27          # HUD box over hearts at x16-39, y17-24

def red_stats(fb):
    n=0; minx=999; maxx=-1
    for y in range(HY0,HY1):
        for x in range(HX0,HX1):
            i=(y*256+x)*3
            if (fb[i],fb[i+1],fb[i+2])==RED:
                n+=1; minx=min(minx,x); maxx=max(maxx,x)
    return n,(minx,maxx)

s = Sim(ROM); s.run(30)
fbT=s.bus.ppu.render(pal); redT,_=red_stats(fbT)      # TITLE: hearts hidden
s.run(3, START)
from eve_nav import to_arena; to_arena(s)   # M6: overworld -> arena (HP2 needs the crawler)
fb3=s.bus.ppu.render(pal); nesemu.write_png(os.path.join(BUILD,"eve_hearts_hp3.png"),256,240,fb3)
red3,bbox3=red_stats(fb3)                              # PLAY, HP=3: 3 full hearts
f=0
while s.rd(EVE_HP)==3 and f<300:
    s.step_frame(); f+=1
s.run(2)
fb2=s.bus.ppu.render(pal); nesemu.write_png(os.path.join(BUILD,"eve_hearts_hp2.png"),256,240,fb2)
red2,_=red_stats(fb2)                                  # HP=2: 2 full + 1 empty

print("TITLE red px in HUD region:", redT, "(hearts hidden -> expect low)")
print("HP=3  red px:", red3, "x-bbox:", bbox3)
print("HP=2  red px:", red2, "(hp now %d)" % s.rd(EVE_HP))
ok = red3 > 50 and red2 < red3 and red2 > 20
print("RESULT:", "HEARTS OK" if ok else "HEARTS ISSUE hp3=%d hp2=%d title=%d" % (red3,red2,redT))
sys.exit(0 if ok else 1)