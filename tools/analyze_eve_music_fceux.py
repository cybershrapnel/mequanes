# tools/analyze_eve_music_fceux.py — FCEUX sign-off for the M10 three-song music.
# Parses probe_fceux_music.txt: TITLE + HUB play song 0 (overworld theme), ARENA
# plays song 1 (combat theme), BOSS plays song 2 (boss theme).  Every audible
# square2 sample in a phase must match that phase's expected note set; the boss
# must contain Ab4 415.3 Hz (the song-2 marker, absent from songs 0/1); MUSIC_MODE
# must be 0/0/1/2 for title/hub/arena/boss.
# Song 0: A3 B3 C4 D4 E4 G4 A4.  Song 1: A3 C4 D4 E4 F4.  Song 2: + Ab4.
import sys, os, re
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, ".."))
BUILD = os.path.join(ROOT, "rom", "build")
SONG0 = [220.0, 246.9, 261.6, 293.7, 329.6, 392.0, 440.0]
SONG1 = [220.0, 261.6, 293.7, 329.6, 349.2]
SONG2 = [220.0, 246.9, 261.6, 293.7, 329.6, 349.2, 415.3, 440.0]
TOL = 3.0

log = open(os.path.join(BUILD, "probe_fceux_music.txt")).read()

def state(name):
    m = re.search(name + r" GS=(\d+) MODE=(\d+) MUSIC_ON=(\d+)", log)
    return tuple(int(x) for x in m.groups()) if m else (-1, -1, -1)

def phase(prefix, expected):
    obs = []
    for note, mode, v, f in re.findall(
            prefix + r" \d+ note=(\d+) mode=(\d+) vol=(\S+) freq=(\S+)", log):
        if v != "nil" and f != "nil":
            vf, ff = float(v), float(f)
            if vf > 0 and ff > 0:
                obs.append(ff)
    matched = [h for h in obs if any(abs(h - e) <= TOL for e in expected)]
    distinct = sorted(set(round(h) for h in obs))
    return obs, matched, distinct

t_gs, t_mode, t_on = state("TITLE")
h_gs, h_mode, h_on = state("HUB")
a_gs, a_mode, a_on = state("ARENA")
b_gs, b_mode, b_on = state("BOSS")
t_obs, t_match, t_dist = phase("T", SONG0)
h_obs, h_match, h_dist = phase("H", SONG0)
a_obs, a_match, a_dist = phase("A", SONG1)
b_obs, b_match, b_dist = phase("B", SONG2)
has_ab4 = any(abs(h - 415.3) <= TOL for h in b_obs)   # song-2 marker

print("TITLE: GS=%d MODE=%d(0) ON=%d(1) samples=%d matched=%d distinct=%s" % (t_gs, t_mode, t_on, len(t_obs), len(t_match), t_dist))
print("HUB:   GS=%d MODE=%d(0) ON=%d(1) samples=%d matched=%d distinct=%s" % (h_gs, h_mode, h_on, len(h_obs), len(h_match), h_dist))
print("ARENA: GS=%d MODE=%d(1) ON=%d(1) samples=%d matched=%d distinct=%s" % (a_gs, a_mode, a_on, len(a_obs), len(a_match), a_dist))
print("BOSS:  GS=%d MODE=%d(2) ON=%d(1) samples=%d matched=%d distinct=%s Ab4=%s" % (b_gs, b_mode, b_on, len(b_obs), len(b_match), b_dist, has_ab4))

ok = (t_gs == 0 and t_mode == 0 and t_on == 1
      and len(t_obs) >= 15 and len(t_match) == len(t_obs) and len(t_dist) >= 3
      and h_gs == 2 and h_mode == 0 and h_on == 1
      and len(h_obs) >= 15 and len(h_match) == len(h_obs) and len(h_dist) >= 3
      and a_gs == 1 and a_mode == 1 and a_on == 1
      and len(a_obs) >= 15 and len(a_match) == len(a_obs) and len(a_dist) >= 3
      and b_gs == 1 and b_mode == 2 and b_on == 1
      and len(b_obs) >= 15 and len(b_match) == len(b_obs) and len(b_dist) >= 3
      and has_ab4)
print("RESULT:", "FCEUX MUSIC OK" if ok else "FCEUX MUSIC ISSUE")
sys.exit(0 if ok else 1)