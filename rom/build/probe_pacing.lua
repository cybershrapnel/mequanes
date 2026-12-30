-- probe pacing check: title-state DTICK vs FRAME (minimal load, no sound)
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_pacing.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end

for i = 1, 10 do emu.frameadvance() end
note("=== 40 frames: DTICK($11) + FRAME($030B) every frame, TITLE state ===")
for i = 1, 40 do
  note(string.format("f%02d DTICK=%02X FRAME=%02X GSTATE=%02X", i, rd(0x11), rd(0x030B), rd(0x0308)))
  emu.frameadvance()
end
note("DONE PACING")
log:close()
os.exit()