-- probe_fceux_laser.lua: START -> PLAY -> SELECT tap -> dump a mid-flight beam frame.
-- Beam ends at x=150..166 (5 moves of 6px from P_X=120); crawler is ~19px right of the
-- beam tip at dump time (no hit), so the census window x>=130 sees only beam pixels.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_laser.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
for i = 1, 30 do emu.frameadvance() end       -- settle on TITLE
for i = 1, 8 do                                 -- START re-asserted every frame
    joypad.set(1, { start = true })             -- (a bare 3-frame hold races
    emu.frameadvance()                          -- the NMI GATE-skip: lesson #5)
end
joypad.set(1, {})
dofile("C:/Users/shrap/mequanes/rom/build/nav.lua")
to_arena()                                    -- M6: SELECT only works in the arena
for i = 1, 5 do emu.frameadvance() end        -- settle into PLAY
for i = 1, 3 do                               -- SELECT tap (re-asserted; edge fires)
    joypad.set(1, { select = true })
    emu.frameadvance()
end
joypad.set(1, {})
for i = 1, 4 do emu.frameadvance() end        -- beam flies clear of Eve + window edge
local f = io.open(OUT .. "fb_eve_laser.raw", "wb")
if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped fb_eve_laser.raw")
else note("FAILED fb_eve_laser.raw") end
-- ground truth at dump time (ZP): LASER_T $24, LASER_X $25, E_X $16, E_ALIVE $18
note(string.format("LASER_T=%d LASER_X=%d E_X=%d E_ALIVE=%d",
     memory.readbyte(0x24), memory.readbyte(0x25),
     memory.readbyte(0x16), memory.readbyte(0x18)))
note("done")
log:close()
os.exit()