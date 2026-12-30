-- probe_runner_shot.lua — screenshots at two scroll positions (no VRAM access,
-- so nothing perturbs the render state). Used to verify the rule-9 T-latch fix.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_runner_shot.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function shot(path)
  local f = io.open(path, "wb")
  if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped " .. path) end
end
for i = 1, 30 do emu.frameadvance() end
note("=== 30 frames ===")
shot(OUT .. "fb_fix_a.raw")
for i = 1, 120 do emu.frameadvance() end
note("=== 150 frames ===")
shot(OUT .. "fb_fix_b.raw")
note("DONE")
log:close()
os.exit()