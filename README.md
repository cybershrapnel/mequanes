# Mequanes — an NES dev lab, three homebrew games, and an AI that tests them

> The complete, archived working environment behind a set of original NES games built
> from scratch in 6502 assembly: the **EVE** platformer, **MEQUANES: TO THE TOP**, and
> **DODGE** — plus the custom toolchain, emulator rebuild, test harness, and an **AI
> self-play system** that plays the games and finds real bugs. Archived whole so the
> whole thing can be picked up and continued from any machine.

---

## TL;DR

| | |
|---|---|
| 🎮 **The games** | **EVE** (Zelda 2 × Ninja Gaiden platformer), **TO THE TOP** (3-level platformer), **DODGE** (score-attack dodger) — all in assembly |
| 📦 **Current EVE build** | `rom/build/eve.nes` (the `touchfix` milestone) |
| ✅ **Test suite** | `python tools/sweep_eve.py` — 29 regression tests on the fast sim |
| 🤖 **Self-play** | `tools/eve_env.py` + `eve_autopilot.py` + `eve_agent.py` — an AI that plays the game *and found a real ROM bug* |
| 🕹️ **The game hub** | the synced NES games are served by a companion hub app (`simulation_v2/hub`) |
| 📜 **Build log** | [`PROGRESS.md`](PROGRESS.md) — every milestone, every bug, what worked and what didn't |
| 📐 **Design doc** | [`EVE-DESIGN.md`](EVE-DESIGN.md) |
| 🧠 **Playbooks** | [`hermes-skills/`](hermes-skills/) — `nes-rom-dev` + `game-selfplay-agents` |

---

## Quick start (new machine)

**Requirements:** Python 3 (recent) + Git. Everything is vendored — the assembler
(cc65), the emulator (FCEUX), and the nesemu simulator all live in this repo.

```bash
# Build any ROM   (ca65 + ld65 from toolchain/)
python tools/mk.py build eve               # -> rom/build/eve.nes

# Run the EVE regression suite   (fast deterministic sim)
python tools/sweep_eve.py                  # 29 tests

# Heuristic AI playtester — clears the full EVE stage
python tools/test_eve_autopilot.py         # -> RESULT: AUTOPILOT OK

# Train the neural agent (25 generations)
python tools/eve_agent.py 25
```

The build, the sim, and the self-play env all use repo-relative paths, so these work
as-is from a fresh clone. (The FCEUX `.lua` probes under `rom/build/` carry
machine-specific output paths — adjust the `OUT` constant to run them elsewhere.)

---

## The games

Three complete homebrew games were built here, each with its own source in `rom/src/`
and verified on **both** emulators (the fast nesemu sim *and* FCEUX's accurate PPU).

### 🩸 EVE — the main project (`eve.nes.asm` → `eve.nes`)

A Zelda 2 × Ninja Gaiden–style platformer starring a ruby-red heroine. The full design
blueprint is [`EVE-DESIGN.md`](EVE-DESIGN.md); the build log is [`PROGRESS.md`](PROGRESS.md).

EVE grew milestone-by-milestone (M0 scaffold → M18 self-play): title screen, walk/run,
whip combat, an HP system with heart containers, contact damage + game-over, a save
system, an overworld hub, a world map, and the centerpiece **scroll stage** — a
hills → pits → patrolling-enemy → heal-heart → coin-trail → springboard run that ends at
a treasure which clears the stage. The current build is the `touchfix` milestone (see
[The ROM chain](#the-rom-chain)).

### 🧗 MEQUANES: TO THE TOP (`platform.nes.asm` → `platform.nes`)

A 3-level vertical platformer (32K PRG + 8K CHR). Checker-bordered title
("MEQUANES / TO THE TOP / PRESS START") → walk/jump climb → flag. Level 1 is a
staircase-to-flag, level 3 an island set; multi-level progression via generated tables.
**Verified:** nesemu sim 21/21, a scripted speedrun reaching WIN at step 417, and FCEUX
title/game/win pixel checks. Variants: `platform_lv2`, `platform_lv3`, `platform_stomp`,
`platform_win0`, `platform_v1`.

### 🏃 DODGE (`runner.nes.asm` → `runner.nes`)

A score-attack dodger with a full state machine: TITLE → PLAY (with a numeric score HUD)
→ GAME OVER (lives = 0) / YOU WIN (score ≥ 100) → back to title. Difficulty ramps over
time, lanes move, and it has a complete sound identity (dodge blip, hit, game-over, and
a win jingle). **Verified** on nesemu + FCEUX. Variants: `runner_win0`, `runner_win15`.

### 🧪 Development / test ROMs

A set of small harnesses used to build and verify the games — `template.nes` (the starter
template), `test_solid.nes` / `testtpl.nes` (collision + template tests), `sprite.nes`,
`title.nes`, `scroll.nes` (scroll-engine scratch), `game.nes` / `hello.nes` / `input.nes`
(boot / input harnesses). They're kept because the test suite and the toolchain depend on
them.

### 🔬 Reverse-engineering reference (`re/`)

`re/bombsweeper.nes` + `bombsweeper_disasm.asm` + `bombsweeper_map.txt` are the
reverse-engineering workspace for a public-domain NES title (BombSweeper) — reference
material studied while building the engine, **not** an original game.

---

## The ROM chain

Every EVE milestone is snapshotted into `rom/posterity/` and **never deleted** (kept for
posterity). The current best is `eve_touchfix_2026-12-30.nes`, identical to
`rom/build/eve.nes`.

| Snapshot | What it is |
|---|---|
| `eve_v1_featurecomplete_2026-12-23.nes` | First feature-complete EVE — title, walk, combat, HP, hearts, save |
| `eve_m12c_pits_2026-12-23.nes` | Scroll stage gains pits to jump |
| `eve_m12d_enemy_2026-12-23.nes` | Scroll stage gains a whip-killable crawler |
| `eve_m12e_patrol_2026-12-23.nes` | Enemy patrol behavior |
| `eve_m12f_heart_2026-12-23.nes` | Heal-heart collectible |
| `eve_m13_coins_2026-12-23.nes` | Coin trail |
| `eve_m14_spring_2026-12-24.nes` | Springboard |
| `eve_m16_treasure_2026-12-29.nes` | End-of-trail treasure (touch-only, +5) |
| `eve_m17_stagegoal_2026-12-30.nes` | Treasure becomes the stage goal (touch → clear) |
| `eve_touchfix_2026-12-30.nes` | **Current** — fixed the 8-bit touch-exploit the AI discovered |
| `platform_v1.nes` | The "TO THE TOP" platformer |

---

## The self-play / testing system

The part that makes this repo different: the games **test themselves** with AI.

- **`tools/eve_env.py`** — a gym-style environment over the fast sim. Because the ROM
  keeps its whole state in zero-page, the observation is a tiny **structured** 14-dim
  vector (position / velocity / grounded / terrain-ahead / enemy) — not pixels. That's
  the key advantage over pixel-based Mario-AI projects: fast + exact.
- **`tools/eve_autopilot.py`** — a terrain-aware heuristic player. Reads the level ahead
  and jumps pits reliably; clears the full stage from any start. Verified on nesemu
  **and** FCEUX, and wired in as a permanent sweep regression (`test_eve_autopilot`) so a
  navigation break fails the suite.
- **`tools/eve_agent.py`** — a neuroevolution agent (14→10→6 MLP + genetic algorithm).
  It **learned to clear the stage** from reward alone, and it **found a real bug** (see
  below). The trained net is saved (`eve_agent_best.json`), exported to Lua
  (`eve_agent_net.lua`), and verified on FCEUX (`probe_fceux_agent.lua`).

```bash
python tools/test_eve_autopilot.py    # heuristic playtester — clears the full stage
python tools/eve_agent.py 25          # retrain the neural agent (25 generations)
```

### The game hub

The finished ROMs are played through a companion **game hub** app (`simulation_v2/hub`),
which serves them from its `public/nes/roms/` "synced NES games" section. The hub is a
separate project (its own app + server); the games themselves and the whole dev/test
environment live in this repo.

---

## Lessons learned (the hard-won ones)

The full record is in [`PROGRESS.md`](PROGRESS.md). The big ones:

1. **nesemu-clean ≠ FCEUX-clean.** A feature can pass every sim test and still freeze
   the accurate emulator (milestone M15 did). Always verify scroll-stage additions on
   FCEUX before calling them done.
2. **The AI found a real bug.** The neuroevolution agent reward-hacked an **8-bit
   wraparound** in the treasure's collision check — `(P_X+4) - screenX` wraps to a small
   positive at the far-left edge and falsely fires the gem. Fixed with a carry-based
   distance check. Structured-state self-play surfaces edge cases scripted probes never
   reach.
3. **Shape the reward for completion, not distance.** Distance-only fitness makes the
   agent skip the goal (jump over the treasure). Completion must be strictly positive.
4. **Evaluate the way you deploy.** GA fitness measured with action noise was inflated —
   the saved argmax policy didn't actually clear. Always replay the saved net with
   `explore=0` before claiming it learned a goal.
5. **Append new zero-page variables at the END.** Never insert mid-block — the combat
   tests hardcode addresses.
6. **ca65 rejects `bra`** — use `jmp`.

---

## Toolchain + emulator

- **`toolchain/`** — cc65 (ca65 assembler + ld65 linker), vendored. Build with
  `python tools/mk.py build <name>`.
- **`emulator/`** — FCEUX, vendored + rebuilt. Our local edits (the Lua engine the
  probes drive, plus the vcxproj) are captured in
  [`docs/fceux-local-changes.patch`](docs/fceux-local-changes.patch); the upstream base
  commits are in `docs/toolchain-base.txt`.
- **`nesemu.py`** — the fast, deterministic NES simulator the regression suite runs on.

---

## Directory layout

```
mequanes/
├── rom/
│   ├── src/                   assembly source for every game (eve, platform, runner, + harnesses)
│   ├── build/                 built ROMs + FCEUX probes (.lua) + the trained agent net
│   └── posterity/             every EVE milestone snapshot (never deleted)
├── tools/                     test harness + the self-play system
├── emulator/                  FCEUX (vendored; our Lua-engine edits captured in docs/)
├── toolchain/                 cc65 assembler (vendored)
├── nesemu.py                  the fast deterministic NES sim the tests run on
├── hermes-skills/             the nes-rom-dev + game-selfplay-agents playbooks
├── docs/                      fceux-local-changes.patch, toolchain-base.txt
├── re/                        BombSweeper reverse-engineering reference
├── recovered-chats/           recovered session transcripts
├── PROGRESS.md                the full build log (what worked / what didn't)
├── EVE-DESIGN.md              the EVE design blueprint
└── README.md                  this file
```

---

## Documentation map

| Doc | What's in it |
|---|---|
| [`README.md`](README.md) | This overview |
| [`PROGRESS.md`](PROGRESS.md) | The full milestone log — every feature, every bug, what worked / didn't |
| [`EVE-DESIGN.md`](EVE-DESIGN.md) | EVE's design blueprint |
| [`hermes-skills/nes-rom-dev/`](hermes-skills/nes-rom-dev/) | The ROM-development playbook (build / verify workflow) |
| [`hermes-skills/game-selfplay-agents/`](hermes-skills/game-selfplay-agents/) | The self-play / testing playbook |
| [`docs/fceux-local-changes.patch`](docs/fceux-local-changes.patch) | Our FCEUX emulator edits |

---

*Built with Hermes Agent. The games, the self-play system, the emulator rebuild, and the
test harness are all part of this archive.*