# tools/eve_music.py — M10 music.  Emits the RODATA melody tables (freq_lo,
# freq_hi, dur_frames per note) for square2 ($4004-$4007) plus the expected
# output frequencies the FCEUX sound.get() analyzer checks against.  Two songs:
# the title/overworld theme (MUS_DATA) and a faster arena/combat theme
# (MUS_ARENA_DATA).  NES pulse: freq_hz = 111860.795 / (curfreq + 1);
# curfreq = (hi<<8)|lo (11-bit).
import math

# A-minor adventure loop (MIDI note, duration in frames @60fps).  ~3.5 s loop.
MELODY = [
    (57,  8),   # A3
    (60,  8),   # C4
    (64,  8),   # E4
    (69, 16),   # A4
    (67,  8),   # G4
    (64,  8),   # E4
    (60, 16),   # C4
    (62, 16),   # D4
    (64,  8),   # E4
    (67,  8),   # G4
    (69, 20),   # A4
    (67,  8),   # G4
    (64,  8),   # E4
    (62, 16),   # D4
    (60, 20),   # C4
    (59,  8),   # B3
    (60, 24),   # C4 (resolve)
]

# A-minor combat loop — faster, driving ostinato (A3-E4 repeated), ~1.7 s loop.
ARENA_MELODY = [
    (57, 5),   # A3
    (64, 5),   # E4
    (57, 5),   # A3
    (64, 5),   # E4
    (65, 5),   # F4
    (64, 5),   # E4
    (60, 5),   # C4
    (64, 5),   # E4
    (57, 5),   # A3
    (60, 5),   # C4
    (62, 5),   # D4
    (64, 5),   # E4
    (65, 6),   # F4
    (64, 6),   # E4
    (60, 6),   # C4
    (62, 6),   # D4
    (64, 8),   # E4
    (57, 8),   # A3
]

# A-minor BOSS theme — faster + more intense than the arena (arpeggiated climb,
# chromatic Ab tension, A4 climax).  ~1.2 s loop.
BOSS_MELODY = [
    (57, 4),   # A3
    (60, 4),   # C4
    (64, 4),   # E4
    (69, 4),   # A4
    (68, 4),   # Ab4 (chromatic tension)
    (69, 4),   # A4
    (64, 4),   # E4
    (60, 4),   # C4
    (59, 4),   # B3
    (62, 4),   # D4
    (65, 4),   # F4
    (68, 4),   # Ab4 (tension)
    (69, 6),   # A4
    (64, 6),   # E4
    (60, 6),   # C4
    (57, 8),   # A3 (resolve)
]

def curfreq_for(midi):
    hz = 440.0 * (2.0 ** ((midi - 69) / 12.0))
    return round(111860.795 / hz) - 1, hz

def emit(length_name, label, melody, desc):
    rows, exp = [], []
    for midi, dur in melody:
        cf, hz = curfreq_for(midi)
        assert 0 <= cf <= 2047, (midi, cf)
        lo, hi = cf & 0xFF, (cf >> 8) & 0x07
        rows.append((lo, hi, dur))
        exp.append((cf, hz))
    total = sum(d for _, _, d in rows)
    print("; %s — %d notes, %d frames (~%.1fs loop)" % (desc, len(rows), total, total / 60.0))
    print("%s = %d" % (length_name, len(rows)))
    print("%s:" % label)
    for i in range(0, len(rows), 6):
        chunk = rows[i:i+6]
        print("  .byte " + ", ".join("%d,%d,%d" % r for r in chunk))
    print("; expected per-note (curfreq, hz) for the FCEUX sound.get() analyzer:")
    for i, (cf, hz) in enumerate(exp):
        print(";   note %2d: curfreq=%4d  %.1f Hz" % (i, cf, hz))
    print()

emit("MUS_LEN", "MUS_DATA", MELODY, "M10 overworld/title theme")
emit("MUS_ALEN", "MUS_ARENA", ARENA_MELODY, "M10 arena/combat theme")
emit("MUS_BLEN", "MUS_BOSS", BOSS_MELODY, "M10 boss theme")