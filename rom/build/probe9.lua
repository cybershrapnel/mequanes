-- probe9: per-frame FRAME/PPU state + targeted write-landing watch (fast, no full scans)
local LOG = "C:/Users/shrap/mequanes/rom/build/probe9.txt"
local log = io.open(LOG, "w")
local function note(s) log:write(s .. "\n") log:flush() end

local lastP1, lastP2, lastP3 = -1, -1, -1
local lastQ1, lastQ2, lastQ3 = -1, -1, -1   -- $013F-$0141 (desync-latch suspects)
for i = 1, 100 do
  emu.frameadvance()
  local f = memory.readbyte(0x02)
  local pc = memory.readbyte(0x2000)
  local pm = memory.readbyte(0x2001)
  local p1 = ppu.readbyte(0x3F01)
  local p2 = ppu.readbyte(0x3F02)
  local p3 = ppu.readbyte(0x3F03)
  local q1 = ppu.readbyte(0x013F)
  local q2 = ppu.readbyte(0x0140)
  local q3 = ppu.readbyte(0x0141)
  if f % 10 == 0 or i <= 3 then
    note(string.format("i=%d frame=%d ppuctrl=%02X ppumask=%02X pal:%02X %02X %02X nt1:%02X %02X %02X",
      i, f, pc, pm, p1, p2, p3, q1, q2, q3))
  end
  if p1 ~= lastP1 or p2 ~= lastP2 or p3 ~= lastP3 then
    note(string.format("CHANGED frame=%d pal $3F01-03: %02X %02X %02X (was %02X %02X %02X)",
      f, p1, p2, p3, lastP1, lastP2, lastP3))
    lastP1, lastP2, lastP3 = p1, p2, p3
  end
  if q1 ~= lastQ1 or q2 ~= lastQ2 or q3 ~= lastQ3 then
    note(string.format("CHANGED frame=%d NT1 $013F-41: %02X %02X %02X", f, q1, q2, q3))
    lastQ1, lastQ2, lastQ3 = q1, q2, q3
  end
end
note(string.format("FINAL frame=%d ppuctrl=%02X ppumask=%02X pal:%02X %02X %02X nt1:%02X %02X %02X",
  memory.readbyte(0x02), memory.readbyte(0x2000), memory.readbyte(0x2001),
  ppu.readbyte(0x3F01), ppu.readbyte(0x3F02), ppu.readbyte(0x3F03),
  ppu.readbyte(0x013F), ppu.readbyte(0x0140), ppu.readbyte(0x0141)))
note("probe9: done")
log:close()