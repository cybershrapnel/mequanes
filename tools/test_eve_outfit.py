# tools/test_eve_outfit.py — M6+ character-spec fix: red lace leggings + NCZ top.
# Sprite attrs 2/3 (palettes $3F19-1B / $3F1D-1F, never used before) now carry
# the LEGS (pal2: red leggings / white lace / green boots) and TORSO (pal3:
# purple top / white NCZ / blue skirt). Expected counts come from
# tools/eve_outfit.py (computed from the CHR bytes, never hand-counted):
#   idle torso pair: purple 20, white 19 (NCZ), blue 31
#   idle legs pair:  red 24, white 4 (lace), green 16 (boots)
#   walk leg pairs:  red 23, white 4, green 10 (legsA and legsB total alike)
# Census bands dodge the hills: red/white are unique in the leg band (hills are
# green); boot green is counted in opaque sub-windows only (hills share green).
# The crawler must stay clear (E_X >= 150) — its pal1 purple/green would
# contaminate the torso/leg bands.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu
from eve_nav import to_arena

BTN_START = 0x08; BTN_RIGHT = 0x80; BTN_LEFT = 0x40
P_X = 0x10; P_Y = 0x11; E_X = 0x16; E_ALIVE = 0x18; GAME_STATE = 0x0F
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
pal = nesemu.load_palette()
RED = (219, 40, 0); WHITE = (255, 255, 255); GREEN = (0, 170, 0)
PURPLE = (130, 0, 243); BLUE = (0, 113, 239)

def band(s, x0, x1, y0, y1, color):
    fb = s.bus.ppu.render(pal)
    n = 0
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            i = (y * 256 + x) * 3
            if (fb[i], fb[i+1], fb[i+2]) == color:
                n += 1
    return n

s = Sim(ROM); s.run(30)

# --- TITLE: boot-idle sprite (center screen) must carry the NEW attrs ---
title_attrs = (s.rd(0x020A) == 3 and s.rd(0x020E) == 3
               and s.rd(0x0212) == 2 and s.rd(0x0216) == 2
               and s.rd(0x0202) == 0 and s.rd(0x0206) == 0)

s.run(3, BTN_START)
assert to_arena(s), "never reached the arena"
s.run(5)
px = s.rd(P_X); py = s.rd(P_Y); ex = s.rd(E_X)
crawler_clear = ex >= 150

# --- idle pose: OAM tiles 2-7, attrs head0/torso3/legs2 ---
idle_oam = (s.rd(0x0201) == 2 and s.rd(0x0205) == 3 and s.rd(0x0209) == 4
            and s.rd(0x020D) == 5 and s.rd(0x0211) == 6 and s.rd(0x0215) == 7
            and s.rd(0x020A) == 3 and s.rd(0x020E) == 3
            and s.rd(0x0212) == 2 and s.rd(0x0216) == 2)

# --- idle censuses (bands relative to Eve's live P_X/P_Y) ---
torso_w = band(s, px, px + 15, py + 9, py + 16, WHITE)      # NCZ
torso_p = band(s, px, px + 15, py + 9, py + 16, PURPLE)     # top
torso_b = band(s, px, px + 15, py + 9, py + 16, BLUE)       # skirt
legs_r  = band(s, px, px + 15, py + 17, py + 23, RED)       # band+leggings
legs_w  = band(s, px, px + 15, py + 17, py + 23, WHITE)     # lace
boots_g = (band(s, px + 2, px + 5, py + 22, py + 23, GREEN)
           + band(s, px + 10, px + 13, py + 22, py + 23, GREEN))
idle_census = (torso_w == 19 and torso_p == 20 and torso_b == 31
               and legs_r == 24 and legs_w == 4 and boots_g == 16)

# --- walk RIGHT: torso 29/30 (attr3, NCZ), legs 31/32 or 33/34 (attr2) ---
# Census WHILE the button is held: releasing it resets ANIM_T -> idle pose.
# Normal frames are OAM-synced (the 1-frame DMA lag only hits transitions),
# so no settle is needed here.
for _ in range(12):
    s.run(1, BTN_RIGHT)
px = s.rd(P_X); py = s.rd(P_Y); ex = s.rd(E_X)
walkR_oam = (s.rd(0x0201) in (27, 28) and s.rd(0x0205) in (27, 28)
             and s.rd(0x0209) == 29 and s.rd(0x020D) == 30
             and s.rd(0x0211) in (31, 33) and s.rd(0x0215) in (32, 34)
             and s.rd(0x020A) == 3 and s.rd(0x020E) == 3
             and s.rd(0x0212) == 2 and s.rd(0x0216) == 2)
walkR_w = band(s, px, px + 15, py + 9, py + 16, WHITE)       # NCZ on walk torso
walkR_r = band(s, px, px + 15, py + 17, py + 23, RED)
walkR_lw = band(s, px, px + 15, py + 17, py + 23, WHITE)     # lace
walkR_ok = (walkR_w == 19 and walkR_r == 23 and walkR_lw == 4 and ex >= 150)

# --- walk LEFT: torso 37/38 := copy of 29/30 -> NCZ NEVER mirrors ---
for _ in range(24):
    s.run(1, BTN_LEFT)
px = s.rd(P_X); py = s.rd(P_Y); ex = s.rd(E_X)
walkL_oam = (s.rd(0x0209) == 37 and s.rd(0x020D) == 38
             and s.rd(0x0211) in (39, 41) and s.rd(0x0215) in (40, 42)
             and s.rd(0x020A) == 3 and s.rd(0x020E) == 3
             and s.rd(0x0212) == 2 and s.rd(0x0216) == 2)
walkL_w = band(s, px, px + 15, py + 9, py + 16, WHITE)       # NCZ reads correctly
walkL_r = band(s, px, px + 15, py + 17, py + 23, RED)
walkL_lw = band(s, px, px + 15, py + 17, py + 23, WHITE)
walkL_ok = (walkL_w == 19 and walkL_r == 23 and walkL_lw == 4 and ex >= 150)

checks = [
    ("title attrs 3/3/2/2", title_attrs),
    ("crawler clear", crawler_clear),
    ("idle OAM tiles+attrs", idle_oam),
    ("idle torso W19 P20 B31", torso_w == 19 and torso_p == 20 and torso_b == 31),
    ("idle legs R24 W4 G16", legs_r == 24 and legs_w == 4 and boots_g == 16),
    ("walkR OAM+attrs", walkR_oam),
    ("walkR NCZ19 R23 W4", walkR_ok),
    ("walkL OAM+attrs", walkL_oam),
    ("walkL NCZ19 R23 W4", walkL_ok),
]
for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
print("idle: torso W%d P%d B%d | legs R%d W%d G%d" % (torso_w, torso_p, torso_b,
      legs_r, legs_w, boots_g))
print("walkR: W%d R%d W(lace)%d | walkL: W%d R%d W(lace)%d | E_X=%d"
      % (walkR_w, walkR_r, walkR_lw, walkL_w, walkR_r, walkL_lw, ex))
ok = all(o for _, o in checks)
print("RESULT:", "OUTFIT OK" if ok else "OUTFIT ISSUE")
sys.exit(0 if ok else 1)