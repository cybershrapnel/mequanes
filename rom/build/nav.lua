-- nav.lua — shared FCEUX helper: walk the overworld hub into the combat arena.
-- Usage from a probe:
--   dofile("C:/Users/shrap/mequanes/rom/build/nav.lua")
--   ... START press + settle frames ...
--   to_arena()
function to_arena(cap)
  cap = cap or 900   -- M10+: 5 screens (gate at 4) needs ~604 frames; keep margin
  for i = 1, cap do
    if memory.readbyte(0x0F) == 1 then
      joypad.set(1, {})
      return true
    end
    joypad.set(1, { right = true })   -- re-asserted every frame (FCEUX quirk)
    emu.frameadvance()
  end
  joypad.set(1, {})
  return memory.readbyte(0x0F) == 1
end