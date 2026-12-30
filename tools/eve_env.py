# tools/eve_env.py — EVE scroll-stage environment for self-play / autopilot agents.
#
# Wraps plat_sim (the fast, deterministic nesemu the test sweep uses) as a
# gym-style env.  KEY ADVANTAGE over the Mario-AI projects (SethBling MarIO,
# crAIg, gym-super-mario-bros), which all decode raw 84x84 pixels through a
# slow emulator: EVE's ROM keeps its whole game state in zero-page, so the
# observation is a tiny STRUCTURED vector — exact position/velocity, terrain
# ahead, enemy — not pixels.  Train against this fast sim, then verify the
# winning policy on FCEUX's real PPU (tools/verify_eve_policy.py).
#
# State source (ZP, verified live against the built ROM):
#   P_X $10  P_Y $11  P_VY $12  P_GR $13        Eve's screen pos / vel / grounded
#   SCRL_PX $53/$54   level progress (Eve's X, 0..767)
#   E_LX $5C  E_DEAD $5D   patrolling crawler (level X / destroyed flag)
#   EVE_HP $19  GAME_STATE $0F   (5 = scroll stage)
# Terrain: HILL_PAT[col & 15]; value 5 = a PIT (no ground); surface = 27-height.
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
sys.path.insert(0, HERE)
from plat_sim import Sim

ROM = os.path.join(ROOT, "rom", "build", "eve.nes")

# --- zero-page addresses ---
GAME_STATE = 0x0F
P_X, P_Y, P_VY, P_GR = 0x10, 0x11, 0x12, 0x13
SCRL_PX = 0x53
E_LX, E_DEAD = 0x5C, 0x5D
EVE_HP = 0x19
TRG_GOT = 0x61

# --- terrain table (mirrors the ROM's HILL_PAT) ---
HILL_PAT = [0, 0, 0, 0, 0, 0, 1, 2, 2, 1, 0, 0, 0, 5, 5, 0]
PIT = 5

# --- joypad bits ---
A, B, START, UP, DOWN, LEFT, RIGHT = 0x01, 0x02, 0x08, 0x10, 0x20, 0x40, 0x80

# Discrete action set (focused for this platformer).  Keep it small so the
# agent converges fast; extend later if needed.
ACTIONS = [
    0,            # 0 hold / do nothing
    RIGHT,        # 1 run right
    RIGHT | A,    # 2 run right + jump
    A,            # 3 jump in place
    RIGHT | B,    # 4 run right + whip
    LEFT,         # 5 run left
]
N_ACTIONS = len(ACTIONS)

OBS_DIM = 6 + 8   # eve(4) + progress + enemy(2) ... + 8 terrain-ahead samples


class EveScrollEnv:
    """Gym-style env.  obs = structured state vector; action = index into ACTIONS."""

    def __init__(self, rom=ROM):
        self.rom = rom
        self.s = None
        self.best_px = 0
        self.ep_reward = 0.0
        self.cleared = False

    # -- lifecycle -------------------------------------------------------
    def _enter_scroll(self):
        s = Sim(self.rom)
        s.run(30)                    # title settle
        s.run(3, START); s.run(5)    # -> hub (overworld, GAME_STATE 2)
        s.run(3, UP); s.run(20)      # -> scroll stage (GAME_STATE 5)
        return s

    def reset(self, start_px=40):
        """Enter the scroll stage; optionally teleport Eve to a curriculum start."""
        self.s = self._enter_scroll()
        if start_px != 40:
            self.s.cpu.wr(SCRL_PX, start_px & 0xFF)
            self.s.cpu.wr(SCRL_PX + 1, (start_px >> 8) & 0xFF)
            self.s.cpu.wr(P_GR, 1)
            self.s.cpu.wr(P_Y, 192)
        self.best_px = self.s.rd(SCRL_PX)
        self.ep_reward = 0.0
        self.cleared = False
        return self.observe()

    # -- observation -----------------------------------------------------
    def observe(self):
        s = self.s
        px = s.rd(SCRL_PX) | (s.rd(SCRL_PX + 1) << 8)
        col = px >> 3                              # current level column
        terrain = [HILL_PAT[(col + k) & 15] for k in range(8)]
        ex = s.rd(E_LX)
        return [
            s.rd(P_VY) / 8.0,                      # vertical velocity (-1..1)
            1.0 if s.rd(P_GR) else 0.0,            # grounded
            (s.rd(P_Y) - 192) / 32.0,              # height above the ground line
            px / 768.0,                            # progress through the level
            (ex - px) / 64.0,                      # enemy X relative to Eve
            1.0 if s.rd(E_DEAD) else 0.0,          # enemy destroyed
        ] + [t / 5.0 for t in terrain]             # terrain ahead (5=pit -> 1.0)

    # -- step ------------------------------------------------------------
    def step(self, action):
        s = self.s
        prev_px = s.rd(SCRL_PX) | (s.rd(SCRL_PX + 1) << 8)
        prev_hp = s.rd(EVE_HP)
        prev_py = s.rd(P_Y)
        s.run(1, ACTIONS[action])
        px = s.rd(SCRL_PX) | (s.rd(SCRL_PX + 1) << 8)
        hp = s.rd(EVE_HP)
        gs = s.rd(GAME_STATE)
        py = s.rd(P_Y)

        r = (px - prev_px) * 0.1                   # reward forward progress
        if hp < prev_hp:
            r -= 5.0                               # took a hit
        if py > 210 and prev_py <= 210:
            r -= 3.0                               # just fell into a pit
        if s.rd(TRG_GOT) and not self.cleared:
            self.cleared = True
            r += 50.0                              # stage clear — strictly positive
        if gs == 0 or hp == 0:
            r -= 20.0                              # death — negative (NOT the clear case)
        self.ep_reward += r
        self.best_px = max(self.best_px, px)

        done = (gs != 5) or (hp == 0) or self.cleared
        return self.observe(), r, done, {"px": px, "hp": hp, "gs": gs}