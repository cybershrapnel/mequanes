# tools/render_eve_gameover.py — verify the HP=0 game-over redraws a clean TITLE.
# Renders the boot TITLE as a reference, drives a fresh Sim to game-over, renders that
# frame, and reports the pixel diff + white-pixel count (PRESS START / border are white).
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu

GAME_STATE=0x0F
START=0x08
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
BUILD = os.path.join(ROOT, "rom", "build")
pal = nesemu.load_palette()

s0 = Sim(ROM); s0.run(30)                 # settle on the boot TITLE
fb_title = s0.bus.ppu.render(pal)

s = Sim(ROM); s.run(6); s.run(3, START)   # -> OVERWORLD
from eve_nav import to_arena; to_arena(s)
f = 0
while s.rd(GAME_STATE) != 0 and f < 900:
    s.step_frame(); f += 1
s.run(2)                                  # let the redraw settle
fb_go = s.bus.ppu.render(pal)
nesemu.write_png(os.path.join(BUILD, "eve_gameover.png"), 256, 240, fb_go)

diff = sum(1 for i in range(0, len(fb_title), 3) if fb_title[i:i+3] != fb_go[i:i+3])
total = 256*240
white = sum(1 for i in range(0, len(fb_go), 3) if (fb_go[i], fb_go[i+1], fb_go[i+2]) == (255,255,255))
print("game over at frame %d  GAME_STATE=%d" % (f, s.rd(GAME_STATE)))
print("boot-title vs gameover diff: %d / %d px (%.2f%%)" % (diff, total, 100.0*diff/total))
print("white px in gameover frame:", white)
ok = (100.0*diff/total) < 5.0 and white > 100
print("RESULT:", "GAMEOVER->TITLE OK" if ok else "GAMEOVER->TITLE MISMATCH diff=%.2f%% white=%d" % (100.0*diff/total, white))
sys.exit(0 if ok else 1)