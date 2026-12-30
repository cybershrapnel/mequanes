-- probe12: Write to $4017 every frame to clear the frame counter IRQ
LOG = "C:/Users/shrap/mequanes/rom/build/probe12.txt"
log = io.open(LOG, "w")

function note(s)
  log:write(s .. "\n")
  log:flush()
end

note("probe12: APU IRQ inhibit test")
note("Writing $4017=0x40 every frame to clear FCEU_IQFCOUNT")

FRAME = 0

function frame_cb()
  FRAME = FRAME + 1
  
  -- Write to $4017 bit 6 (IRQ inhibit) to clear the frame counter IRQ
  -- This should call X6502_IRQEnd(FCEU_IQFCOUNT) in the emulator
  memory.writebyte(0x4017, 0x40)
  
  if FRAME <= 5 or FRAME % 32 == 0 then
    local pc = memory.getregister("pc")
    local pal01 = memory.readbyte(0x3F01)
    local pal02 = memory.readbyte(0x3F02)
    local pal03 = memory.readbyte(0x3F03)
    local stat = memory.readbyte(0x2002)
    local s = memory.getregister("s")
    note(string.format("FRAME=%d pc=$%04X s=$%02X stat=$%02X pal01=%02X pal02=%02X pal03=%02X",
      FRAME, pc, s, stat, pal01, pal02, pal03))
  end
  
  if FRAME >= 150 then
    note("Reached frame 150, closing")
    log:close()
    emu.fade()  -- Attempt to exit
    os.exit()
  end
end

emu.registerafter(frame_cb)
note("Script loaded, waiting for frames...")