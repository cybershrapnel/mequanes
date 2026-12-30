-- mequanes end-to-end ROM verification script (staged logging)
-- Invocation (NOTE: the ROM must be the LAST argument -- FCEUX's arg parser
-- only treats a trailing positional arg as the ROM filename; options first):
--   fceux64.exe -lua C:\Users\shrap\mequanes\rom\build\verify.lua C:\Users\shrap\mequanes\rom\build\hello.nes
--
-- NOTE: emu.frameadvance() yields the Lua coroutine. Lua 5.1 cannot yield
-- across a C-call boundary, so it must NEVER be called inside pcall().
-- All frame advancement happens at the top level; pcall only wraps checks.
--
-- Checks:
--   1. nmi_counter: ZP FRAME advancing          -> ROM boots, interrupts run
--   2. nmi_enable:  PPUCTRL bit 7               -> ROM configured the PPU
--   3. bg_render:   PPUMASK bit 3               -> background rendering on
--   4. multi_color: framebuffer has >= 3 distinct colors -> nametable and
--      palette were ACTUALLY written (a single flat color = broken PPU
--      addressing, e.g. address low byte sent to $2007 instead of $2006)
--   5. cycle_visible: framebuffer changes after 32 more frames -> the
--      palette color cycle is really running
--
-- NOTE: the old "pal1" check read CPU address $3F01, which lies in the
-- $2000-$3FFF PPU-register mirror region -- it returned PPUMASK, not
-- palette RAM (palette RAM is not CPU-readable). Checks 4-5 below read the
-- rendered framebuffer instead, via gui.gdscreenshot().

local LOGPATH = "C:/Users/shrap/mequanes/rom/build/verify.txt"
local log = io.open(LOGPATH, "w")

local function note(s)
  if log then log:write(s .. "\n"); log:flush() end
end

note("script: start")

-- Phase 1: run the demo for 120 frames (~2 s of emulation). NMI init, OAM
-- DMA, nametable fill, palette upload and the first palette step complete.
for i = 1, 120 do
  emu.frameadvance()
end
note("script: 120 frames advanced")

local W, H = 256, 240
local flags = {}
local gridA

-- Sample the front framebuffer on a 4-px grid (64x60 = 3840 samples).
-- gui.gdscreenshot(false) returns a gd-v1 string: 11-byte header, then
-- 256*240 pixels of [alpha, R, G, B] (see lua-engine.cpp gui_gdscreenshot).
local function sample(tag)
  local s = gui.gdscreenshot(false)
  local grid, colors, n = {}, {}, 0
  local idx = 0
  for y = 0, H - 1, 4 do
    for x = 0, W - 1, 4 do
      local p = 12 + (y * W + x) * 4  -- Lua strings are 1-indexed; 11-byte
      -- GD header, then [A,R,G,B]: skip A at p, read R,G,B at p+1..p+3
      local r, g, b = string.byte(s, p + 1), string.byte(s, p + 2), string.byte(s, p + 3)
      idx = idx + 1
      grid[idx] = r * 65536 + g * 256 + b
      if not colors[grid[idx]] then
        colors[grid[idx]] = true
        n = n + 1
      end
    end
  end
  note(string.format("pixels %s: %d distinct colors", tag, n))
  local shown = 0
  for k in pairs(colors) do
    if shown < 8 then
      note(string.format("  color%s: (%d,%d,%d)", tag,
        math.floor(k / 65536), math.floor(k / 256) % 256, k % 256))
      shown = shown + 1
    end
  end
  return grid, n
end

-- Phase 1 checks (none of these calls yield, so pcall is safe here).
local okA, errA = pcall(function()
  local frame = memory.readbyte(0x0002)  -- ZP: FRAME (incremented by NMI handler)
  local ctrl  = memory.readbyte(0x2000)  -- PPUCTRL
  local mask  = memory.readbyte(0x2001)  -- PPUMASK

  note(string.format("state: frame=%d ppuctrl=$%02X ppumask=$%02X",
                     frame, ctrl, mask))

  flags.nmi_counter = frame > 60       -- NMI handler has been running
  flags.nmi_enable  = ctrl >= 128      -- bit 7: NMI enabled on vblank
  flags.bg_render   = (mask % 4) >= 2  -- bit 1: background display enabled

  local grid, n = sample("A")
  gridA = grid
  flags.multi_color = n >= 3  -- black backdrop + cycling color 1 + gray color 2
end)

if not okA then note("ERROR phase A: " .. tostring(errA)) end

-- Phase 2: 32 more frames. The demo rewrites $3F01-$3F03 whenever
-- FRAME & 31 == 0, so exactly one more palette step lands in this window
-- and the rendered frame MUST change if the color cycle is running.
for i = 1, 32 do
  emu.frameadvance()
end
note("script: 152 frames advanced")

local okB, errB = pcall(function()
  local gridB, nB = sample("B")
  if not gridA then error("phase A produced no grid") end
  local diff = 0
  for i = 1, #gridA do
    if gridA[i] ~= gridB[i] then diff = diff + 1 end
  end
  note(string.format("pixels B: %d distinct colors; A-vs-B changed samples: %d/%d",
                     nB, diff, #gridA))
  flags.cycle_visible = diff > 100
end)

if not okB then note("ERROR phase B: " .. tostring(errB)) end

note(string.format(
  "checks: nmi_counter=%s nmi_enable=%s bg_render=%s multi_color=%s cycle_visible=%s",
  tostring(flags.nmi_counter), tostring(flags.nmi_enable),
  tostring(flags.bg_render), tostring(flags.multi_color),
  tostring(flags.cycle_visible)))

local all = flags.nmi_counter and flags.nmi_enable and flags.bg_render
      and flags.multi_color and flags.cycle_visible
note("VERDICT=" .. ((okA and okB and all) and "PASS" or "FAIL"))
note("script: done")
if log then log:close() end