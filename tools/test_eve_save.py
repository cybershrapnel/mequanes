# tools/test_eve_save.py — M9: the 3-slot battery-SRAM save system.
# Title "SAVE n" line + UP/DOWN slot cycling + A loads (magic+checksum
# gated; empty/corrupt = no-op).  Hub SELECT saves run stats to SRAM
# ($6000 + slot*16) with a 90-frame "SAVE" flash.  Load restores score /
# MAX_HP / EVE_HP (clamped) / BOSS_ST / OW_SCR / P_X and drops Eve into the
# hub at the saved spot.  Checks: title census (CHR-computed), slot cycling,
# empty-slot no-op, SRAM round-trip + checksum, flash show/expire, game-over
# -> load round-trip, checksum-corruption rejection, and slot persistence
# across a subsequent live-run change.  (Sim's Bus is file-less by default, so
# SRAM starts zeroed.  CROSS-SESSION .sav file persistence is covered by
# test_eve_save_persist.py — note FCEUX's os.exit() probe does NOT flush the .sav.)
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
import nesemu
from eve_nav import to_arena

BTN_START = 0x08; BTN_SELECT = 0x04; BTN_UP = 0x10; BTN_DOWN = 0x20
BTN_A = 0x01
GAME_STATE = 0x0F; P_X = 0x10; EVE_HP = 0x19; OW_SCR = 0x27
SCORE_ONES = 0x32; SCORE_TENS = 0x33; SCORE_HUND = 0x34
MAX_HP = 0x38; BOSS_ST = 0x39; SAVE_SLOT = 0x3F; SAVE_T = 0x40
E_DEFEATS = 0x1B
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
pal = nesemu.load_palette()
WHITE = (255, 255, 255)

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

def census(s, x0, x1, y0, y1):
    fb = s.bus.ppu.render(pal)
    n = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            i = (y * 256 + x) * 3
            if (fb[i], fb[i+1], fb[i+2]) == WHITE:
                n += 1
    return n

# "SAVE n" title line: row8 cols 13-18 = x104-152, y64-72.  Glyphs
# S(12) A(14) V(9) E(8) + space + digit tile 56/57/58 for slots 0/1/2.
SAVE_LINE = lambda s: census(s, 104, 152, 64, 72)
def exp_line(slot):
    return (tile_px(12) + tile_px(14) + tile_px(9) + tile_px(8)
            + tile_px(56 + slot))
# "SAVE" flash: row1 cols 14-17 = x112-144, y8-16 (row 1 is pure sky).
FLASH = lambda s: census(s, 112, 144, 8, 16)
EXP_FLASH = tile_px(12) + tile_px(14) + tile_px(9) + tile_px(8)

s = Sim(ROM); s.run(30)

# --- 1. title shows "SAVE 1", slot 0 selected by default ---
c0 = SAVE_LINE(s)
title_ok = c0 == exp_line(0) and s.rd(SAVE_SLOT) == 0

# --- 2. UP/DOWN cycle the slot; empty slot 2: A is a no-op ---
s.run(3, BTN_DOWN); s.run(3)
slot1_ok = s.rd(SAVE_SLOT) == 1 and SAVE_LINE(s) == exp_line(1)
s.run(3, BTN_DOWN); s.run(3)
s.run(3, BTN_A); s.run(5)
empty_ok = s.rd(SAVE_SLOT) == 2 and s.rd(GAME_STATE) == 0   # no data: stays title
s.run(3, BTN_UP); s.run(3); s.run(3, BTN_UP); s.run(3)   # release between presses
cycle_ok = (s.rd(SAVE_SLOT) == 0 and SAVE_LINE(s) == exp_line(0))

# --- 3. new game -> arena: 2 kills + damaged (HP cheat isolates the save
#        mechanics from combat timing; the damage path is covered elsewhere) ---
s.run(3, BTN_START); s.run(5)
assert to_arena(s), "never reached the arena"
s.run(5)
for _ in range(300):
    s.run(3, BTN_SELECT)
    s.run(22)
    if s.rd(E_DEFEATS) >= 2:
        break
s.cpu.wr(EVE_HP, 2)
kills_ok = s.rd(SCORE_ONES) == 2 and s.rd(EVE_HP) == 2

# --- 4. START -> hub keeps the live stats ---
s.run(3, BTN_START); s.run(5)
hub_ok = s.rd(GAME_STATE) == 2 and s.rd(SCORE_ONES) == 2 and s.rd(EVE_HP) == 2

# --- 5. SELECT saves: SRAM round-trip + checksum ---
# (the hub return keeps the gate screen + Eve's exact spot — capture the
#  live position instead of hard-coding it)
px_at_save = s.rd(P_X); ow_at_save = s.rd(OW_SCR)
s.run(3, BTN_SELECT); s.run(5)
sr = s.bus.sram
save_ok = (sr[0] == 0xE5 and sr[1] == 2 and sr[2] == 0 and sr[3] == 0
           and sr[4] == 3 and sr[5] == 2 and sr[6] == 0
           and sr[7] == ow_at_save and sr[8] == px_at_save
           and sr[9] == (sum(sr[0:9]) & 0xFF))

# --- 6. "SAVE" flash shows, then expires after ~90 frames ---
c_flash = FLASH(s)
flash_ok = c_flash == EXP_FLASH and s.rd(SAVE_T) > 0
s.run(100)
expire_ok = FLASH(s) == 0 and s.rd(SAVE_T) == 0

# --- 7. arena -> die (HP cheat + crawler contact) -> game over -> title ---
assert to_arena(s), "never re-entered the arena"
s.run(5)
s.cpu.wr(EVE_HP, 1)
for _ in range(900):
    s.run(1)
    if s.rd(GAME_STATE) == 0:
        break
s.run(5)
die_ok = s.rd(GAME_STATE) == 0

# --- 8. corrupt checksum -> A is rejected (stays on title) ---
sr[1] ^= 0xFF
s.run(3, BTN_A); s.run(5)
corrupt_ok = s.rd(GAME_STATE) == 0

# --- 9. repair -> A loads: stats restored, Eve dropped in the hub ---
s.bus.sram[1] = 2
s.run(3, BTN_A); s.run(5)
load_ok = (s.rd(GAME_STATE) == 2 and s.rd(SCORE_ONES) == 2
           and s.rd(SCORE_TENS) == 0 and s.rd(SCORE_HUND) == 0
           and s.rd(MAX_HP) == 3 and s.rd(EVE_HP) == 2
           and s.rd(OW_SCR) == ow_at_save and s.rd(P_X) == px_at_save
           and s.rd(BOSS_ST) == 0)

# --- 10. the slot survives a subsequent live-run change: new kills + death
#         + reload must bring back the SAVED score (2), not the new one (3) ---
assert to_arena(s), "never reached the arena (3)"
s.run(5)
for _ in range(300):
    s.run(3, BTN_SELECT)
    s.run(22)
    if s.rd(E_DEFEATS) >= 3:
        break
s.cpu.wr(EVE_HP, 1)
for _ in range(900):
    s.run(1)
    if s.rd(GAME_STATE) == 0:
        break
s.run(5)
s.run(3, BTN_A); s.run(5)
persist_ok = (s.rd(GAME_STATE) == 2 and s.rd(SCORE_ONES) == 2
              and s.rd(EVE_HP) == 2)

checks = [
    ("title shows SAVE 1 (census %d == %d)" % (c0, exp_line(0)), title_ok),
    ("DOWN -> slot 1 (digit updates)", slot1_ok),
    ("empty slot 2: A no-op (stays title)", empty_ok),
    ("UP/UP wraps back to slot 0", cycle_ok),
    ("arena: 2 kills + HP2 set up", kills_ok),
    ("hub keeps live stats", hub_ok),
    ("SRAM save: all 10 bytes + checksum", save_ok),
    ("SAVE flash shown (%d px)" % EXP_FLASH, flash_ok),
    ("flash expires (~90f)", expire_ok),
    ("game over -> title", die_ok),
    ("corrupt checksum: load rejected", corrupt_ok),
    ("repair + A: load restores stats/hub", load_ok),
    ("slot survives live-run change", persist_ok),
]
for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
print("sram: %s" % " ".join("%02X" % b for b in sr[0:10]))
print("RESULT:", "SAVE OK" if all(o for _, o in checks) else "SAVE ISSUE")
sys.exit(0 if all(o for _, o in checks) else 1)