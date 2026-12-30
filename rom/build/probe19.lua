-- probe19.lua: dump BOTH framebuffers (XBackBuf via true, XBuf via false)
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe19.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end

for i = 1, 60 do emu.frameadvance() end
note("framecount=" .. emu.framecount())

local function dump(which, fn)
  local ok, s = pcall(fn)
  if not ok then note(which .. " FAILED: " .. tostring(s)); return end
  note(which .. " len=" .. #s)
  local f = io.open(OUT .. which .. ".raw", "wb")
  if f then f:write(s) f:close() note(which .. ".raw written") end
  local t = {}
  for i = 12, 27 do t[#t + 1] = string.format("%02X", s:byte(i) or 0) end
  note("  bytes12-27: " .. table.concat(t, " "))
end

dump("fbvis_h", function() return gui.gdscreenshot(false) end)  -- XBuf (visible, w/ overlays)
dump("fbemu_h", function() return gui.gdscreenshot(true) end)   -- XBackBuf (raw emu screen)

log:close()
os.exit()