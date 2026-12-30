# tools/capture_eve_combat.py — render PLAY + whip frames via nesemu, verify sprites draw.
# Drives START->PLAY, lets the enemy patrol into view, cracks the whip, renders both
# moments to PNG and counts enemy/whip pixels in their screen regions.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu

GAME_STATE=0x0F; P_X=0x10; P_Y=0x11; P_FACE=0x14; WHIP_T=0x15; E_X=0x16; E_ALIVE=0x18
START=0x08; B=0x02
ROM   = os.path.join(ROOT, "rom", "build", "eve.nes")
BUILD = os.path.join(ROOT, "rom", "build")

pal = nesemu.load_palette()
s = Sim(ROM)
s.run(6)
s.run(3, START)      # -> PLAY, enemy spawns
s.run(30)            # enemy patrols left into clear view
ex, px, py = s.rd(E_X), s.rd(P_X), s.rd(P_Y)
print("PLAY: E_X=%d P_X=%d P_Y=%d E_ALIVE=%d" % (ex, px, py, s.rd(E_ALIVE)))

ppu = s.bus.ppu
palram = ppu.palram
# enemy = pal1 (attr1 -> vb $14): cid1->palram[$15] blue, cid2->[$16] purple, cid3->[$17] green
enemy_cols = {pal[palram[0x15] & 0x3F], pal[palram[0x16] & 0x3F], pal[palram[0x17] & 0x3F]}
# whip = pal0 (attr0 -> vb $10): cid1 -> palram[$11] red
whip_red = pal[palram[0x11] & 0x3F]
print("enemy RGBs:", enemy_cols, " whip red:", whip_red)

def getp(fb, x, y):
    i = (y*256 + x) * 3
    return (fb[i], fb[i+1], fb[i+2])

def count(fb, x0, x1, y0, y1, colors):
    n = 0
    for y in range(max(0,y0), min(240,y1)):
        for x in range(max(0,x0), min(256,x1)):
            if getp(fb, x, y) in colors:
                n += 1
    return n

fb = s.bus.ppu.render(pal)
nesemu.write_png(os.path.join(BUILD, "eve_enemy.png"), 256, 240, fb)
# enemy body spans ~16x16 at (ex,200); count enemy-colored px there
enemy_px = count(fb, ex-1, ex+17, 199, 216, enemy_cols)
print("enemy-colored px at enemy region: %d" % enemy_px)

# crack the whip; template consumes input on the NEXT frame, so step 2
s.bus.ppu.joy1 = B
s.step_frame(); s.step_frame()
print("after B: WHIP_T=%d P_FACE=%d E_ALIVE=%d" % (s.rd(WHIP_T), s.rd(P_FACE), s.rd(E_ALIVE)))
fb2 = s.bus.ppu.render(pal)
nesemu.write_png(os.path.join(BUILD, "eve_whip.png"), 256, 240, fb2)
# whip extends right of Eve at waist row (P_Y+8..+15); count red beyond her 16px width
whip_px = count(fb2, px+16, px+33, py+7, py+16, {whip_red})
print("whip-red px in whip region (x %d..%d): %d" % (px+16, px+33, whip_px))

ok = enemy_px > 20 and whip_px > 3
print("RESULT:", "RENDER OK" if ok else "RENDER ISSUE enemy=%d whip=%d" % (enemy_px, whip_px))
sys.exit(0 if ok else 1)