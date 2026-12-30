-- probe_wrap.lua — does the stripe field survive past the 256px scroll wrap?
-- Screenshots at 30/150/270/350 frames on scroll.nes (and runner via argv ROM).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local tag = "run"
local log = io.open(OUT .. "probe_wrap_" .. tag .. ".txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function shot(name)
  local f = io.open(OUT .. name, "wb")
  if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped " .. name) end
end
for i = 1, 30 do emu.frameadvance() end shot("fb_wrap_" .. tag .. "_030.raw")
for i = 1, 120 do emu.frameadvance() end shot("fb_wrap_" .. tag .. "_150.raw")
for i = 1, 120 do emu.frameadvance() end shot("fb_wrap_" .. tag .. "_270.raw")
for i = 1, 80 do emu.frameadvance() end shot("fb_wrap_" .. tag .. "_350.raw")
note("DONE")
log:close()
os.exit()
