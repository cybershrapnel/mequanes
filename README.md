# Mequanes — a school for making NES games (and an AI that does it)

> **The goal of this project is an AI ROM maker** — an AI that takes an NES from blank
> silicon to a finished, tested game. This repo is the whole school: the hardware notes,
> the toolchain, the techniques, the test rig, the reverse-engineering lab, and the games
> the machine has already shipped. Read it top to bottom and you can build NES games.
>
> **EVE is one game, not the headline.** The headline is the machine that makes the games.

Everything here was built by an AI (Hermes) driving a real 6502 toolchain and verified on
two emulators — a fast deterministic simulator (`nesemu.py`) and FCEUX (hardware-accurate
PPU). The result: **six complete games + a test-ROM suite + a self-play AI that both
plays the games and finds their bugs.**

---

## Table of contents

1. [Quick start](#quick-start)
2. [Part I — The machine: NES hardware 101](#part-i--the-machine-nes-hardware-101)
3. [Part II — The tools](#part-ii--the-tools)
4. [Part III — Your first pixels](#part-iii--your-first-pixels)
5. [Part IV — The core techniques](#part-iv--the-core-techniques)
6. [Part V — Testing like a professional](#part-v--testing-like-a-professional)
7. [Part VI — The AI plays (and debugs) the game](#part-vi--the-ai-plays-and-debugs-the-game)
8. [Part VII — The games, case study by case study](#part-vii--the-games-case-study-by-case-study)
9. [Part VIII — Reverse-engineering real ROMs](#part-viii--reverse-engineering-real-roms)
10. [Part IX — The pitfall catalog](#part-ix--the-pitfall-catalog)
11. [Part X — Continuing the work](#part-x--continuing-the-work)
12. [Appendix — layout, docs, the ROM chain](#appendix--layout-docs-the-rom-chain)

---

## Quick start

**Requirements:** Python 3 + Git. Everything is vendored — assembler, emulator, and sim
all live in the repo.

```bash
python tools/mk.py new mygame          # scaffold rom/src/mygame.nes.asm from the template
python tools/mk.py build mygame        # ca65 + ld65 -> rom/build/mygame.nes
python tools/mk.py check mygame 60     # nesemu render + diagnostics (60 frames)
python tools/mk.py fceu mygame         # FCEUX cross-check probe
python tools/mk.py all mygame          # build + check + fceu in one shot

python tools/sweep_eve.py              # the 29-test regression suite
python tools/sweep_all.py              # build + sweep ALL SIX games — the one-command health check
python tools/test_eve_autopilot.py     # heuristic AI playtester clears the full stage
python tools/eve_agent.py 25           # train the neural agent (25 generations)

# reverse-engineering lab (Part VIII)
python tools/inesinfo.py re/bombsweeper.nes    # identify a ROM: header + CRC/MD5/SHA1
python tools/chrdump.py re/bombsweeper.nes     # dump its CHR graphics to a PNG sheet
python tools/disasm.py re/bombsweeper.nes      # 6502 disassembly + call/PPU map
python tools/memscan.py rom/build/defender.nes --watch 60   # scan live RAM
python tools/nesdiag.py rom/build/defender.nes --frames 5 --oam --zp 0x1D   # inspect live state
python tools/cpu6502.py rom/build/defender.nes --frames 5 --step 12          # single-step + disasm
python tools/iotrace.py rom/build/defender.nes --frames 3 --stats            # PPU/APU access profile
python tools/ramtools.py rom/build/defender.nes --frames 60 --freeze 0x1C=3 --watch 0x1C   # infinite lives
python tools/hexview.py re/bombsweeper.nes --chr --tiles 2 6   # CHR tiles as ASCII art
python tools/webui/server.py                     # HUMAN dashboard -> http://localhost:8765
```

Build, sim, and the self-play env all use repo-relative paths, so these work from a fresh
clone. (The FCEUX `.lua` probes under `rom/build/` carry machine-specific output paths —
adjust the `OUT` constant to run them elsewhere.)

---

## Part I — The machine: NES hardware 101

You can't write good NES code without knowing the machine. Here's the minimum that matters
for this repo — every quirk below showed up as a real bug somewhere in the games.

### The 6502 CPU and the memory map

The NES centers on a 6502 (1.79 MHz NTSC) with a flat 64 KB address space, mapped like this:

| Range | What lives there | Notes |
|---|---|---|
| `$0000–$01FF` | **Zero page + stack** | Fastest RAM. We keep all game state here (the "ZP map"). Stack grows down from `$01FF`. |
| `$0200–$07FF` | **SRAM / work RAM** | The OAM *shadow* lives at `$0200–$02FF` (we build sprite data here, then DMA it). |
| `$0800–$1FFF` | Mirrored work RAM | EVE uses part of it for a level tilemap buffer. |
| `$2000–$2007` | **PPU registers** | The only way to talk to graphics. 8 registers, read/write side-effects. |
| `$3F00–$3F1F` | **Palette RAM** | 4 BG palettes + 4 sprite palettes (mirrored). |
| `$4000–$4017` | **APU + I/O** | Sound channels ($4000–$4013), frame counter, controller ports ($4016/$4017). |
| `$4020–$5FFF` | Cartridge RAM / expansion | Where mapper logic + SRAM live on bigger boards. |
| `$6000–$7FFF` | **Battery SRAM** | Save data (EVE's 3 save slots). |
| `$8000–$BFFF` | PRG bank 0 | Code. |
| `$C000–$FFFF` | PRG bank 1 (last) + **vectors** | Reset/NMI/IRQ vectors live at `$FFFA–$FFFD`. |

**The single most important rule:** the CPU and the PPU run *concurrently*. The PPU keeps
drawing scanlines while the CPU executes. If the CPU writes PPU registers (`$2000–$2007`)
mid-frame while the PPU is fetching tiles, you get corruption. The fix — used by every game
here — is the **NMI single-writer pattern**: only the NMI (fired at vertical blank) touches
the PPU's scroll/Control registers. More in Part III.

### The PPU (Picture Processing Unit)

The PPU draws a 256×240 picture from three kinds of data:

- **CHR (character) ROM** — 8 KB (or 4 KB) of 8×8 **tiles**. Each tile is 16 bytes: two
  2-bit color planes × 8 rows. **Bytes 0–7 = plane 0 (rows 0–7), bytes 8–15 = plane 1.**
  A pixel = `(plane1_bit << 1) | plane0_bit`. **This is 8+8 planar, NOT interleaved** —
  getting this backwards renders every font as garbage (it happened here; see Part IX).
- **Nametables** — 4 × 960 bytes describing the background: 32×32 tiles per nametable, each
  byte = a CHR tile index, plus 2 attribute bytes per 4×4-tile block (which of 4 palettes).
  `$2000` and `$2400` are the two we use.
- **Attribute tables** — `$23C0` / `$27C0`: palette selection per 4×4-tile region.

The PPU has a **current address (T)** latched by writes to `$2006` (PPUADDR) and a **current
write address (V)** that auto-increments as you push bytes to `$2007` (PPUDATA). **The T
latch is the source of countless bugs** — a stray `$2006` write mid-frame desyncs it and
scatters your tiles. The NMI single-writer pattern exists mainly to keep T sane.

### Sprites (OAM)

The PPU draws up to **64 sprites**, 8×8 or 8×16, from **OAM** (Object Attribute Memory,
`$0200` in our RAM shadow). Each sprite is 4 bytes: **Y, tile, attr, X** — and *our* OAM
layout is `(Y, tile, attr, X)`, **not** the NES-standard `(Y, X, tile, attr)`. Mislabeled
dumps once invented a phantom bug here. Only **8 sprites per scanline** are allowed (lowest
OAM index wins); exceeding it drops sprites. **Sprites have no transparency** — to "hide"
one, set **Y = 255** (off-screen), never tile 0 (tile 0 still draws color-0 pixels, and the
color-0 palette entries are undefined at power-on → random squares).

### Scrolling

Two writes to `$2005` (SGPRIT) per frame scroll the background: first the fine/coarse X,
then Y. The X byte is `(coarse<<3)|fine`. Doing this in the NMI gives smooth 1px/frame
scroll. For a level wider than one screen we use **column-shift scrolling** (a WRAM tilemap
buffer + re-rendering the visible 32-column window) — see Part IV.

### Sound (APU)

Five channels: 2 pulse, 1 triangle, 1 noise, 1 Delta-MCM (DPCM). **`$4015` (channel enable)
defaults to OFF after reset** — a pulse note won't sound unless its `$4015` bit is set. A
pulse note is: `$4000` (duty/vol), `$4001` (sweep), `$4002` (freq lo), `$4003` (len/hi).
Frequency = `NTSC_CPU / 16 / (curfreq+1)`. `nesemu.py` has **no APU** (sound writes ignored),
so audio is verified on FCEUX via `sound.get()`.

### Controllers

Read `$4016`: write `$1` then `$0` (strobe), then read `$4016` eight times — each read
returns ONE button in bit 0, in order **A, B, Select, Start, Up, Down, Left, Right**. Reads
past the 8th return 1. `$4017` is player 2. There's a **1-frame latency** (input sampled in
the NMI, consumed next frame), so scripted input must hold a button ≥2 frames.

### Cartridge formats (mappers)

- **NROM** — the simplest: flat PRG + CHR, no banking. All our early games + the test ROMs.
- **MMC1** — bank-switching + battery-backed SRAM. EVE uses **mapper 1 + battery bit**
  (header byte6 = `$13`) for its 3 save slots. Conveniently, MMC1's reset defaults already
  map `$8000`=bank0 / `$C000`=last bank, so an NROM-sized PRG loads with **zero** banking
  writes and SRAM is directly at `$6000–$7FFF`.

---

## Part II — The tools

### cc65 (the assembler + linker)

We build with **cc65**'s `ca65` (assembler) + `ld65` (linker), vendored in `toolchain/`:

```bash
./toolchain/bin-msvc/ca65.exe rom/src/<name>.nes.asm -o rom/build/<name>.o
./toolchain/bin-msvc/ld65.exe rom/build/<name>.o -C rom/src/nes.cfg -o rom/build/<name>.nes
```

- **ca65** is a macro assembler. Quirks that bit us: **no `bra`** (use `jmp`), **no `:`
  statement separator** (one instruction per line, `;` for comments), **no `DEC A`/`INC A`**
  (use `SEC`+`SBC #1`), and **`Bcc`/`Jcc` are short branches (±128 bytes)** — a conditional
  branch to a far label gives a Range error; invert the condition to branch *over* an
  absolute `jmp`.
- **ld65** links using a **config file** (`nes.cfg`, or a per-ROM `<name>.cfg`). It defines
  the memory segments: `HEADER`, `CODE`, `VECTORS`, `ZEROPAGE`, `RODATA`, `CHRDATA`. The
  iNES header is emitted as data; vectors are placed at `$FFFA–$FFFD`.

### The build system (`tools/mk.py`)

One command does the right thing:

| Command | What it does |
|---|---|
| `mk.py new <name>` | Scaffold `rom/src/<name>.nes.asm` from template v2 (all hard-won rules baked into the header). |
| `mk.py build <name>` | ca65 + ld65 → `rom/build/<name>.nes`. Uses `<name>.cfg` if present, else `nes.cfg`. |
| `mk.py check <name> [N]` | nesemu render + diagnostics (palette/nametable/colors/bad opcodes). |
| `mk.py fceu <name>` | FCEUX probe → raw → PNG + histogram/blockmap. |
| `mk.py all <name> [N]` | build + check + fceu. |

### The iNES header

Every `.nes` starts with a 16-byte header: the `NES^Z^A` magic, then PRG ROM size (in 16 KB
units), CHR ROM size (in 8 KB units), mapper + flags, mirror mode, and PRG-RAM size. It tells
the emulator how to map the cartridge's board. EVE's board is **MMC1 (mapper 1) with the
battery bit set**, which is what lets it persist 3 save slots to a `.sav`.

> **Teaching note:** don't trust memory on header bytes — read them out of the assembled ROM
> or the source. (We've been burned by exactly this.)

---

## Part III — Your first pixels

### The template (`rom/src/template.nes.asm`)

`mk.py new` copies template **v2**, which has every hard-won rule baked in:

1. **NMI single-writer PPU** — the main loop prepares data (OAM shadow, nametable bytes, ZP
   state); the **NMI owns every `$2000–$2007` write** (PPUCTRL/PPUMASK mirrored in ZP, scroll
   in ZP). This kills the entire T-latch race class *by construction*.
2. **Frame-pacing gate (GATE)** — a byte that paces the main loop against vblank.
3. **NMI input + edge detect** — ReadPad in the NMI → `PAD_STATE` / `PAD_EDGE`; the main loop
   consumes edges. Deterministic timing vs. main-loop jitter.
4. **Master timer fan-out** — one sub-timer drives several entity timers (cheap animation).

### Rendering a title (the discipline)

A title screen looks trivial and is where most beginners (and AIs) hit the first wall:

- **Fill BOTH nametables (`$2000` + `$2400`) AND both attribute tables (`$23C0` + `$27C0`).**
  This FCEUX build's NROM displays the `$2400` side regardless of the header's mirror bit,
  while nesemu shows `$2000` — an NT0-only title looks perfect on nesemu but renders as blank
  sky on FCEUX. (platform.nes title/game-over/win hit exactly this; fixed by adding NT1
  mirror blocks.)
- **Turn the NMI OFF during the one-shot draw.** A long `draw_title` running after PPUCTRL
  enables NMI can have its first/last nametable writes *dropped* when a vblank lands
  mid-draw and the NMI's `$2005` scroll pair clobbers T. FCEUX rendered "PRESS START" as
  "ESS STA" while nesemu looked perfect. Fix: `lda #$00 / sta PPUCTRL` across the init draw,
  re-arm after. **Rule: any long direct `$2006/$2007` blit (title / arena / overworld) runs
  NMI-off.**
- **Verify by pixels, not by eye.** Compute expected pixel totals from the CHR bytes (parse
  the tile data, count the color bits) and assert exact matches. Hand-counting glyphs was
  wrong on nearly every letter and sent a debug cycle chasing a nonexistent bug.

---

## Part IV — The core techniques

These are the building blocks every game here uses. Each is a real pattern from the source.

### Graphics: CHR, nametables, palettes

- **CHR tiles are 8+8 planar** (see Part I). Author ALL tile/font data 8+8. An earlier
  session had it interleaved, which masked a real font bug.
- **Palette RAM layout:** BG palettes at `$3F00/$3F04/$3F08/$3F0C` (byte 0 = shared
  backdrop). Writing BG colors to `$3F10+` (the sprite region) leaves `$3F01` untouched →
  grey screen. **Look up palette-index RGBs before baking them in** — NES indices don't match
  their names ($24 is hot pink, not peach). Query `nesemu.load_palette()`.
- **Per-area palette trick (EVE lake):** BG **pal2 (`$3F09–0B`)** sits unused if every attr
  table is cleared to 0. Write one area's 3 colors there at RESET, then point only that
  screen's cells at pal2 via their attr bytes — a whole-screen color scheme with zero risk to
  the verified art elsewhere.
- **Per-screen backdrop switch (EVE cave):** the NES has ONE universal backdrop (`$3F00`). To
  make one screen dark, a routine writes `$3F00`=black for that screen and sky for others on
  every screen load — auto-restored on exit.

### Sprites

- Placement: `left = OAM_X`, `top = OAM_Y + 1`. Sprite palette base = `$3F10 + (attr&3)*4`.
- **Hide with Y=255**, never tile 0.
- **A sprite-hide `$F0` store must target the Y byte** — a merged show/hide path once left
  "hidden" digits with tile=$F0 and Y=16 still on screen; the pixel census passed anyway
  (tile $F0 → transparent), only OAM-state checks caught it. **Always assert OAM bytes AND
  pixels.**
- **The OAM lags the shadow by up to 1 frame** — the NMI's OAM DMA can run before the frame's
  `_commit` writes the new shadow, so a transition frame can render a sprite at its OLD
  position. Inherent NES lag, not a bug — but it contaminates any pixel census on a
  transition frame: run ~3 idle settle frames before rendering.

### Scrolling

- **Smooth scroll:** two `$2005` writes in the NMI (X then Y). For a 0..255 pixel counter,
  `lda SCROLL_X / sta $2005 / lda #0 / sta $2005` = smooth 1px/frame horizontal scroll.
- **Column-shift scrolling for wide levels (EVE M12):** MMC1 + two nametables = no nametable
  switching, so a wide level scrolls by keeping the tilemap in a WRAM buffer and re-rendering
  NT0 = the visible 32-column window every 8px of camera travel. Camera =
  `clamp(player_level_X − 120, 0, level_px − 256)`; player drawn at screen X = level_X −
  camera. **The pitfall that ate several cycles:** a per-row nametable blit must advance the
  address by **32** per row (32 tiles/row), NOT `inc lo` (+1) — with +1 each "row" shifts the
  window one column and only the first ~2 rows render.

### Collision

- **Solid tiles:** a per-column/per-row surface table; the player's Y snaps to the surface.
- **Screen-space touch/distance — the 8-bit abs trick WRAPS:** the common
  `lda P_X / adc #4 / sec / sbc OBJ_X / bpl / ... / cmp #N / bcs no-touch` computes |diff| in
  8 bits; when the true distance exceeds ±127 the diff wraps (4−250 = −246 ≡ +10 mod 256) and
  a FAR object passes the `< N` test. **This is a real exploit an AI agent found** (see
  Part VI). Correct form: after `sec/sbc`, carry set (no borrow) → touch iff diff < N; carry
  clear (borrow) → touch iff diff ≥ 257−N. A wrapped-far diff can never pass.

### Input

- Strobe `$4016` ($1 then $0), read 8 times → A,B,Select,Start,Up,Down,Left,Right in bit 0.
- **1-frame latency** → hold scripted buttons ≥2 frames.
- **Screen-change buttons need a ~15-frame lockout** — a held START otherwise skips
  end→title→play in consecutive frames.
- **A button that OPENS a new state must consume the press edge** — clear `PAD_EDGE` before
  flipping `GAME_STATE`, or the opening press is re-seen and instantly closes the new screen.

### State machines

- A `GAME_STATE` ZP byte drives everything (0=title, 1=play, 2=overworld, ...). Screen
  transitions redraw under NMI-off, set the new state **before** the redraw (the NMI checks
  GAME_STATE), and write any debug mirror LATE.
- **The NMI is a T-latch assassin during transitions** — a screen change while the main loop
  still runs post-vblank lets the NMI's `$2005` writes land between the redraw's `$2006`
  pairs and clobber T, scattering text. Set state first, draw NMI-off.

### Sound

- `$4015` channel-enable is mandatory (defaults OFF). Pulse note: `$4000=%1001_1111`,
  `$4001=$08`, `$4002`=freq-lo, `$4003`=(len<<3)|freq-hi.
- **Music is data-driven (EVE):** one `_mus_tick` reads a song pointer (MELODY_PTR/LEN) from a
  RODATA table of (freq_lo, freq_hi, dur) notes, selected by GAME_STATE. Adding a song = one
  more table + one more select branch, no new player code. Three songs (title/overworld,
  arena, boss) share one player.
- **Verify sound without audio:** FCEUX `sound.get().rp2a03.squareN.{frequency,volume}`
  reports the live note every frame.

### Zero-page management (the #1 source of silent breakage)

- All game state lives in zero page (`$0002–$01FF` here). **Append new variables at the very
  END — never insert mid-block.** The test suite hardcodes ZP addresses; inserting a `.res`
  in the middle shifts every later var and silently breaks every test that pokes one (a
  single 2-byte insert crashed the sweep 24/24 → 8/24).
- Get real addresses from a ca65 listing (`ca65 s.asm -o o.o -l s.lst`); ZEROPAGE loads at
  `$0002`, so actual = listing offset + $02. Or from an ld65 map (`ld65 ... -m map`).
- **Real HW / FCEUX do NOT zero ZP at power-on** — never rely on power-on values; explicitly
  initialize every ZP var in RESET.

### Banking / SRAM (EVE saves)

- MMC1 + battery bit. SRAM at `$6000–$7FFF`, 16 bytes/slot: magic | score | MAX_HP | EVE_HP |
  BOSS_ST | OW_SCR | P_X | checksum. **A save/load test in one session does NOT prove
  persistence** — FCEUX's `os.exit()` is a hard quit that skips the `.sav` flush. To verify
  for real: write-through `.sav` + a SECOND emulator session that must load it.

---

## Part V — Testing like a professional

This is where an AI (or anyone) either ships broken games or ships great ones. The discipline:

### Two emulators, always

- **`nesemu.py`** — a self-contained 6502+PPU simulator, renders iNES ROMs to PNG, no deps.
  Fast + deterministic. `Emulator.run()` returns `(frames, steps, bad_opcodes, bus)`.
- **FCEUX** — hardware-accurate PPU. **Catches what nesemu cannot:** palette indexing, 8+8
  CHR, T-register/scroll, nametable wrap (`$2400` mirroring).

**The cardinal rule: nesemu-clean ≠ FCEUX-clean.** A feature can pass every sim test and
still freeze the accurate emulator (EVE M15 did — reverted). **Always FCEUX-verify anything
that matters before calling it done.**

### Verify by pixels, not by eye

- Embed expected glyph bitmaps in diagnostics and count exact mismatches ("text-region
  mismatches: 0/512"). Coarse ASCII sampling misses 1px strokes.
- **Compute expected pixel totals from the CHR bytes, never hand-count.**
- When the nametable dump is correct but pixels are wrong, suspect **palette RAM or the
  renderer**, not the nametable. When a sprite might be the culprit, remember: a sprite-
  palette color appearing in the framebuffer is the tell.

### The regression sweep

`tools/sweep_eve.py` runs **29 tests** in the sim — every mechanic (combat, HP, waves, laser,
bomb, madness, overworld, save, music, boss, scroll-stage terrain, the autopilot, ...). Every
milestone adds a test. Green sweep = the mechanics work.

### FCEUX probe discipline

- **FCEUX frame pacing under load is BURSTY — frame-count-based probes LIE.** Verify by
  EVENT (poll a ZP condition until it changes), not frame counts.
- **Hold buttons until the observed state changes** (fixed-length presses race lockout
  expiry). Compare against a SPECIFIC target state, not "any change."
- **Framebuffer dumps must SETTLE 20–30 frames after a transition** (the transition frame
  renders mid-switch = garbage).
- FCEUX Lua quirks: `joypad.set(1,{right=true})` — **A and B are UPPERCASE** (`{A=true}`);
  lowercase `{a=true}` silently no-ops. Every probe must end `os.exit()` + wrap risky calls in
  `pcall` (an errored script leaves FCEUX running with a GUI → hang).

---

## Part VI — The AI plays (and debugs) the game

The part that makes this more than a pile of ROMs — the games **test and play themselves**:

- **`tools/eve_env.py`** — a gym-style environment over the sim. Because the ROM keeps its
  state in zero page, the observation is a tiny **structured** 14-dim vector (position /
  velocity / grounded / terrain-ahead / enemy), not pixels. Fast + exact — the key advantage
  over pixel-based game-AI projects.
- **`tools/eve_autopilot.py`** — a terrain-aware heuristic player that reads the level ahead
  and jumps pits reliably; clears the full stage from any start. Verified on nesemu **and**
  FCEUX, wired in as a permanent sweep regression.
- **`tools/eve_agent.py`** — a neuroevolution agent (14→10→6 MLP + genetic algorithm). It
  **learned to clear the stage** from reward alone, and it **found a real bug** doing it.

### The bug the AI found (a true story)

The agent's fitness plateaued at a flat value with a *contradictory* replay ("cleared the
stage" yet never moved). Tracing per-step actions showed the net pressing LEFT every frame,
walking to the screen's far-left edge — where the treasure's 8-bit touch check
`(P_X+4) − screenX` **wrapped** (4−250 = −246 ≡ +10 mod 256) and falsely fired the gem. The
AI had reward-hacked an integer overflow. Fixed with the carry-based distance check from
Part IV. **Lesson: structured-state self-play surfaces edge cases scripted probes never
reach** — exactly the kind of bug an AI ROM maker's own testing has to catch.

### Other AI-testing lessons

- **Shape the reward for completion, not distance** — distance-only fitness makes the agent
  skip the goal.
- **Evaluate the way you deploy** — GA fitness measured with action noise was inflated; the
  saved argmax policy didn't actually clear. Always replay the saved net with `explore=0`.
- **Verify the trained net on FCEUX** by exporting weights to Lua and hand-rolling the
  forward pass (Lua 5.1 lacks `math.tanh`), mirroring `observe()` exactly.

---

## Part VII — The games, case study by case study

Six complete games + a test-ROM suite, all in assembly, all verified on both emulators.

### 🧗 TO THE TOP (`platform.nes`) — the platformer

A 3-level vertical platformer (32K PRG + 8K CHR). Checker-bordered title → walk/jump climb →
flag → "STAGE N" interlude → next level. Level 1 staircase-to-flag, level 2 zigzag, level 3
island set. **First multi-level game** — the pattern that worked: script-generated +
validated level tables (`tools/gen_plat_level.py` emits level grids + flag/coin/enemy tables
+ a LEVELS pointer table), `LEVEL_NUM` ZP + `_load_level_ptrs`, flag check → `inc LEVEL_NUM`
→ reload (rendering off, redraw, entities reset, score/lives carry). **Verified:** nesemu
21/21, a scripted speedrun reaching WIN at step 412, FCEUX title/game/win pixel-exact + sfx
via `sound.get()`. Variants: `platform_lv2`, `platform_lv3`, `platform_stomp`, `platform_win0`,
`platform_v1`.

### 🏃 DODGE (`runner.nes`) — the score-attack dodger

A side-scrolling dodger with a full state machine: TITLE → PLAY (numeric score HUD) → GAME
OVER (lives=0) / YOU WIN (score ≥ 100) → title. Complete sound identity (dodge blip, hit,
game-over, win jingle). **The lessons it taught:**
- **Dodge lanes must be ≤ sprite-height (8px) apart** or players find invincible camping
  spots (the original 32px lanes left Y=232 safe forever).
- **6502 RNG hygiene:** carry leaks in multiply-add chains collapsed an LCG to a 3-state
  cycle; LCG low bits are a closed subsystem (short periods). Fix: `clc` between ops + fold
  the output (`out = R ^ (R>>3)`).
- **Numeric HUDs: incremental odometer over per-frame division** (carry-chain digits, leading-
  zero blanking).

### 👾 DEFENDER (`defender.nes`) — the arcade shooter

A complete arcade shooter (Space Invaders × Defender), built incrementally from the template —
v1→v11, each feature layered on **without touching the previous one**, so nothing ever regressed.
**What it does:** checker-bordered title card (PRESS START) → a D-pad ship that fires on A →
**two invaders oscillating on separate rows** → carry-based bullet collision → **flickering
death explosions** → a bomb-dropping invader → a lives/score/wave HUD → **wave progression**
(every 5 kills the wave rises and the invaders respawn faster, down to a 30-frame floor) →
difficulty scaling (bombs fall faster and more often as score climbs) → an invincibility blink
after a hit → a **GAME OVER card** (GAME OVER / PRESS A) → restart → **APU sound** (pulse-1
blips on shoot / kill / hit / game-over) → **dive attacks** (invader 1 periodically leaves its
row and swoops down toward your ship, then climbs back). **The lessons it taught:**
- **Per-entity timers must be independent.** One shared respawn timer meant killing invader 2
  clobbered invader 1's countdown; the fix was per-enemy timers set in each collision handler
  (`ETIMER` / `E2_RT`), with the wave tick only advancing the wave counter.
- **Branch range is a hard constraint.** Growing a routine pushes its far `beq/bcc/bcs` past
  ±127 — far exits become absolute `jmp` (the assembler catches the rest at build time).
- **`dec`/`inc` on memory don't load the CPU.** A `cmp` right after one tests whatever was
  already in A. The dive's return path did `dec E1_Yv` then `cmp #ENE_Y` and compared a stale
  register, snapping the enemy straight back to patrol — the new `test_defender_dive.py` caught
  it on the first run. Rule: always `lda` the value you mean to compare.
- **nesemu can't hear.** Its APU is a stub (writes to `$4000-$4017` are ignored), so sound is
  code-safety-verified on nesemu but the real audio is checked on FCEUX with `sound.get()`
  (`probe_defender_sound.lua` reads the live frequency back — all four blips hit target Hz).
- **FCEUX Lua wants UPPERCASE button names** (`{A=true}`; `{a=true}` silently no-ops) — pinned
  down with `probe_input.lua`, now baked into the probe discipline in Part V.

**Verified:** a 7-test nesemu regression suite (`tools/sweep_defender.py` — title / ship /
enemies / waves / bombs / game-over / dive) run after every change, plus FCEUX probes
(`probe_defender_play.lua`, `probe_gameover.lua`, `probe_defender_sound.lua`) confirming the
finished game renders + sounds clean on the accurate emulator. Snapshots `defender_v1..v11` are
kept in `rom/posterity/`. Like
EVE, it's one example of the AI ROM maker working — not the project's purpose.

### 🧱 BREAKOUT (`breakout.nes`) — the brick breaker

A complete brick breaker — the fifth game and a brand-new genre — built incrementally from
template v2, v1→v7, each layer added **without touching the previous one**: paddle → ball →
bounce → brick wall + score → lives/game-over → WIN → score HUD. **What it does:** a D-pad
paddle (clamped 0..248) → a 1px/frame diagonal ball bouncing off all four walls →
paddle/ball collision → a 96-brick wall (rows 3-6 × cols 4-27) → bricks break and SCORE
climbs → a ball that reaches the floor is a MISS and costs a life (3 lives, ball respawns
upper-center) → GAME OVER at zero lives → **WIN latches when the 96th and final brick falls
(SCORE=96)** → a two-digit score HUD at top-center. **The lessons it taught:**
- **The brick grid lives in a RAM array (`$0300`), not the nametable.** Reading the
  nametable mid-frame fights the T latch (rule 9). The main loop flips the RAM byte and
  queues a blank; the NMI performs the `$2006`/`$2007` write during vblank and increments
  SCORE — the same vblank-safe PPU discipline used everywhere else.
- **Bricks need a 1px transparent border** (a 6×6 color-3 block inside an 8×8 tile) so
  neighbours read as separate; a solid 8×8 fused them into one bar — caught by FCEUX
  vision (pixels don't lie).
- **The WIN threshold must be exact.** SCORE counts broken bricks and WIN only latches at
  96 (the whole wall); below that, breaking bricks never wins.
- **Sprite work exposes scaffold gaps.** The first sprites revealed PPUMASK left sprites
  OFF, and the unused-OAM `$00` fill was drawing tile-0 garbage at the top-left (fixed:
  `$FF`/Y=255).

**Verified:** a 7-test nesemu regression suite (`tools/sweep_breakout.py` —
paddle/ball/paddlebounce/bricks/lives/win/hud) run after every change, plus FCEUX vision
confirming the brick wall and the "00" score HUD. Snapshots `breakout_v2..v7` are kept in
`rom/posterity/`. Like the others, it's one example of the AI ROM maker working — not the
project's purpose.

### 👻 CHASE (`chase.nes`) — the maze chaser

A complete Pac-Man-style maze chase — the sixth game and sixth genre — built incrementally
from template v2, v1→v7, each layer added **without touching the previous one**: D-pad
movement → generated maze → corridor navigation → dots → a greedy hunter → catch freeze →
no-U-turn AI → dot counter + WIN → score HUD → restart → APU sound. **What it does:** a
braided 29×27-tile maze (recursive-backtracker generator, `tools/gen_maze.py`) → the player
walks tile-to-tile (2px/frame, turning only where the held direction is open) → 368 dots
line every corridor → a green hunter spawns opposite and converges with Manhattan-greedy +
no-U-turn logic → being caught freezes the world and blinks the enemy → clearing the maze
freezes and blinks the player with a two-note win jingle → a 4-digit score plaque sits on
the top border → Start restarts from any end state. **The lessons it taught:**
- **Maze generation is a one-shot tool, not runtime code.** `tools/gen_maze.py` runs a
  recursive backtracker on a 14×13 cell grid → a 29×27-tile maze centered in 32×30, then
  **braids** it (dead ends removed — essential for a chase game: a dead end is a free kill
  for the hunter). The maze is emitted as `chase_maze.asm` (NT_DATA + row pointers) and
  `.include`d into RODATA.
- **Target-tile navigation beats per-pixel collision.** Both movers carry (pixel X/Y) + a
  target tile (T_X/T_Y): move 2px toward the target; on arrival, decide the next direction
  (held input > keep going > stop). Wall tests are a single tile read through row pointers
  (`(zp),y` — the 6502's only indirect-indexed mode). Turning and axis-locking fall out free.
- **A greedy hunter needs a no-U-turn rule.** Pure Manhattan greedy dithered at junctions
  (600 frames closed 46→20 tiles, never catching an idle player). Remembering the last move
  and excluding its reversal — a two-pass scan where pass 1 forbids U-turns and dead ends
  fall through to pass 2 — made it lethal: an idle player is caught inside 600 frames.
- **Gameplay tile edits go through the NMI (rule 9).** Eating queues the nametable cell in
  RAM; the NMI blanks it in vblank and re-asserts scroll. Per-tile eat state lives in a
  960B RAM map (DOTMAP), so revisits never double-count.
- **The hardware length counter is a sound engine.** The eat blip (~658 Hz, length idx 2 ≈
  10.5 frames) outlives the ~4-frame eat cadence, so retriggering `$4003` per dot yields a
  continuous waka-chew that goes silent when you stop — no mute timer anywhere. The caught
  sting fires only on the GAME_OVER 0→1 transition (the blink path re-runs the catch check
  every other frame; unguarded it would drone permanently). The win jingle sequences two
  notes off a 12-frame countdown in the MAIN tick *before* the freeze branches, so it
  completes during the WIN freeze.
- **Last `$4003` write wins.** The winning bite originally played the eat blip *after* the
  win trigger — FCEUX `sound.get()` measured the jingle as 658→1316 instead of 881→1316.
  Moving the blip before the win check fixed it: the accurate emulator heard a bug nesemu
  couldn't.
- **One font, reused everywhere.** The 7×7 digit glyphs are CHR tiles 5–14 with both planes
  set → BG color 3 (peach, the same accent as the dots); `_hud_update` splits SCORE by
  repeated subtraction and the NMI pushes the four tiles to the plaque in vblank. The plaque
  draws *after* the checker border, which overwrites row 0 — ordering matters.

**Verified:** a 66-check nesemu regression suite (`tools/sweep_chase.py` → `test_chase.py`)
covering init / maze / eat-counting / HUD / movement / AI / catch / win / restart / sound
state, with CHR-derived pixel censuses ("0090" strokes = exactly 114 px), plus FCEUX probes:
boot + movement/eat passes pixel-exact against nesemu (`probe23.lua`) and `sound.get()`
confirming all three sounds — 658 / 120 / 880→1316 Hz (`probe24.lua`). **Hardware-class
finding:** FCEUX RAM powers up `$FF` (nesemu zeroes everything) — the RESET init-hygiene
chain is load-bearing: without it the game would freeze at boot on FCEUX-class hardware.
Snapshots `chase_v2b..v7` (nine builds) are kept in `rom/posterity/`. Like the others, it's
one example of the AI ROM maker working — not the project's purpose.

### 🩸 EVE (`eve.nes`) — the big one (one game of several)

A Zelda 2 × Ninja Gaiden action platformer, built milestone-by-milestone (M0→M18). Title,
walk/run with side-view walk cycles, whip + black-hole-bomb + red-eye-laser + Magenta
Madness abilities, HP/heart HUD, contact damage + game-over, enemy waves, a 3-slot battery-SRAM
save system (MMC1), a 4-screen overworld hub, world map, leveling (max-HP growth), a boss with
HP bar + STAGE CLEAR, three data-driven music tracks, score odometer, and the centerpiece
**scroll stage** (hills → pits → patrolling enemies → heal heart → coin trail → springboard →
treasure that clears the stage). Full design in [`EVE-DESIGN.md`](EVE-DESIGN.md), the complete
build log in [`PROGRESS.md`](PROGRESS.md). **EVE is the most elaborate game here — but she is
one example of the AI ROM maker working, not the project's purpose.**

### 🧪 The original test-ROM suite

The first things this machine was asked to make — the harness ROMs that proved the toolchain +
sim + renderer worked end to end before any real game existed: `template.nes` (the starter),
`test_solid.nes` / `testtpl.nes` (collision), `sprite.nes`, `title.nes`, `scroll.nes` (scroll
engine), `game.nes` (first playable "Catch" game with sound), `hello.nes` (palette cycle),
`input.nes` (first interactive ROM — D-pad moves a sprite). Plus the 4 early EVE scratch builds
recovered from `C:\tmp` (`eve_check/l/p1/p2`, now in `rom/posterity/`). These are the
foundation everything else stands on.

### 🔬 Reverse-engineering reference (`re/`)

`re/` is the reverse-engineering lab: a complete teardown of a public-domain NES title
(BombSweeper, by SnowBro) — the ROM, its disassembly, memory map, framebuffer captures, FCEUX
runtime probes, and the full write-up in `re/RE-NOTES.md`. It was studied to steal engine
patterns (NMI-single-writer PPU, table-driven states, master-timer fan-out, deferred loads,
the data-driven bytecode event engine) that are now baked into our template. **Part VIII is
the full methodology, toolchain, and case study.**

---

## Part VIII — Reverse-engineering real ROMs

Learning to *build* ROMs is half the education; the other half is learning to *read* them.
Real console code is nothing like the clean template in `rom/src/` — it's dense, it reuses
every byte, and the interesting logic hides in tables and pointer indirection. This part is
the reverse-engineering lab: the tools, the methodology, and a full worked case study (a
public-domain NES title taken apart down to its bytecode event engine).

### The RE toolchain

Every tool below lives in the repo and runs on Python 3. Together they cover the whole RE
pipeline: **identify → look → disassemble → trace → verify.**

| Tool | Stage | What it does |
|---|---|---|
| `tools/inesinfo.py` | identify | Decodes the iNES header (mapper, mirroring, PRG/CHR sizes, battery/trainer/four-screen flags) + prints CRC32 (file/PRG/CHR), MD5, SHA1 — match a ROM against Zero/No-Intro/Redump or diff two copies. |
| `tools/chrdump.py` | look | Renders a ROM's CHR graphics (2bpp planar) to a PNG sprite sheet — see the sprites/tiles/font instead of reading hex. |
| `tools/disasm.py` | disassemble | 6502 recursive-descent disassembler; opcode table derived from FCEUX's own `asm.cpp`, so mnemonics/modes match the emulator you verify on. Modes: clean skeleton, `--linear START,END` sweep, `--map` (entry points, call graph, PPU/APU touchpoints). |
| `tools/memscan.py` | trace | Cheat-search-style RAM scan/watch on nesemu: `--scan V`, `--range LO,HI`, `--watch N` (diff RAM across frames). The fastest way to find lives/score/timers/entity state in an unknown ROM. |
| `tools/nesdiag.py` | diagnose | Reusable NES diagnostic session — boot a ROM, run frames with per-frame input, then read zero-page / OAM / nametable / pixels from one object (`NesSession`). The replacement for hand-written diag scripts; used for RE *and* for verifying our own ROMs. |
| `tools/cpu6502.py` | debug | 6502 debugger — single-step, breakpoints, live disassembly at the PC (PPU/APU-annotated, reuses disasm.py's FCEUX-derived table), register/flag state. Wraps nesemu so cycles/PPU/NMI advance while you step. Library + CLI + wired into the webui. |
| `tools/iotrace.py` | trace | PPU/APU/IO register tracer — logs every access to $2000-$2007 / $4000-$4017 / $4014 / $4016 with register names + per-register stats. The I/O-side complement to cpu6502: see what a ROM does with the hardware (scroll / palette / sprite-DMA / tone writes) with no disassembly. Library + CLI + wired into the webui. |
| `tools/ramtools.py` | hack | Live memory manipulation: cheat search (value search + refine by eq/ne/gt/lt/changed/unchanged/increased/decreased), **freeze** (force-write a byte every frame — infinite lives, frozen meters), watch, poke. The "change a game while it's playing" toolkit (FCEUX RAM Search/freeze + Cheat-Engine style). |
| `tools/hexview.py` | look | NES-aware hex viewer: decodes the iNES header inline, hex+ASCII dump of any region, CHR tiles rendered as terminal ASCII art. |
| `tools/webui/` | ui | **Human-facing browser dashboard** wrapping the whole toolbelt: live emulator frame, hex memory, OAM, zero-page watch, **6502 debugger** (step/breakpoints/disasm), **I/O trace**, **CHR tile viewer**, cheat engine (search/freeze/poke) + a live **action log** so a human can watch an agent drive the same session. `python tools/webui/server.py` → http://localhost:8765. |
| `nesemu.py` | run | The fast deterministic sim — boots a ROM, exposes `bus.ram` / `bus.ppu.oam` / `bus.ppu.nt`, renders frames. The substrate memscan and the whole test rig run on. |
| FCEUX (`emulator/`) | verify | Hardware-accurate ground truth. Lua probes (`re/probe_bs_*.lua`, `rom/build/probe_fceux_*.lua`) inject input + read live memory to settle what static analysis can't. |
| `tools/cmpfb.py` `fbmap.py` `fbpeek.py` `capture_*.py` | forensics | Capture / compare / peek at rendered framebuffers (used heavily on EVE). |
| `tools/pngpeek.py` `pxdump.py` `raw2png.py` | images | Dump / convert / inspect PNG + raw framebuffer captures. |

### The three RE tools, in action

Built for this repo; they're the backbone of the workflow below.

**`inesinfo.py` — know what you have.** The first step of any RE job. On `re/bombsweeper.nes`:

```
$ python tools/inesinfo.py re/bombsweeper.nes
File:          bombsweeper.nes (24592 bytes)
PRG ROM:       1 x 16 KiB = 16384 bytes
CHR ROM:       1 x  8 KiB = 8192 bytes
Mapper:        0
Mirroring:     horizontal
Battery/SAVE:  no
CRC32 (file):  E667858D
MD5:           176b18a259ad4529e6057d3f0cb88759
```

That MD5 is the one the PD archives list — confirmation you hold the identical copy before
spending an hour tracing it (it's also the md5 recorded in `re/RE-NOTES.md`).

**`chrdump.py` — see the graphics.** CHR is 2bpp planar: each 8×8 tile is 16 bytes (plane0
rows, then plane1 rows; `colour = p0bit | (p1bit << 1)`). chrdump renders every tile to one
PNG sprite sheet:

```
$ python tools/chrdump.py re/bombsweeper.nes -o bs_chr.png --cols 16
```

Instantly you can see the title art, the sprites, the font — no hex squinting.

**`memscan.py` — find the data.** Boot a ROM, run it, scan RAM. On Defender's title screen,
`--watch 60` catches exactly the NMI-driven counters ticking:

```
$ python tools/memscan.py rom/build/defender.nes --watch 60
RAM changed over 60 frame(s): 4 byte(s)
  $0002: $03 -> $3F     (FRAME — the NMI frame counter)
  $000C: $1D -> $01     (MTIMER)
  $000E: $00 -> $01     (COLORIDX)
  $01FC: $F0 -> $ED     (stack — the main loop running)
```

That's how you locate a game's lives/score/timer/entity state in an unknown ROM: watch what
changes, then `--scan` the value you care about.

### The methodology

The full annotated write-up lives in the `nes-rom-dev` skill's
`references/reverse-engineering.md`; the short version, in the order it's actually done:

1. **Identify** (`inesinfo`) — mapper, sizes, hashes; match against a ROM database.
2. **Boot-verify on FCEUX** — does it run? Where's the title? (Lua probe + frame counter.)
3. **Look** (`chrdump`) — see the graphics so you know what you're reading.
4. **Clean-skeleton disassembly** (`disasm`) — a first pass that refuses to guess data, so
   code and data don't blur together.
5. **Vectors → reset → NMI** — every ROM's skeleton: reset entry, NMI (all per-frame
   presentation work), IRQ.
6. **Main loop + dispatch** — find the heartbeat (busy-wait + timer tick + state dispatch)
   and the state machine.
7. **Linear-sweep suspicious "data"** (`disasm --linear`) — regions recursive descent skipped
   (jump tables, self-modifying code, compressed data).
8. **Decode tables computationally** — pointer tables, entity tables, bytecode: read them as
   data, verify against runtime.
9. **Settle open questions with runtime probes** (`memscan` + FCEUX Lua) — inject input,
   watch memory, confirm what static analysis predicts.
10. **Write it down while tracing** — `re/RE-NOTES.md` is the model: every region, lesson,
    and open question captured as you go.

### Case study: BombSweeper (SnowBro, PD)

`re/` is a complete teardown of a public-domain NES title, studied to steal engine patterns.
Full notes in [`re/RE-NOTES.md`](re/RE-NOTES.md); the highlights:

**The engine in one paragraph:** a table-driven state machine runs in the main loop (busy-wait
delay → master-timer tick → dispatch to the handler for the current state via a 2-byte entry
table + stack trampoline). The NMI does all presentation every frame: OAM DMA from the $0200
shadow, controller sampling with edge detection, scroll/PPU writes from zero-page state, and a
deferred "level dirty" unpack + entity tick.

**What was decoded:**
- **State dispatch** — a 16-entry, 2-byte handler table at $8AA2, read relative to the
  trampoline's return address; entries store mirror-space (target−1). Cracking that "off-by-one"
  encoding unlocked the whole state machine.
- **Master-timer fan-out** — one tick (÷5 frames) drives 8 independent entity timers ($15–$1C):
  cheap animation without per-entity frame counters.
- **Level-load + bytecode event engine** — levels are 8-byte records (script pointers + frame
  divisors + a payload blob) unpacked into $0700 work RAM; one interpreter runs all levels via
  opcodes (repeat/loop/jump). **99 levels = 99 data records, zero code changes.** Sound is
  another scripted blob (note bytes → APU pulse 1). This is how console games ship cutscenes
  on cartridge.
- **NMI-single-writer PPU** — all $2000–$2007 writes happen in the NMI from ZP state; the main
  loop never touches PPU registers for presentation. The T-latch race becomes impossible by
  construction.

**Runtime-verified** (`probe_bs_runtime/level/play.lua`): the `$07` NMI gate is a frame-pacing
guard; the `$CB` level-dirty flag lifecycle; the state machine live (attract → gameplay on
Start); the `$0700` work area changing during play; SELECT+START = a deliberate explosion
(state 11) — the readme trick, confirmed.

**Patterns worth stealing** (all verified in the disassembly, all now in our template):
NMI-single-writer PPU; input-in-NMI + edge detect; table-driven states; master-timer fan-out;
deferred heavy loads via dirty flag; ZP-mirrored PPU registers; data-driven bytecode engines.

### The `re/` workspace

```
re/
├── RE-NOTES.md               the full BombSweeper teardown (the model RE doc)
├── bombsweeper.nes           the ROM under study (PD, mapper 0)
├── bombsweeper_disasm.asm    the disassembly output
├── bombsweeper_map.txt       entry points / call graph / PPU-APU touchpoints
├── lin_*.asm                 linear-sweep disassembly of suspected-data regions
├── fb_bs_f180/.f270.raw      framebuffer captures (title / in-game)
├── probe_bs_*.lua/.txt       FCEUX runtime probes (boot / level / play / runtime)
├── bs_zophar.bin             the ROM as fetched from Zophar's PD collection
└── *.html, retropie_meta.json  the PD source + metadata pages it came from
```

### RE a new ROM, start to finish

```bash
python tools/inesinfo.py mystery.nes                       # 1. what is it?
python tools/chrdump.py mystery.nes -o mystery_chr.png     # 2. see the graphics
python tools/disasm.py mystery.nes -o mystery.asm --map    # 3. disassemble + map
#    read vectors/reset/NMI, find the main loop + state dispatch
python tools/memscan.py mystery.nes --watch 300            # 4. what does RAM do?
python tools/memscan.py mystery.nes --scan 3               # 5. find the lives counter
#    ... then FCEUX Lua probes to inject input + confirm live behavior
```

Write every finding down as you go — `re/RE-NOTES.md` is the template.

---

## Part IX — The pitfall catalog

The lessons that cost hours — do not re-derive these:

1. **nesemu-clean ≠ FCEUX-clean.** Always FCEUX-verify. (EVE M15 froze FCEUX, passed nesemu.)
2. **Every screen draw fills BOTH nametables + both attr tables** — or FCEUX shows blank sky.
3. **CHR tiles are 8+8 planar**, not interleaved.
4. **The 8-bit abs distance trick wraps** — use the SBC carry to pick the side. (An AI found
   this by reward-hacking it.)
5. **Append ZP vars at the END** — never insert mid-block (breaks hardcoded test addresses).
6. **Real HW / FCEUX don't zero ZP** — initialize everything in RESET.
7. **The T-register trap:** after any mid-frame `$2006` write, restore PPUADDR→$2000 then two
   `$2005` writes. nesemu doesn't model T, so FCEUX must verify.
8. **Sprites have no transparency** — hide with Y=255, never tile 0.
9. **`$4015` channel-enable is mandatory** (defaults OFF).
10. **ca65:** no `bra` (use `jmp`), no `:` separator, no `DEC A`, `Bcc`/`Jcc` are ±128 bytes.
11. **6502 loop counters wrap** (`ldx #30; inx; cpx #30` runs 256 rows, not 30).
12. **Register-restore clobbers flags** — restore registers FIRST, then set the flags the
    caller branches on.
13. **RODATA base addresses shift when code size changes** — re-derive from runtime pointers.
14. **Compute expected pixel totals from CHR bytes, never hand-count.**
15. **FCEUX pacing is bursty** — verify by event, not frame count.
16. **A button that opens a state must consume the press edge** (clear PAD_EDGE).
17. **Screen renumbering silently breaks hardcoded FCEUX probes** — re-run ALL of them.
18. **NMI-off across any long one-shot screen blit** (title/arena/overworld).

The full, annotated list with root-cause detail lives in the `nes-rom-dev` skill and
[`PROGRESS.md`](PROGRESS.md).

---

## Part X — Continuing the work

### The AI ROM maker vision

The end goal: an AI that, given a game concept, scaffolds the ROM, authors the art
(`tools/eve_art.py` turns ASCII into planar CHR), implements the mechanics from the template's
patterns, and **verifies + playtests it autonomously** (sweep + autopilot + neural agent) —
shipping a game with zero human coding. The pieces exist (toolchain, sim, self-play, the
template's baked-in rules); the next frontier is chaining them into a full concept→ROM
pipeline.

### How to add a new game

1. `python tools/mk.py new mygame` — scaffold from the template (rules baked in).
2. Design doc first (blueprint + milestone roadmap) — see `EVE-DESIGN.md` for the pattern.
3. NROM-first scaffold that boots, then art/content in small **pixel-verified** increments.
4. Add banking/SRAM only when content outgrows NROM.
5. **Write every milestone to `PROGRESS.md` immediately** (sessions die to context overflow).
6. Keep rolling through the roadmap — don't stop to ask permission at each clear step.

### The playbooks

The two Hermes skills that encode this whole workflow are in [`hermes-skills/`](hermes-skills/):
- **`nes-rom-dev`** — the ROM-development playbook (build/verify workflow, the full pitfall
  catalog, the RE methodology).
- **`game-selfplay-agents`** — the self-play/testing playbook (structured-state envs, reward
  shaping, the FCEUX-verification-via-Lua-port technique).

---

## Appendix — layout, docs, the ROM chain

### Directory layout

```
mequanes/
├── rom/
│   ├── src/                   assembly source for every game (platform, runner, defender, breakout, eve, chase, + harnesses)
│   ├── build/                 built ROMs + FCEUX probes (.lua) + the trained agent net
│   └── posterity/             every milestone snapshot (never deleted)
├── tools/                     builder (mk.py), test sweep, disassembler, RE + debug tools
│                              (nesdiag / cpu6502 / iotrace / ramtools / hexview / inesinfo / chrdump / memscan),
│                              + the self-play system
├── emulator/                  FCEUX (vendored; our Lua-engine edits captured in docs/)
├── toolchain/                 cc65 assembler (vendored)
├── nesemu.py                  the fast deterministic NES sim the tests run on
├── hermes-skills/             nes-rom-dev + game-selfplay-agents playbooks
├── docs/                      fceux-local-changes.patch, toolchain-base.txt
├── re/                        BombSweeper reverse-engineering reference
├── recovered-chats/           recovered session transcripts
├── PROGRESS.md                the full build log (what worked / what didn't)
├── EVE-DESIGN.md              EVE's design blueprint
└── README.md                  this file
```

### The ROM chain (posterity — every snapshot kept)

| Snapshot | What it is |
|---|---|
| `eve_check/l/p1/p2_2026-12-22.nes` | Early EVE scratch builds (recovered from `C:\tmp`) |
| `eve_v1_featurecomplete_2026-12-23.nes` | First feature-complete EVE — title, walk, combat, HP, hearts, save |
| `eve_m12c_pits` → `eve_m14_spring` | Scroll stage gains pits, crawler, patrol, heal-heart, coins, springboard |
| `eve_m16_treasure_2026-12-29.nes` | End-of-trail treasure (touch-only, +5) |
| `eve_m17_stagegoal_2026-12-30.nes` | Treasure becomes the stage goal (touch → clear) |
| `eve_touchfix_2026-12-30.nes` | **Current** — fixed the 8-bit touch-exploit the AI discovered |
| `platform_v1.nes` | The "TO THE TOP" platformer |
| `defender_v1..v11.nes` | The 👾 DEFENDER arcade shooter — built incrementally v1→v11 (ship → weapon → invader → explosion → waves → game-over card → sound → dive attacks); v11 is current |
| `breakout_v2..v7.nes` | 🧱 The BREAKOUT brick breaker — built incrementally v2→v7 (paddle → ball → bounce → 96-brick wall + score → lives/game-over → WIN@96 → score HUD); v7 is current |
| `runner_v1.nes` | 🏃 The DODGE score-attack dodger — TITLE → PLAY → GAME OVER / WIN state machine, obstacle dodge + speed ramp + hit/invuln, full sound identity (its only snapshot — DODGE was committed complete before versioned snapshots began) |
| `chase_v2b..v7.nes` | 👻 The CHASE maze chaser — built incrementally v2b→v7 (maze + corridor movement → dots → greedy hunter → catch/win freeze → counter+WIN → score HUD → restart → APU sound); v7 is current |

### Documentation map

| Doc | What's in it |
|---|---|
| [`README.md`](README.md) | This school — hardware, tools, techniques, games, lessons |
| [`PROGRESS.md`](PROGRESS.md) | The full milestone log — every feature, every bug |
| [`EVE-DESIGN.md`](EVE-DESIGN.md) | EVE's design blueprint |
| [`hermes-skills/nes-rom-dev/`](hermes-skills/nes-rom-dev/) | The ROM-development playbook |
| [`hermes-skills/game-selfplay-agents/`](hermes-skills/game-selfplay-agents/) | The self-play / testing playbook |
| [`docs/fceux-local-changes.patch`](docs/fceux-local-changes.patch) | Our FCEUX emulator edits |

---

*Built with Hermes Agent. The goal is an AI that makes NES ROMs — this repo is the school it
learned from, and the games above are the evidence it's working.*