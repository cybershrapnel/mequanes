#!/usr/bin/env python3
"""runnercheck.py — verify runner.nes renders + responds to input (nesemu).

Checks:
  * player (white), obstacle (red), life (blue) pixels are present
  * holding UP / DOWN moves the player sprite (y bbox)
  * obstacles (red) drift left over time
Usage: python tools/runnercheck.py
"""
import sys, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
import nesemu

W, H = 256, 240
ROM = os.path.join(ROOT, "rom", "build", "runner.nes")
OUT = os.path.join(ROOT, "rom", "build", "runnercheck_frames")

WHITE = (255, 255, 255)   # player  ($30)
RED   = (219, 40, 0)      # obstacle($16)
BLUE  = (0, 113, 239)     # life    ($11)
TOL = 10


def bbox(px, target, xmin=0, xmax=W - 1):
    minx, miny, maxx, maxy, n = W, H, -1, -1, 0
    for y in range(H):
        for x in range(xmin, xmax + 1):
            o = (y * W + x) * 3
            r, g, b = px[o], px[o + 1], px[o + 2]
            if abs(r - target[0]) <= TOL and abs(g - target[1]) <= TOL and abs(b - target[2]) <= TOL:
                n += 1
                if x < minx: minx = x
                if x > maxx: maxx = x
                if y < miny: miny = y
                if y > maxy: maxy = y
    return (minx, miny, maxx, maxy, n) if n else None


def run(buttons, nframes=40):
    captured, paths, cpu, bus = nesemu.run(ROM, nframes, OUT, buttons=buttons)
    return captured, cpu


def main():
    # The game boots to TITLE (DTICK lockout 15f) — hold START so every run
    # reaches PLAY, where the player/obstacle/life sprites actually render.
    # START is ignored once in PLAY, so holding it is harmless.
    cap0, cpu = run(0x08, 40)   # START held -> PLAY (player at spawn y=120)
    print("START-held boot: bad opcodes %s" % sorted(hex(b) for b in cpu.bad_ops))
    px = cap0[max(cap0)]
    # player tracked in x<200 only: the score-digit HUD (sprites 7-9, x>=216)
    # is also white and would otherwise pollute the player bbox
    p = bbox(px, WHITE, 0, 200)
    r = bbox(px, RED)
    b = bbox(px, BLUE)
    print("  player(white): %s" % (p,))
    print("  obstacle(red): %s" % (r,))
    print("  life(blue):    %s" % (b,))
    problems = []
    if p is None:
        print("  !! player not found"); problems.append("player")
    if r is None:
        print("  !! no obstacle found"); problems.append("obstacle")
    if b is None:
        print("  !! no life found"); problems.append("life")

    # player movement: hold UP then DOWN (START held to stay in PLAY)
    capU, _ = run(0x18, 40)   # nesemu bit4 = Up  (+ bit3 START to reach PLAY)
    capD, _ = run(0x28, 40)   # nesemu bit5 = Down (+ bit3 START)
    pxU = capU[max(capU)]
    pxD = capD[max(capD)]
    pU = bbox(pxU, WHITE, 0, 200)
    pD = bbox(pxD, WHITE, 0, 200)
    print("  hold UP   player y: %s" % (pU[1] if pU else None,))
    print("  hold DOWN player y: %s" % (pD[1] if pD else None,))
    if p and pU and pD:
        moved_up = pU[1] < p[1]
        moved_down = pD[3] > p[3] or pD[1] > p[1]
        print("  UP moves up: %s   DOWN moves down: %s" % (moved_up, moved_down))
        if not moved_up:
            problems.append("UP-no-move")
        if not moved_down:
            problems.append("DOWN-no-move")
    else:
        problems.append("movement-bbox-missing")

    # obstacle drift: red bbox left edge should decrease over 20 frames
    capA, _ = run(0x08, 20)
    capB, _ = run(0x08, 40)
    rA = bbox(capA[max(capA)], RED)
    rB = bbox(capB[max(capB)], RED)
    if rA and rB:
        print("  red left edge frame20=%d frame40=%d (drift left: %s)"
              % (rA[0], rB[0], rB[0] < rA[0]))
        if not rB[0] < rA[0]:
            problems.append("no-drift")
    else:
        problems.append("drift-bbox-missing")
    print()
    if problems:
        print("=== RUNNERCHECK: FAIL (%d) ===" % len(problems), problems)
        sys.exit(1)
    print("=== RUNNERCHECK: ALL PASS ===")


if __name__ == "__main__":
    main()