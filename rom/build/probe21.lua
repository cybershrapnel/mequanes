-- probe21.lua: dump palette RAM, nametable rows, attribute table
local path = "C:/Users/shrap/mequanes/rom/build/probe21.txt"
local f = io.open(path, "w")
if not f then return end
for i = 1, 30 do emu.frameadvance() end
f:write("framecount=", emu.framecount(), "\n")
local function dumpaddr(base, n, label)
  local t = {}
  for i = 0, n - 1 do
    local ok, v = pcall(ppu.readbyte, base + i)
    t[#t + 1] = ok and string.format("%02X", v) or "??"
  end
  f:write(label, ": ", table.concat(t, " "), "\n")
end
dumpaddr(0x3F00, 32, "PAL")
dumpaddr(0x2000, 96, "NT0row0")
dumpaddr(0x2000 + 14 * 32, 96, "NT0row14")
dumpaddr(0x23C0, 64, "ATTR")
f:close()
os.exit()
