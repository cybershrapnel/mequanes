-- probe_template_patterns.lua — verify the template's new BombSweeper patterns.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_template_patterns.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end

-- ZP layout (nes.cfg ZEROPAGE at $0002): FRAME TMP TMP2 PPUCTRL_M PPUMASK_M
-- SCROLL_X SCROLL_Y GATE PAD_STATE PAD_EDGE MTIMER MRELOAD COLORIDX
local ZP = {FRAME=0x02, TMP=0x03, TMP2=0x04, PPUCTRL_M=0x05, PPUMASK_M=0x06,
            SCROLL_X=0x07, SCROLL_Y=0x08, GATE=0x09, PAD_STATE=0x0A,
            PAD_EDGE=0x0B, MTIMER=0x0C, MRELOAD=0x0D, COLORIDX=0x0E}

note("=== boot: 120 frames, watch NMI plumbing ===")
for i = 1, 120 do emu.frameadvance() end
note(string.format("FRAME=%02X (expect ~78: 120 minus ~10 NMI warmup + skips)", rd(ZP.FRAME)))
note(string.format("PPUCTRL_M=%02X (expect 80)  PPUMASK_M=%02X (expect 0A)", rd(ZP.PPUCTRL_M), rd(ZP.PPUMASK_M)))
note(string.format("GATE=%02X (0 or 1)  COLORIDX=%02X  MTIMER=%02X/%02X", rd(ZP.GATE), rd(ZP.COLORIDX), rd(ZP.MTIMER), rd(ZP.MRELOAD)))
note(string.format("PPUMASK actual $2001 readback not possible; check render below"))

-- COLORIDX must advance every 32 frames: sample twice 40 frames apart
local c1 = rd(ZP.COLORIDX)
for i = 1, 40 do emu.frameadvance() end
local c2 = rd(ZP.COLORIDX)
note(string.format("COLORIDX %02X -> %02X over 40 frames (expect +1: timer fan-out works)", c1, c2))

note("=== input: hold UP 30 frames (expect PAD_STATE bit3 = 0x08) ===")
for i = 1, 30 do joypad.set(1, {up=true}); emu.frameadvance() end
local ps = rd(ZP.PAD_STATE)
note(string.format("PAD_STATE=%02X (expect 08 = Up held, bit3)", ps))
note("=== release: one frame of PAD_EDGE then clear ===")
joypad.set(1, {})
emu.frameadvance()
note(string.format("PAD_EDGE after release=%02X (expect 00)", rd(ZP.PAD_EDGE)))

note("=== tap A: exactly one frame of PAD_EDGE bit7 ===")
local edge_frames = 0
for i = 1, 6 do
  joypad.set(1, {A=true})
  emu.frameadvance()
  if (rd(ZP.PAD_EDGE) % 256) >= 128 then edge_frames = edge_frames + 1 end
end
joypad.set(1, {})
-- keep tapping-free for a few frames, count edge occurrences over 10 frames
local edge_total = 0
for i = 1, 10 do
  emu.frameadvance()
  if (rd(ZP.PAD_EDGE) % 256) >= 128 then edge_total = edge_total + 1 end
end
note(string.format("A tapped 6 frames: PAD_EDGE bit7 seen %d frames during tap (expect 6), %d after release (expect 0)", edge_frames, edge_total))

note("=== screenshot: border must be visible (NMI applied PPUMASK) ===")
local ok, err = pcall(function()
  local file = io.open(OUT .. "fb_template.raw", "wb")
  if file then file:write(gui.gdscreenshot(true)) file:close() note("dumped fb_template.raw") end
end)
if not ok then note("dump failed: " .. tostring(err)) end
note("DONE TEMPLATE PATTERNS")
log:close()
os.exit()