# BombSweeper (SnowBro, PD) — engine reverse-engineering notes

Source: `re/bombsweeper.nes` (24,592 B = 16 B header + 16 KB PRG + 8 KB CHR, mapper 0,
horizontal mirror). Public domain (Zophar's PD collection; md5 176b18a259ad4529e6057d3f0cb88759,
identical copy on NES Ninja). Verified running on FCEUX (probe_bs_boot.lua; title at frame 180,
in-game after Start at frame 270).

Tooling built for this: `tools/disasm.py` — 6502 recursive-descent disassembler whose opcode
table is derived from FCEUX's own disassembler (`emulator/src/asm.cpp`), so mnemonics/modes match
the emulator we verify against. Modes: `--no-tables` (clean skeleton), `--linear START,END`
(manual sweep of a suspected code region), `--map` (entry points, call graph, PPU/APU touchpoints).

## ROM layout

| Region | Contents |
|---|---|
| $8000-$813F | code (title/attract state handler + helpers) — *looks like data in a naive sweep* |
| $8140-$8163 | `sub_8140`: init copy routine |
| $8164-$82E4 | code (button-handling helpers, $0160/$0103 buffer shuffles) |
| $82F1-$8355 | `sub_82F1`: deferred level unpack (ROM -> $0700 work RAM) |
| $8356-$856A | `sub_8356`/`sub_836B`: NMI game tick (entity update loop) |
| $856B-$858A | most-referenced routine cluster (4 refs) |
| $858B+ | level/pointer table(s) |
| $8655-$8695 | **reset entry**: init -> main loop |
| $8696-$8949 | code (table-jump region; OAM/sprite copy via ($F8) pointer, BCD helpers) |
| $894A | delay loop (busy-wait) |
| $895B | **master timer tick** |
| $89C1+ | nametable copy routine via ($FE) indirect pointer |
| $8A1F | per-frame PPU/scroll helper (called from NMI) |
| $8A46 | **controller read + edge detect** (called from NMI) |
| $8A65 | RAM clear ($00-$FF, $0700-$07FF) |
| $8A8B/$8A9C | **stack trampoline state dispatcher** |
| $8AA2+ | **state handler table** (16-17 entries, 2 B each) |
| $91F3 | **NMI handler** |
| $9231 | IRQ vector: `JMP $C655` (dead code — IRQs inhibited via $4017=$C0) |
| $9234+ | 10 B copied to $0300 at init (state mirror area) |
| $A000-$A3FF | data tables ($A037 entity table, $A31F button map, ...) |

Note: the 16 KB PRG occupies $8000-$BFFF and is mirrored at $C000-$FFFF, so code referencing
$C000+ addresses (vectors, table words, JSR operands) is the same bytes — all notes below use
the linear $8000-space address.

## The engine in one paragraph

A **table-driven state machine** runs in the main loop: each iteration does a busy-wait delay,
ticks a master timer, then dispatches to the handler for the current state (`$05`) via a 2-byte
entry table at $8AA2 using a stack trampoline; the handler `RTS`es back into the loop. The NMI
does all presentation and time-critical work every frame: OAM DMA from the $0200 shadow,
controller sampling with edge detection, scroll/PPU register updates from zero-page state, and
a deferred "level dirty" unpack + entity tick. Rendering is nametable+sprite based with the
CPU preparing $0200/OAM-shadow and $0700 work RAM during the main loop; the NMI presents it.

## Frame structure

### RESET ($8655)
```
CLD; LDX #0; STX $2000; STX $2001   ; PPU off
DEX; TXS                             ; stack $FF
LDA $2002/BPL loop  (x2)             ; wait 2x vblank
LDA #$C0; STA $4017                  ; APU frame counter, IRQ inhibit
JSR $8A65                            ; clear $00-$FF + $0700-$07FF
JSR $8140                            ; copy 10 B from $9234 -> $0300 (state mirror)
LDA #$06; STA $03; STA $2001         ; PPUMASK = BG+sprites on
LDA #$88; STA $02; STA $2000         ; PPUCTRL = NMI on, NT $2000, incr +1
JMP $8690                            ; -> main loop
```
**Lesson:** PPUCTRL/PPUMASK are kept in zero-page ($02/$03) and the NMI re-writes them every
frame — the game can change display mode by poking ZP, no direct $2000/$2001 writes needed
mid-frame. (Our runner writes PPUMASK directly at transitions; the ZP-mirror approach is
cleaner for mode switching and keeps the NMI the single PPU-register writer.)

### Main loop ($8690/$868A) — the state machine heartbeat
```
loop:
  JSR $894A      ; busy-wait delay (calibration/pace)
  JSR $895B      ; master timer tick
  JSR $8A9C      ; dispatch state handler ($05) via table at $8AA2
  (handler RTSes back here)
```
### Master timer ($895B)
```
DEC $1D; BPL done        ; sub-timer counts 5..0
LDA #5; STA $1D          ; reload
LDX #7                   ; 8 entity timers at $15-$1C
tick: LDA $15,X; BEQ skip; DEC $15,X; skip: DEX; BPL tick
done: RTS
```
**Lesson:** one master tick (÷5 frames) drives up to 8 independent entity timers — cheap
animation/cooldown system without per-entity frame counters. Our runner's DTICK ramp is the
same idea; BombSweeper generalizes it to 8 channels.

### State dispatch ($8A9C -> $8A8B) — stack trampoline
```
sub_8A9C: LDA $05; JSR $8A8B
sub_8A8B: ASL A          ; state*2
          TAY; INY
          PLA; STA $FC   ; pop return addr -> pointer base ($8AA1)
          PLA; STA $FD
          LDA ($FC),Y    ; table byte 1
          PHA
          INY
          LDA ($FC),Y    ; table byte 2
          PHA
          RTS            ; jumps to table[state]
```
The table at $8AA2 holds 2-byte handler addresses (mirror-space LE words); the trampoline
consumes the return address and pushes the handler, so the handler's `RTS` lands back on the
main loop ($8690). States observed (table entries -> normalized targets):

| state | handler | role (inferred) |
|---|---|---|
| 0 | ~$80FF/$8100 | attract/title (the $8000 region: sets $CB=1, INC $05) |
| 1 | $8A4B | **input read** (strobe $4016, 8x read, edge detect) |
| 2 | $8AC5 | init/level setup (LDA #2; STA $60; ...) |
| 3 | $8BD6 | (LSR/BCC/JMP chain) |
| 4 | ~$9159 | sentinel compare (CMP #$FF) |
| 5 | $913C | timer/entity wait (LDA $0D; BNE; DEC $78) |
| 6 | $91AE | JSR $C944; JSR $C96F; ... (frame work) |
| 7 | $91E1 | LDA $15; BNE; ... (timer state) |
| 8 | $9176 | JSR $C944; JSR $C96F; LDA $02; AND ... |
| 9 | $8EA2 | LDA #$6D; LDY #$DF; JSR $CA33 ... (nametable/text?) |
| 10 | $8E8B | JSR $C944; JSR $C96F; LDA #1 ... |
| 11 | $8FD6 | **state setter: STA $05; JMP ...** (transitions!) |
| 12 | $8F0A | JSR $C944; JSR $C96F; LDA #$86 ... |
| 13 | $9052 | LDA $50; ASL x4; ORA $51 (16-bit shift) |
| 14 | $90E2 | LDA $0D; AND #$10; BEQ ... (button-edge gated) |
| 15 | $8B5E | STA $13; JSR $CB9B; JSR $CBD3 |
| 16 | $90FA | CMP #6; BEQ; CMP #3; BEQ ... (state-value compare) |

**Lesson:** a state machine as a 2-byte table + RTS trampoline is tiny (a few bytes of
dispatcher) and makes states data, not code structure. Adding a state = adding a table entry.
Our runner's GAME_STATE if/else chain works but a table would scale better for many screens.

### NMI ($91F3) — every frame
```
PHA; TXA; PHA; TYA; PHA        ; save regs
LDY $07; BNE skip; INY; STY $07; INC $08   ; frame flag/counter
JSR $8A1F                      ; per-frame PPU/scroll helper
LDA $02; STA $2000             ; PPUCTRL from ZP
LDA $03; STA $2001             ; PPUMASK from ZP
LDA $2002                      ; read status (reset latch + VBlank clear)
LDA $00; STA $2005             ; scroll X from ZP
LDA $01; STA $2005             ; scroll Y from ZP
LDA #0; STA $2003              ; OAMADDR = 0
LDA #2; STA $4014              ; OAM DMA from $0200
JSR $8A46                      ; controller read + edge detect -> $0C/$0D
JSR $8356                      ; deferred level unpack + entity tick
PLA; TAY; PLA; TAX; PLA; RTI
```
**Lessons:**
- Input is sampled **in the NMI** (deterministic timing vs. main-loop jitter), with edge
  detection: strobe $4016 (1 then 0), read 8 bits shifting into $0C via LSR/ROL, then
  (old EOR new) AND new = "just pressed" edges in $0D. The main loop consumes $0C/$0D.
- OAM DMA runs **every frame from the NMI** with the shadow at $0200 (same convention as our
  runner's _commit + $4014).
- All PPU register writes (CTRL/MASK/SCROLL) happen in the NMI from ZP state — the main loop
  never touches PPU registers for presentation, only for nametable/OAM data prep. This makes
  the T-latch race impossible by construction. (Our runner hit exactly that race during
  transitions — BombSweeper's design avoids the whole class.)
- $07 gates the **entire NMI body**: `LDY $07; BNE <restore>` — when $07 != 0 the NMI only
  saves/restores registers and skips everything. The NMI sets $07=1 (INY/STY $07) when it runs
  the body; the main loop clears it each iteration. This is a **frame-pacing guard**: the
  busy-wait delay can make the main loop miss vblanks, and the gate prevents the body from
  running twice per loop iteration (verified at runtime — see below). $08 is the frame counter.

### Deferred level unpack ($8356 -> $82F1)
```
sub_8356: LDY $CB; BEQ done        ; $CB = "level dirty" flag
          STY $CD; LDA #0; STA $CB ; consume flag
          DEY; TYA; JMP $82F1      ; tail-call unpack of level ($CB-1)
sub_82F1: ASL A; TAX
          LDA $858B,X; STA $C0     ; ROM pointer (mirror-space LE)
          LDA $858C,X; STA $C1
          ... clear $0700-$07FF ...
          LDA ($C0),Y; STA $073C,X ...   ; unpack ROM -> $0700 work RAM
          LDA #3; STA $4015       ; APU: pulse1 + triangle on
          LDA #1; STA $CA
```
**Lesson:** heavy data loads (level/entity setup) are deferred to a flag and performed in the
NMI at a safe point — the main loop just sets $CB. Unpacking into a $0700 work area keeps the
ROM table untouched and gives the tick loop contiguous data to scan.

### Controller read ($8A46) — edge detection detail
```
LDA $0C; PHA          ; old state
LDY #1; STY $4016; DEY; STY $4016   ; strobe pulse
LDY #8
rd: LDA $4016; LSR A; ROL $0C; DEY; BNE rd   ; shift 8 bits into $0C
PLA; EOR $0C; AND $0C; STA $0D; RTS          ; $0D = just-pressed edges
```
(A/B/Select/Start/Down/Up/Left/Right in bit order — same $4016 protocol we use.)

## Rendering / data flow summary

1. Main loop: state handler prepares OAM shadow ($0200), work RAM ($0700), nametable data
   (via the $89C1 ($FE)-pointer copier), and ZP scroll/PPU state ($00-$03).
2. NMI: presents everything — PPUCTRL/PPUMASK from ZP, scroll from ZP, OAM DMA, input sample,
   deferred unpack + entity tick.
3. State transitions: `STA $05; JMP` (state 11 pattern) or `INC $05`.
4. Level changes: set $CB=1; NMI unpacks on the next frame.

## RAM map (inferred)

| Range | Use |
|---|---|
| $00-$01 | scroll X/Y (mirrored to $2005 by NMI) |
| $02-$03 | PPUCTRL/PPUMASK mirror |
| $05 | **current state** |
| $07/$08 | NMI phase flag / frame counter |
| $0C/$0D | controller state / just-pressed edges |
| $0E-$0F | misc counters |
| $15-$1C | 8 entity timers (ticked by $895B) |
| $1D | master timer (5..0) |
| $1E | flag |
| $23 | copy counter |
| $26/$27 | pointer (OAM copy) |
| $2B | level-ish counter (wraps $63) |
| $2D | index |
| $50/$51 | 16-bit value (shifted by state 13) |
| $52 | misc |
| $5A/$5B | pointer (init copy) |
| $60 | mode/param |
| $66-$6A | misc params |
| $6B | flag |
| $C0/$C1 | unpack pointer |
| $CA/$CB/$CD | APU flag / level-dirty / saved level |
| $FC/$FD | trampoline pointer base |
| $0100-$01FF | scratch ($0103/$0160 OAM-related buffers) |
| $0200-$02FF | **OAM shadow (DMA source)** |
| $0300-$0309 | state mirror (copied from $9234 at init) |
| $0700-$07FF | **level/entity work data (unpacked from ROM)** |

## Data tables

- $858B: level pointer table (2-byte mirror-space LE words) -> level data unpacked to $0700.
- $859C: secondary pointer table (animation/entity data, read by sub_836B).
- $A037: entity/state table (ANDed/ORed with $CE/$CC in the tick).
- $A31F: button/lookup table (read by the $8164-region helpers).
- $9234: 10-byte init blob copied to $0300.

## What to steal for our own ROMs

1. **NMI-single-writer PPU discipline** — main loop preps data; NMI owns $2000-$2007. Kills
   the T-latch race class outright (we hit it in the title merge).
2. **Input in NMI + edge detect** — sample $4016 in vblank, keep state+edges in ZP, consume in
   the loop. Deterministic timing, free edge detection for menus/jumps.
3. **Table-driven states** — 2-byte handler table + trampoline; states become data.
4. **Master timer fanning out to 8 entity timers** — cheap animation without per-entity counters.
5. **Deferred heavy loads via dirty flag** — set flag in loop, unpack in NMI at a safe point.
6. **ZP-mirrored PPU registers** — change display mode by writing ZP, NMI applies it.
7. **Busy-wait delay for pacing** — simple, but note it burns CPU; our vblank-locked loop is
   better for games (BombSweeper tolerates it because its logic is light).

## Runtime verification (probe_bs_runtime.lua — FCEUX, injected input)

Static analysis confirmed against live behavior:

- **$07 gate = frame-pacing guard (RESOLVED).** NMI sets $07=1 when it runs the body; the main
  loop clears $07 each iteration. `LDY $07; BNE <restore>` then skips the body if it already ran
  for this loop iteration. During steady gameplay the body runs 1:1 every frame (phase D: 20
  consecutive frames, gate=00, $08 climbing A8->AF). Early boot shows skips ($08=254 after 261
  frames) — the busy-wait delay can make the main loop miss vblanks, and the gate degrades
  gracefully instead of double-DMA/double-ticking.
- **$CB lifecycle observed:** title handler sets $CB=1 (f=8); NMI consumes it (=0, f=9) and
  state advances 0->1 (f=9). One-frame deferred level load, exactly as predicted statically.
- **State machine live:** 0 (attract) -> 1 -> after Start: 3 -> 4; state 4 = gameplay with
  moving entities (OAM shadow positions change per frame; e.g. sprite0 (F4,58) -> (27,20) on
  entering gameplay). Multiple entities move with directional input; $F4 Y-values = parked/
  inactive sprites.
- **$0700 work area is live:** checksum changes during gameplay (F4->9B->6A->64 over phase B) —
  confirms it as the active entity/level work RAM, not just an unpack landing zone.
- **$0C/$0D pad bytes** read 0 at idle (no buttons) — consistent with NMI-sampled input.

## Level-load mechanism + event engine (decoded 2026-12-22, probe_bs_level.lua + linear sweeps)

**Dispatcher encoding — the "off-by-one" mystery, SOLVED.** The handler table is read
RELATIVE TO THE TRAMPOLINE'S RETURN ADDRESS: `JSR $8A8B` at $8A9E pushes $8AA1; the trampoline
pops it into $FC/$FD and reads `LDA ($FC),Y` with Y=2·state+1 — so entry s = word at
$8AA2+2s. Entries store **mirror-space (target−1)**: s0 = $C0FF → RTS lands $C0FF, and the
formula PC = entry+1 (mirror) normalizes to linear: $C0FF+1 = $C100 → $8100 ✓; s1 = $CA4A+1 =
$8A4B ✓; s2 = $CAC4+1 = $8AC5 ✓. Every "one byte off" state was this encoding — not mid-
instruction entries. Dispatch chain: main loop → JSR $8A9C (LDA $05) → JSR $8A8B → handler;
handler's RTS returns to the main loop (trampoline consumed its own return addr). The
`CMP $CB,X` at $8AA8 was a linear-sweep false positive (table bytes D5 CB misdisassembled).

**Dirty flag writer found:** title code `$803F: LDA #1; STA $CB` (then INC $05; JMP $81CC) —
the title requests the first load. $CB = level index + 1; sub_8356 stores it in $CD, clears
$CB, passes index $CB−1 to sub_82F1.

**Pointer table at $858B** (runtime-verified, static ROM — not self-modifying): 2-byte
mirror pointers, indexed ×2 via `ASL A` (X = 2·level). pointer[0] = $C58D → PRG $858D.

**Level record = 8 bytes** (at the pointer), unpacked by sub_82F1 into per-entity work RAM:
```
byte0,1 -> $073C/$0741 = entity0 SCRIPT POINTER (16-bit, mirror space)
byte2   -> $0723       = entity0 frame divisor ($0728 = divisor-1 sub-counter)
byte3,4 -> $073D/$0742 = entity1 script pointer
byte5   -> $0724       = entity1 frame divisor
byte6,7 -> $C8/$C9     = event-payload blob pointer
```
Plus fixed init: $07B0/$07B8 = $08, $07A8 = $F0, $CC = $03, $CA = $01, APU $4015 = $03
(pulse 1+2 on). Work area $0700-$07FF zeroed first. Level 0 record: `95 C5 07 00 00 00 98 C5`
→ entity0 script at $C595, entity1 = $0000 (inactive), payload blob at $C598.

**The region $858B-$8650 is ONE packed structure**: pointer table + records + script blobs +
payload blobs interleave (entity0's "script" at $8595 is what a naive word-read called
"record 1"). The scripts are BYTECODE:

- Fetchers: `$856B` reads next byte from blob ($C4) via per-entity index $0700,X; `$8562`
  same from blob ($C2) via index $070A,X. The byte's HIGH BIT is the branch flag (BMI/BPL).
- Opcodes (dispatch at $8456 after BMI):
  - `$FB` — save: return value → $074B,X, script index → $0746,X (loop bookkeeping).
  - `$FC` — loop: DEC $074B,X; if zero continue, else REWIND script index to saved $0746,X.
  - `$FD` — save value → $072D,X.
  - `$FE` — jump: INY, next byte → $0700,X (new script index).
  - low codes (AND $7F) — → repeat counter $071E,X, then payload fetch → $0732/$0737,X.
- Animation timing: $0728 counts up to $0723 (divisor) → advance frame counter $070F →
  compare $0714 (event length) → on expiry DEC $071E (repeats) → fetch next event.
- Position/params: $073C/$0741 feed $C4/$C5 (script ptr); $A037 table bytes ORA'd into $CC
  ($83BC: `LDA $A037,X; ORA $CC; STA $CC`) — per-entity parameter mask.

**Sound is a scripted blob too** ($83C6-$83E8): note bytes read from blob ($D0),Y → APU pulse
1: $4000=$B8 (50% duty-ish), $4001=$00 (sweep off), $4002=freq lo, $4003=$08|freq-hi —
a jingle player driven by data, same pattern as the event engine.

**Pattern worth stealing: data-driven bytecode event engine.** One interpreter ($83EB-$84A7)
runs all levels: entities carry script pointers + timing; opcodes give repeat/loop/jump;
sound is another blob. 99 levels = 99 data records, zero code changes. This is how console
games ship cutscenes/level scripts on cartridge — and it fits our template's ZP-budget
philosophy (per-entity state in RAM, one interpreter).

## Play-state behavior (probe_bs_play.lua, FCEUX)

- **State 4 = gameplay.** Entered by holding START from attract (~300-frame hold; attract
  itself cycles states 2/3/5 so "hold until state!=1" does NOT work — fixed hold is the
  reliable entry). Stable 300+ frames idle; ~3 active entities animate in the OAM shadow
  (positions cycle through (Y=$93,X=00-08), (Y=$37,X=28-30), (Y=$2F,X=20-28); inactive
  sprites park at Y=$F4). Sprite-slot mapping rotates between samples — the OAM commit
  rebuilds the display list per frame.
- **SELECT+START = deliberate explosion (readme trick VERIFIED):** transitions to **state 11**
  within 10 frames; sprites freeze into the explosion display ((Y=$8B,X=08) + (Y=$37,X=20))
  and state 11 persists 120+ frames after button release — a stable death state (likely
  waits for input to retry; which input untested).
- **No level reload on play or death:** $CB stays 00, pointer stays $C58D for the whole
  observation (~500 frames of play + explosion). Level progression therefore happens
  elsewhere (level-clear path not triggered by these inputs).

## Caveats / open items

- Level progression beyond level 0: table words 2+ ($0007, $0000, $FE00...) are NOT valid
  records — levels 2-99 either load via a different mechanism (the $A037/$A31F tables?) or
  $CB values index elsewhere. No second $CB set observed in 500 frames of attract. UNRESOLVED.
- The 99-iteration copy in sub_8140 looks idempotent (same 10 bytes rewritten) — possibly a
  decompile artifact or self-modifying target; unresolved.
- Which OAM sprite is the player vs. bombs/wall effects: not pinned (entities move, but the
  active sprite index shifts between observation windows); would need per-frame single-sprite
  tracking to resolve.
- CHR bank not analyzed (tiles/sprites). Sound: the scripted-blob player ($83C6-$83E8 ->
  APU pulse 1) is traced; the remaining $4000-$4013 writers (if any) are not.