-- probe_scroll.lua: verify scroll.nes scrolls on FCEUX.
-- Samples a CENTER pixel's 4 bytes every frame.  With 8px stripes scrolling,
-- the color under it must change periodically (short runs).  A frozen BG would
-- give ONE long run.  Also saves two frames 10 frames apart for a visual check.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_scroll.txt", "w")

for i = 1, 30 do emu.frameadvance() end   -- settle past init

local s0 = gui.gdscreenshot(true)
log:write("gdscreenshot bytes: " .. #s0 .. " (expect 245771)\n")

local X, Y = 128, 120
local prev, runlen = nil, 0
local runs = {}
for i = 1, 48 do
  emu.frameadvance()
  local s = gui.gdscreenshot(true)
  local base = 11 + (Y * 256 + X) * 4
  local px = s:sub(base + 1, base + 4)
  if px ~= prev then
    if prev ~= nil then runs[#runs + 1] = runlen end
    prev = px
    runlen = 1
  else
    runlen = runlen + 1
  end
end
runs[#runs + 1] = runlen

log:write("center pixel (" .. X .. "," .. Y .. ") color-run lengths over 48 frames:\n")
for i, r in ipairs(runs) do log:write("  run " .. i .. ": " .. r .. "\n") end

-- two frames 10 frames apart (10px shift; not a multiple of the 16px period)
for i = 1, 10 do emu.frameadvance() end
local f1 = io.open(OUT .. "fb_scroll_a.raw", "wb"); if f1 then f1:write(gui.gdscreenshot(true)) f1:close() end
for i = 1, 10 do emu.frameadvance() end
local f2 = io.open(OUT .. "fb_scroll_b.raw", "wb"); if f2 then f2:write(gui.gdscreenshot(true)) f2:close() end

log:close()
os.exit()