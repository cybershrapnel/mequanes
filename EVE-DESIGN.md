# EVE — design blueprint (the "go big" project)

Status: DESIGN (M0). Scaffold + pipeline next. This doc is the contract; PROGRESS.md
tracks live state. Everything here builds on the verified `nes-rom-dev` skill knowledge
(template v2 engine, platformer level system, runner state machine/odometer/APU, FCEUX
pixel-verification discipline).

---

## 1. Vision

A **Zelda 2 × Ninja Gaiden** action-adventure for NES, starring **Eve** — the user's
avatar. Fancy title screen, battery-backed **save game slots**, an explorable **overworld**,
and **fight-mode** combat stages. "Ninja Gaiden quality" = responsive action platforming,
hordes of enemies, multi-phase bosses, tight controls — not pixel-art fidelity.

Genre DNA:
- **Zelda 2:** overworld exploration, dungeons, XP/leveling, items, HP hearts, currency,
  battery save (3 slots).
- **Ninja Gaiden:** fast run/jump/climb combat, scrolling action stages, enemy waves,
  bosses, "fight-mode" arena levels.

## 2. Eve — character spec

Ruby-red-haired pinup girl, long **pigtails**, **glowing red eyes**.
- **Hair:** ruby red (pigtails animate — swing on run/jump/whip).
- **Eyes:** glow red (emissive — brighten in the dark / during Madness).
- **Top:** purple sports top with **"NCZ"** (NanoCheeZe) — legible on the title portrait,
  suggested by a contrasting stitch pattern on the small in-game sprite.
- **Skirt:** blue cheer skirt (flutter animates on run/jump).
- **Leggings:** red lace leggings.
- **Boots:** green boots.

Sprite budget: **16×24** (2×3 tiles = 6 tiles/frame). Sprite palettes (3 colors + transparent
each, 2 palettes = 6 colors): pal0(attr0) = red / skin / white; pal1(attr1) = blue / purple /
green. Frames needed: idle, run(2-4), jump, fall, whip-attack, hurt, (bomb-throw),
(laser), (madness aura). Title portrait: 32×32 (16 tiles) or larger.

**Palette-allocation constraint (real NES art limit — plan tiles around it):** each 8×8 tile
carries ONE attr byte → ONE palette, so a tile row cannot mix pal0 and pal1 colors. Eve's outfit
spans both palettes (red hair/eyes/leggings + skin + white = pal0; blue skirt + purple top + green
boots = pal1), so allocate per tile-row and simplify where they'd collide:
- head row (attr0): red hair + pigtails + skin face + white/red glowing eyes — all pal0 ✓.
- torso row (attr1): purple top (NCZ suggested by a contrasting stitch) + purple sleeves — accept
  sleeves = purple (no skin arms) to avoid a pal0/pal1 clash in one tile; OR split arms into the
  head tile's lower row if skin is needed.
- legs row: skirt (blue, attr1) vs leggings (red, attr0) vs boots (green, attr1) — three palettes'
  colors in one 8px band. Resolution: skirt+boots on attr1 tiles, red leggings on an attr0 tile is
  impossible in one row → either (a) shift the split (skirt bottom of torso row, leggings+boots on
  one row with boots green/leggings red → still clashes), or (b) simplify: make leggings red read as
  part of the skirt shadow / boots tall (green) so the legs row is attr1 (blue skirt + green boots)
  with red leggings hinted on the attr0 head/torso boundary. Decide the exact split when authoring;
  the silhouette (pigtails + skirt + tall boots) must read first, exact color fidelity second.
Author ALL tiles 8+8 planar (skill rule). Verify by computing expected pixel counts from the CHR
bytes, never by eye.

CHR budget: 8 KiB = 512 tiles. Eve (~20-30 tiles w/ anim) + enemies + bosses + overworld
tiles + title art + HUD — comfortable, but art is the long pole.

## 3. Abilities (the fun part)

| Ability | Input | Effect | Flavor |
|---|---|---|---|
| **Pigtail wormhole whip** | A | Mid-range horizontal whip arc (melee). Upgradeable (range/speed). | Whip strike rips a small wormhole (vfx). |
| **Black hole bomb** | B | Throwable (limited ammo). Explodes into a black hole: pulls in enemies + area damage. | Gravity bomb. |
| **Red eye laser** | Select+A | Ranged beam, costs magic. Pierces. | Eyes glow before firing. |
| **Magenta Madness** | Select+B (magic full) | Power-up mode: ×2 damage, speed up, magenta aura + eye glow, brief invuln. | Berserk capstone. |

Magic meter: fills from kills/coins/pickups; spent on laser + Madness. HP = hearts (Zelda 2).

## 4. Engine architecture

Built on proven pieces (no new engine inventions until needed):
- **template v2** NMI-single-writer PPU, pacing gate (GATE), NMI input + edge detect.
- **Smooth scroll** (FCEUX-verified, scroll.nes): camera follows Eve over a tilemap larger
  than one screen; NMI writes two $2005 per frame. Camera = clamped to area bounds.
- **Tilemap + collision:** generalize platform.nes's ROWPTR/`(LPTR),y` tile collision to a
  scrolling window over a big area grid (script-generated + validated, like gen_plat_level).
- **State machine:** runner.nes pattern (TITLE → MENU → OVERWORLD/STAGE → … → save/end),
  GAME_STATE zpage + late mirror for probes.
- **Combat:** whip/bomb/laser = hitbox sprites vs enemy hitboxes (AABB), enemy AI patrols/
  chasers, contact damage + i-frames (platform.nes INVULN pattern).
- **Progression:** XP/level (attack+HP up), items (whip upgrade, bomb capacity, laser,
  madness unlock), currency (NCZ coins), HP hearts. Odometer HUD (runner pattern) extended
  to hearts/magic/ammo.
- **APU:** sfx recipes verified (blip/jump/coin/hit/over/stomp/win); add whip/bomb/laser/
  madness + a title theme + stage loop (pulse/triangle/noise).

## 5. World structure

- **Fancy title screen:** Eve portrait + "EVE" logo + menu (New Game / Continue / …),
  checker border (platform/runner pattern), attract animation.
- **Save slots:** 3 slots, battery SRAM (see §6). Title menu picks a slot.
- **Overworld:** scrollable map areas (~2-4 screens each), Eve explores on foot; entrances to
  **fight-mode stages** / dungeons / shops.
- **Fight-mode stages:** dedicated combat levels — enemy waves in an arena, miniboss/boss at
  the end, reward (item/heart container/XP). These are the "Ninja Gaiden" core.
- **Dungeons (later):** multi-room puzzle/combat sub-areas (Zelda 2 flavor).
- **Bosses:** multi-phase, telegraphed attacks, big sprites, HP bars.

## 6. Save system (battery SRAM) — technical plan

Persistent saves need battery-backed SRAM → **mapper 1 (MMC1-style)** with the iNES battery
bit set; SRAM at $6000-$7FFF. Save slots = fixed SRAM offsets (slot 0/1/2), each a record
(HP, XP, level, items, position, area, coins) + a checksum for corruption detection.
MMC1 control register is a **serial shift** (5 writes of bit0) — bank-switch + SRAM-enable.

**Verification strategy (critical):** nesemu (our Python emulator) is NROM-only today. Two
paths:
- (a) Extend nesemu for mapper 1 + SRAM (needed for fast logic verification of banking/saves).
- (b) FCEUX-only verification for mapper/SRAM phases (FCEUX supports mapper 1 + battery saves).
Plan: build the game NROM-first (title/engine/first area fit 32 KiB), verify on nesemu; add
mapper 1 + SRAM at the save milestone, verify banking on nesemu (after extension) and saves on
FCEUX. Exact iNES header bits + MMC1 serial sequence to be confirmed against FCEUX at
implementation (nesdev wiki + FCEUX mapper1.cpp), not from memory.

## 7. Controls (NES, 2-button)

- D-pad: move / climb / aim.
- **A:** whip (primary attack). **B:** black hole bomb (throw).
- **Select+A:** red eye laser (magic). **Select+B:** Magenta Madness (magic full).
- **Start:** pause / menu.
- Run = hold direction (NG-style speed) or a tap rhythm — tune in M1.

## 8. Milestone roadmap (staged, each independently verified)

- **M0 (this turn):** design doc + scaffold `eve.nes.asm` builds + boots (template v2).
- **M1:** Eve sprite CHR (idle/run/jump) + movement/physics on a test field. Pixel-verified.
- **M2:** fancy title screen (Eve portrait + logo + menu) + state machine. FCEUX pixel-exact.
- **M3:** combat core: whip attack + basic enemy + HP hearts + i-frames.
- **M4:** scrolling camera + first overworld area (tilemap, collision, area bounds).
- **M5:** abilities: bombs, laser, Madness (+ magic meter).
- **M6:** enemy waves + first **fight-mode arena** stage + rewards.
- **M7:** area transitions + items + XP/leveling + currency.
- **M8:** first multi-phase boss.
- **M9:** save system (mapper 1 + SRAM, 3 slots) + nesemu mapper extension (or FCEUX-only).
- **M10:** more areas/stages, music, polish, difficulty curve.

## 9. Risks / open questions

- **Art is the long pole** — Eve's sprite + title portrait + enemies + bosses + tiles. Budget
  most of the effort here; use the pixel-verification discipline (compute counts from CHR).
- **nesemu mapper support** — saves/banking need either a nesemu extension or FCEUX-only
  verification. Decide at M9; don't let it block M1-M8 (NROM-first).
- **Scope creep** — "open world" can balloon. Keep areas small and few; depth over breadth.
- **32 KiB PRG ceiling** (NROM) — M1-M8 must fit; banking (M9) lifts it. If content outgrows
  NROM early, pull banking forward.
- **"NCZ" legibility** on a 16×24 sprite — suggest with a stitch pattern; full legibility only
  on the title portrait.

## 10. Immediate next steps (M0 → M1)

1. Scaffold `rom/src/eve.nes.asm` from template v2; build + boot-verify (NROM header).
2. Author Eve idle sprite (6 tiles, 8+8 planar) in CHR; render a test field; pixel-verify.
3. Add run/jump frames + animation; verify movement bbox on nesemu + FCEUX.