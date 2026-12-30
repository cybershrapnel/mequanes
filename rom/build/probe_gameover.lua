-- probe_gameover.lua: force GAME OVER (walk right into the pit / enemy x3)
-- and verify draw_over renders in FCEUX (rule 10: both nametables).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_gameover.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local function state() return rd(0x0308) end
local function frame() return emu.framecount() end

local f = 0
-- boot -> title
for i = 1, 30 do emu.frameadvance() f = f + 1 end
note(string.format("title f=%d state=%d", f, state()))
-- START -> PLAY
for i = 1, 90 do
  joypad.set(1, {start=true})
  emu.frameadvance()
  f = f + 1
  if state() == 1 then break end
end
joypad.set(1, {})
note(string.format("PLAY f=%d state=%d lives=%d", f, state(), rd(0x0301)))
-- hold RIGHT: walk into the pit / enemy until game over
local last_lives = rd(0x0301)
for i = 1, 3000 do
  joypad.set(1, {right=true})
  emu.frameadvance()
  f = f + 1
  local lv = rd(0x0301)
  if lv ~= last_lives then
    note(string.format("f=%d LIVES %d -> %d (state=%d)", f, last_lives, lv, state()))
    last_lives = lv
  end
  if state() == 2 then break end
end
note(string.format("GAME OVER f=%d state=%d lives=%d", f, state(), rd(0x0301)))
step_settle = 30
for i = 1, step_settle do emu.frameadvance() f = f + 1 end
local ok, err = pcall(function()
  local file = io.open(OUT .. "fb_gameover.raw", "wb")
  if file then file:write(gui.gdscreenshot(true)) file:close() end
end)
note(string.format("dump fb_gameover.raw: %s (state=%d)", ok and "ok" or tostring(err), state()))
log:close()
os.exit()