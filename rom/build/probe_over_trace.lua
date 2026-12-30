-- probe_over_trace.lua — per-frame state trajectory around the game-over screen.
-- D) crash until state=2, then:
--   T1) hold START 25f (longer than the 15f lockout)
--   T2) release 25f
--   T3) fresh START press 10f
--   T4) release 15f
-- Logs $0308 (GAME_STATE) every frame.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_over_trace.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local function state() return rd(0x0308) end

local f = 0
local function crash()
  local py = rd(0x0303)
  local tmin, ty = 999, nil
  for i = 0, 2 do
    local ox = rd(0x0207 + i * 4)
    local oy = rd(0x0204 + i * 4)
    if ox >= 16 and ox <= 220 and ox < tmin then tmin, ty = ox, oy end
  end
  if not ty then return nil end
  if py < ty - 4 then return { down = true }
  elseif py > ty + 4 then return { up = true } end
  return nil
end

-- boot -> PLAY
for i = 1, 40 do joypad.set(1, {}); emu.frameadvance(); f = f + 1 end
for i = 1, 10 do joypad.set(1, {start=true}); emu.frameadvance(); f = f + 1 end
for i = 1, 10 do joypad.set(1, {}); emu.frameadvance(); f = f + 1 end
note("in play: state=" .. state())

-- crash until game over
local guard = 0
while state() ~= 2 and guard < 1500 do
  joypad.set(1, crash() or {})
  emu.frameadvance()
  f = f + 1
  guard = guard + 1
end
note("game over at f=" .. f .. " state=" .. state() .. " score=" .. rd(0x0300))

-- T1: hold START 25 frames
for i = 1, 25 do
  joypad.set(1, {start=true})
  emu.frameadvance()
  f = f + 1
  note(string.format("T1 f=%d +%d state=%d st9=%d dtick=%d score=%d lives=%d obs0x=%d", f, i, state(), rd(0x0309), rd(0x030A), rd(0x0300), rd(0x0301), rd(0x0304)))
end
-- T2: release 25 frames
for i = 1, 25 do
  joypad.set(1, {})
  emu.frameadvance()
  f = f + 1
  note(string.format("T2 f=%d +%d state=%d st9=%d dtick=%d", f, i, state(), rd(0x0309), rd(0x030A)))
end
-- T3: fresh press 10 frames
for i = 1, 10 do
  joypad.set(1, {start=true})
  emu.frameadvance()
  f = f + 1
  note(string.format("T3 f=%d +%d state=%d st9=%d dtick=%d score=%d", f, i, state(), rd(0x0309), rd(0x030A), rd(0x0300)))
end
-- T4: release 15 frames
for i = 1, 15 do
  joypad.set(1, {})
  emu.frameadvance()
  f = f + 1
  note(string.format("T4 f=%d +%d state=%d", f, i, state()))
end
note("DONE TRACE")
log:close()
os.exit()
