-- probe_title_flow.lua — verify the merged title/game/end-screen state machine.
--   $0308 = GAME_STATE (0=TITLE 1=PLAY 2=OVER 3=WIN)
-- Robust pattern: HOLD the button until the state changes (the 15-frame START
-- lockout makes hold-through safe), instead of fixed-length presses that can
-- race the lockout expiry.
-- Phases:
--   A) boot            -> TITLE; dump fb_title.raw
--   B) hold START      -> PLAY; mirrors score=0 lives=3 over=0 playerY=120
--   C) UP/DOWN         -> player controls
--   D) crash AI        -> GAME OVER; dump fb_over.raw
--   E) hold START      -> TITLE; dump fb_title2.raw
--   F) hold START      -> PLAY again (replayability)
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_title_flow.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local function state() return rd(0x0308) end

local f = 0
local results = {}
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
  note(string.format("[%s f=%d] TIMEOUT waiting for state=%d (stuck at %d)", tag, f, want, state()))
  joypad.set(1, {})
  return false
end
local function dump(path)
  local ok, err = pcall(function()
    local file = io.open(path, "wb")
    if file then file:write(gui.gdscreenshot(true)) file:close() note("dumped " .. path) end
  end)
  if not ok then note("dump failed: " .. tostring(err)) end
end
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

-- ============ A) boot -> TITLE ============
step(40, nil)
results.A = (state() == 0)
note(string.format("[A boot f=%d] state=%d (expect 0=TITLE) -> %s", f, state(), tostring(results.A)))
dump(OUT .. "fb_title.raw")

-- ============ B) START -> PLAY ============
results.B = hold_until(1, 120, "B start")
note(string.format("[B f=%d] state=%d score=%d lives=%d over=%d playerY=%d (expect 1/0/3/0/120)",
  f, state(), rd(0x0300), rd(0x0301), rd(0x0302), rd(0x0303)))
step(10, nil)
results.B = results.B and rd(0x0300) == 0 and rd(0x0301) == 3 and rd(0x0303) == 120
note(string.format("[B check] mirrors sane: %s", tostring(results.B)))
dump(OUT .. "fb_play.raw")

-- ============ C) controls ============
local y0 = rd(0x0303)
step(30, {up=true})
local y1 = rd(0x0303)
results.C1 = (y1 < y0)
note(string.format("[C up30 f=%d] playerY %d -> %d (decreased: %s)", f, y0, y1, tostring(results.C1)))
step(40, {down=true})
local y2 = rd(0x0303)
results.C2 = (y2 > y1)
note(string.format("[C down40 f=%d] playerY %d -> %d (increased: %s)", f, y1, y2, tostring(results.C2)))

-- ============ D) crash until GAME OVER ============
local d0 = f
local got_over = false
while f - d0 < 1600 do
  joypad.set(1, crash() or {})
  emu.frameadvance()
  f = f + 1
  if state() == 2 then got_over = true; break end
end
results.D = got_over
note(string.format("[D gameover f=%d] state=%d (expect 2=OVER, got it: %s) score=%d lives=%d over=%d",
  f, state(), tostring(results.D), rd(0x0300), rd(0x0301), rd(0x0302)))
step(20, nil)   -- settle: the transition frame renders mid-switch; the real
                -- OVER screen appears on the following frames
note(string.format("[D settled f=%d] state=%d", f, state()))
dump(OUT .. "fb_over.raw")

-- ============ E) START -> TITLE ============
results.E = hold_until(0, 150, "E toTitle")
step(30, nil)   -- settle: _clr_mir zeroes $0308 before draw_title finishes
note(string.format("[E f=%d] state=%d (expect 0=TITLE)", f, state()))
dump(OUT .. "fb_title2.raw")

-- ============ F) START -> PLAY again ============
results.F = hold_until(1, 150, "F replay")
note(string.format("[F f=%d] state=%d (expect 1=PLAY) score=%d lives=%d playerY=%d",
  f, state(), rd(0x0300), rd(0x0301), rd(0x0303)))

local allok = results.A and results.B and results.C1 and results.C2 and results.D and results.E and results.F
note(string.format("RESULTS A=%s B=%s C=%s/%s D=%s E=%s F=%s",
  tostring(results.A), tostring(results.B), tostring(results.C1), tostring(results.C2),
  tostring(results.D), tostring(results.E), tostring(results.F)))
note(allok and "DONE: FLOW VERIFIED" or "DONE: FLOW FAILED")
log:close()
os.exit()
