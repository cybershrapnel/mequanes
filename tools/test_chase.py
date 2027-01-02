# tools/test_chase.py — CHASE (chase.nes) regression suite (nesemu).
# Covers: boot/RESET init state, maze nametable, dot eat + counting (no
# double-count), score + HUD plaque (RAM + nametable + pixel census), corridor
# movement + wall halt, enemy greedy chase + convergence, catch -> GAME_OVER +
# freeze + blink, win -> WIN_FLAG + jingle sequencer + win-restart, caught-
# restart playability, palettes, and bad-opcode-free execution.  Run:
#   python tools/test_chase.py
#
# RAM map (v7): ZP  P_X=$0F P_Y=$10 T_X=$13 T_Y=$14 P_DIR=$15 P_WANT=$16
#   (ZEROPAGE @ $0002, 25/26 bytes — full; the init checks double as the
#   ZP-map proof).  RAM: DOTRM $0300-$0302, E_X/E_Y/ET_X/ET_Y/E_DIR
#   $0303-$0307, GAME_OVER $030E, DOTS $0311-$0312, WIN_FLAG $0313,
#   SCORE $0314-$0315, HUDQ $0316-$0319, HUD_FLAG $031A, SFX_SEQ $031E,
#   SFX_T $031F, DOTMAP $0400 (960B).
# NOTE: nesemu zeroes RAM at power-on; FCEUX powers up $FF — the flag checks
# mirror what a real-HW probe must assert (the v5 init-hygiene fix).  Audio
# is ignored by nesemu (APU stub): sound lives on FCEUX via probe24.lua.
# Baseline: NesSession's constructor does NOT step the CPU; RESET needs ~3-5
# frames of cycles, so every section boots with run(8) (RESET done, spawn dot
# eaten -> DOTS=367/SCORE=10).
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "chase.nes")

# ---- ZP ----
P_X=0x0F; P_Y=0x10; T_X=0x13; T_Y=0x14; P_DIR=0x15; P_WANT=0x16
# ---- RAM ----
DOTRM=0x0300; E_X=0x0303; E_Y=0x0304; ET_X=0x0305; ET_Y=0x0306; E_DIR=0x0307
GAME_OVER=0x030E; DOTS_LO=0x0311; DOTS_HI=0x0312; WIN_FLAG=0x0313
SCORE_LO=0x0314; SCORE_HI=0x0315; HUDQ=0x0316; HUD_FLAG=0x031A
SFX_SEQ=0x031E; SFX_T=0x031F
DOTMAP=0x0400

# ---- nesemu joy1 bits (read order A,B,Sel,Start,Up,Down,Left,Right) ----
RIGHT=0x80; LEFT=0x40; START=0x08

fails = []
sessions = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

def boot(n=8):
    s = NesSession(ROM); sessions.append(s); s.run(n); return s

def rd(s, addr):
    return s.zp(addr)

def dots(s):
    return s.zp(DOTS_LO) + 256 * s.zp(DOTS_HI)

def score(s):
    return s.zp(SCORE_LO) + 256 * s.zp(SCORE_HI)

# ---- 1. boot / RESET init state (run(8): RESET done, spawn eaten) ----
s = boot()
check("P_X spawn = 16", rd(s, P_X), 16)
check("P_Y spawn = 16", rd(s, P_Y), 16)
check("T_X spawn = 2", rd(s, T_X), 2)
check("T_Y spawn = 2", rd(s, T_Y), 2)
check("P_DIR at rest = 0", rd(s, P_DIR), 0)
check("GAME_OVER = 0", rd(s, GAME_OVER), 0)
check("WIN_FLAG = 0", rd(s, WIN_FLAG), 0)
check("DOTRM_FLAG = 0", rd(s, DOTRM), 0)
check("SFX_SEQ = 0", rd(s, SFX_SEQ), 0)
check("HUD_FLAG = 0", rd(s, HUD_FLAG), 0)
check("spawn eaten: DOTS = 367", dots(s), 367)
check("spawn eaten: SCORE = 10", score(s), 10)
check("HUDQ = [5,5,6,5] ('0010')", [rd(s, HUDQ+i) for i in range(4)], [5,5,6,5])
check("NMI pushed plate: NT '0010'", s.nt_range(0x200D, 4), [5,5,6,5])
check("NT border (0,0) = checker", s.nt(0x2000), 1)
check("NT spawn (2,2) = blank (eaten by NMI)", s.nt(0x2042), 0)
check("NT (3,2) = dot (untouched)", s.nt(0x2043), 4)
check("NT wall (11,2) = wall", s.nt(0x202B), 3)
check("BG pal0 color3 = $36 peach", s.pal(0x3F03), 0x36)
check("sprite pal0 color1 = $30 white", s.pal(0x3F11), 0x30)
check("enemy AI active: E_DIR != 0", rd(s, E_DIR) != 0, True)
check("enemy near spawn tile (24,26)",
      abs(rd(s, E_X) - 192) <= 16 and abs(rd(s, E_Y) - 208) <= 16, True)

# ---- 2. RIGHT 50f: movement, wall halt, eating, score, HUD ----
s.run(50, lambda f: RIGHT)
check("RIGHT 50f: P_X = 80 (wall halt)", rd(s, P_X), 80)
check("RIGHT 50f: T_X = 10", rd(s, T_X), 10)
check("RIGHT 50f: DOTS = 359", dots(s), 359)
check("RIGHT 50f: SCORE = 90", score(s), 90)
check("HUDQ = [5,5,14,5] ('0090')", [rd(s, HUDQ+i) for i in range(4)], [5,5,14,5])
check("NT plate = '0090'", s.nt_range(0x200D, 4), [5,5,14,5])
check("eaten (5,2) NT = blank", s.nt(0x2045), 0)
check("untaken (16,2) NT = dot", s.nt(0x2050), 4)
check("DOTMAP spawn cell = 0", rd(s, DOTMAP + 2*32 + 2), 0)
check("DOTMAP (5,2) = 0 (eaten by walk)", rd(s, DOTMAP + 2*32 + 5), 0)
check("DOTMAP (16,2) = 1 (untouched)", rd(s, DOTMAP + 2*32 + 16), 1)

# ---- 3. LEFT 50f back: no double-count ----
s.run(50, lambda f: LEFT)
check("LEFT 50f: P_X = 16", rd(s, P_X), 16)
check("LEFT 50f: DOTS still 359", dots(s), 359)
check("LEFT 50f: SCORE still 90", score(s), 90)

# ---- 4. enemy greedy chase converges ----
s = boot(60)
check("enemy closed on player (60f idle)",
      abs(rd(s, E_X) - 16) + abs(rd(s, E_Y) - 16) < 300, True)

# ---- 5. catch -> GAME_OVER + freeze + blink ----
s = boot(8)
s.poke(E_X, 18); s.poke(E_Y, 16); s.poke(E_DIR, 0)
s.run(2)
check("catch: GAME_OVER = 1", rd(s, GAME_OVER), 1)
fx, ex, ey = rd(s, P_X), rd(s, E_X), rd(s, E_Y)
s.run(20)
check("freeze: P_X unchanged", rd(s, P_X), fx)
check("freeze: E_X unchanged", rd(s, E_X), ex)
check("freeze: E_Y unchanged", rd(s, E_Y), ey)
ys = set()
for _ in range(8):
    s.run(1)
    ys.add(s.sprite(1)["y"])
check("blink: enemy y alternates 16/240", ys <= {16, 240} and len(ys) == 2, True)

# ---- 6. win -> WIN_FLAG + jingle sequencer + win-restart ----
s = boot(8)
s.poke(DOTS_LO, 1); s.poke(DOTS_HI, 0)
s.run(6, lambda f: RIGHT)
check("win: WIN_FLAG = 1", rd(s, WIN_FLAG), 1)
check("win: DOTS = 0", dots(s), 0)
check("win: SCORE = 20", score(s), 20)
check("win: SFX_SEQ armed = 1", rd(s, SFX_SEQ), 1)
check("win: SFX_T counting down <= 12", rd(s, SFX_T) <= 12, True)
wx, wex = rd(s, P_X), rd(s, E_X)
s.run(15)
check("jingle: SFX_SEQ completed = 0", rd(s, SFX_SEQ), 0)
check("win freeze: P_X unchanged", rd(s, P_X), wx)
check("win freeze: E_X unchanged", rd(s, E_X), wex)
s.run(8, lambda f: START)
s.run(5)
check("win restart: WIN_FLAG = 0", rd(s, WIN_FLAG), 0)
check("win restart: DOTS = 367", dots(s), 367)

# ---- 7. caught -> Start restart -> playable ----
s = boot(8)
s.poke(E_X, 18); s.poke(E_Y, 16); s.poke(E_DIR, 0)
s.run(2)
check("pre-restart: GAME_OVER = 1", rd(s, GAME_OVER), 1)
s.run(8, lambda f: START)
s.run(5)
check("restart: GAME_OVER = 0", rd(s, GAME_OVER), 0)
check("restart: WIN_FLAG = 0", rd(s, WIN_FLAG), 0)
check("restart: DOTRM_FLAG = 0", rd(s, DOTRM), 0)
check("restart: SFX_SEQ = 0", rd(s, SFX_SEQ), 0)
check("restart: P_X = 16", rd(s, P_X), 16)
check("restart: DOTS = 367 (spawn re-eaten)", dots(s), 367)
check("restart: SCORE = 10", score(s), 10)
check("restart: plate = '0010'", s.nt_range(0x200D, 4), [5,5,6,5])
s.run(50, lambda f: RIGHT)
check("restart: playable -> P_X = 80", rd(s, P_X), 80)
check("restart: playable -> DOTS = 359", dots(s), 359)

# ---- 8. pixel censuses (expected totals computed from the CHR bytes) ----
s = boot(8)
s.run(50, lambda f: RIGHT)
# HUD plate box row0 cols13-16: '0'+'0'+'9'+'0' strokes = 30+30+24+30 = 114
check("census: HUD '0090' strokes = 114 px", s.count_pixels(0, 8, 104, 136), 114)
# wall tile (11,2): solid 8x8 = 64 non-black px
check("census: wall (11,2) = 64 px", s.count_pixels(16, 24, 88, 96), 64)

# ---- 9. no bad opcodes in any session ----
bad = sorted({"%02X" % b for s in sessions for b in s.cpu.bad_ops})
check("no bad opcodes (all sessions)", bad, [])

print()
if fails:
    print("=== CHASE TEST: FAIL (%d) ===" % len(fails), fails)
    sys.exit(1)
print("=== CHASE TEST: ALL PASS ===")