-- probe_fceux_walk.lua: START -> PLAY -> hold RIGHT -> dump a mid-walk frame.
-- Verifies the M5 side-view sprite renders on FCEUX (real hardware timing), not just nesemu.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_walk.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
for i = 1, 30 do emu.frameadvance() end       -- settle on TITLE
for i = 1, 8 do                                 -- START re-asserted every frame
    joypad.set(1, { start = true })             -- (a bare 3-frame hold races
    emu.frameadvance()                          -- the NMI GATE-skip: lesson #5)
end
joypad.set(1, {})
for i = 1, 5 do emu.frameadvance() end        -- settle into PLAY (idle, front-facing)
for i = 1, 12 do                              -- hold RIGHT, re-asserted every frame (FCEUX quirk)
    joypad.set(1, { right = true })
    emu.frameadvance()
end
local f = io.open(OUT .. "fb_eve_walk.raw", "wb")
if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped fb_eve_walk.raw")
else note("FAILED fb_eve_walk.raw") end
note("done")
log:close()
os.exit()