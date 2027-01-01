-- probe_defender_sound.lua — verify APU sfx fire under FCEUX via sound.get():
--   shoot ~881 Hz, kill ~658 Hz, hit ~200 Hz, game-over ~120 Hz.
-- volume>0 <=> playing; frequency in Hz.  nesemu can't verify audio (its APU is
-- a stub), so this is the actual-audio check.  The ship is blink-protected
-- during the shoot/kill phases so a stray natural bomb can't contaminate them.
-- ZP: P_X=$0F P_Y=$10 BUL_X=$11 BUL_Y=$12 BUL_ON=$13 ENE_ON=$14 ENE_Xv=$16
--     BOMB_X=$19 BOMB_Y=$1A BOMB_ON=$1B LIVES=$1C GSTATE=$1D BLINK=$21
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_defender_sound.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local function sq1()
  local ok, r = pcall(function()
    local s = sound.get().rp2a03.square1
    return { v = s.volume, f = s.frequency }
  end)
  if ok and r then return r.v, r.f end
  return nil, nil
end
local function sample(tag, n, hz)
  local mv, mf = 0, -1
  for i = 1, n do
    emu.frameadvance()
    local v, fr = sq1()
    if v and v > mv then mv = v; mf = fr or -1 end
  end
  note(string.format("%s expect ~%d Hz -> max vol=%d freq=%d %s",
    tag, hz, mv, mf, (mv > 0 and "OK" or "SILENT")))
end
local function kill_e1()
  memory.writebyte(0x11, rd(0x16))  -- BUL_X = ENE_Xv
  memory.writebyte(0x12, 40)        -- BUL_Y = E1 row
  memory.writebyte(0x13, 1)         -- BUL_ON = 1
end
local function hit_ship()
  memory.writebyte(0x21, 0)         -- BLINK = 0 (vulnerable)
  memory.writebyte(0x1B, 1)         -- BOMB_ON = 1
  memory.writebyte(0x19, rd(0x0F))  -- BOMB_X = P_X
  memory.writebyte(0x1A, rd(0x10))  -- BOMB_Y = P_Y
end

-- boot -> title -> play, then protect the ship for the shoot/kill phases
for i = 1, 30 do emu.frameadvance() end
for i = 1, 6 do joypad.set(1, {start=true}) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 5 do emu.frameadvance() end
memory.writebyte(0x21, 255)  -- BLINK: invincible until the forced hit
note(string.format("play: GSTATE=%d LIVES=%d E1on=%d", rd(0x1D), rd(0x1C), rd(0x14)))

-- 1) SHOOT (~881 Hz): hold A 3 frames, then sample
joypad.set(1, {A=true})
for i = 1, 3 do emu.frameadvance() end
joypad.set(1, {})
sample("shoot", 16, 881)
for i = 1, 20 do emu.frameadvance() end

-- 2) KILL (~658 Hz): force a kill, sample
kill_e1()
sample("kill", 16, 658)
for i = 1, 20 do emu.frameadvance() end

-- 3) HIT (~200 Hz): force a bomb hit, sample
hit_ship()
sample("hit", 16, 200)
note(string.format("  after hit: LIVES=%d (expect 2)", rd(0x1C)))
for i = 1, 20 do emu.frameadvance() end

-- 4) GAME OVER (~120 Hz): hit to LIVES 1, let it clear, final hit -> SfxOver
hit_ship()
for i = 1, 16 do emu.frameadvance() end
hit_ship()
sample("gameover", 26, 120)
note(string.format("  final: GSTATE=%d LIVES=%d (expect 1 / 0)", rd(0x1D), rd(0x1C)))

note("DONE DEFENDER SOUND PROBE")
log:close()
os.exit()