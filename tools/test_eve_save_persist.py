# tools/test_eve_save_persist.py — M9 save: CROSS-SESSION battery-.sav persistence.
# test_eve_save.py proves the in-session save/load (SRAM round-trip + checksum +
# reload), but its Bus is file-less (Sim default sav_path=None).  nesemu's Bus
# DOES support a battery .sav — write-through (every $6000 write flushes the
# whole 8 KiB) and loaded on init ("same .sav convention as FCEUX").  This test
# closes the gap the old "file persistence is FCEUX-verified" comment left open
# (FCEUX's probe ends in os.exit(), which skips the .sav flush):
#   session 1: new game -> hub -> set a distinctive EVE_HP=*** -> SELECT save
#              => the .sav file appears and holds the record (magic + HP).
#   session 2: a FRESH Sim on the same .sav => Bus init loads it into SRAM, the
#              title detects the save, and A restores EVE_HP=2 / MAX_HP=3 / hub.
# That is a real session-boundary persistence proof of the game's save.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim

BTN_START = 0x08; BTN_SELECT = 0x04; BTN_A = 0x01
GAME_STATE = 0x0F; EVE_HP = 0x19; MAX_HP = 0x38; SAVE_SLOT = 0x3F
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")
SAV = os.path.join(ROOT, "rom", "build", "eve_persist_test.sav")

def hexb(b): return " ".join("%02X" % x for x in b)

if os.path.exists(SAV):
    os.remove(SAV)

try:
    # --- session 1: play + save -------------------------------------------------
    s1 = Sim(ROM, sav_path=SAV)
    s1.run(30)
    s1.run(3, BTN_START); s1.run(5)                 # -> hub (GS=2)
    hub1 = s1.rd(GAME_STATE) == 2
    s1.cpu.wr(EVE_HP, 2)                            # distinctive marker (default 3)
    s1.run(3, BTN_SELECT); s1.run(5)                # SELECT saves to SRAM
    sram1 = bytes(s1.bus.sram[0:10])
    file_exists = os.path.exists(SAV)
    file_size = os.path.getsize(SAV) if file_exists else 0
    fb = open(SAV, "rb").read(8192) if file_exists else b""
    save1_ok = (hub1 and sram1[0] == 0xE5 and sram1[5] == 2
                and file_exists and file_size == 8192
                and fb[0] == 0xE5 and fb[5] == 2)

    # --- session 2: a fresh Sim loads the .sav ---------------------------------
    s2 = Sim(ROM, sav_path=SAV)                     # Bus init reads the .sav
    s2.run(30)                                      # -> title (detects the save)
    sram2 = bytes(s2.bus.sram[0:10])
    loaded_from_file = (sram2[0] == 0xE5 and sram2[5] == 2)
    slot = s2.rd(SAVE_SLOT)
    s2.run(3, BTN_A); s2.run(5)                     # A loads slot 0
    restored = (s2.rd(GAME_STATE) == 2 and s2.rd(EVE_HP) == 2 and s2.rd(MAX_HP) == 3)
finally:
    if os.path.exists(SAV):
        os.remove(SAV)

print("session1: hub=%s  sram=%s" % (hub1, hexb(sram1)))
print("  .sav file: exists=%s size=%d  [0]=%02X [5]=%02X"
      % (file_exists, file_size, fb[0] if fb else 0, fb[5] if len(fb) > 5 else 0))
print("session2: sram-loaded-from-file=%s  title-slot=%d  restored(GS2/HP2/MAX3)=%s"
      % (loaded_from_file, slot, restored))
ok = save1_ok and loaded_from_file and restored
print("RESULT:", "PERSIST OK" if ok else "PERSIST ISSUE")
sys.exit(0 if ok else 1)