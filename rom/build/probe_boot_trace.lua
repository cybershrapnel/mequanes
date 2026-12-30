-- probe_boot_trace.lua — every frame from boot through the first START press.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_boot_trace.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end

local f = 0
-- 20 idle frames
for i = 1, 20 do
  joypad.set(1, {})
  emu.frameadvance()
  f = f + 1
  note(string.format("idle f=%d state=%d st9=%d dtick=%d frame=%d score=%d lives=%d obs0x=%d",
    f, rd(0x0308), rd(0x0309), rd(0x030A), rd(0x030B), rd(0x0300), rd(0x0301), rd(0x0304)))
end
-- 15 frames START held
for i = 1, 15 do
  joypad.set(1, {start=true})
  emu.frameadvance()
  f = f + 1
  note(string.format("START f=%d +%d state=%d st9=%d dtick=%d frame=%d score=%d lives=%d obs0x=%d py=%d",
    f, i, rd(0x0308), rd(0x0309), rd(0x030A), rd(0x030B), rd(0x0300), rd(0x0301), rd(0x0304), rd(0x0303)))
end
-- 10 release
for i = 1, 10 do
  joypad.set(1, {})
  emu.frameadvance()
  f = f + 1
  note(string.format("rel f=%d +%d state=%d st9=%d dtick=%d frame=%d score=%d lives=%d",
    f, i, rd(0x0308), rd(0x0309), rd(0x030A), rd(0x030B), rd(0x0300), rd(0x0301)))
end
note("DONE BOOT TRACE")
log:close()
os.exit()
