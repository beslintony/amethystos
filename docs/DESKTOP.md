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

A wireless desk mode that turns the phone + TV into a light workstation:

1. **Cast** the phone to a TV/monitor over Miracast/WFD.
2. **Desktop windows**: enable freeform/desktop mode and a taskbar.
3. **Input**: pair a Bluetooth keyboard and mouse (or USB OTG).
4. **Files**: expose phone storage over WebDAV/SFTP, or use MTP; play local
   media on the TV.
5. **Focus**: a Desk home layout with the apps that work well on a big screen
   (browser, files, gallery, video, office/web apps).
6. **Return**: one tap to stop casting and restore the normal phone UI.

This is honest about the hardware: it is a wireless desktop experience, not a
wired DeX clone.

## Components

| Piece | Approach |
|---|---|
| Cast | WFD/Cast settings + a Quick Settings tile; verify Miracast sink compatibility |
| Windowing | AOSP desktop/freeform mode; enable via overlay/config flags |
| Taskbar | Open-source Taskbar app (prebuilt) or a minimal custom taskbar |
| Input | Bluetooth/USB HID; pointer and keyboard shortcuts |
| Files | WebDAV/SFTP server app (open source) or MTP; local media player |
| Launcher | Desk layout/profile in Trebuchet or a dedicated Desk launcher |
| Audio | Route to TV via cast; keep phone mic for calls |
| Power | Keep screen awake while docked; thermal watch |

## Milestones

### 0.4a — Proof of concept

- Enable freeform/desktop mode on a secondary/virtual display.
- Cast to a TV with WFD.
- Pair a keyboard and mouse.
- Verify pointer, windows, taskbar, and video playback.

### 0.4b — Usable Desk

- Desk Quick Settings tile and settings page.
- File access over WebDAV/SFTP.
- Desk app layout and "exit desk" action.
- Test matrix: 1080p video, browser, files, gallery, calls while casting.

### 0.4c — Polish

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
