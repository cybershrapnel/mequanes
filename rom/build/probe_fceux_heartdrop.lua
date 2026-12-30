-- probe_fceux_heartdrop.lua: M7a heart item drop verification.
-- START -> arena -> 2 laser kills (the 2nd drops a heart at the death spot)
-- -> dump the heart + log ground truth (drop spot is inside the next
-- crawler's 60-frame respawn window, so nothing masks it) -> walk onto it
-- (the respawn guarantees a contact hit) -> poll the pickup -> final log.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_heartdrop.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function dump(name)
    local f = io.open(OUT .. name, "wb")
    if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped " .. name)
    else note("FAILED " .. name) end
end
for i = 1, 30 do emu.frameadvance() end       -- settle on TITLE
for i = 1, 8 do                                 -- START re-asserted (lesson #5)
    joypad.set(1, { start = true })
    emu.frameadvance()
end
joypad.set(1, {})
dofile("C:/Users/shrap/mequanes/rom/build/nav.lua")
to_arena()
for i = 1, 5 do emu.frameadvance() end
-- two laser kills: SELECT re-asserted 3 frames + 22-frame beam/respawn cycle
local cyc = 0
while memory.readbyte(0x1B) < 2 and cyc < 60 do
    for i = 1, 3 do
        joypad.set(1, { select = true })
        emu.frameadvance()
    end
    joypad.set(1, {})
    for i = 1, 22 do emu.frameadvance() end
    cyc = cyc + 1
end
for i = 1, 3 do emu.frameadvance() end        -- settle: slot 24 committed
dump("fb_eve_heartdrop.raw")
-- ground truth at dump time: DROP_ST $35, DROP_X $36, DROP_Y $37, E_DEFEATS
-- $1B, EVE_HP $19; slot 24 $0260(Y) $0261(tile) $0262(attr) $0263(X)
note(string.format("DROP ST=%d X=%d Y=%d DEFEATS=%d HP=%d cyc=%d",
     memory.readbyte(0x35), memory.readbyte(0x36), memory.readbyte(0x37),
     memory.readbyte(0x1B), memory.readbyte(0x19), cyc))
note(string.format("SLOT24 Y=%d tile=%d attr=%d X=%d",
     memory.readbyte(0x0260), memory.readbyte(0x0261),
     memory.readbyte(0x0262), memory.readbyte(0x0263)))
-- walk onto the heart (direction from logged DROP_X vs P_X, re-asserted)
local px = memory.readbyte(0x10)
local dx = memory.readbyte(0x36)
local btn = (dx > px) and "right" or "left"
local guard = 0
while guard < 400 do
    if math.abs(memory.readbyte(0x10) + 4 - dx) < 10 then break end
    joypad.set(1, ({ [btn] = true }))
    emu.frameadvance()
    guard = guard + 1
end
joypad.set(1, {})
-- the crawler respawn zone guarantees contact; poll the pickup (cap ~1200f)
local g2 = 0
while g2 < 1200 do
    if memory.readbyte(0x35) == 0 and memory.readbyte(0x19) == 3 then break end
    emu.frameadvance()
    g2 = g2 + 1
end
note(string.format("FINAL DROP_ST=%d HP=%d P_X=%d walked=%d waited=%d",
     memory.readbyte(0x35), memory.readbyte(0x19), memory.readbyte(0x10), guard, g2))
note("done")
log:close()
os.exit()