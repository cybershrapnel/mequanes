-- probe24.lua: CHASE v7 APU verification via sound.get() (FCEUX only -
-- nesemu has no APU audio).  Three phases:
--   1) eat blip: hold RIGHT 12f, sample square1 every frame -> expect ~658 Hz
--   2) caught sting: pin the enemy on the player -> expect ~120 Hz
--   3) win jingle: restart, DOTS=*** eat one -> expect ~881 Hz then ~1316 Hz
-- sound.get() per-frame adds load - sampling is windowed to the events.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe24.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function sq1()
  local s = sound.get().rp2a03.square1
  return s.volume, s.frequency
end

for i = 1, 30 do emu.frameadvance() end
note("settled @fc=" .. emu.framecount())

-- phase 1: eat blip
for i = 1, 12 do
  joypad.set(1, { right = true })
  emu.frameadvance()
  local v, f = sq1()
  if v > 0 then
    note("EAT f=" .. emu.framecount() .. " vol=" .. v .. " hz=" .. math.floor(f))
  end
end
joypad.set(1, {})

-- phase 2: caught sting - pin the enemy on the player
local px = memory.readbyte(0x000F)
local py = memory.readbyte(0x0010)
memory.writebyte(0x0303, px + 2)
memory.writebyte(0x0304, py)
memory.writebyte(0x0307, 0)
for i = 1, 3 do emu.frameadvance() end
note("GO=" .. memory.readbyte(0x030E) .. " @fc=" .. emu.framecount())
for i = 1, 20 do
  emu.frameadvance()
  local v, f = sq1()
  if v > 0 then
    note("OVER f=" .. emu.framecount() .. " vol=" .. v .. " hz=" .. math.floor(f))
  end
end

-- phase 3: win jingle - restart, thin the dots, eat one
for i = 1, 10 do
  joypad.set(1, { start = true })
  emu.frameadvance()
end
joypad.set(1, {})
for i = 1, 5 do emu.frameadvance() end
note("restarted: GO=" .. memory.readbyte(0x030E)
     .. " WIN=" .. memory.readbyte(0x0313)
     .. " DOTS=" .. memory.readbyte(0x0311))
memory.writebyte(0x0311, 1)   -- DOTS_LO = 1 (one bite from victory)
memory.writebyte(0x0312, 0)
for i = 1, 8 do
  joypad.set(1, { right = true })
  emu.frameadvance()
end
joypad.set(1, {})
note("WIN=" .. memory.readbyte(0x0313)
     .. " SFX_SEQ=" .. memory.readbyte(0x031E)
     .. " SFX_T=" .. memory.readbyte(0x031F)
     .. " @fc=" .. emu.framecount())
for i = 1, 40 do
  emu.frameadvance()
  local v, f = sq1()
  if v > 0 then
    note("WIN f=" .. emu.framecount() .. " vol=" .. v .. " hz=" .. math.floor(f))
  end
end

log:close()
os.exit()