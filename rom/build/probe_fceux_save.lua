-- probe_fceux_save.lua: M9 save system on FCEUX's real MMC1 + battery SRAM.
-- Verifies the mapper-1 header loads, SRAM is writable through MMC1, the
-- battery .sav path works, and the save/load round-trip + title SAVE line
-- render on a real PPU.  Flow: title census -> new game -> arena 2 kills +
-- HP cheat -> hub -> SELECT save -> SRAM readback + flash census -> die ->
-- title -> A load -> verify restored stats.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_save.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function dump(name)
    local f = io.open(OUT .. name, "wb")
    if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped " .. name)
    else note("FAILED " .. name) end
end
for i = 1, 30 do emu.frameadvance() end
dump("fb_eve_save_title.raw")
note("TITLE GS=" .. memory.readbyte(0x0F) .. " slot=" .. memory.readbyte(0x3F))
for i = 1, 8 do joypad.set(1, { start = true }) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 5 do emu.frameadvance() end
note("NEWGAME GS=" .. memory.readbyte(0x0F))
dofile("C:/Users/shrap/mequanes/rom/build/nav.lua")
to_arena()
for i = 1, 5 do emu.frameadvance() end
local cyc = 0
while memory.readbyte(0x1B) < 2 and cyc < 300 do
    for i = 1, 3 do joypad.set(1, { select = true }) emu.frameadvance() end
    joypad.set(1, {})
    for i = 1, 22 do emu.frameadvance() end
    cyc = cyc + 1
end
note("KILLS defeats=" .. memory.readbyte(0x1B) .. " ones=" .. memory.readbyte(0x32))
memory.writebyte(0x19, 2)          -- HP cheat: a damaged state to save
note("HP=" .. memory.readbyte(0x19))
for i = 1, 8 do joypad.set(1, { start = true }) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 5 do emu.frameadvance() end
note("HUB GS=" .. memory.readbyte(0x0F) .. " px=" .. memory.readbyte(0x10)
     .. " owscr=" .. memory.readbyte(0x27))
for i = 1, 3 do joypad.set(1, { select = true }) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 5 do emu.frameadvance() end
local s = {}
for i = 0, 9 do s[#s+1] = string.format("%02X", memory.readbyte(0x6000 + i)) end
note("SRAM " .. table.concat(s, " "))
note("SAVE_T=" .. memory.readbyte(0x40))
dump("fb_eve_save_flash.raw")
to_arena()
for i = 1, 5 do emu.frameadvance() end
memory.writebyte(0x19, 1)          -- HP cheat: one hit from game over
local f = 0
while memory.readbyte(0x0F) ~= 0 and f < 900 do
    emu.frameadvance()
    f = f + 1
end
for i = 1, 5 do emu.frameadvance() end
note("DEATH GS=" .. memory.readbyte(0x0F))
dump("fb_eve_save_title2.raw")
-- A is UPPERCASE in FCEUX Lua (A/B uppercase; dir/select/start lowercase);
-- 8-frame re-asserted hold per lesson #5 (GATE-skip race under bursty load)
for i = 1, 8 do joypad.set(1, { A = true }) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 5 do emu.frameadvance() end
note("LOAD GS=" .. memory.readbyte(0x0F) .. " ones=" .. memory.readbyte(0x32)
     .. " maxhp=" .. memory.readbyte(0x38) .. " hp=" .. memory.readbyte(0x19)
     .. " px=" .. memory.readbyte(0x10) .. " owscr=" .. memory.readbyte(0x27))
note("done")
log:close()
os.exit()