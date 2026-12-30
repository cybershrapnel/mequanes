-- probe_runner_vram.lua — why do $2006/$2007 reads return 0?
-- Known truth: $3F01=$18 (olive), $3F11=$30 (white) — the screenshot proves it.
-- Test the read dance (a) immediately after frameadvance (vblank boundary)
-- and (b) 15 frames later; also try ppu.readbyte direct.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_runner_vram.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end

local function dance(addr)
  memory.writebyte(0x2006, math.floor(addr / 256))
  memory.writebyte(0x2006, addr % 256)
  memory.readbyte(0x2007)
  return memory.readbyte(0x2007)
end
local function try_dance(tag, addr, expect)
  local ok, v = pcall(dance, addr)
  note(string.format("%s dance-read $%04X = %s (expect %02X)", tag, addr,
    ok and string.format("%02X", v) or ("ERR: " .. tostring(v)), expect))
end
local function try_ppu(tag, addr)
  local ok, v = pcall(function() return ppu.readbyte(addr) end)
  note(string.format("%s ppu.readbyte $%04X = %s", tag, addr,
    ok and string.format("%02X", v or -1) or ("ERR: " .. tostring(v))))
end

for i = 1, 30 do emu.frameadvance() end
note("--- immediately after frameadvance (vblank boundary) ---")
try_dance("A", 0x3F01, 0x18)
try_dance("A", 0x3F11, 0x30)
try_ppu("A", 0x3F01)
try_ppu("A", 0x3F11)

for i = 1, 15 do emu.frameadvance() end
note("--- 15 frames later (mid-frame) ---")
try_dance("B", 0x3F01, 0x18)
try_dance("B", 0x3F11, 0x30)
try_dance("B", 0x2000, 0x01)   -- NT0 row0 col0 = tile 1 (olive stripe) if fill worked
try_dance("B", 0x2001, 0x02)   -- NT0 row0 col1 = tile 2 (black stripe)
try_ppu("B", 0x3F01)
note("DONE")
log:close()
os.exit()