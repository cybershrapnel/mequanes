-- probe_bs_boot.lua — does BombSweeper run on FCEUX? Boot, sample, screenshot.
local OUT = "C:/Users/shrap/mequanes/re/"
local log = io.open(OUT .. "probe_bs_boot.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end

note("loaded, rom starting")
for i = 1, 180 do
  emu.frameadvance()
end
note("180 frames advanced")

local ok, err = pcall(function()
  local file = io.open(OUT .. "fb_bs_f180.raw", "wb")
  if file then file:write(gui.gdscreenshot(true)) file:close() note("dumped fb_bs_f180.raw") end
end)
if not ok then note("dump failed: " .. tostring(err)) end

-- press Start a few times (menus often need it), then dump again
for i = 1, 30 do
  joypad.set(1, {start=true})
  emu.frameadvance()
end
joypad.set(1, {})
for i = 1, 60 do emu.frameadvance() end
ok, err = pcall(function()
  local file = io.open(OUT .. "fb_bs_f270.raw", "wb")
  if file then file:write(gui.gdscreenshot(true)) file:close() note("dumped fb_bs_f270.raw") end
end)
if not ok then note("dump failed: " .. tostring(err)) end
note("DONE BS BOOT")
log:close()
os.exit()