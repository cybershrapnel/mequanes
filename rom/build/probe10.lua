-- probe10: where is the CPU? PC + FRAME + $2002 + pal every frame.
local LOG = "C:/Users/shrap/mequanes/rom/build/probe10.txt"
local log = io.open(LOG, "w")
local function note(s) log:write(s .. "\n") log:flush() end

local lastP1 = -1
for i = 1, 100 do
  emu.frameadvance()
  local pc = memory.getregister("pc")
  local f = memory.readbyte(0x02)
  local st = memory.readbyte(0x2002)
  local p1 = ppu.readbyte(0x3F01)
  if i % 10 == 0 or i <= 8 or p1 ~= lastP1 then
    note(string.format("i=%d pc=$%04X frame=%d stat2002=%02X pal01=%02X", i, pc, f, st, p1))
  end
  if p1 ~= lastP1 then lastP1 = p1 end
end
note(string.format("FINAL pc=$%04X a=%02X x=%02X y=%02X s=%02X p=%02X frame=%d",
  memory.getregister("pc"), memory.getregister("a"), memory.getregister("x"),
  memory.getregister("y"), memory.getregister("s"), memory.getregister("p"),
  memory.readbyte(0x02)))
note("probe10: done")
log:close()