-- probe_input.lua — identify the right joypad.set key for A in this FCEUX.
-- Defender title screen: only Start is consumed, so PAD_STATE/PAD_EDGE show
-- whether the A bit registers electrically regardless of game reaction.
-- ZP: PAD_STATE=$0A PAD_EDGE=$0B (bit7=A, bit4=Start)
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_input.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end

for i = 1, 10 do emu.frameadvance() end
note(string.format("baseline   PAD_STATE=%02X PAD_EDGE=%02X", rd(0x0A), rd(0x0B)))

joypad.set(1, {a=true})
for i = 1, 3 do
  emu.frameadvance()
  note(string.format("lower 'a' f%d PAD_STATE=%02X PAD_EDGE=%02X", i, rd(0x0A), rd(0x0B)))
end
joypad.set(1, {})
for i = 1, 2 do emu.frameadvance() end

joypad.set(1, {A=true})
for i = 1, 3 do
  emu.frameadvance()
  note(string.format("upper 'A' f%d PAD_STATE=%02X PAD_EDGE=%02X", i, rd(0x0A), rd(0x0B)))
end
joypad.set(1, {})
for i = 1, 2 do emu.frameadvance() end

-- control: Start (known to work) for comparison
joypad.set(1, {start=true})
emu.frameadvance()
note(string.format("start      PAD_STATE=%02X PAD_EDGE=%02X", rd(0x0A), rd(0x0B)))
joypad.set(1, {})

note("DONE INPUT PROBE")
log:close()
os.exit()