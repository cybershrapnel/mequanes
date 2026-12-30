-- probe_fceux_boss.lua: M8 boss-fight verification.
-- START -> arena -> baseline dump -> 15 kills (summon) -> dump ->
-- laser fight with an HP top-up cheat (isolates boss mechanics from
-- survival) -> victory-screen dump -> START -> hub.  The analyzer censuses
-- the HP bar (x96-160, y8-16) and the STAGE CLEAR text (x80-168, y64-72).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_boss.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function dump(name)
    local f = io.open(OUT .. name, "wb")
    if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped " .. name)
    else note("FAILED " .. name) end
end
local function kill_cycle()
    for i = 1, 3 do
        joypad.set(1, { select = true })   -- re-asserted: standing rule
        emu.frameadvance()
    end
    joypad.set(1, {})
    for i = 1, 22 do emu.frameadvance() end
end
local function kills(target)
    local cyc = 0
    while memory.readbyte(0x1B) < target and cyc < 300 do
        kill_cycle()
        cyc = cyc + 1
    end
end
for i = 1, 30 do emu.frameadvance() end
for i = 1, 8 do                                 -- START re-asserted (lesson #5)
    joypad.set(1, { start = true })
    emu.frameadvance()
end
joypad.set(1, {})
dofile("C:/Users/shrap/mequanes/rom/build/nav.lua")
to_arena()
for i = 1, 5 do emu.frameadvance() end
dump("fb_eve_bossbase.raw")
note("BASE state=" .. memory.readbyte(0x0F) .. " ST=" .. memory.readbyte(0x39))
-- FCEUX pacing makes a real 30-kill grind unreliable (Eve dies to patrol
-- contact under bursty load); the full kill path is verified on nesemu
-- (test_eve_boss kill_to(30)), so jump-start the trigger deterministically.
memory.writebyte(0x1B, 30)          -- E_DEFEATS = 30 -> boss summons next frame
for i = 1, 5 do emu.frameadvance() end
for i = 1, 3 do emu.frameadvance() end
dump("fb_eve_boss.raw")
note(string.format("SPAWN ST=%d HP=%d AL=%d s27Y=%d s27t=%d s27a=%d s27X=%d s35Y=%d s35t=%d s35X=%d",
     memory.readbyte(0x39), memory.readbyte(0x3A), memory.readbyte(0x18),
     memory.readbyte(0x026C), memory.readbyte(0x026D), memory.readbyte(0x026E),
     memory.readbyte(0x026F), memory.readbyte(0x028C), memory.readbyte(0x028D),
     memory.readbyte(0x028F)))
-- laser fight: keep-alive cheat + fire whenever the beam is free
local last = 8
local f = 0
while memory.readbyte(0x39) == 1 and f < 4000 do
    f = f + 1
    emu.frameadvance()
    if memory.readbyte(0x19) < 3 then memory.writebyte(0x19, 3) end
    if memory.readbyte(0x24) == 0 then
        for i = 1, 3 do
            joypad.set(1, { select = true })
            emu.frameadvance()
        end
        joypad.set(1, {})
    end
    local hp = memory.readbyte(0x3A)
    if hp < last then
        note("HIT hp=" .. hp)
        last = hp
    end
    if memory.readbyte(0x0F) ~= 1 then
        note("state left 1 at f=" .. f .. " (GS=" .. memory.readbyte(0x0F) .. ")")
        break
    end
end
for i = 1, 3 do emu.frameadvance() end
dump("fb_eve_win.raw")
note(string.format("WIN ST=%d GS=%d s27Y=%d",
     memory.readbyte(0x39), memory.readbyte(0x0F), memory.readbyte(0x026C)))
for i = 1, 8 do                                 -- START -> hub
    joypad.set(1, { start = true })
    emu.frameadvance()
end
joypad.set(1, {})
for i = 1, 5 do emu.frameadvance() end
note(string.format("HUB GS=%d ST=%d", memory.readbyte(0x0F), memory.readbyte(0x39)))
note("done")
log:close()
os.exit()