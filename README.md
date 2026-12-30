# Mequanes — building an AI that makes NES ROMs

> **The goal of this project is an AI ROM maker** — an AI that can design, build, and
> test original NES games from nothing but an assembler and a simulator. This repo is the
> working test bed for that goal: the toolchain, the emulator, the self-play/testing rig,
> and the games the process has already shipped.
>
> **EVE is one game, not the headline.** The headline is the machine that makes the
> games — and the proof it works is the pile of playable ROMs below.

---

## The point: an AI that builds ROMs

The whole apparatus here exists to answer one question: *can an AI take an NES from blank
silicon to a finished, tested game?* The answer so far is yes — it has produced a
platformer, a score-attack dodger, a full Zelda-likes action platformer, and a suite of
test ROMs, all in 6502 assembly, all verified running on real hardware-accurate emulation.

The pieces that make an AI *able* to do this:

- **A build it can drive** — cc65 (ca65 + ld65) wired to a one-command builder
  (`tools/mk.py`), so the AI can compile a ROM without a human in the loop.
- **A world it can feel** — `nesemu.py`, a fast deterministic NES simulator that exposes
  the machine's zero-page state as structured data. The AI reads game state directly
  (position, velocity, terrain, enemies) instead of pixels — that's what makes self-play
  fast and exact.
- **A referee it can trust** — a 29-test regression sweep (`tools/sweep_eve.py`) that runs
  in the sim, so every change is checked before it ships.
- **A second opinion** — FCEUX, the accurate emulator, used to confirm anything that
  matters actually runs on a faithful PPU.
- **A player that gets better** — a self-play system (below) that learned to clear a
  stage from reward alone *and found a real bug in the game code doing it.*

Everything below is either a game this machine made, or a piece of the machine that made it.

---

## The games it made

Three complete games + a test-ROM suite, all in assembly, all verified on **both** the
nesemu sim and FCEUX.

### 🧗 TO THE TOP (`platform.nes`) — the platformer

A 3-level vertical platformer (32K PRG + 8K CHR). Checker-bordered title
("MEQUANES / TO THE TOP / PRESS START") → walk/jump climb → flag. Level 1 is a
staircase-to-flag, level 3 an island set; multi-level progression via generated tables.
**Verified:** nesemu sim 21/21, a scripted speedrun reaching WIN at step 417, and FCEUX
title/game/win pixel checks. Variants: `platform_lv2`, `platform_lv3`, `platform_stomp`,
`platform_win0`, `platform_v1`.

### 🏃 DODGE (`runner.nes`) — the score-attack game

A dodger with a full state machine: TITLE → PLAY (numeric score HUD) → GAME OVER
(lives = 0) / YOU WIN (score ≥ 100) → back to title. Difficulty ramps over time, lanes
move, and it has a complete sound identity (dodge blip, hit, game-over, win jingle).
**Verified** on nesemu + FCEUX. Variants: `runner_win0`, `runner_win15`.

### 🩸 EVE (`eve.nes`) — one game of several

A Zelda 2 × Ninja Gaiden–style action platformer. Title, walk/run, whip combat, an HP
system with heart containers, contact damage + game-over, a save system, an overworld hub,
a world map, and a centerpiece scroll stage (hills → pits → patrolling enemies → heal
heart → coin trail → springboard → treasure that clears the stage). Built milestone by
milestone (M0 scaffold → M18 self-play); the full design is [`EVE-DESIGN.md`](EVE-DESIGN.md)
and the build log is [`PROGRESS.md`](PROGRESS.md). **EVE is the most elaborate game here,
but she is one example of the AI ROM maker working — not the project's purpose.**

### 🧪 The original test-ROM suite

The first things this machine was asked to make — the harness ROMs that proved the
toolchain + sim + renderer worked end to end before any real game existed:
`template.nes` (the starter), `test_solid.nes` / `testtpl.nes` (collision + template),
`sprite.nes`, `title.nes`, `scroll.nes` (scroll engine), `game.nes` / `hello.nes` /
`input.nes` (boot / input harnesses). These are the "first set of test ROMs" — the
foundation everything else stands on.

### 🔬 Reverse-engineering reference (`re/`)

`re/bombsweeper.nes` + `bombsweeper_disasm.asm` + `bombsweeper_map.txt` are the
reverse-engineering workspace for a public-domain NES title (BombSweeper) — reference
material studied while building the engine, **not** an original game.

---

## The self-play system (the AI actually playing)

The part that makes this more than a pile of ROMs — the games **test and play themselves**:

- **`tools/eve_env.py`** — a gym-style environment over the sim. Because the ROM keeps its
  state in zero-page, the observation is a tiny **structured** 14-dim vector (position /
  velocity / grounded / terrain-ahead / enemy), not pixels. Fast + exact.
- **`tools/eve_autopilot.py`** — a terrain-aware heuristic player that reads the level
  ahead and jumps pits reliably; clears the full stage from any start. Verified on nesemu
  **and** FCEUX, wired in as a permanent sweep regression.
- **`tools/eve_agent.py`** — a neuroevolution agent (14→10→6 MLP + genetic algorithm). It
  **learned to clear the stage** from reward alone, and it **found a real bug** (see
  below). The trained net is saved, exported to Lua, and verified on FCEUX.

```bash
python tools/test_eve_autopilot.py    # heuristic playtester — clears the full stage
python tools/eve_agent.py 25          # retrain the neural agent (25 generations)
```

### The bug the AI found

The neuroevolution agent reward-hacked an **8-bit wraparound** in the treasure's collision
check — `(P_X+4) - screenX` wraps to a small positive at the far-left edge and falsely
fires the gem. Fixed with a carry-based distance check. Structured-state self-play surfaces
edge cases scripted probes never reach — which is exactly the kind of thing an AI ROM
maker's own testing has to catch.

---

## The ROM chain

Every milestone is snapshotted into `rom/posterity/` and **never deleted**. The current
best is `eve_touchfix_2026-12-30.nes`, identical to `rom/build/eve.nes`.

| Snapshot | What it is |
|---|---|
| `eve_v1_featurecomplete_2026-12-23.nes` | First feature-complete EVE — title, walk, combat, HP, hearts, save |
| `eve_m12c_pits` → `eve_m14_spring` | Scroll stage gains pits, crawler, patrol, heal-heart, coins, springboard |
| `eve_m16_treasure_2026-12-29.nes` | End-of-trail treasure (touch-only, +5) |
| `eve_m17_stagegoal_2026-12-30.nes` | Treasure becomes the stage goal (touch → clear) |
| `eve_touchfix_2026-12-30.nes` | **Current** — fixed the 8-bit touch-exploit the AI discovered |
| `platform_v1.nes` | The "TO THE TOP" platformer |

---

## Lessons learned (the hard-won ones)

Full record in [`PROGRESS.md`](PROGRESS.md). The big ones:

1. **nesemu-clean ≠ FCEUX-clean.** A feature can pass every sim test and still freeze the
   accurate emulator. Always verify on FCEUX before calling it done.
2. **The AI found a real bug** (the 8-bit touch wraparound above). Self-play catches things
   scripted tests don't.
3. **Shape the reward for completion, not distance.** Distance-only fitness makes the agent
   skip the goal.
4. **Evaluate the way you deploy.** GA fitness measured with action noise was inflated —
   always replay the saved net with `explore=0` before claiming it learned a goal.
5. **Append new zero-page variables at the END.** Never insert mid-block — tests hardcode
   addresses.
6. **ca65 rejects `bra`** — use `jmp`.

---

## Quick start (new machine)

**Requirements:** Python 3 + Git. Everything is vendored — assembler, emulator, and sim
all live in this repo.

```bash
python tools/mk.py build eve               # build any ROM -> rom/build/eve.nes
python tools/sweep_eve.py                  # 29-test regression suite
python tools/test_eve_autopilot.py         # heuristic playtester clears the full stage
python tools/eve_agent.py 25               # train the neural agent
```

Build, sim, and self-play env all use repo-relative paths, so these work from a fresh
clone. (The FCEUX `.lua` probes under `rom/build/` carry machine-specific output paths —
adjust the `OUT` constant to run them elsewhere.)

---

## Directory layout

```
mequanes/
├── rom/
│   ├── src/                   assembly source for every game (platform, runner, eve, + harnesses)
│   ├── build/                 built ROMs + FCEUX probes (.lua) + the trained agent net
│   └── posterity/             every milestone snapshot (never deleted)
├── tools/                     builder, test sweep, + the self-play system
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

---

## Documentation map

| Doc | What's in it |
|---|---|
| [`README.md`](README.md) | This overview — the AI ROM maker goal + every game |
| [`PROGRESS.md`](PROGRESS.md) | The full milestone log — every feature, every bug |
| [`EVE-DESIGN.md`](EVE-DESIGN.md) | EVE's design blueprint |
| [`hermes-skills/nes-rom-dev/`](hermes-skills/nes-rom-dev/) | The ROM-development playbook |
| [`hermes-skills/game-selfplay-agents/`](hermes-skills/game-selfplay-agents/) | The self-play / testing playbook |
| [`docs/fceux-local-changes.patch`](docs/fceux-local-changes.patch) | Our FCEUX emulator edits |

---

*Built with Hermes Agent. The goal is an AI that makes NES ROMs — the games above are the
evidence it's working.*