-- probe_runner_diag.lua — per-frame obstacle-position sampler.
-- The speed-probe heartbeat showed obstacle X frozen across 200-frame
-- samples while the score climbed.  This samples EVERY frame and flags any
-- obstacle whose X stays constant for 60+ frames (a real freeze — X should
-- change every frame: -SPEED while moving, or ->248 on respawn).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_runner_diag.txt", "w")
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

-- per-obstacle stall tracking: X address, last X, const-run length
local obsX = { 0x0304, 0x020B, 0x020F }   -- obs0/1/2 X
local lastX, run, stalls = { -1, -1, -1 }, { 0, 0, 0 }, 0
local f = 0
while f < 2000 do
  joypad.set(1, steer() or {})
  emu.frameadvance()
  f = f + 1
  for i = 1, 3 do
    local x = rd(obsX[i])
    if x == lastX[i] then
      run[i] = run[i] + 1
      if run[i] == 60 then
        stalls = stalls + 1
        note(string.format("STALL#%d f=%d obs%d X=%d frozen 60f  (score=%d spd=%d py=%d)",
          stalls, f, i - 1, x, score(), rd(0x0306), rd(0x0303)))
      end
    else
      run[i] = 0
      lastX[i] = x
    end
  end
  if f % 20 == 0 then
    note(string.format("f=%4d sc=%3d lv=%d ov=%d spd=%d py=%3d " ..
      "o0=(%3d,%3d) o1=(%3d,%3d) o2=(%3d,%3d)", f, score(), rd(0x0301), over(),
      rd(0x0306), rd(0x0303),
      rd(0x0304), rd(0x0305), rd(0x020B), rd(0x0208), rd(0x020F), rd(0x020C)))
  end
  if over() == 1 then note("GAME OVER f=" .. f); break end
end
note("DONE diag, stall events=" .. stalls)
log:close()
os.exit()