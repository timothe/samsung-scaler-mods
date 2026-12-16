# Samsung LC27G75T (Odyssey G7, 27")

2560 x 1440, 240 Hz VA panel, FreeSync Premium. Scaler: MStar MST9U4. CPU: AEON R2 (OpenRISC). Flash: Winbond W25Q64 (8 MB).

Three inputs: DisplayPort 1, DisplayPort 2, HDMI.

## What the patch does

1. **Fixes grey flicker.** The monitor no longer flickers on grey tones when FreeSync / Adaptive-Sync is on. VRR itself still works -- only the backlight dimming curve changes.
2. **Adds automatic input switching.** When you turn off one PC, the monitor switches to the other active input. Works across all three ports, including when the monitor has gone to sleep.

The OSD menu, settings, HDR, and everything else work as before.

## Rollback

The patch is applied through Samsung's own Software Update menu (USB drive). To go back to stock firmware, flash the original Samsung firmware file using the exact same USB method -- no opening the monitor, no special tools. See [rollback instructions](../../guides/lc27g75t.md#rolling-back).

> **Warning.** Flashing modified firmware always carries some risk and voids the warranty. Read
> [safety.md](../../safety.md) before proceeding.

## Testing so far

Tested on **one unit** (LC27G75TQSRXXU, firmware 1016.1) by the author:

- **Grey flicker:** Ran a [dedicated test page](grey-flicker-test.html) with static grey patches (values 10--220), animated grey faders, gradient sweeps and a checkerboard stress test, all fullscreen with FreeSync enabled. No flicker observed.
- **Auto-input switch (active):** Mac on HDMI, PC on DP. Turned PC off, monitor switched to Mac. Turned Mac off, turned PC on, monitor switched to PC. Both directions work.
- **Auto-input switch (standby):** Switched to DP manually, turned PC off. Monitor went to sleep (no signal). Turned Mac on, monitor woke up and switched to HDMI on its own.
- **OSD and manual switching:** Menu button, input selection, all settings menus work normally.
- **Rollback:** Flashed the original Samsung firmware via USB to confirm rollback works, then re-applied the patch.

If you have this monitor and can test, please open an issue with your results.

## Firmware

| Version | Build | Patch | Status |
|---|---|---|---|
| M-TG700CCAA-1016.1 | 1016.1 | v4 | Tested on 1 unit |

Download from [Samsung Support](https://www.samsung.com/us/support/) -- search "LC27G75T" -- Software/Firmware.
The file is named `M-TG700CCAA-1016.1[9222].bin` (3.5 MB). Keep it as your rollback image.

## Technical details

### Grey flicker fix

Forces the non-FreeSync brightness curves at four code sites. The backlight level under VRR becomes identical to stock non-VRR behavior. VRR refresh rate is unaffected.

**Trade-off:** Peak brightness under VRR drops about 15--23% compared to stock VRR (but matches stock non-VRR). HDR is unaffected (separate code path).

### Auto-input switch

Hooks the main loop to poll sync/lock status on all three ports (cable-detect + DP link-lock / HDMI clock activity). When the current port loses signal, a 30-iteration debounce counts down, then the patch scans all ports and switches to the first one with an active signal. Priority: DP1, DP2, HDMI.

### Standby wake on any port

Before the CPU parks for power-saving standby, the patch widens the PM controller's wake mask from "current port only" to all three ports. When any port gets a signal during standby, the monitor wakes up and the auto-switch above takes over. Only affects no-signal standby -- the power button still turns the monitor fully off.

### Known limitations

- The OSD source menu highlight is not updated after an automatic switch (cosmetic -- the actual input is correct).
- If a sleeping computer periodically pokes a port (HDMI CEC, DP AUX keep-alive), the monitor could wake briefly and go back to sleep. Not observed in testing.

## Building and flashing

See [Getting started with the LC27G75T](../../guides/lc27g75t.md).
