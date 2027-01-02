# mequanes PROGRESS (persistent state — read this first after any session loss)

Last updated: 2027-01-02 — **ALL FIVE GAMES BUILT + AT REGRESSION PARITY; 6th genre CHASE (maze-chase) v2: the maze RENDERS (walls/corridors/player pixel-verified; collision next).**
Every genre now has a standard sweep: EVE `sweep_eve` (29), Defender `sweep_defender` (7),
Breakout `sweep_breakout` (7), TO THE TOP `sweep_platform` (plat_sim 21 + test_platform 46 = 67),
and **NEW 2027-01-01: DODGE `sweep_runner` (runnercheck pixel/render + test_runner 41 logic checks)**.
**NEW 2027-01-01: `tools/sweep_all.py`** — whole-project one-command health check: builds + sweeps all
five games, one combined verdict table, exit 0 only if every build AND sweep passes (`--only <game>` /
`--list` / `--no-build` for bounded runs). The AI ROM maker pipeline's verification gate, and the fastest
way to check a fresh clone on another machine. **Verified portable 2027-01-01: a fresh `git clone` of the
committed state (32 MiB / 9313 files) builds + verifies green using ONLY the clone's own committed
toolchain — `mk.py` resolves everything via `Path(__file__)`, zero machine-specific paths — so the repo
truly works from another machine. Full 5-game `sweep_all` run also confirmed 5/5 GREEN (eve 29/29,
defender 7/7, breakout 7/7, platform 2/2, runner 2/2).**
**Human-face (webui) VERIFIED WORKING 2027-01-01:** `tools/webui/server.py 8765` had gone down (killed
in a session cleanup) — restarted and confirmed end-to-end: boots DODGE, emulates into ST_PLAY (ZP reads
PLAYER_Y=120, LIVES=3, GAME_STATE=1), renders the real game screen (vision-confirmed: player/obstacles/
lives/score), and `/api/state` + `/api/zp` + `/api/frame` (PNG) all answer. Serves at http://localhost:8765.
**Scaffold workflow VERIFIED 2027-01-01:** `mk.py new <name>` → `build` → `check` yields a valid booting ROM
from `template.nes.asm` (BUILD_OK; nesemu renders; exit 0) — the maker's "start a new game" path works. Gotcha:
`nesemu.py`'s check runs a hardcoded "MEQUANES text region" probe (nesemu.py:892, row 14 cols 12-19) that prints
informational `text-region mismatches` for any ROM not painting that exact text (the template + the five games);
it still exits 0 — noise, not a ROM bug.
**NEW 2027-01-02: SIXTH GENRE STARTED — CHASE (a maze-chase, Pac-Man-like).** `mk.py new chase`
scaffolded `rom/src/chase.nes.asm` from the template. **v1 = a D-pad-movable player** (the first step of
a maze-chase: grid maze + collecting dots + a pursuing enemy come in later versions). Implementation:
PPUMASK_M `%00001010`→`%00011010` (BG+sprites — bit4 is the sprite-enable in nesemu, matching runner +
EVE); sprite palette 0 color1 = `$30` (white) at `$3F11`; CHR tile 2 = solid 8×8 player (plane0 `$FF`,
plane1 `$00` → color 1); ZP `P_X=$0F`/`P_Y=$10`; MAIN-loop hook reads PAD_STATE (bit0=R bit1=L bit2=D
bit3=U), moves the player ±2px/frame, clamps to the play area X[8,240]/Y[8,224], and writes OAM sprite 0
(y,tile,attr,x at `$0200`) — the NMI DMAs `$0200` every frame so the shadow write is all it takes.
**VERIFIED on webui + nesemu (real emulation, not just probes):** boots clean; baseline P_X/P_Y = 120/116;
RIGHT → P_X 120→178→**clamps exactly at 240**; UP → P_Y 116→78; LEFT → P_X →182; DOWN → P_Y →154; and the
white player sprite is vision-confirmed on-screen at right-of-center mid-height. Also fixed a pre-existing
`***` comment corruption in `template.nes.asm` line 60 (`GATE=***` → `GATE=$00`) — the template is the
source every scaffold copies, so this keeps future `mk.py new` output clean.
**NEW 2027-01-02: CHASE v2 — the maze RENDERS.** `tools/gen_maze.py` (recursive
backtracker + braid → loops, no dead-end traps) emits NT_DATA (32×30 tile grid,
0=open/3=wall) + NT_ROWS row-pointers + ASCII preview; committed as
`rom/src/chase_maze.asm` (`.include` — ca65 resolves it relative to the source
dir). `chase.nes.asm` renders the maze with a sequential 960-byte nametable fill
(ZP `MZPTR=$11-$12`), TILE_WALL=3 solid wall (BG color1), player spawns on the maze
start tile (col2,row2 → P_X/P_Y=16). Neutralized the template border palette-cycle
(PAL_CYCLE all `$16`) so the walls are STABLE. **VERIFIED by pixel sampling (new
`tools/pixcheck.py`): walls=`$16` red-orange (219,40,0), open=`$0F` black,
border=`$06` dark-red checker, white player 64px at spawn — walls uniform/stable.**
⚠️ LESSON: the vision model INVERTED the red/black naming (claimed walls=black /
open=red) across two reads — pixels are ground truth; verify color with pixcheck,
never vision alone. Player still moves free (v1); **wall collision + corridor movement = v2b/next.**
**NEW 2027-01-02: CHASE v2b — corridor movement + wall collision; the maze is SOLID.** v1's free ±2px drift is replaced by Pac-Man-style tile-to-tile navigation: `_move_player` walks the player toward target tile `(T_X,T_Y)`; on arrival `_mp_decide` turns if the held direction's neighbour is open, else continues straight if open, else halts. `DirOpen` probes the neighbour via the NT_ROWS row-pointers (wall=TILE_WALL) with off-grid bounds checks; DIR_DX/DY + DIR_DX2/DY2 delta tables drive target math and the 2px step. New ZP T_X/T_Y/P_DIR/P_WANT + CL_* scratch (25/26 bytes). **VERIFIED on real emulation (webui+nesemu):** RIGHT → P_X 16→80 (col2→col10 on row2) then halts exactly at the col-11 wall (P_DIR→0, never enters P_X=88); DOWN at (10,2) → turns south (P_Y 16→38, P_X column-locked at 80); OAM sprite0=(y38,tile2,x80)==P_X/P_Y. Bugs fixed en route: (1) the at-target check needed three `asl` (×8) not one (×2) — the player never registered as on-tile; (2) `lda (CL_PTR),x` is illegal — the 6502 indirect-indexed mode is `(zp),y` only (column now in Y). Posterity: chase_v2b.nes. **Next: dots+score (v2c), then a pursuing enemy (v3).**
**NEW 2027-01-02: CHASE v2c — the dots! Corridors now carry peach dots the player eats.** CHR tile 4 = 2×2 centered dot (BG color 3); palette $3F03 = $36 peach (EVE-confirmed (255,190,178), distinct from the white player); render remapped so open tiles draw the dot tile. Eating: `_mp_eat` (runs when the player stands on a tile) computes the nametable cell ($2000 + T_Y*32 + T_X) into **DOTRM (free RAM $0300-$0302 — ZEROPAGE full at 25/26)** + flags the NMI, which blanks the cell in vblank (rule 9) then **re-asserts scroll** so the $2006/$2007 write can't offset the frame. **VERIFIED (pixcheck, real emulation):** ~367 dots render peach; walk right col2→col10 → passed tiles go black (eaten), untaken stay peach, walls unmoved, P_X=80. **Next: dots-left counter + win (v2c-2), then a pursuing enemy (v3).**
**NEW 2027-01-02: CHASE v3 — the enemy hunts you!** A chaser spawns bottom-right (tile 24,26) and greedily chases the player through the corridors. Same tile-to-tile corridor movement as the player, but its next direction comes from AI: `_me_decide`/`EN_TRY` try all 4 neighbours and keep the open one that minimises Manhattan distance to the player tile (the braided maze has few dead ends, so it rarely sticks). Enemy state lives in free RAM ($0303-$030D; ZEROPAGE is full); tile reads reuse CL_PTR (free during the enemy's turn, since player and enemy move sequentially). Renders as OAM sprite 1, sprite palette 1 = $19 → green (0,150,0) — distinct from the white player, red walls, peach dots. **VERIFIED (emulation + pixcheck):** spawns (192,208), AI heads straight for the player; after 60 frames closed 46→30 tiles (state [128,148,16,18,4]); OAM sprite 1 tracks it exactly; 64 green px on screen. **Next: catch/collision (v3c), then dots-left counter + win.**
**NEW 2027-01-02: CHASE v3c — the hunter can catch you!** GAME_OVER ($030E): `_me_oam` checks |E_X-P_X|≤6 AND |E_Y-P_Y|≤6 every frame; MAIN then freezes both movers (the NMI keeps rendering) and blinks the enemy via FRAME bit 2 — `$0204` toggles between E_Y and $F0 (off-screen), a visible CAUGHT signal with no font needed. **VERIFIED (emulation):** poked the enemy next to the idle player → GAME_OVER=1; E/P positions identical after +20f; $0204 blinked 16→240→16 across 4-frame windows; RIGHT-50f regression still P_X=80. **Found:** greedy chase dithers at junctions (600-frame idle run closed only 46→20 tiles) — the no-U-turn rule is v3d, next.
**NEW 2027-01-02: CHASE v3d — no-U-turn AI; the hunter now ACTUALLY catches you.** Pure greedy Manhattan dithered at junctions (v3c: 46→20 tiles in 600f, never caught). Fix: `E_LAST` ($030F) remembers the last move; pass 1 of `_me_scan` excludes `REV[E_LAST]` (the way back); only when nothing legal is open (dead end) does pass 2 (`E_ALLOW_REV`=$0310) permit the U-turn. The `REV` table lives in CODE. **VERIFIED (emulation):** fresh boot, idle player — the enemy crossed the maze and **caught it inside 600 frames** (GAME_OVER=1, enemy at (16,22), 6px from the player); state frozen across 3 more 600f chunks; blink confirmed on pixels — phase A $0204=240 → no green, phase B $0204=22 → green ×48 (the other 16 px hide under the overlapping player sprite: sprite-0 priority, exactly right); walls/dots/player intact; RIGHT-50f regression P_X=80 ✓. Next: dots-left counter + win.
**NEW 2027-01-02: CHASE v4 — dots-left counter + WIN when the maze is cleared.** Eating is now counted: a 960B **DOTMAP** ($0400-$07BF, free RAM) marks every dot 1=present / 0=gone, initialized at RESET from NT_DATA while counting the total into a 16-bit **DOTS** ($0311-$0312; 368 dots). `_mp_eat` checks DOTMAP[cell] first — revisits and standing-still re-fires never double-count — marks it eaten, decrements DOTS (16-bit sbc/dec), and queues the NMI blank as before; hitting zero raises **WIN_FLAG** ($0313). MAIN's frozen branch now blinks the PLAYER on win (sprite 0 y toggles P_Y/$F0 via FRAME bit 2) while GAME_OVER still blinks the enemy. **VERIFIED (emulation):** boot+5f → DOTS=367 (368−spawn); RIGHT 50f eats exactly 8 → 359, P_X=80; LEFT 50f back over the eaten tiles → still 359 (no double-count), GAME_OVER=0; pixcheck: eaten tiles black, untaken peach, walls intact. Win mechanics: poked DOTS=1, ate one more → WIN_FLAG=1, DOTS=0, P/E frozen across +20f, $0200 blinked 16→240→16 while $0204 stayed put. **Gotcha found:** the webui's first `/api/run` completes RESET — poke before it and the init loop overwrites you. Next: score HUD (needs a digit font) + restart.
**NEW 2027-01-02: CHASE v5 — Start restarts the game + init hygiene.** The frozen GAME_OVER/WIN states were dead ends; now the Start edge (PAD bit4, checked only in the frozen branch) does `jmp RESET` — a full re-init: nametable redraw (dots return), DOTMAP recount (368), spawns, every flag. **Latent bug fixed while planning:** `WIN_FLAG` and `DOTRM_FLAG` were never cleared at RESET — invisible on nesemu (RAM powers up zeroed) but a garbage WIN_FLAG would freeze the game at boot on real hardware, and a warm restart after the first win would re-freeze instantly. Both now join the zero-init chain. **VERIFIED (emulation):** RIGHT-50f regression → P_X=80/DOTS=359 ✓; forced GAME_OVER → Start → flags 0, P=(16,16), E at spawn, dots redrawn (peach ×1472 = 368×4), then playable: spawn eaten → 367, enemy resumes the chase (E_DIR=2), RIGHT 50f → 80/359 ✓; WIN → Start → WIN_FLAG=0 and DOTS drops to 367 within 10 live frames (proves no re-freeze — the init fix works) ✓; Start held during live play does nothing ✓. **Testing gotcha:** the Start edge can land on the LAST frame of a /api/run, so the restart consumes the run's tail — always verify playability with subsequent frames. Next: score HUD (digit font — title.nes.asm has TEXT_TILES to port).
**NEW 2027-01-02: CHASE v6 — the score HUD you can see.** SCORE = dots eaten × 10 (16-bit, $0314-$0315), +10 per counted dot. `_hud_update` converts to 4 digits by repeated subtraction (1000s/100s/10s, ones = remainder), queues digit tiles in HUDQ; the NMI pushes them to a plaque on the top border (row 0, cols 13-16 = $200D) in vblank (rule 9) with scroll re-assert. Glyphs: new CHR tiles 5..14, 7×7, BOTH planes → BG color 3 peach ($36, same accent as the dots), bit7=leftmost (title-font convention). The initial "0000" is drawn AFTER the checker border — the border overwrites row 0, so ordering matters. **Branch-range gotcha hit again:** the NMI grew ~55B and the gate's `bne _nmi_done` fell outside ±127 → inverted to `beq _nmi_body` + `jmp _nmi_done`. **VERIFIED (emulation + pixel discriminators):** boot+5f → SCORE=10, HUD "0010" ((123,3) peach = '1' stroke; (107,4) black = '0' hollow); RIGHT 50f → SCORE=90, "0090" ((123,3) peach = '9' row-3 stroke where '0' renders black — the discriminator; (125,4) peach = '9' tail); GAME_OVER→Start → SCORE re-inits to 0→10, plate re-renders ("1" at (123,3), (125,4) black = no tail), playable; P_X=80/DOTS=359 regression ✓. Also extended `tools/pixcheck.py` with optional `x,y` args for arbitrary pixel samples.
**NEW 2027-01-02: CHASE is FCEUX-VERIFIED — hardware-solid.** The project bar (nesemu-clean ≠ FCEUX-clean) applied to the whole chase stack. **Boot pass** (`mk.py fceu chase`, 60f): maze, dots, HUD "0010", player, and enemy all render — pixel-exact vs the nesemu-verified state (walls (219,40,0), peach dots, green enemy ×64, white player ×64; peach total 1564 = 367 dots + 96 HUD strokes; dark-red dropped exactly 128 = the 4 border tiles under the HUD plate). **Movement+eat pass** (new `probe23.lua`, RIGHT held via `joypad.set` re-asserted every frame): RAM matches nesemu EXACTLY — settle: P_X=16, DOTS=367, SCORE=10, GO=0, WIN=0; after RIGHT 80f: **P_X=80 (halt at col-11 wall), DOTS=359 (9 eaten), SCORE=90**; pixels: eaten tiles black, untaken peach, HUD "0090" ('9' stroke + tail), player white at col 10, enemy green and chasing. **Two hardware-class findings:** (1) FCEUX RAM powers up **$FF** (nesemu zeroes it) — this validates the v5 init-hygiene fix as load-bearing: without the RESET clears of WIN_FLAG/GAME_OVER/DOTRM_FLAG the game would have frozen at boot on FCEUX-class hardware; (2) early `emu.frameadvance()` calls race FCEUX startup (the first probe's settle read landed mid-RESET) — settle ≥30 frames. Also: **rom/build probe slots are tracked and pre-numbered** — accidentally overwrote probe19.lua (restored from HEAD); this probe is probe23. Evidence committed: chase_fceu.png, chase_fceu_move.png, probe23.lua/txt.
**NEW 2027-01-02: CHASE v7 — APU sound (pulse 1), FCEUX sound.get()-verified.** Eat blip ~658 Hz retriggered on every counted dot — the hardware length counter (~10.5 frames) outlives the ~4-frame eat cadence, so retriggering `$4003` mid-note yields a continuous waka-chew that goes silent when you stop eating (no mute timer needed at all). Caught sting ~120 Hz (length idx 4, 20+ frames). Win jingle: SfxWin1 881 Hz → 12-frame countdown (SFX_T/SFX_SEQ, RAM $031E-$031F) → SfxWin2 1316 Hz; the sequencer runs in the MAIN tick BEFORE the freeze branches, so the jingle completes during the WIN freeze. RESET enables pulse 1 ($4015=$01 — the RESET-top $4015=$00 already mutes any ringing note on restart). **Two bugs caught:** (1) review-catch — the `_caught_blink` path re-runs the catch check every other frame, so an unguarded `jsr SfxOver` would re-fire the sting ~every 2 frames = permanent drone; guarded with `lda GAME_OVER / bne _me_done` (fires only on the 0→1 transition). (2) FCEUX-catch — `_mp_eat` called SfxEat AFTER the win trigger, so the winning bite's blip (658) overwrote SfxWin1 (881) on the same channel (jingle measured 658→1316); the blip moved before the win check (last `$4003` write wins) → jingle now 880→1316 ✓. **VERIFIED:** nesemu regression (P_X=80/DOTS=359/SCORE=90) + SFX state machine (SFX_SEQ 1→0 over the 12-frame countdown while WIN-frozen) + guard test (GO stays 1 across 30 frames of blink re-checks); FCEUX sound.get(): 658×6 eat frames, 120×20 sting frames, 880×16 + 1316×24 jingle frames. Also: write_file corrupted `$0F`→`***` inside the v7 script's APU comment (the known hex-corruption pitfall — my own `***` check caught it; repaired via a decimal-bytes scratch script). Evidence: probe24.lua/txt.
**NEW 2027-01-02: CHASE joined the regression suite — six games at parity.** New `tools/test_chase.py`: **66 checks** on nesemu covering the whole v1-v7 stack: RESET init state + the ZP/RAM map proof, maze nametable cells (border/spawn/wall), NMI dot-blanking, eat counting (RIGHT 50f → 359, LEFT back over eaten tiles → no double-count), score + HUD plaque (HUDQ RAM + NT cells + CHR-derived pixel censuses: "0090" strokes = exactly 114 px, wall tile = 64 px), corridor movement + wall halt, enemy greedy convergence, catch → GAME_OVER + freeze + blink (sprite y ∈ {16,240}), win → WIN_FLAG + jingle sequencer (SFX_SEQ 1→0) + win-restart, caught-restart playability, palettes, and zero bad opcodes across all sessions. `tools/sweep_chase.py` mirrors sweep_platform; registered in `sweep_all.py` (now six games) — `--only chase` verified: build=OK, sweep 1/1, exit 0. Two first-run failures were test-design errors (spawn-cell NT and DOTMAP (5,2) expectations taken at a point where the spawn/walk had already eaten them); the ROM was correct. Full 6/6 sweep_all run not launched (10+ min CPU — owner go-ahead rule).
`rom/build/runner.nes` = side-scrolling dodge runner, ZP map verified against the $0300-$030B probe
mirrors; movement/clamps/streaming/dodge-score/speed-ramp/hit/invuln/game-over/win/end-reset all covered.
`tools/runnercheck.py` fixed (was screenshotting the TITLE screen — now holds START to reach PLAY) and
made verdict-based (exit 1 on a failed render/movement/drift check).
See the EVE section below + the Platformer/Runner sections further down.
Below: merge milestone, then RE + template + jingle sections.

## EVE — the big project (ACTIVE, M0 done 2026-12-22)
- **Blueprint: `EVE-DESIGN.md`** (read it first). Zelda 2 × Ninja Gaiden starring **Eve**: ruby-red
  pigtails, glowing red eyes, blue cheer skirt, purple "NCZ" top, red lace leggings, green boots.
  Abilities: pigtail **wormhole whip** (A), **black hole bomb** (B), **red eye laser** (Select+A,
  magic), **Magenta Madness** (Select+B). Fancy title, 3 battery-SRAM **save slots** (mapper 1),
  overworld + **fight-mode** combat stages, XP/items/HP hearts.
- **M0 DONE:** scaffold `rom/src/eve.nes.asm` (from template v2) builds (40,976 B) + boots clean
  (nesemu: bad opcodes [], PPU mask=0A/ctrl=80, palette cycling frames 3-40). NROM-first; banking/
  SRAM deferred to M9.
- **M1a DONE (Eve on screen, 2026-12-22):** Eve's idle sprite (16×24 = 6 CHR tiles 2-7) renders at
  screen center, **pixel-exact on FCEUX**: 208 non-transparent px (exact match to CHR-derived count),
  5 distinct colors — red hair/eyes (219,40,0)×52, purple NCZ top (130,0,243)×46, blue skirt
  (0,113,239)×46, skin peach (255,190,178)×32, green boots (0,170,0)×32; bbox x121-134 y101-123.
  Art pipeline = **`tools/eve_art.py`** (ASCII art → planar CHR `.byte` lines + expected per-color
  counts; checks per-tile palette clashes). Sprite palettes: pal0(attr0)=$3F11-13 red/skin/white,
  pal1(attr1)=$3F15-17 blue/purple/green (sprite pal base = $3F10+(attr&3)*4, nesemu.py:694/FCEUX
  ppu.cpp:1595). PPUMASK bit4 enabled. Skin index fixed $24(pink)→$36(peach). probe_eve.lua +
  fb_eve_zoom.png. Red lace leggings omitted this pass (1-tile-row palette clash — see design §2);
  refinement queued.
- **M1b+M2 DONE — the game is a GAME (2026-12-22):** eve.nes is no longer "just a screen with Eve."
  It now has a **title screen** (EVE logo + "PRESS START" in the platformer font, checker border on
  BOTH nametables, Eve posed center) and a **playable PLAY state**: START transitions TITLE→PLAY
  (rendering-OFF safe screen swap per rule 8 + _restore_scroll per rule 9), then Eve **runs** (±2px/f,
  clamped 0-240) and **jumps** (VY=-8, gravity +1, apex exactly 36px, lands back at GROUND_Y=192).
  Physics verified in nesemu via plat_sim.Sim: GAME_STATE 0→1 on START, P_X +20 over 10f RIGHT, jump
  apex P_Y 192→156, lands P_Y→192 P_GR→1. FCEUX pixel-verified (probe_eve_game.lua): title EVE band
  61px + PRESS START 133px white; PLAY ground 1024 grass px + Eve full 208px + sky. State machine:
  GAME_STATE(ZP $0F)/P_X($10)/P_Y($11)/P_VY($12)/P_GR($13). Subroutines: draw_title/draw_play/_border/
  _clear_nt/_clear_attrs/_restore_scroll/_title_tick/_play_tick/_commit_eve. Previews: eve_title.png,
  eve_play.png (3x), fb_title.raw/fb_play.raw.
- **FCEUX title-text bug FIXED (2026-12-22):** "PRESS START" rendered as "ESS STA" on FCEUX (correct on
  nesemu). Root cause: NMI is enabled at RESET ~200 lines before draw_title, and the NMI re-writes $2005
  (scroll) every frame — a vblank landing mid-draw clobbered v/t and DROPPED the first/last nametable
  writes (timing-dependent: changing the text loop's instruction size changed the drop count). Fix: hold
  NMI OFF (`lda #$00/sta PPUCTRL`) across the one-shot draw_title, re-arm after. Both emulators now render
  the full "PRESS START" (FCEUX vision-confirmed, nesemu 10 glyphs+space, white=4103). LESSON: long direct
  $2006/$2007 init screen draws must run NMI-off or accurate HW corrupts them (draw_play is short enough
  to escape; big screens like combat arenas/overworld will need the same guard).
- **Roadmap (EVE-DESIGN.md §8):** M1 Eve sprite CHR (idle/run/jump) → M2 fancy title+menu → M3
  combat (whip+enemy+HP) → M4 scroll camera+overworld area → M5 abilities → M6 arenas+waves →
  M7 items/XP/transitions → M8 boss → M9 saves (mapper 1+SRAM) → M10 polish/music.
- **M3 combat DONE — whip + enemy (2026-12-22):** the PLAY arena is now a fight. Press **B** and Eve
  cracks her pigtail whip (3 CHR tiles 16-18, pal0 red, OAM slots 10-12) toward the way she faces; a
  purple crawler enemy (CHR tiles 19-22, pal1 purple/green/blue, OAM slots 6-9) spawns on the right and
  patrols (E_X bounces in 40..240). A whip crack with the enemy within 44px ahead defeats it (E_ALIVE→0,
  hidden off-screen). ZP adds P_FACE/WHIP_T/E_X/E_VX/E_ALIVE @ $14-$18 (nes.cfg 26-byte ZP still fits,
  3 bytes left). `_combat_tick` (facing / whip trigger+timer / patrol / hit) runs at the top of
  `_play_tick`; `_commit_eve` extended to write enemy + whip OAM. Controls: **A = jump, B = whip**.
  **Verified (nesemu):** `tools/test_eve_combat.py` ALL PASS (START→PLAY spawns enemy, patrol moves it,
  B arms whip WHIP_T=14 → defeats enemy E_ALIVE=0 → whip expires). `tools/capture_eve_combat.py`
  RENDER OK (148 px of enemy pal1 colors at its patrol spot; 28 px of whip pal0 red beyond Eve's width).
  **FCEUX cross-check PASSED (2026-12-22):** `probe_eve_combat.lua` (START→patrol→dump→B→dump) +
  `tools/analyze_eve_combat.py` + ASCII map `tools/ascii_eve_combat.py` — enemy **148 px (= nesemu)**,
  whip **27 px** (nesemu 28), sky/enemy/whip RGBs identical; the crawler + whip render on real-hardware
  timing. **FCEUX B-key lesson:** `joypad.set` table keys are case-sensitive — B is **`{B=true}`**
  (uppercase; `button_mappings[]` lua-engine.cpp:329 = "A","B","select","start",...); `{b=true}`
  silently no-ops (the first whip capture came back empty until fixed).
  **LESSON (input latency):** the template samples the pad in the NMI and the gated main-loop tick
  consumes it on the NEXT frame (1-frame latency, same as the platformer jump) — a 1-frame button press
  is invisible to a single-step test, so hold ≥2 frames. `tools/probe_eve_pad.py` maps joy1→PAD bits
  (joy1 is the BIT-REVERSE of PAD_STATE: A=$01 B=$02 Start=$08 Left=$40 Right=$80).
- **M3+ HP / contact-damage / game-over DONE (2026-12-22):** Eve now has **HP** (ZP `EVE_HP` @$19,
  init 3 on START). The crawler's body hurts **grounded** Eve on contact (|E_X-P_X|<14 while P_GR=1 and
  not invincible) → HP−1 + 60f invincibility (`INVNC_T` @$1A). HP hitting 0 → **game over**: redraw TITLE
  with the NMI-OFF pattern (PPUCTRL=$00 FIRST, then PPUMASK=$00, draw_title, _restore_scroll, re-arm) +
  GAME_STATE=0. ZP now $02-$1A (25 of 26 bytes used, 1 left). **Verified (nesemu):**
  `tools/test_eve_hp.py` ALL PASS — HP trace (66→2, 227→1, 467→0) = the patrol walking through a parked
  Eve, invincibility gates the repeats, game-over at frame 468 (GAME_STATE=0, EVE_HP=0).
  `tools/render_eve_gameover.py` — the game-over frame is 99.07% identical to the boot TITLE (white=4103
  = the title's exact count; the 0.93% delta is Eve's sprite) → title redraws clean on death, no NMI
  garble. `check eve 60` bad opcodes [].
- **M3+ Heart HUD DONE (2026-12-22):** visible HP — 3 hearts (OAM slots 13-15
  @$0234/$0238/$023C, CHR tiles 23 full / 24 empty outline, pal0 red). Shown ONLY in PLAY
  (`GAME_STATE=1`); hidden on TITLE (Y=$F0). Each heart full if `EVE_HP` ≥ (slot+1) else empty outline.
  `_commit_eve` writes them with the same OAM pattern `[Y@+0, tile@+1, attr@+2, X@+3]` as the enemy/whip
  (confirmed: hearts land at the exact X written). **Verified (BOTH emulators):**
  `tools/render_eve_hearts.py` (nesemu) — TITLE red=0 (hidden), HP=3 → 96 red px x-bbox(16,39),
  HP=2 → 78 px (2 full + 1 empty); `probe_eve_hearts.lua` (FCEUX) → **96 red px (= nesemu)**.
  `check eve 60` bad opcodes [].
- **Left-facing whip flip VERIFIED (2026-12-22):** `tools/capture_eve_lwhip.py` — hold LEFT+B,
  P_FACE=1, WHIP_T=12, 36 red px to Eve's LEFT / 0 right → attr $40/hflip + reversed tile order draws
  the mirrored lash. **All combat cases now render-verified** (whip both directions, enemy, HP/contact/
  game-over, heart HUD).
- **M4 WAVES done (2026-12-22):** fixed the core flaw — beat the one crawler and the arena was
  EMPTY (no game loop). Now each kill increments `E_DEFEATS` + schedules a 60f respawn (`RESPAWN_T`);
  the crawler re-spawns from the right FASTER each wave (speed = 1 + kills/4, capped 7). EVE moved to
  a new per-ROM `eve.cfg` (big-ZP 254B; `mk.py` now uses `<name>.cfg` if present, else nes.cfg) for
  the 2 new counters. **Verified:** `tools/test_eve_waves.py` ALL PASS (6 waves: respawn each time,
  E_DEFEATS 1→6, speeds [1,1,1,2,2,2], Eve untouched); HP + combat tests still ALL PASS;
  `check eve 60` bad opcodes [].
- **M4 SFX done (2026-12-22):** the game was SILENT — now pulse-0 sfx (recipes ported from
  platform/runner's proven set; `$4015=$01` enables the channel at init): `SfxWhip` ~990 Hz on the
  whip crack, `SfxHit` ~330 Hz on a kill, `SfxHurt` ~120 Hz on damage. **nesemu has NO APU audio
  model (writes ignored, `nesemu.py` ~L777), so sfx are verified code-safe here** (build + bad-opcodes
  + combat/HP/waves tests ALL PASS — the tests run the sfx call sites); audible on FCEUX / real HW.
- **M4 GFX sky-scenery DONE (2026-12-22):** the PLAY arena's empty sky is now a layered scene — white
  clouds (CHR tile 25, BG pal0 c1) scattered across rows 5/9 + a rolling green-hill horizon (CHR tile
  26, c2) filling row 26 above the grass ground, on BOTH nametables. Pure BG-palette-0 art (NO
  attribute-table changes = zero risk to the verified title/hearts censuses); clouds placed via a
  `CLOUD_ADR` hi/lo table + a compact loop appended to `draw_play` (hills = one 32-tile row fill).
  **Verified BOTH emulators pixel-identical:** `tools/render_eve_sky.py` -> SKY OK (clouds 120 white px
  = 4 clouds x 30; hills 1591 green px — the ~70 px gap vs 1664 is Eve's sprite occluding 2 hill tiles
  behind her = correct depth); FCEUX (hearts-probe PLAY frame, same bands) clouds 120 / hills 1591
  EXACT match. Regression: combat/HP/waves ALL PASS. Preview: `rom/build/eve_sky.png`.
- **M5 WALK + DIRECTIONAL FACING done (2026-12-22):** Eve no longer slides around camera-facing — she
  has a real side-view walk cycle. CHR tiles 27-42 (`tools/eve_walk.py`: right/left × head/torso/
  legsA-stride/legsB-passing, left = per-row mirror of right). `_sel_eve` picks front-idle (tiles 2-7)
  when ANIM_T==0, else side-view by P_FACE (right base 27 / left base 35) with the legs toggling on
  ANIM_T bit3 (8-frame stride/passing cadence). ZP += ANIM_T + SPR_H0/H1/T0/T1/L0/L1. **BUG found +
  fixed:** the walk-timer advance must live INSIDE `_sel_eve` (which always runs via `_commit_eve`),
  NOT in `_play_tick` before `_pt_commit` — grounded Eve branches straight to `_pt_commit`
  (`lda P_GR / bne _pt_commit`) and skips any code placed there. **Verified BOTH emulators:**
  `tools/test_eve_walk.py` WALK OK (idle head 2 / right head 27 legs {31,33} / left head 35 legs
  {39,41}); head census 41 red + 40 skin = 81 px EXACT from the source art on nesemu AND FCEUX
  (`tools/analyze_eve_walk_fceux.py`). FCEUX lesson re-confirmed: `joypad.set` holds must be
  RE-ASSERTED every frame or they don't persist (first probe read front-idle 52/32 until fixed).
  Regression combat/HP/waves ALL PASS. Previews: `eve_walk_right.png` / `eve_walk_left.png`.
- **M6 ABILITY #1 — RED EYE LASER done (2026-12-22):** SELECT fires a ranged beam (first ability).
  CHR tile 43 (red glow + white core, `tools/eve_laser.py`); OAM slots 16-17 ($0240-$024F, attr 0 =
  sprite pal0), Y=P_Y (eye height), X = LASER_X / LASER_X+8 (16 px beam). ZP += LASER_T/LASER_X/
  LASER_DIR ($24-$26). Logic in `_combat_tick`: edge-fire (one beam in flight), 20f × 6 px = 120 px
  range, despawns at screen wrap (adc/sbc carry checks), hit `|LASER_X+8-E_X|<12` shares the M4 kill
  path (wave counter + respawn ramp) and the beam is consumed; `SfxLaser` (~2.3 kHz zap). Game-over
  path hides the beam ($F0 slots). **Verified BOTH emulators:** `test_eve_laser.py` LASER OK (hidden
  at PLAY start; spawn tile 43 Y 192; +6 px/frame; kills the crawler in 5 beam frames; census white
  24 / red 32 = tile 43 ×2 computed from art); FCEUX probe logs ZP ground truth (`LASER_T=16
  LASER_X=144 E_X=192`) and census 24/32 EXACT. LESSON: census windows must start clear of every
  sprite's TRUE extent (Eve spans P_X..P_X+16 — her hair column added 16 bogus red px to a px+10
  window); log ZP state from the probe to disambiguate positions at dump time. Regression combat/hp/
  waves ALL PASS, walk WALK OK. Preview: `eve_laser.png`. Controls: A jump, B whip, SELECT eye laser.
- **M6 OVERWORLD done (2026-12-22):** TITLE → START now enters a Zelda-1-style discrete-screen
  overworld hub (GAME_STATE=2): screen 0 plains → 1 road → 2 arena gate. The hub is SAFE: no
  crawler (enemy commit hides it via a GAME_STATE check), no whip/beam (those live in
  `_combat_tick`, which only the arena runs), hearts HUD still shows. Walk east (P_X≥244) →
  next screen, entering from the left (P_X=0); west (P_X==0 + LEFT) → previous screen, entering
  from the right (P_X=240); on screen 2 the **gate** (col 30 rows 24-26, CHR tiles 44/45 from
  `tools/eve_gate.py`, BG pal0 white+brown) triggers at P_X≥232 → fresh arena (full init: HP 3,
  defeats 0, enemy at 200). START in the arena returns to the hub. `_ow_draw` = `jsr draw_play`
  + gate overlay; every swap follows the NMI-off blit discipline. Walk/jump reuse the arena
  physics + M5 walk cycle — **bug found+fixed:** the hub needed its own P_FACE updates in
  `_ow_move` (facing stuck right because `_combat_tick` doesn't run there; the walk test caught
  it). Flow-change ripple handled with shared nav helpers: `tools/eve_nav.py to_arena(s)` (holds
  RIGHT until GAME_STATE==1) + `rom/build/nav.lua` (`dofile` + `to_arena()`) wired into the
  combat/hp/waves/laser tests and the combat/laser probes; walk/hearts probes + sky/hearts/
  gameover renderers passed UNCHANGED. **Verified BOTH emulators:** `test_eve_overworld.py`
  OVERWORLD OK (state 2, heart tile 23, crawler hidden, gate white 0 px screen 0 / **54 px
  screen 2** computed from the art, gate→arena, START-back); combat/hp/waves/walk/laser ALL
  green; SKY/HEARTS/GAMEOVER renderers OK; FCEUX: combat RENDER OK, hearts 96 px bbox (16,39)
  EXACT, walk 81 px EXACT, laser band-white 24 + log-window red 32 EXACT. **Lessons:** FCEUX
  censuses must be position-independent — the probe now logs ZP ground truth (`memory.readbyte`)
  and the analyzer band-censuses a contamination-free color (front-idle Eve / crawler / hearts
  contain ZERO white px, so beam white==24 is unambiguous) plus a log-derived red window that
  catches stale `gdscreenshot` (the beam once rendered 1 move off its ZP value). Preview:
  `eve_overworld.png` (screen 2 with the gate).
- **M6 ABILITY #2 — BLACK-HOLE BOMB done (2026-12-22):** **DOWN+B** (new `BTN_DOWN` %00000100;
  while DOWN is held, B throws the bomb instead of cracking the whip). The bomb arcs in the
  facing direction (VX ±4, VY −6, gravity +1/frame), lands at OAM Y=208 and opens a **90-frame
  vortex** (tiles 47/48 pulse every 4 frames via `BH_T>>2&1`) that **devours crawlers** within
  |(BOMB_X+4)−E_X| < 20 through the shared `_ct_kill` path — and the vortex *persists*, so
  respawned enemies are chain-killed (the test observed defeats=2 from one throw). One bomb at
  a time (re-throws blocked); despawns at screen edges or expiry; `BOMB_ST` zeroed on title/gate/
  hub-entry inits so no bomb persists on the hub (hub-safety asserted). ZP $28-$2D
  (`BOMB_ST/X/Y/VX/VY`, `BH_T`); OAM slot 18 ($0248-$024B), attr 1 → sprite pal1; CHR 46 sphere
  (B14+P12), 47 vortex-A (P16+B4), 48 vortex-B (P12+B4) via `tools/eve_bomb.py`; new `SfxBomb`
  ($C0/$21 dark whoosh). **Real bug caught by the test:** the landing check `cmp #208` ran
  straight after `sta BOMB_VY` — the flags tested **VY** (250 unsigned ≥ 208), so the bomb
  "landed" on its spawn frame. Fixed with an `lda BOMB_Y` reload. Two lessons: (1) the **flags-
  after-store trap** — always reload the value you mean to compare; (2) **capture ZP state at
  event time** — test prints that re-read ZP after later loops showed post-expiry garbage.
  **Verified BOTH emulators:** `test_eve_bomb.py` **BOMB OK** (hub-safe, spawn tile 46 attr 1,
  arc +4/frame rising, land f+9 Y=208 BH_T 85-90 tile 47/48, devour f+1 defeats≥1 vortex
  persists, census **P16+B4 exact** at live BOMB_X, expire f+89 slot hidden); FCEUX
  `probe_fceux_bomb` → **FCEUX BOMB OK** (`BOMB_ST=2 BOMB_X=188 BH_T=88 E_ALIVE=0`, census
  purple=16 blue=4 exact + ASCII ring map). Controls now: **A jump, B whip, SELECT eye laser,
  DOWN+B black-hole bomb**, START hub↔arena. Preview: `eve_bomb.png`.
- **M6 ABILITY #3 — MAGENTA MADNESS done (2026-12-22):** every 4th kill drops a floating
  **magenta orb** (tile 51, P20+B6) at (40,176) — the drop check lives in the shared `_ct_kill`,
  so whip/laser/bomb/contact kills all count. Walking into it (|P_X+4−ORB_X|<16 and
  |P_Y−ORB_Y|<24) sets `MADNESS_T=150`, ticking at **quarter rate** (`FRAME&3`) for ~600 frames.
  During madness: (1) a pulsing purple **aura** (tiles 49/50, OAM slot 19, floats above Eve at
  P_Y−8, pulse via MADNESS_T&1) and (2) **contact-kill** — a crawler touching Eve is devoured
  via `_ct_kill` instead of hurting her (HP stays 3; the madness chain drops further orbs every
  4 kills). ZP $2E-$31 (`ORB_ST/X/Y`, `MADNESS_T`); OAM slots 19-20; CHR 49/50/51 via
  `tools/eve_madness.py`; pickup chime reuses `SfxLaser`. Orb/aura/madness are zeroed on the
  title/gate/START-back inits and hidden on the game-over redraw — nothing leaks to hub/title.
  **Verified BOTH emulators:** `test_eve_madness.py` **MADNESS OK** (orb hidden at arena start,
  4th kill drops @40,176 tile 51, orb census **P20+B6 exact**, pickup → MADNESS_T 140-150,
  aura OAM Y=P_Y−8 X=P_X+4 tile 49/50 attr 1, aura census **P12+B0**, contact-kill f+71 with
  **HP 3→3** defeats≥5, expire f+472 aura hidden); FCEUX `probe_fceux_madness` → **FCEUX MADNESS
  OK** (4 kills/16 cycles, `ORB_ST=0 MADNESS_T=150 P_X=48 EVE_HP=3`, aura census P12+B0 exact +
  ASCII starburst map). Preview: `eve_madness.png`. Controls now: **A jump, B whip, SELECT eye
  laser, DOWN+B black-hole bomb, 4th-kill orb = Magenta Madness**, START hub↔arena.
- **M6 OVERWORLD SCREEN VARIETY done (2026-12-22):** screens are no longer identical. Screen 0
  stays the verified open-plains baseline; screen 1 = **forest road** (3 trees at cols 4/13/22 +
  white stone road, row 27); screen 2 = **gate approach** (gate col 30 rows 24-26 + 2 flanking
  trees cols 24/26 + road). Art: tiles 52 canopy (green diamond, 24 px), 53 trunk (brown, 16 px),
  54 road stone (all-white 64 px) via `tools/eve_scenery.py` — **BG pal0 only** (W/G/B = (0,1)/
  (0,2)/(0,3)) so the attribute table stays all-zero and the verified title/hearts censuses are
  untouched. `_ow_draw` now dispatches per screen to `_owd_gate` / `_owd_road` / `_owd_trees3` /
  `_owd_trees2` subroutines; columns come from RODATA tables `TREE_COL: .byte 4,13,22` /
  `GATE_TREE_COL: .byte 24,26` (canopy row 25 lo $20+col, trunk row 26 lo $40+col, road row 27
  lo $60+col × 32 cols, both NTs). **Verified BOTH emulators:** `test_eve_overworld.py`
  **OVERWORLD OK** (screen0 gate/road/canopy 0/0/0; screen1 road **1792** + canopy **72** + trunk
  **48**; screen2 gate **54** + road **1792** + canopy **48** + trunk **32**; arena entry +
  START-back intact); FCEUX `probe_fceux_overworld.lua` + `analyze_eve_overworld_fceux.py` →
  **FCEUX OVERWORLD OK** — identical counts on all three screens. Full 12-test nesemu suite green.
- **Lessons (hard-won this iteration):**
  1. **1-frame OAM lag at screen transitions is REAL — census the settled screen.** The NMI's
     OAM DMA can run before `_commit_eve` writes the new shadow, so for exactly one frame Eve's
     sprite renders at her OLD screen-edge position (x242/250) — right on top of the gate (that
     "corrupted gate" was her red hair: fb(245,194)=(219,40,0)=sprite-pal0 red while NT/CHR/attrs
     were all provably correct). This is inherent NES sprite lag, not a ROM bug — but any pixel
     census taken on the transition frame is contaminated. Fix: `s.run(3)` idle settle frames
     before every overworld render (test + probe both do this now). Diagnose with
     `tools/diag_gate.py` (dumps PPU state, attr, palram, CHR tiles, OAM, RAM $0200, NT rows +
     direct fb pixel probes).
  2. **EVE's OAM entry layout is (Y, tile, attr, X)** — NOT the NES-standard (Y, X, tile, attr).
     Mislabeled dumps sent me hunting for a nonexistent X-corruption bug.
  3. **Census windows must dodge sprite rows:** the road census counts rows 217-223 (1792), not
     216-223 (2048), because row 216 is Eve's boot row and she stands ON the road; the gate
     census window y192-215 likewise stops above the road.
  4. Bisect method that worked: comment out sub-calls one at a time → NT/CHR/attr/OAM/palette
     dumps → direct framebuffer pixel probes → manual renderer recomputation. "NT correct but
     render wrong" ⇒ check SPRITES first (fb color = sprite-palette color is the tell).
- **M6+ SCORE HUD done (2026-12-22):** kill-counter odometer. `_ct_kill` bumps
  SCORE_ONES/TENS/HUND (ZP $32-$34) with a carry chain; the `_commit_eve` HUD section draws them
  as white digits (CHR 55-64, `tools/eve_digits.py`, sprite pal0 cid 3 = $3F13) in OAM slots
  21-23 ($0254-$025F) top-right Y=16 X=216/224/232 with leading-zero blanking (tens hidden <10,
  hundreds hidden <100 — Y=$F0). Digits show on hub AND arena, hide on TITLE/game-over (`_ce_hhide`
  + the game-over redraw). Score zeroes on a new game (TITLE→START) but persists across
  arena↔hub trips. **Verified BOTH emulators:** `test_eve_score.py` **SCORE OK** (8 checks:
  zero-init OAM, census @0=19 px, 4 kills→"4" census 14, carry @10→"10" census 29=10+19, hub +
  arena persistence) + `probe_fceux_score.lua` / `analyze_eve_score_fceux.py` **FCEUX SCORE OK**
  (score=4==defeats, census white=14 exact, OAM ones tile=59 Y=16 X=232, tens/hundreds Y=240).
  Expected counts are COMPUTED from the art bytes, never hand-counted. Full 13-test nesemu suite
  green; `check eve 90` bad opcodes: [].
- **Lessons (this iteration):**
  1. **A sprite-hide `$F0` store must target the Y byte.** The first digit-commit merged the
     show/hide paths through a shared `sta`, so a hidden digit got tile=$F0 with Y=16 still on
     screen: the pixel census PASSED anyway (tile $F0 → transparent CHR zeros) and only the OAM
     state checks caught it. On real hardware that's a garbage-tile sprite eating a scanline
     slot. Verify OAM state AND pixels, always.
  2. **Inserting a big block mid-routine can push existing branches past ±127 bytes** — ca65
     `Range error` points at the branch line (here: the hearts' `bne _ce_hhide`, now ~190 bytes
     from its target). Fix = inverted test + unconditional `jmp` (skill rule, re-confirmed).
- **M6+ CHARACTER SPEC FIX done (2026-12-22): red lace leggings + NCZ top.** Sprite
  attrs 2/3 (palettes $3F19-1B / $3F1D-1F) were NEVER used before — this milestone puts them
  to work: **pal2 = LEGS** {red $16 leggings, white $30 lace trim, green $1A boots},
  **pal3 = TORSO** {purple $13 top, white $30 NCZ lettering, blue $11 cheer skirt}. No new
  CHR tiles: `tools/eve_outfit.py` TRANSFORMS the existing art mechanically — legs: row0 red
  waist band, row1 white lace cuff, rows2-4 red leggings, rows5-6 green boots; torso: purple
  ->c1, skirt ->c3, NCZ = 3x3 white glyphs on rows 1-3 (N 7px + C 5px + Z 7px = 19px).
  16 tiles recolored (idle 4-7, walk 29-34/37-42); L-walk torso (37/38) := copy of R (29/30)
  so **NCZ never mirrors**. Attrs changed at BOTH writer sites (boot init + `_commit_eve`):
  torso slots ->3, legs slots ->2; pal2/pal3 written in the RESET palette block.
  **Verified BOTH emulators:** `test_eve_outfit.py` **OUTFIT OK** (9 checks: title attrs,
  idle census W19/P20/B31 + legs R24/W4/G16, walkR/walkL NCZ19 + R23/W4) /
  `probe_fceux_outfit.lua` + `analyze_eve_outfit_fceux.py` **FCEUX OUTFIT OK** — identical
  counts. Expected numbers COMPUTED from the CHR bytes (skill rule). Full 14-test nesemu
  suite green; `check eve 60` bad opcodes: [].
- **M7a ITEMS done (2026-12-22): heart drops.** Every 4th kill offset (kills 2,
  6, 10... — `(E_DEFEATS & 3) == 2`, no division) drops a heart at the crawler's
  death spot (`DROP_X`=E_X, `DROP_Y`=208 — sits on the ground line); ONE at a time
  (no stacking). A **damaged** Eve (HP<3) picks it up by walking over it (same
  |dx|<16/|dy|<24 window as the madness orb): heal +1 capped at 3, SfxLaser chime.
  A full-HP Eve leaves it on the ground for later (no waste). ZP `DROP_ST/X/Y`
  = $35-$37; OAM slot 24 ($0260-$0263, tile 23 full heart, attr 0 pal0 red — no
  new CHR). Drop reroutes the orb block's two `bne _ct_contact` through a new
  `_ct_hdrop` check; the commit's two digit-path `jmp _ce_enemy` reroute through
  `_ce_hd` so slot 24 commits on every path; `DROP_ST` zeroed + slot hidden at all
  four init sites (new game, gate entry, START-back, game-over redraw).
  **Verified BOTH:** `test_eve_heartdrop.py` **HEARTDROP OK** (7 checks: kill-1 no
  drop, kill-2 drop + OAM slot, full-HP no-pickup, census red==32 COMPUTED from the
  ROM's CHR tile-23 bytes, walk+contact→pickup heal, hub clears) /
  `probe_fceux_heartdrop.lua` + analyzer **FCEUX HEARTDROP OK** (red=32 exact,
  pickup after 30-frame walk + 88-frame contact wait). **Census-timing lesson:**
  the heart is the LAST OAM slot = drawn BEHIND everything — a respawned crawler
  walking onto the drop masks it to the sprite's transparent gaps (census saw 14
  of 32 until the census moved inside the 60-frame respawn window; the test's
  colour-map dump diagnosed it). Full 15-test nesemu suite green; `check eve 90`
  bad opcodes: [].
- **M7b XP/LEVELING done (2026-12-22): max-HP growth.** Level 2 at 10 kills,
  level 3 at 25 (exact-match checks in `_ct_kill` after the odometer): **MAX_HP
  +1, full heal, 60-frame invincibility flash** (SfxLaser chime). The hearts HUD
  grows with MAX_HP — hearts 3/4 = new OAM slots 25/26 ($0264-$026B, X=40/48),
  each shown only when MAX_HP covers it (Y=$F0 hide otherwise), full-if-HP-else-
  empty tiles; `_ce_hhide` hides all five. ZP `MAX_HP` = $38: 3 at new game,
  persists across arena↔hub (run stat, like score), gate entry refills
  `EVE_HP = MAX_HP`, heart-drop pickup cap is now `cmp MAX_HP` (not hardcoded 3).
  No new CHR (tiles 23/24 reused). **Verified BOTH:** `test_eve_levelup.py`
  **LEVELUP OK** (9 checks: baseline MAX3/slots hidden, census 96; level-2 event
  + slot-25 OAM + invincibility window + census 128; damaged → empty heart 3
  (census 110 = 3×32+14); level-3 event + slot-26 + census 160; hub keeps MAX5 —
  all heart counts COMPUTED from the ROM's CHR bytes) /
  `probe_fceux_levelup.lua` + analyzer **FCEUX LEVELUP OK** (128/160 exact,
  defeats=25). Branch-range rule struck a THIRD time (the M7b block pushed the
  whip section's `beq/bcs _ct_contact` past +127) — fixed with the standing
  inverted-test + `jmp` pattern in `_ct_hit`. Full 16-test nesemu suite green;
  `check eve 120` bad opcodes: [].
- **M8 BOSS done (2026-12-22): the demon crawler + STAGE CLEAR.** At **30 kills
  in an arena visit** a 24×24 demon crawler (3×3 = CHR tiles 66-74, pal1 B/P/G,
  `tools/eve_boss.py`) replaces the waves (E_ALIVE=0 + RESPAWN_T=0 — no respawn
  while it lives). **8 HP, phase 2 (speed 2) at ≤4**, patrols x24..216 (dir
  flips at bounds, negate = `lda #0/sec/sbc DIR` — no `inc A` in ca65). Damage:
  whip (checked inside `_boss_tick` — the crawler's `_ct_hit` patrol path is
  unreachable while E_ALIVE=0!), laser (`_ct_lhit` splice, beam absorbed), bomb
  vortex (splice, vortex consumed), madness contact (bounces: boss takes 1, Eve
  safe) — all via `_boss_dmg` with a **30f flash cooldown** (also the blink
  source: odd FRAME hidden). Contact hurts (grounded, |Δx|<20) unless madness.
  **HP bar**: 8 white segments (tile 65, `p0=$FF×8`), NT row 1 cols 12-19, BOTH
  nametables, drawn at spawn / updated per hit / cleared by any NT redraw —
  short NMI-off blits with `_restore_scroll` (T-latch rule). Death →
  `_boss_down`: hide 9 OAM slots (27-35, `$026C-$028F`, Y-byte loop) →
  **STAGE CLEAR screen** (state 3: `draw_win` mirrors `draw_title` — needs 3
  new glyphs: G = platformer verbatim tile 75, C/L drawn in the blocky E style
  76/77; TXT_WIN 11 chars) → START → hub. **Once per run**: BOSS_ST ($39) 2 =
  down persists across hub trips; mid-fight START resets 1→0; new game 0.
  **Verified BOTH:** `test_eve_boss.py` **BOSS OK** (9/9: summon OAM exact,
  bar 512→448→…→64→0 tracked per hit vs baseline, 8 hits 8→0, death→state 3 +
  OAM hidden, STAGE CLEAR text **203 px computed from CHR glyphs exact**, hub
  keeps ST=2, re-entry no re-arm) / `probe_fceux_boss.lua` + analyzer
  **FCEUX BOSS OK** (identical: bar 512, text 203, hits 7→0, GS=3→hub).
  Test cheat: HP top-up via `s.cpu.wr` (isolates boss mechanics from the
  survival minigame — standing still, the patrolling boss kills Eve in ~300
  frames). **Two ROM bugs found + fixed by the tests**: (1) dispatch —
  `cmp #1/beq/bne` sent BOSS_ST=0 down the "down" path, trigger never ran;
  (2) commit routing — the heart-drop show path's `jmp _ce_enemy` skipped the
  new boss commit (boss logic ran but never drew while a drop was grounded).
  Branch-range rule struck 3× more (boss commit `_ceb_hide`, `_boss_tick` top
  — fixed by relocating trigger/spawn above the fight logic, bomb splices) —
  all fixed with inverted tests + `jmp`. Full 17-test nesemu suite green;
  `check eve 150` bad opcodes: []. **Pacing note:** the trigger moved 15→30
  kills — a boss at 15 blocked the level-up test's 25-kill path (the boss
  suppresses crawler respawns); 30 places the boss after both level-ups
  (10/25), a cleaner climax arc. FCEUX probe lesson: a real 30-kill grind is
  unreliable under FCEUX bursty pacing (Eve dies to patrol contact — the beam
  kill-rate drops when vblanks cluster), so the probe jump-starts the trigger
  with `memory.writebyte(0x1B, 30)`; the full kill path stays verified on
  nesemu (kill_to(30)).
- **M9 SAVE SYSTEM done (2026-12-22): mapper-1 battery SRAM, 3 slots.** The
  last explicit user-spec item ("3 battery-SRAM save slots"). **Header** →
  mapper 1 + battery bit (byte6 = $13). **Key finding (FCEUX mmc1.cpp):**
  MMC1 reset defaults (DRegs[0]=$1F, DRegs[3]=0) already map $8000=bank0 /
  $C000=bank1(last) / SRAM enabled — exactly what an NROM load of the 32 KiB
  PRG gives — so the ROM needs NO bank-switching or control-register writes;
  SRAM is simply read/written at $6000-$7FFF. **nesemu** gained an 8 KiB SRAM
  array at $6000-$7FFF (+ optional .sav persistence in run(); plat_sim's Sim
  stays file-free so tests are deterministic). **Save record** (16 B/slot at
  $6000+slot*16): magic $E5 | score×3 | MAX_HP | EVE_HP | BOSS_ST | OW_SCR |
  P_X | checksum (sum +0..+8 & $FF). **UI:** title shows a "SAVE n" line
  (row8 cols13-18: S/A/V/E glyphs + digit tiles 56-58); UP/DOWN cycles the
  slot (redraws the line), A loads (magic+checksum gated; empty/corrupt =
  no-op), START stays new-game. Hub SELECT saves (+ 90-frame "SAVE" flash,
  row1 cols14-17, SfxLaser chime). Load restores score/MAX_HP/EVE_HP
  (clamped 1..MAX_HP)/BOSS_ST/OW_SCR/P_X and drops Eve into the hub at the
  saved spot. **Digit-colour fix:** the digit tiles (pixel index 3, built for
  the score-HUD *sprites* where index 3 = sprite-pal0 white) rendered as BG
  pal0's $3F03 dark-brown; fixed by initializing BG pal1 color3 = white
  ($3F07=$30) and pointing the digit's attr block at pal1 (attr byte $04 at
  $23D4/$27D4 — attr bytes cover 4×4-tile blocks and the digit cell reads
  attr bits 2-3). **Verified BOTH:** nesemu `test_eve_save.py` **SAVE OK**
  13/13 (title census 94 exact, slot cycling + wrap, empty-slot no-op, SRAM
  round-trip + checksum, flash 84 px + expiry, corrupt-checksum rejection,
  load-restore, slot survives a later live-run change) / FCEUX `probe_fceux_
  save.lua` + analyzer **FCEUX SAVE OK** (mapper-1 boot, MMC1 SRAM round-trip
  `E5 02 00 00 03 02 00 02 78 66`, load round-trip GS=2/ones=2/hp=2, censuses
  94/84 exact). **Test bugs found (all harness-side):** T_V=9 not 10; two
  button presses in a row without an idle frame = ONE edge (release needed);
  attr-block 2×2-vs-4×4 confusion; **FCEUX Lua A/B are UPPERCASE** (a
  lowercase `{a=true}` never registers — the load silently no-op'd until
  fixed). `.sav` isn't flushed by FCEUX's os.exit (in-session SRAM verified;
  the battery bit is set so FCEUX saves on a real exit); **cross-session `.sav`
  persistence is now proven directly** by `test_eve_save_persist.py` (nesemu Bus
  write-through .sav — session 1 saves → an 8 KiB file; a fresh Sim on that path
  loads it → title detects the save → A restores EVE_HP/MAX_HP/hub). Sweep is 21.
- **M10 BOSS LAIR + overworld expansion done (2026-12-22): hub 3→4 screens.**
  The linear overworld is now 0 plains → 1 forest road → **2 boss lair (new)**
  → 3 gate approach (moved from 2). **New CHR 78-80** (`tools/eve_lair.py`,
  BG pal0 brown/white, planar via eve_art.encode_tile): rock spire (23 brown
  px), bone pile (18 white px), skull (27 white + 2 brown eye sockets). The
  lair screen is a rocky badlands on the row-26 horizon: 3 spires (cols 3/12/
  21) + 2 bone piles (cols 7/17) + a skull centerpiece (col 27), drawn by the
  new `_owd_lair` (table-driven LAIR_COL/LAIR_TILE, both nametables — same
  pattern as the trees). No road (wild). **Navigation:** the gate check in
  `_ow_trans` cmp #2→#3, east wrap cmp #3→#4; `_ow_draw` dispatches 1/2/3 →
  s1/s2(lair)/s3(gate). `to_arena` (walks east until state 1) needed NO change
  — it just crosses 4 screens now. **Verified BOTH:** nesemu `test_eve_
  overworld.py` **OVERWORLD OK** (screen0 0/0/0; screen1 road 1792/canopy 72/
  trunk 48; **screen2 lair rock 69=3×23 / bone 36=2×18 / skull 27W+2B / road
  0**; screen3 gate 54/1792/48/32; arena entry + START-back) / FCEUX `probe_
  fceux_overworld.lua` + analyzer **FCEUX OVERWORLD OK** (identical censuses).
  **FCEUX probe speedup (new lesson):** walking screen-by-screen under FCEUX's
  per-frame Lua timed out (each crossing ~122 frames, 3 crossings > 300 s); the
  probe now teleports P_X ($10) to 244 near the east edge and holds right, so
  each crossing takes ~2 frames — Eve still arrives at P_X=0 (the transition
  resets it), so the censuses are unchanged. Full 18-test nesemu sweep green
  (13 feature + overworld + save + 4 render); `check eve 60` bad opcodes: [].
- **M10 MUSIC done (2026-12-22): title + overworld theme on square2.** The game
  had sfx but no music — added a looping A-minor theme on **square2
  ($4004-$4007)** that plays on the **title (state 0) AND overworld (state 2)**,
  conflict-free with the square1 sfx (RESET `$4015` $01→$03 enables both
  channels). **Design:** one `_mus_tick` in MAIN (before the state dispatch) is
  GAME_STATE-driven — plays MUS_DATA on state 0/2, auto-stops elsewhere
  (arena/win), so NO transition-site hooks are needed. The same melody flows
  **seamlessly** title→overworld (MUSIC_ON stays 1, the note carries over).
  Notes are **legato** (length index 31 = sustain + constant volume $9F); a
  MUSIC_T frame timer advances MUSIC_NOTE through the 17-note melody (RODATA
  MUS_DATA: freq_lo, freq_hi, dur_frames per note; `tools/eve_music.py`
  computes curfreq from MIDI + emits the expected Hz for the analyzer). The
  loop wraps at MUS_LEN; stop = `$4004=$10` (constant volume 0). ZP
  MUSIC_T/NOTE/ON = $42/$43/$44 (contiguous .res after SUM_T $41 — ZEROPAGE
  loads at $0002, size $43). **Bug 1 (logic test caught it):** the start path
  ran `lda #0 / sta MUSIC_NOTE / sta MUSIC_ON` — both stores used A=0, so
  MUSIC_ON stayed 0 and the player re-"started" every frame (note pinned at 0);
  fixed to `lda #1 / sta MUSIC_ON`. **Bug 2 (FCEUX caught it — latent on real
  HW):** FCEUX (like real hardware) does NOT zero ZP at power-on — MUSIC_ON
  started as garbage ($FF) so the start path `if MUSIC_ON==0` was SKIPPED
  (`bne _mus_run` taken) and MUSIC_ON was never set to 1 (music played but
  MUSIC_ON read 255). The old overworld-only gate had the title fall through
  `_mus_off` (which zeroed MUSIC_ON = self-correction); **adding title music
  made the title take `_mus_play`, removing that self-correction.** Fix:
  explicit RESET init (`lda #0 / sta MUSIC_T / sta MUSIC_NOTE / sta MUSIC_ON`
  beside `sta GAME_STATE`) — the hardware-correct fix; never rely on power-on
  ZP values. **Verified BOTH:** nesemu `test_eve_music.py` **MUSIC OK** (title
  plays + notes advance, hub carries over (note=10, not reset), all 17 notes +
  wrap, arena stops) / FCEUX `probe_fceux_music.lua` + analyzer **FCEUX MUSIC
  OK** — `sound.get().rp2a03.square2`: title 53/53 + hub 41/41 samples match
  the melody, distinct freqs {261,294,330,392,440} Hz, MUSIC_ON=1 on both.
  **Music IS verifiable without pixels:** FCEUX sound.get() reports per-frame
  freq/vol and nesemu checks the ZP state machine.
- **M10 ARENA MUSIC done (2026-12-22): two-song data-driven player.** Combat was
  the last silent state — added a faster A-minor **combat theme** (MUS_ARENA,
  18 notes, ~1.7 s loop, driving A3-E4 ostinato, adds F4) for the **arena
  (state 1)**; title/overworld keep song 0 (MUS_DATA). To carry two songs with
  no duplicated player, refactored it **data-driven**: ZP `MELODY_PTR` $45/$46 +
  `MELODY_LEN` $47 + `MUSIC_MODE` $48 point at the current song's table;
  `_mus_tick` picks the song from GAME_STATE (1→song 1, 0/2→song 0, 3→stop) and
  on a song change reloads the pointer + restarts at note 0. `_mus_play_note`
  reads `(MELODY_PTR),Y` (indirect-indexed; Y is free across the jsr — MAIN
  holds no live Y); `_mus_next` wraps on `cmp MELODY_LEN` (per-song length).
  RESET seeds MELODY_PTR→MUS_DATA + MUSIC_MODE=0 so the first read is never
  power-on garbage. **Title→overworld still flows seamlessly** (song 0
  continues, note carries over); arena→overworld swaps songs. **Page-boundary
  edge:** MUS_ARENA ($96F9) spans 54 bytes crossing $9700, so late arena notes
  read `(MELODY_PTR),Y` across the page — the 6502 computes base+Y as 16-bit
  (correct); FCEUX confirmed it (arena 80/80 samples match, **F4 349.2 Hz
  present** — the song-1 marker that is NOT in song 0). **Verified BOTH:** nesemu
  `test_eve_music.py` **MUSIC OK** (title/hub MODE=0 ptr=$96C6, arena MODE=1
  ptr=$96F9 — a different table — notes advance) / FCEUX **FCEUX MUSIC OK**
  (title 57/57 + hub 41/41 song-0 matched, arena 80/80 song-1 matched + F4,
  MODE 0/0/1). ZEROPAGE grew to size $47 (ends $0048) — confirmed via an ld65
  map built with `rom/src/eve.cfg` + the toolchain ld65 (a stale manual map with
  wrong paths misleads).
- **THE BIG FALSE LEAD (this iteration — read before bisecting a ROM again):** the FCEUX
  outfit probe initially "proved" the pal2/pal3 init writes broke START (GAME_STATE stuck 0,
  and commenting the writes out "fixed" it). **The ROM was innocent.** Real bug: the probe's
  bare 3-frame `joypad.set({start=true})` hold — NOT re-asserted every frame — raced the NMI's
  GATE-skip under FCEUX bursty load (probe logged FRAME=20 of 33 advances = body skipped on 13
  vblanks; PAD_STATE=00 *during* the hold = pad never sampled while held). The +66 bytes of
  palette code only SHIFTED which vblank the hold landed on. Diagnosis that cracked it: log
  FRAME ($02) + PAD_STATE ($0A) + GAME_STATE ($0F) DURING the hold. Fix: re-assert START for 8
  frames; hardened all 9 probes carrying the bare pattern. **Rules: (1) the re-assert rule
  covers EVERY hold, START included; (2) when a previously-green probe flow dies after a small
  ROM change, suspect probe timing FIRST — add state logging before bisecting ROM logic;
  (3) init palette writes run under `sei` (NMI cannot fire) — the T-latch-assassin theory does
  not apply inside the init block.**
- **M10 BOSS MUSIC done (2026-12-23): a third song — the boss theme.** The
  climax of the run deserves its own music: added **MUS_BOSS** (16 notes, 74-frame
  ~1.2 s loop, A3-C4-E4-A4 with an **Ab4 chromatic tension note** + a fast D4-F4-Ab4
  A4 run) for the **arena while the boss is active**. The data-driven player makes
  this cheap: `_mus_song_sel` now picks the song from **GAME_STATE + BOSS_ST** —
  state 1 with `BOSS_ST==1` → song 2 (boss), state 1 otherwise → song 1 (arena),
  0/2 → song 0, 3 → stop — and the three-way pointer reload picks MUS_BOSS /
  MUS_ARENA / MUS_DATA. Boss death sets BOSS_ST=2 → the arena song returns (then
  STAGE CLEAR stops it). BOSS_ST is already initialized before the arena (new-game
  zeroes it, save-load restores it, leaving a live fight resets it), so the music
  never reads power-on garbage. **Verified BOTH:** nesemu `test_eve_music.py`
  **MUSIC OK** (boss forced with `s.cpu.wr(E_DEFEATS,30)`: MODE=2, ptr=$974D =
  MUS_BOSS — a third distinct table — notes advance) / FCEUX **FCEUX MUSIC OK**
  (four phases: title 57/57 + hub 41/41 song-0, arena 80/80 song-1, **boss 70/70
  song-2 matched with Ab4 415.3 Hz present** — the song-2 marker absent from songs
  0/1; MODE 0/0/1/2). The music now escalates title/overworld → arena → boss.
- **M10 SCREEN SHAKE / hit feedback done (2026-12-22):** the last piece of M10
  polish — Eve's contact damage now kicks the screen. New ZP **SHAKE_T $49**
  (seeded 0 at RESET — FCEUX/real HW don't zero ZP), set to **12** on both damage
  paths (`_ct_hurt` crawler contact + `_bt_contact` boss contact). The **NMI
  applies the shake**: while SHAKE_T>0 it offsets the horizontal scroll **±2 px**
  (alternating on FRAME parity) before the two $2005 writes, then `dec SHAKE_T`.
  This is **T-latch safe** — the NMI already reads PPUSTATUS (resetting T) and owns
  both $2005 writes every frame, so offsetting the scroll there can't desync T (the
  roadmap's "mind the T-register" worry does not apply). SHAKE_T is cleared on
  **every** combat-exit transition so it can't bleed into a stable screen:
  `_boss_down` (win), `_ct_gameover`, the arena→hub START handler, and arena entry
  (fresh-arena reset). **The win-screen clear was caught by a regression, not the
  eye:** the boss test lets the patrolling boss chip Eve (HP topped up), so SHAKE_T
  was still active when STAGE CLEAR rendered — the shifted screen clipped the text
  census to 200 px vs the expected 203. Clearing SHAKE_T in `_boss_down` restored
  203 exactly. A SHAKE_T insert also pushed `_owt_east`'s `bcc _owt_done` one byte
  past ±127 → inverted-test + jmp (the standing branch-range rule). **Verified
  BOTH:** nesemu `test_eve_shake.py` **ALL PASS** (SHAKE_T set to 12 on the damage
  frame; `bus.ppu.scroll_x` reads **2/254 for exactly 12 frames** then returns to 0
  — the ±2 px offset proven to reach the PPU; no bad opcodes) / FCEUX **FCEUX SHAKE
  OK** (probe forces crawler contact via `E_X := P_X`: SHAKE_T set to 12, counts
  down, game keeps running, mid-shake frame renders fully — 61440/61440 non-black
  px). Regression sweep extended to **20 tests** (added test_eve_shake): **20/20**.
- **M10+ LAKE done (2026-12-22): overworld 4→5 screens — the water area.** Screen 3
  is now a **lake** and the arena gate moved east to screen 4. Three new CHR tiles
  (81–83, `tools/eve_ow2.py`): water-surface A/B (a white ripple line, row-offset so
  alternating columns shimmer) + deep water, all in **BG pal2 ($3F09–0B)** — a palette
  slot that was completely unused (every screen's attr table is cleared to 0 = pal0),
  so the lake's water cells point their attr bytes at pal2 with zero collision risk.
  `_owd_lake` (called from `_ow_draw` in the same rendering-off context as the lair, so
  no extra NMI guard) fills surface row 26 with alternating A/B and rows 27–29 with deep
  water in **both nametables** (rule 10), then writes attr row 6 = `$A0` (bottom field →
  pal2) + row 7 = `$0A` (top field → pal2) so the water reads blue, not pal0. `_ow_trans`:
  the gate check moved `cmp #3`→`cmp #4` and the defensive wrap `cmp #4`→`cmp #5` (the
  arena→hub handler never writes OW_SCR, so it still returns to the gate screen). Because
  the hub is now 5 screens, `to_arena` needs ~604 frames (4×122 + 116) — raised the cap
  **600→900** in both `eve_nav.py` and `nav.lua`. **Verified BOTH emulators:** nesemu
  `test_eve_overworld.py` **OVERWORLD OK** (lake deep band y216–239 = **6144**, surface
  x64–255 = **1344** + **192** ripple, no gate; gate-now-on-4 = 54/1792/48/32; arena→hub
  returns to screen 4) / FCEUX `probe_fceux_overworld.lua` + analyzer **FCEUX OVERWORLD
  OK** (identical censuses across all 5 screens). Full sweep **20/20**.
- **M10+ CAVE done (2026-12-22): overworld 5→6 screens — the cave area.** Screen 4 is
  now a **cave interior** and the arena gate moved east to screen 5. Three new CHR tiles
  (84–86, `tools/eve_ow2.py`): rock mass (brown + 3 white mineral speckles), stalactite
  (brown spike), glow crystal (white diamond) — all BG pal0. The headline mechanism is a
  **per-screen dark backdrop**: `_ow_backdrop` (called at the top of `_ow_load`, under
  PPUMASK=$00) switches the universal $3F00 to black ($2F) on the cave screen and back to
  sky-blue ($22) everywhere else, using the NMI-off + `_restore_scroll` + re-arm discipline
  (same as the HP bar) so the palette write can't desync the T-latch — and because it runs
  on EVERY `_ow_load`, the backdrop is correct for the screen being drawn and is restored on
  every exit. `_owd_cave` erases the base clouds (CLOUD_ADR → tile 0 = backdrop, so nothing
  floats in the void), then fills a rock ceiling (rows 0-2) + floor (rows 26-29), hangs 4
  stalactites (row 3, cols 5/12/19/26 via CAV_STAL_COL) and sets the floor line (row 26:
  bone/crystal/skull/crystal via CAV_DET_COL/CAV_DET_TILE) — both nametables, no attr writes
  (pal0). `_ow_trans`: gate `cmp #4`→`cmp #5`, wrap `cmp #5`→`cmp #6`. **Verified BOTH
  emulators:** nesemu `test_eve_overworld.py` **OVERWORLD OK** (cave void y32-191 = **40960**
  fully black = backdrop switch + cloud erase proven; stalactites **176**, floor detail
  **109 white + 2 brown**, floor rock **5856**; gate-now-on-5 = 54/1792/48/32; arena→hub
  returns to screen 5) / FCEUX `probe_fceux_overworld.lua` + analyzer **FCEUX OVERWORLD OK**
  (identical censuses across all 6 screens — the $3F00 switch renders black on real HW).
  Full sweep **20/20**.
- **M11 WORLD MAP done (2026-12-23).** START on the overworld (previously unused there) opens
  GAME_STATE 4: a horizontal strip of seven 4×4-tile cells — one per location (plains / road /
  lair / lake / cave / gate / arena), each filled with that area's representative tile
  (`MAP_TILES` RODATA table); the current screen (`OW_SCR`) is a solid-white marker cell; a
  black "map table" backdrop (`$3F00=$2F`, NMI-off palette write); a PRESS START hint. START
  closes it — `_open_map` **consumes `PAD_EDGE`** so the opening press can't instantly re-close
  the map (the NMI-off backdrop window can skip an input sample and leave the edge stale — traced
  via a per-frame GS/PAD_EDGE dump, then fixed). The lake cell's attr → BG pal2 (blue water); the
  marker cell's attr is forced back to pal0 so the white marker stays white on every screen. Both
  nametables (rule 10). Music untouched (`_mus_song_sel` defaults state 4 to song 0 = overworld
  theme, so it flows seamlessly). **Verified BOTH emulators:** nesemu `test_eve_map.py` **MAP OK**
  (open/close; marker = 1024 white px on the current cell; marker tracks `OW_SCR` after walking
  east; PRESS START renders; backdrop black) / FCEUX `probe_fceux_map.lua` + analyzer **FCEUX MAP
  OK** (identical censuses — the NMI-off `$3F00` write holds on real HW). Sweep = 22 tests.
- **Posterity (user directive 2026-12-23):** old ROMs are never deleted; `rom/posterity/` holds
  `eve_v1_featurecomplete_2026-12-23.nes` + `platform_v1.nes`. Cross-session `.sav` persistence
  was closed earlier (`test_eve_save_persist.py`: session 1 saves → 8 KiB file → a fresh Sim loads
  it → title detects → A restores).
- **M12 SCROLL STAGE done (2026-12-23): the first real scrolling level.** DOWN on the overworld
  enters GAME_STATE 5 — a 3-screen-wide (768 px) level that scrolls by the **column-shift method**:
  the level tilemap lives in a WRAM buffer (`SCRL_BUF` $6040, row-major 30×96); NT0 holds the
  visible 32-column window and is **re-rendered from the buffer every 8 px of camera travel**
  (`_scroll_redraw` touches only the varied rows 25-26 — sky + sub-surface dirt are uniform, so a
  window shift never changes them); `SCROLL_X = CAM & 7` gives sub-tile smoothness between
  re-renders. The camera follows Eve's 16-bit level X (`SCRL_PX`), clamped to [0, 512]; Eve draws
  at screen X = level X − camera. START exits. **Bug found + fixed:** `_scroll_render` advanced the
  nametable row address with `inc` (+1) instead of `adc #32`, so each of the 30 "rows" shifted the
  window by a single column and only NT0 rows 0-1 ever got written (rows 2+ stayed overworld).
  Diagnosed by staged isolation — a solid NT0 auto-increment fill worked, but the per-row-PPUADDR
  fill showed row0 white / row1 partial / rows2+ untouched, pinning the +1 increment. **Verified
  BOTH emulators:** nesemu `test_eve_scroll.py` **SCROLL OK** (9 checks: enter/exit, row-26 stones
  render, empty sky, camera-follow P_X 40→120, **column-shift redraw mound 16→0 px**, east clamp
  P_X→255) / FCEUX `probe_fceux_scroll.lua` + analyzer **FCEUX SCROLL OK** (GS=5, stones=516,
  frame delta=2429). v1 scope: flat ground (no jump/enemies yet), hidden UP trigger (the first DOWN trigger collided with test_eve_bomb's DOWN+B-on-hub check — UP is untested on the overworld).
  Sweep = 23 tests.
- **M12b ROLLING HILLS + JUMP done (2026-12-23): the scroll stage is a real platformer run.** The
  flat treadmill became terrain: `_scroll_gen` now fills from a 16-column hill table (`HILL_PAT`,
  ground surface = `27 - HILL_PAT[col & 15]`, heights 0-2 -> surface rows 25-27), so the surface
  rolls but stays inside rows 25-27 and `_scroll_redraw` STILL only re-renders rows 25-26 (rows
  27-29 are always ground) — the cheap redraw is preserved. Eve's Y now FOLLOWS the terrain
  (grounded: `P_Y = surface*8 - 24` at her column, recomputed every frame from `(SCRL_PX>>3)&15`)
  and she can JUMP (A) with level-space gravity (`P_VY`/`P_GR`, the `_ow_move` pattern) landing
  back on the surface. Ground renders as 2px grass + 6px dirt per tile (nesemu + FCEUX census
  identical: 1536 grass + 4608 dirt px in rows 27-29). **Verified BOTH emulators:** nesemu
  `test_eve_scroll.py` **SCROLL OK** (10 checks: enter/exit, flat start Y=192, ground + hill-crest
  render, terrain-follow min Y=176, jump apex Y=159 then lands, camera-follow X=120, east clamp
  X=255, redraw clean over hills) / FCEUX `probe_fceux_scroll.lua` + analyzer **FCEUX SCROLL OK**
  (GS=5, grass 1536/261 exact match, delta=2225). Sweep = 23 tests.
- **M12c PITS done (2026-12-23): the scroll stage has hazards to jump.** `HILL_PAT` value **5 = pit**:
  those columns generate as all-sky (a hole punched through rows 27-29), so `_scroll_redraw` widened
  from 2 rows to a **5-row loop (25-29)** driven by `RR_BLO/RR_BHI/RR_NTL` base+NT-row tables. Falling
  in = **respawn at the last safe spot** (`SCRL_SAFE`/`SCRL_SAFEY` = level X / P_Y, recorded every
  grounded frame in `_sc_ground`; init seeds them to the start) — no life lost, the stage stays
  friendly. **The trap that defined the tuning:** Eve keeps her horizontal drift while falling
  (2 px/frame), so with the original Y=232 respawn threshold she drifted the full 2-column pit and
  landed on the far side — the pit was NOT a hazard. Fixed by dropping the threshold to **Y=212**,
  which fires while she is still over the pit (col 14) instead of after the drift carries her across.
  Jumping (A) is the solution: the ~32 px jump arc clears the 16 px pit. **Verified BOTH emulators:**
  nesemu `test_eve_scroll.py` **SCROLL OK** (9 pit-aware checks: enter/exit, flat start, ground+hill
  render, terrain-follow, **pit hazard fall spike Y=207 -> respawn**, **pit jump-over clean arc max
  Y=192 < 212 + landed**, camera-follow past the pit X=120) / FCEUX **FCEUX SCROLL OK** (GS=5, grass
  1344, hill 197, **pit-hole sky=384** = the gap renders on real HW, delta=2545). **FCEUX probe
  lesson:** fixed-frame jump timing is useless under FCEUX's bursty pacing — the probe now does a
  **feedback jump** (read Eve's screen X from the OAM shadow `$0203` each frame, press A only when X
  is in the col-12 pit-edge window 88-104), which is pacing-independent and cleared the pit reliably.
  Sweep = 23 tests.
- **M12d ENEMY done (2026-12-23): the scroll stage grew a whip-killable crawler.** The enemy lives
  at a LEVEL X (`E_LX=148`, flat col 18 past the first pit); `_scroll_enemy` — a **subroutine
  `_sc_commit` jsrs every frame** (every physics path converges on `_sc_commit`, so it runs grounded /
  airborne / falling alike) — converts it to screen X (`E_LX - camera`) each frame, so the whip-reach
  (44 px) / contact (14 px) / kill math reuse the arena's screen-space `P_X`/`E_X` patterns verbatim.
  **B cracks the whip** (WHIP_T=16 -> kill + score odometer +1 + `SfxHit`); **contact hurts** (HP-1 +
  60f invincibility + shake); **HP 0 -> game over -> TITLE** (arena's NMI-off `draw_title` path;
  `_sc_commit` skips the sprite commit when GAME_STATE left 5). Hearts now show in state 5. The
  crawler hides when off-screen or dead (`E_ALIVE` toggled per frame + `E_DEAD` permanent-kill flag).
  **Two assembly lessons:** (1) inserting the block before `_sc_commit` pushed it past the short
  `bcc _sc_commit` in `_sc_land`/`_sc_gap` -> range error; fixed with inverted `bcs`+`jmp`. (2) the
  enemy logic must run on EVERY physics path, so it is a jsr'd subroutine, not inline fall-through
  (the `jmp _sc_commit` paths skip inline code placed before the label). **Verified BOTH emulators:**
  nesemu `test_eve_scroll_enemy.py` **ENEMY OK** (8 checks: present, OAM-committed, whip kill +score
  +hidden, contact HP 3->2, HP0 game-over, exit) / FCEUX **FCEUX SCROLL OK** (crawler px=148 renders
  at screen X 148 + ground/pit/delta). ZP addrs from the ca65 listing (ZEROPAGE loads at $0002,
  actual = listing offset + $02): GAME_STATE $0F, E_X $16, E_ALIVE $18, EVE_HP $19, SCORE_ONES
  $32, SCRL_PX $53/54, E_LX $5C, E_DEAD $5D. **ZP-append lesson:** E_LX/E_DEAD were first
  inserted MID-combat-block (after E_ALIVE), shifting EVE_HP/E_DEFEATS/SCORE/etc. +2 and
  breaking 16 tests that hardcode combat ZP addresses (sweep crashed to 8/24); fixed by
  APPENDING them at the very end of ZEROPAGE (combat ZP back to M12c addresses, sweep green).
  New ZP vars must ALWAYS be appended at the end, never inserted mid-block. Sweep = 24 tests.
- **M12e PATROL done (2026-12-23): the scroll crawler now paces.** It walks the flat-ground range
  [148,160] (`E_LX += E_VX`, clamping + two's-complement-flipping `E_VX` at each edge); `_scroll_init`
  seeds `E_VX=+1`, and the patrol block sits in `_scroll_enemy` right after the whip timer (guarded by
  `E_DEAD` so a destroyed enemy holds still). Combat is now dynamic: time the whip or jump the pacing
  enemy. **Range tuned for deterministic tests:** [148,160] keeps the whip-kill in reach from
  SCRL_PX=120 (E_X-P_X in [28,40] < 44), keeps contact firing at SCRL_PX=148 (|E_X-P_X| in [0,12]
  < 14), and stays out of test_eve_scroll's pit-jump run (Eve ~134, P_X=120 -> distance >= 14).
  **Verified BOTH emulators:** nesemu `test_eve_scroll_enemy` **ENEMY OK** (9 checks incl. the new
  patrol moves/stays-in-range check) / FCEUX **FCEUX SCROLL OK** (crawler px=148). Sweep = 24 tests.
- **M12f HEART COLLECTIBLE done (2026-12-23): a heal heart sits in the scroll stage.** A level-space
  heart at level X=220 (flat col 27, past the patrolling enemy); `_scroll_collect` (jsr'd from
  `_sc_commit` just before `_commit_eve`) converts it to screen X each frame (220 - camera) and
  **arms the arena's existing DROP_ heart render path** (CHR tile 23, OAM slot 24) — no new sprite
  code. Touching it **while damaged** heals +1 (Zelda rule: a full-HP Eve leaves it on the ground —
  `cmp MAX_HP / bcs` skips the pickup so it's never wasted); the `H_GOT` flag (APPENDED at the end
  of ZEROPAGE, $5E) latches the pickup. **Verified BOTH emulators:** nesemu `test_eve_scroll_heart`
  **HEART OK** (5 checks: damaged heals 2->3 + collected, full-HP leaves it, OAM-rendered, exit) /
  FCEUX **FCEUX SCROLL OK** (heart px=32 at screen 220,184). Sweep = 25 tests.
- **M13 COIN TRAIL done (2026-12-23): a run-through coin trail in the scroll stage.** 3 coins at
  level X 82/90/98 (flat cols 10-12, before the col-13 pit), OAM Y=196 (Eve's torso height on flat
  ground). `_scroll_coins` (jsr'd from `_sc_commit` after `_scroll_collect`) converts each to screen
  X (level - camera), renders it to OAM slots 36-38 ($0290/$0294/$0298, CHR tile 87 = white/silver
  disc + red core, pal0 — NEW tile appended to CHRDATA), and collects on touch (|P_X+4 - screenX| < 12
  && |P_Y - 196| < 16) -> +1 score odometer (decimal carry chain) + hide. COIN_GOT is a ZP bitmask
  (bit i = coin i taken, APPENDED at the ZEROPAGE end) so a coin is never re-scored. **Bug found +
  fixed:** the generator computed the OAM tile/attr/X addrs with `int(slot[2:],16)` — for "$0294"
  that's "294" (0x294) -> `$02295` (PPU-mirror region!) instead of `$0295`; coins 0/2 only "worked"
  by reading back their own garbage writes while the middle coin never collected. Fixed by computing
  the slot base from the slot NUMBER (`$0200 + slot*4`). **Verified BOTH emulators:** nesemu
  `test_eve_scroll_coins` **COINS OK** (5 checks: 3 rendered, run-through collects all 3 = SCORE_ONES
  3, hidden, exit) / FCEUX **FCEUX SCROLL OK** (coins px=156 = 3x52). Sweep = 26 tests.
- **M14 SPRINGBOARD + bonus coin done (2026-12-24): a bounce pad launches Eve to a high bonus coin.**
  A springboard on flat col 28 (level 224-231, clear of every test path) — when Eve is grounded over
  it the grounded path `jmp _sc_bounce` sets `P_VY=-12` (vs a normal jump's -8) -> apex ~114 vs ~156.
  A bonus coin sits above it at (level 228, Y=136): reachable ONLY by the bounce, because a normal
  jump's apex 156 stays outside the coin's `|P_Y-136|<16` window (P_Y 120..152) — and the pad is
  checked BEFORE the A-jump, so Eve can never stand/normal-jump on it. `_scroll_bonus` renders it to
  OAM slot 39 ($029C, CHR tile 87 reused) + collects on touch -> +score (reuses `_scl_pts`) + a
  `BONUS_GOT` latch (ZP $60, appended at the ZP end). **Branch-range discipline:** the pad check is a
  compact `jmp _sc_bounce` (routine placed after `_scroll_coins`) so `beq _sc_gap` stays within
  +/-127 — no Range error. **Verified BOTH emulators:** nesemu `test_eve_scroll_spring` **SPRING OK**
  (7 checks: rendered, bounce apex <150, collects bonus, scores, hidden, exit) / FCEUX **FCEUX SCROLL
  OK** (bonus px=52). Sweep = 27 tests.
- **M15 exit-flag ATTEMPTED + REVERTED (2026-12-24): FCEUX regression — do NOT re-add without debugging first.** A goal flag at level 250 (OAM slot 40 `$02A0`, CHR tile 88) + a `_scroll_exit` render routine + an `SCRL_PX>=248` completion trigger in `_scroll_tick` (reusing the START-exit path: +1 score, GAME_STATE=2, `_ow_load`) was built and **nesemu-verified (sweep 28/28, `test_eve_scroll_exit` EXIT OK)** — but it **froze FCEUX**: in the scroll stage Eve stopped dead at SCRL_PX=40 (coins/crawler/heart still rendered, bonus/flag not, GAME_STATE=5). Bisect inconclusive (disabling the trigger: still frozen; disabling the `_scroll_exit` wiring too: anomalous GAME_STATE=0). Root cause never found — needs interactive FCEUX probing (nesemu unaffected, so likely an OAM-slot-40 / CHR-tile-88 / frame-timing interaction only the accurate PPU sees). **Reverted to M14** (tile 88 + `_scroll_exit` + trigger + wiring + sweep/analyzer entries all removed); FCEUX restored (delta=3020, bonus px=52, nesemu SCROLL OK). The orphaned `tools/test_eve_scroll_exit.py` is kept as the spec for a future re-attempt. **Lesson: a nesemu-clean feature is NOT FCEUX-clean — verify any scroll-stage addition on FCEUX before calling it done.**
- **M16 end-of-trail treasure DONE (2026-12-25): VERIFIED BOTH emulators.** A gem (CHR tile 86, T_CRY) at level 250 (the trail's end), OAM slot 40 (`$02A0-$02A3`), **+5 score on touch**, `TRG_GOT` $61 latch. Deliberately **touch-only — NO stage transition** (M15's exit/overworld path is what froze FCEUX). **Verified BOTH:** nesemu `test_eve_scroll_treasure` **TREASURE OK** (7 checks: rendered, gem tile 86, collected, +5, hidden, exit) / FCEUX **treasure px=21**, delta=3144, **no freeze**. This also **proves scroll-stage OAM slots/CHR tiles/sprites are FCEUX-safe**. Sweep = 28 tests.
- **M17 treasure-as-stage-goal DONE (2026-12-29): VERIFIED BOTH emulators — the scroll stage finally has a real finish line.** Touching the M16 end-of-trail gem now CLEARS THE STAGE (`lda #2 / sta GAME_STATE / jsr _ow_load` — the same exit path the START button uses); `_sc_commit` skips the sprite commit once GAME_STATE≠5. **Verified:** nesemu `test_eve_scroll_treasure` **TREASURE OK** (touch → +5 → state 2) / FCEUX scroll **no freeze** (delta=3144, treasure px=21) / FCEUX **`EXIT OK`** (START → overworld: `_ow_load`-from-scroll is PPU-safe). Delivers the roadmap's "exit/goal at the trail's end" using only FCEUX-proven pieces. **Refines M15:** the freeze was NOT OAM slots (M16) and NOT `_ow_load` (M17) — likely M15's new CHR tile 88 / `_scroll_exit` Y=200 render, never pinned but sidestepped. Caveat: the FCEUX scroll probe's Eve gets stuck at the col-12 pit (probe-jump limitation, not a game bug — nesemu clears it), so the treasure-*touch* trigger is nesemu-verified; its `_ow_load` transition is FCEUX-verified via START-exit. Sweep = 28 tests.
- **M18 self-play/test system + touch-exploit fix DONE (2026-12-30): an AI playtester found and fixed a real ROM bug.** Built a gym-style structured-state env (`tools/eve_env.py`: 14-dim ZP obs — vel/grounded/height/progress/enemy-relX/8-tile terrain lookahead from HILL_PAT; 6 discrete actions; reward = progress − damage − fall + treasure), a terrain-aware heuristic autopilot (`tools/eve_autopilot.py` — reads terrain, jumps pits reliably), and a pure-Python neuroevolution agent (`tools/eve_agent.py`, 14→10→6 MLP + GA: elitism/tournament/crossover/gaussian-mutation). **FCEUX:** autopilot ported to `probe_fceux_autopilot.lua` — clears the FULL stage on the real PPU (pit + crawler + treasure, hp=3, zero damage), fixing the old probe's "stuck at the col-12 pit". **The agent reward-hacked a ROM bug:** after fixing fitness from distance-only to reward-to-go, the net converged to a suspiciously flat ~42 and the replay contradicted itself (`cleared=True` yet `best_px=40`); tracing per-step actions showed it learned to walk LEFT into the far edge, where the treasure's 8-bit touch check `(P_X+4) - screenX` wraps (−246 mod 256 = 10 < 12) and falsely fires the gem. **Fix:** carry-based distance check (`sbc` carry picks Eve's side of the gem; each side range-checked) so a wrapped-far distance can never pass — `jmp` not `bra` (this ca65 rejects `bra`). Verified: `diag_left` exploit dead (TRG=0 at px=0), `test_eve_scroll_treasure` TREASURE OK, sweep 28/28, FCEUX autopilot still clears. **Sweep:** `test_eve_autopilot` is now a permanent regression test (29 tests) — a navigation break fails the suite instead of hiding behind a render census. **Retrain — the eval-noise fix made the neural agent genuinely clear the stage.** The first post-exploit retrain looked converged (best 66.5) but its saved argmax policy ran PAST the gem (`cleared=False`) — 66.5 was inflated by the ~10% action noise in eval (eval-noise vs. deploy-argmax mismatch). **Fix:** `eve_agent.evaluate()` now scores with the DEPLOY policy (argmax, explore=0) over a FIXED start pair (40 + curriculum) — honest, fair, no single-trajectory overfit. **Result (25 gens):** best fitness 69.6 (argmax); the explicit `replay(start_px=40)` prints **`cleared_stage=True` (best_px=256, hp=3)** — the first time the NEURAL agent (not just the heuristic autopilot) genuinely finishes the stage under its own deploy behavior; the population was still converging (avg ~44, worst positive). **Lesson: always replay the saved GA net with explore=0 before claiming it learned a goal.** **FCEUX verification DONE — the neural agent transfers sim→real hardware:** `probe_fceux_agent.lua` ports the net to the accurate PPU (weights exported to `eve_agent_net.lua` via gen_net_lua.py; hand-written clamped tanh MLP since Lua 5.1 lacks math.tanh; `observe()` mirrored exactly — same ZP addresses, same formulas). Key enabler: plat_sim's `bus.read` is UNSIGNED (0-255) exactly like FCEUX `memory.readbyte`, so the 14-dim obs matches bit-for-bit (verified empirically: jump shows P_VY raw 249-255). The trained argmax policy prints **`cleared_stage=true`** (px 104→170→240→treasure, hp=3, zero damage). The self-play system is now end-to-end complete: env → heuristic autopilot (nesemu+FCEUX) → neuroevolution agent (learns to clear, honest argmax fitness) → FCEUX-verified net. Posterity: `eve_touchfix_2026-12-30.nes`.
- **Next:** the scroll stage is a hills-pits-patrolling-enemy-heal-heart-coin-trail-springboard platformer run.
  Natural follow-ups: moving platforms, multiple enemy placements or variety, an exit/door or reward at
  the trail's end, and a more discoverable entrance than the hidden UP press (or convert an existing
  overworld area). The engine (WRAM buffer + camera + `_scroll_redraw` + terrain-follow/jump/pit-respawn
  + `_scroll_enemy` combat/patrol + `_scroll_collect`/`_scroll_coins`/`_scroll_bonus` pickups +
  springboard bounce) is reusable; only level data + content logic change.

**(Original merge summary):** TITLE MERGED INTO DODGE + FULL STATE MACHINE VERIFIED. runner.nes is now
a complete game: TITLE (MEQUANES + checker border + WIN AT 100 + PRESS START, from title.nes.asm) ->
Start -> PLAY (DODGE with score HUD) -> GAME OVER (lives=0) / YOU WIN (score>=100) -> Start -> title.
End screens keep the digit HUD visible = final score display. All verified on FCEUX with exact pixel
counts (see "Title merge" below). **RE MILESTONE (2026-12-22): DONE — first pass.** Downloaded **BombSweeper** (SnowBro, public
domain, NROM-128 16K+8K; md5 176b18a259ad4529e6057d3f0cb88759; from Zophar's PD collection via
NES Ninja mirror — Zophar's own roms.zophar.net host is dead/NXDOMAIN). Built `tools/disasm.py`
(6502 recursive-descent disassembler, opcode table derived from FCEUX's own asm.cpp; modes:
--no-tables clean skeleton, --linear START,END, --map call graph + PPU/APU touchpoints). Full
engine analysis in **`re/RE-NOTES.md`**: table-driven state machine (2-byte handler table at
$8AA2 + stack-trampoline dispatcher keyed by $05), NMI-single-writer PPU discipline (all
$2000-$2007 writes in NMI from ZP state $00-$03 — kills the T-latch race class), input sampled
in NMI with edge detect ($0C state / $0D just-pressed), master timer fanning to 8 entity timers
($1D -> $15-$1C), deferred level unpack via dirty flag ($CB -> sub_82F1 -> $0700 work RAM),
OAM DMA every frame from $0200 shadow. Verified running on FCEUX (probe_bs_boot.lua).
**Template v2 (same day):** `template.nes.asm` upgraded with the stolen patterns (backup:
`.bak-pre-patterns`), all FCEUX-verified via `probe_template_patterns.lua` +
`probe_edge_debug.lua`: (11) NMI-single-writer PPU — PPUCTRL_M/PPUMASK_M/SCROLL_X/Y in ZP,
NMI applies every frame (border render proves PPUMASK applied); (12) frame-pacing gate —
NMI sets GATE, main loop clears, body skipped if already run (graceful skips observed under
FCEUX pacing); (13) NMI input — ReadPad in NMI, PAD_STATE bit0=R..bit7=A, PAD_EDGE =
(old EOR new) AND new — verified: UP hold -> 0x08, A tap -> edge exactly once per press;
(14) master timer fan-out — MTIMER/MRELOAD drives COLORIDX (palette cycle, +1/40f verified);
(15) table-driven states — documented in header + RE-NOTES (copy from BombSweeper when needed).
Gotcha found: FCEUX joypad.set A-button key is UPPERCASE "A" (button_mappings[] in
lua-engine.cpp) — {a=true} silently no-ops. Build 40,976 B; mk.py check: border+interior
green (text-region line is the known title-screen diagnostic, N/A for textless ROMs).

**Level-load + event engine DECODED (same day, probe_bs_level.lua + linear sweeps):**
dispatcher table is read relative to the trampoline's return address and stores
mirror-space (target-1) — solves the old "states off by one" mystery (PC = entry+1 in mirror
space = linear target). $CB dirty flag is set by title code $803F. Pointer table $858B
(runtime-verified, ×2 indexing via ASL A) -> 8-byte record = [entity0 script ptr][divisor]
[entity1 script ptr][divisor][payload blob ptr]. The $858B-$8650 region is ONE packed
structure: table + records + BYTECODE script blobs. Per-entity script interpreter ($83EB-
$84A7) with fetchers $856B/$8562 (high bit = branch flag), opcodes FB (save state+index) /
FC (loop-rewind w/ counter) / FD (save value) / FE (jump index) / low (repeat+payload);
animation timing via $0723 divisor -> $070F frame -> $0714 length -> $071E repeats; sound is
a data blob too ($83C6: notes -> APU pulse 1 $4000-$4003). Pattern: data-driven bytecode
event engine — 99 levels = 99 records, zero code changes. Open: level progression past
level 0 (table words 2+ are not valid records). All in RE-NOTES.md.

**Play-state pass DONE (same day, probe_bs_play.lua):** state 4 = gameplay (~3 entities
animating in OAM, stable idle); SELECT+START = deliberate explosion VERIFIED -> state 11
(frozen explosion display, stable 120+ frames); no $CB reload on play/death. Level
progression still untriggered (needs a level-clear path we haven't hit). RE-NOTES.md updated.

**GAME SOUND + JINGLE (2026-12-22 — latest milestone):** runner.nes now has a complete sound
identity. Pre-existing: SfxDodge (660 Hz blip per dodge), SfxHit (200 Hz), SfxOver (120 Hz),
$4015 pulse-1 enable in RESET. NEW: victory jingle — SfxWin1 (881 Hz) + SfxWin2 (1316 Hz):
to_win plays note 1 and arms SCORE+1=22 as the delay counter (ZP is full; the score hi byte
is free on end screens — WIN fires at score<256 — and _do_game_init re-zeros it); _end_tick
counts it down ONLY in ST_WIN and fires note 2 exactly once. _title_tick plays a confirmation
blip (jsr SfxDodge) on TITLE->PLAY. VERIFIED: note 1 = 880.79 Hz (sound.get); note 2 = 1316 Hz
vol=1 on all 15 post-event samples (probe_jingle_event.lua on runner_win0.nes, the
WIN_SCORE=0 variant — event-based: poll SCORE+1 until 0, then sample sound). Full regression
probe_title_flow.lua on shipping runner.nes: A-F all true — "FLOW VERIFIED" (controls
120->110/134, game over score=14 lives=0 over=1, full cycle title->play->over->title->replay).
mk.py check runner green (0/512 text mismatches, border olive). Backup:
runner.nes.asm.bak-pre-jingle. Test variant kept: runner_win0.nes.

**PACING DISCOVERY (cost 3 probe runs — do not re-derive):** FCEUX under Lua load does NOT
pace frameadvance 1:1 with emulated frames — it stalls, then catches up in BURSTS (observed:
NMI frame counter +8 in one probe iteration while DTICK/SCORE+1 step once per 8 iterations;
steady state is 1:1 — probe_pacing.lua on title showed DTICK and FRAME stepping 1:1 with
occasional stalls). Consequences: (1) frame-count-based probes LIE — the 22-frame jingle
delay took 134 probe iterations to observe; (2) probe log lines can show stale mirrors while
the check immediately after shows sane values (log file I/O between reads gives the emulator
catch-up time — the "[B f=43] lives=0" vs "[B check] mirrors sane: true" artifact);
(3) VERIFICATION MUST BE EVENT-BASED: poll a ZP condition until it changes (hold-until-state-
change for flows; poll SCORE+1 until 0 for the jingle) — never count frameadvances.
sound.get() every frame adds load — sample sparsely or only at event time.

**Runtime pass DONE (same day):** `re/probe_bs_runtime.lua` (FCEUX, injected input) confirmed
the static analysis live: $07 gate = frame-pacing guard (NMI sets it, main loop clears each
iteration; body skipped if already run — degrades gracefully when the busy-wait loop misses
vblanks; 1:1 during steady gameplay); $CB dirty-flag lifecycle observed (set by title handler,
consumed by NMI next frame); state machine live (0->1 attract, ->3->4 gameplay after Start,
entities moving in OAM shadow); $0700 work area live (checksum changes during play). All in
RE-NOTES.md "Runtime verification". Remaining open items: CHR/sprite analysis, sound trace,
exact player-sprite identity, per-level pointer math.
(History: 2026-12-21 — title screen fixed + verified; root causes: palette base offset, 8+8 planar CHR,
T-register trap. Toolkit: tools/mk.py. Lessons in the nes-rom-dev skill.)

**LATEST (same day):** controller input built + verified on BOTH emulators — `input.nes`
(movable player sprite + vblank-synced game loop), nesemu gained $4016/$4017 controller
support, and a FCEUX `joypad.set` injection probe confirms movement on real-HW emulation.
See "Controller input" below. **Plus the first PLAYABLE game:** `game.nes` "Catch"
(move + catch + score pips + respawn), FCEUX-verified — see "Playable game: CATCH" below.
**Smooth scrolling** (scroll.nes) is now rendered + verified on BOTH nesemu and FCEUX — see
"Smooth scrolling" below. **Second game in progress:** `runner.nes` "DODGE" (side-scrolling
runner) — built + nesemu-verified; its FCEUX gameplay probe is the ONE open item — see
"Runner: DODGE" below.

## Goal
Get the self-made test ROM to render its title screen, verified with real output (PNG frames) —
DONE + FCEUX-verified. Then build a reusable toolkit/skillset so actual games can be made.
**Status 2026-12-22:** DODGE is a full game (title -> play -> end screens), player-verified
movement, and the next step is reverse-engineering a real public-domain ROM (fresh chat).

## Title merge (2026-12-22) — DONE, fully verified
`runner.nes` now merges `title.nes.asm`'s screen with the DODGE game. State machine:
- `GAME_STATE` zpage (mirror `$0308`, written LATE — only once a screen is fully drawn):
  0=TITLE 1=PLAY 2=OVER 3=WIN. Debug mirrors: `$0309`=GAME_STATE, `$030A`=DTICK, `$030B`=FRAME.
- **Shared init:** RESET clears to title; TITLE->PLAY (`_to_play_entry`) sets GAME_STATE=ST_PLAY,
  PPUMASK=0 (rule 8), and jumps into the same `_do_game_init` (field fill + game init + OAM build).
  Screen decision at the end of init branches on GAME_STATE. End->title = plain `jmp RESET`.
- **Transitions render with PPUMASK off** (main loop runs after vblank => rule-8 safe; 1-frame
  black flash is the screen change). **CRITICAL: set GAME_STATE *before* the nametable redraw** —
  the NMI's `$2005` scroll writes would otherwise clobber the T latch mid-draw (this corrupted
  GAME OVER into scattered pixels; caught by framebuffer pixel counts + nametable readback).
- **START lockout (15 frames, DTICK reused — ZP is full):** a held Start must not skip through
  end->title->play in consecutive frames. Probes must HOLD the button until the state changes
  (fixed-length presses race the lockout; countdown speed varies with emulator pacing — observed
  1:1 up to ~1:5).
- **Border columns:** PPUADDR must be rewritten per tile (auto-increment steps +1, NOT the +32 a
  column needs). `_col_page` subroutine: hi in Y, count in X, lo in TMP (+32/tile); page chunks
  7,8,8,5 tiles wrap the lo counter exactly at page boundaries. No 16-bit scratch (ZP full).
- **CHR additions (tiles 13-29):** checker(13) + M,E,Q,U,A,N,S(14-20, verbatim from title.nes.asm)
  + G,O,V,R,Y,W,I,P,T(21-29, new 7x7 glyphs, bits 6-0, bit6=leftmost). Space = tile 0.
- **Text:** RODATA tables (TXT_TITLE/GOAL/START/OVER/WIN), inline `lda TABLE,y` loops (no TXT_PTR
  zpage — ZP full). Layouts: MEQUANES r14c12 ($21CC), WIN AT 100 r17c11 ($222B), PRESS START
  title r20c10 ($228A) / end screens r18c10 ($224A), GAME OVER r13c11 ($21AB), YOU WIN r13c12 ($21AC).
- **End-of-frame checks** (after _commit, PLAY only): GAME_OVER -> to_over; SCORE>=WIN_SCORE(100)
  -> to_win. `_hide_field` keeps sprites 7-9 (digit HUD) visible on end screens = final score.
- **Expected pixel totals — COMPUTE FROM CHR BYTES, never hand-count** (hand counts were wrong):
  MEQUANES=172, WIN AT 100=137, PRESS START=202, GAME OVER=164, YOU WIN=103, checker=32/tile,
  digits 0-9 = 19,10,14,14,14,17,15,11,17,15.
- **Framebuffer dumps must SETTLE 20-30 frames after a transition** — the transition frame renders
  mid-switch (PPUMASK toggling) = garbage; the settled screen is the truth.
- **Verification (all green):** probe_title_flow.lua (A boot=TITLE, B start->PLAY mirrors 0/3/0/120,
  C UP 120->107 / DOWN ->120, D crash->OVER score=14, E hold->TITLE, F replay->PLAY) + pixel checks
  ALL PASS (title 9/9, over 3/3 incl. digit HUD 24px='1'+'4', title2 172). WIN path on the
  runner_win15 variant (WIN_SCORE=15): dodge AI -> score=15 -> state=3 -> YOU WIN 103 + PRESS START
  202 + digits 27 ('1'+'5') -> title. Probes: probe_title_flow/probe_over_trace/probe_boot_trace/
  probe_nt_readback/probe_win15 (.lua + .txt logs in rom/build/).
- Gotchas hit: Lua comments are `--` not `|--` (that's read_file's line-number separator); printf
  mangles Lua sources (use write_file); `a = true break` needs `;`; ppu.readbyte nametable reads
  are inconsistent (returned 0 on a rendered title) — pixel counts are authoritative.
- Backup of the pre-merge source: `rom/src/runner.nes.asm.bak-pre-merge`.

## Why chats kept "vanishing" (RESOLVED — not data loss; 3rd occurrence 2026-12-21)
Hermes gateway auto-resets sessions on context overflow + compression exhaustion
(`end_reason=session_reset` in state.db; see agent.log). Old chats stay in the DB.
NES chat transcripts exported to `recovered-chats/`. The work files were never lost.
**3rd occurrence (2026-12-21 12:09:47, the 28h runner chat):** the session hit the worker's hard
409,600-token cap (config `context_length: 409600`). 41 compressions ran but each reclaimed only
~6-12K tokens against a 150-190K protected tail (summaries grew 16KB->64KB), so the prompt reached
409,899 -> HTTP 400 "leaves no room to answer" -> compression failed 3 attempts -> gateway auto-reset
and detached the chat. Full transcript (1,977 messages) exported to
`recovered-chats/NES-runner-game-build__local-84b910__ended-20261221-120947.md`.
**Prevention:** this file is the continuity mechanism and survived all three deaths — update it at
EVERY milestone, and start a fresh chat per milestone instead of running one session for 28h.

## Project layout
- `emulator/` — FCEUX checkout (base of our emulator). Built binary: `emulator/vc/x64/Release/fceux64.exe`
  - local mods: `src/lua-engine.cpp` (adds `gui.gdscreenshot` Lua fn), `vc/vc14_fceux.vcxproj`
  - build: `build/build_fceux.bat` (MSVC v143 x64 Release; log: `build/build_fceux.log`)
- `toolchain/bin-msvc/` — source-built cc65 (ca65.exe, ld65.exe, ...) — WORKS
- `rom/src/hello.nes.asm` — "Color Cycle" test ROM (stripes/checker, 16-step palette cycle).
- `rom/src/title.nes.asm` — TITLE SCREEN ROM (the deliverable) -> `rom/build/title.nes`.
- `rom/src/nes.cfg` — ld65 config (HEADER/CODE/VECTORS/RODATA/ZEROPAGE/CHRDATA segments)
- `rom/build_rom.bat` — ca65 + ld65 -> `rom/build/hello.nes` (needs VS2022 BuildTools vcvars64)
- `nesemu.py` — self-contained Python 6502+PPU emulator/renderer (the fast verify loop).
- `tools/raw2png.py` — FCEUX raw framebuffer dump -> PNG.  `tools/fbmap.py` — histogram + 8x8 block map.
- `rom/build/probe*.lua/.txt` — FCEUX Lua probes (ppu.readbyte dumps, gdscreenshot). probe18 = fb dump.
- `recovered-chats/` — exported transcripts of the two dead NES sessions (markdown)

## Key technical facts (hard-won, do not re-derive)
- FCEUX default NTSC palette: `emulator/src/palettes/palettes.h`, `pal palette[512]`,
  entries are `P64(x) = ((x<<2)|((x>>4)&3))` triples. First 64 = default NTSC.
  master_index = PPU palette byte & 0x3F. Value 0 = (117,117,117) gray; 13/14/15 = black;
  $06 = (166,0,0) dark red; $0F = black; $16 = (219,40,0) red-orange.
- **NES PALETTE RAM LAYOUT (the #1 confusion source):** 4 BG palettes at $3F00/$3F04/$3F08/$3F0C
  (color0) -> color1 = $3F01/$3F05/$3F09/$3F0D. Sprite palettes at $3F14/$3F18. $3F10-$3F13 and
  $3F1C-$3F1F are mirrors. Attribute bit-pairs select BG palette 0-3. BG fetch (empirically
  confirmed): color = PALRAM[$3F00 + attr*4 + cid]. (FCEUX's SPRITE fetch uses VB=$3F10+atr*4 — don't confuse.)
- ROM header: mapper 0, horizontal mirroring, 2x16K PRG @ $8000, 1x8K CHR.
- PPUMASK (FCEUX ppu.cpp:50-56): bit0=GREYSCALE, bit1=BGLeft8, bit2=SpriteLeft8, bit3=ScreenON(BG),
  bit4=SpriteON, bits5-7=emphasis. title.nes uses $0A (bit1+bit3). bit0=1 greys the whole screen.
  (An old note here wrongly said "bit1=BG display" — it's bit3 = ScreenON.)
- APU frame IRQ is level-triggered; ROM writes $4017=$80 to inhibit it (else IRQ storm hang).
- Old color cycle table started with $0F/$0E/$0D = BLACK (invisible) — fixed table starts $06 etc.

## Palette bug (ROOT CAUSE of the grey title screen — do not re-derive)
- Symptom: nesemu rendered title.nes perfectly, but real FCEUX showed a grey/messed-up screen.
- Cause: nesemu.py render() read BG palettes from `palram[0x10 + p*4 + c]` (= $3F10+) instead of
  `palram[p*4 + c]` (= $3F00+). The ROM's PAL_BASE was tuned to that bug ($11/$15/$19/$1D = $3F11+),
  so the two "agreed". FCEUX uses the real layout, read the font color from $3F01 (never written=$00),
  and showed grey.
- Fix (2026-12-21): ROM PAL_BASE -> $01/$05/$09/$0D; nesemu.py line ~636 -> `palram[p*4+c]`.
- Result: FCEUX + nesemu match exactly — border all 4 edges, centered MEQUANES, black interior;
  0/512 text mismatches; histogram (0,0,0)/(117,117,117)/(166,0,0).
- Lesson: when a simple emulator and an accurate one disagree, suspect the simple one's indexing
  first; verify the palette base against the accurate emulator's source before "fixing" the ROM.

## 8+8 CHR layout (DEEPEST root cause — do not re-derive)
- **NES CHR tiles are 8+8 planar: bytes 0-7 = plane 0 (rows 0-7), bytes 8-15 = plane 1 (rows 0-7).** NOT
  interleaved (2n, 2n+1). Pixel color = (plane1 bit << 1) | plane0 bit.
- Proof: FCEUX old path pputile.inc does `pshift[0] |= C[0]; pshift[1] |= C[8]` with `vadr = (tile<<4) + fine_y`
  (vofs = fv); newppu reads plane 1 at `RefreshAddr | 8`. Two independent accurate implementations agree.
- Consequence: an earlier session "fixed" nesemu.py from 8+8 (hardware-accurate!) to interleaved — that was WRONG
  and masked a real data bug. The original "odd scanlines blank" symptom was the FONT DATA being authored
  interleaved. Reverted nesemu.py to 8+8: `taddr = pat_base + tile*16 + fine_y; p0 = chr[taddr]; p1 = chr[taddr+8]`.
- title.nes.asm font tiles were authored interleaved ([41,00, 63,00, ...]) = garbage on real HW. Rewrote to 8+8
  ([41,63,55,49,41,41,41,00, then 8x $00]). The checker/stripe tile data was always 8+8-correct.
- Verified: title.nes renders legible MEQUANES on BOTH nesemu (0/512) and FCEUX (vision reads it; gray = exactly
  3840 = pure border, zero text garbage). hello.nes + template render correctly on both.

## T-register trap ($2006 clobbers the scroll — do not re-derive)
- $2006 writes set T AND the scroll latches (FCEUX ppu.cpp B2006: `ppur._ht = V & 31`, `ppur._vt |= V>>5`).
- After ANY mid-frame $2006 write (e.g. a palette update in NMI), restore a known-good state or later frames
  render corrupted: **PPUADDR -> $2000 FIRST, THEN two $2005 writes (scroll 0).**
- A bare $2005 pair after a $3Fxx write leaves T in the pattern table ($3F00 & $8C1F = $0C00) -> all-black screen.
- This is why testtpl/hello rendered partial (col 31) or black until fixed. template.nes.asm SetPalCycle +
  hello.nes.asm SetBGPalettes now do the PPUADDR->$2000 + $2005x2 restore. FCEUX catches this; nesemu does NOT
  model T and never will — always FCEUX-verify anything that writes $2006 mid-frame.

## Sprite system (VERIFIED on both emulators 2026-12-21)
- `rom/src/sprite.nes.asm`: 4 sprites (3 solid-color blocks + a triangle) on a blank BG.
  Deterministic (no input) -> pixel-comparable. Builds + renders on nesemu AND FCEUX.
- **nesemu.py now renders sprites** (was BG-only): per-scanline OAM scan (max 8/line),
  8+8 planar fetch, H/V flip, 8x16, BG-priority via a saved BG-cid buffer, sprite palettes.
- **Placement calibration (empirical, FCEUX):** leftmost pixel = OAM_X (offset 0); topmost
  row = OAM_Y + 1.  Sprite 0 (OAM x=40,y=40) occupies screen x=40..47, y=41..48.
- **Sprite palette mapping (empirical, FCEUX ppu.cpp:1595):** base = $3F10 + (attr&3)*4,
  colors 1-3 at base+1..+3.  attr=0 sprites read $3F11/$3F12/$3F13 (NOT $3F15+).  $3F10 =
  color0 = backdrop mirror.  Found via probe21 palette dump: wrote $3F15+ first -> grey sprites.
- **Verified: `python tools/cmpfb.py rom/build/sprite.nes rom/build/fbemu.raw 40` ->
  0 / 61440 pixel diffs (nesemu == FCEUX exactly).**  Title regression still 0/512.
- New tool: `tools/cmpfb.py` — pixel-diffs a nesemu render vs an FCEUX raw dump.

## Controller input (VERIFIED on both emulators 2026-12-21)
- **Protocol (ground truth: NESdev wiki + FCEUX input.cpp `ReadGP` + lua-engine.cpp):** write $1 then
  $0 to $4016 (strobe), then read $4016 eight times. Each read returns ONE button in bit 0, in order
  **A, B, Select, Start, Up, Down, Left, Right**. Reads past the 8th return 1 (official hardware).
  $4017 = player 2 (same protocol).
- **nesemu.py now emulates the controller:** `PPU.joy1/joy2` + `joy_rd` pointers; $4016 write = strobe
  (resets the read sequence), $4016/$4017 read = shift out one button bit. `run(..., buttons=M)`
  holds the P1 state for testing.
- **`rom/src/input.nes.asm`:** first INTERACTIVE rom — reads the D-pad, moves a player sprite.
  Game-loop skeleton: vblank-sync -> ReadPad -> move -> OAM DMA. The shift-in read lands
  bit0=Right bit1=Left bit2=Down bit3=Up (bit4=Start bit5=Select bit6=B bit7=A).
- **Verified (nesemu, `tools/inptest.py`):** idle sprite bbox x=[120..127]; Right x=[147..154]; Left
  x=[93..100]; Up y=[94..101]; Down y=[148..155] — symmetric ~1px/frame, all four directions.
- **Verified (FCEUX, `rom/build/probe_inject.lua` via `joypad.set`):** position read from the ROM's
  OAM buffer ($0200=Y, $0203=X): idle 120,120 -> RIGHT 150,120 -> LEFT 120,120 -> UP 120,90 ->
  DOWN 120,120. Exactly 1px/frame on real-HW emulation. Both emulators agree.
- New tools: `tools/inptest.py` (nesemu bbox check), `rom/build/probe_inject.lua` (FCEUX injection).

## Playable game: CATCH (game.nes) — VERIFIED 2026-12-21
- `rom/src/game.nes.asm`: steer the white player (D-pad LEFT/RIGHT) to catch the red
  falling block. Each catch lights one of 8 olive score pips across the top; a missed
  block (falls past y=232) respawns at a new 8-aligned x AND costs a life. Vblank-synced
  game loop built on input.nes. Deterministic + probe-friendly.
- **v2: lives + game-over.** 3 lives shown as blue blocks bottom-right (attr=1 -> sprite
  palette 1 @ $3F15 — the first non-zero sprite palette used). Miss -> lose a life; at 0
  lives GAME_OVER=*** freezes the screen. Sprites 10-12 = lives; mirrors $0301=LIVES,
  $0302=GAME_OVER (added to the $0300=SCORE mirror).
- State mirrors: $0300=SCORE (written every frame); OAM buffer $0200 (sprite0=player,
  sprite1=block, sprites2-9=pips). Player X=$0203, block Y=$0204, block X=$0207.
- **FCEUX logic (rom/build/probe_game.lua):** idle 205f -> score=1 (block fell from
  y=0, caught at x=120, respawned at x=168); RIGHT 20f -> playerX 120->140; LEFT 40f ->
  140->100; +60f idle -> score stays 1 (no false catch), blockY=120 (still falling).
- **FCEUX v2 (rom/build/probe_game2.lua):** player moved off the block path, then idle ->
  lives 3->2 after one miss, -> 0 with GAME_OVER=*** after three misses; score stayed 0
  (no false catches). Visual (fb_game2.png, vision): 3 BLUE lives bottom-right (confirms
  the attr=1 sprite-palette-1 path), white player bottom-center, red block top. Clean.
- **Restart (v3):** game-over is no longer a dead end — pressing Start `jmp RESET`s for a full
  re-init (which also re-enables pulse 1). FCEUX-verified (probe_restart.lua): after game-over,
  Start -> lives=3 / over=*** / score=0 / playerX=120 and the block falls again.
- **FCEUX visual (fb_game.png, vision):** black BG; white player bottom-center; red block
  upper-right; one olive pip top-left. Clean, no corruption.
- **nesemu:** runs the game cleanly (frame colors black / red (219,40,0) / white, no bad
  opcodes, 40 PNGs). CAUTION: nesemu's CLI "text-region mismatches" line is a TITLE-screen
  diagnostic — ignore it for game.nes / other non-title ROMs.
- 6502 lessons: (a) there is NO `DEC A`/`INC A` (DEC/INC are memory-only) — decrement the
  accumulator with `SEC`+`SBC #1`, or restructure (the game uses pip offset = 4*SCORE+5).
  (b) `Bcc`/`Jcc` are SHORT branches (+/-128 bytes) — a far target gives ca65 "Range error
  (190 not in [-128..127])"; invert to a short branch + absolute `JMP` for far labels.

## Sound (APU) — VERIFIED 2026-12-21
- game.nes has pulse-1 sound effects: catch blip (~660 Hz), miss buzz (~200 Hz), game-over
  tone (~120 Hz). Verified on FCEUX via the `sound.get()` Lua API (reads live APU state, no
  audio capture): catch -> square1 volume=1.0 @ 658 Hz (frame 205); miss -> 1.0 @ 200 Hz
  (frame 437). Probes: probe_sound.lua / probe_sound2.lua. nesemu ignores $4000-$4017 (silent).
- **`$4015` channel enable is mandatory.** Channels default OFF after reset (FCEUX sound.cpp:
  `EnabledChannels=0`); SQReload only loads a length counter `if(EnabledChannels&(1<<x))`. The
  old init wrote `$4015=$00` ("APU off") and never re-enabled -> silence. Fix: `$4015=$01` in
  RESET (also covers the game-over restart, which re-runs RESET).
- Pulse-1 note recipe (FCEUX sound.cpp): `$4000=%1001_1111` (50% duty, bit5=0 length runs,
  bit4=1 constant volume, bits3-0=vol 15); `$4001=$08` (sweep off; bit3 makes CheckFreq pass);
  `$4002`=freq low; `$4003`=(len_idx<<3)|freq_high. lengthcount=lengthtable[(V>>3)&0x1F];
  freq=NTSC_CPU/16/(curfreq+1), curfreq=(freq_high<<8)|freq_low. sound.get() volume>0 needs
  timer 8..0x7FF + CheckFreq + lengthcount>0.

## Smooth scrolling — VERIFIED on FCEUX 2026-12-21
- scroll.nes: horizontal smooth-scroll demo. Vertical-stripe field (solid tiles 1/2 = BG palette
  color 1 red $16 / color 2 blue $11; 8px tiles -> 16px stripe period). NMI writes two $2005
  every frame: X = SCROLL_X (0..255 pixel counter), Y = 0; SCROLL_X++ per frame -> 1 px/frame.
- **Technique (FCEUX-verified): two $2005 writes (X then Y) in the NMI.** The X byte is
  (coarse_x<<3)|fine_x — for a 0..255 pixel scroll counter that equals the counter itself, so
  `lda SCROLL_X / sta $2005 / lda #0 / sta $2005` scrolls 1px/frame. Wraps at 256; the stripe
  pattern tiles seamlessly. Done in vblank (template rule 8).
- Verification (probe_scroll.lua + tools/scrollcheck.py): center pixel color flips in clean
  8-frame runs (6,8,8,8,8,8,2) = 8px stripes at 1px/frame; two frames 10 apart align at
  **shift=10px, 100.0% match** — a single clean peak (coarse-only 8px-jump scroll would peak at
  a multiple of 8), proving true smooth 1px/frame.
- **nesemu now renders scroll too (VERIFIED 2026-12-21):** render() applies the $2005 scroll
  (scroll_x/scroll_y track the two writes; the BG fetch offsets by them, wrapping at the 32-tile
  nametable width = FCEUX's mirrored wrap for a tiling pattern). `tools/nesemu_scrollcheck.py`
  runs nesemu on scroll.nes + shift-matches two frames 10 apart -> **BEST shift = 10 px, 100.0%
  match** (single clean peak) = identical to FCEUX's smooth 1px/frame. scroll=0 reduces to the
  old math, so title/sprite/game/input are unaffected (re-verified, no regressions).

## Runner: DODGE (runner.nes) — BUILT + nesemu-VERIFIED 2026-12-21, FCEUX probe PENDING
- `rom/src/runner.nes.asm` (549 lines) -> `rom/build/runner.nes` (40,976 B, BUILD_OK). Side-scrolling
  dodge game on the verified scroll system: white player pinned at the LEFT edge, red obstacles stream
  in from the right (2px/frame), UP/DOWN dodge, +1 score per obstacle passed, touch = lose a life
  (brief invulnerability), 3 lives -> game over -> Start restarts. Pulse-1 sound ($4015 enabled in RESET).
- Probe-friendly state mirrors written every frame (_commit): **$0300=SCORE $0301=LIVES $0302=GAME_OVER
  $0303=PLAYER_Y $0304=OBS0_X $0305=OBS0_Y**.
- **nesemu-verified (`tools/runnercheck.py`):** zero bad opcodes; player(white) bbox (24,121,31,128);
  3 red obstacles (192px) drifting left (left edge 54->14 over 20 frames); 3 blue lives bottom-right;
  hold UP -> player y 121->84, hold DOWN -> y->158.
- **FCEUX-VERIFIED (2026-12-21, `rom/build/probe_runner.lua`, log `probe_runner.txt`):** baseline
  0/3/0/120; UP 120->96, DOWN 96->133; idle drift + dodge scoring 1->4 over 200f; feedback-steered
  hits: lives 2->1->0 -> GAME_OVER=*** hit sfx confirmed via sound.get() (square1 vol>0 @ 200.1 Hz);
  game-over freeze (mirrors stop updating — _commit is skipped); Start -> fresh 0/3/0/120.
- **Wrap wedge found + fixed during verification (see "Wrap wedge" below):** runner.nes now fills
  BOTH nametables + both attribute tables, and RESET does the rule-9 PPUADDR->$2000 restore before
  the first bare $2005 pair.  FCEUX now renders full-width 50/50 stripes at frames 30/150/270/350
  (past the 256px wrap).  nesemu unchanged (no regressions: 960 tiles striped, 0 bad opcodes).
- **Moving lanes + RNG overhaul (2026-12-22, FCEUX-verified):** obstacles now drift vertically
  ±1px/frame (VY zpage, random direction per respawn via bit 5 of a fresh draw, bounce at 0/248
  with pre-add bounds checks — no unsigned wrap).  Continuous sweep coverage replaces the 8px
  spawn-lane grid as the camp protection.  `probe_runner_speed.lua` lane check relaxed to a
  bounds check accordingly (drift makes Y continuous).
  **Root-caused + fixed a two-part RNG bug (present since session one):**
  1. *Carry leak:* `_next_rand` did `clc; adc RNG; adc #1` — the *5 carry leaked into the +1,
     so the real map was R=5R+1+C1(R), not 5R+1.  From seed $5A that falls into a **3-STATE
     CYCLE** (pre-period 28) — in-game lanes locked to 96/72/184 forever (measured: period-3
     tail in `probe_rng_diversity.txt`).  Fix: `clc` before `adc #1`.
  2. *Low-bit subsystem:* the clean LCG's bits 0-4 (the lane source) form a closed subsystem
     (period 16-32).  Fix: fold the output, `out = R ^ (R>>3)` (bijective, 4 instructions) —
     output inherits the full 256-state period.
  Verified end-to-end: `probe_rng_diversity.lua` logs every respawn (dodge AND hit — X->248
  transition; hits respawn at the player's X, not <10) and the first 20 lanes match the
  Python-simulated clean-LCG+fold sequence **EXACTLY** (216 152 208 240 0 32 120 88 104 200
  32 160 80 208 200 136 56 248 112 144); 30/32 distinct lanes, max repeat 4 (was 14/13).
  This also explains the old 200-frame heartbeat "freeze": quasi-periodic state aliased by
  the sampling interval — per-frame sampling (`probe_runner_diag.lua`) showed zero stalls.
- **Numeric score HUD (2026-12-22, FCEUX-verified via `probe_runner_hud.lua`):** 3-digit
  odometer (sprites 7-9, top-right x=216/224/232 y=8, white), leading-zero blanking (tens
  from 10, hundreds from 100, rolls 999->000).  Digits are an incremental odometer
  (D_ONES/D_TENS/D_HUND carry chain on each dodge) — no per-frame 6502 division; SCORE is
  now 16-bit (mirror $0300 lo + $0307 hi).  CHR tiles 3-12 = '0'-'9' 5x7 glyphs (plane0,
  bits 7-3 = cols 0-4).  Verified by exact pixel-count in the digit band (x 216-239,
  y 9-16) at two score states: CP1 score=2 -> 14px ('2' glyph) OK, CP2 score=26 -> 29px
  ('2'+'6') OK, ASCII band art in the log confirms shapes.  Also fixed a latent artifact:
  unused sprites + hidden lives used to be "tile 0" — but NES sprites have NO transparency
  (a tile-0 sprite draws undefined color-0 pixels; $3F10/$3F14 are never written).  OAM
  shadow now fills with $FF (Y=255 = off-screen) and lives hide via Y=255.
  `tools/runnercheck.py` player bbox now filters x<200 (digits are white too).
- **Difficulty ramp + camp fix (2026-12-21, FCEUX-verified via `probe_runner_speed.lua`):**
  SPEED (new mirror $0306) starts at 2 px/frame, +1 per 5 dodges, cap 5.  Milestones score
  5/10/15 -> SPEED 3/4/5: **all 3 OK**; a greedy survival AI (dodges off the $0200 OAM shadow)
  lived the full 2400 frames to score 88.  Obstacle lanes are now 8px-granular ((R&31)*8,
  lanes 0..248): every Y is within 7px of a lane, which kills the old invincible bottom-camp
  (Y=232 was safe from all 32px-spaced lanes).  Lanes 240/248 sit just off-screen = harmless
  free dodges (dy>=8, never hit).  26 distinct lanes sampled, none off the 8px grid.

## Wrap wedge (FCEUX NROM nametable mirroring — do not re-derive)
- Symptom: a scrolling BG shows a BLACK WEDGE on the right growing as 256-(scroll mod 256) px
  (stripes scroll off the left, nothing wraps in).  Full-height, all rows.  Hit runner.nes AND
  scroll.nes; invisible on nesemu (which wraps correctly).
- Root cause (FCEUX source, unmodified ppu.cpp/fceu.cpp — verified via git):
  1. The BG fetcher wraps past nametable column 31: `increment_hsc()` carries the ht overflow into
     the h (NT-x) bit, so `get_ntread()` reads **$2400+** for the wrapped screen columns.
  2. FCEUX's `NROM::Power()` HARDCODES `vnapage[1] = NTARAM + 0x400` — $2400 gets SEPARATE 1KB
     storage, ignoring the iNES header's horizontal-mirror bit.  (FCEUX's own `setmirror(MI_H)`
     pairs $2000==$2400 correctly — the NROM power-on path just never applies it.)
  3. Our ROMs filled only $2000-$23BF; NT1 stayed zeroed -> the wrapped fetches read tile 0 =
     blank = black wedge.  Boundary math confirmed exactly: 232/111/247/167 px observed vs
     256-(scroll>>3)*8 predicted at frames 30/150/270/350 on two ROMs.
  4. Real HW (horizontal mirror) makes $2400 the SAME RAM as $2000 -> seamless wrap.  So the
     single-NAM design was hardware-correct; FCEUX's NROM path is the outlier.  nesemu wraps like
     real HW — its old "matches FCEUX's mirrored wrap" comment was WRONG.
- **Fix (in runner.nes):** fill BOTH $2000 and $2400 with stripes and clear BOTH attribute tables
  ($23C0 and $27C0, 64 writes each — subroutines `_fill_stripes`/`_clear_attrs`).  On real HW the
  second fill is harmless (same RAM); on FCEUX it supplies the wrap data.  Verified: full-width
  50/50 stripes (olive ~30.5K / black ~30.5K px) at scroll frames 30/150/270/350.
- **Also fixed in runner.nes:** rule-9 restore in RESET — `PPUADDR -> $2000` BEFORE the first bare
  $2005 pair.  The palette writes left T in $3Fxx territory and the bare pair banded the BG
  (right-anchored stripe strip, left black) — nesemu can't catch this (doesn't model T).
- **scroll.nes: FIXED 2026-12-21** (NT1 stripe fill + $27C0 attrs after the NT0 fill; border stays
  NT0-only — it scrolls away with NT0, the wrap region shows plain stripes).  Its old "verification"
  only ran ~48 frames and never crossed the 256px wrap (wrap test at 30/150/270/350 confirmed the
  wedge there before the fix).  **template.nes.asm: carries rule 10** (the dual-NAM requirement +
  pointer to runner.nes's `_fill_stripes`/`_clear_attrs`) — the template's own fill is static and
  gets replaced per game, so the lesson lives in the rules block instead of duplicated code.
- **FCEUX lua gotchas found:** `ppu.readbyterange()` errors/hangs this build; the $2006/$2007 read
  dance via `memory.readbyte/writebyte` returns 0 (untrustworthy); `ppu.readbyte()` (single byte,
  direct VRAM) WORKS — use it for dumps.  Every probe must end `os.exit()` and wrap risky calls in
  `pcall` — an errored script leaves FCEUX running with a GUI and the terminal call hangs to timeout.

## Status log
- [x] 2026-12-20: root-caused chat vanishings (auto-reset; data safe; transcripts exported)
- [x] nesemu.py renders hello.nes correctly (stripes/checker + 16-step palette cycle verified)
- [x] title.nes.asm built + rendered: 0/512 pixel mismatches on "MEQUANES" (nesemu)
- [x] 2026-12-21: root-caused + fixed the grey-screen palette bug; VERIFIED on real fceux64.exe
      (Lua gdscreenshot -> raw2png -> vision + fbmap) AND nesemu — both correct and matching.
- [x] 2026-12-21: toolkit built + verified — tools/mk.py (new/build/check/fceu/all), rom/src/template.nes.asm,
      tools/pxdump.py. Template + hello + title all build and render on nesemu AND FCEUX.
- [x] 2026-12-21: root-caused the DEEPEST bug — NES CHR is 8+8 planar (not interleaved). Reverted nesemu's
      wrong "planar fix", rewrote title's font tiles to 8+8. Title now genuinely renders MEQUANES on FCEUX.
- [x] 2026-12-21: compacted the toolkit + all lessons (8+8 CHR, T-register trap, palette layout, mk.py workflow) into the nes-rom-dev skill.
- [x] 2026-12-21: sprite system built + verified. sprite.nes renders on nesemu AND FCEUX; nesemu
      gained sprite rendering; calibrated placement (left=OAM_X, top=OAM_Y+1) + sprite palette
      ($3F10+attr*4).  nesemu == FCEUX: 0/61440 pixel diffs (tools/cmpfb.py).
- [x] 2026-12-21: controller input built + verified on BOTH emulators. input.nes (movable sprite +
      game loop); nesemu $4016/$4017 support; FCEUX joypad.set injection probe. All four D-pad
      directions move the sprite ~1px/frame on nesemu (inptest.py) AND FCEUX (probe_inject.lua).
- [x] 2026-12-21: first PLAYABLE game — game.nes "Catch" (move + catch + score pips +
      respawn). FCEUX-verified (probe_game.lua logic + fb_game.png visual) + nesemu renders it.
      6502 lesson: no DEC A (use SEC/SBC #1).
- [x] 2026-12-21: CATCH v2 — lives (3, blue, attr=1) + game-over (freeze after 3 misses).
      FCEUX-verified (probe_game2.lua) + vision (3 blue lives bottom-right). 6502 lesson:
      Bcc/Jcc are short branches (+/-128) — far labels need an inverted branch + JMP.
- [x] 2026-12-21: APU sound — catch/miss/game-over blips (pulse 1). Verified via FCEUX
      sound.get(): catch 658 Hz + miss 200 Hz, volume 1.0. Lesson: $4015 channel-enable is
      mandatory (channels default OFF; the init had $4015=$00). See "Sound (APU)" section.
- [x] 2026-12-21: CATCH v3 — restart-on-Start after game-over (jmp RESET). FCEUX-verified
      (probe_restart.lua): game-over -> Start -> lives=3/over=***, block falling again.
- [x] 2026-12-21: smooth scrolling — scroll.nes via two $2005 writes (X=pixel counter, Y=0) in
      NMI. FCEUX-verified: probe_scroll.lua center-pixel 8-frame runs + scrollcheck.py frames
      10 apart = 10px shift @ 100% match (smooth 1px/frame).
- [x] 2026-12-21: nesemu scroll rendering — render() applies the $2005 scroll (scroll_x/y offset
      the BG fetch, wrap at 32 tiles). tools/nesemu_scrollcheck.py: frames 10 apart = 10px shift
      @ 100% match = matches FCEUX. No regressions (title/sprite/game/input re-verified).
- [x] 2026-12-21: runner.nes "DODGE" written + BUILD_OK + nesemu-verified (tools/runnercheck.py:
      render, UP/DOWN input, obstacle drift, zero bad opcodes). FCEUX gameplay probe PENDING
      (probe_runner.lua never landed — chat auto-reset mid-write; see "Runner: DODGE").
- [x] 2026-12-21: 3rd chat vanishing root-caused (409,600 hard cap; transcript exported to
      recovered-chats/; PROGRESS.md + skill updated so the loss costs nothing).
- [x] 2026-12-21: runner.nes "DODGE" FCEUX-VERIFIED (probe_runner.lua): movement, drift, dodge
      scoring, collision -> lives -> game-over, hit sfx 200 Hz (sound.get()), freeze, Start-restart.
- [x] 2026-12-21: root-caused + fixed the BG "wrap wedge" (FCEUX NROM maps $2400 to separate
      storage): dual nametable + attr fill, rule-9 RESET restore.  Full-width stripes past the
      256px wrap (frames 30/150/270/350).  scroll.nes had the same latent wedge — now fixed too;
      template.nes.asm carries rule 10 so future scaffolds inherit the lesson.
- [x] 2026-12-21: DODGE expansion: difficulty ramp (SPEED $0306, 2->5, +1/5 dodges — milestones
      3/3 OK over 2400 frames, score 88) + 8px lane granularity (camp exploit dead).
- [x] 2026-12-22: numeric score HUD (3-digit odometer, pixel-count verified) + sprite-hide
      artifact fix (Y=255 instead of tile 0) + 16-bit SCORE ($0307 hi mirror).  Full gameplay
      probe re-run green on the final binary (hits/lives/game-over/sound/restart).
- [x] 2026-12-22: moving lanes (vertical drift ±1) + RNG overhaul: fixed the carry-leak bug
      (3-state cycle!) and the low-bit subsystem (output fold).  Sequence EXACT-match vs sim,
      30/32 lanes.  `probe_runner_diag.lua` (per-frame sampler) + `probe_rng_diversity.lua`
      added to the toolkit.

## Title screen (DELIVERED + FCEUX-VERIFIED 2026-12-21)
- `rom/src/title.nes.asm` -> `rom/build/title.nes` (40,976 bytes).
  Build (from repo root, git-bash): `./toolchain/bin-msvc/ca65.exe rom/src/title.nes.asm -o rom/build/title.o && ./toolchain/bin-msvc/ld65.exe rom/build/title.o -C rom/src/nes.cfg -o rom/build/title.nes`
  (`cmd //c rom\build_title.bat` fails under MSYS quoting — call the tools directly.)
- Screen: black backdrop, checker border (dark red $06 + gray), "MEQUANES" centered row 14 cols 12-19,
  tiles $04-$0A = M,E,Q,U,A,N,S (plane0 only -> cid 1). PAL_BASE=$01/$05/$09/$0D.
- Verify (nesemu): `python nesemu.py rom/build/title.nes 40 rom/build/ts_fix` (prints 0/512 text check).
  Verify (FCEUX): probe18.lua -> fbemu.raw -> `python tools/raw2png.py` + `python tools/fbmap.py`.

## Bugs fixed (do not re-derive)
1. ROM: nametable fill loop was `ldx #30` + `inx/cpx #30` -> X wraps = 256 rows, sweeping 8192
   bytes from $2000 through $3FFF and zeroing ALL palette RAM. Fix: `ldx #$00` (30 rows / 960 writes).
2. EMULATOR + ROM (deepest layer): nesemu.py's ORIGINAL 8+8 CHR fetch was hardware-accurate; a later session
   "fixed" it to interleaved (`taddr+fine_y*2`, `+1`), which was WRONG and masked the fact that title.nes's
   font tiles were authored interleaved (garbage on real HW). Reverted nesemu.py to 8+8 AND rewrote the font
   tiles to 8+8. See the "8+8 CHR layout" section above.
3. EMULATOR + ROM: palette base offset bug (see "Palette bug" above) — the grey title screen.
4. EMULATOR-FACING (FCEUX NROM): single-nametable fill + horizontal scroll -> black wedge on the
   right (wrap fetches read FCEUX's separate zeroed NT1).  Fix: fill both nametables + both attr
   tables.  See "Wrap wedge".  Plus the rule-9 T-latch restore in RESET (banded BG pre-fix).

## Platformer "MEQUANES: TO THE TOP" (DELIVERED + VERIFIED 2026-12-22)
- **STAGE interlude (2026-12-22, later):** level transitions are no longer instant —
  flag (non-final) -> "STAGE N" card (state ST_CLEAR=4, CLEAR_TICKS=90f countdown,
  START skips) -> _load_level -> PLAY.  All glyphs pre-existed (S,T,A,G,E + digit
  tiles); draw_stage mirrors draw_win (both NTs + attrs, rule 10).  to_clear =
  to_win pattern (rendering off -> _hide_field -> draw -> scroll restore -> on ->
  SfxBlip).  Verified: nesemu sim 21/21 + win0 3/3 + speedrun WIN@417 (START-skip),
  auto-advance 91f -> PLAY (LEVEL_NUM 1->2 via ZP read), FCEUX "STAGE 2" card
  (119 sand px at x98-149 y104-110) + WIN-screen regression (103+202 px).  Note:
  score-digit sprites (slots 14-16) are NOT covered by _hide_field — they show on
  end/interlude cards by design (final/current score visible).  probe_win0.lua
  updated to START-skip interludes (release START at WIN or _end_tick bounces to
  title).
- **LEVEL 3 + table-alignment fix (2026-12-22, later):** level 3 "island
  staircase" (rightward climb, 8px gaps between platforms, P1 almost above the
  spawn — opens with an immediate hop; generator gap check generalized to
  0..8px).  **Bug found + fixed:** `_load_level_ptrs` indexes ENEMY_TBL with a
  ×4 stride but the generator emitted 3-byte entries — level ≥1 enemy bounds
  read misaligned bytes (latent: routes never touched the enemy).  Entries are
  now 4 bytes (lo, hi, spawn, pad).  Harness lesson: **up-jumps (32px rise)
  land after ~12-13 air frames → ~+25px drift, NOT the +34px flat-jump arc** —
  level 3's first-pass windows used +34 and the P1→P2 hop fell short into the
  ground/enemy; retuned windows (jump+25 ∈ target span) → 3-level speedrun
  WIN@412 (score 9, lives 3, zero deaths).  Verified: sim 21/21, stomp 5/5,
  win0 3/3 (3 instant level-wins → WIN@22f), FCEUX level 2+3 shots pixel-exact
  (L3 island gaps visible: x56→65→113→161→209), enemies on right ground.
- **MULTI-LEVEL upgrade (2026-12-22, same day):** level 1 staircase -> flag -> instant
  level 2 (zigzag, climb up-LEFT) -> flag -> YOU WIN.  SCORE/LIVES carry; coins/flag/enemy
  are per-level via generated tables (FLAG_TBL/COIN_TBL/ENEMY_TBL + LEVELS ptrs, LEVEL_NUM
  ZP, mirror $0310).  `_load_level`: rendering OFF -> ptrs -> ROWPTR -> redraw -> entity
  reset -> coin/flag OAM refresh (player/enemy OAM handled by _commit).  Per-level enemy
  patrol keeps routes clean (L2 enemy patrols RIGHT ground — a jump-over on the left would
  land the player in the pit).  Harness: drift direction held per jump + window steering.
  Verified: nesemu sim 21/21, stomp 5/5, win0 3/3, **speedrun WIN@289 both levels**;
  FCEUX: title 172px, GAME OVER 164+202px exact, level 2 zigzag rows pixel-exact,
  sfx 658/989/525 Hz (blip/coin/jump) via sound.get().
- `rom/src/platform.nes.asm` -> `rom/build/platform.nes` (40,976 bytes; 32K PRG + 8K CHR).
  Build: `./toolchain/bin-msvc/ca65.exe rom/src/platform.nes.asm -o rom/build/platform.o -l rom/build/platform.lst && ./toolchain/bin-msvc/ld65.exe rom/build/platform.o -C rom/src/nes_big.cfg -o rom/build/platform.nes`
  (`nes_big.cfg` = nes.cfg with ZEROPAGE $00FE — the game needs ~95 ZP bytes incl. the 64-byte ROWPTR table.)
  Variants via sed constant substitution: `platform_stomp.nes` (P_X0=56/P_Y0=200/E_X0=56) and
  `platform_win0.nes` (FLAG_X0=8/FLAG_Y0=208) — same code, one behavior isolated each.
- Game: template v2 (NMI-single-writer PPU, GATE, NMI input) + runner title/state-machine/odometer/APU.
  TITLE (checker border, MEQUANES / TO THE TOP / PRESS START) -> START -> PLAY: walk ±2px/f, jump
  VY=-8 gravity +1 (36px apex), 8 coins (+1), stompable patrol enemy (+5), 3 lives, pit death,
  5-platform staircase (32px rises, verified reachable), flag goal -> YOU WIN. States 0/1/2/3,
  mirrors $0300-$030F. Level data script-generated + validated (`tools/gen_plat_level.py --validate`).
- Level geometry (LEVEL_DATA @ CPU $8A36, 30 rows x 32): ground r28-29 (pit c14-16),
  P1 r24 c6-10, P2 r20 c11-15, P3 r16 c16-20, P4 r12 c21-25, P5 r8 c26-30; flag rect (224,48)-(231,63).
- Verification — nesemu (`tools/plat_sim.py`, modes: texpx/title/sim/stomp/win0/speedrun/trace/dump/
  watch/playtrace/caper): title text pixel-exact (MEQUANES=172, TO THE TOP=136, PRESS START=202);
  sim 21/21 (boot, walk, coin, jump arc, enemy hit, respawn, pit death, game over, replay, idle,
  bad opcodes); stomp 4/4; win0 2/2; **speedrun: full playthrough ground->P1->P2->P3->P4->P5->flag
  = WIN at step 116, lives=3, 6/8 coins**. FCEUX (`probe_platform.lua` + `probe_win0.lua`): title
  text band = 172 non-sky px EXACT match; gameplay walk/coin/jump-onto-P1 (py=176); WIN screen renders.
- Bugs found + fixed this session (all root-caused, none assumed):
  1. `_solid` restored X (ldx TMP2) AFTER `cmp #0` — every register op sets Z/N, so callers'
     branches saw Z=0: phantom ground (float at P_Y=200), no wall snaps, no pit death. Fix: restore
     X BEFORE the cmp. 4 inverted collision branches (`_coly_c1/c2` bne->beq, `_colx_right/left`
     beq->bne) + flag-dy check (won when NOT at flag) fixed behind it.
  2. MAIN dispatched on FRAME not GAME_STATE (A clobbered by mirror store) -> title/RESET cycle.
  3. `_coly_land` stored P_GR=0 (killed jumps); gravity clamp compared signed VY unsigned (bmi guard).
  4. **NT0-only screens: FCEUX displays the $2400 side — title/over/win rendered blank sky there
     while nesemu looked perfect.** Fix: draw_title/draw_over/draw_win fill both nametables + both
     attr tables (`_border_nt1` mirror). Rule 10 extended in the skill.
  5. Harness traps (ROM was correct): stomp spawn landed ON P1 (never touched enemy); speedrun
     jump windows sat UNDER P1 -> legitimate head bonks (pc=$83CA = `_coly_bonk`); stale LEVEL_DATA
     base ($8A33 vs $8A36 — RODATA shifted +3 when the flag-fix `jmp` grew CODE) misread geometry.
- State mirrors for probes: $0300 score-lo, $0301 lives, $0302 game-over, $0303 P_Y, $0304 P_X,
  $0305 E_X, $0306 E_AL, $0307 score-hi, $0308 GAME_STATE (written LATE), $030E P_VY, $030F P_GR.
  ZP: FRAME=$02 GATE=$03 PPUMASK_M=$04 PAD_STATE=$05 PAD_EDGE=$06 SCROLL_X=$07 SCROLL_Y=$08
  GAME_STATE=$09 ... P_X=$0E P_Y=$0F P_VY=$10 P_GR=$11 E_X=$12 E_VX=$13 E_AL=$14 SCORE=$15/$16
  LIVES=$1A GAME_OVER=$1B INVULN=$1C CMASK=$1D LPTR=$21/$22 ROWPTR=$23-$62 (32 rows x 2).

## Next
1. runner.nes "DODGE" is DONE (nesemu + FCEUX verified; wrap wedge fixed; difficulty ramp +
   camp fix + numeric score HUD + moving lanes + healthy RNG in).
   **2027-01-01: regression parity** — added `tools/test_runner.py` (41 checks: boot/title, ZP
   init-map proof vs the $0300-$030B mirrors, UP/DOWN movement + clamps, obstacle streaming, dodge
   scoring, speed ramp, hit→life loss, invuln grace, game-over, win@100, end→title reset, no bad
   opcodes) + `tools/sweep_runner.py` (runnercheck pixel/render + test_runner = **2 units**); fixed
   `runnercheck.py` (was screenshotting TITLE — now holds START to reach PLAY) and made it verdict-based.
2. platform.nes "TO THE TOP" is DONE (nesemu 21/21 + speedrun WIN + FCEUX title/game/win verified).
   **2027-01-01: regression parity** — added `tools/test_platform.py` (46 checks: boot/title, ZP
   init-map proof, movement, jump arc, coin, enemy hit, stomp, pit death, game-over, flag→STAGE→
   next level, WIN→title reset, no bad opcodes) + `tools/sweep_platform.py` (runs plat_sim 21/21 +
   test_platform 46/46 = **67 checks**); run after ANY platform change.
3. defender.nes "DEFENDER" is DONE through v11 (nesemu + FCEUX verified): title -> D-pad ship +
   A-fire -> two oscillating invaders -> carry-based collision -> death explosions -> wave
   progression -> bombs/lives/score/difficulty -> hit-polish blink -> GAME OVER card -> restart ->
   APU sound (v10) -> enemy-1 dive attack (v11: DiveTick state machine — periodically swoops to
   y~88 then returns; the suite caught a dec/cmp stale-A bug in the return path).
   Posterity defender_v1..v11. **Regression suite: `tools/sweep_defender.py` (7 nesemu tests —
   title/ship/enemies/waves/bombs/gameover/dive); run after ANY defender change** (parity with EVE's
   sweep_eve.py). Forced-kill technique (plant the bullet on the invader's row for one frame) +
   BLINK=255 ship-protection for long runs are documented in the nes-rom-dev skill.
4. Toolbelt complete (nesdiag/cpu6502/iotrace/ramtools/hexview/webui + inesinfo/chrdump/memscan);
   README.md is the "school" doc and now carries the DEFENDER case study (four complete games).
   NOTE: this file's detailed session log below predates defender — the git history + the
   nes-rom-dev skill are the authoritative living record for v1..v11.
5. breakout.nes "BREAKOUT" (brick breaker) — NEW GAME, the fifth + a brand-new genre, IN
   PROGRESS (scaffolded from template v2): v1 = controllable paddle (D-pad, clamped 0..248),
   v2 = ball (diagonal 1px/frame, bounces off all 4 walls — the Defender oscillation pattern),
   v3 = paddle/ball collision (a descending ball overlapping the paddle bounces back up; a miss
   fell through to the bottom-wall safety net — v5 turned the bottom into a real miss), v4 = BRICK
   WALL + score. Wall = rows 3-6 x cols
   4-27 (96 bricks) drawn as BG tile 4; collision uses a RAM array at $0300 as the source of
   truth (NOT the nametable — reading it mid-frame would fight the T latch, rule 9). The main
   loop flips the array byte + queues a blank; the NMI performs the $2006/$2007 write during
   vblank and increments SCORE. Brick tile 4 is a 6x6 color-3 block with a 1px transparent border
   so adjacent bricks read as separate (a solid 8x8 fused into one bar — caught by FCEUX vision).
   v5 = LIVES + game-over: the bottom wall is no longer a bounce — a descending ball that reaches
   the floor (BALL_Y >= 231) without the paddle catching it is a MISS, LIVES (ZP $17, starts at 3)
   decrements and the ball respawns upper-center; at 0 lives GAME_OVER (ZP $18) latches and the
   MAIN loop freezes all game logic. A paddle catch never costs a life.
   v6 = WIN-state: SCORE counts broken bricks; when the 96th (last) brick falls SCORE hits 96
   and WIN (ZP $19) latches, freezing the MAIN loop — the game is won. Below the threshold,
   breaking bricks never wins.
   v7 = SCORE HUD: a 5x7 digit font (CHR tiles 5-14, '0'..'9', color index 3) is drawn by
   RenderScore into nametable row 1 (cells $202F/$2030) as two digits. SCORE changes set
   HUD_DIRTY; the NMI re-draws the digits during vblank, so the $2006/$2007 writes never fight
   the T latch (rule 9) — the same vblank-safe pattern as brick blanking. Verified on FCEUX
   vision ("00" at top center) + a nametable read-back test.
   Fixed two scaffold bugs the first sprite work exposed: PPUMASK left sprites OFF, and the
   unused-OAM $00-fill would draw tile-0 sprites at the top-left (now $FF/Y=255).
   **Regression suite: `tools/sweep_breakout.py` (7 nesemu tests — paddle/ball/paddlebounce/
   bricks/lives/win/hud); run after ANY breakout change.** Posterity breakout_v2..v7.
Next candidates: all five genres are built AND at regression parity (EVE/Defender/Breakout/
TO THE TOP/DODGE each have a sweep). From here: a third Defender invader, a sixth genre
(`python tools/mk.py new <name>` scaffolds one; template carries rule 10), or deepening an
existing game. No parity gaps remain.