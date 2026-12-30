-- probe17.lua: definitive PPU-state dump for title.nes under real FCEUX
-- run: fceux64.exe -lua probe17.lua title.nes
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe17.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function hex(bs)
  local t = {}
  for i = 1, #bs do t[i] = string.format("%02X", bs:byte(i)) end
  return table.concat(t, " ")
end
local function try(label, fn)
  local ok, res = pcall(fn)
  if ok then note(label .. ": " .. tostring(res))
  else note(label .. " FAILED: " .. tostring(res)) end
end

try("startup", function() return "framecount=" .. emu.framecount() end)

for i = 1, 60 do emu.frameadvance() end

try("framecount", function() return emu.framecount() end)
try("PPUMASK $2001", function() return string.format("%02X", memory.readbyte(0x2001)) end)
try("PPUSTATUS $2002", function() return string.format("%02X", memory.readbyte(0x2002)) end)
try("vectors nmi/reset/irq", function()
  return string.format("%04X %04X %04X",
    memory.readword(0xFFFA), memory.readword(0xFFFC), memory.readword(0xFFFE))
end)
try("zp00-3F", function() return hex(memory.readbyterange(0, 64)) end)
try("zp40-7F", function() return hex(memory.readbyterange(64, 64)) end)
try("pal $3F00-1F (ppu)", function() return hex(ppu.readbyterange(0x3F00, 32)) end)
try("pal $3F00-03 (cpu bus)", function()
  return string.format("%02X %02X %02X %02X",
    memory.readbyte(0x3F00), memory.readbyte(0x3F01),
    memory.readbyte(0x3F02), memory.readbyte(0x3F03))
end)
try("nt0 row0  (ppu $2000)", function() return hex(ppu.readbyterange(0x2000, 32)) end)
try("nt0 row14 (ppu $21C0)", function() return hex(ppu.readbyterange(0x21C0, 32)) end)
try("nt0 row29 (ppu $23A0)", function() return hex(ppu.readbyterange(0x23A0, 32)) end)
try("chr file bytes @32784 (rom)", function() return hex(rom.readbyterange(16 + 32768, 64)) end)
try("chr ppu-read $0000 (pattern)", function() return hex(ppu.readbyterange(0x0000, 32)) end)

try("framebuffer", function()
  local s = gui.gdscreenshot(false)
  note("  fb len=" .. #s)
  local f = io.open(OUT .. "fb_title.raw", "wb")
  if f then f:write(s) f:close() note("  fb_title.raw written") end
  local t = {}
  for i = 12, 19 do t[#t + 1] = string.format("%02X", s:byte(i) or 0) end
  return "bytes12-19: " .. table.concat(t, " ")
end)

log:close()
os.exit()