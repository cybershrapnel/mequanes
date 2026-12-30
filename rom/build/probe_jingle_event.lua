-- probe_jingle_event.lua — PACING-PROOF jingle verification.
-- Instead of counting frames (FCEUX stalls in bursts under Lua load), poll
-- SCORE+1 ($08) until the countdown hits 0 — that is the exact frame SfxWin2
-- fires — then sample the sound immediately (note 2 ~1316 Hz is ringing).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_jingle_event.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end

for i = 1, 30 do emu.frameadvance() end
note("=== hold START until state 3 (WIN) ===")
local held = 0
while rd(0x0308) ~= 3 and held < 400 do
  joypad.set(1, {start=true})
  emu.frameadvance()
  held = held + 1
end
joypad.set(1, {})
note(string.format("state=%d held=%d SCORE+1=%02X (armed=22=$16)", rd(0x0308), held, rd(0x08)))

note("=== also verify note 1 is ringing now ===")
do
  local ok, s = pcall(function() return sound.get().rp2a03.square1 end)
  if ok and s then note(string.format("note1 check: vol=%s freq=%.0f (expect ~881)", tostring(s.volume), s.frequency or 0)) end
end

note("=== poll SCORE+1 until 0 (event-based; pacing-proof) ===")
local waited = 0
while rd(0x08) ~= 0 and waited < 800 do
  emu.frameadvance()
  waited = waited + 1
end
note(string.format("SCORE+1 hit 0 after %d probe iterations (SfxWin2 fired this pass)", waited))

note("=== sample sound for 15 iterations: expect NOTE2 ~1316 Hz ===")
local seen1316 = false
for i = 1, 15 do
  local ok, s = pcall(function() return sound.get().rp2a03.square1 end)
  if ok and s then
    local f = s.frequency or 0
    local tag = ""
    if s.volume and s.volume > 0 and f > 1200 and f < 1450 then seen1316 = true; tag = " <== NOTE2!" end
    note(string.format("s%02d vol=%s freq=%.0f%s", i, tostring(s.volume), f, tag))
  end
  emu.frameadvance()
end
note("=== verdict ===")
note("NOTE2 1316 Hz observed: " .. tostring(seen1316))
note("DONE JINGLE EVENT")
log:close()
os.exit()