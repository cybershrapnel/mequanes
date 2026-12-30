-- probe_bs_level.lua — decode the level-load format empirically.
local OUT = "C:/Users/shrap/mequanes/re/"
local log = io.open(OUT .. "probe_bs_level.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end

-- Watch $CB (dirty/level) + capture the unpack result ($C0/$C1 pointer, work fields)
note("=== watching $CB/$CD/$C0/$C1 for 60 frames after boot ===")
local last_cb = -1
for i = 1, 60 do
  emu.frameadvance()
  local cb = rd(0xCB)
  if cb ~= last_cb then
    note(string.format("f%03d: $CB=%02X $CD=%02X ptr=$%02X%02X state05=%02X",
      i, cb, rd(0xCD), rd(0xC1), rd(0xC0), rd(0x05)))
    last_cb = cb
  end
end

note("=== first-unpack snapshot (pointer + work RAM fields) ===")
local c0, c1 = rd(0xC0), rd(0xC1)
local ptr = c0 + c1 * 256
-- mirror-normalize to PRG space for display
local prg = ptr
if ptr >= 0xC000 then prg = ptr - 0x4000 end
note(string.format("$C0=$%02X $C1=$%02X -> ptr=$%04X (PRG $%04X)", c0, c1, ptr, prg))
note(string.format("$C8=$%02X $C9=$%02X", rd(0xC8), rd(0xC9)))
note("work RAM: $073C=$%02X $073D=$%02X $0741=$%02X $0742=$%02X $0723=$%02X $0724=$%02X $0728=$%02X $0729=$%02X",
  rd(0x073C), rd(0x073D), rd(0x0741), rd(0x0742), rd(0x0723), rd(0x0724), rd(0x0728), rd(0x0729))
note("fixed init: $07B0=$%02X $07B1=$%02X $07B8=$%02X $07B9=$%02X $07A8=$%02X $07A9=$%02X $CC=$%02X $CA=$%02X",
  rd(0x07B0), rd(0x07B1), rd(0x07B8), rd(0x07B9), rd(0x07A8), rd(0x07A9), rd(0xCC), rd(0xCA))

note("=== record bytes at pointer (PRG, 16 bytes) ===")
local bytes = {}
for i = 0, 15 do
  local ok, v = pcall(function() return rd(prg + i) end)
  bytes[#bytes+1] = ok and string.format("%02X", v) or "??"
end
note("record: " .. table.concat(bytes, " "))

note("=== pointer table at runtime ($C58B + 2i, 20 words) ===")
for i = 0, 19 do
  local lo = rd(0xC58B + i*2)
  local hi = rd(0xC58C + i*2)
  note(string.format("  [%2d] $%02X%02X", i, hi, lo))
end

note("=== watch $CB/$CD/$05 for 500 more frames (level progression?) ===")
last_cb = rd(0xCB)
local last_st = rd(0x05)
for i = 1, 500 do
  emu.frameadvance()
  local cb, st = rd(0xCB), rd(0x05)
  if cb ~= last_cb or st ~= last_st then
    note(string.format("f+%03d: $CB=%02X $CD=%02X ptr=$%02X%02X state=%02X",
      i, cb, rd(0xCD), rd(0xC1), rd(0xC0), st))
    last_cb, last_st = cb, st
  end
end
note("DONE LEVEL PROBE")
log:close()
os.exit()