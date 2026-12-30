-- probe3: PPU-side ground truth, bypassing CPU readback.
-- 1. Read $3F00-$3F03 through the PPU's own $2007 port (what the PPU sees).
-- 2. Screenshot BEFORE.
-- 3. Fill nametable $2000 from Lua with tile $01 (solid, color idx 3).
-- 4. Advance 2 frames, screenshot AFTER. If the screen changes, PPU
--    rendering + $2007 writes work and the ROM's write path is broken.
local LOGPATH = "C:/Users/shrap/mequanes/rom/build/probe3.txt"
local log = io.open(LOGPATH, "w")
local function note(s)
  if log then log:write(s .. "\n"); log:flush() end
end

for i = 1, 120 do emu.frameadvance() end

local W, H = 256, 240
local function colorsAt(tag)
  local s = gui.gdscreenshot(false)
  local seen, n = {}, 0
  local px = {}
  for y = 0, H - 1, 16 do
    for x = 0, W - 1, 16 do
      local p = 12 + (y * W + x) * 4
      local r, g, b = string.byte(s, p + 1), string.byte(s, p + 2), string.byte(s, p + 3)
      local key = r * 65536 + g * 256 + b
      px[#px + 1] = key
      if not seen[key] then seen[key] = true; n = n + 1 end
    end
  end
  local list = {}
  for k in pairs(seen) do list[#list + 1] = k end
  table.sort(list)
  local parts = {}
  for i, k in ipairs(list) do
    parts[#parts + 1] = string.format("(%d,%d,%d)",
      math.floor(k / 65536), math.floor(k / 256) % 256, k % 256)
    if i >= 6 then break end
  end
  note(string.format("%s: %d colors %s", tag, n, table.concat(parts, " ")))
  return px
end

colorsAt("before")

-- PPU-side palette read: point $2006 at $3F00, read $2007 x6 (skip first,
-- in case of a read buffer).
memory.writebyte(0x2006, 0x3F)
memory.writebyte(0x2006, 0x00)
local vals = {}
for i = 1, 6 do vals[i] = memory.readbyte(0x2007) end
note(string.format("via $2007 @ $3F00: %02X %02X %02X %02X %02X %02X",
  vals[1], vals[2], vals[3], vals[4], vals[5], vals[6]))

-- Fill nametable 0 with tile $01 (solid color index 3).
memory.writebyte(0x2006, 0x20)
memory.writebyte(0x2006, 0x00)
for i = 1, 960 do memory.writebyte(0x2007, 0x01) end

-- Restore sane $2006 state for the ROM's next writes.
memory.writebyte(0x2006, 0x20)
memory.writebyte(0x2006, 0x00)

for i = 1, 2 do emu.frameadvance() end

local after = colorsAt("after ")

-- Also dump PPU-side palette again post-fill (did anything touch it?)
memory.writebyte(0x2006, 0x3F)
memory.writebyte(0x2006, 0x00)
local vals2 = {}
for i = 1, 6 do vals2[i] = memory.readbyte(0x2007) end
note(string.format("via $2007 @ $3F00 again: %02X %02X %02X %02X %02X %02X",
  vals2[1], vals2[2], vals2[3], vals2[4], vals2[5], vals2[6]))

note(string.format("state: ppuctrl=$%02X ppumask=$%02X frame=%d",
  memory.readbyte(0x2000), memory.readbyte(0x2001), memory.readbyte(0x0002)))
note("probe3: done")
if log then log:close() end