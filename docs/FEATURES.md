# Feature plan and feasibility

This is the working feature matrix for AmethystOS. It separates what we can
build well from what is technically impossible, proprietary, or legally risky.
The goal is a clean daily driver, not a pile of cloned HyperOS apps.

## Principles

1. **Boot and stay stable first.** Every feature lands behind a test and a
   rollback path.
2. **Open where possible.** Use AOSP/LineageOS/open-source components for the
   base; keep proprietary blobs only where the hardware requires them.
3. **No piracy or closed-source app bundling.** We do not redistribute MIUI
   Camera code, HyperOS apps, Xiaomi AI models, or paid services.
4. **Measure, don't guess.** Performance and battery changes need before/after
   numbers.
5. **One coherent UI.** No duplicate camera apps, duplicate settings pages, or
   random third-party skins.

## Camera

| Idea | Reality | Plan |
|---|---|---|
| Aperture-only camera | MIUI Camera is closed-source, 378 MB of vendor app/blobs, and cannot be ported into Aperture. Aperture is CameraX-based and open. | Drop MIUI Camera and its vendor trees. Ship Aperture only, with per-sensor profiles. |
| Per-sensor profiles | The firmware exposes Samsung S5KHP3/OVX8000 (main), Sony IMX355 (ultrawide), Samsung S5KJN1 (tele), OmniVision OV02B10 (macro) and OV20B40 (front) variants. | Probe Camera2 at runtime; map physical cameras to roles; expose only present lenses and stream sizes. See [CAMERA.md](CAMERA.md). |
| Aperture improvements | CameraX exposes stabilization, frame rate, HDR where the HAL supports it, grid/level, QR, timelapse, slow motion and lens selection. | Fork Aperture and add: lens picker, high-res where Camera2 interop works, RAW, pro controls, watermark, level/grid, 4K/60 and stabilization toggles. |
| Camera launcher integration | Android camera intents and lock-screen shortcuts are standard. | Single default camera (Aperture) and a Quick Settings camera tile. |
| Portrait/night/AI beautify parity | These are Xiaomi app + model features. | Not portable. Use open HDR/night modes only where the HAL advertises them; document the gap. |

Milestone: **0.3** (switcher, default, Aperture feature pass), **0.4** (deeper
Camera2/high-res work if the HAL exposes it).

## Audio

| Idea | Reality | Plan |
|---|---|---|
| Dolby and ViPER in Settings → Sound | Both ship as apps with their own activities; Dolby is open (`hardware/dolby`), ViPER is source-available with a binary engine. | Add an **Audio & effects** dashboard inside `AmethystParts` (injected into Settings via `IA_SETTINGS`, no Settings fork) with Dolby on/off + preset, ViPER on/off + profile, and links to the advanced UIs. |
| Coexistence & audio chain safety | Running Dolby (DAX3) and ViPER simultaneously can double-process audio, cause clipping/latency, or conflict with audio offload/Bluetooth. | Verify `audio_effects_dolby.xml` vs ViPER chain order on hardware; default to a **safe-routing / mutual-exclusion guard** (warn or toggle the other off) unless both are verified clean together. |
| Quick access | Standard Android surfaces. | Quick Settings tiles for Dolby and ViPER; a long-press opens the dashboard. |
| Native per-app audio | Android has per-app volume/routing; effects are global. | Start global, then evaluate per-output profiles (speaker/headphones/Bluetooth). |
| Don't break calls | The audio HAL and Dolby/ViPER can conflict. | Test calls, VoIP, speaker, headphones and USB-C before every release. |

Milestone: **0.3** for the dashboard and tiles; **0.4** for native control if the
apps expose stable intents.

## Performance and battery

| Idea | Reality | Plan |
|---|---|---|
| Long battery + good performance | Tuning is a trade-off; aggressive tweaks cause jank, heat or instability. | Three user profiles (Battery, Balanced, Performance) with measured defaults. See [PERFORMANCE.md](PERFORMANCE.md). |
| Power HAL / scheduler | The device tree has libperfmgr/ADPF. BluedMC has GAME, LOW_POWER and EXPENSIVE_RENDERING hints. | Cherry-pick the safe power-hint commits into our device tree; validate with frame timing and drain tests. |
| Thermal | The quiet_therm patch enables skin temperature and headroom. | Ship a tuned thermal profile; avoid throttling that makes the UI stutter. |
| Kernel | Current build uses the prebuilt GKI 6.1 kit. An OSS kernel exists but is a larger risk. | Tune the prebuilt kernel via sysctl/power HAL first; evaluate OSS kernel in 0.3 behind a separate build. |
| Memory | zram/LMKD tuning can help or hurt. | Measure zram size, swappiness and LMKD; keep the stock values unless a test wins. |
| Charging | LineageOS has charge control. | Add charge limit (80%), bypass charging where the hardware supports it, and a battery-health note. |
| Background drain | Doze and background limits matter more than CPU tweaks. | Tune deviceidle, wakelocks, Wi-Fi power save and app standby; measure overnight drain. |
| Gaming | Game Mode API + performance profile. | Add a Game mode tile and per-game profile later. |

Milestone: **0.2** for profiles and safe tuning (chosen focus); **0.3** for
kernel/thermal deep dives.

## UI and design

| Idea | Reality | Plan |
|---|---|---|
| Elegant, smooth UI | LineageOS 24 / Android 17 already has Material 3 Expressive and dynamic color. | Keep the base, remove duplication, and apply a consistent AmethystOS layer. See [DESIGN.md](DESIGN.md). |
| Fonts and icons | Fonts need a redistributable license; icons need a complete pack. | Inter or Roboto + themed icons/Lawnicons; no unlicensed Google Sans. |
| Motion | Animation scale changes are cheap; real smoothness needs frame timing. | Default to 0.8× scales, predictive back, blur where it doesn't hurt jank. Validate on 60/120 Hz. |
| Boot animation/wallpaper | Already generated. | Wire in after the first boot; keep the generator as the source of truth. |
| Clean app set | Every extra app is maintenance and attack surface. | Ship LineageOS 24's modern suite (Aperture, Glimpse, Twelve, Etar, Recorder, Seedvault) + AOSP Dialer (`DialerOverlayAmethyst` for telephony/emergency safety) + `AmethystParts`; catalogue user-updatable FOSS upgrades (Fossify Contacts, QUIK SMS, Material Files, HeliBoard, Cromite, KDE Connect) in [`apps/recommended-apps.json`](../apps/recommended-apps.json). |

Milestone: **0.4** for identity and polish.

## HyperOS parity

| HyperOS feature | Approach | Feasibility |
|---|---|---|
| MIUI Camera modes | Aperture + Camera2 profiles; no MIUI modes | Partial, open only |
| Dolby Atmos | hardware/dolby + Settings dashboard | Yes |
| ViPER / Hi-Res | ViPER package + Settings dashboard | Yes |
| Battery profiles / ultra saver | AmethystOS Performance panel | Yes |
| Charge limit / bypass charging | Lineage charge control + kernel | Yes, hardware permitting |
| Refresh rate control / AOD | Lineage display settings + 60 Hz AOD patch | Yes |
| Double-tap to wake/sleep | Kernel/Lineage gestures | Yes |
| Three-finger screenshot / long / partial screenshot | Lineage features | Yes |
| App cloning / dual apps | Native AOSP **Private Space** (Android 15+) or work profile | Yes (native) |
| Second space | Native AOSP **Private Space** + secondary user | Yes (native) |
| Call recording | AOSP Dialer where legally allowed | Region-dependent |
| IR blaster | Open IR app / Lineage IR | Yes if hardware present |
| Sidebar | Open sidebar app or custom | Partial |
| Floating windows | Freeform/desktop mode | Yes |
| Game Turbo | Android Game Mode + profile | Partial |
| Video toolbox | Per-app refresh/resolution where possible | Partial |
| AI subtitle/translation/eraser | Proprietary models; no clean open equivalent | No (non-goal) |
| Super wallpapers | Open wallpaper app or static assets | Partial |
| Charging animation | Custom charging animation | Yes |
| Privacy watermark | Proprietary | No |
| Clipboard/privacy indicators | AOSP privacy features | Yes |
| Mi Share / Xiaomi interconnect | Proprietary | No; use open alternatives (KDE Connect, etc.) |
| Xiaomi Cloud | Proprietary | No; document Nextcloud/immich |
| eSIM switcher | Hardware/SKU dependent | Test only |
| Desktop/dock mode | Wireless cast + freeform + taskbar | Partial; see [DESKTOP.md](DESKTOP.md) |

Milestone: **after 0.4**, one feature at a time; do not chase features that require
Xiaomi servers or proprietary models.

## Desktop / dock mode

Xiaomi states that the Redmi Note 14 Pro+ 5G has **no wired video output over
USB-C**. A Motorola Ready For / Samsung DeX-style wired dock is therefore not
possible on stock hardware. The device does support Wi-Fi Display (WFD).

We can still build a genuinely useful **AmethystOS Desk** mode by combining **Android 17's native Desktop Windowing** with two transport paths:

- **Wireless Desk (TV/monitor):** cast over Miracast/WFD with native desktop windows, built-in taskbar, Bluetooth HID keyboard/mouse, and phone-as-touchpad;
- **Wired USB-C Desk (laptop/mini-PC/SBC):** low-latency 60 fps virtual desktop display over USB-C via `scrcpy --new-display` (no DP Alt Mode required), plus native Android **DeviceAsWebcam (UVC)**;
- **Storage & continuity:** expose phone storage over KDE Connect, WebDAV/SFTP, or MTP and stream/work directly from device files and apps.

Optional/experimental: USB DisplayLink adapters (third-party drivers) may add
wired video to standalone monitors, but this is not a clean built-in promise. See
[DESKTOP.md](DESKTOP.md).

Milestone: **0.5**.

## Security and privacy

- SELinux enforcing, no permissive hacks.
- No bundled GApps by default; microG/GApps remain user choices.
- Optional per-app network permission (via a firewall app, not baked in).
- Privacy indicators, clipboard notifications, and permission reminders from
  AOSP.
- Signed OTA only; no test-key releases.
- Reproducible pinned manifests per release.

## Explicit non-goals

- Porting closed-source MIUI Camera or HyperOS apps.
- Bundling Xiaomi AI models or paid services.
- Wired HDMI/DeX-style output on hardware that lacks DP alt mode.
- GApps in the default build.
- Magisk, ad-block hosts, or modded YouTube bundled into the ROM (documented
  add-ons only).
- Chasing benchmark scores at the cost of stability or battery.
