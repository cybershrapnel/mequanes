-- probe8: per-frame watch: does the ROM's palette cycle write ANYTHING, anywhere?
local LOG = "C:/Users/shrap/mequanes/rom/build/probe8.txt"
local log = io.open(LOG, "w")
local function note(s) log:write(s .. "\n") log:flush() end

note("state at start: frame=" .. memory.readbyte(0x02)
  .. " ppuctrl=" .. string.format("%02X", memory.readbyte(0x2000))
  .. " ppumask=" .. string.format("%02X", memory.readbyte(0x2001)))

-- watch full palette $3F00-$3F1F and NT1 $0100-$01FF each frame
local lastPal = {}
local lastNt1 = {}
for a = 0x3F00, 0x3F1F do lastPal[a] = ppu.readbyte(a) end
for a = 0x0100, 0x01FF do lastNt1[a] = ppu.readbyte(a) end

local palChanges, nt1Changes = 0, 0
for i = 1, 130 do
  emu.frameadvance()
  local f = memory.readbyte(0x02)
  for a = 0x3F00, 0x3F1F do
    local v = ppu.readbyte(a)
    if v ~= lastPal[a] then
      note(string.format("frame=%d PAL %04X: %02X -> %02X", f, a, lastPal[a], v))
      lastPal[a] = v
      palChanges = palChanges + 1
    end
  end
  for a = 0x0100, 0x01FF do
    local v = ppu.readbyte(a)
    if v ~= lastNt1[a] then
      note(string.format("frame=%d NT1 %04X: %02X -> %02X", f, a, lastNt1[a], v))
      lastNt1[a] = v
      nt1Changes = nt1Changes + 1
    end
  end
end
note("palChanges=" .. palChanges .. " nt1Changes=" .. nt1Changes)

-- what does the screen actually show? sample a few pixels (same API as probe7)
local function px(x, y, s)
  local p = 12 + (y * 256 + x) * 4
  return string.format("(%d,%d)=%02X%02X%02X", x, y,
    string.byte(s, p + 1), string.byte(s, p + 2), string.byte(s, p + 3))
end
local s = gui.gdscreenshot(false)
note("pixels: " .. px(4, 2, s) .. " " .. px(4, 60, s) .. " " .. px(160, 100, s) .. " " .. px(300, 50, s))

-- final palette dump
local s = {}
for a = 0x3F00, 0x3F1F do s[#s+1] = string.format("%02X", ppu.readbyte(a)) end
note("final palRAM $3F00-$3F1F: " .. table.concat(s, " "))
log:close()