# tools/test_eve_shake.py — M10 polish: hit-feedback screen shake (nesemu via plat_sim.Sim).
# Verifies the full mechanism end-to-end:
#   * SHAKE_T starts 0 and the PPU scroll starts at 0.
#   * crawler contact damage sets SHAKE_T = 12 (the damage-frame read).
#   * the NMI applies a +/-2 px X offset to the PPU while SHAKE_T>0
#     (nesemu's scroll_x is fed straight from the $2005 write, so it reads 2/254).
#   * SHAKE_T counts back down to 0 and scroll_x returns to 0 (shake drains).
#   * the game keeps running (no bad opcodes).
# The boss-damage hook is byte-identical to the crawler hook (same two lines),
# so this exercises the shared NMI shake path; the boss path is symmetric.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim

GAME_STATE=0x0F; EVE_HP=0x19; INVNC_T=0x1A; SHAKE_T=0x49
START=0x08
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")

s = Sim(ROM)
s.run(6)
s.run(3, START)          # TITLE -> OVERWORLD
from eve_nav import to_arena
assert to_arena(s), "never reached the arena"

results = []
def check(name, got, exp):
    ok = (got == exp)
    results.append(ok)
    print(("PASS " if ok else "FAIL ") + "%-46s got %r exp %r" % (name, got, exp))

check("GAME_STATE = PLAY", s.rd(GAME_STATE), 1)
check("SHAKE_T starts 0", s.rd(SHAKE_T), 0)
check("PPU scroll_x starts 0", s.bus.ppu.scroll_x, 0)

# --- phase 1: step until the crawler touches Eve (first HP drop) ---
dmg_frame = None
for f in range(1, 901):
    s.step_frame()
    if s.rd(EVE_HP) < 3:
        dmg_frame = f
        break
assert dmg_frame is not None, "no contact damage in 900 frames"
set_value = s.rd(SHAKE_T)          # read right after the damaging frame
dmg_scroll = s.bus.ppu.scroll_x    # the damaging frame's NMI may already have shaken
shake_frames = 1 if dmg_scroll in (2, 254) else 0
print("damage at frame %d; SHAKE_T there = %d; scroll_x there = %d"
      % (dmg_frame, set_value, dmg_scroll))

# --- phase 2: watch the shake drain for 20 more frames ---
shake_values = [set_value]
shake_ppu = dmg_scroll in (2, 254)
trace = []
for k in range(20):
    s.step_frame()
    sh = s.rd(SHAKE_T); sx = s.bus.ppu.scroll_x
    shake_values.append(sh)
    trace.append((dmg_frame + k + 1, sh, sx))
    if sx in (2, 254):
        shake_ppu = True
        shake_frames += 1

print("drain trace (frame, SHAKE_T, scroll_x):")
for row in trace[:14]:
    print("   ", row)

max_shake = max(shake_values)
# SHAKE_T is set to 12; the first NMI decrement can land inside the damage
# frame, so the damage-frame read is 11 or 12.  The shake is applied for
# exactly 12 frames (one per frame SHAKE_T > 0).
check("SHAKE_T set on the damage frame (11-12)", set_value in (11, 12), True)
check("max SHAKE_T observed (11-12)", max_shake in (11, 12), True)
check("shake reached the PPU (scroll_x 2/254)", shake_ppu, True)
check("shake lasts exactly 12 frames", shake_frames, 12)
check("SHAKE_T drains back to 0", s.rd(SHAKE_T), 0)
check("PPU scroll_x back to 0", s.bus.ppu.scroll_x, 0)
check("no bad opcodes", len(s.cpu.bad_ops), 0)

ok = all(results)
print("RESULT:", "ALL PASS" if ok else "SOME FAIL")
sys.exit(0 if ok else 1)