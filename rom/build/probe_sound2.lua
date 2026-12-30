-- probe_sound2.lua: verify CATCH blip + MISS buzz via sound.get() onsets.
-- Idle: block 1 is caught (~f205, high blip), then respawns off-path and is
-- missed (~f437, low buzz). Log every 0->positive volume transition.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_sound2.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local prev = 0
for i = 1, 480 do
  emu.frameadvance()
  local sq = sound.get().rp2a03.square1
  if sq.volume > 0 and prev == 0 then
    note(string.format("frame %d: SOUND ON freq=%.1f Hz vol=%.2f", i, sq.frequency, sq.volume))
  end
  prev = sq.volume
end
note("end: score=" .. memory.readbyte(0x0300) .. " lives=" .. memory.readbyte(0x0301))
log:close()
os.exit()