# tools/test_runner.py — DODGE (runner.nes) regression suite (nesemu).
# Covers: boot/title, START->play, ZP init-map proof, UP/DOWN movement +
# clamps, obstacle streaming, dodge scoring, difficulty ramp (SPEED), hit ->
# life loss, invuln grace, game-over, win at WIN_SCORE, end->title reset, no
# bad opcodes.  Run:
#   python tools/test_runner.py
#
# ZP map: nes.cfg ZEROPAGE @ $0002, 26 bytes ("ZP is full"), derived from the
# .res layout and VERIFIED at runtime by the init-map checks + the $0300-$030B
# probe mirrors the ROM writes every frame.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "runner.nes")

# ---- ZP ----
FRAME=0x02; PAD=0x03; TMP=0x04; PLAYER_Y=0x05; SCROLL_X=0x06
SCORE=0x07; SCORE_HI=0x08; D_ONES=0x09; D_TENS=0x0A; D_HUND=0x0B
LIVES=0x0C; GAME_OVER=0x0D; RNG=0x0E; INVULN=0x0F; SPEED=0x10; DTICK=0x11
OBSX=0x12; OBSY=0x15; VY=0x18; GAME_STATE=0x1B
# ---- probe mirrors (written every frame by _commit / MAIN) ----
M_SCORE=0x0300; M_LIVES=0x0301; M_GAMEOVER=0x0302; M_PLAYER_Y=0x0303
M_OBS0_X=0x0304; M_OBS0_Y=0x0305; M_SPEED=0x0306; M_SCORE_HI=0x0307
M_STATE_LATE=0x0308; M_STATE=0x0309; M_DTICK=0x030A; M_FRAME=0x030B

# ---- nesemu joy1 bits (read order A,B,Sel,Start,Up,Down,Left,Right) ----
UP=0x10; DOWN=0x20; START=0x08

ST_TITLE=0; ST_PLAY=1; ST_OVER=2; ST_WIN=3
PLAYER_X0=24; PLAYER_Y0=120; WIN_SCORE=100

fails = []
sessions = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

def boot(n=30):
    s = NesSession(ROM); sessions.append(s); s.run(n); return s

def to_play():
    """Boot, hold START through the title lockout (15f), land in ST_PLAY."""
    s = boot()
    s.run(40, lambda f: START)
    return s

def safe_obs(s):
    """Park all three obstacles mid-screen, no drift: no dodges, no hits."""
    for i, x in enumerate((100, 150, 200)):
        s.poke(OBSX + i, x)
        s.poke(OBSY + i, 120)
        s.poke(VY + i, 0)

# ---- 1. boot -> title ----
s = boot()
check("boot -> ST_TITLE", s.zp(GAME_STATE), ST_TITLE)
check("title: $0308 LATE mirror agrees", s.zp(M_STATE_LATE), ST_TITLE)
check("title: $0309 dispatcher mirror agrees", s.zp(M_STATE), ST_TITLE)

# ---- 2. START -> play + ZP init-map proof (ZP == mirror) ----
s = to_play()
check("START -> ST_PLAY", s.zp(GAME_STATE), ST_PLAY)
check("init: PLAYER_Y ZP==mirror", s.zp(PLAYER_Y), s.zp(M_PLAYER_Y))
check("init: PLAYER_Y = 120", s.zp(PLAYER_Y), PLAYER_Y0)
check("init: LIVES ZP==mirror", s.zp(LIVES), s.zp(M_LIVES))
check("init: LIVES = 3", s.zp(LIVES), 3)
check("init: SCORE ZP==mirror", s.zp(SCORE), s.zp(M_SCORE))
check("init: SPEED ZP==mirror", s.zp(SPEED), s.zp(M_SPEED))
check("init: SPEED = 2", s.zp(SPEED), 2)
check("init: DTICK ZP==mirror", s.zp(DTICK), s.zp(M_DTICK))

# ---- 3. UP/DOWN movement + clamps ----
s = to_play(); safe_obs(s)
s.run(20, lambda f: UP)
check("hold UP: PLAYER_Y 120->100", s.zp(PLAYER_Y), 100)
s.run(10, lambda f: DOWN)
check("hold DOWN: PLAYER_Y 100->110", s.zp(PLAYER_Y), 110)
s.poke(PLAYER_Y, 3)
s.run(5, lambda f: UP)
check("UP clamps at 0", s.zp(PLAYER_Y), 0)
s.poke(PLAYER_Y, 230)
s.run(10, lambda f: DOWN)
check("DOWN clamps at 232", s.zp(PLAYER_Y), 232)

# ---- 4. obstacle stream: OBSX decreases by SPEED/frame ----
s = to_play(); safe_obs(s)
s.poke(OBSX, 160)
before = s.zp(OBSX)
s.run(5)
check("obstacles stream left 5f: -5*SPEED", s.zp(OBSX), before - 5 * s.zp(SPEED))

# ---- 5. dodge: obstacle exits left -> +1 score, respawn right ----
s = to_play(); safe_obs(s)
s.poke(DTICK, 0)         # clean ramp counter (game inits DTICK=2)
s.poke(OBSX, 1)          # < SPEED -> dodges this tick
s.run(1)
check("dodge: SCORE +1", s.zp(SCORE), 1)
check("dodge: SCORE mirror agrees", s.zp(SCORE), s.zp(M_SCORE))
check("dodge: D_ONES odometer = 1", s.zp(D_ONES), 1)
check("dodge: DTICK = 1", s.zp(DTICK), 1)
check("dodge: obstacle respawned right (248)", s.zp(OBSX), 248)

# ---- 6. difficulty ramp: 5 dodges -> SPEED 2->3 ----
s = to_play(); safe_obs(s)
s.poke(DTICK, 0)         # clean ramp counter (game inits DTICK=2)
for _ in range(5):
    s.poke(OBSX, 1)
    s.run(1)
check("ramp: 5 dodges -> SPEED = 3", s.zp(SPEED), 3)
check("ramp: SPEED mirror agrees", s.zp(SPEED), s.zp(M_SPEED))
check("ramp: DTICK reset to 0", s.zp(DTICK), 0)

# ---- 7. hit: obstacle overlaps player -> life lost + invuln ----
s = to_play(); safe_obs(s)
s.poke(OBSX, PLAYER_X0); s.poke(OBSY, s.zp(PLAYER_Y)); s.poke(VY, 0); s.poke(INVULN, 0)
s.run(1)
check("hit: LIVES 3->2", s.zp(LIVES), 2)
check("hit: LIVES mirror agrees", s.zp(LIVES), s.zp(M_LIVES))
check("hit: INVULN = 60", s.zp(INVULN), 60)
check("hit: still ST_PLAY", s.zp(GAME_STATE), ST_PLAY)

# ---- 8. invuln grace: second hit during grace costs no life ----
s.poke(OBSX, PLAYER_X0); s.poke(OBSY, s.zp(PLAYER_Y)); s.poke(VY, 0)
s.run(1)
check("grace: LIVES unchanged during INVULN", s.zp(LIVES), 2)

# ---- 9. game over: last life lost -> ST_OVER ----
s = to_play(); safe_obs(s)
s.poke(LIVES, 1); s.poke(OBSX, PLAYER_X0); s.poke(OBSY, s.zp(PLAYER_Y)); s.poke(VY, 0); s.poke(INVULN, 0)
s.run(1)
check("game over: LIVES = 0", s.zp(LIVES), 0)
check("game over: GAME_OVER flag = 1", s.zp(GAME_OVER), 1)
check("game over: GAME_OVER mirror agrees", s.zp(GAME_OVER), s.zp(M_GAMEOVER))
check("game over: state ST_OVER", s.zp(GAME_STATE), ST_OVER)
check("game over: $0308 LATE mirror = ST_OVER", s.zp(M_STATE_LATE), ST_OVER)

# ---- 10. win: SCORE reaches WIN_SCORE -> ST_WIN ----
s = to_play(); safe_obs(s)
s.poke(SCORE, WIN_SCORE); s.poke(SCORE_HI, 0)
s.run(1)
check("win: state ST_WIN", s.zp(GAME_STATE), ST_WIN)
check("win: $0308 LATE mirror = ST_WIN", s.zp(M_STATE_LATE), ST_WIN)
check("win: jingle armed (SCORE+1 = 22)", s.zp(SCORE_HI), 22)
# (no mirror check here: _commit ran before to_win armed the jingle, so $0307 lags at 0)

# ---- 11. end screen -> START -> title reset ----
# Hold START just long enough to clear the end-screen lockout (15f) and trigger
# RESET, then release before the title lockout can bounce back into PLAY.
_t11 = s.frame
s.run(50, lambda f: START if (f - _t11) < 20 else 0)
check("end->title: START resets to ST_TITLE", s.zp(GAME_STATE), ST_TITLE)
check("end->title: LIVES reinit = 3", s.zp(LIVES), 3)

# ---- 12. no bad opcodes in any session ----
bad = sorted({"%02X" % b for s in sessions for b in s.cpu.bad_ops})
check("no bad opcodes (all sessions)", bad, [])

print()
if fails:
    print("=== RUNNER TEST: FAIL (%d) ===" % len(fails), fails)
    sys.exit(1)
print("=== RUNNER TEST: ALL PASS ===")
