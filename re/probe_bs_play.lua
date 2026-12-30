-- probe_bs_play.lua — play-state behavior + the readme's SELECT+START trick.
local OUT = "C:/Users/shrap/mequanes/re/"
local log = io.open(OUT .. "probe_bs_play.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local function sprites()
  local t = {}
  for i = 0, 7 do
    local y = rd(0x0200 + i*4)
    local x = rd(0x0203 + i*4)
    t[#t+1] = string.format("%d:(%02X,%02X)", i, y, x)
  end
  return table.concat(t, " ")
end

note("=== boot -> hold START 300 frames (attract cycles states; fixed hold worked before) ===")
for i = 1, 30 do emu.frameadvance() end
for i = 1, 300 do
  joypad.set(1, {start=true})
  emu.frameadvance()
end
joypad.set(1, {})
for i = 1, 10 do emu.frameadvance() end
note(string.format("state=%02X after START hold (sprites: %s)", rd(0x05), sprites()))

note("=== play baseline: 300 frames, sample every 30 ===")
for i = 1, 300 do
  emu.frameadvance()
  if i % 30 == 0 then
    note(string.format("f%03d state=%02X $CB=%02X $CD=%02X ptr=%02X%02X | %s",
      i, rd(0x05), rd(0xCB), rd(0xCD), rd(0xC1), rd(0xC0), sprites()))
  end
end

note("=== SELECT+START hold 60 frames (readme: deliberate explosion) ===")
for i = 1, 60 do
  joypad.set(1, {select=true, start=true})
  emu.frameadvance()
  if i % 10 == 0 then
    note(string.format("cs%02d state=%02X $CB=%02X | %s", i, rd(0x05), rd(0xCB), sprites()))
  end
end
joypad.set(1, {})

note("=== after release: 120 frames, watch for death/restart/load ===")
local last_cb, last_st = rd(0xCB), rd(0x05)
for i = 1, 120 do
  emu.frameadvance()
  local cb, st = rd(0xCB), rd(0x05)
  if cb ~= last_cb or st ~= last_st then
    note(string.format("a+%03d CHANGE state=%02X $CB=%02X $CD=%02X ptr=%02X%02X | %s",
      i, st, cb, rd(0xCD), rd(0xC1), rd(0xC0), sprites()))
    last_cb, last_st = cb, st
  end
end
note(string.format("final: state=%02X $CB=%02X | %s", rd(0x05), rd(0xCB), sprites()))
note("DONE PLAY PROBE")
log:close()
os.exit()