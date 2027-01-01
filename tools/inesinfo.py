#!/usr/bin/env python3
"""inesinfo.py — iNES header inspector + ROM fingerprints (mequanes RE tool).

The first step of any reverse-engineering job is knowing WHAT you have.  This
decodes the 16-byte iNES header — PRG/CHR sizes, mapper number, mirroring,
battery/trainer/four-screen flags — and prints CRC32 (whole file, PRG-only,
CHR-only) plus MD5 and SHA1, so a ROM can be matched against ROM databases
(Zero/No-Intro, Redump, GoodNES) or diffed against another copy to confirm it
is byte-identical before you start tracing it.

Usage:
    python tools/inesinfo.py <rom.nes>
"""
import sys, os, hashlib, zlib


def crc32(b):
    return "%08X" % (zlib.crc32(b) & 0xFFFFFFFF)


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    path = sys.argv[1]
    data = open(path, "rb").read()
    if len(data) < 16 or data[:4] != b"NES\x1a":
        print("ERROR: not an iNES ROM (missing 'NES\\x1a' magic)")
        return 1

    prg_16k, chr_8k = data[4], data[5]
    f6, f7 = data[6], data[7]
    prg_bytes = prg_16k * 16 * 1024
    chr_bytes = chr_8k * 8 * 1024
    trainer = 512 if (f6 & 0x04) else 0

    if f6 & 0x08:
        mirroring = "four-screen (SS)"
    elif f6 & 0x01:
        mirroring = "vertical"
    else:
        mirroring = "horizontal"
    mapper = (f6 >> 4) | ((f7 >> 4) << 4)

    print("File:          %s (%d bytes)" % (os.path.basename(path), len(data)))
    print("PRG ROM:       %d x 16 KiB = %d bytes" % (prg_16k, prg_bytes))
    print("CHR ROM:       %d x  8 KiB = %d bytes" % (chr_8k, chr_bytes))
    print("Mapper:        %d" % mapper)
    print("Mirroring:     %s" % mirroring)
    print("Battery/SAVE:  %s" % ("yes" if (f6 & 0x02) else "no"))
    print("Trainer:       %s" % ("yes" if trainer else "no"))
    print("4-screen VRAM: %s" % ("yes" if (f6 & 0x08) else "no"))
    if f7 & 0x10:
        print("VS Unisystem:        yes")
    if f7 & 0x20:
        print("PlayChoice-10:       yes")

    # split PRG / CHR (skip the trainer if present)
    off = 16 + trainer
    prg = data[off:off + prg_bytes]
    chr_rom = data[off + prg_bytes:off + prg_bytes + chr_bytes]

    print()
    print("CRC32 (file):  %s" % crc32(data))
    print("CRC32 (PRG):   %s" % crc32(prg))
    print("CRC32 (CHR):   %s" % crc32(chr_rom))
    print("MD5:           %s" % hashlib.md5(data).hexdigest())
    print("SHA1:          %s" % hashlib.sha1(data).hexdigest())
    return 0


if __name__ == "__main__":
    sys.exit(main())