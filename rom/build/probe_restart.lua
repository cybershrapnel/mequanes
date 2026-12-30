-- probe_restart.lua: verify restart-on-Start after game-over.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_restart.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function score() return memory.readbyte(0x0300) end
local function lives() return memory.readbyte(0x0301) end
local function over()  return memory.readbyte(0x0302) end
local function px()    return memory.readbyte(0x0203) end

-- Phase A: force game-over (move off-path, idle until 3 misses)
for i = 1, 40 do joypad.set(1,{left=true}); emu.frameadvance() end
for i = 1, 850 do emu.frameadvance() end
note("A game-over: lives=" .. lives() .. " over=" .. over() .. " score=" .. score())
-- expect lives=0, over=1

-- Phase B: press Start -> restart (full re-init)
for i = 1, 5 do joypad.set(1,{start=true}); emu.frameadvance() end
for i = 1, 40 do emu.frameadvance() end
note("B after Start: lives=" .. lives() .. " over=" .. over() .. " score=" .. score() .. " playerX=" .. px())
-- expect lives=3, over=0, score=0, playerX=120 (fresh game)

-- Phase C: confirm the game resumed (block falling again)
local by1 = memory.readbyte(0x0204)
for i = 1, 40 do emu.frameadvance() end
local by2 = memory.readbyte(0x0204)
note("C blockY " .. by1 .. " -> " .. by2 .. " over=" .. over())
-- expect by2 > by1 (block falling), over=0
log:close()
os.exit()