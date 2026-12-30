# tools/eve_autopilot.py — a structured-state HEURISTIC autopilot for the EVE
# scroll stage.  No learning: it reads terrain-ahead + enemy from the env's
# structured observation and jumps pits / whips the crawler with classical logic.
#
# Two roles: (1) the immediate fix for brittle scripted tests (the FCEUX probe's
# feedback-jump gets stuck at the col-12 pit; this reads the actual terrain and
# jumps reliably), and (2) the "classical AI" baseline (cf. SethBling's if-else
# MarIO) that the neuroevolution agent (eve_agent.py) is measured against.
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from eve_env import EveScrollEnv

# action indices (see eve_env.ACTIONS): 1=RIGHT  2=RIGHT|A  4=RIGHT|B
RUN, JUMP, WHIP = 1, 2, 4


def decide(obs):
    """Classical controller: pit-jump + enemy-whip from structured state."""
    grounded = obs[1] >= 0.5
    enemy_rel = obs[4]
    enemy_dead = obs[5] >= 0.5
    terrain = obs[6:]                       # 8 samples; 1.0 == pit column
    pit_idx = next((i for i, t in enumerate(terrain) if t >= 0.9), 99)
    if grounded:
        # Jump when a pit is 1-2 columns ahead: the ~32px jump arc then clears
        # the 16px pit and lands past it (jumping at idx>=3 lands IN the pit).
        if pit_idx in (1, 2):
            return JUMP
        if (not enemy_dead) and 0.0 <= enemy_rel <= 0.8:
            return WHIP                     # crawler in reach -> whip it
    return RUN


def run(start_px=40, max_steps=400, verbose=True):
    env = EveScrollEnv()
    obs = env.reset(start_px)
    info = {"px": start_px, "hp": 3, "gs": 5}
    for i in range(max_steps):
        a = decide(obs)
        obs, r, done, info = env.step(a)
        if verbose and i % 25 == 0:
            print(f"  f{i:3d}: px={info['px']:3d} hp={info['hp']} act={a} done={done}")
        if done:
            break
    return env, info


if __name__ == "__main__":
    print("=== heuristic autopilot, start_px=80 (pit at 104-119) ===")
    env, info = run(start_px=80, max_steps=120)
    print(f"best_px={env.best_px}  cleared_pit(>130)={env.best_px > 130}  "
          f"final hp={info['hp']} gs={info['gs']}")
    print()
    print("=== heuristic autopilot, start_px=40 (full trail) ===")
    env2, info2 = run(start_px=40, max_steps=300)
    print(f"best_px={env2.best_px}  reached_treasure={env2.cleared}  "
          f"final hp={info2['hp']} gs={info2['gs']}")