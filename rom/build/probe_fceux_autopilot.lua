-- probe_fceux_autopilot.lua: verify the scroll stage is playable on FCEUX's real
-- PPU using the terrain-aware autopilot (Lua port of tools/eve_autopilot.py).
-- The old probe's feedback-jump got STUCK at the col-12 pit; this reads the
-- actual terrain (SCRL_PX + the ROM's HILL_PAT) and jumps it reliably, then runs
-- the full trail to the treasure.  Flow: title -> hub -> scroll -> autopilot.
-- A/B UPPERCASE, dirs/start lowercase; joypad re-asserted every frame.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_autopilot.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end

-- the ROM's HILL_PAT (Lua tables are 1-indexed); value 5 == a pit column
local HILL_PAT = {0,0,0,0,0,0,1,2,2,1,0,0,0,5,5,0}
-- ZP state (verified live): GAME_STATE $0F, P_GR $13, SCRL_PX $53/$54,
-- E_LX $5C, E_DEAD $5D, TRG_GOT $61, EVE_HP $19
local GS, P_GR, SCRL_LO, SCRL_HI, E_LX, E_DEAD, TRG, HP = 0x0F, 0x13, 0x53, 0x54, 0x5C, 0x5D, 0x61, 0x19

local function px16() return memory.readbyte(SCRL_LO) + memory.readbyte(SCRL_HI) * 256 end

-- port of eve_autopilot.decide(): terrain-ahead pit-jump + enemy whip
local function autopilot()
  local px = px16()
  local grounded = memory.readbyte(P_GR) == 1
  local ex = memory.readbyte(E_LX)
  local edead = memory.readbyte(E_DEAD) >= 1
  local col = math.floor(px / 8)
  local pit_idx = 99
  for k = 1, 3 do
    if HILL_PAT[((col + k) % 16) + 1] == 5 then pit_idx = k break end
  end
  if grounded then
    if pit_idx == 1 or pit_idx == 2 then return { right = true, A = true } end
    local erel = (ex - px) / 64.0
    if (not edead) and erel >= 0.0 and erel <= 0.8 then return { right = true, B = true } end
  end
  return { right = true }
end

-- enter: title -> hub -> scroll
for i = 1, 30 do emu.frameadvance() end
for i = 1, 8 do joypad.set(1, { start = true }) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 8 do emu.frameadvance() end
note("HUB GS=" .. memory.readbyte(GS) .. " (expect 2)")
for i = 1, 8 do joypad.set(1, { up = true }) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 30 do emu.frameadvance() end
note("SCROLL GS=" .. memory.readbyte(GS) .. " (expect 5)")

-- autopilot the full trail to the treasure
local cleared = false
for i = 1, 500 do
  joypad.set(1, autopilot())
  emu.frameadvance()
  local gs = memory.readbyte(GS)
  if i % 50 == 0 then note("f" .. i .. " GS=" .. gs .. " px=" .. px16() .. " hp=" .. memory.readbyte(HP)) end
  if gs ~= 5 then
    cleared = (memory.readbyte(TRG) == 1)
    note("LEFT STAGE f" .. i .. " GS=" .. gs .. " TRG_GOT=" .. memory.readbyte(TRG))
    break
  end
end
note("RESULT cleared_stage=" .. tostring(cleared) .. " final px=" .. px16()
     .. " hp=" .. memory.readbyte(HP) .. " TRG_GOT=" .. memory.readbyte(TRG))
note("done")
log:close()
os.exit()