#!/usr/bin/env python3
"""ramtools.py — live NES memory tool: cheat-search, watch, freeze, poke.

The "change a game while it's playing" toolkit, on top of nesemu (inspired by
FCEUX's RAM Search / RAM Watch / freeze cheat-engine and Cheat-Engine-style
value search):

  * search / refine — value search over RAM.  Scan for a value, let the game
    change it, then refine (eq / ne / gt / lt / changed / unchanged /
    increased / decreased) to narrow to the address you care about (lives,
    score, ammo, timers, ...).
  * freeze — force-write a byte EVERY frame (the cheat engine): infinite lives,
    frozen meters.  This is how you change a running game to learn what an
    address does.
  * watch / poke — inspect and edit live RAM.

Library use (the iterative cheat-search lives here):
    from ramtools import RamTools
    rt = RamTools("rom/build/defender.nes")
    rt.run(6, input_fn=lambda f: 0x08)        # hold Start -> gameplay
    cands = rt.search(3)                      # find RAM bytes == 3 (lives)
    rt.run(120)                               # let the game run / take hits
    cands = rt.refine(cands, "decreased")     # keep the ones that went down
    rt.freeze(cands[0], 3)                    # now lives can't drop

CLI use (single operations):
    python tools/ramtools.py <rom> --frames 60 --search 3
    python tools/ramtools.py <rom> --frames 300 --freeze 0x1C=3 --watch 0x1C
    python tools/ramtools.py <rom> --poke 0x1C=1 --frames 60 --watch 0x1C
"""
import sys, os, argparse
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nesdiag import NesSession


class RamTools:
    """Live RAM manipulation on a running nesemu session."""

    def __init__(self, rom, session=None):
        self.s = session if session is not None else NesSession(rom)
        self.frozen = {}          # addr -> value, re-written every frame
        self.snap = None          # last snapshot (for changed/unchanged/...)

    # ---- execution (freezes re-applied every instruction) ----
    def _apply_freezes(self):
        for a, v in self.frozen.items():
            self.s.bus.ram[a] = v

    def run(self, nframes, input_fn=None):
        target = self.s.frame + nframes
        while self.s.frame < target:
            self.s._frame(input_fn(self.s.frame) if input_fn else 0)
            self._apply_freezes()

    # ---- cheat search ----
    def search(self, value):
        """All RAM bytes == value.  Snapshots RAM for later refine()."""
        self.snap = bytearray(self.s.ram)
        return [a for a in range(len(self.s.ram)) if self.s.ram[a] == value]

    def refine(self, cands, mode, value=None):
        """Filter candidates after the game has run.  Modes:
        eq/ne/gt/lt (vs `value`), changed/unchanged/increased/decreased
        (vs the snapshot taken at the last search/refine)."""
        snap = self.snap if self.snap is not None else bytearray(len(self.s.ram))
        out = []
        for a in cands:
            v = self.s.ram[a]
            if   mode == "eq"        and v == value:            out.append(a)
            elif mode == "ne"        and v != value:            out.append(a)
            elif mode == "gt"        and v >  value:            out.append(a)
            elif mode == "lt"        and v <  value:            out.append(a)
            elif mode == "changed"   and v != snap[a]:          out.append(a)
            elif mode == "unchanged" and v == snap[a]:          out.append(a)
            elif mode == "increased" and v >  snap[a]:          out.append(a)
            elif mode == "decreased" and v <  snap[a]:          out.append(a)
        self.snap = bytearray(self.s.ram)
        return out

    # ---- watch / edit ----
    def watch(self, addrs):
        return [(a, self.s.ram[a]) for a in addrs]

    def freeze(self, addr, value):
        self.frozen[addr] = value & 0xFF
        self.s.bus.ram[addr] = value & 0xFF

    def unfreeze(self, addr):
        self.frozen.pop(addr, None)

    def poke(self, addr, value):
        self.s.bus.ram[addr] = value & 0xFF


def _av(s):
    a, v = s.split("=")
    return int(a.strip(), 0), int(v.strip(), 0)


def main():
    ap = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("rom")
    ap.add_argument("--frames", type=int, default=5)
    ap.add_argument("--hold", type=lambda x: int(x, 0), default=0,
                    help="nesemu joy1 button mask held every frame")
    ap.add_argument("--search", type=lambda x: int(x, 0), default=None)
    ap.add_argument("--freeze", action="append", default=[], metavar="ADDR=VAL")
    ap.add_argument("--unfreeze", action="append", default=[], metavar="ADDR")
    ap.add_argument("--poke", action="append", default=[], metavar="ADDR=VAL")
    ap.add_argument("--watch", default=None, metavar="ADDR[,ADDR]")
    a = ap.parse_args()

    rt = RamTools(a.rom)
    for fz in a.freeze:
        addr, val = _av(fz); rt.freeze(addr, val)
    for pk in a.poke:
        addr, val = _av(pk); rt.poke(addr, val)
    rt.run(a.frames, input_fn=lambda f: a.hold)

    if a.search is not None:
        c = rt.search(a.search)
        print("search %d: %d candidate(s): %s" % (
            a.search, len(c), " ".join("$%04X" % x for x in c[:48])))
    for uf in a.unfreeze:
        rt.unfreeze(int(uf, 0))
    if a.watch:
        for addr, v in rt.watch([int(x, 0) for x in a.watch.split(",")]):
            print("  $%04X = $%02X (%d)" % (addr, v, v))
    if a.freeze:
        print("frozen: %s" % (" ".join("$%04X=$%02X" % (k, v)
              for k, v in rt.frozen.items()) or "none"))


if __name__ == "__main__":
    main()