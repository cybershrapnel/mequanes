#!/usr/bin/env python3
"""memscan.py — scan / watch NES work-RAM while a ROM runs (mequanes RE tool).

Cheat-search-style reverse engineering on nesemu: boot a ROM, run it frame by
frame, then either
  (a) --scan V      find every RAM byte equal to V, or
  (b) --range LO,HI find every RAM byte in [LO, HI], or
  (c) --watch N     diff RAM before/after N frames -> what the running program
                    is actively touching (timers, counters, entity state).
The fastest way to locate lives / score / cooldown / entity state in an unknown
ROM.  Scans nesemu's $0000-$07FF work RAM (zero page, stack, and general RAM).

Usage:
    python tools/memscan.py <rom.nes> --scan 3
    python tools/memscan.py <rom.nes> --range 0,10
    python tools/memscan.py <rom.nes> --watch 120
    python tools/memscan.py <rom.nes> --watch 120 --addr 0x1C
    (add --frames N to pre-run N frames before scanning, --start-hold to hold a
     button; defaults boot to the reset/title state)
"""
import sys, os, argparse
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from nesemu import Bus, CPU, parse_ines, FRAME_CYCLES, VBLANK_START


def boot(path):
    prg, chr_rom, mirror = parse_ines(path)
    bus = Bus(prg, chr_rom, mirror)
    cpu = CPU(bus)
    bus.cpu = cpu
    cpu.reset()
    return bus, cpu


def run_frames(bus, cpu, nframes, buttons=0):
    frame = 0
    cyc = 0
    in_vblank = False
    while frame < nframes:
        bus.ppu.joy1 = buttons
        cost = cpu.step()
        cyc += cost
        if cyc >= FRAME_CYCLES:
            cyc -= FRAME_CYCLES
            frame += 1
        vb = VBLANK_START <= cyc < FRAME_CYCLES
        if vb and not in_vblank:
            if bus.ppu.ctrl & 0x80:
                cpu.nmi_pending = True
        in_vblank = vb
        bus.cyc_in_frame = cyc


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("rom")
    ap.add_argument("--frames", type=int, default=5, help="pre-run frames before scanning")
    ap.add_argument("--scan", type=lambda x: int(x, 0), default=None)
    ap.add_argument("--range", default=None, help="LO,HI")
    ap.add_argument("--watch", type=int, default=None, help="frames to diff over")
    ap.add_argument("--addr", type=lambda x: int(x, 0), default=None,
                    help="restrict --watch to one address")
    ap.add_argument("--hold", type=lambda x: int(x, 0), default=0,
                    help="nesemu joy1 button mask held during the run")
    a = ap.parse_args()

    bus, cpu = boot(a.rom)
    run_frames(bus, cpu, a.frames, a.hold)
    ram = bus.ram
    n = len(ram)

    if a.scan is not None:
        hits = [addr for addr in range(n) if ram[addr] == a.scan]
        print("RAM == %d (0x%02X): %d hit(s)" % (a.scan, a.scan, len(hits)))
        for addr in hits[:64]:
            print("  $%04X = %d" % (addr, ram[addr]))
        if len(hits) > 64:
            print("  ... +%d more" % (len(hits) - 64))
    elif a.range:
        lo, hi = (int(v, 0) for v in a.range.split(","))
        hits = [addr for addr in range(n) if lo <= ram[addr] <= hi]
        print("RAM in [%d,%d]: %d hit(s)" % (lo, hi, len(hits)))
        for addr in hits[:64]:
            print("  $%04X = %d" % (addr, ram[addr]))
        if len(hits) > 64:
            print("  ... +%d more" % (len(hits) - 64))
    elif a.watch:
        before = bytearray(ram[:n])
        run_frames(bus, cpu, a.watch, a.hold)
        after = ram
        if a.addr is not None:
            print("addr $%04X: $%02X -> $%02X (%s)"
                  % (a.addr, before[a.addr], after[a.addr],
                     "CHANGED" if before[a.addr] != after[a.addr] else "stable"))
            return
        changed = [(addr, before[addr], after[addr])
                   for addr in range(n) if before[addr] != after[addr]]
        print("RAM changed over %d frame(s): %d byte(s)" % (a.watch, len(changed)))
        for addr, b0, b1 in changed[:96]:
            print("  $%04X: $%02X -> $%02X" % (addr, b0, b1))
        if len(changed) > 96:
            print("  ... +%d more" % (len(changed) - 96))
    else:
        ap.print_help()
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())