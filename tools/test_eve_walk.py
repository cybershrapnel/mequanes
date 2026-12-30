# tools/test_eve_walk.py — verify the M5 side-view walk cycle + directional facing.
# Reads Eve's OAM-shadow tile bytes (head L $0201, legs L $0211) — what actually renders.
#   idle        -> front-facing tiles (head 2, legs 6)
#   hold RIGHT  -> side view right (head 27), legs toggle {31 stride, 33 passing}
#   hold LEFT   -> side view left  (head 35), legs toggle {39 stride, 41 passing}
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu

HEAD_L = 0x0201; LEGS_L = 0x0211
BTN_START = 0x08; BTN_RIGHT = 0x80; BTN_LEFT = 0x40
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
BUILD = os.path.join(ROOT, "rom", "build")
pal = nesemu.load_palette()

s = Sim(ROM); s.run(30)                 # TITLE
s.run(3, BTN_START)                     # -> PLAY
s.run(5)                                # settle idle
idle_head, idle_leg = s.rd(HEAD_L), s.rd(LEGS_L)

def sample(btn, n):
    """Hold btn for n frames, collecting the distinct leg tiles seen + last head."""
    s.run(6, btn)                       # warm up past the 1-frame input latency
    legs = set(); head = None
    for _ in range(n):
        s.run(1, btn)
        legs.add(s.rd(LEGS_L)); head = s.rd(HEAD_L)
    return head, legs

r_head, r_legs = sample(BTN_RIGHT, 24)
nesemu.write_png(os.path.join(BUILD, "eve_walk_right.png"), 256, 240, s.bus.ppu.render(pal))
l_head, l_legs = sample(BTN_LEFT, 24)
nesemu.write_png(os.path.join(BUILD, "eve_walk_left.png"), 256, 240, s.bus.ppu.render(pal))

print("idle : head=%d legs=%d   (expect front 2 / 6)" % (idle_head, idle_leg))
print("right: head=%d legs=%s (expect head 27, legs subset {31,33}, both seen)" % (r_head, sorted(r_legs)))
print("left : head=%d legs=%s (expect head 35, legs subset {39,41}, both seen)" % (l_head, sorted(l_legs)))

ok = (idle_head == 2 and idle_leg == 6
      and r_head == 27 and r_legs <= {31, 33} and r_legs == {31, 33}
      and l_head == 35 and l_legs <= {39, 41} and l_legs == {39, 41})
print("RESULT:", "WALK OK" if ok else
      "WALK ISSUE idle=(%d,%d) R=(%d,%s) L=(%d,%s)" % (idle_head, idle_leg, r_head, sorted(r_legs), l_head, sorted(l_legs)))
sys.exit(0 if ok else 1)