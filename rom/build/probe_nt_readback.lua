-- probe_nt_readback.lua — read the nametable directly after game over.
local OUT = "C:/Users/shrap/mequanes/rom/build/"
local log = io.open(OUT .. "probe_nt_readback.txt", "w")
local function note(s) log:write(tostring(s), "\n") log:flush() end
local function rd(a) return memory.readbyte(a) end
local function state() return rd(0x0308) end

local f = 0
local function crash()
  local py = rd(0x0303)
  local tmin, ty = 999, nil
  for i = 0, 2 do
    local ox = rd(0x0207 + i * 4)
    local oy = rd(0x0204 + i * 4)
    if ox >= 16 and ox <= 220 and ox < tmin then tmin, ty = ox, oy end
  end
  if not ty then return nil end
  if py < ty - 4 then return { down = true }
  elseif py > ty + 4 then return { up = true } end
  return nil
end

-- verify ppu.readbyte semantics on the TITLE screen first
local ok, v = pcall(function() return ppu.readbyte(0x2000) end)
note("ppu.readbyte(0x2000) ok=" .. tostring(ok) .. " val=" .. tostring(v) .. " (expect 13=checker)")
ok, v = pcall(function() return ppu.readbyte(0x21CC) end)
note("ppu.readbyte(0x21CC) ok=" .. tostring(ok) .. " val=" .. tostring(v) .. " (expect 14='M')")

-- boot -> PLAY
for i = 1, 40 do joypad.set(1, {}); emu.frameadvance(); f = f + 1 end
for i = 1, 30 do joypad.set(1, {start=true}); emu.frameadvance(); f = f + 1
  if state() == 1 then break end end
for i = 1, 10 do joypad.set(1, {}); emu.frameadvance(); f = f + 1 end
note("in play: state=" .. state() .. " f=" .. f)

-- crash to game over
local guard = 0
while state() ~= 2 and guard < 1600 do
  joypad.set(1, crash() or {})
  emu.frameadvance()
  f = f + 1
  guard = guard + 1
end
note("game over: state=" .. state() .. " score=" .. rd(0x0300) .. " f=" .. f)
-- settle: a few frames so any in-flight redraw completes
for i = 1, 10 do joypad.set(1, {}); emu.frameadvance(); f = f + 1 end

-- read nametable rows 12-14 and 24-27, cols 0-31
local function row(hexaddr)
  local t = {}
  for c = 0, 31 do
    local ok2, v2 = pcall(function() return ppu.readbyte(hexaddr + c) end)
    t[c+1] = ok2 and string.format("%02X", v2) or "??"
  end
  return table.concat(t, " ")
end
note("NT row 12 ($2180): " .. row(0x2180))
note("NT row 13 ($21A0): " .. row(0x21A0))
note("NT row 14 ($21C0): " .. row(0x21C0))
note("NT row 18 ($2240): " .. row(0x2240))
note("NT row 24 ($2300): " .. row(0x2300))
note("NT row 25 ($2320): " .. row(0x2320))
note("NT row 26 ($2340): " .. row(0x2340))
note("DONE READBACK")
log:close()
os.exit()
