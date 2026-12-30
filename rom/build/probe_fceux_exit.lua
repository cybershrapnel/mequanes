-- probe_fceux_exit.lua: verify the scroll -> overworld exit (_ow_load) on FCEUX's
-- real PPU.  M17's treasure-clear runs this EXACT path (lda #2 / sta GAME_STATE /
-- jsr _ow_load), and the FCEUX scroll probe can't walk Eve to the treasure (she
-- gets stuck at the col-12 pit), so this confirms the transition is PPU-safe via
-- the START button instead.  Flow: title -> hub -> scroll -> START -> expect 2.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_exit.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
for i = 1, 30 do emu.frameadvance() end
for i = 1, 8 do joypad.set(1, { start = true }) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 8 do emu.frameadvance() end
note("HUB GS=" .. memory.readbyte(0x0F) .. " (expect 2)")
for i = 1, 8 do joypad.set(1, { up = true }) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 30 do emu.frameadvance() end
note("SCROLL GS=" .. memory.readbyte(0x0F) .. " (expect 5)")
for i = 1, 8 do joypad.set(1, { start = true }) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 30 do emu.frameadvance() end
local gs = memory.readbyte(0x0F)
note("AFTER-START GS=" .. gs .. " (expect 2 = overworld)")
note(gs == 2 and "EXIT OK" or "EXIT FAIL")
note("done")
log:close()
os.exit()