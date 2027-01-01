-- probe_gameover.lua — force a game over under FCEUX and confirm the card
-- renders without T-latch corruption (RenderGameOver does mid-frame $2006
-- writes; nesemu can't model that, FCEUX can).
-- ZP: P_X=$0F P_Y=$10 BOMB_X=$19 BOMB_Y=$1A BOMB_ON=$1B LIVES=$1C GSTATE=$1D BLINK=$21
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_gameover.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end

for i = 1, 20 do emu.frameadvance() end
for i = 1, 5 do joypad.set(1, {start=true}) emu.frameadvance() end  -- title -> play
joypad.set(1, {})
for i = 1, 5 do emu.frameadvance() end
note(string.format("play:     GSTATE=%d LIVES=%d", rd(0x1D), rd(0x1C)))

-- force game over: 1 life left, bomb planted on the ship, vulnerable
memory.writebyte(0x1C, 1)        -- LIVES = 1
memory.writebyte(0x21, 0)        -- BLINK = 0
memory.writebyte(0x1B, 1)        -- BOMB_ON = 1
memory.writebyte(0x19, rd(0x0F)) -- BOMB_X = P_X
memory.writebyte(0x1A, rd(0x10)) -- BOMB_Y = P_Y
for i = 1, 3 do emu.frameadvance() end
note(string.format("gameover: GSTATE=%d LIVES=%d", rd(0x1D), rd(0x1C)))

local ok, s = pcall(function() return gui.gdscreenshot(true) end)
if ok and s then
  local f = io.open(OUT .. "fbgo.raw", "wb")
  if f then f:write(s) f:close() note("fbgo.raw written len=" .. #s)
  else note("fbgo.raw WRITE FAILED") end
else
  note("gdscreenshot FAILED: " .. tostring(s))
end
note("DONE GAMEOVER PROBE")
log:close()
os.exit()