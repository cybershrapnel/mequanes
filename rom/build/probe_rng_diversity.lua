-- probe_rng_diversity.lua — verify the RNG fold in-game.
-- Logs every obstacle spawn (lane = OBSY at the X->248 respawn transition)
-- in draw order.  Expected (sim-verified, seed $5A, fold R^(R>>3)):
--   first 20 lanes: 216 152 208 240 0 32 120 88 104 200 32 160 80 208 200
--                   136 56 248 112 144
-- A hit also respawns (consuming draws), so sequence comparison is only
-- valid up to the first hit — the probe tracks lives for that reason.
-- Post-fold expectation: ~30 distinct lanes over the run (pre-fix: 16 max,
-- period-16 pattern locked).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_rng_diversity.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local function score() return rd(0x0300) + rd(0x0307) * 256 end
local function over()  return rd(0x0302) end

local function steer()
  local py = rd(0x0303)
  local tmin, ty = 999, nil
  for i = 0, 2 do
    local ox = rd(0x0207 + i * 4)
    local oy = rd(0x0204 + i * 4)
    if ox >= 16 and ox <= 220 and math.abs(oy - py) <= 20 and ox < tmin then
      tmin, ty = ox, oy
    end
  end
  if not ty then return nil end
  local target = ty + 28
  if target > 232 then target = ty - 28 end
  if target < 0 then target = ty + 28 end
  if py < target then return { down = true }
  elseif py > target then return { up = true } end
  return nil
end

local XA = { 0x0304, 0x020B, 0x020F }   -- obs0/1/2 X
local YA = { 0x0305, 0x0208, 0x020C }   -- obs0/1/2 Y
-- X becomes 248 ONLY via _respawn (dodge OR hit), so any 248-transition is
-- a spawn event; logging hits too keeps the draw sequence 1:1 with the sim.
local prevX = { rd(XA[1]), rd(XA[2]), rd(XA[3]) }
local spawns, lanes, everhit = {}, {}, false
local f = 0
while f < 1600 do
  joypad.set(1, steer() or {})
  emu.frameadvance()
  f = f + 1
  if rd(0x0301) < 3 then everhit = true end
  for i = 1, 3 do
    local x = rd(XA[i])
    if x == 248 and prevX[i] ~= 248 then
      local y = rd(YA[i])
      spawns[#spawns + 1] = string.format("f=%d obs%d lane=%d", f, i - 1, y)
      lanes[#lanes + 1] = y
    end
    prevX[i] = x
  end
  if over() == 1 then note("GAME OVER f=" .. f); break end
end
note("spawn events: " .. #spawns)
for _, s in ipairs(spawns) do note("  " .. s) end
local counts = {}
for _, y in ipairs(lanes) do counts[y] = (counts[y] or 0) + 1 end
local distinct, maxrep = 0, 0
for _, c in pairs(counts) do
  distinct = distinct + 1
  if c > maxrep then maxrep = c end
end
note(string.format("distinct lanes=%d (of 32)  max repeat per lane=%d  hits occurred=%s",
  distinct, maxrep, tostring(everhit)))
note("first 20 lanes: " .. table.concat((function()
  local t = {}
  for i = 1, math.min(20, #lanes) do t[i] = lanes[i] end
  return t
end)(), " "))
-- sim-verified expectation: clean LCG (5R+1 mod 256) + fold R^(R>>3),
-- seed $5A, 2 draws per respawn (lane then vy).  Every respawn (dodge OR
-- hit) consumes exactly 2 draws, so the logged sequence must match 1:1.
local EXPECT = {216, 152, 208, 240, 0, 32, 120, 88, 104, 200,
                32, 160, 80, 208, 200, 136, 56, 248, 112, 144}
local mism, nchk = 0, math.min(20, #lanes)
for i = 1, nchk do
  if lanes[i] ~= EXPECT[i] then mism = mism + 1 end
end
note(string.format("sequence vs sim (first %d): %s", nchk,
  mism == 0 and "EXACT MATCH" or (mism .. " MISMATCHES")))
note((mism == 0 and distinct >= 24 and maxrep <= 4) and "DONE: RNG VERIFIED"
  or "DONE: RNG problem — inspect above")
log:close()
os.exit()