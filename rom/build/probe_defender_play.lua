-- probe_defender_play.lua — FCEUX gameplay verification for defender v8:
-- title -> play, both invaders oscillate, A fires, forced enemy-2 kill, then
-- a framebuffer dump AFTER the mid-frame RenderScore/RenderWave writes
-- (rule 9: T-latch corruption is only visible under FCEUX, never nesemu).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_defender_play.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
-- Defender ZP: BUL_X=$11 BUL_Y=$12 BUL_ON=$13 ENE_ON=$14 ENE_Xv=$16 SCORE=$18
--   LIVES=$1C GSTATE=$1D WAVE=$25 WCTIMER=$26 RESPAWN=$27
--   E2_Xv=$28 E2_ON=$2A E2_RT=$2B E2_EX=$2C E2_ET=$2E
local function st(tag)
  note(string.format(
    "%s GSTATE=%d E1(on=%d x=%3d) E2(on=%d x=%3d) SCORE=%d WAVE=%d LIVES=%d BUL(on=%d y=%3d) E2RT=%d E2ET=%d",
    tag, rd(0x1D), rd(0x14), rd(0x16), rd(0x2A), rd(0x28),
    rd(0x18), rd(0x25), rd(0x1C), rd(0x13), rd(0x12), rd(0x2B), rd(0x2E)))
end

-- 1) title screen settles
for i = 1, 30 do emu.frameadvance() end
st("title:")

-- 2) hold START: the edge fires on the first held frame -> RestartGame -> play
for i = 1, 5 do joypad.set(1, {start=true}) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 5 do emu.frameadvance() end
st("play :")

-- 3) both invaders must oscillate independently (E1 right, E2 left)
local x1a, x2a = rd(0x16), rd(0x28)
for i = 1, 20 do emu.frameadvance() end
note(string.format("osc  : E1 %d->%d  E2 %d->%d (both must move)", x1a, rd(0x16), x2a, rd(0x28)))

-- 4) A press fires the bullet (edge-detected in the NMI).
--    NOTE: this FCEUX's joypad.set wants UPPERCASE names — lowercase 'a'
--    is silently ignored (probe_input.lua: PAD_STATE stays 00 for 'a',
--    reads 80 for 'A').  Hold a few frames so the press definitely sticks.
for i = 1, 4 do joypad.set(1, {A=true}) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 3 do emu.frameadvance() end
st("fire :")

-- 5) force-kill enemy 2: reposition the bullet onto its row (nesdiag technique)
memory.writebyte(0x11, rd(0x28))   -- BUL_X = E2_Xv
memory.writebyte(0x12, 56)         -- BUL_Y = E2 row
memory.writebyte(0x13, 1)          -- BUL_ON = 1
emu.frameadvance()
st("killE2:")

-- 6) let the explosion + HUD writes run, then dump the framebuffer.
--    Rule-9 corruption would show as an all-black or banded screen.
for i = 1, 20 do emu.frameadvance() end
st("after:")
local ok, s = pcall(function() return gui.gdscreenshot(true) end)
if ok and s then
  local f = io.open(OUT .. "fbdef.raw", "wb")
  if f then f:write(s) f:close() note("fbdef.raw written len=" .. #s)
  else note("fbdef.raw WRITE FAILED") end
else
  note("gdscreenshot FAILED: " .. tostring(s))
end
note("DONE DEFENDER PLAY PROBE")
log:close()
os.exit()