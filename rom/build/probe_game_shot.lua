-- probe_game_shot.lua: capture a framebuffer of the CATCH game running.
-- Advances past the first catch (score=1, one pip lit) + lets the next block
-- fall into view, then dumps the raw framebuffer.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
for i = 1, 205 do emu.frameadvance() end  -- first catch: score=1, pip lit
for i = 1, 40 do emu.frameadvance() end   -- block falls into view
local s = gui.gdscreenshot(true)
local f = io.open(OUT .. "fb_game.raw", "wb")
if f then f:write(s) f:close() end
os.exit()