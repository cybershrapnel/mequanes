-- probe_fceux_overworld.lua: START -> hub, dump each overworld screen after a
-- 5-frame settle (fresh OAM + idle pose).  Transitions use the P_X teleport:
-- write P_X ($10) = 244 (near the east edge) and hold right, so each screen
-- crossing takes ~2 frames instead of ~122 (FCEUX's per-frame Lua is slow).
-- Eve arrives at P_X=0 on each new screen (the transition resets it), so the
-- censuses measure the settled screen with Eve at the left edge — identical
-- to a walked arrival.  Dumps fb_eve_ow0/1/2/3/4/5.raw (0 plains, 1 forest road,
-- 2 M10 boss lair, 3 lake, 4 cave, 5 gate) + logs OW_SCR ($27) / P_X ($10) / GAME_STATE ($0F).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_overworld.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function dump(name)
  local f = io.open(OUT .. name, "wb")
  if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped " .. name)
  else note("FAILED " .. name) end
end
local function state(name)
  note(string.format("%s: OW_SCR=%d P_X=%d GAME_STATE=%d", name,
       memory.readbyte(0x27), memory.readbyte(0x10), memory.readbyte(0x0F)))
end
-- walk east to a target screen using the P_X teleport (fast under FCEUX Lua)
local function go_east(target)
  memory.writebyte(0x10, 244)     -- P_X near the east edge
  for i = 1, 40 do
    if memory.readbyte(0x27) == target then break end
    joypad.set(1, { right = true })   -- re-asserted every frame (lesson #5)
    emu.frameadvance()
  end
  joypad.set(1, {})
  for i = 1, 5 do emu.frameadvance() end   -- settle: fresh OAM + idle pose
end
for i = 1, 30 do emu.frameadvance() end       -- settle on TITLE
for i = 1, 8 do                                 -- START re-asserted every frame
  joypad.set(1, { start = true })
  emu.frameadvance()
end
joypad.set(1, {})
for i = 1, 5 do emu.frameadvance() end
state("SCR0"); dump("fb_eve_ow0.raw")
go_east(1); state("SCR1"); dump("fb_eve_ow1.raw")
go_east(2); state("SCR2"); dump("fb_eve_ow2.raw")
go_east(3); state("SCR3"); dump("fb_eve_ow3.raw")
go_east(4); state("SCR4"); dump("fb_eve_ow4.raw")
go_east(5); state("SCR5"); dump("fb_eve_ow5.raw")
note("done")
log:close()
os.exit()