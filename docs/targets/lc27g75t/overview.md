# Samsung LC27G75T (Odyssey G7, 27")

2560 × 1440, 240 Hz VA panel, FreeSync Premium. Scaler: MStar MST9U4. CPU: AEON R2 (OpenRISC). Flash: Winbond W25Q64 (8 MB).

Three inputs: DisplayPort 1, DisplayPort 2, HDMI.

## Firmware

| Version | Build | Status |
|---|---|---|
| M-TG700CCAA-1016.1 | 1016.1 | Patched (v3) |

Download from [Samsung Support](https://www.samsung.com/us/support/) → search "LC27G75T" → Software/Firmware.
The file is named `M-TG700CCAA-1016.1[9222].bin` (3.5 MB). Keep it as your rollback image.

## Patch v3

Two fixes, independent of each other:

### 1. Grey flicker fix

**Problem:** Under Adaptive-Sync / FreeSync, the monitor uses wider brightness curves for PWM backlight control. On VA panels this causes visible flicker on grey tones — a well-known complaint for this model line.

**Fix:** Forces the non-FreeSync brightness curves at four code sites. The backlight level under VRR becomes identical to stock non-VRR behavior. VRR itself (variable refresh rate) still works — only the backlight curve selection changes.

**Trade-off:** Peak brightness under VRR drops about 15–23% compared to stock VRR (but matches stock non-VRR). HDR is unaffected (separate code path).

### 2. Auto-input switch

**Problem:** The monitor does not automatically switch between inputs based on which PC is active. If you have two PCs connected and one goes to sleep, the monitor stays on the dark input.

**Fix:** Hooks the main loop to poll sync/lock status on all three ports using the stock `0x26E556` function (cable-detect + DP link-lock / HDMI clock activity). When the current port loses its signal, a 30-iteration debounce counts down, then the patch scans all ports and switches to the first one with an active signal.

**Scan priority:** DP1 → DP2 → HDMI.

**Behavior:**
- Both PCs active: no switching, stays on current input.
- Current PC sleeps: switches to the other active input after the debounce period.
- Both PCs sleep: scans repeatedly, switches when one wakes up.
- Manual OSD input selection still works as before.

**Known limitations:**
- The OSD source menu highlight is not updated after an automatic switch (cosmetic — the actual input is correct).
- The debounce is iteration-based, not time-based, so the delay depends on main-loop speed.

## Building and flashing

See [Getting started with the LC27G75T](../../guides/lc27g75t.md).
