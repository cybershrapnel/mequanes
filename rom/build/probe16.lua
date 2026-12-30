
local log = io.open("C:/Users/shrap/mequanes/rom/build/probe16.txt","w")
local function note(s) log:write(s,"\n") log:flush() end
-- frameadvance at TOP LEVEL (it yields to the emulator; cannot be inside pcall)
for i=1,120 do emu.frameadvance() end
local s = gui.gdscreenshot(false)
if not s then note("gdscreenshot nil") note("done") log:close() os.exit() end
note("len="..#s)
local function gb(o) local v=string.byte(s,o) return v or 0 end
local hex={} for i=1,16 do hex[#hex+1]=string.format("%02X",gb(i)) end
note("first16: "..table.concat(hex," "))
local W,H=256,240
local HDR=#s-W*H*4
note("HDR="..HDR)
local ok,err=pcall(function()
  local chars="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
  local colmap={}; local colors={}
  local function cidx(r,g,b)
    local k=r*65536+g*256+b
    if not colmap[k] then colmap[k]=#colors+1; colors[#colors+1]={r,g,b} end
    return colmap[k]
  end
  local map={}
  for y=0,H-1,8 do
    local t={}
    for x=0,W-1,8 do
      local base=HDR+1+(y*W+x)*4
      local idx=cidx(gb(base+1),gb(base+2),gb(base+3))
      t[#t+1]=chars:sub(math.min(idx,36),math.min(idx,36))
    end
    map[#map+1]=string.format("y%03d|%s|",y,table.concat(t))
  end
  note("DISTINCT="..#colors)
  for i=1,#colors do note(string.format("  [%s] RGB(%d,%d,%d)",chars:sub(i,i),colors[i][1],colors[i][2],colors[i][3])) end
  for _,r in ipairs(map) do note(r) end
end)
if not ok then note("SCAN ERROR: "..tostring(err)) end
note("done")
log:close()
os.exit()
