-- probe_fceux_map.lua: M11 world map on FCEUX's real PPU.  The map opens with
-- an NMI-off $3F00 backdrop write + a full nametable redraw, so this confirms
-- the T-latch discipline holds on real HW (nesemu does not model T).  Flow:
-- title -> START (hub) -> release -> START (map) -> verify GAME_STATE==4 +
-- dump the framebuffer for the analyzer (marker cell 0 white, black backdrop).
-- A/B UPPERCASE, start/select lowercase; holds re-asserted every frame.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_map.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function dump(name)
    local f = io.open(OUT .. name, "wb")
    if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped " .. name)
    else note("FAILED " .. name) end
end
for i = 1, 30 do emu.frameadvance() end
note("TITLE GS=" .. memory.readbyte(0x0F))
for i = 1, 8 do joypad.set(1, { start = true }) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 6 do emu.frameadvance() end
note("HUB GS=" .. memory.readbyte(0x0F) .. " (expect 2)")
for i = 1, 8 do joypad.set(1, { start = true }) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 6 do emu.frameadvance() end
note("MAP GS=" .. memory.readbyte(0x0F) .. " OW=" .. memory.readbyte(0x27) .. " (expect 4)")
dump("fb_eve_map.raw")
note("done")
log:close()
os.exit()