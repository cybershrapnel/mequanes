-- mequanes screen-mapper probe: full-screen color map + XBuf vs XBackBuf compare
-- Same invocation as verify.lua:
--   fceux64.exe -lua C:\Users\shrap\mequanes\rom\build\probe.lua C:\Users\shrap\mequanes\rom\build\hello.nes
local LOGPATH = "C:/Users/shrap/mequanes/rom/build/probe.txt"
local log = io.open(LOGPATH, "w")
local function note(s)
  if log then log:write(s .. "\n"); log:flush() end
end

note("probe: start")

-- Phase 1: same as verify's sample A point (120 frames).
for i = 1, 120 do
  emu.frameadvance()
end

local W, H = 256, 240

-- PPU state
local ok, mask = pcall(function() return memory.readbyte(0x2001) end)
local ok2, ctrl = pcall(function() return memory.readbyte(0x2000) end)
local ok3, frame = pcall(function() return memory.readbyte(0x0002) end)
note(string.format("state: PPUMASK=$%02X PPUCTRL=$%02X FRAME=%d",
  ok and mask or -1, ok2 and ctrl or -1, ok3 and frame or -1))

-- Correct GD parsing: 11-byte header, then [A,R,G,B]; R,G,B = bytes p+1,p+2,p+3
-- p = 12 + idx*4 (Lua 1-indexed).
local function grab(which)
  local s = gui.gdscreenshot(which)
  return s
end

-- Quantize to a char map: bucket each pixel into a color list.
local function mapbuf(s, tag)
  local colorOf, colors, n = {}, {}, 0
  local chars = {}
  for y = 0, H - 1, 8 do
    local line = {}
    for x = 0, W - 8, 8 do
      local p = 12 + (y * W + x) * 4
      local r, g, b = string.byte(s, p + 1), string.byte(s, p + 2), string.byte(s, p + 3)
      local key = r * 65536 + g * 256 + b
      if not colorOf[key] then
        n = n + 1
        colorOf[key] = n
        colors[n] = { r, g, b }
      end
      line[#line + 1] = colorOf[key]
    end
    chars[#chars + 1] = line
  end
  note(string.format("[%s] %d distinct colors", tag, n))
  for i = 1, math.min(n, 12) do
    local c = colors[i]
    note(string.format("  [%s] color#%d: (%d,%d,%d)", tag, i, c[1], c[2], c[3]))
  end
  -- render map: digit/letter per color id (1-9, A-Z, a-z)
  local function ch(i)
    if i <= 9 then return tostring(i) end
    i = i - 9
    if i <= 26 then return string.char(64 + i) end
    return "?"
  end
  for _, line in ipairs(chars) do
    local out = {}
    for _, id in ipairs(line) do out[#out + 1] = ch(id) end
    note("  " .. table.concat(out))
  end
end

local sBuf = grab(false)  -- XBuf
local sBack = grab(true)  -- XBackBuf
note(string.format("lengths: XBuf=%d XBackBuf=%d equal=%s",
  #sBuf, #sBack, tostring(sBuf == sBack)))
mapbuf(sBuf, "XBuf")
mapbuf(sBack, "XBackBuf")

-- Phase 2: 32 more frames (one full palette row step), re-sample XBuf.
for i = 1, 32 do
  emu.frameadvance()
end
local ok4, frame2 = pcall(function() return memory.readbyte(0x0002) end)
note(string.format("after +32 frames: FRAME=%d", ok4 and frame2 or -1))
mapbuf(grab(false), "XBuf+32")

note("probe: done")
if log then log:close() end