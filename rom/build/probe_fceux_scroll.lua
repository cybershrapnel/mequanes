-- probe_fceux_scroll.lua: M12 scroll stage on FCEUX's real PPU.  The level
-- lives in WRAM and NT0 is column-shift re-rendered as the camera moves, so
-- this confirms the blit + redraw discipline on real HW.  Flow: title ->
-- START (hub) -> UP (scroll stage, GAME_STATE 5) -> dump at camera 0 ->
-- hold RIGHT 120f (camera scrolls) -> dump again.  A/B UPPERCASE, dirs/start
-- lowercase; holds re-asserted every frame.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_scroll.txt", "w")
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
for i = 1, 8 do emu.frameadvance() end
note("HUB GS=" .. memory.readbyte(0x0F) .. " (expect 2)")
for i = 1, 8 do joypad.set(1, { up = true }) emu.frameadvance() end
joypad.set(1, {})
for i = 1, 30 do emu.frameadvance() end
note("SCROLL GS=" .. memory.readbyte(0x0F) .. " (expect 5)")
dump("fb_eve_scroll0.raw")
-- feedback jump: hold RIGHT, press A only when Eve's screen X (OAM shadow
-- $0203) is at the col-12 pit edge.  Reading X each frame is pacing-independent
-- (FCEUX frameadvance stalls/bursts), so this clears the pit reliably.
for i = 1, 600 do
  joypad.set(1, { right = true })
  local x = memory.readbyte(0x0203)
  if x >= 88 and x <= 104 then joypad.set(1, { right = true, A = true }) end
  emu.frameadvance()
end
joypad.set(1, {})
for i = 1, 20 do emu.frameadvance() end
note("SCROLLED GS=" .. memory.readbyte(0x0F) .. " (expect 5)")
dump("fb_eve_scroll1.raw")
note("done")
log:close()
os.exit()