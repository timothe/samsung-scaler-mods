# samsung-scaler-mods

Custom firmware patches for Samsung monitors with MStar MST9U scalers (AEON R2 CPU). Fixes real
annoyances — grey flicker under FreeSync, missing auto-input switching — and adds DDC/CI
reporting of real monitor state. Includes build tooling, a cross-OS client with HTTP API, and
Ghidra scripts for the AEON R2 architecture.

> **Warning.** Flashing modified firmware can permanently disable your monitor and voids the warranty. Recovery
> may require opening it and an external SPI programmer. Read [docs/safety.md](docs/safety.md).
>
> Not affiliated with or endorsed by Samsung or MStar/MediaTek. No vendor firmware is included: you download
> the official file from Samsung Support and the tools patch it locally.

## Supported monitors

| Monitor | Firmware | Patches | Flash method | State |
|---|---|---|---|---|
| **[LC27G75T](docs/targets/lc27g75t/overview.md)** (Odyssey G7, 27") | 1016.1 | Grey flicker fix, auto-input switch, standby wake, dither-off | USB (OSD menu) | Tested on 1 unit |
| [LC34G55T](docs/targets/lc34g55t/overview.md) (Odyssey G5, 34") | 1006.0 | DDC/CI event ring, VCP 0x60 fix | ISP (AMD GPU) | Flashed and verified |
| LC34G55T | 1012.1 | — | — | Addresses differ; not ported |

## What the patches fix

### LC27G75T — Grey flicker + auto-input switch + dither-off

- **Grey flicker under FreeSync:** Forces non-VRR brightness curves, eliminating the wider PWM swings that cause
  visible flicker on grey tones. VRR refresh rate itself is unaffected.
- **Auto-input switching:** Polls sync/lock status on all 3 ports (2× DP, 1× HDMI). When the current input loses
  signal (PC sleeps or is turned off), the monitor switches to another active input after a short debounce.
- **Dither-off:** Disables the scaler's output dither, which eliminates fine vertical banding (1–2 px pitch stripes)
  visible on dark grey areas when bright content is nearby (e.g. YouTube ambient mode, app overlays). No visible
  trade-off at 8-bit input; at 10-bit, smooth gradients may show slight banding.

**[Getting started →](docs/guides/lc27g75t.md)** — download, build, flash via USB, all in 10 minutes.
**[Grey flicker test →](docs/targets/lc27g75t/grey-flicker-test.html)** — verify the fix is working on your unit.

### LC34G55T — DDC/CI event reporting

- `Get VCP 0x60` reports the input actually on screen (stock answered with the port you asked from).
- A 64-entry event ring with a 10 ms clock: boot, input changes (DDC, buttons or auto), signal, sync, power,
  OSD state, every settings byte that changes, and a firmware verdict for each switch request (done or failed).
- Memory read, settings write and menu-item apply, all over standard Get/Set VCP (codes `0xEA..0xF6`), so stock
  OS APIs work. Spec: [docs/protocol/vcp-interface.md](docs/protocol/vcp-interface.md).

## Quick start

### LC27G75T (USB flash)

```bash
uv sync
uv run mfw build <samsung-firmware.bin> \
    --listing firmware/targets/lc27g75t/listings/1016.1/v6-full.lst \
    --out patched.bin
```

Copy `patched.bin` to a FAT32 USB drive (rename to a version above 1016.1, e.g. `M-TG700CCAA-1017.1[9222].bin`), then
**Menu → Support → Software Update** on the monitor. Full guide: [docs/guides/lc27g75t.md](docs/guides/lc27g75t.md).

### LC34G55T (ISP flash)

[Dump](docs/guides/dump.md) twice and compare hashes, [build](docs/guides/build.md) with `mfw`,
[flash](docs/guides/flash.md) over ISP, and keep the [recovery](docs/guides/recover.md) steps at hand.

### Client (LC34G55T only)

```bash
uv sync
uv run monitor-events status                 # live state from the patched monitor
uv run monitor-events switch dp              # switch and wait for the firmware's verdict
uv run monitor-events serve                  # API + UI on http://127.0.0.1:8765/
```

API: [docs/protocol/http-api.md](docs/protocol/http-api.md). On Windows: `client/start-monitor-ui.cmd`.

## Layout

| Path | Contents |
|---|---|
| `firmware/targets/<model>/` | target facts, per-version address maps with guards, patch sources, golden listings |
| `tools/mfw/` | `mfw`: identify, verify, check listings, guarded rebuild (Python) |
| `tools/ghidra/` | Ghidra headless scripts, including the AEON assembler |
| `tools/windows/` | ISP dump/flash and DDC tools over AMD ADL (PowerShell + C#) |
| `client/` | `monitor-events`: protocol client, CLI, HTTP API, web UI, fake monitor |
| `docs/` | protocol, hardware, guides, ADRs, per-monitor pages and research journal |

## Documentation

[docs/index.md](docs/index.md) · [ADRs](docs/adr/README.md) · [roadmap](docs/roadmap.md) ·
[LC27G75T](docs/targets/lc27g75t/overview.md) · [LC34G55T](docs/targets/lc34g55t/overview.md)

## Contributing

This has been tested on exactly one monitor by one person. If you have an LC27G75T (or a related G7 model with
the same MST9U4 scaler), testing and reports are very welcome:

- **Dither-off patch:** The vertical banding that this patch fixes is hard to reproduce with static test patterns.
  It appears on dark grey areas when bright content is elsewhere on screen (YouTube ambient mode is a reliable
  trigger on stock firmware). If you can reproduce it consistently, or build a better test for it, please open
  an issue.
- **Different GPU/cable combinations:** Auto-input switching and standby wake behaviour depend on how the GPU
  manages the display link during sleep. Reports from different setups (AMD, Intel, different DP/HDMI cables)
  help map what works.
- **10-bit colour depth:** The dither-off patch has no visible effect at 8-bit input, but could cause slight
  gradient banding at 10-bit. If you run 10-bit output (e.g. Nvidia with DP), testing for banding on smooth
  gradients would be valuable.

## License

Code: [MIT](LICENSE). Documentation: CC BY 4.0. The licenses cover this repository's own content only and grant
nothing over Samsung's or MStar's firmware.
