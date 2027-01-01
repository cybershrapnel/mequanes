#!/usr/bin/env python3
"""iotrace.py — PPU/APU/IO register tracer for mequanes (RE tool).

Complements cpu6502.py (which traces *instructions*) by tracing *I/O*: every
access to the PPU ($2000-$2007), APU ($4000-$4017), OAM DMA ($4014) and
controller ($4016/$4017) registers, with register names.  This is how you see
what a ROM is actually doing with the hardware — scroll writes, palette loads,
sprite-DMA timing, the tones it tries to play — with no disassembly required.

Library:
    from iotrace import IoTracer
    t = IoTracer("rom/build/defender.nes")
    t.run(5)                    # boot 5 frames, capture I/O
    t.recent(40)                # last 40 events, annotated
    t.stats("ppu")              # access counts, PPU only

CLI:
    python tools/iotrace.py <rom> --frames 5 --stats
    python tools/iotrace.py <rom> --frames 2 --filter ppu --limit 60
    python tools/iotrace.py <rom> --frames 3 --filter apu
"""
import sys, os, argparse
from collections import Counter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nesdiag import NesSession

PPU_REG = {0: "PPUCTRL", 1: "PPUMASK", 2: "PPUSTATUS", 3: "OAMADDR",
           4: "OAMDATA", 5: "PPUSCROLL", 6: "PPUADDR", 7: "PPUDATA"}


def annotate(addr):
    a = addr & 0xFFFF
    if 0x2000 <= a < 0x2008:
        return PPU_REG[a & 7]
    if a == 0x4014:
        return "OAMDMA"
    if a == 0x4015:
        return "APU-STATUS"
    if a == 0x4016:
        return "CTRL1"
    if a == 0x4017:
        return "CTRL2"
    if 0x4000 <= a <= 0x4013:
        return "APU"
    return ""


def in_range(addr, filt):
    a = addr & 0xFFFF
    if filt == "ppu":
        return 0x2000 <= a < 0x2008
    if filt == "apu":
        return 0x4000 <= a <= 0x4017
    return 0x2000 <= a <= 0x4017          # "io" = everything


class IoTracer:
    """Trace PPU/APU/IO register accesses on a running nesemu session.

    Patches the session's Bus.read/Bus.write to record every access in
    $2000-$4017.  Capture is always the full IO range; filtering happens at
    read time (recent/stats), so you can re-filter the same capture.
    """

    def __init__(self, rom, session=None, cap=200000):
        self.s = session if session is not None else NesSession(rom)
        self.events = []
        self.cap = cap
        self.filt = "io"
        self._patch()

    def _patch(self):
        bus = self.s.bus
        self._orig_read = bus.read
        self._orig_write = bus.write
        t = self

        def read(a):
            v = t._orig_read(a)
            if 0x2000 <= (a & 0xFFFF) <= 0x4017 and len(t.events) < t.cap:
                t.events.append({"rw": "R", "addr": a & 0xFFFF, "val": v,
                                 "frame": t.s.frame})
            return v

        def write(a, v):
            if 0x2000 <= (a & 0xFFFF) <= 0x4017 and len(t.events) < t.cap:
                t.events.append({"rw": "W", "addr": a & 0xFFFF, "val": v & 0xFF,
                                 "frame": t.s.frame})
            return t._orig_write(a, v)

        bus.read = read
        bus.write = write

    def run(self, nframes, input_fn=None):
        self.s.run(nframes, input_fn=input_fn)
        return self.events

    def clear(self):
        self.events.clear()

    def filter(self, filt):
        self.filt = filt
        return self

    def recent(self, n=40, filt=None):
        filt = filt or self.filt
        return [e for e in self.events if in_range(e["addr"], filt)][-n:]

    def stats(self, filt=None):
        filt = filt or self.filt
        c = Counter()
        for e in self.events:
            if in_range(e["addr"], filt):
                c[(e["rw"], annotate(e["addr"]) or "$%04X" % e["addr"])] += 1
        return c.most_common(32)


def fmt(e):
    name = annotate(e["addr"])
    nm = (" %-10s" % name) if name else "           "
    return "f%-5d %s $%04X%s = $%02X (%d)" % (
        e["frame"], e["rw"], e["addr"], nm, e["val"], e["val"])


def main():
    ap = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("rom")
    ap.add_argument("--frames", type=int, default=5)
    ap.add_argument("--hold", type=lambda x: int(x, 0), default=0)
    ap.add_argument("--filter", choices=["ppu", "apu", "io"], default="io")
    ap.add_argument("--limit", type=int, default=80)
    ap.add_argument("--stats", action="store_true", help="summary counts only")
    a = ap.parse_args()

    t = IoTracer(a.rom).filter(a.filter)
    t.run(a.frames, input_fn=lambda f: a.hold)
    if a.stats:
        print("I/O access counts (%d frames, filter=%s):" % (a.frames, a.filter))
        for (rw, name), n in t.stats(a.filter):
            print("  %s %-12s %d" % (rw, name, n))
    else:
        ev = t.recent(a.limit, a.filter)
        print("%d I/O event(s) shown (of %d captured, filter=%s):"
              % (len(ev), len(t.events), a.filter))
        for e in ev:
            print(" ", fmt(e))


if __name__ == "__main__":
    main()