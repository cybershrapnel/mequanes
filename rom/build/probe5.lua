-- probe5: DIAGNOSTIC for patched ROM (WaitVBlank = rts).
-- Question: with the vblank wait removed, do the MAIN-loop palette writes
-- ($3F01-$3F03 via $2006/$2007) now land in real PALRAM?
--   YES -> the stall was WaitVBlank (vblank flag never observed set).
--   NO  -> CPU never reaches the writes; problem is elsewhere.
-- Also samples twice (40 frames apart) to see if the row index advances
-- (palette cycling), and counts screenshot colors at both samples.
local LOGPATH = "C:/Users/shrap/mequanes/rom/build/probe5.txt"
local log = io.open(LOGPATH, "w")
local function note(s)
  if log then log:write(s .. "\n"); log:flush() end
end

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
end

local function palDump(tag)
  local a, b, c, d = ppu.readbyte(0x3F00), ppu.readbyte(0x3F01),
                    ppu.readbyte(0x3F02), ppu.readbyte(0x3F03)
  note(string.format("%s: $3F00=%02X $3F01=%02X $3F02=%02X $3F03=%02X", tag, a, b, c, d))
end

-- sample 1: after 40 frames
for i = 1, 40 do emu.frameadvance() end
local f1 = memory.readbyte(0x0002)
note(string.format("t=40: FRAME=$%02X (%d)", f1, f1))
palDump("t=40 PALRAM")
shotColors("t=40 screen")

-- sample 2: after 40 more frames (row should advance if writes cycle)
for i = 1, 40 do emu.frameadvance() end
local f2 = memory.readbyte(0x0002)
note(string.format("t=80: FRAME=$%02X (%d)", f2, f2))
palDump("t=80 PALRAM")
shotColors("t=80 screen")

note("probe5: done")
if log then log:close() end