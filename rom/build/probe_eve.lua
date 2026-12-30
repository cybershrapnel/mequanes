-- probe_eve.lua: render the eve scaffold (Eve idle sprite at screen center).
-- Dumps the framebuffer so we can count her pixels (expect 208 non-transparent)
-- and check her palette renders as distinct colors against the black backdrop.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_eve.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local f = 0
for i = 1, 40 do emu.frameadvance() f = f + 1 end
note(string.format("rendered %d frames", f))
local ok, err = pcall(function()
  local file = io.open(OUT .. "fb_eve.raw", "wb")
  if file then file:write(gui.gdscreenshot(true)) file:close() end
end)
note("dump: " .. (ok and "ok" or tostring(err)))
log:close()
os.exit()