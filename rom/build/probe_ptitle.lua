-- probe_ptitle.lua: render 30 frames (boot title), dump fb_ptitle.raw
local OUT = "C:/Users/shrap/mequanes/rom/build/"
for i = 1, 30 do emu.frameadvance() end
local f = io.open(OUT .. "fb_ptitle.raw", "wb")
if f then f:write(gui.gdscreenshot(true)) f:close() end
os.exit()