# tools/analyze_eve_shake_fceux.py — sign off the FCEUX screen-shake probe.
# Asserts the shake logic is live on the real emulator (SHAKE_T set on damage and
# counting down, game keeps running) and that both captured frames are valid
# renders (the +/-2px scroll can't corrupt the picture).  The exact pixel offset
# and 12-frame duration are proven cycle-accurately on nesemu (test_eve_shake.py).
import re, sys, os
OUT = "C:/Users/shrap/mequanes/rom/build/"
txt = open(OUT + "probe_fceux_shake.txt").read()
results = []
def check(name, cond, detail=""):
    results.append(bool(cond))
    print(("PASS " if cond else "FAIL ") + name + (("  [" + detail + "]") if detail else ""))

check("no FAIL / NO-DAMAGE markers", ("FAIL" not in txt) and ("NO DAMAGE" not in txt))
m = re.search(r"BASE GS=(\d+) HP=(\d+) SHAKE_T=(\d+)", txt)
check("BASE in arena (GS=1)", m and m.group(1) == "1", m.group(0) if m else "missing")
check("BASE SHAKE_T=0", m and m.group(3) == "0")
m = re.search(r"DAMAGE i=(\d+) HP=(\d+) INVNC=(\d+)", txt)
check("contact damage occurred", m and int(m.group(1)) > 0, m.group(0) if m else "missing")
check("HP dropped below 3", m and int(m.group(2)) < 3)
check("invincibility started", m and int(m.group(3)) > 0)
m = re.search(r"SHAKE_T after damage = (\d+)", txt)
check("SHAKE_T set on damage (11-12)", m and m.group(1) in ("11", "12"), m.group(0) if m else "missing")
m = re.search(r"SHAKE_T drain: ([\d,]+)", txt)
drain = [int(x) for x in m.group(1).split(",")] if m else []
check("drain sequence present", len(drain) > 0)
mono = all(drain[i] >= drain[i + 1] for i in range(len(drain) - 1))
check("SHAKE_T counts down (non-increasing)", mono, str(drain[:6]) + "...")
check("SHAKE_T draining toward 0", drain and drain[-1] <= 5, "end=%s" % (drain[-1] if drain else "?"))
m = re.search(r"AFTER GS=(\d+) HP=(\d+) SHAKE_T=(\d+)", txt)
check("game still running after shake (GS=1)", m and m.group(1) == "1")

# --- captured-frame validity (11-byte header + 256*240*4, A,R,G,B) ---
def load_raw(path):
    d = open(path, "rb").read()
    assert len(d) == 245771, "bad raw size %d for %s" % (len(d), path)
    return d[11:]
check("base frame exists", os.path.exists(OUT + "fb_eve_shake_base.raw"))
check("shake frame exists", os.path.exists(OUT + "fb_eve_shake.raw"))
base = load_raw(OUT + "fb_eve_shake_base.raw")
shake = load_raw(OUT + "fb_eve_shake.raw")
def nonblack(px):
    n = 0
    for i in range(0, len(px), 4):
        if px[i + 1] >= 16 or px[i + 2] >= 16 or px[i + 3] >= 16:
            n += 1
    return n
nb_b = nonblack(base); nb_s = nonblack(shake)
check("base frame has content", nb_b > 10000, "nonblack=%d" % nb_b)
check("shake frame renders fine (has content)", nb_s > 10000, "nonblack=%d" % nb_s)
diff = sum(1 for i in range(0, len(base), 4) if base[i:i + 3] != shake[i:i + 3])
print("INFO  base-vs-shake differing pixels: %d" % diff)

ok = all(results)
print("RESULT:", "FCEUX SHAKE OK" if ok else "FCEUX SHAKE FAIL")
sys.exit(0 if ok else 1)