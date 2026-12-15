# v1: Get VCP 0x60 reports the real active input on the LC27G75T (Odyssey G7).
# Assembled against the full RAM image (prefix + AP at 0x200000).
#
# Patches only the Get VCP dispatch table entry for 0x60 to point to a handler in the code cave.
# The handler follows the stock Get handler template (utility function calls + shared epilogue),
# NOT the LC34G55T direct-register-write approach (the G7 DDC reply mechanism is different).
#
# Port mapping (same as LC34G55T):
#   port 0 -> 0x09 (DisplayPort)
#   port 1 -> 0x06 (HDMI)
#   else   -> 0x0A (unknown)

# ---------------------------------------------------------------- table redirect
@0x3876BC                       # Get VCP table + 0x60*4
.le32 @get60                    # redirect to our handler in the cave

# ---------------------------------------------------------------- code cave
@0x395DC4
get60:
b.movhi r10,0x45                # r10 = 0x450000 (DDC state base)
b.lhz r3,0x66fa(r10)           # r3 = VCP code (set by dispatch)
b.movi r4,0x1
b.jal 0x2ac699                  # mark_readable(vcp, 1)

b.lhz r3,0x66fa(r10)           # r3 = VCP code
b.jal 0x2ac515                  # clear(vcp)

b.ori r3,r0,0x1a3
b.movi r4,0x0
b.jal 0x2ac81e                  # set_cap(0x1A3, 0)

# read actual input port from config struct
b.movhi r6,0x3d                 # r6 = 0x3D0000
b.lwz r6,-0x139c(r6)           # r6 = *(0x3CEC64) = config struct ptr
b.lbz r7,0xe4(r6)              # r7 = port index offset
b.add r6,r6,r7                 # r6 = cfg + offset
b.lbz r5,0xe5(r6)              # r5 = active port number

# map port to VCP 0x60 value
b.ori r4,r0,0x9                # default r4 = 0x09 (DP)
b.beqi r5,0x0,@set_val         # port 0 -> DP
b.ori r4,r0,0x6                # r4 = 0x06 (HDMI)
b.beqi r5,0x1,@set_val         # port 1 -> HDMI
b.ori r4,r0,0xa                # r4 = 0x0A (other)
set_val:

b.lhz r3,0x66fa(r10)           # r3 = VCP code
b.ori r5,r0,0x2b9              # r5 = kind
b.jal 0x294be0                  # set_reply(vcp, value, 0x2B9)

b.ori r3,r0,0xffff
b.jal 0x29488c                  # set_current(0xFFFF) = clear

b.movi r3,0x0
b.jal 0x2ac2d1                  # finalize(0)

b.ori r3,r0,0x1d
b.jal 0x29690e                  # send_notify(0x1D)

b.j 0x2987c7                   # shared epilogue (restore + return)
