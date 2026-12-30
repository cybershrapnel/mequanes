-- probe_platform.lua — pixel-accurate FCEUX verification of the platformer.
--   $0308 = GAME_STATE (0=TITLE 1=PLAY 2=OVER 3=WIN)
-- Phases:
--   A) boot -> TITLE; dump fb_plat_title.raw
--   B) hold START -> PLAY; mirrors score=0 lives=3; dump fb_plat_game.raw
--   C) walk right + jump (A) ~40f; player should climb toward P1; dump fb_plat_jump.raw
--   D) log mirrors per phase; os.exit()
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_platform.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local function state() return rd(0x0308) end
local function mirrors(tag)
  note(string.format("[%s] state=%d score=%d lives=%d px=%d py=%d vy=%d gr=%d ex=%d eal=%d",
    tag, state(), rd(0x0300) + 256*rd(0x0307), rd(0x0301), rd(0x0304), rd(0x0303),
    rd(0x030E), rd(0x030F), rd(0x0305), rd(0x0306)))
end
local function dump(path)
  local ok, err = pcall(function()
    local file = io.open(path, "wb")
    if file then file:write(gui.gdscreenshot(true)) file:close() end
  end)
  note(string.format("dump %s: %s", path, ok and "ok" or tostring(err)))
end

local f = 0
local function step(n, btn)
  for i = 1, n do
    if btn then joypad.set(1, btn) else joypad.set(1, {}) end
    emu.frameadvance()
    f = f + 1
  end
end
local function hold_until(want, maxf, tag)
  for i = 1, maxf do
    joypad.set(1, {start=true})
    emu.frameadvance()
    f = f + 1
    if state() == want then
      note(string.format("[%s f=%d] reached state=%d after %d frames", tag, f, want, i))
      joypad.set(1, {})
      return true
    end
  end
  note(string.format("[%s f=%d] TIMEOUT state=%d (want %d)", tag, f, state(), want))
  joypad.set(1, {})
  return false
end

-- A) boot -> TITLE
step(30, nil)
mirrors("A title")
dump(OUT .. "fb_plat_title.raw")

-- B) START -> PLAY
hold_until(1, 90, "B play")
step(5, nil)
mirrors("B play+5")
dump(OUT .. "fb_plat_game.raw")

-- C) walk right 20f, then jump (A) and hold right 20f
step(20, {right=true})
mirrors("C walk")
step(1, {A=true})          -- A tap: jump
step(20, {right=true})     -- keep right through the arc
step(6, nil)
mirrors("C jump")
dump(OUT .. "fb_plat_jump.raw")

-- D) done
note(string.format("done f=%d final state=%d", f, state()))
log:close()
os.exit()