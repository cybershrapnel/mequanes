local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_debug.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
for i = 1, 30 do emu.frameadvance() end
for i = 1, 8 do joypad.set(1, { start = true }) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 8 do emu.frameadvance() end
note("HUB GS=" .. memory.readbyte(0x0F))
for i = 1, 8 do joypad.set(1, { up = true }) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 30 do emu.frameadvance() end
note("ENTER GS=" .. memory.readbyte(0x0F) .. " PXlo=" .. memory.readbyte(0x53) .. " PXhi=" .. memory.readbyte(0x54))
for i = 1, 120 do
  joypad.set(1, { right = true })
  if i % 10 == 0 then
    note("f" .. i .. " GS=" .. memory.readbyte(0x0F) .. " PXlo=" .. memory.readbyte(0x53) .. " PXhi=" .. memory.readbyte(0x54) .. " OAMX=" .. memory.readbyte(0x203))
  end
  emu.frameadvance()
end
note("done")
log:close()
os.exit()