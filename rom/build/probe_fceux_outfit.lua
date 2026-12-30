-- probe_fceux_outfit.lua: M6+ character-spec fix verification.
-- START -> hub -> arena -> idle dump (red lace leggings + NCZ top), then
-- hold RIGHT (re-asserted every frame — the standing FCEUX hold rule) ->
-- walk dump. Logs P_X/P_Y/E_X + the OAM attr bytes so the analyzer can cut
-- log-derived census windows (position-independent).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_fceux_outfit.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function dump(name)
    local f = io.open(OUT .. name, "wb")
    if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped " .. name)
    else note("FAILED " .. name) end
end
for i = 1, 30 do emu.frameadvance() end       -- settle on TITLE
note(string.format("TITLE_ATTRS torso=%d,%d legs=%d,%d head=%d,%d",
     memory.readbyte(0x020A), memory.readbyte(0x020E),
     memory.readbyte(0x0212), memory.readbyte(0x0216),
     memory.readbyte(0x0202), memory.readbyte(0x0206)))
for i = 1, 8 do                                 -- START, RE-ASSERTED every frame
    joypad.set(1, { start = true })             -- (a 3-frame bare hold races the
    emu.frameadvance()                          -- NMI's GATE-skip under FCEUX
end                                             -- bursty load — lesson #5)
note(string.format("DURING_HOLD FRAME=%d PAD_STATE=%02X PAD_EDGE=%02X GAME_STATE=%d",
     memory.readbyte(0x02), memory.readbyte(0x0A), memory.readbyte(0x0B),
     memory.readbyte(0x0F)))
joypad.set(1, {})
note(string.format("AFTER_START GAME_STATE=%d", memory.readbyte(0x0F)))
dofile("C:/Users/shrap/mequanes/rom/build/nav.lua")
local ok = to_arena()
note(string.format("TO_ARENA ok=%s GAME_STATE=%d OW_SCR=%d", tostring(ok),
     memory.readbyte(0x0F), memory.readbyte(0x27)))
for i = 1, 5 do emu.frameadvance() end        -- settle into PLAY (idle pose)
dump("fb_eve_outfit_idle.raw")
note(string.format("IDLE P_X=%d P_Y=%d E_X=%d attrs=%d,%d,%d,%d tiles=%d,%d,%d,%d,%d,%d",
     memory.readbyte(0x10), memory.readbyte(0x11), memory.readbyte(0x16),
     memory.readbyte(0x020A), memory.readbyte(0x020E),
     memory.readbyte(0x0212), memory.readbyte(0x0216),
     memory.readbyte(0x0201), memory.readbyte(0x0205),
     memory.readbyte(0x0209), memory.readbyte(0x020D),
     memory.readbyte(0x0211), memory.readbyte(0x0215)))
for i = 1, 12 do                               -- hold RIGHT (re-asserted)
    joypad.set(1, { right = true })
    emu.frameadvance()
end
joypad.set(1, {})
dump("fb_eve_outfit_walk.raw")
note(string.format("WALK P_X=%d P_Y=%d E_X=%d attrs=%d,%d,%d,%d tiles=%d,%d,%d,%d,%d,%d",
     memory.readbyte(0x10), memory.readbyte(0x11), memory.readbyte(0x16),
     memory.readbyte(0x020A), memory.readbyte(0x020E),
     memory.readbyte(0x0212), memory.readbyte(0x0216),
     memory.readbyte(0x0201), memory.readbyte(0x0205),
     memory.readbyte(0x0209), memory.readbyte(0x020D),
     memory.readbyte(0x0211), memory.readbyte(0x0215)))
note("done")
log:close()
os.exit()