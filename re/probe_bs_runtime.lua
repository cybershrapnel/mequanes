-- probe_bs_runtime.lua — runtime observation of BombSweeper's engine.
-- Watches: $05 state machine, $07/$08 NMI gate+frame counter, $CB level-dirty,
-- $0C/$0D pad, OAM shadow sprite positions (player?), $0700 work area activity.
local OUT = "C:/Users/shrap/mequanes/re/"
local log = io.open(OUT .. "probe_bs_runtime.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end

local f = 0
local function step(n)
  for i = 1, n do emu.frameadvance() f = f + 1 end
end
-- log a line only when watched values change (plus periodic heartbeat)
local last = {}
local function watch(keys, tag)
  local cur = {}
  local parts = {}
  local changed = false
  for _, k in ipairs(keys) do
    local v = rd(k)
    cur[k] = v
    parts[#parts+1] = string.format("%04X=%02X", k, v)
    if last[k] ~= v then changed = true end
  end
  if changed or (f % 60 == 0) then
    note(string.format("[f=%d]%s %s", f, tag and (" " .. tag) or "", table.concat(parts, " ")))
  end
  for k, v in pairs(cur) do last[k] = v end
end

note("=== phase A: title screen, 240 frames ===")
-- state, NMI gate, frame counter, level-dirty, pad
local A_KEYS = {0x05, 0x07, 0x08, 0xCB, 0x0C, 0x0D}
for i = 1, 240 do
  emu.frameadvance(); f = f + 1
  watch(A_KEYS, "A")
end

note("=== phase B: press Start, watch transitions + level unpack ===")
-- hold Start 20 frames
for i = 1, 20 do joypad.set(1, {start=true}); emu.frameadvance(); f = f + 1 end
joypad.set(1, {})
-- then watch: state, dirty flag, NMI gate, OAM shadow sprite0 Y/X, work-area checksum
local function ws0() return string.format("s0=(%02X,%02X)", rd(0x0200), rd(0x0203)) end
local function ws1() return string.format("s1=(%02X,%02X)", rd(0x0204), rd(0x0207)) end
local function wsum()
  local s = 0
  for a = 0x0700, 0x07FF do s = s + rd(a) if s >= 256 then s = s - 256 end end
  return string.format("sum07=%02X", s)
end
for i = 1, 600 do
  emu.frameadvance(); f = f + 1
  local st = rd(0x05)
  local line = string.format("[f=%d]B state=%02X dirty=%02X gate=%02X frm=%02X %s %s %s",
    f, st, rd(0xCB), rd(0x07), rd(0x08), ws0(), ws1(), wsum())
  -- log on state change or every 30 frames
  if last.state ~= st or (f % 30 == 0) then
    note(line)
    last.state = st
  end
end

note("=== phase C: directional input — where is the player? ===")
-- watch all 4 shadow sprites + state for 240 frames with Down held, then Up
local function dump_oam()
  local p = {}
  for i = 0, 7 do
    p[#p+1] = string.format("%d:(%02X,%02X)", i, rd(0x0200 + i*4), rd(0x0203 + i*4))
  end
  return table.concat(p, " ")
end
note("C0 oam: " .. dump_oam())
for i = 1, 90 do joypad.set(1, {down=true}); emu.frameadvance(); f = f + 1 end
joypad.set(1, {})
step(10)
note("C1 after DOWN 90f: " .. dump_oam() .. " state=" .. string.format("%02X", rd(0x05)))
for i = 1, 90 do joypad.set(1, {up=true}); emu.frameadvance(); f = f + 1 end
joypad.set(1, {})
step(10)
note("C2 after UP 90f:   " .. dump_oam() .. " state=" .. string.format("%02X", rd(0x05)))
for i = 1, 60 do joypad.set(1, {left=true}); emu.frameadvance(); f = f + 1 end
joypad.set(1, {})
step(10)
note("C3 after LEFT 60f: " .. dump_oam() .. " state=" .. string.format("%02X", rd(0x05)))
for i = 1, 60 do joypad.set(1, {right=true}); emu.frameadvance(); f = f + 1 end
joypad.set(1, {})
step(10)
note("C4 after RIGHT 60f:" .. dump_oam() .. " state=" .. string.format("%02X", rd(0x05)))

note("=== phase D: $07 gate pattern over 20 consecutive frames ===")
for i = 1, 20 do
  emu.frameadvance(); f = f + 1
  note(string.format("[f=%d] D gate07=%02X frm08=%02X state=%02X", f, rd(0x07), rd(0x08), rd(0x05)))
end

note("DONE RUNTIME")
log:close()
os.exit()