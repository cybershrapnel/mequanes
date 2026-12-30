-- probe_title_multi.lua: dump the title screen at several frame counts to
-- distinguish "never rendered" from "rendered then cleared / cycling".
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_title_multi.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local function state() return rd(0x0308) end
local function frame() return emu.framecount() end

local function dump(tag)
  local ok, err = pcall(function()
    local file = io.open(OUT .. "fb_tmult_" .. tag .. ".raw", "wb")
    if file then file:write(gui.gdscreenshot(true)) file:close() end
  end)
  note(string.format("[%s f=%d] state=%d dump=%s", tag, frame(), state(), ok and "ok" or tostring(err)))
end

for i = 1, 8 do emu.frameadvance() end
dump("f08")
for i = 1, 22 do emu.frameadvance() end
dump("f30")
for i = 1, 30 do emu.frameadvance() end
dump("f60")
for i = 1, 60 do emu.frameadvance() end
dump("f120")
for i = 1, 120 do emu.frameadvance() end
dump("f240")
note("done")
log:close()
os.exit()