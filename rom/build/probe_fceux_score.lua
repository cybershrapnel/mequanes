-- probe_fceux_score.lua: START -> hub -> arena -> 4 laser kills -> dump the
-- score HUD (white digits top-right, slots 21-23) + ZP/OAM ground truth.
-- The analyzer censuses the digit band from the LOGGED score (position-
-- independent, log-derived — the standing FCEUX rule).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_score.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
for i = 1, 30 do emu.frameadvance() end       -- settle on TITLE
for i = 1, 8 do                                 -- START re-asserted every frame
    joypad.set(1, { start = true })             -- (a bare 3-frame hold races
    emu.frameadvance()                          -- the NMI GATE-skip: lesson #5)
end
joypad.set(1, {})
dofile("C:/Users/shrap/mequanes/rom/build/nav.lua")
to_arena()                                    -- bombs/lasers only work in the arena
for i = 1, 5 do emu.frameadvance() end
-- four laser kills: SELECT press (3 frames, re-asserted every frame — the
-- standing FCEUX hold rule) + 22-frame beam/respawn cycle
local cyc = 0
while memory.readbyte(0x1B) < 4 and cyc < 60 do
    for i = 1, 3 do
        joypad.set(1, { select = true })
        emu.frameadvance()
    end
    joypad.set(1, {})
    for i = 1, 22 do emu.frameadvance() end
    cyc = cyc + 1
end
joypad.set(1, {})
for i = 1, 5 do emu.frameadvance() end        -- settle: beam expired, digits committed
local f = io.open(OUT .. "fb_eve_score.raw", "wb")
if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped fb_eve_score.raw")
else note("FAILED fb_eve_score.raw") end
-- ground truth at dump time (ZP + OAM shadow, all decimal):
-- score $32-$34, E_DEFEATS $1B, EVE_HP $19; slot 23 $025C-$025F, slot 22 Y $0258
note(string.format("SCORE_ONES=%d SCORE_TENS=%d SCORE_HUND=%d E_DEFEATS=%d EVE_HP=%d cyc=%d",
     memory.readbyte(0x32), memory.readbyte(0x33), memory.readbyte(0x34),
     memory.readbyte(0x1B), memory.readbyte(0x19), cyc))
note(string.format("ONES_Y=%d ONES_TILE=%d ONES_ATTR=%d ONES_X=%d TENS_Y=%d HUND_Y=%d",
     memory.readbyte(0x025C), memory.readbyte(0x025D), memory.readbyte(0x025E),
     memory.readbyte(0x025F), memory.readbyte(0x0258), memory.readbyte(0x0254)))
note("done")
log:close()
os.exit()