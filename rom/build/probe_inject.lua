-- probe_inject.lua: verify controller input moves the sprite under FCEUX.
-- Reads the ROM's OAM buffer each phase ($0200 = sprite0 Y, $0203 = sprite0 X)
-- so the exact position is logged, no pixel analysis needed.  Buttons are
-- re-asserted every frameadvance (joypad.set applies to the next frame).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_inject.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function pos()
  return memory.readbyte(0x0203) .. "," .. memory.readbyte(0x0200)  -- x,y
end

for i = 1, 10 do emu.frameadvance() end
note("idle:         x,y = " .. pos())

local function hold(t, n)
  for i = 1, n do
    joypad.set(1, t)
    emu.frameadvance()
  end
end

hold({ right = true }, 30)
note("after RIGHT:  x,y = " .. pos())
local s = gui.gdscreenshot(true)
local f = io.open(OUT .. "fb_right.raw", "wb"); if f then f:write(s) f:close() end

hold({ left = true }, 30)
note("after LEFT:   x,y = " .. pos())

hold({ up = true }, 30)
note("after UP:     x,y = " .. pos())

hold({ down = true }, 30)
note("after DOWN:   x,y = " .. pos())

log:close()
os.exit()