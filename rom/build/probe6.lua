-- probe6: full PPU memory forensics for the patched ROM.
-- Dumps nametable, CHR pattern tiles 0-3, palette, FRAME, screenshot.
-- Goal: localize why the screen is flat and $3F01-$3F03 stay $00.
local LOGPATH = "C:/Users/shrap/mequanes/rom/build/probe6.txt"
local log = io.open(LOGPATH, "w")
local function note(s)
  if log then log:write(s .. "\n"); log:flush() end
end

local W, H = 256, 240
local function shotColors(tag)
  local s = gui.gdscreenshot(false)
  local seen, n = {}, 0
  local firstc
  for y = 0, H - 1, 8 do
    for x = 0, W - 1, 8 do
      local p = 12 + (y * W + x) * 4
      local r, g, b = string.byte(s, p + 1), string.byte(s, p + 2), string.byte(s, p + 3)
      local key = r * 65536 + g * 256 + b
      if not firstc then firstc = string.format("%02X%02X%02X", r, g, b) end
      if not seen[key] then seen[key] = true; n = n + 1 end
    end
  end
  note(string.format("%s: %d colors (first sampled=%s)", tag, n, tostring(firstc)))
end

-- run a bit so NMI/FRAME are live
for i = 1, 40 do emu.frameadvance() end

local f = memory.readbyte(0x0002)
note(string.format("FRAME=$%02X (%d)", f, f))

-- palette $3F00-$3F03
local a,b,c,d = ppu.readbyte(0x3F00), ppu.readbyte(0x3F01), ppu.readbyte(0x3F02), ppu.readbyte(0x3F03)
note(string.format("PALRAM $3F00=%02X $3F01=%02X $3F02=%02X $3F03=%02X", a,b,c,d))

-- nametable $2000-$203F (first 2 rows): is it filled with $02/$03?
local nt = {}
local cnt = {}
for i = 0, 63 do
  local v = ppu.readbyte(0x2000 + i)
  nt[#nt+1] = string.format("%02X", v)
  cnt[v] = (cnt[v] or 0) + 1
end
note("NT $2000-$203F: " .. table.concat(nt, " "))
local desc = {}
for v, k in pairs(cnt) do desc[#desc+1] = string.format("$%02X x%d", v, k) end
table.sort(desc)
note("NT value histogram (64 bytes): " .. table.concat(desc, ", "))

-- CHR pattern tiles 0-3 at $0000-$003F
local chr = {}
for i = 0, 63 do
  chr[#chr+1] = string.format("%02X", ppu.readbyte(0x0000 + i))
end
note("CHR tiles0-3 ($0000-$003F):")
for t = 0, 3 do
  local row = {}
  for r = 0, 7 do
    local lo = ppu.readbyte(0x0000 + t*16 + r*2)
    local hi = ppu.readbyte(0x0000 + t*16 + r*2 + 1)
    row[#row+1] = string.format("%02X/%02X", lo, hi)
  end
  note(string.format("  tile%d: %s", t, table.concat(row, " ")))
end

shotColors("screen t=40")
note("probe6: done")
if log then log:close() end