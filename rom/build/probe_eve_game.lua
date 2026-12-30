-- probe_eve_game.lua: capture TITLE then START->PLAY.  Writes fb_title.raw +
-- fb_play.raw (FCEUX .raw = 11-byte header + 256x240 ARGB) + a log.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_eve_game.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function dump(name)
  local f = io.open(OUT .. name, "wb")
  if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped " .. name)
  else note("FAILED " .. name) end
end

for i = 1, 30 do emu.frameadvance() end       -- settle on TITLE
dump("fb_title.raw")

for i = 1, 8 do                                 -- START re-asserted every frame
    joypad.set(1, { start = true })             -- (a bare 3-frame hold races
    emu.frameadvance()                          -- the NMI GATE-skip: lesson #5)
end
joypad.set(1, {})
for i = 1, 30 do emu.frameadvance() end
dump("fb_play.raw")

note("done")
log:close()
os.exit()