-- probe_stage.lua: win0 variant (flags at spawn) -> L1 instant win ->
-- "STAGE 2" interlude (state 4).  Screenshot the card; do NOT press START
-- (it skips the interlude).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_stage.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local function state() return rd(0x0308) end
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
for i = 1, 200 do
  emu.frameadvance()
  f = f + 1
  if state() == 4 then break end
end
note(string.format("interlude f=%d state=%d level=%d dtick=%d",
     f, state(), rd(0x0310), rd(0x000A)))
for i = 1, 10 do emu.frameadvance() f = f + 1 end
note(string.format("dump target state=%d", state()))
local ok, err = pcall(function()
  local file = io.open(OUT .. "fb_stage.raw", "wb")
  if file then file:write(gui.gdscreenshot(true)) file:close() end
end)
note("dump: " .. (ok and "ok" or tostring(err)))
log:close()
os.exit()