-- probe_win15.lua — verify the YOU WIN path on the WIN_SCORE=15 variant.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_win15.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local function state() return rd(0x0308) end

local f = 0
-- survival AI: greedy dodge using the OAM shadow mirrors
local function steer()
  local py = rd(0x0303)
  local tmin, ty = 999, nil
  for i = 0, 2 do
    local ox = rd(0x0207 + i * 4)
    local oy = rd(0x0204 + i * 4)
    if ox >= 16 and ox <= 220 and math.abs(oy - py) <= 20 and ox < tmin then
      tmin, ty = ox, oy
    end
  end
  if not ty then return nil end
  local target = ty + 28
  if target > 232 then target = ty - 28 end
  if target < 0 then target = ty + 28 end
  if py < target then return { down = true }
  elseif py > target then return { up = true } end
  return nil
end

-- boot -> PLAY (hold START until state=1)
local got_play = false
for i = 1, 150 do
  joypad.set(1, {start=true})
  emu.frameadvance()
  f = f + 1
  if state() == 1 then got_play = true; break end
end
joypad.set(1, {})
note(string.format("[boot->play f=%d] state=%d got=%s", f, state(), tostring(got_play)))

-- dodge until WIN (state=3)
local got_win = false
local guard = 0
while guard < 1600 do
  joypad.set(1, steer() or {})
  emu.frameadvance()
  f = f + 1
  guard = guard + 1
  if state() == 3 then got_win = true; break end
end
note(string.format("[win f=%d] state=%d (expect 3=WIN, got: %s) score=%d lives=%d",
  f, state(), tostring(got_win), rd(0x0300), rd(0x0301)))
-- settle, then dump
for i = 1, 20 do joypad.set(1, {}); emu.frameadvance(); f = f + 1 end
local ok, err = pcall(function()
  local file = io.open(OUT .. "fb_win15.raw", "wb")
  if file then file:write(gui.gdscreenshot(true)) file:close() note("dumped fb_win15.raw") end
end)
if not ok then note("dump failed: " .. tostring(err)) end

-- START -> back to title
local got_title = false
for i = 1, 150 do
  joypad.set(1, {start=true})
  emu.frameadvance()
  f = f + 1
  if state() == 0 then got_title = true; break end
end
joypad.set(1, {})
note(string.format("[win->title f=%d] state=%d got=%s", f, state(), tostring(got_title)))
note((got_win and got_title) and "DONE: WIN PATH VERIFIED" or "DONE: WIN PATH FAILED")
log:close()
os.exit()
