-- probe_fceux_treasure.lua: M17 — verify the end-of-trail treasure CLEARS the
-- stage on FCEUX's real PPU (the transition M15's exit-flag froze on).  Enter the
-- scroll stage, hold RIGHT + feedback-jump the col-12 pit (proven M12c technique),
-- and run until GAME_STATE leaves 5 (stage cleared -> 2) or the budget runs out.
-- Logs progress so a non-clear is diagnosable (SCRL_PX shows how far Eve got).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_treasure.txt", "w")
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
local result = "NONE"
for i = 1, 1400 do
  joypad.set(1, { right = true })
  local x = memory.readbyte(0x0203)
  if x >= 88 and x <= 104 then joypad.set(1, { right = true, A = true }) end
  emu.frameadvance()
  local gs = memory.readbyte(0x0F)
  if i % 200 == 0 then
    note("f" .. i .. " GS=" .. gs .. " SCRL_PX=" .. memory.readbyte(0x53))
  end
  if gs == 2 then result = "CLEARED@" .. i break end
  if gs == 0 then result = "GAMEOVER@" .. i break end
end
note("RESULT " .. result .. " final GS=" .. memory.readbyte(0x0F)
     .. " SCRL_PX=" .. memory.readbyte(0x53))
note("done")
log:close()
os.exit()