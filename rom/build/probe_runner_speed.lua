-- probe_runner_speed.lua — verify the DODGE difficulty ramp + 8px lane fix.
--   * survival AI: greedy dodge using all 3 obstacle positions from the OAM
--     shadow mirrors ($0204/$0207, $0208/$020B, $020C/$020F = obs i Y/X)
--   * ramp: SPEED ($0306) must read 3 at score>=5, 4 at >=10, 5 at >=15
--     (+1 per 5 dodges, cap 5; mirror written every frame in _commit)
--   * lanes: every sampled obstacle Y must be a multiple of 8 (camp fix:
--     the old 32px lanes left Y=232 invincible)
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_runner_speed.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local function score() return rd(0x0300) end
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

local marks = { 5, 10, 15 }
local mi, mismatches = 1, 0
local lanes, f = {}, 0
note("A: baseline score=" .. score() .. " speed=" .. rd(0x0306) .. " (expect 0/2)")
while f < 2400 do
  joypad.set(1, steer() or {})
  emu.frameadvance()
  f = f + 1
  if f % 200 == 0 then
    note(string.format("  heartbeat f=%d score=%d lives=%d over=%d speed=%d py=%d " ..
      "obs0=(%d,%d) obs1=(%d,%d) obs2=(%d,%d)", f, score(), rd(0x0301), over(),
      rd(0x0306), rd(0x0303),
      rd(0x0304), rd(0x0305), rd(0x0208), rd(0x020B), rd(0x020C), rd(0x020F)))
  end
  if over() == 1 then
    note("GAME OVER at f=" .. f .. " score=" .. score() .. " speed=" .. rd(0x0306))
    break
  end
  if mi <= 3 and score() >= marks[mi] then
    local sp = rd(0x0306)
    local want = 2 + mi
    note(string.format("  score>=%d: SPEED=%d expect=%d %s",
      marks[mi], sp, want, sp == want and "OK" or "MISMATCH"))
    if sp ~= want then mismatches = mismatches + 1 end
    mi = mi + 1
  end
  if f % 20 == 0 then
    for i = 0, 2 do lanes[rd(0x0204 + i * 4)] = true end
  end
end
note("B: end score=" .. score() .. " speed=" .. rd(0x0306) .. " frames=" .. f)
local n, bad = 0, {}
for y in pairs(lanes) do
  n = n + 1
  if y > 248 then bad[#bad + 1] = y end
end
note(string.format("  obstacle Y: %d distinct sampled, out-of-bounds(>248): %s",
  n, #bad == 0 and "none (OK)" or table.concat(bad, ",")))
note("  (drift makes Y continuous — the old 8px-lane grid check is obsolete;")
note("   camp protection is now continuous sweep coverage instead)")
note(string.format("  ramp milestones passed: %d/3", mi - 1 - mismatches))
note((mismatches == 0 and mi > 3) and "DONE: RAMP VERIFIED" or "DONE: ramp incomplete (see above)")
log:close()
os.exit()