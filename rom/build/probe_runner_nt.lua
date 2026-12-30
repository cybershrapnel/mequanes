-- probe_runner_nt.lua — is the FCEUX BG band a NAMETABLE problem or a RENDER problem?
-- Dumps NT0 rows (ppu.readbyterange = FCEUX's internal VRAM, no PPUADDR dance)
-- + screenshots at two scroll positions. If NT rows are fully striped (01020102...)
-- at both points but the renders banded, the fill is fine and the render/scroll path
-- is implicated (rule-9 T-latch suspect).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_runner_nt.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function hex(bytes)
  local t = {}
  for i = 1, #bytes do t[i] = string.format("%02x", bytes[i]) end
  return table.concat(t)
end
local function dump_nt(tag)
  note(tag .. " NT0 row0  ($2000): " .. hex(ppu.readbyterange(0x2000, 32)))
  note(tag .. " NT0 row14 ($21C0): " .. hex(ppu.readbyterange(0x21C0, 32)))
  note(tag .. " NT0 row29 ($23A0): " .. hex(ppu.readbyterange(0x23A0, 32)))
  note(tag .. " ATTR row0 ($23C0): " .. hex(ppu.readbyterange(0x23C0, 8)))
  note(tag .. " PAL 3F00:          " .. hex(ppu.readbyterange(0x3F00, 4)))
  note(tag .. " PAL 3F10:          " .. hex(ppu.readbyterange(0x3F10, 16)))
end
local function shot(path)
  local f = io.open(path, "wb")
  if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped " .. path) end
end

for i = 1, 30 do emu.frameadvance() end
note("=== after 30 frames ===")
dump_nt("NT-A")
shot(OUT .. "fb_nt_a.raw")

for i = 1, 120 do emu.frameadvance() end
note("=== after 150 frames ===")
dump_nt("NT-B")
shot(OUT .. "fb_nt_b.raw")

note("DONE")
log:close()
os.exit()