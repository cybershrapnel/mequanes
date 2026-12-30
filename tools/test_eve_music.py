# tools/test_eve_music.py — M10 music LOGIC (nesemu has no APU, so this checks
# the ZP state machine, not audio).  Three songs: title + overworld play song 0
# (MUSIC_MODE=0, MELODY_PTR -> MUS_DATA), the arena plays song 1 (MUSIC_MODE=1,
# MELODY_PTR -> MUS_ARENA), and the arena WITH the boss active plays song 2
# (MUSIC_MODE=2, MELODY_PTR -> MUS_BOSS — a third, different table).  Notes
# advance in each; title -> overworld flows seamlessly (note carries over).
# Frequencies are verified on FCEUX (sound.get), not here.  The boss is forced
# with s.cpu.wr(E_DEFEATS, 30) — no 30-kill grind needed.
# ZP: MUSIC_T=$42 MUSIC_NOTE=$43 MUSIC_ON=$44 MELODY_PTR=$45/$46 MELODY_LEN=$47
#     MUSIC_MODE=$48.  MUS_LEN=17, MUS_ALEN=18, MUS_BLEN=16.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim

BTN_START = 0x08; BTN_RIGHT = 0x80
GAME_STATE = 0x0F; E_DEFEATS = 0x1B
MUSIC_NOTE = 0x43; MUSIC_ON = 0x44
MELODY_PTR = 0x45; MUSIC_MODE = 0x48
MUS_LEN = 17; MUS_ALEN = 18; MUS_BLEN = 16
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")

def melody_ptr(s):
    return s.rd(MELODY_PTR) | (s.rd(MELODY_PTR + 1) << 8)

s = Sim(ROM); s.run(30)
st_title = s.rd(GAME_STATE)
on_title = s.rd(MUSIC_ON)              # 1 (title plays)
mode_title = s.rd(MUSIC_MODE)          # 0 (song 0)
title_seen = []
for i in range(100):
    s.run(1)
    title_seen.append(s.rd(MUSIC_NOTE))
title_adv = len(set(title_seen)) >= 3

f = 0
while s.rd(GAME_STATE) != 2 and f < 40:        # START -> overworld
    s.run(1, BTN_START); f += 1
s.run(3)
st_hub = s.rd(GAME_STATE)
mode_hub = s.rd(MUSIC_MODE)                    # 0 (same song — seamless)
ptr_ow = melody_ptr(s)
hub_seen = []
for i in range(250):                           # > one 208-frame loop
    s.run(1)
    hub_seen.append(s.rd(MUSIC_NOTE))
hub_distinct = len(set(hub_seen)) >= 5
hub_range = all(0 <= n <= MUS_LEN - 1 for n in hub_seen)
hub_wrap = sum(1 for i in range(1, len(hub_seen)) if hub_seen[i] < hub_seen[i-1]) >= 1

f = 0
while s.rd(GAME_STATE) != 1 and f < 800:       # walk east 4 screens -> arena
    s.run(1, BTN_RIGHT); f += 1
s.run(3)                                        # _mus_tick swaps to song 1
in_arena = s.rd(GAME_STATE) == 1
mode_arena = s.rd(MUSIC_MODE)                   # 1 (combat theme)
on_arena = s.rd(MUSIC_ON)                       # 1
ptr_arena = melody_ptr(s)                       # different table than overworld
arena_seen = []
for i in range(80):
    s.run(1)
    arena_seen.append(s.rd(MUSIC_NOTE))
arena_adv = len(set(arena_seen)) >= 3
arena_range = all(0 <= n <= MUS_ALEN - 1 for n in arena_seen)

# --- force the boss: E_DEFEATS=30 -> BOSS_ST=1 -> song 2 (boss theme) ---
s.cpu.wr(E_DEFEATS, 30)
s.run(3)
mode_boss = s.rd(MUSIC_MODE)                    # 2 (boss theme)
ptr_boss = melody_ptr(s)                        # the MUS_BOSS table
boss_seen = []
for i in range(70):
    s.run(1)
    boss_seen.append(s.rd(MUSIC_NOTE))
boss_adv = len(set(boss_seen)) >= 3
boss_range = all(0 <= n <= MUS_BLEN - 1 for n in boss_seen)

print("title:  state=%d MODE=%d(0) ON=%d(1) advances=%s" % (st_title, mode_title, on_title, title_adv))
print("hub:    state=%d MODE=%d(0) ptr=%04X distinct=%d(>=5) range=%s wrap=%d" % (
    st_hub, mode_hub, ptr_ow, len(set(hub_seen)), hub_range, hub_wrap))
print("arena:  MODE=%d(1) ON=%d(1) ptr=%04X differs_from_ow=%s advances=%s range=%s" % (
    mode_arena, on_arena, ptr_arena, ptr_arena != ptr_ow, arena_adv, arena_range))
print("boss:   MODE=%d(2) ptr=%04X differs_from_arena=%s advances=%s range=%s" % (
    mode_boss, ptr_boss, ptr_boss != ptr_arena, boss_adv, boss_range))
ok = (st_title == 0 and on_title == 1 and mode_title == 0 and title_adv
      and st_hub == 2 and mode_hub == 0 and hub_distinct and hub_range and hub_wrap
      and in_arena and mode_arena == 1 and on_arena == 1 and ptr_arena != ptr_ow
      and arena_adv and arena_range
      and mode_boss == 2 and ptr_boss != ptr_arena and boss_adv and boss_range)
print("RESULT:", "MUSIC OK" if ok else "MUSIC ISSUE")
sys.exit(0 if ok else 1)