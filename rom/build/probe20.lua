-- probe20.lua: read nametable + palette RAM via ppu.readbyte (ground truth)
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe20.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end

for i = 1, 30 do emu.frameadvance() end
note("framecount=" .. emu.framecount())

local function hb(b) return string.format("%02X", b or 0) end

-- nametable 0 first 96 bytes (should be all 00 for test_solid)
local ok, err = pcall(function()
  local t = {}
  for i = 0, 95 do t[#t+1] = hb(ppu.readbyte(0x2000 + i)) end
  note("NT0[0..95]: " .. table.concat(t, " "))
end)
if not ok then note("NT FAILED: " .. tostring(err)) end

-- palette RAM $3F00-$3F1F
local ok2, err2 = pcall(function()
  local t = {}
  for i = 0, 31 do t[#t+1] = hb(ppu.readbyte(0x3F00 + i)) end
  note("PAL[3F00..1F]: " .. table.concat(t, " "))
end)
if not ok2 then note("PAL FAILED: " .. tostring(err2)) end

log:close()
os.exit()