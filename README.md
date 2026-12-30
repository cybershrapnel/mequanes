# Mequanes — an NES dev lab + AI self-play testing system

> A complete, archived NES development environment: an original platformer (**EVE**)
> written from scratch in 6502 assembly, the toolchain / emulator / test-harness used
> to build it, and an **AI self-play system** that plays and tests the game
> automatically — and already found a real ROM bug. Archived whole so development can
> continue from any machine.

## TL;DR

| | |
|---|---|
| 🎮 **The game** | *EVE* — a Zelda 2 × Ninja Gaiden–style NES platformer starring a ruby-red heroine, built milestone-by-milestone in assembly |
| 📦 **Current ROM** | `rom/build/eve.nes` (the `touchfix` milestone — see [The ROMs](#the-roms)) |
| ✅ **Test suite** | `python tools/sweep_eve.py` — 29 regression tests on the fast deterministic sim |
| 🤖 **Self-play** | `tools/eve_env.py` + `eve_autopilot.py` + `eve_agent.py` — the AI tester |
| 📜 **Detailed log** | [`PROGRESS.md`](PROGRESS.md) — every milestone, what worked and what didn't |
| 📐 **Design doc** | [`EVE-DESIGN.md`](EVE-DESIGN.md) |
| 🧠 **Playbooks** | [`hermes-skills/`](hermes-skills/) — `nes-rom-dev` + `game-selfplay-agents` |

## Quick start (new machine)

**Requirements:** Python 3 (recent) + Git. The repo is self-contained — the assembler
(cc65), the emulator (FCEUX), and the nesemu simulator are all vendored.

```bash
# 1. Build the ROM   (ca65 + ld65 from toolchain/)
python tools/mk.py build eve                  # -> rom/build/eve.nes

# 2. Run the regression suite   (fast deterministic sim, nesemu.py)
python tools/sweep_eve.py                     # 29 tests

# 3. Heuristic playtester — clears the full stage
python tools/test_eve_autopilot.py            # -> RESULT: AUTOPILOT OK
```

The build, the sim, and the self-play env all use repo-relative paths, so these work
as-is from a fresh clone. (The FCEUX `.lua` probes under `rom/build/` carry
machine-specific output paths — adjust the `OUT` constant if you run them elsewhere.)

## The game: EVE

*EVE* is an original NES platformer in the spirit of Zelda 2 × Ninja Gaiden. The full
design blueprint lives in [`EVE-DESIGN.md`](EVE-DESIGN.md); the build log in
[`PROGRESS.md`](PROGRESS.md). The scroll stage is a
hills → pits → patrolling-enemy → heal-heart → coin-trail → springboard run that ends
at a treasure which clears the stage. It was built milestone-by-milestone (M0 scaffold
→ M18 self-play), each verified on **both** emulators before moving on.

## The ROMs

Every milestone is snapshotted into `rom/posterity/` and **never deleted** (kept for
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
| `platform_v1.nes` | The earlier platformer ROM ("TO THE TOP") |

More test ROMs live in `rom/build/`: `platform_lv2/lv3/stomp/win0`, `game.nes`,
`hello.nes`, `input.nes`.

## Directory layout

```
mequanes/
├── rom/
│   ├── src/eve.nes.asm      EVE source (the whole game, in assembly)
│   ├── build/eve.nes        current build + FCEUX probes (.lua) + the trained agent net
│   └── posterity/           every milestone snapshot (never deleted)
├── tools/                   test harness + the self-play system (see below)
├── emulator/                FCEUX (vendored; our Lua-engine edits captured in docs/)
├── toolchain/               cc65 assembler (vendored)
├── nesemu.py                the fast deterministic NES sim the tests run on
├── hermes-skills/           the nes-rom-dev + game-selfplay-agents playbooks
├── docs/                    fceux-local-changes.patch, toolchain-base.txt
├── recovered-chats/         recovered session transcripts
├── PROGRESS.md              the full build log (what worked / what didn't)
├── EVE-DESIGN.md            the game design doc
└── README.md                this file
```

## The self-play / testing system

The part that makes this repo different: the game **tests itself** with AI.

- **`tools/eve_env.py`** — a gym-style environment over the fast sim. Because the ROM
  keeps its whole state in zero-page, the observation is a tiny **structured** 14-dim
  vector (position / velocity / grounded / terrain-ahead / enemy) — not pixels. That's
  the key advantage over pixel-based Mario-AI projects: fast + exact.
- **`tools/eve_autopilot.py`** — a terrain-aware heuristic player. Reads the level
  ahead and jumps pits reliably; clears the full stage from any start. Verified on
  nesemu **and** FCEUX, and wired in as a permanent sweep regression
  (`test_eve_autopilot`) so a navigation break fails the suite.
- **`tools/eve_agent.py`** — a neuroevolution agent (14→10→6 MLP + genetic algorithm).
  It **learned to clear the stage** from reward alone, and it **found a real bug** (see
  below). The trained net is saved (`eve_agent_best.json`), exported to Lua
  (`eve_agent_net.lua`), and verified on FCEUX (`probe_fceux_agent.lua`).

```bash
python tools/test_eve_autopilot.py    # heuristic playtester — clears the full stage
python tools/eve_agent.py 25          # retrain the neural agent (25 generations)
```

## Lessons learned (the hard-won ones)

The full record is in [`PROGRESS.md`](PROGRESS.md). The big ones:

1. **nesemu-clean ≠ FCEUX-clean.** A feature can pass every sim test and still freeze
   the accurate emulator (M15 did). Always verify scroll-stage additions on FCEUX
   before calling them done.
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

## Toolchain + emulator

- **`toolchain/`** — cc65 (ca65 assembler + ld65 linker), vendored. Build with
  `python tools/mk.py build <name>`.
- **`emulator/`** — FCEUX, vendored + rebuilt. Our local edits (the Lua engine the
  probes drive, plus the vcxproj) are captured in
  [`docs/fceux-local-changes.patch`](docs/fceux-local-changes.patch); the upstream base
  commits are in `docs/toolchain-base.txt`.
- **`nesemu.py`** — the fast, deterministic NES simulator the regression suite runs on.

## Documentation map

| Doc | What's in it |
|---|---|
| [`README.md`](README.md) | This overview |
| [`PROGRESS.md`](PROGRESS.md) | The full milestone log — every feature, every bug, what worked / didn't |
| [`EVE-DESIGN.md`](EVE-DESIGN.md) | The game's design blueprint |
| [`hermes-skills/nes-rom-dev/`](hermes-skills/nes-rom-dev/) | The ROM-development playbook (build / verify workflow) |
| [`hermes-skills/game-selfplay-agents/`](hermes-skills/game-selfplay-agents/) | The self-play / testing playbook |
| [`docs/fceux-local-changes.patch`](docs/fceux-local-changes.patch) | Our FCEUX emulator edits |

---

*Built with Hermes Agent. The self-play system, the emulator rebuild, and the test
harness are all part of this archive.*