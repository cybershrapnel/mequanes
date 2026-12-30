-- probe_win0.lua: win0 variant (flag at spawn) -> instant WIN -> draw_win.
-- Verifies the WIN screen renders in FCEUX (rule 10: both nametables).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_win0.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local function state() return rd(0x0308) end
local function frame() return emu.framecount() end

local f = 0
local function step(n, btn)
  for i = 1, n do
    if btn then joypad.set(1, btn) else joypad.set(1, {}) end
    emu.frameadvance()
    f = f + 1
  end
end

step(20, nil)
-- hold START until PLAY
for i = 1, 90 do
  joypad.set(1, {start=true})
  emu.frameadvance()
  f = f + 1
  if state() == 1 then break end
end
joypad.set(1, {})
note(string.format("PLAY at f=%d state=%d", f, state()))
-- flag at spawn: WIN fires within a few frames per level; interludes are
-- skipped by holding START (release the moment WIN appears, or _end_tick's
-- post-lockout START would bounce us back to the title).
for i = 1, 120 do
  joypad.set(1, {start=true})
  emu.frameadvance()
  f = f + 1
  if state() == 3 then break end
end
joypad.set(1, {})
note(string.format("WIN state at f=%d (state=%d)", f, state()))
step(30, nil)
local ok, err = pcall(function()
  local file = io.open(OUT .. "fb_win0.raw", "wb")
  if file then file:write(gui.gdscreenshot(true)) file:close() end
end)
note(string.format("dump fb_win0.raw: %s (state=%d)", ok and "ok" or tostring(err), state()))
log:close()
os.exit()