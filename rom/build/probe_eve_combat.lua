-- probe_eve_combat.lua: START->PLAY, capture the patrolling enemy, then the B whip.
-- Writes fb_eve_enemy.raw + fb_eve_whip.raw (11-byte hdr + 256x240x4 ARGB) + a log.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_eve_combat.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function dump(name)
  local f = io.open(OUT .. name, "wb")
  if f then f:write(gui.gdscreenshot(true)) f:close() note("dumped " .. name)
  else note("FAILED " .. name) end
end

for i = 1, 30 do emu.frameadvance() end       -- settle on TITLE
for i = 1, 8 do                                 -- START re-asserted every frame
    joypad.set(1, { start = true })             -- (a bare 3-frame hold races
    emu.frameadvance()                          -- the NMI GATE-skip: lesson #5)
end
joypad.set(1, {})
dofile("C:/Users/shrap/mequanes/rom/build/nav.lua")
to_arena()                                    -- M6: walk east into the arena
for i = 1, 20 do emu.frameadvance() end       -- enemy patrols left into clear view
dump("fb_eve_enemy.raw")

for i = 1, 6 do joypad.set(1, { B = true }); emu.frameadvance() end  -- B is UPPERCASE (button_mappings[]); re-asserted every frame
joypad.set(1, {})
for i = 1, 2 do emu.frameadvance() end        -- let the whip render
dump("fb_eve_whip.raw")

note("done")
log:close()
os.exit()