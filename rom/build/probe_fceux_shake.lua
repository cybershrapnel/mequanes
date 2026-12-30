-- probe_fceux_shake.lua: M10 polish screen-shake verification (FCEUX = ground truth).
-- START -> overworld -> P_X-teleport to screen 3 -> gate -> arena -> baseline
-- dump -> force crawler contact (E_X := P_X) -> confirm SHAKE_T ($49) is set on
-- the damage frame and counts down to 0 on the real emulator, and that a
-- mid-shake frame still renders.  The +/-2 px scroll offset itself is proven on
-- nesemu (test_eve_shake.py reads bus.ppu.scroll_x == 2/254 for 12 frames).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_shake.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function dump(name)
    local f = io.open(OUT .. name, "wb")
    if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped " .. name)
    else note("FAILED " .. name) end
end
local function go_east(target)              -- cross ONE screen via the P_X teleport
  memory.writebyte(0x10, 244)
  for i = 1, 40 do
    if memory.readbyte(0x27) == target then break end
    joypad.set(1, { right = true })          -- re-asserted every frame (standing rule)
    emu.frameadvance()
  end
  joypad.set(1, {})
  for i = 1, 5 do emu.frameadvance() end
end
for i = 1, 30 do emu.frameadvance() end      -- settle on TITLE
for i = 1, 8 do                               -- START -> overworld
    joypad.set(1, { start = true })
    emu.frameadvance()
end
joypad.set(1, {})
for i = 1, 5 do emu.frameadvance() end
go_east(1); go_east(2); go_east(3); go_east(4); go_east(5)  -- walk to screen 5 (the gate)
memory.writebyte(0x10, 244)                  -- P_X=244 >= 232 gate on screen 5
for i = 1, 40 do
    if memory.readbyte(0x0F) == 1 then break end
    joypad.set(1, { right = true })
    emu.frameadvance()
end
joypad.set(1, {})
for i = 1, 5 do emu.frameadvance() end
dump("fb_eve_shake_base.raw")
note(string.format("BASE GS=%d HP=%d SHAKE_T=%d",
     memory.readbyte(0x0F), memory.readbyte(0x19), memory.readbyte(0x49)))
if memory.readbyte(0x0F) ~= 1 then
    note("FAIL: never reached the arena (GS=" .. memory.readbyte(0x0F) .. ")")
    note("done")
    log:close()
    os.exit()
end

-- force contact damage: keep the crawler pinned on Eve until HP drops
local hp0 = memory.readbyte(0x19)
local dmg_i = -1
for i = 1, 40 do
    memory.writebyte(0x16, memory.readbyte(0x10))   -- E_X := P_X (deterministic overlap)
    emu.frameadvance()
    if memory.readbyte(0x19) < hp0 then dmg_i = i; break end
end
note(string.format("DAMAGE i=%d HP=%d INVNC=%d", dmg_i,
     memory.readbyte(0x19), memory.readbyte(0x1A)))
if dmg_i < 0 then
    note("FAIL: no damage in 40 frames")
    note("done")
    log:close()
    os.exit()
end

-- SHAKE_T right after the damage frame, then the countdown
local sh0 = memory.readbyte(0x49)
note(string.format("SHAKE_T after damage = %d", sh0))
local vals = {}
for i = 1, 16 do
    emu.frameadvance()
    vals[#vals + 1] = memory.readbyte(0x49)
    if i == 3 then dump("fb_eve_shake.raw") end   -- mid-shake frame
end
note("SHAKE_T drain: " .. table.concat(vals, ","))
note(string.format("AFTER GS=%d HP=%d SHAKE_T=%d",
     memory.readbyte(0x0F), memory.readbyte(0x19), memory.readbyte(0x49)))
note("done")
log:close()
os.exit()