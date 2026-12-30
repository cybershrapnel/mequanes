-- probe_fceux_levelup.lua: M7b level-system verification.
-- START -> arena -> 10 kills (level 2: MAX_HP 4, full heal, heart 3 appears
-- at X=40) -> dump -> 15 more kills (level 3: MAX_HP 5, heart 4 at X=48) ->
-- dump. The analyzer censuses the heart band (x16-55, y17-24) from both dumps.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_levelup.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function dump(name)
    local f = io.open(OUT .. name, "wb")
    if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped " .. name)
    else note("FAILED " .. name) end
end
local function kills(target)
    local cyc = 0
    while memory.readbyte(0x1B) < target and cyc < 80 do
        for i = 1, 3 do
            joypad.set(1, { select = true })   -- re-asserted: standing rule
            emu.frameadvance()
        end
        joypad.set(1, {})
        for i = 1, 22 do emu.frameadvance() end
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
note(string.format("LVL1 MAX=%d HP=%d s25Y=%d s26Y=%d",
     memory.readbyte(0x38), memory.readbyte(0x19),
     memory.readbyte(0x0264), memory.readbyte(0x0268)))
kills(10)
for i = 1, 3 do emu.frameadvance() end
dump("fb_eve_lvl2.raw")
note(string.format("LVL2 MAX=%d HP=%d s25Y=%d s25t=%d s25X=%d s26Y=%d",
     memory.readbyte(0x38), memory.readbyte(0x19),
     memory.readbyte(0x0264), memory.readbyte(0x0265),
     memory.readbyte(0x0267), memory.readbyte(0x0268)))
kills(25)
for i = 1, 3 do emu.frameadvance() end
dump("fb_eve_lvl3.raw")
note(string.format("LVL3 MAX=%d HP=%d s26Y=%d s26t=%d s26a=%d s26X=%d defeats=%d",
     memory.readbyte(0x38), memory.readbyte(0x19),
     memory.readbyte(0x0268), memory.readbyte(0x0269),
     memory.readbyte(0x026A), memory.readbyte(0x026B),
     memory.readbyte(0x1B)))
note("done")
log:close()
os.exit()