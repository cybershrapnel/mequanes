# tools/test_eve_scroll_enemy.py — M12d scroll-stage enemy (whip + contact).
# The crawler lives at a LEVEL X (E_LX, flat col 18 past the first pit) and
# M12e PATROLS [148,160] (E_LX += E_VX, bouncing at the edges); _scroll_enemy
# (a subroutine _sc_commit jsrs every frame) converts it to screen X
# (E_LX - camera), so the whip-reach / contact math reuses the arena's
# screen-space P_X/E_X patterns verbatim.  B cracks the whip (kill + score);
# contact hurts (HP-1 + 60f invincibility); HP 0 -> game over -> TITLE.
# ZP addresses from the ca65 listing (ZEROPAGE loads at $0002, so actual =
# listing offset + $02).  E_LX/E_DEAD are APPENDED at the very end of ZEROPAGE
# so inserting them never shifts the combat ZP the other tests hardcode:
#   GAME_STATE $0F, E_X $16, E_ALIVE $18, EVE_HP $19, SCORE_ONES $32,
#   SCRL_PX $53(lo)/$54(hi), E_LX $5C, E_DEAD $5D.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE); sys.path.insert(0, ROOT)
from plat_sim import Sim
BTN_START = 0x08; BTN_UP = 0x10; BTN_B = 0x02      # nesemu joy1 bits
GAME_STATE = 0x0F; E_X = 0x16; E_ALIVE = 0x18; E_LX = 0x5C; E_DEAD = 0x5D
EVE_HP = 0x19; SCORE_ONES = 0x32; SCRL_PX = 0x53
CRAWLER_Y = 536                         # $0218 = OAM slot 6 Y byte ($F0 = hidden)
ROM = os.path.join(ROOT, "rom", "build", "eve.nes")

def enter():
    s = Sim(ROM); s.run(30); s.run(3, BTN_START); s.run(5); s.run(3, BTN_UP); s.run(20)
    return s

# --- enemy present + patrolling [148,160], committed to OAM ---
s = enter()
enter_ok = s.rd(GAME_STATE) == 5
present_ok = (s.rd(E_ALIVE) == 1 and s.rd(E_DEAD) == 0
              and 148 <= s.rd(E_LX) <= 160)
oam_ok = s.rd(CRAWLER_Y) != 0xF0                    # crawler sprite visible
# M12e: patrol — E_LX moves over 30 idle frames and stays inside [148,160]
lx_prev = s.rd(E_LX); lx_moved = False; lx_in = True
for _ in range(30):
    s.run(1)
    lx = s.rd(E_LX)
    lx_moved = lx_moved or (lx != lx_prev)
    lx_in = lx_in and (148 <= lx <= 160)
    lx_prev = lx
patrol_ok = lx_moved and lx_in

# --- whip kill: place Eve at level 120 (P_X=120, camera 0); the patrolling
#     enemy (E_X 148-160) stays 28-40px away, inside the 44px reach ---
s.cpu.wr(SCRL_PX, 120); s.cpu.wr(SCRL_PX + 1, 0)
s.run(1)                                            # enemy update: E_X=148, P_X=120
s.run(2, BTN_B)                                     # B tap -> whip -> kill
kill_ok = (s.rd(E_DEAD) == 1 and s.rd(E_ALIVE) == 0 and s.rd(SCORE_ONES) == 1)
killhide_ok = s.rd(CRAWLER_Y) == 0xF0               # crawler hidden after the kill

# --- contact damage: fresh run, Eve placed ON the enemy (level 148) ---
s2 = enter()
hp0 = s2.rd(EVE_HP)
s2.cpu.wr(SCRL_PX, 148); s2.cpu.wr(SCRL_PX + 1, 0)
s2.run(2)                                           # contact -> HP-1 + invincibility
contact_ok = (hp0 == 3 and s2.rd(EVE_HP) == 2)

# --- game over: HP 1 + contact -> 0 -> TITLE ---
s3 = enter()
s3.cpu.wr(EVE_HP, 1)
s3.cpu.wr(SCRL_PX, 148); s3.cpu.wr(SCRL_PX + 1, 0)
s3.run(2)
gameover_ok = s3.rd(GAME_STATE) == 0

# --- exit ---
s.run(3, BTN_START); s.run(5)
exit_ok = s.rd(GAME_STATE) == 2

checks = [
    ("enter scroll stage (state 5)", enter_ok),
    ("enemy present + patrolling (E_ALIVE=1 E_DEAD=0 E_LX 148-160)", present_ok),
    ("crawler committed to OAM (slot6 Y != $F0)", oam_ok),
    ("patrol: E_LX moves, stays in [148,160]", patrol_ok),
    ("whip kill (E_DEAD=1 E_ALIVE=0 SCORE_ONES=1)", kill_ok),
    ("crawler hidden after kill (slot6 Y == $F0)", killhide_ok),
    ("contact damage (HP %d->2)" % hp0, contact_ok),
    ("game over at HP 0 (state 0 = TITLE)", gameover_ok),
    ("exit (START -> state 2)", exit_ok),
]
allok = True
for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
    allok = allok and ok
print("RESULT:", "ENEMY OK" if allok else "ENEMY FAIL")
sys.exit(0 if allok else 1)