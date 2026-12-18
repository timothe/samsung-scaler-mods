# G7 firmware patch v3 (LC27G75T, firmware M-TG700CCAA-1016.1)
# Assembled against the full RAM image (prefix + AP at 0x200000).
#
# Two patches:
#   1. Grey flicker fix: forces non-FreeSync brightness curves even when
#      Adaptive-Sync is active, eliminating the wider PWM swings that cause
#      grey-tone flicker on VA panels under VRR.
#   2. Auto-input switch: hooks the main loop to poll sync/lock status on all
#      3 ports (2x DP, 1x HDMI) via stock 0x26E556 (cable-detect + link-lock).
#      Uses a down-counter debounce (90 iterations, ~1.5 s) before switching.
#
# Port mapping (from port struct at 0x3CDEF4):
#   port 0 = DP1 (hw id 6), port 1 = DP2 (hw id 5), port 2 = HDMI (hw id 2).
# Scan priority: DP1 → DP2 → HDMI.
#
# Register convention: hook code uses r3..r7 only, saves r9 around jal.
# Return values in r3 (confirmed from stock callers).
#
# Debounce counter at 0x479000 (writable RAM, outside MIU-protected range).
# Zero-init from image. signal_ok arms to 30; no-signal decrements; zero
# triggers scan and re-arm. At boot (counter=0), first no-signal scans
# immediately — desired: switch to an active port if the current one is dark.

# ================================================================ grey flicker fix

@0x20E676
b.ori r7,r0,0x0000              # was: b.lbz r7,0xBE79(r7) (FreeSync flag)

@0x20E6AE
b.ori r7,r0,0x0000

@0x20E713
b.ori r7,r0,0x0000

@0x20E790
b.ori r7,r0,0x0000

# ================================================================ auto-input switch

@0x26F0FC
b.jal @poll                      # was: b.jal 0x214509 (DDC service)

# ---------------------------------------------------------------- cave
@0x395E40
poll:
b.addi r1,r1,-0xC
b.sw 0x4(r1),r9                 # save link register
b.jal 0x214509                   # original DDC service

# read current port
b.jal @getport                   # r5 = active port
b.sb 0x8(r1),r5                 # save on stack

# check sync/lock on current port
b.mov r3,r5
b.jal 0x26E556                   # r3 = sync_check(port): cable + link-lock
b.bnei r3,0x0,@signal_ok        # signal present -> arm counter

# ------ no signal: debounce (down-counter) ------
b.movhi r7,0x48
b.lbz r3,-0x7000(r7)            # r3 = debounce counter (0x479000)
b.beqi r3,0x0,@do_switch        # counter hit zero -> try switch

# decrement counter: add 0xFF (= subtract 1 for byte), store low byte
b.ori r4,r0,0xFF
b.add r3,r3,r4                  # r3 += 255 (low byte = r3 - 1)
b.sb -0x7000(r7),r3             # store (sb writes low byte only)
b.j @poll_done

signal_ok:
# signal present: arm/re-arm debounce counter to threshold (90 ≈ 1.5 s)
b.movhi r7,0x48
b.ori r3,r0,0x5A                # r3 = 90
b.sb -0x7000(r7),r3             # counter = 30
b.j @poll_done

do_switch:
# counter reached 0: scan all ports for signal.
# r7 = 0x480000 (from movhi, no call between)
# re-arm counter immediately (even if no port found)
b.ori r3,r0,0x5A
b.sb -0x7000(r7),r3             # counter = 90 (re-arm)

# --- try port 0 ---
b.lbz r5,0x8(r1)                # reload current port
b.beqi r5,0x0,@try1             # current is port 0, skip
b.movi r3,0x0
b.jal 0x26E556                   # sync on port 0?
b.beqi r3,0x0,@try1             # no signal
b.movi r3,0x0                   # window = 0
b.movi r4,0x0                   # port 0 (DP1)
b.jal 0x26D6B3                   # switch_port
b.j @poll_done

try1:
# --- try port 1 ---
b.lbz r5,0x8(r1)
b.beqi r5,0x1,@try2             # current is port 1, skip
b.movi r3,0x1
b.jal 0x26E556                   # sync on port 1?
b.beqi r3,0x0,@try2             # no signal
b.movi r3,0x0                   # window = 0
b.movi r4,0x1                   # port 1 (DP2)
b.jal 0x26D6B3                   # switch_port
b.j @poll_done

try2:
# --- try port 2 ---
b.lbz r5,0x8(r1)
b.beqi r5,0x2,@poll_done        # current is port 2, skip
b.movi r3,0x2
b.jal 0x26E556                   # sync on port 2?
b.beqi r3,0x0,@poll_done        # no signal -> give up
b.movi r3,0x0                   # window = 0
b.movi r4,0x2                   # port 2 (HDMI)
b.jal 0x26D6B3                   # switch_port

poll_done:
b.lwz r9,0x4(r1)
b.addi r1,r1,0xC
b.jr r9

# r5 = active port of window 0; clobbers r6
getport:
b.movhi r6,0x3D
b.lwz r6,-0x139C(r6)            # r6 = config struct (0x3CEC64)
b.lbz r5,0xE5(r6)               # active port (window 0, always at +0xE5)
b.jr r9
