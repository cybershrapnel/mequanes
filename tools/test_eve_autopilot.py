# tools/test_eve_autopilot.py — automated playtester regression.  The terrain-aware
# autopilot must be able to COMPLETE the scroll stage start-to-finish (navigate the
# pit, handle the crawler, reach the treasure).  If a future change breaks navigation
# or the treasure/collision logic, this fails the sweep instead of hiding behind a
# render census.  Uses the structured-state env (fast, deterministic).
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from eve_env import EveScrollEnv
from eve_autopilot import decide

def main():
    env = EveScrollEnv()
    obs = env.reset(start_px=40)            # full stage from the scroll entry
    done = False
    steps = 0
    while not done and steps < 220:
        obs, r, done, info = env.step(decide(obs))
        steps += 1
    checks = [
        ("reached the treasure (TRG_GOT)", bool(env.cleared)),
        ("cleared the stage (GAME_STATE 2)", info.get("gs") == 2),
        ("survived (hp > 0)", info.get("hp", 0) > 0),
        ("finished within budget", steps < 220),
    ]
    ok = True
    for name, passed in checks:
        print(("PASS " if passed else "FAIL ") + name)
        ok = ok and passed
    print("  (steps=%d best_px=%d cleared=%s hp=%s gs=%s)"
          % (steps, env.best_px, env.cleared, info.get("hp"), info.get("gs")))
    print("RESULT: AUTOPILOT OK" if ok else "RESULT: AUTOPILOT FAIL")
    sys.exit(0 if ok else 1)

if __name__ == "__main__":
    main()