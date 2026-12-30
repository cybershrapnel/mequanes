-- probe2: palette RAM dump + state, 120 frames in (same point as verify sample A)
local LOGPATH = "C:/Users/shrap/mequanes/rom/build/probe2.txt"
local log = io.open(LOGPATH, "w")
local function note(s)
  if log then log:write(s .. "\n"); log:flush() end
end

for i = 1, 120 do
  emu.frameadvance()
end

local frame = memory.readbyte(0x0002)
local ctrl = memory.readbyte(0x2000)
local mask = memory.readbyte(0x2001)
note(string.format("state: frame=%d ppuctrl=$%02X ppumask=$%02X", frame, ctrl, mask))

-- Palette RAM is CPU-readable at $3F00-$3F1F (mirrored to $3F20+ / $3000 range)
local pal = {}
for i = 0, 31 do
  pal[i] = memory.readbyte(0x3F00 + i)
end
for row = 0, 7 do
  local line = {}
  for col = 0, 3 do
    local idx = row * 4 + col
    line[#line + 1] = string.format("$%02X", pal[idx] or -1)
  end
  note(string.format("pal $3F%02X-$3F%02X: %s", row * 4, row * 4 + 3, table.concat(line, " ")))
end

-- Key entries the ROM rewrites every 32 frames:
note(string.format("backdrop $3F00=$%02X | cycle $3F01=$%02X $3F02=$%02X $3F03=$%02X",
  pal[0], pal[1], pal[2], pal[3]))
note(string.format("row for this frame: (frame>>5)&15 = %d", math.floor(frame / 32) % 16))

note("probe2: done")
if log then log:close() end