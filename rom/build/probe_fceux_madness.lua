-- probe_fceux_madness.lua: START -> hub -> arena -> 4 laser kills -> orb drops
-- at (40,176) -> walk left into it -> dump the MADNESS frame (aura above Eve).
-- The aura is the census target: purple-only window x=P_X+4..+11, y=185..192.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_madness.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
for i = 1, 30 do emu.frameadvance() end       -- settle on TITLE
for i = 1, 8 do                                 -- START re-asserted every frame
    joypad.set(1, { start = true })             -- (a bare 3-frame hold races
    emu.frameadvance()                          -- the NMI GATE-skip: lesson #5)
end
joypad.set(1, {})
dofile("C:/Users/shrap/mequanes/rom/build/nav.lua")
to_arena()                                    -- M6: madness needs the arena
for i = 1, 5 do emu.frameadvance() end        -- settle into PLAY
-- four laser kills: the beam intercepts each crawler far from Eve
local cyc = 0
for c = 1, 40 do
    cyc = c
    for i = 1, 3 do                           -- SELECT tap (re-asserted)
        joypad.set(1, { select = true })
        emu.frameadvance()
    end
    joypad.set(1, {})
    for i = 1, 22 do emu.frameadvance() end
    if memory.readbyte(0x1B) >= 4 then break end   -- E_DEFEATS >= 4
end
note(string.format("kills=%d cycles=%d ORB_ST=%d", memory.readbyte(0x1B), cyc,
     memory.readbyte(0x2E)))
-- walk left into the orb (re-asserted every frame) until madness starts
for i = 1, 120 do
    joypad.set(1, { left = true })
    emu.frameadvance()
    if memory.readbyte(0x31) > 0 then break end   -- MADNESS_T > 0
end
joypad.set(1, {})
for i = 1, 3 do emu.frameadvance() end        -- settle into madness
local f = io.open(OUT .. "fb_eve_madness.raw", "wb")
if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped fb_eve_madness.raw")
else note("FAILED fb_eve_madness.raw") end
-- ground truth (ZP): ORB_ST $2E, MADNESS_T $31, P_X $10, P_Y $11, E_DEFEATS $1B, EVE_HP $19
note(string.format("ORB_ST=%d MADNESS_T=%d P_X=%d P_Y=%d E_DEFEATS=%d EVE_HP=%d",
     memory.readbyte(0x2E), memory.readbyte(0x31), memory.readbyte(0x10),
     memory.readbyte(0x11), memory.readbyte(0x1B), memory.readbyte(0x19)))
note("done")
log:close()
os.exit()