# tools/verify_eve_walk_render.py — confirm the side-view CHR tiles (27-42) RENDER
# correctly, not garbage. Counts Eve's head red+skin pixels in a right-walk frame and
# compares to the totals computed straight from the source art (eve_walk.SIDE_HEAD) —
# the "compute expected from CHR/source bytes, never hand-count" rule.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu
import eve_walk                       # source art (SIDE_HEAD) for expected counts

BTN_START = 0x08; BTN_RIGHT = 0x80
RED = (219, 40, 0)                    # pal0 c1 ($16) — hair + glowing eye
SKIN = (255, 190, 178)                # pal0 c2 ($36) — face
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
BUILD = os.path.join(ROOT, "rom", "build")
pal = nesemu.load_palette()

exp_red = sum(r.count('R') for r in eve_walk.SIDE_HEAD)
exp_skin = sum(r.count('S') for r in eve_walk.SIDE_HEAD)

s = Sim(ROM); s.run(30); s.run(3, BTN_START); s.run(12, BTN_RIGHT)   # walking right
fb = s.bus.ppu.render(pal)
nesemu.write_png(os.path.join(BUILD, "eve_walk_verify.png"), 256, 240, fb)

red = skin = 0
for y in range(188, 204):             # head band (Eve grounded: sprite top = P_Y+1 = 193)
    for x in range(256):
        i = (y * 256 + x) * 3
        px = (fb[i], fb[i+1], fb[i+2])
        if px == RED: red += 1
        elif px == SKIN: skin += 1

print("expected head (from SIDE_HEAD art): red=%d skin=%d total=%d" % (exp_red, exp_skin, exp_red+exp_skin))
print("rendered right-walk head band:      red=%d skin=%d total=%d" % (red, skin, red+skin))
ok = (red == exp_red and skin == exp_skin)
print("RESULT:", "WALK RENDER OK" if ok else
      "WALK RENDER ISSUE red %d/%d skin %d/%d" % (red, exp_red, skin, exp_skin))
sys.exit(0 if ok else 1)