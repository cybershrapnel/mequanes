-- probe_fceux_bomb.lua: START -> hub -> arena -> DOWN+B throw -> dump a LANDED
-- vortex frame (state 2 is static: no stale-screenshot position risk, only the
-- 47/48 pulse frame can differ — the analyzer accepts both totals).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_bomb.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
for i = 1, 30 do emu.frameadvance() end       -- settle on TITLE
for i = 1, 8 do                                 -- START re-asserted every frame
    joypad.set(1, { start = true })             -- (a bare 3-frame hold races
    emu.frameadvance()                          -- the NMI GATE-skip: lesson #5)
end
joypad.set(1, {})
dofile("C:/Users/shrap/mequanes/rom/build/nav.lua")
to_arena()                                    -- M6: bombs only work in the arena
for i = 1, 5 do emu.frameadvance() end        -- settle into PLAY
for i = 1, 3 do                               -- DOWN+B (re-asserted every frame)
    joypad.set(1, { down = true, B = true })
    emu.frameadvance()
end
joypad.set(1, {})
for i = 1, 22 do emu.frameadvance() end       -- arc (~15f) + landing + vortex opens
local f = io.open(OUT .. "fb_eve_bomb.raw", "wb")
if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped fb_eve_bomb.raw")
else note("FAILED fb_eve_bomb.raw") end
-- ground truth at dump time (ZP): BOMB_ST $28, BOMB_X $29, BOMB_Y $2A, BH_T $2D, E_ALIVE $18
note(string.format("BOMB_ST=%d BOMB_X=%d BOMB_Y=%d BH_T=%d E_ALIVE=%d",
     memory.readbyte(0x28), memory.readbyte(0x29), memory.readbyte(0x2A),
     memory.readbyte(0x2D), memory.readbyte(0x18)))
note("done")
log:close()
os.exit()