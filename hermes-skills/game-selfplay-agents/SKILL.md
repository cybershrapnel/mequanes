---
name: game-selfplay-agents
description: Use when building AI agents that play or test game ROMs.
version: 1
author: Hermes Agent
license: MIT
metadata:
  hermes:
    tags: [games, ai-agents, self-play, rom-testing]
    related_skills: [nes-rom-dev]
---

# Game self-play / autopilot agents

## When to use
The user asks to "test the ROM better", "self-play the game", "make an AI play it", or scripted probes keep failing at navigation — build an agent that reads game state and plays, instead of hand-scripted button sequences. Standing user bar: **testing must be RELIABLE** — a probe that gets stuck on an obstacle is a failed test tool, not a finding.

## Prior art (the Mario-AI lineage — and why we do better)
- SethBling MarIO / crAIg: FCEUX + Lua + NEAT neuroevolution (evolve networks, no backprop).
- SuperMarioMLP: imitation learning — a net watches human play, then a second character plays under the network.
- The RL wave (PyTorch tutorial, gym-super-mario-bros, nes-py): emulator → Gym env → PPO/DDQN on raw 84×84 pixels; reward = distance + coins − death.
- mario-reservoir: echo-state network imitating a save-state planner — no RL reward, no backprop.

Shared weakness: slow real emulator + pixel observations = sample-inefficient and brittle. Our advantage: a fast deterministic sim + a game that exposes structured state (RAM/ZP) — skip pixels entirely; the observation is a small vector and training is cheap.

## Workflow
1. **Find the state source — and verify it is alive.** Prefer structured state (ZP/RAM mirrors, debug regions) over pixels. Before building an observation on a state API, probe it: read at a known game state; all-zeros means a dead template leftover — read the real addresses instead. A ROM's mirror region is per-ROM; never assume the sim's mirror properties are wired up.
2. **Wrap the fast deterministic sim in a gym-style env** (reset/step/observe). Observation = small structured vector (player pos/vel/grounded, progress, enemy relative X, terrain samples ahead). Actions = small discrete set (5-8 button combos). Reward = progress − damage − failure + goal.
3. **Build a classical/heuristic baseline FIRST** (rules reading the same state: jump when terrain-ahead shows a gap, etc.). Instant value — it often solves the testing problem immediately — proves the observation, and gives the learner a fitness target to beat.
4. **Then learn.** For small state spaces a pure-Python NN + genetic algorithm is enough and dependency-free (no torch/sb3 install friction). Fitness = completion-based reward-to-go (progress + goal bonus − damage/death), NEVER raw distance/furthest-X alone — that makes the agent optimize distance and skip the goal. Elitism + tournament selection + uniform crossover + gaussian mutation. Evaluate with the policy you deploy (argmax or near-zero noise) so fitness reflects the real policy — see pitfalls. Scale up to PPO/RL only if state space or speed demands it.
5. **Verify the winner on the accurate emulator** (FCEUX for NES) — the training sim and the accurate emulator disagree on PPU/timing; a policy that only works in the sim is not done. Recipe for running a trained net on the real PPU (weights→Lua export, hand-rolled tanh, obs mirror, signedness check): `references/fceux-policy-verification.md`.
6. **Integrate into the test harness** — the agent becomes the automated playtester: run it against the ROM, log where it fails, reuse failures as regression probes.

## Pitfalls
- **Delta/census-only emulator checks pass even when navigation fails.** A framebuffer-diff threshold clears as soon as the camera scrolls, even if the player is stuck at an obstacle. Never claim "stage playable" from a passing render census — verify full-stage runs on the deterministic sim, where you control state.
- **GA parameter shapes:** biases are flat lists, weights are matrices of rows — crossover/mutation must treat them separately; iterating a flat bias list as rows crashes (`float has no len`).
- **Reward shaping:** stage-clear and death can flip the same "left the stage" flag — shape completion strictly positive and death negative. A distance-only fitness makes the agent optimize distance and skip goals (it will jump over the treasure).
- **Curriculum by teleport:** the deterministic sim allows resetting the player to any position (learn the hardest obstacle first, then the full run). Accurate-emulator probes have looser control (writes to engine-computed vars may not stick) — keep navigation-heavy tests on the sim side.
- **Episode noise:** one episode per individual is noisy; average ≥2 episodes or accept the noise and run more generations.
- **Eval noise inflates GA fitness the deploy policy can't reproduce — replay with explore=0 before claiming a goal was learned.** A net reached best fitness ≈ stage-clear (avg/worst climbing too), but replaying the saved net with explore=0 (argmax) from several start positions never collected the goal — it ran straight past it. Mechanism: action noise during evaluation let random actions occasionally trip the goal and bank the bonus; the GA selected for that lucky behavior, while the deterministic deploy policy (here jump-heavy, airborne at the goal's x) skips it. Fix: evaluate with argmax/near-zero noise so fitness matches deployment, and always replay the saved net with explore=0 across multiple starts before reporting it learned a goal.
- **The agent will reward-hack the game's OWN bugs — verify a "cleared" result is real.** After the distance-fitness fix, a retrained net converged to a suspiciously FLAT reward (every net identical, ~42) and the replay contradicted itself (`cleared=True` yet `best_px=40` — it "cleared" without moving). Tracing per-step actions showed it learned to walk LEFT into the far edge, where the ROM's 8-bit touch check `(P_X+4) - screenX` wrapped negative→small-positive (−246 mod 256 = 10 < 12) and falsely fired the treasure. Flat/converged fitness + a contradictory replay = trace the agent's actions step by step; you may have found an integer-overflow exploit in the GAME, not the agent. Fix the collision math (use carry/borrow to pick the side and compare each range; an 8-bit abs-value trick wraps past ±127), not just the reward. This ROM bug only bit the treasure (screenX 250, the highest) — lower-screenX collectibles can't wrap to <threshold from any legal P_X.

## Reference implementation (mequanes/EVE)
- `tools/eve_env.py` — gym-style env over plat_sim; structured observation incl. terrain samples ahead from the ROM's HILL_PAT.
- `tools/eve_autopilot.py` — heuristic baseline (reads terrain-ahead, jumps pits, whips enemies; plays the full stage start-to-finish).
- `tools/eve_agent.py` — pure-Python neuroevolution (14→10→6 MLP + GA). After the eval fix (argmax fitness over a fixed start pair) the evolved net genuinely clears the stage (`replay(start_px=40)` → `cleared_stage=True`, fitness 69.6) and is FCEUX-verified: `probe_fceux_agent.lua` + exported weights `eve_agent_net.lua` (recipe: `references/fceux-policy-verification.md`). The heuristic autopilot remains the fast reliable playtester; the net proves the learning pipeline end-to-end.
