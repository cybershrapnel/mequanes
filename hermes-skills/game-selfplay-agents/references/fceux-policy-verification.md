# FCEUX policy verification — running a trained net on the accurate emulator

A policy that only works in the training sim is not done (sim and accurate emulator
disagree on PPU/timing). Recipe for porting a small feed-forward net (the pure-Python
GA output) into an FCEUX Lua probe and running its argmax policy on the real PPU.

## Steps
1. **Export the weights to a Lua table.** FCEUX's Lua 5.1 has no JSON parser: a ~15-line
   Python script reads the net JSON and writes `return { w1={...}, b1={...}, w2={...},
   b2={...} }` (rows as `{...}` literals, `%.9f`). The probe `dofile`s it.
2. **Hand-roll the activation.** Lua 5.1 lacks `math.tanh`; implement
   `(exp(2x)-1)/(exp(2x)+1)` with clamping at |x|>20 → ±1 (exp overflows to inf → nan
   past that).
3. **Mirror the observation function exactly.** Same state addresses, same order, same
   formulas as the training env's `observe()`. Lua is 1-indexed: obs[j] (Lua) = obs[j-1]
   (Python). Lua 5.1 has no `&`/`//`: use `% 16` and `math.floor(px/8)`.
4. **Verify read signedness before trusting the mirror — make-or-break step.** The sim's
   memory read and FCEUX `memory.readbyte` must return the same representation. Check
   empirically: drive the player into a state where a value goes negative (e.g. jump
   velocity) and print the raw read on both sides. If the sim shows 249-255 for -7..-1,
   both are unsigned → the mirror matches bit-for-bit. A signed/unsigned mismatch
   silently feeds the net garbage.
5. **Probe loop:** enter the stage via the existing navigation, then per frame: observe →
   forward → argmax → `joypad.set(1, pad[action])` (re-assert every frame; A/B are
   UPPERCASE in FCEUX Lua) → `emu.frameadvance()` → check the goal latch / state byte.
   Budget frames; log progress + result.
6. **Verdict = goal latch, not frames.** Assert the goal flag and the stage-exit state
   change, and log player-X progress so a near-miss (running past the goal) is visible.

## Gotchas
- Float accumulation order (sum-then-add-bias vs bias-then-sum) differs ~1e-14 between
  Python and Lua — harmless for argmax unless two outputs are near-tied; don't chase it.
- The action-index → joypad-table mapping must match training (watch Lua 1-indexing).
- If the probe doesn't clear but the sim does, suspect the obs mirror FIRST (signedness,
  index offset, terrain-table indexing), not the weights.
