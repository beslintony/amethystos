# Desk mode (dock / desktop)

## Hardware reality

Xiaomi's support FAQ states that the **Redmi Note 14 Pro+ 5G does not support
wired video output over USB-C**. That rules out a Motorola Ready For / Samsung
DeX-style wired dock on stock hardware. The USB-C port is still useful for
charging, OTG storage, Ethernet and input devices.

The device **does** support Wi-Fi Display (WFD): the vendor tree ships
`wfdservice64`, `libwfd*`, `wfdconfigsink.xml` and the related seccomp policy.
LineageOS 24 also has a desktop-windowing mode (freeform windows + taskbar) for
external/secondary displays.

## What we can build: AmethystOS Desk

A practical desktop/dock experience built on **Android 17's native Desktop Windowing**
(WM Shell + built-in SystemUI taskbar — no third-party Taskbar APK needed) with two
honest transport modes:

### Mode A — Wireless Desk (TVs & Miracast monitors)
1. **Cast** the phone to a TV/monitor over Miracast/WFD.
2. **Native Desktop Windows**: freeform resizable windows + built-in AOSP taskbar on the external display.
3. **Input**: Bluetooth keyboard and mouse (or USB OTG), plus optional phone-as-touchpad while casting.
4. **Media & apps**: stream local storage or supported apps directly to the TV.

### Mode B — Wired USB-C PC/Monitor Desk (no DP Alt Mode required)
When connecting to a laptop, mini-PC, or Raspberry Pi/SBC over USB-C:
1. **Virtual Desktop Display**: `scrcpy --new-display=1920x1080` over USB-C delivers a
   **low-latency 60 fps wired desktop window** using Android's native virtual display +
   desktop windowing, with full host keyboard, mouse, clipboard, and audio forwarding.
2. **Device as Webcam**: native Android UVC webcam mode over USB-C.
3. **Direct File Access**: KDE Connect / GSConnect, WebDAV/SFTP server toggle, or MTP to
   work directly from phone storage.

### Return
One tap to stop casting / disconnect and restore the normal phone UI and refresh rate.

This is honest about the hardware: no fake wired HDMI promise, while giving users both
a true wireless TV mode and a fast wired USB-C workstation workflow.

## Components

| Piece | Approach |
|---|---|
| Cast (Wireless) | WFD/Cast settings + Quick Settings tile; verify Miracast sink compatibility |
| Wired Virtual Display | Documented & tuned `scrcpy --new-display` profile over USB-C (ADB/USB) |
| Windowing & Taskbar | **Native AOSP Desktop Windowing** + built-in SystemUI taskbar via overlay/flags |
| Input | Bluetooth/USB HID; pointer, keyboard shortcuts, and optional phone-as-touchpad |
| Files & Continuity | KDE Connect + open-source WebDAV/SFTP toggle + MTP; local media playback |
| Launcher | Native desktop app drawer / Desk layout profile |
| Audio | Route to TV via WFD or host via scrcpy; keep phone mic for calls |
| Power | Keep screen awake (or dimmed touchpad mode) while docked; thermal watch |

## Milestones

### 0.5a — Proof of concept

- Enable freeform/desktop mode on a secondary/virtual display.
- Cast to a TV with WFD.
- Pair a keyboard and mouse.
- Verify pointer, windows, taskbar, and video playback.

### 0.5b — Usable Desk

- Desk Quick Settings tile and settings page.
- File access over WebDAV/SFTP.
- Desk app layout and "exit desk" action.
- Test matrix: 1080p video, browser, files, gallery, calls while casting.

### 0.5c — Polish

- Remember display/input preferences.
- Per-app window sizing.
- Optional Ethernet/USB hub support.
- Document unsupported wired HDMI.

## Optional: wired video via DisplayLink

USB DisplayLink adapters can provide video over USB 2.0/3.0 with a proprietary
driver. Android support is app/driver dependent and not part of AOSP. Treat
this as an experimental community add-on, not a ROM feature. Do not promise it.

## Test matrix

- [ ] Cast connects to at least two TV brands / Miracast sinks.
- [ ] Keyboard, mouse, trackpad and media keys work.
- [ ] Freeform windows move/resize; taskbar launches apps.
- [ ] 1080p video plays without stutter while casting.
- [ ] File transfer over WebDAV/SFTP reaches expected throughput.
- [ ] Incoming call behaves correctly while casting.
- [ ] Thermal throttling does not make the desk UI unusable.
- [ ] Exit desk restores the phone UI and default refresh rate.

## Non-goals

- A wired HDMI/DeX clone on hardware without DP alt mode.
- Copying Motorola Ready For or Samsung DeX code/assets.
- Replacing a desktop OS for heavy gaming or video editing.
