#!/usr/bin/env python3
"""
mequanes ROM toolkit — one command per step, or `all` for the full loop.

  python tools/mk.py new   <name>        scaffold rom/src/<name>.nes.asm from template
  python tools/mk.py build <name>        ca65 + ld65 -> rom/build/<name>.nes
  python tools/mk.py check <name> [N]    render via nesemu.py (N frames, default 40)
  python tools/mk.py fceu  <name>        render via real FCEUX (probe18.lua) + PNG + block map
  python tools/mk.py all   <name> [N]    build + check + fceu

Exit code 0 = success.  Run from anywhere; paths resolve from the repo root.
"""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CA65 = ROOT / "toolchain" / "bin-msvc" / "ca65.exe"
LD65 = ROOT / "toolchain" / "bin-msvc" / "ld65.exe"
CFG = ROOT / "rom" / "src" / "nes.cfg"
TEMPLATE = ROOT / "rom" / "src" / "template.nes.asm"
NESEMU = ROOT / "nesemu.py"
RAW2PNG = ROOT / "tools" / "raw2png.py"
FBMAP = ROOT / "tools" / "fbmap.py"
FCEUX_DIR = ROOT / "emulator" / "vc" / "x64" / "Release"
FCEUX = FCEUX_DIR / "fceux64.exe"
PROBE18 = ROOT / "rom" / "build" / "probe18.lua"
BUILD = ROOT / "rom" / "build"


def die(msg):
    print(f"ERROR: {msg}", file=sys.stderr)
    sys.exit(1)


def _safe_name(name):
    if not name or "/" in name or "\\" in name or ".." in name:
        die(f"invalid ROM name: {name!r} (use a simple file name like 'mygame')")
    return name


def _src(name):
    p = ROOT / "rom" / "src" / f"{name}.nes.asm"
    if not p.exists():
        die(f"{p} not found — create it with: python tools/mk.py new {name}")
    return p


def _nes(name):
    p = BUILD / f"{name}.nes"
    if not p.exists():
        die(f"{p} not found — run: python tools/mk.py build {name}")
    return p


def cmd_new(name):
    _safe_name(name)
    dst = ROOT / "rom" / "src" / f"{name}.nes.asm"
    if dst.exists():
        die(f"{dst} already exists — refusing to overwrite")
    if not TEMPLATE.exists():
        die(f"template not found: {TEMPLATE}")
    text = TEMPLATE.read_text(encoding="utf-8")
    text = text.replace("mequanes TEMPLATE", f"mequanes {name.upper()} (from template)")
    dst.write_text(text, encoding="utf-8")
    print(f"created {dst.relative_to(ROOT)}")
    print(f"next: edit it, then: python tools/mk.py all {name}")


def cmd_build(name):
    s = _src(name)
    obj = BUILD / f"{name}.o"
    nes = BUILD / f"{name}.nes"
    cfgp = ROOT / "rom" / "src" / f"{name}.cfg"   # per-ROM config (e.g. eve.cfg = big ZP)
    if not cfgp.exists():
        cfgp = CFG
    for tool, args in (
        (CA65, [str(s), "-o", str(obj)]),
        (LD65, [str(obj), "-C", str(cfgp), "-o", str(nes)]),
    ):
        if not tool.exists():
            die(f"missing tool: {tool}")
        r = subprocess.run([str(tool)] + args, capture_output=True, text=True)
        if r.returncode != 0:
            if r.stdout:
                print(r.stdout)
            if r.stderr:
                print(r.stderr, file=sys.stderr)
            die(f"{tool.name} failed (exit {r.returncode})")
    print(f"BUILD_OK {nes.relative_to(ROOT)} ({nes.stat().st_size} bytes)")
    return 0


def cmd_check(name, frames=40):
    nes = _nes(name)
    out = BUILD / f"{name}_frames"
    return subprocess.run(
        [sys.executable, str(NESEMU), str(nes), str(frames), str(out)]
    ).returncode


def cmd_fceu(name):
    nes = _nes(name)
    if not FCEUX.exists():
        die(f"FCEUX not found: {FCEUX}")
    if not PROBE18.exists():
        die(f"probe missing: {PROBE18}")
    fb = BUILD / "fbemu.raw"
    if fb.exists():
        fb.unlink()  # never analyze a stale dump
    try:
        r = subprocess.run(
            [str(FCEUX), "-lua", str(PROBE18), str(nes)],
            cwd=str(FCEUX_DIR), capture_output=True, text=True, timeout=180,
        )
    except subprocess.TimeoutExpired:
        die("FCEUX timed out after 180s")
    if not fb.exists():
        die(f"FCEUX run failed (exit {r.returncode}):\n{r.stdout}\n{r.stderr}")
    png = BUILD / f"{name}_fceu.png"
    subprocess.run([sys.executable, str(RAW2PNG), str(fb), str(png)], check=True)
    subprocess.run([sys.executable, str(FBMAP), str(fb)])
    print(f"FCEUX_OK {png.relative_to(ROOT)}")
    return 0


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(2)
    cmd, name = sys.argv[1], _safe_name(sys.argv[2])
    frames = int(sys.argv[3]) if len(sys.argv) > 3 else 40
    if cmd == "new":
        cmd_new(name)
    elif cmd == "build":
        sys.exit(cmd_build(name))
    elif cmd == "check":
        sys.exit(cmd_check(name, frames))
    elif cmd == "fceu":
        sys.exit(cmd_fceu(name))
    elif cmd == "all":
        rc = cmd_build(name)
        if rc == 0:
            rc = cmd_check(name, frames)
        if rc == 0:
            rc = cmd_fceu(name)
        sys.exit(rc)
    else:
        die(f"unknown command: {cmd} (use new / build / check / fceu / all)")


if __name__ == "__main__":
    main()