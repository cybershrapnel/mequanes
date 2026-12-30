-- probe22.lua: capture the RAW emulator framebuffer at frame 10 and frame 60.
-- Decisive test: is the render correct BEFORE the frame-32 palette cycle
-- (testtpl NMI / hello MAIN write $3F01 via $2006/$2007) and corrupted after?
local OUT = "C:/Users/shrap/mequanes/rom/build/"

for i = 1, 10 do emu.frameadvance() end
local s = gui.gdscreenshot(true)
local f = io.open(OUT .. "fb10emu.raw", "wb")
if f then f:write(s) f:close() end

for i = 11, 60 do emu.frameadvance() end
s = gui.gdscreenshot(true)
f = io.open(OUT .. "fb60emu.raw", "wb")
if f then f:write(s) f:close() end

os.exit()