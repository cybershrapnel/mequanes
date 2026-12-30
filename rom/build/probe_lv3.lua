-- probe_lv3.lua: level-2-first variant -> screenshot the zigzag field.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_lv3.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local f = 0
for i = 1, 30 do emu.frameadvance() f = f + 1 end
for i = 1, 90 do
  joypad.set(1, {start=true})
  emu.frameadvance()
  f = f + 1
  if memory.readbyte(0x0308) == 1 then break end
end
joypad.set(1, {})
for i = 1, 30 do emu.frameadvance() f = f + 1 end
note(string.format("state=%d level=%d f=%d", memory.readbyte(0x0308), memory.readbyte(0x0310), f))
local ok, err = pcall(function()
  local file = io.open(OUT .. "fb_lv3.raw", "wb")
  if file then file:write(gui.gdscreenshot(true)) file:close() end
end)
note("dump: " .. (ok and "ok" or tostring(err)))
log:close()
os.exit()
