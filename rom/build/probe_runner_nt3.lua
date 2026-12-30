-- probe_runner_nt3.lua — nametable contents on FCEUX via ppu.readbyte (direct VRAM).
-- (The $2006/$2007 dance returns 0 in this FCEUX lua build — probe_runner_vram proved it.
--  ppu.readbyte works: $3F01=18, $3F11=30 confirmed.)
-- Question: is NT0 fully striped (01020102...) or banded/zero?
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_runner_nt3.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function hexrow(addr, n)
  local t = {}
  for i = 0, n - 1 do
    local ok, v = pcall(ppu.readbyte, addr + i)
    t[#t + 1] = ok and string.format("%02x", v or 0xFF) or "??"
  end
  return table.concat(t)
end
local function dump(tag)
  note(tag .. " NT0 row0  ($2000): " .. hexrow(0x2000, 32))
  note(tag .. " NT0 row14 ($21C0): " .. hexrow(0x21C0, 32))
  note(tag .. " NT0 row29 ($23A0): " .. hexrow(0x23A0, 32))
  note(tag .. " ATTR ($23C0):      " .. hexrow(0x23C0, 8))
end

for i = 1, 30 do emu.frameadvance() end
note("=== after 30 frames ===")
dump("A")
for i = 1, 120 do emu.frameadvance() end
note("=== after 150 frames ===")
dump("B")
note("DONE")
log:close()
os.exit()