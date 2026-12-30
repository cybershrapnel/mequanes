# Reverse-engineering NES ROMs — methodology

How to take an unfamiliar NES ROM from boot to decoded engine. Case study on disk: BombSweeper (SnowBro, public domain, NROM-128) — the full decoded analysis lives in the mequanes repo at `re/RE-NOTES.md`; this file is the reusable method.

## Tool
`tools/disasm.py` — 6502 recursive-descent disassembler for iNES ROMs; opcode table derived from FCEUX's own `emulator/src/asm.cpp` (so the disassembly cannot disagree with the verification emulator).
- default: vector entries + JSR/branch traversal.
- `--no-tables`: clean skeleton — use FIRST on data-heavy ROMs (default pass-2 jump-table following over-traverses: thousands of false candidates).
- `--linear START,END`: sweep of a suspected code region — follows fall-through/jumps and will wander past the requested range into data; treat output beyond the range as suspect.
- `--map`: entry points, most-referenced routines, call graph, PPU/APU touchpoints.

Mapper 0 assumed; $C000+ mirror operands normalize to linear $8000 space for display.

## Workflow that works
1. Boot-verify on FCEUX first (probe + framebuffer dumps) — know what the ROM does before reading its bytes.
2. Clean-skeleton disassembly (`--no-tables`), then vectors / RESET / NMI.
3. Identify main loop + dispatch; map the NMI's structure (PPU writes, OAM DMA, input sampling).
4. Linear-sweep suspicious 'data' regions — table-jump code looks like data to recursive traversal, and vice versa.
5. Decode tables computationally (Python over the raw bytes): try both byte orders, index scalings, and address spaces; check targets land on sane prologues.
6. When static reading stalls, WRITE A RUNTIME PROBE that reads the suspected structure directly (state byte, dirty flags, pointers it loaded, work-RAM fields it wrote, checksums) — observation beats more disassembly reading. Log changes, not samples.
7. Write everything down while tracing; unresolved items go in an explicit open-items list, not in prose.

## Table/dispatcher decoding pitfalls (each cost a cycle)
- **Address space:** NROM mirrors $C000-$FFFF onto $8000-$BFFF. Code operands AND table entries may store mirror addresses; normalize before comparing. A table entry that looks like RAM ($C5xx) may be a PRG pointer in mirror view.
- **Off-by-one entries:** handler tables may store (target−1) — e.g. mirror(target)−1 so the RTS target normalizes correctly. When computed targets are consistently one byte off, test the −1/+1 encoding against known handler prologues before assuming mid-instruction entry.
- **Return-address-relative tables:** stack trampolines pop the return address and index the table that FOLLOWS the code in the ROM (`LDA ($zp),Y` after PLA/PLA) — the table has no absolute base; compute entry addresses from the JSR's return point.
- **Index scaling:** `ASL A` before `TAX` = ×2 indexing (2-byte entries). Verify the scaling against the first entry landing on a valid target.
- **Linear sweeps misdecode data as code:** a sweep over a table region produces fake instructions (table bytes read as `CMP $CB,X`-style opcodes). Cross-check any suspected reference against the computed table layout before chasing it — false positives go BOTH directions (code looks like data; data looks like code).
- **Packed interleaved structures:** one ROM region may hold pointer table + records + script blobs interleaved; a naive word-read of "records" may actually be pointer-table or script bytes. Confirm a candidate structure by checking that pointers land where the runtime actually reads them.

## Runtime observation recipes
- Watch change-based: log a byte only when it changes (state machines, dirty flags). Fixed-interval sampling aliases with quasi-periodic state (see probe sampling discipline in SKILL.md).
- Read the mechanism's own bytes: after a suspected unpack, read the pointer bytes it loaded, the work-RAM fields it wrote, and dump the record at the pointer — one probe settles what static reading guesses.
- Attract/idle modes CYCLE states — "hold button until state ≠ idle" can fire instantly; hold until a specific target state, else a fixed hold (~300 frames).
- Verify emulator-side facts in the same probe: `joypad.set` key names (uppercase "A"), OAM shadow offsets (Y at +0, X at +3), no `&` operator in FCEUX Lua (use mod/arithmetic).
- A log helper that accepts format args but only write()s silently drops them — literal `%02X` in a log line means args were dropped; `string.format` at the call site or inside the helper.

## PD ROM sourcing
- Zophar's PD NES page lists titles but its ROM host (roms.zophar.net) is dead (NXDOMAIN).
- Working mirror: nesninja.com `/downloadsnes/<file>.nes` (URL-encode spaces).
- Emu-Land is behind Anubis proof-of-work; archive.org Retro Pie collections are single huge ISOs.
- Verify downloads: md5 both copies when two mirrors exist; check the iNES header (PRG/CHR sizes, mapper, mirroring) before analyzing.
