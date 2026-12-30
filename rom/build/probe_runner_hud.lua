-- probe_runner_hud.lua — verify the score digit HUD by PIXEL COUNT.
-- White pixels in the digit band (x 216-239, y 9-16; sprite Y=8 -> rows 9-16)
-- must equal the glyph totals of the score's displayed digits:
--   ones always shown; tens shown at score>=10; hundreds at score>=100.
-- Glyph totals (hand-computed from the CHR bitmaps in runner.nes.asm):
--   0=19 1=10 2=14 3=14 4=14 5=17 6=15 7=11 8=17 9=15
-- The band is also dumped as ASCII art so glyph SHAPES are verifiable,
-- not just totals.  Checkpoints: CP1 early (1-2 digits), CP2 later (2+ digits).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_runner_hud.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local function score() return rd(0x0300) + rd(0x0307) * 256 end
local function over()  return rd(0x0302) end
local GLYPH = { 19, 10, 14, 14, 14, 17, 15, 11, 17, 15 }

-- survival AI (same greedy dodge as probe_runner_speed.lua)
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

local function park_down(guard_max)
  local guard = 0
  while rd(0x0303) < 224 and guard < guard_max and over() == 0 do
    joypad.set(1, { down = true })
    emu.frameadvance()
    guard = guard + 1
  end
end

local function check_hud(label, rawname)
  local s = gui.gdscreenshot(true)
  local f = io.open(OUT .. rawname, "wb")
  if f then f:write(s) f:close() end
  local got, art = 0, {}
  for y = 9, 16 do
    local row = {}
    for x = 216, 239 do
      local base = 12 + (y * 256 + x) * 4   -- 11-byte hdr + ARGB, 1-indexed
      local r, g, b = s:byte(base + 1), s:byte(base + 2), s:byte(base + 3)
      local w = (r == 255 and g == 255 and b == 255)
      if w then got = got + 1 end
      row[#row + 1] = w and "#" or "."
    end
    art[#art + 1] = table.concat(row)
  end
  local sc = score()
  local want = GLYPH[sc % 10 + 1]
  if sc >= 10 then want = want + GLYPH[math.floor(sc / 10) % 10 + 1] end
  if sc >= 100 then want = want + GLYPH[math.floor(sc / 100) % 10 + 1] end
  note(string.format("[%s] score=%d py=%d: band white=%d expect=%d %s",
    label, sc, rd(0x0303), got, want, got == want and "OK" or "MISMATCH"))
  for _, line in ipairs(art) do note("   " .. line) end
  return got == want
end

local f = 0
while f < 1200 and score() < 3 do
  joypad.set(1, steer() or {})
  emu.frameadvance(); f = f + 1
  if over() == 1 then break end
end
park_down(300)
local ok1 = check_hud("CP1", "fb_hud_cp1.raw")

while f < 2400 and score() < 25 do
  joypad.set(1, steer() or {})
  emu.frameadvance(); f = f + 1
  if over() == 1 then break end
end
park_down(300)
local ok2 = check_hud("CP2", "fb_hud_cp2.raw")

note((ok1 and ok2) and "DONE: HUD VERIFIED" or "DONE: HUD MISMATCH (see above)")
log:close()
os.exit()