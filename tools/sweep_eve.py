# tools/sweep_eve.py — run the full EVE nesemu regression suite, report per-test
# verdict + a final pass/fail count.  Exits 0 only if every test passes.
import subprocess, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
TESTS = ["test_eve_combat", "test_eve_hp", "test_eve_waves", "test_eve_walk",
         "test_eve_laser", "test_eve_bomb", "test_eve_madness", "test_eve_score",
         "test_eve_outfit", "test_eve_heartdrop", "test_eve_levelup", "test_eve_boss",
         "test_eve_save", "test_eve_save_persist", "test_eve_overworld",
         "test_eve_map", "test_eve_scroll", "test_eve_scroll_enemy", "test_eve_scroll_heart", "test_eve_scroll_coins", "test_eve_scroll_spring", "test_eve_scroll_treasure", "test_eve_autopilot", "test_eve_music", "test_eve_shake",
         "verify_eve_walk_render", "render_eve_sky", "render_eve_hearts",
         "render_eve_gameover"]
passed, failed = [], []
for t in TESTS:
    path = os.path.join(ROOT, "tools", t + ".py")
    try:
        r = subprocess.run(["python", path], cwd=ROOT, capture_output=True,
                           text=True, timeout=240)
        last = [l for l in r.stdout.strip().splitlines() if l.strip()]
        verdict = last[-1].strip() if last else "(no output)"
        ok = r.returncode == 0
    except subprocess.TimeoutExpired:
        verdict, ok = "TIMEOUT", False
    (passed if ok else failed).append(t)
    print(("PASS" if ok else "FAIL"), t, "->", verdict, flush=True)
print("\n=== EVE SWEEP: %d/%d passed ===" % (len(passed), len(TESTS)))
if failed:
    print("FAILED:", failed)
sys.exit(0 if not failed else 1)