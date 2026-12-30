-- probe7: is the BACKGROUND RENDERER drawing the nametable at all?
-- Sets distinctive palette colors via the proven-working $2006/$2007 Lua path,
-- then screenshots. If the $02/$03 nametable pattern appears in those colors,
-- the renderer works and the only problem is the ROM's palette writes not landing.
-- Also explicitly toggles PPUMASK to test whether rendering was off.
local LOGPATH = "C:/Users/shrap/mequanes/rom/build/probe7.txt"
local log = io.open(LOGPATH, "w")
local function note(s) if log then log:write(s .. "\n"); log:flush() end end

local W, H = 256, 240
local function shotFull(tag)
  local s = gui.gdscreenshot(false)
  local seen, n = {}, 0
  for y = 0, H - 1, 2 do
    for x = 0, W - 1, 2 do
      local p = 12 + (y * W + x) * 4
      local r, g, b = string.byte(s, p + 1), string.byte(s, p + 2), string.byte(s, p + 3)
      local key = r * 65536 + g * 256 + b
      if not seen[key] then seen[key] = true; n = n + 1 end
    end
  end
  local function px(x, y)
    local p = 12 + (y * W + x) * 4
    return string.format("(%d,%d)=%02X%02X%02X", x, y,
      string.byte(s, p + 1), string.byte(s, p + 2), string.byte(s, p + 3))
  end
  note(string.format("%s: %d colors | %s %s %s %s %s", tag, n,
    px(4, 2), px(4, 6), px(4, 10), px(4, 14), px(100, 40)))
end

for i = 1, 40 do emu.frameadvance() end
shotFull("baseline (ROM state)")

-- distinctive palette via $2006/$2007 (CPU-bus writes, proven in probe4)
local function palset(addr, val)
  memory.writebyte(0x2006, math.floor(addr / 256))
  memory.writebyte(0x2006, addr % 256)
  memory.writebyte(0x2007, val)
end
palset(0x3F00, 0x27)  -- backdrop -> bright
palset(0x3F01, 0x16)  -- color1 -> green
palset(0x3F02, 0x07)  -- color2 -> cyan
palset(0x3F03, 0x2A)  -- color3 -> magenta
note(string.format("palette set: $3F00=%02X $3F01=%02X $3F02=%02X $3F03=%02X",
  ppu.readbyte(0x3F00), ppu.readbyte(0x3F01), ppu.readbyte(0x3F02), ppu.readbyte(0x3F03)))

for i = 1, 2 do emu.frameadvance() end
shotFull("after palette set")

-- explicitly force rendering on, in case PPUMASK was left at $00
memory.writebyte(0x2001, 0x1E)
for i = 1, 2 do emu.frameadvance() end
shotFull("after PPUMASK=$1E forced")

note("probe7: done")
if log then log:close() end