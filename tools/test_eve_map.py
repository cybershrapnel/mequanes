# tools/test_eve_map.py — M11 world map.  START on the overworld opens a strip
# of 7 cells (one per location + the arena); the CURRENT screen (OW_SCR) is a
# solid-white marker cell; PRESS START closes.  Checks:
#   1. START on the hub  -> GAME_STATE 4 (map open)
#   2. marker cell (OW_SCR) is solid white == 16 * tile_px(T_BAR)
#   3. PRESS START text renders (white px in row 20)
#   4. map backdrop is black (rows above the cells)
#   5. START again -> GAME_STATE 2 (map closed, overworld restored)
#   6. after walking east to screen 1, the marker moves to cell 1
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu

BTN_START = 0x08; BTN_RIGHT = 0x80
GAME_STATE = 0x0F; OW_SCR = 0x27
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
pal = nesemu.load_palette()
WHITE = (255, 255, 255); BLACK = (0, 0, 0)
T_BAR = 65

rom = open(ROM, "rb").read()
chr_base = len(rom) - 8192
def tile_px(t):
    d = rom[chr_base + t*16 : chr_base + t*16 + 16]
    n = 0
    for r in range(8):
        for c in range(8):
            bit = 7 - c
            if ((d[r] >> bit) & 1) or ((d[8+r] >> bit) & 1):
                n += 1
    return n

def census(s, x0, x1, y0, y1, rgb):
    fb = s.bus.ppu.render(pal)
    n = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            i = (y*256 + x)*3
            if (fb[i], fb[i+1], fb[i+2]) == rgb:
                n += 1
    return n

# cell i occupies cols i*4..i*4+3 (x i*32..i*32+31), rows 12-15 (y96..127)
def cell_white(s, i):  return census(s, i*32, i*32+32, 96, 128, WHITE)
MARKER_W = 16 * tile_px(T_BAR)          # solid-white marker cell

s = Sim(ROM); s.run(30); s.run(3, BTN_START); s.run(5)   # -> hub (state 2)
hub = s.rd(GAME_STATE) == 2 and s.rd(OW_SCR) == 0

s.run(3, BTN_START); s.run(5)                             # START -> map
open_ok = s.rd(GAME_STATE) == 4
mw0 = cell_white(s, 0)                                   # marker on cell 0
press = census(s, 80, 168, 160, 168, WHITE)              # PRESS START row 20
bg_black = census(s, 0, 256, 0, 16, BLACK)               # rows 0-1 = black void

s.run(3, BTN_START); s.run(5)                             # START -> close
close_ok = s.rd(GAME_STATE) == 2

# walk east to screen 1, reopen: the marker must move to cell 1
f = 0
while s.rd(OW_SCR) != 1 and f < 300:
    s.run(1, BTN_RIGHT); f += 1
s.run(5)
s.run(3, BTN_START); s.run(5)
scr1_ok = s.rd(GAME_STATE) == 4 and s.rd(OW_SCR) == 1
mw1 = cell_white(s, 1)
mw0_now = cell_white(s, 0)                                # cell 0 is no longer the marker
s.run(3, BTN_START); s.run(5)

checks = [
    ("hub before map (state 2, screen 0)", hub),
    ("START opens map (state 4)", open_ok),
    ("marker cell 0 solid white (%d == %d)" % (mw0, MARKER_W), mw0 == MARKER_W),
    ("PRESS START renders (%d white px)" % press, press > 0),
    ("map backdrop black (%d px rows 0-1)" % bg_black, bg_black == 256*16),
    ("START closes map (state 2)", close_ok),
    ("walked east -> screen 1", scr1_ok),
    ("marker moved to cell 1 (%d == %d)" % (mw1, MARKER_W), mw1 == MARKER_W),
    ("cell 0 no longer marker (%d < %d)" % (mw0_now, MARKER_W), mw0_now < MARKER_W),
]
for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
print("RESULT:", "MAP OK" if all(o for _, o in checks) else "MAP ISSUE")
sys.exit(0 if all(o for _, o in checks) else 1)