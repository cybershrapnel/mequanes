-- probe_game_shot2.lua: capture CATCH v2 with the lives HUD visible.
-- Fresh state: 3 blue lives (attr=1 -> sprite palette 1) bottom-right,
-- player + falling block + (unlit) score pips.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
for i = 1, 40 do emu.frameadvance() end
local s = gui.gdscreenshot(true)
local f = io.open(OUT .. "fb_game2.raw", "wb")
if f then f:write(s) f:close() end
os.exit()