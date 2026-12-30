-- probe_game.lua: verify the CATCH game logic under FCEUX.
-- Reads the ROM's state mirrors ($0300=SCORE, OAM buffer for positions),
-- injects D-pad input, and logs each phase.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_game.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function score() return memory.readbyte(0x0300) end
local function px()    return memory.readbyte(0x0203) end  -- player X (sprite0)
local function by()    return memory.readbyte(0x0204) end  -- block Y  (sprite1)
local function bx()    return memory.readbyte(0x0207) end  -- block X  (sprite1)

-- Phase A: idle. The block starts aligned with the player (x=120), falls
-- 1px/frame, so it should reach the player's row (~y=200) and be caught.
for i = 1, 205 do emu.frameadvance() end
note("A idle 205f:      score=" .. score() .. " playerX=" .. px()
     .. " blockX=" .. bx() .. " blockY=" .. by())

-- Phase B: hold RIGHT — the player must move right.
for i = 1, 20 do joypad.set(1, {right=true}); emu.frameadvance() end
note("B after RIGHT 20f: playerX=" .. px())

-- Phase C: hold LEFT — the player must move back left.
for i = 1, 40 do joypad.set(1, {left=true}); emu.frameadvance() end
note("C after LEFT 40f:  playerX=" .. px())

-- Phase D: keep idling; the block keeps falling/respawning (score may rise
-- if a later block happens to land on the player, that's fine).
for i = 1, 60 do emu.frameadvance() end
note("D idle +60f:       score=" .. score() .. " blockX=" .. bx() .. " blockY=" .. by())

log:close()
os.exit()