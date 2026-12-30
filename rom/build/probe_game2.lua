-- probe_game2.lua: verify CATCH v2 lives + game-over under FCEUX.
-- Reads the state mirrors ($0300=SCORE, $0301=LIVES, $0302=GAME_OVER).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_game2.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function score() return memory.readbyte(0x0300) end
local function lives() return memory.readbyte(0x0301) end
local function over()  return memory.readbyte(0x0302) end
local function px()    return memory.readbyte(0x0203) end

-- Phase A: move the player off the block path so every block is MISSED.
for i = 1, 40 do joypad.set(1, {left=true}); emu.frameadvance() end
note("A moved-left 40f: playerX=" .. px() .. " lives=" .. lives() .. " over=" .. over())
-- expect playerX ~80-83, lives=3, over=0

-- Phase B: idle; block 1 falls past the bottom -> 1 miss -> lives 3->2
for i = 1, 250 do emu.frameadvance() end
note("B idle 250f: lives=" .. lives() .. " score=" .. score() .. " over=" .. over())
-- expect lives=2, score=0, over=0

-- Phase C: keep idling -> 2 more misses -> lives 0 -> game over (freeze)
for i = 1, 600 do emu.frameadvance() end
note("C idle +600f: lives=" .. lives() .. " over=" .. over() .. " score=" .. score())
-- expect lives=0, over=1, score=0

log:close()
os.exit()