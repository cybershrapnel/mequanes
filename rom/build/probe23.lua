-- probe23.lua: CHASE movement + eating verification under FCEUX.
-- Holds RIGHT (re-asserted every frame, per joypad.set semantics), then reads
-- game RAM: P_X ($000F), DOTS ($0311-$0312), SCORE ($0314-$0315),
-- GAME_OVER ($030E), WIN ($0313), enemy E_X/E_Y/E_DIR ($0303-$0307).
-- Expected (matches nesemu): settle -> P_X=16 DOTS=367 SCORE=10 GO=0 WIN=0;
-- after RIGHT 80f -> P_X=80 (col-11 wall), DOTS=359, SCORE=90, GO=0,
-- E_X<192 (enemy chased).  Dumps the framebuffer for pixcheck too.
-- NOTE: early frameadvance() calls can race FCEUX startup (first attempt as
-- probe19 settled-read mid-RESET: $FF RAM power-on + DOTS mid-count), hence
-- the long 30-frame settle; FCEUX RAM powers up NON-zero unlike nesemu.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe23.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end

for i = 1, 30 do emu.frameadvance() end
note("settled @fc=" .. emu.framecount() .. ": P_X=" .. memory.readbyte(0x000F)
     .. " DOTS=" .. memory.readbyte(0x0311)
     .. " SCORE=" .. memory.readbyte(0x0314)
     .. " GO=" .. memory.readbyte(0x030E)
     .. " WIN=" .. memory.readbyte(0x0313))

local function hold(t, n)
  for i = 1, n do
    joypad.set(1, t)
    emu.frameadvance()
  end
end

hold({ right = true }, 80)
note("after RIGHT 80f @fc=" .. emu.framecount() .. ":")
note("  P_X=" .. memory.readbyte(0x000F) .. " P_Y=" .. memory.readbyte(0x0010))
note("  DOTS=" .. memory.readbyte(0x0311) .. "," .. memory.readbyte(0x0312))
note("  SCORE=" .. memory.readbyte(0x0314) .. "," .. memory.readbyte(0x0315))
note("  GO=" .. memory.readbyte(0x030E) .. " WIN=" .. memory.readbyte(0x0313))
note("  E_X=" .. memory.readbyte(0x0303) .. " E_Y=" .. memory.readbyte(0x0304)
     .. " E_DIR=" .. memory.readbyte(0x0307))

local s = gui.gdscreenshot(true)
local f = io.open(OUT .. "fbemu.raw", "wb")
if f then f:write(s) f:close() note("fbemu.raw written") end
log:close()
os.exit()