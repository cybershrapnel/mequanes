# Sprite & character art workflow (NES, 8x8 planar tiles)

Complements the SKILL.md rules it builds on: tiles are 8+8 planar, expected pixel totals are computed never hand-counted, sprite palette base = $3F10+(attr&3)*4 (colors 1-3 at +1..+3), sprite top renders at OAM_Y+1, sprites hide via Y=255 not tile 0.

## ASCII-art -> CHR pipeline (makes first-try verification exact)
- Author character art as ASCII: one string per screen row, fixed width, one letter per pixel.
- Letter map: '.' = transparent; each other letter -> (sprite palette 0/1, color index 1-3). e.g. `tools/eve_art.py`: R/S/W = pal0 red/skin/white; B/P/G = pal1 blue/purple/green.
- The committed tool (start from `tools/eve_art.py`) must:
  1. assert width/height are multiples of 8;
  2. split into 8x8 tiles and assign each tile-row its palette (head=attr0, body=attr1, ...);
  3. emit `.byte` lines: plane0 rows 0-7 then plane1 rows 0-7 (bit per column, MSB first; color index bit0 -> plane0, bit1 -> plane1);
  4. **check per-tile palette clashes** — a letter belonging to the other palette in that tile row is an error. This catches costume-design mistakes before encoding, not after;
  5. print expected non-transparent pixel counts per color + total — those are the verification targets.
- Paste emitted bytes into CHRDATA after existing tiles; tile index = byte offset / 16 (template: tile 0 blank, tile 1 checker -> first art tile is 2).

## Palette-allocation constraint (plan the outfit around it)
- Each 8x8 tile carries ONE OAM attr byte -> ONE palette; a tile row cannot mix pal0 and pal1 colors.
- When an outfit needs 3+ colors in one 8px band (e.g. red leggings + blue skirt + green boots on one leg row), choose: simplify the band to one palette (silhouette reads first, color fidelity second), grow the sprite (32px = 4 tile rows gives a row per palette), or test attr bit1 as a third palette base ($3F19-1B; nesemu indexes (attr&3) but FCEUX support for bit1 is untested).

## Palette indices: look up, never guess
- `from nesemu import load_palette; load_palette()[idx]` -> (r,g,b) for all 64. Indices do not match their names: $24 renders hot pink (247,121,255), warm peach skin = $36 (255,190,178), pale = $37 (255,219,170).
- One guessed index costs a rebuild + full FCEUX re-verify cycle.

## Showing sprites from the v2 template
- Template PPUMASK_M = %00001010 = **sprites OFF**; set bit4 -> %00011010 (BG + sprites).
- Write sprite palettes in RESET init (rendering off, so no T-latch hazard): $3F11-13 for attr0 sprites, $3F15-17 for attr1, via PPUADDR/PPUDATA; later nametable code re-points PPUADDR anyway.
- OAM shadow slot i = $0200+4i: +0=Y +1=tile +2=attr +3=X. The NMI DMAs the shadow every frame and the template MAIN never touches OAM, so init-time writes persist. A multi-tile character = one slot per 8x8 tile (16x24 = 6 slots); tile-row r / col c sits at Y+8r / X+8c.
- OAM attr: bit0 = sprite palette (0/1); keep bit5 = 0 so the sprite draws in front of the BG.

## Verification recipe (pixel census, not eyeballing)
- FCEUX probe: advance ~40 frames (sprites appear after the first NMI), dump `gui.gdscreenshot(true)` (11-byte header + 256x240x4 ARGB) to fb_*.raw.
- Python: skip the 11-byte header; count non-black pixels in the sprite's region — pick a region where the BG is plain (template clears the center to blank/black; checker border is edges only). Compare total + per-color census + bounding box against the art tool's expected counts. Exact match = done; a mismatch means decode which tile/attr/palette is wrong from the census deltas.
- For user-visible proof: crop the bbox with margin, upscale 8x NEAREST (PIL), save PNG, attach it.