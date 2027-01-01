# tools/sweep_runner.py — run the full DODGE (runner.nes) nesemu regression
# suite, report per-test verdict + a final pass/fail count.  Exits 0 only if
# every test passes.  Run after ANY runner change.
# Two units: runnercheck.py (pixel/render check — sprites present, UP/DOWN
# movement, obstacle drift) and test_runner.py (41-check logic suite).
# Mirrors sweep_platform.py / sweep_breakout.py.
import subprocess, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
TESTS = ["runnercheck", "test_runner"]
passed, failed = [], []
for t in TESTS:
    path = os.path.join(ROOT, "tools", t + ".py")
    try:
        r = subprocess.run(["python", path], cwd=ROOT, capture_output=True,
                           text=True, timeout=300)
        last = [l for l in r.stdout.strip().splitlines() if l.strip()]
        verdict = last[-1].strip() if last else "(no output)"
        ok = r.returncode == 0
    except subprocess.TimeoutExpired:
        verdict, ok = "TIMEOUT", False
    (passed if ok else failed).append(t)
    print(("PASS" if ok else "FAIL"), t, "->", verdict, flush=True)
print("\n=== RUNNER SWEEP: %d/%d passed ===" % (len(passed), len(TESTS)))
if failed:
    print("FAILED:", failed)
sys.exit(0 if not failed else 1)
