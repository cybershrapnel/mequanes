-- probe_fceux_agent.lua: FCEUX verification of the trained neuroevolution agent.
-- Runs the saved MLP (eve_agent_net.lua) on FCEUX's real PPU.  Each frame: read
-- the structured state (ZP), compute the 14-dim observation mirroring
-- tools/eve_env.py observe() EXACTLY (same addresses, same unsigned reads, same
-- formulas), run the net forward (tanh), argmax -> action, set the joypad.
-- Confirms the net that cleared in the sim also clears on accurate hardware.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_agent.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end

local net = dofile(OUT .. "eve_agent_net.lua")

-- numerically-safe tanh (Lua 5.1 lacks math.tanh); clamp at +-20 (tanh(20)~1)
local function tanh(x)
  if x > 20 then return 1 end
  if x < -20 then return -1 end
  local e = math.exp(2 * x)
  return (e - 1) / (e + 1)
end

-- ZP addresses (mirror tools/eve_env.py)
local P_VY, P_GR, P_Y = 0x12, 0x13, 0x11
local SCRL_LO, SCRL_HI = 0x53, 0x54
local E_LX, E_DEAD = 0x5C, 0x5D
local GS, TRG, HP = 0x0F, 0x61, 0x19
local HILL_PAT = {0,0,0,0,0,0,1,2,2,1,0,0,0,5,5,0}  -- Lua 1-indexed

-- action index (0-5) -> joypad table (mirror eve_env.ACTIONS, 1-indexed here)
local ACTION_PAD = {
  {},                    -- [1] action 0: hold/none
  {right=true},          -- [2] action 1: RIGHT
  {right=true, A=true},  -- [3] action 2: RIGHT|A (jump)
  {A=true},              -- [4] action 3: A (jump in place)
  {right=true, B=true},  -- [5] action 4: RIGHT|B (whip)
  {left=true},           -- [6] action 5: LEFT
}

local function px16()
  return memory.readbyte(SCRL_LO) + memory.readbyte(SCRL_HI) * 256
end

-- mirror of eve_env.EveScrollEnv.observe() (14-dim, Lua 1-indexed)
local function observe()
  local px = px16()
  local col = math.floor(px / 8)
  local ex = memory.readbyte(E_LX)
  local obs = {}
  obs[1] = memory.readbyte(P_VY) / 8.0
  obs[2] = memory.readbyte(P_GR) ~= 0 and 1.0 or 0.0
  obs[3] = (memory.readbyte(P_Y) - 192) / 32.0
  obs[4] = px / 768.0
  obs[5] = (ex - px) / 64.0
  obs[6] = memory.readbyte(E_DEAD) ~= 0 and 1.0 or 0.0
  for k = 0, 7 do
    obs[7 + k] = HILL_PAT[((col + k) % 16) + 1] / 5.0
  end
  return obs
end

-- forward(net): hidden 10 = tanh(w1*obs+b1), out 6 = tanh(w2*hid+b2)
local function forward(obs)
  local hid = {}
  for i = 1, 10 do
    local row = net.w1[i]
    local s = 0
    for j = 1, 14 do s = s + row[j] * obs[j] end
    hid[i] = tanh(s + net.b1[i])
  end
  local outv = {}
  for i = 1, 6 do
    local row = net.w2[i]
    local s = 0
    for j = 1, 10 do s = s + row[j] * hid[j] end
    outv[i] = tanh(s + net.b2[i])
  end
  return outv
end

local function argmax(outv)          -- returns 0-indexed action
  local bi, best = 1, outv[1]
  for i = 2, 6 do
    if outv[i] > best then best, bi = outv[i], i end
  end
  return bi - 1
end

-- enter: title -> hub -> scroll
for i = 1, 30 do emu.frameadvance() end
for i = 1, 8 do joypad.set(1, {start=true}) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 8 do emu.frameadvance() end
note("HUB GS=" .. memory.readbyte(GS) .. " (expect 2)")
for i = 1, 8 do joypad.set(1, {up=true}) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 30 do emu.frameadvance() end
note("SCROLL GS=" .. memory.readbyte(GS) .. " (expect 5)")

-- run the trained net's argmax policy
local cleared = false
for i = 1, 400 do
  local outv = forward(observe())
  local a = argmax(outv)
  joypad.set(1, ACTION_PAD[a + 1])
  emu.frameadvance()
  local gs = memory.readbyte(GS)
  if i % 50 == 0 then
    note("f" .. i .. " GS=" .. gs .. " px=" .. px16() .. " hp=" .. memory.readbyte(HP))
  end
  if gs ~= 5 then
    cleared = (memory.readbyte(TRG) == 1)
    note("LEFT STAGE f" .. i .. " GS=" .. gs .. " TRG_GOT=" .. memory.readbyte(TRG))
    break
  end
end
note("RESULT cleared_stage=" .. tostring(cleared) .. " hp=" .. memory.readbyte(HP)
     .. " TRG_GOT=" .. memory.readbyte(TRG))
note("done")
log:close()
os.exit()