
-- probe13.lua: CORRECT RGBA framebuffer sampling of XBuf and XBackBuf
local log = io.open("C:/Users/shrap/mequanes/rom/build/probe13.txt","w")
local function note(s) log:write(s,"\n") log:flush() end
note("probe13 start")

for i=1,120 do emu.frameadvance() end
note("advanced 120 frames")
-- CPU sanity: read a few zero-page bytes
note("zp sample: $00="..string.format("%02X",memory.readbyte(0)).." $02="..string.format("%02X",memory.readbyte(2)).." $03="..string.format("%02X",memory.readbyte(3)))
note("ppuctrl=$"..string.format("%02X",memory.readbyte(0x2000)).." ppumask=$"..string.format("%02X",memory.readbyte(0x2001)))

local function sampleBuf(which, label)
  local ok, s = pcall(gui.gdscreenshot, which)
  if not ok then note(label..": gdscreenshot ERROR: "..tostring(s)) return end
  local len = #s
  local pixbytes = len - 54
  local npix = pixbytes / 4
  note(label..": len="..len.." pixelbytes="..pixbytes.." npix="..npix)
  local W = 256
  local H = math.floor(npix / W)
  note(label..": derived W="..W.." H="..H)
  local seen = {}
  local distinct = 0
  local samples = {}
  local n = 0
  local y = 0
  while y < H do
    local x = 0
    while x < W do
      local base = 55 + (y*W + x)*4   -- 1-indexed offset of A
      local r = string.byte(s, base+1)
      local g = string.byte(s, base+2)
      local b = string.byte(s, base+3)
      if r and g and b then
        local key = r*65536+g*256+b
        if not seen[key] then
          seen[key] = true
          distinct = distinct + 1
          if #samples < 16 then
            samples[#samples+1] = string.format("(%d,%d,%d)", r,g,b)
          end
        end
        n = n + 1
      end
      x = x + 2
    end
    y = y + 2
  end
  note(label..": sampled="..n.." DISTINCT_RGB="..distinct)
  note(label..": colors: "..table.concat(samples, " "))
end

sampleBuf(false, "XBuf(false)")
sampleBuf(true,  "XBackBuf(true)")
note("probe13 done")
log:close()
os.exit()
