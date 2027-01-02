# tools/sweep_all.py — WHOLE-PROJECT regression runner for mequanes.
# Builds every game and runs its regression sweep, then prints one combined
# verdict.  Exits 0 only if EVERY build AND EVERY sweep passes.  This is the
# single-command health check for the AI ROM maker pipeline — and the fastest
# way to verify a fresh clone on another machine.
#
# Usage:
#   python tools/sweep_all.py                # build + sweep all six games
#   python tools/sweep_all.py --only runner  # just one game
#   python tools/sweep_all.py --list         # show the game list, then exit
#   python tools/sweep_all.py --no-build     # skip builds (sweep existing ROMs)
#
# Per-game detail is captured; a one-line verdict prints as each game finishes
# and the FULL output of any failing game is dumped so it stays diagnosable.
import subprocess, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
PY = sys.executable or "python"

# (game, sweep_script).  game == rom/src/<game>.nes.asm == rom/build/<game>.nes
GAMES = [
    ("eve",      "sweep_eve"),
    ("defender", "sweep_defender"),
    ("breakout", "sweep_breakout"),
    ("platform", "sweep_platform"),
    ("runner",   "sweep_runner"),
    ("chase",    "sweep_chase"),
]

BUILD_TIMEOUT = 120
SWEEP_TIMEOUT = 600


def run(cmd, timeout):
    """Run a command; return (rc, last_stdout_line, stdout, stderr)."""
    try:
        r = subprocess.run(cmd, cwd=ROOT, capture_output=True,
                           text=True, timeout=timeout)
        lines = [l for l in r.stdout.strip().splitlines() if l.strip()]
        return r.returncode, (lines[-1].strip() if lines else "(no output)"), r.stdout, r.stderr
    except subprocess.TimeoutExpired:
        return 124, "TIMEOUT", "", ""


def main(argv):
    args = argv[1:]
    if "--list" in args:
        print("games (build name -> sweep script):")
        for g, s in GAMES:
            print("  %-9s -> tools/%s.py" % (g, s))
        return 0

    no_build = "--no-build" in args
    only = None
    if "--only" in args:
        i = args.index("--only")
        if i + 1 >= len(args):
            print("--only needs a game name"); return 2
        only = args[i + 1]

    games = [(g, s) for (g, s) in GAMES if only is None or g == only]
    if only and not games:
        print("unknown game: %s | known: %s" % (only, [g for g, _ in GAMES]))
        return 2

    print("=== MEQUANES WHOLE-PROJECT REGRESSION ===")
    print("games: %s%s" % (", ".join(g for g, _ in games),
                           "   (build SKIPPED)" if no_build else ""))
    print()

    results = []
    for g, s in games:
        # ---- build ----
        if no_build:
            build_ok, build_detail = True, "(skipped)"
        else:
            rc, verdict, out, err = run([PY, os.path.join("tools", "mk.py"), "build", g],
                                        BUILD_TIMEOUT)
            build_ok = (rc == 0)
            build_detail = verdict if build_ok else verdict
        # ---- sweep ----
        rc, verdict, out, err = run([PY, os.path.join("tools", s + ".py")], SWEEP_TIMEOUT)
        sweep_ok = (rc == 0)
        ok = build_ok and sweep_ok
        results.append((g, ok, build_ok, build_detail, sweep_ok, verdict, out, err))
        print("[%s] %-9s build=%-4s sweep: %s"
              % ("PASS" if ok else "FAIL", g, "OK" if build_ok else "FAIL", verdict),
              flush=True)
        if not ok:
            if not build_ok:
                print("  --- build output ---")
                print(out or "(none)")
                if err.strip():
                    print(err)
            if not sweep_ok:
                print("  --- sweep output ---")
                print(out or "(none)")
                if err.strip():
                    print(err)
            print(flush=True)

    print("=== SUMMARY ===")
    n_ok = 0
    for (g, ok, build_ok, bv, sweep_ok, verdict, out, err) in results:
        n_ok += 1 if ok else 0
        print("  %-9s %s" % (g, "GREEN" if ok else
              "RED  (build=%s sweep=%s)" % ("OK" if build_ok else "FAIL",
                                            "PASS" if sweep_ok else "FAIL")))
    n = len(results)
    print("\n=== WHOLE-PROJECT: %d/%d games green ===" % (n_ok, n))
    if n_ok == n:
        print("ALL GAMES GREEN")
        return 0
    print("FAILING:", [g for (g, ok, *_ ) in results if not ok])
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
