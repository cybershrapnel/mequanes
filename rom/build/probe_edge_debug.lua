-- probe_edge_debug.lua — per-frame PAD_STATE/PAD_EDGE during an A tap.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_edge_debug.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local PAD_STATE, PAD_EDGE, GATE, FRAME = 0x0A, 0x0B, 0x09, 0x02

for i = 1, 30 do emu.frameadvance() end   -- settle
note(string.format("baseline: STATE=%02X EDGE=%02X GATE=%02X FRAME=%02X", rd(PAD_STATE), rd(PAD_EDGE), rd(GATE), rd(FRAME)))
note("=== tap A for 10 frames, log every frame ===")
for i = 1, 10 do
  joypad.set(1, {A=true})
  emu.frameadvance()
  note(string.format("f%02d STATE=%02X EDGE=%02X GATE=%02X FRAME=%02X", i, rd(PAD_STATE), rd(PAD_EDGE), rd(GATE), rd(FRAME)))
end
joypad.set(1, {})
note("=== release, log 5 frames ===")
for i = 1, 5 do
  emu.frameadvance()
  note(string.format("r%02d STATE=%02X EDGE=%02X GATE=%02X FRAME=%02X", i, rd(PAD_STATE), rd(PAD_EDGE), rd(GATE), rd(FRAME)))
end
note("=== hold A 5 frames (state should stay 80, edge only first frame) ===")
for i = 1, 5 do
  joypad.set(1, {A=true})
  emu.frameadvance()
  note(string.format("h%02d STATE=%02X EDGE=%02X", i, rd(PAD_STATE), rd(PAD_EDGE)))
end
note("DONE EDGE DEBUG")
log:close()
os.exit()