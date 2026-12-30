-- probe_runner_nt2.lua — nametable contents on FCEUX, via the official
-- $2006/$2007 read sequence (ppu.readbyterange errored in this build).
-- Question: is NT0 fully striped (01020102...) on FCEUX, or banded?
-- If striped -> the fill is fine; the band is in the render/scroll path.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_runner_nt2.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end

local function vram_read(addr, n)
  memory.writebyte(0x2006, math.floor(addr / 256))
  memory.writebyte(0x2006, addr % 256)
  memory.readbyte(0x2007)               -- dummy read (buffered byte)
  local t = {}
  for i = 1, n do t[i] = memory.readbyte(0x2007) end
  return t
end
local function hex(bytes)
  local t = {}
  for i = 1, #bytes do t[i] = string.format("%02x", bytes[i]) end
  return table.concat(t)
end
local function dump(tag)
  local ok, err
  ok, err = pcall(function()
    note(tag .. " NT0 row0  ($2000): " .. hex(vram_read(0x2000, 32)))
    note(tag .. " NT0 row14 ($21C0): " .. hex(vram_read(0x21C0, 32)))
    note(tag .. " NT0 row29 ($23A0): " .. hex(vram_read(0x23A0, 32)))
    note(tag .. " ATTR ($23C0):      " .. hex(vram_read(0x23C0, 8)))
    note(tag .. " PAL $3F00-0F:      " .. hex(vram_read(0x3F00, 16)))
  end)
  if not ok then note(tag .. " DUMP ERROR: " .. tostring(err)) end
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