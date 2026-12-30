-- probe_eve_hearts.lua: START -> PLAY, capture the heart HUD (HP=3 => 3 full hearts).
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_eve_hearts.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
for i = 1, 30 do emu.frameadvance() end       -- settle on TITLE
for i = 1, 8 do                                 -- START re-asserted every frame
    joypad.set(1, { start = true })             -- (a bare 3-frame hold races
    emu.frameadvance()                          -- the NMI GATE-skip: lesson #5)
end
joypad.set(1, {})
for i = 1, 10 do emu.frameadvance() end       -- settle into PLAY; HP=3, hearts full
local f = io.open(OUT .. "fb_eve_hearts.raw", "wb")
if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped fb_eve_hearts.raw")
else note("FAILED fb_eve_hearts.raw") end
note("done")
log:close()
os.exit()