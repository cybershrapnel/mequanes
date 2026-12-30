
local log = io.open("C:/Users/shrap/mequanes/rom/build/probe14.txt","w")
local function note(s) log:write(s,"\n") log:flush() end
for i=1,120 do emu.frameadvance() end
local s = gui.gdscreenshot(false)
local len = #s
note("len="..len)
local function gb(o) local v=string.byte(s,o) return v or 0 end
local function u16(o) return gb(o)+gb(o+1)*256 end
local function u32(o) return gb(o)+gb(o+1)*256+gb(o+2)*65536+gb(o+3)*16777216 end
note("bmpSizeField="..u32(3).." pixelOffset="..u32(11).." hdrSize="..u32(15).." width="..u32(19).." height="..u32(23).." bpp="..u16(29).." compress="..u32(31))
local hex={} for i=1,54 do hex[#hex+1]=string.format("%02X",gb(i)) end
note("hdr: "..table.concat(hex," "))
local poff=u32(11); local W=u32(19); local H=u32(23)
if H<0 then H=-H end
if W<1 or W>1024 then W=256 end
if H<1 or H>1024 then H=240 end
note("using poff="..poff.." W="..W.." H="..H.." maxbyte="..(poff+W*H*4))
-- distinct colors (sample every 3 px)
local colmap={}; local colors={}
local function cidx(r,g,b)
  local k=r*65536+g*256+b
  if not colmap[k] then colmap[k]=#colors+1; colors[#colors+1]={r,g,b} end
  return colmap[k]
end
for y=0,H-1,3 do for x=0,W-1,3 do
  local b=poff+(y*W+x)*4+1
  cidx(gb(b+1),gb(b+2),gb(b+3))
end end
note("distinct="..#colors)
local chars="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
for i=1,#colors do note(string.format("  [%s] RGB(%d,%d,%d)",chars:sub(i,i),colors[i][1],colors[i][2],colors[i][3])) end
-- ASCII dump: top 32 rows, full width
local rows=math.min(32,H)
for y=0,rows-1 do
  local t={}
  for x=0,W-1 do
    local b=poff+(y*W+x)*4+1
    local idx=cidx(gb(b+1),gb(b+2),gb(b+3))
    t[#t+1]=chars:sub(idx,idx)
  end
  note(string.format("y%03d|%s|",y,table.concat(t)))
end
note("done")
log:close()
os.exit()
