-- probe_runner.lua — verify runner.nes "DODGE" gameplay on real-HW emulation (FCEUX).
-- Reads the state mirrors the ROM writes each frame (_commit):
--   $0300=SCORE  $0301=LIVES  $0302=GAME_OVER  $0303=PLAYER_Y  $0304=OBS0_X  $0305=OBS0_Y
-- Phases:
--   A) idle 30f          -> record baseline (score/lives/playerY/obs0X)
--   B) hold UP 40f       -> PLAYER_Y decreases (~1px/frame)
--   C) hold DOWN 60f     -> PLAYER_Y increases
--   D) idle 200f         -> obstacles drift left (obs0X decreases) + score climbs on dodges
--   E) steer into OBS0   -> hits drop lives (60f invuln between) -> GAME_OVER=***
--                           samples square1 volume after each hit (SfxHit ~200 Hz)
--   F) freeze check      -> mirrors stop updating (game-over skips _commit)
--      then Start        -> fresh game (lives=3, over=*** score=0, playerY=120)
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_runner.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local function score() return rd(0x0300) end
local function lives() return rd(0x0301) end
local function over()  return rd(0x0302) end
local function py()    return rd(0x0303) end
local function o0x()   return rd(0x0304) end
local function o0y()   return rd(0x0305) end

local f = 0
local function step(n, btn)
  for i = 1, n do
    if btn then joypad.set(1, btn) else joypad.set(1, {}) end
    emu.frameadvance()
    f = f + 1
  end
end
local function snap(tag)
  note(string.format("[%s f=%d] score=%d lives=%d over=%d playerY=%d obs0=(%d,%d)",
    tag, f, score(), lives(), over(), py(), o0x(), o0y()))
end
local function dump(fn, path)
  local file = io.open(path, "wb")
  if file then file:write(fn()) file:close() note("dumped " .. path) end
end

-- ============ A) baseline ============
step(30, nil)
snap("A idle30")
local a_score, a_lives, a_py = score(), lives(), py()
note(string.format("  baseline: score=%d lives=%d over=%d playerY=%d (expect 0/3/0/120)",
  a_score, a_lives, over(), a_py))

-- ============ B) hold UP 40f ============
step(40, {up=true})
snap("B up40")
local b_py = py()
note(string.format("  UP: playerY %d -> %d (decreased: %s)", a_py, b_py, tostring(b_py < a_py)))

-- ============ C) hold DOWN 60f ============
step(60, {down=true})
snap("C down60")
local c_py = py()
note(string.format("  DOWN: playerY %d -> %d (increased: %s)", b_py, c_py, tostring(c_py > b_py)))

-- ============ D) idle 200f: drift + dodges ============
local d_score0 = score()
for i = 1, 4 do
  step(50, nil)
  note(string.format("  D+%d  score=%d lives=%d obs0X=%d playerY=%d", i * 50, score(), lives(), o0x(), py()))
end
snap("D idle200")
local d_scored = score() > d_score0
note(string.format("  drift/score: score %d -> %d (climbed: %s)", d_score0, score(), tostring(d_scored)))
dump(function() return gui.gdscreenshot(true) end, OUT .. "fb_runner_play.raw")

-- ============ E) steer into obstacles until game over ============
-- Feedback loop: always move PLAYER_Y toward OBS0's lane; park when aligned.
-- OBS0 (248 -> 2) takes ~123 frames per cycle, so each respawn is a hit opportunity
-- once the 60-frame invulnerability has expired.
local prev_lives = lives()
local hits, sound_seen, hit_freq = 0, false, 0
local budget = 2400
note("E: steering into obstacles...")
while over() == 0 and budget > 0 do
  local btn = nil
  local y, t = py(), o0y()
  if y > t then btn = {up=true} elseif y < t then btn = {down=true} end
  joypad.set(1, btn or {})
  emu.frameadvance(); f = f + 1; budget = budget - 1
  local l = lives()
  if l < prev_lives then
    hits = hits + 1
    note(string.format("  HIT %d (f=%d): lives %d->%d  obs0=(%d,%d) playerY=%d",
      hits, f, prev_lives, l, o0x(), o0y(), py()))
    for i = 1, 6 do  -- sample the hit sfx right after the hit
      joypad.set(1, btn or {})
      emu.frameadvance(); f = f + 1; budget = budget - 1
      local sq = sound.get().rp2a03.square1
      if sq.volume > 0 then
        sound_seen = true
        if sq.frequency > hit_freq then hit_freq = sq.frequency end
      end
    end
    prev_lives = l
  end
end
snap("E end")
note(string.format("  hits=%d game_over=%s lives=%d (expect over=*** lives=0)",
  hits, tostring(over() == 1), lives()))
note(string.format("  hit sound: square1 volume>0 after hit: %s (max freq %.1f Hz, expect ~200)",
  tostring(sound_seen), hit_freq))
dump(function() return gui.gdscreenshot(true) end, OUT .. "fb_runner_over.raw")

-- ============ F) freeze, then Start restarts ============
local fz = {score(), lives(), over(), py(), o0x(), o0y()}
step(30, nil)
local fz2 = {score(), lives(), over(), py(), o0x(), o0y()}
local same = true
for i = 1, 6 do if fz[i] ~= fz2[i] then same = false end end
note(string.format("  freeze: mirrors identical after +30f: %s (game-over skips _commit)", tostring(same)))
step(10, {start=true})
step(40, nil)
snap("F restarted")
note(string.format("  restart: score=%d lives=%d over=%d playerY=%d (expect 0/3/0/120)",
  score(), lives(), over(), py()))
note("DONE")
log:close()
os.exit()