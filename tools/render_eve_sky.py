# tools/render_eve_sky.py — verify the M4 sky scenery renders in PLAY:
#   clouds (white, BG pal0 c1) scattered in the sky + rolling hills (green, c2) on the horizon.
# Counts by color-threshold in the two scenery bands; dumps eve_sky.png for eyeballing.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu

START = 0x08
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
BUILD = os.path.join(ROOT, "rom", "build")
pal = nesemu.load_palette()

def is_white(r, g, b): return r > 180 and g > 180 and b > 180
def is_green(r, g, b): return g > 110 and r < 110 and b < 110

def count(fb, y0, y1, test):
    n = 0
    for y in range(y0, y1):
        for x in range(256):
            i = (y * 256 + x) * 3
            if test(fb[i], fb[i+1], fb[i+2]):
                n += 1
    return n

s = Sim(ROM); s.run(30)            # TITLE
s.run(3, START)                    # -> PLAY
s.run(5)                           # settle (enemy still far right)
fb = s.bus.ppu.render(pal)
nesemu.write_png(os.path.join(BUILD, "eve_sky.png"), 256, 240, fb)

clouds = count(fb, 38, 82, is_white)    # sky band rows 5+9 -> 4 clouds x ~30 px
hills  = count(fb, 208, 216, is_green)  # horizon row 26 -> ~1664 px (+ Eve's boots)
print("cloud white px (sky y38-82):", clouds, "(expect ~120)")
print("hill  green px (row26 y208-15):", hills, "(expect >1200)")
ok = clouds > 60 and hills > 1200
print("RESULT:", "SKY OK" if ok else "SKY ISSUE clouds=%d hills=%d" % (clouds, hills))
sys.exit(0 if ok else 1)