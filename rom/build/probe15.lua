
local log = io.open("C:/Users/shrap/mequanes/rom/build/probe15.txt","w")
local function note(s) log:write(s,"\n") log:flush() end
for i=1,120 do emu.frameadvance() end
local s = gui.gdscreenshot(false)
local len = #s
note("len="..len)
local function gb(o) local v=string.byte(s,o) return v or 0 end
local hex={} for i=1,16 do hex[#hex+1]=string.format("%02X",gb(i)) end
note("first16: "..table.concat(hex," "))
local W,H = 256,240
local HDR = len - W*H*4          -- robust: pixel data is the LAST W*H*4 bytes
note("computed HDR="..HDR.."  (pixel (x,y) A at 1-based "..(HDR+1).."+(y*W+x)*4)")
-- distinct colors over FULL image
local colmap={}; local colors={}; local count={}
local function cidx(r,g,b)
  local k=r*65536+g*256+b
  if not colmap[k] then colmap[k]=#colors+1; colors[#colors+1]={r,g,b}; count[#colors+1]=0 end
  count[colmap[k]]=count[colmap[k]]+1
  return colmap[k]
end
for y=0,H-1 do for x=0,W-1 do
  local base=HDR+1+(y*W+x)*4
  cidx(gb(base+1),gb(base+2),gb(base+3))
end end
note("DISTINCT="..#colors)
local chars="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
for i=1,#colors do
  note(string.format("  [%s] RGB(%d,%d,%d) count=%d",chars:sub(math.min(i,36),math.min(i,36)),colors[i][1],colors[i][2],colors[i][3],count[i]))
end
-- ASCII dump: top 48 rows, full width
local rows=math.min(48,H)
for y=0,rows-1 do
  local t={}
  for x=0,W-1 do
    local base=HDR+1+(y*W+x)*4
    local idx=cidx(gb(base+1),gb(base+2),gb(base+3))
    t[#t+1]=chars:sub(math.min(idx,36),math.min(idx,36))
  end
  note(string.format("y%03d|%s|",y,table.concat(t)))
end
note("done")
log:close()
os.exit()
