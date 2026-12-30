-- probe_sound.lua: verify APU sfx fire (jump ~525 Hz, coin ~990 Hz) via
-- sound.get() — volume>0 <=> playing.  Walk right over coin 1, then jump.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_sound.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local function state() return rd(0x0308) end
local function frame() return emu.framecount() end
local function sq1()
  local ok, r = pcall(function()
    local s = sound.get().rp2a03.square1
    return { v = s.volume, f = s.frequency }
  end)
  if ok and r then return r.v, r.f end
  return nil, nil
end

local f = 0
for i = 1, 30 do emu.frameadvance() f = f + 1 end
for i = 1, 90 do
  joypad.set(1, {start=true})
  emu.frameadvance()
  f = f + 1
  if state() == 1 then break end
end
joypad.set(1, {})
note(string.format("PLAY f=%d state=%d", f, state()))

-- walk right over coin 1 (x32-39): sample sound every frame
local hits = {}
for i = 1, 30 do
  joypad.set(1, {right=true})
  emu.frameadvance()
  f = f + 1
  local v, fr = sq1()
  if v and v > 0 then
    table.insert(hits, string.format("f=%d walk vol=%d freq=%d", f, v, fr or -1))
  end
end
note("walk-phase sound hits:")
for _, h in ipairs(hits) do note("  " .. h) end
note(string.format("score after walk = %d (coin1 expected)", rd(0x0300)))

-- jump: A tap, then sample
joypad.set(1, {A=true})
emu.frameadvance()
f = f + 1
joypad.set(1, {})
hits = {}
for i = 1, 14 do
  emu.frameadvance()
  f = f + 1
  local v, fr = sq1()
  if v and v > 0 then
    table.insert(hits, string.format("f=%d jump vol=%d freq=%d", f, v, fr or -1))
  end
end
note("jump-phase sound hits:")
for _, h in ipairs(hits) do note("  " .. h) end
note(string.format("py after jump = %d (airborne expected)", rd(0x0303)))
note("done")
log:close()
os.exit()