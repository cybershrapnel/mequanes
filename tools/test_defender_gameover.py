# tools/test_defender_gameover.py — losing all lives shows the GAME OVER card,
# hides every sprite (including invader 2), and A restarts a fresh run with the
# card cleared.  Card presence/clearing is checked against the exact nametable
# tiles RenderGameOver/ClearGameOver write.
# Run:  python tools/test_defender_gameover.py
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from nesdiag import NesSession

ROM = os.path.join(ROOT, "rom", "build", "defender.nes")

# defender ZP
P_X=0x0F; P_Y=0x10
BOMB_X=0x19; BOMB_Y=0x1A; BOMB_ON=0x1B
LIVES=0x1C; GSTATE=0x1D; BLINK=0x21
BTN_A=0x01; BTN_START=0x08

# nametable cells + tile ids for the card (verified against v9)
GO_ADDR, GO_TILES = 0x218B, [0x1B,0x18,0x1C,0x11,0x00,0x1D,0x1E,0x11,0x14]  # GAME OVER
PA_ADDR, PA_TILES = 0x21EC, [0x15,0x14,0x11,0x16,0x16,0x00,0x18]            # PRESS A

s = NesSession(ROM)
fails = []
def check(name, got, exp):
    ok = (got == exp)
    print(("PASS" if ok else "FAIL"), name, "-> got", got, "exp", exp)
    if not ok:
        fails.append(name)

def hit_ship():
    # make the ship vulnerable + plant a bomb on it -> exactly one life lost
    s.poke(BLINK, 0)
    s.poke(BOMB_ON, 1)
    s.poke(BOMB_X, s.zp(P_X))
    s.poke(BOMB_Y, s.zp(P_Y))
    s.run(1)

# boot -> play
s.run(30)
s.run(6, input_fn=lambda f: BTN_START)
check("in PLAY", s.zp(GSTATE), 0)
check("starts with 3 lives", s.zp(LIVES), 3)

# lose all 3 lives -> game over
hit_ship()   # 3 -> 2
hit_ship()   # 2 -> 1
hit_ship()   # 1 -> 0 -> game over
check("lives exhausted (LIVES=0)", s.zp(LIVES), 0)
check("game over state (GSTATE=1)", s.zp(GSTATE), 1)

# every sprite hidden on game over (ship, E1, bomb, E2)
check("ship hidden", s.sprite(0)["y"], 255)
check("invader 1 hidden", s.sprite(2)["y"], 255)
check("bomb hidden", s.sprite(3)["y"], 255)
check("invader 2 hidden", s.sprite(4)["y"], 255)

# GAME OVER + PRESS A cards drawn (exact tiles)
check("GAME OVER card drawn", s.nt_range(GO_ADDR, 9), GO_TILES)
check("PRESS A card drawn", s.nt_range(PA_ADDR, 7), PA_TILES)

# A restarts: fresh run, cards cleared
s.run(2, input_fn=lambda f: BTN_A)
check("A restarts (GSTATE=0)", s.zp(GSTATE), 0)
check("restart resets LIVES=3", s.zp(LIVES), 3)
check("restart clears GAME OVER card", s.nt_range(GO_ADDR, 9), [0]*9)
check("restart clears PRESS A card", s.nt_range(PA_ADDR, 7), [0]*7)

print()
print("RESULT:", "ALL PASS" if not fails else ("FAILS: " + ", ".join(fails)))
sys.exit(1 if fails else 0)