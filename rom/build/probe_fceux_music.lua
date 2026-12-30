-- probe_fceux_music.lua: verify the M10 two-song music on square2 via
-- sound.get().  Samples three phases: TITLE + HUB (song 0, the overworld theme)
-- and ARENA (song 1, the combat theme — F4 349.2 Hz is the song-1 marker, it is
-- not in song 0).  Navigation uses the P_X ($10) teleport: go_east crosses one
-- screen per call, then on screen 5 (OW_SCR $27 == 5) P_X=244 >= the 232 gate
-- threshold + holding right opens the gate into the arena (GAME_STATE $0F == 1).
-- ZP: GAME_STATE $0F, MUSIC_NOTE $43, MUSIC_ON $44, MUSIC_MODE $48.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_music.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function sq2()
  local ok, r = pcall(function()
    local s = sound.get().rp2a03.square2
    return { v = s.volume, f = s.frequency }
  end)
  if ok and r then return r.v, r.f end
  return nil, nil
end
local function sample(tag, n)
  for i = 1, n do
    local v, f = sq2()
    note(string.format("%s %d note=%d mode=%d vol=%s freq=%s", tag, i,
         memory.readbyte(0x43), memory.readbyte(0x48),
         v and tostring(v) or "nil", f and string.format("%.1f", f) or "nil"))
    emu.frameadvance()
  end
end
local function go_east(target)              -- cross ONE screen via the P_X teleport
  memory.writebyte(0x10, 244)
  for i = 1, 40 do
    if memory.readbyte(0x27) == target then break end
    joypad.set(1, { right = true })          -- re-asserted every frame (lesson #5)
    emu.frameadvance()
  end
  joypad.set(1, {})
  for i = 1, 5 do emu.frameadvance() end
end
for i = 1, 30 do emu.frameadvance() end      -- settle on TITLE
note(string.format("TITLE GS=%d MODE=%d MUSIC_ON=%d",
     memory.readbyte(0x0F), memory.readbyte(0x48), memory.readbyte(0x44)))
sample("T", 60)
for i = 1, 8 do                               -- START -> overworld
  joypad.set(1, { start = true })
  emu.frameadvance()
end
joypad.set(1, {})
for i = 1, 5 do emu.frameadvance() end
note(string.format("HUB GS=%d MODE=%d MUSIC_ON=%d",
     memory.readbyte(0x0F), memory.readbyte(0x48), memory.readbyte(0x44)))
sample("H", 60)
go_east(1); go_east(2); go_east(3); go_east(4); go_east(5)  -- walk to screen 5 (the gate)
note(string.format("SCR5 OW_SCR=%d P_X=%d GS=%d",
     memory.readbyte(0x27), memory.readbyte(0x10), memory.readbyte(0x0F)))
memory.writebyte(0x10, 244)                   -- P_X=244 >= 232 gate on screen 5
for i = 1, 40 do
  if memory.readbyte(0x0F) == 1 then break end
  joypad.set(1, { right = true })
  emu.frameadvance()
end
joypad.set(1, {})
for i = 1, 5 do emu.frameadvance() end
note(string.format("ARENA GS=%d MODE=%d MUSIC_ON=%d",
     memory.readbyte(0x0F), memory.readbyte(0x48), memory.readbyte(0x44)))
sample("A", 80)
-- force the boss: E_DEFEATS=30 -> BOSS_ST=1 -> song 2 (boss theme)
memory.writebyte(0x1B, 30)
for i = 1, 60 do
  if memory.readbyte(0x39) == 1 then break end
  emu.frameadvance()
end
for i = 1, 3 do emu.frameadvance() end   -- _mus_tick switches to song 2
note(string.format("BOSS GS=%d MODE=%d MUSIC_ON=%d BOSS_ST=%d",
     memory.readbyte(0x0F), memory.readbyte(0x48), memory.readbyte(0x44), memory.readbyte(0x39)))
for i = 1, 70 do                          -- sample song 2, keeping Eve alive
  if memory.readbyte(0x19) < 3 then memory.writebyte(0x19, 3) end
  local v, f = sq2()
  note(string.format("B %d note=%d mode=%d vol=%s freq=%s", i,
       memory.readbyte(0x43), memory.readbyte(0x48),
       v and tostring(v) or "nil", f and string.format("%.1f", f) or "nil"))
  emu.frameadvance()
end
note("done")
log:close()
os.exit()