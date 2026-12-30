-- probe4: REAL PPU memory ground truth via ppu.readbyte (FFCEUX_PPURead_Default).
-- Bypasses GetMem's $2000-$3FFF register-mirror trap entirely.
local LOGPATH = "C:/Users/shrap/mequanes/rom/build/probe4.txt"
local log = io.open(LOGPATH, "w")
local function note(s)
  if log then log:write(s .. "\n"); log:flush() end
end

for i = 1, 120 do emu.frameadvance() end

local W, H = 256, 240
local function shotColors(tag)
  local s = gui.gdscreenshot(false)
  local seen, n = {}, 0
  for y = 0, H - 1, 8 do
    for x = 0, W - 1, 8 do
      local p = 12 + (y * W + x) * 4
      local r, g, b = string.byte(s, p + 1), string.byte(s, p + 2), string.byte(s, p + 3)
      local key = r * 65536 + g * 256 + b
      if not seen[key] then seen[key] = true; n = n + 1 end
    end
  end
  note(string.format("%s: %d colors", tag, n))
  return seen
end

-- 1. Real PALRAM ($3F00-$3F1F) via PPU read path.
local pal = {}
for i = 0, 31 do pal[i] = ppu.readbyte(0x3F00 + i) end
for row = 0, 3 do
  local parts = {}
  for col = 0, 7 do
    parts[#parts + 1] = string.format("$%02X", pal[row * 8 + col])
  end
  note(string.format("PALRAM $3F%02X-$3F%02X: %s", row * 8, row * 8 + 7,
    table.concat(parts, " ")))
end
note(string.format("key: $3F00=%02X $3F01=%02X $3F02=%02X $3F03=%02X $3F04=%02X",
  pal[0], pal[1], pal[2], pal[3], pal[4]))

-- 2. Real nametable 0 ($2000-$203F + tail of the 960-tile fill).
local nt = {}
for i = 0, 63 do nt[i] = ppu.readbyte(0x2000 + i) end
local parts = {}
for i = 0, 63 do parts[#parts + 1] = string.format("%02X", nt[i]) end
note("nametable $2000-$203F: " .. table.concat(parts, " "))
local tail = {}
for i = 0, 15 do tail[#tail + 1] = string.format("%02X", ppu.readbyte(0x23B0 + i)) end
note("nametable $23B0-$23BF: " .. table.concat(tail, " "))

-- 3. Pattern memory: tile $03 = CHR offset 0x30.
local pt = {}
for i = 0, 15 do pt[#pt + 1] = string.format("%02X", ppu.readbyte(0x0030 + i)) end
note("pattern tile$03: " .. table.concat(pt, " "))

-- 4. Screenshot before manual writes.
shotColors("screen before")

-- 5. Manual write test: $3F01 := $27 via $2006/$2007.
memory.writebyte(0x2006, 0x3F)
memory.writebyte(0x2006, 0x01)
memory.writebyte(0x2007, 0x27)
note(string.format("after write: $3F01 via ppu.read = $%02X (want $27)",
  ppu.readbyte(0x3F01)))

-- 6. Manual nametable test: first 32 tiles of $2000 := $FF.
memory.writebyte(0x2006, 0x20)
memory.writebyte(0x2006, 0x00)
for i = 1, 32 do memory.writebyte(0x2007, 0xFF) end
local nt2 = {}
for i = 0, 31 do nt2[#nt2 + 1] = string.format("%02X", ppu.readbyte(0x2000 + i)) end
note("nametable $2000-$201F after fill: " .. table.concat(nt2, " ") .. " (want FF)")

for i = 1, 2 do emu.frameadvance() end
shotColors("screen after ")

note(string.format("state: frame=%d", memory.readbyte(0x0002)))
note("probe4: done")
if log then log:close() end