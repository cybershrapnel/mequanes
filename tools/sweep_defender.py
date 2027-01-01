# tools/sweep_defender.py — run the full DEFENDER nesemu regression suite, report
# per-test verdict + a final pass/fail count.  Exits 0 only if every test passes.
import subprocess, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
TESTS = ["test_defender_title", "test_defender_ship", "test_defender_enemies",
         "test_defender_waves", "test_defender_bombs", "test_defender_gameover",
         "test_defender_dive"]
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
print("\n=== DEFENDER SWEEP: %d/%d passed ===" % (len(passed), len(TESTS)))
if failed:
    print("FAILED:", failed)
sys.exit(0 if not failed else 1)