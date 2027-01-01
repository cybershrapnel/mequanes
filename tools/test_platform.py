# tools/test_platform.py — TO THE TOP (platform.nes) regression suite (nesemu).
# Covers: boot/title, ZP init map, movement, jump arc, coin pickup, enemy hit,
# enemy stomp, pit death, game-over, flag -> STAGE clear -> next level, and
# final-flag -> WIN -> title reset.  Run:
#   python tools/test_platform.py
#
# ZP map: nes_big.cfg ZEROPAGE @ $0002, hand-derived from the .res layout
# (segment size 0x61 matches platform.map) and VERIFIED at runtime by the
# init-value checks below + the $0309 GAME_STATE mirror.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "platform.nes")

# ---- ZP ----
GAME_STATE=0x09; DTICK=0x0A; P_X=0x0E; P_Y=0x0F; P_VY=0x10; P_GR=0x11
E_X=0x12; E_VX=0x13; E_AL=0x14; SCORE=0x15; LIVES=0x1A; GAME_OVER=0x1B
INVULN=0x1C; CMASK=0x1D; LEVEL_NUM=0x1E; FLAG_X=0x1F; FLAG_Y=0x20
E_LO=0x25; E_HI=0x26
MIRROR=0x0309                      # MAIN writes GAME_STATE here every tick

# ---- nesemu joy1 bits (read order A,B,Sel,Start,Up,Down,Left,Right) ----
A=0x01; START=0x08; RIGHT=0x80; LEFT=0x40

ST_TITLE=0; ST_PLAY=1; ST_OVER=2; ST_WIN=3; ST_CLEAR=4

fails = []
sessions = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

def boot(n=20):
    s = NesSession(ROM); sessions.append(s); s.run(n); return s

def to_play():
    """Boot, hold START through the title lockout, land in ST_PLAY."""
    s = boot()
    s.run(40, lambda f: START)
    return s

# ---- 1. boot -> title ----
s = boot()
check("boot -> ST_TITLE", s.zp(GAME_STATE), ST_TITLE)
check("title: $0309 mirror agrees", s.zp(MIRROR), s.zp(GAME_STATE))

# ---- 2. START -> play + init values (doubles as the ZP-map proof) ----
s = to_play()
check("START -> ST_PLAY", s.zp(GAME_STATE), ST_PLAY)
check("P_X spawn = 8", s.zp(P_X), 8)
check("P_Y spawn = 208", s.zp(P_Y), 208)
check("LIVES init = 3", s.zp(LIVES), 3)
check("LEVEL_NUM init = 0", s.zp(LEVEL_NUM), 0)
check("FLAG_X level0 = 224", s.zp(FLAG_X), 224)
check("FLAG_Y level0 = 48", s.zp(FLAG_Y), 48)
check("E_AL init = alive", s.zp(E_AL), 1)
check("E_LO level0 = 32", s.zp(E_LO), 32)
check("E_HI level0 = 104", s.zp(E_HI), 104)
check("CMASK init = 0", s.zp(CMASK), 0)
check("INVULN init = 0", s.zp(INVULN), 0)

# ---- 3. movement (enemy disabled to isolate locomotion) ----
s = to_play()
s.poke(E_AL, 0)
s.run(30, lambda f: RIGHT)
px = s.zp(P_X)
check("hold RIGHT: P_X advanced", 10 <= px <= 68, True)
s.run(20, lambda f: LEFT)
check("hold LEFT: P_X decreased", s.zp(P_X) < px, True)

# ---- 4. jump: A edge -> 36px arc -> land grounded ----
s = to_play()
s.run(3, lambda f: A)          # one press (PAD_EDGE fires once)
mn = 255
for _ in range(12):
    s.run(1)
    mn = min(mn, s.zp(P_Y))
check("jump: P_Y rose (apex <= 180)", mn <= 180, True)
s.run(90)
check("jump: landed grounded", s.zp(P_GR), 1)
check("jump: back on ground PY=208", s.zp(P_Y), 208)

# ---- 5. coin pickup: coin 0 sits at (32,216) ----
s = to_play()
s.poke(P_X, 32)
s.run(2)
check("coin 0: CMASK bit0 set", s.zp(CMASK) & 1, 1)
check("coin 0: SCORE = 1", s.zp(SCORE), 1)

# ---- 6. enemy side-hit: lives -1, invuln, respawn ----
s = to_play()
s.poke(P_X, 36); s.poke(E_X, 35)   # inside patrol bounds [32,104]
s.run(1)
check("hit: LIVES 3 -> 2", s.zp(LIVES), 2)
check("hit: INVULN = 60", s.zp(INVULN), 60)
check("hit: respawned at spawn X", s.zp(P_X), 8)
check("hit: still ST_PLAY", s.zp(GAME_STATE), ST_PLAY)

# ---- 7. enemy stomp: falling onto it kills it, +5, bounce ----
s = to_play()
s.poke(P_X, 48); s.poke(P_Y, 195); s.poke(P_VY, 8); s.poke(P_GR, 0)
s.poke(E_X, 47)                    # x=48 column: clear of all coin overlap zones
s.run(1)
check("stomp: enemy dead", s.zp(E_AL), 0)
check("stomp: SCORE = 5", s.zp(SCORE), 5)
check("stomp: bounce VY = -5", s.zp(P_VY), 0xFB)
check("stomp: no coin collateral", s.zp(CMASK), 0)
check("stomp: still ST_PLAY", s.zp(GAME_STATE), ST_PLAY)

# ---- 8. pit death: fall past y>=240 ----
s = to_play()
s.poke(P_Y, 236); s.poke(P_VY, 8)
s.run(1)
check("pit: LIVES 3 -> 2", s.zp(LIVES), 2)
check("pit: INVULN = 60", s.zp(INVULN), 60)
check("pit: respawned PY=208", s.zp(P_Y), 208)
check("pit: still ST_PLAY", s.zp(GAME_STATE), ST_PLAY)

# ---- 9. game over: last life lost -> ST_OVER ----
s = to_play()
s.poke(LIVES, 1); s.poke(P_X, 36); s.poke(E_X, 35)
s.run(1)
check("game over: LIVES = 0", s.zp(LIVES), 0)
check("game over: GAME_OVER flag", s.zp(GAME_OVER), 1)
check("game over: state ST_OVER", s.zp(GAME_STATE), ST_OVER)

# ---- 10. flag -> STAGE clear -> next level loads ----
s = to_play()
s.poke(P_X, 224); s.poke(P_Y, 48)  # level-0 flag position
s.run(1)
check("flag: LEVEL_NUM 0 -> 1", s.zp(LEVEL_NUM), 1)
check("flag: state ST_CLEAR", s.zp(GAME_STATE), ST_CLEAR)
s.run(3, lambda f: START)          # START skips the interlude
check("clear: START -> ST_PLAY", s.zp(GAME_STATE), ST_PLAY)
check("clear: level-1 flag loaded (X=16)", s.zp(FLAG_X), 16)

# ---- 11. final level flag -> WIN -> START resets to title ----
s = to_play()
s.poke(LEVEL_NUM, 2)               # LAST_LEVEL
s.poke(P_X, 224); s.poke(P_Y, 48)
s.run(1)
check("final flag: state ST_WIN", s.zp(GAME_STATE), ST_WIN)
s.run(30, lambda f: START)         # jingle/lockout, then RESET
s.run(15)                          # release START so title lockout can't skip
check("win screen: START -> ST_TITLE", s.zp(GAME_STATE), ST_TITLE)
check("win screen: RESET reinit LEVEL_NUM", s.zp(LEVEL_NUM), 0)
check("win screen: RESET reinit LIVES", s.zp(LIVES), 3)

# ---- 12. no bad opcodes in any session ----
bad = sorted({"%02X" % b for s in sessions for b in s.cpu.bad_ops})
check("no bad opcodes (all sessions)", bad, [])

print()
if fails:
    print("=== PLATFORM TEST: FAIL (%d) ===" % len(fails), fails)
    sys.exit(1)
print("=== PLATFORM TEST: ALL PASS ===")
