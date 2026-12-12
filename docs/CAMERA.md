# Camera: Aperture-only with per-sensor profiles

AmethystOS uses **Aperture**, LineageOS's open CameraX camera, as its only
camera app. MIUI Camera, its MiSys watermark service and the vendor MiuiCamera
tree are not built. The proprietary Qualcomm/Xiaomi **camera HAL and sensor
blobs remain** because there is no open-source replacement for the ISP/HAL; the
change is that the app layer is fully open.

## Why not port MIUI Camera features into Aperture?

MIUI Camera is closed-source and its portrait/night/AI modes depend on Xiaomi's
camera HAL extensions, device profiles and models. That code cannot be
redistributed or ported into Aperture. What we can do is use the same sensors
through Camera2/CameraX and add open features and sensor-aware profiles.

## Sensors in the amethyst firmware

The vendor tree contains several sensor variants per lens. The device must be
probed at runtime; never assume one variant.

| Role | Sensor | Notes |
|---|---|---|
| Main wide | Samsung **S5KHP3** (200 MP) | AAC/OFILM/Sunny variants; the Global 200 MP main |
| Main wide (alt) | OmniVision **OVX8000** (200 MP) | OFILM variant |
| Ultrawide | Sony **IMX355** (8 MP) | AAC/OFILM variants |
| Telephoto | Samsung **S5KJN1** (50 MP, 2.5×) | Sunny; CN/India SKUs |
| Macro | OmniVision **OV02B10** (2 MP) | AAC/Sunny variants |
| Front | OmniVision **OV20B40** (20 MP) | AAC/Sunny; CN/Global variants |

Evidence: `proprietary-files.txt` lists `com.qti.sensor.amethyst_*`,
`com.qti.eeprom.amethyst_*` and `com.qti.actuator.amethyst_*` entries for these
sensors.

## Profile model

Each physical camera gets a profile, discovered from Camera2 at runtime:

```text
CameraCharacteristics:
  SENSOR_INFO_PIXEL_ARRAY_SIZE
  SENSOR_INFO_PHYSICAL_SIZE
  LENS_INFO_AVAILABLE_FOCAL_LENGTHS
  LENS_INFO_AVAILABLE_APERTURES
  SENSOR_INFO_SENSITIVITY_RANGE
  CONTROL_AE_AVAILABLE_MODES
  CONTROL_AF_AVAILABLE_MODES
  SCALER_STREAM_CONFIGURATION_MAP
  LOGICAL_MULTI_CAMERA_PHYSICAL_IDS   (logical camera -> physical IDs)
  SENSOR_INFO_TIMESTAMP_SOURCE
```

Profile fields:

| Field | Purpose |
|---|---|
| `role` | main / ultrawide / tele / macro / front |
| `sensorModel` | matched from static metadata where available; otherwise role + focal length |
| `maxResolution` | native still size; enables a 200 MP/50 MP high-res toggle only if the HAL advertises it |
| `fps` | 30/60/120 capability per resolution |
| `stabilization` | OIS/EIS availability |
| `hdr` | HDR/RAW capability |
| `defaults` | ISO/shutter/WB/focus for Pro mode |
| `look` | neutral / natural / vivid (open capture settings only) |

Profiles are data, not hardcoded branches. If a sensor or stream size is not
available, hide the option; never crash.

## Features to add to Aperture (0.3)

- [ ] Lens picker: 0.6× / 1× / 2× / 2.5× / 4× / macro, only for present sensors.
- [ ] High-res mode when the HAL exposes a 200 MP/50 MP stream.
- [ ] RAW/DNG capture.
- [ ] Pro mode: ISO, shutter, focus, white balance, exposure compensation.
- [ ] HDR/Auto/Night (only if CameraX/HAL advertises the mode).
- [ ] 4K60 / 1080p60 and stabilization toggles.
- [ ] Grid, level, mirror-selfie, timer, watermark (open implementation).
- [ ] Save location and format (JPEG/HEIF/DNG).
- [ ] Per-lens default profile and a reset button.

## What not to promise

- Xiaomi's portrait/AI beautify/night algorithms.
- 200 MP if the HAL only exposes it to the proprietary app.
- Telephoto on SKUs that do not have the sensor.
- Any behavior that requires the MiSys/watermark service or MIUI Camera blobs.

## Testing

For each physical camera that is present:

1. Enumerate it; record model, resolution, focal length, aperture, AF/AE modes.
2. Capture JPEG, HEIF and DNG (if enabled) at default and max resolution.
3. Record 1080p30/60 and 4K30/60 (if available); check stabilization.
4. Verify switch time between lenses and no crash on missing sensors.
5. Compare color/exposure between Aperture and the stock camera on the same
   scene; document differences rather than hiding them.

## Implementation strategy (two phases)

### Phase 1 — Zero-fork RRO & HAL validation (0.1 → 0.3a)

Before forking `packages/apps/Aperture`, get maximum mileage from upstream
Aperture + the existing `overlay/ApertureOverlayAmethyst` RRO:

1. On first 0.1 boot, dump real Camera2 characteristics (`adb shell dumpsys media.camera`)
   so profile decisions are grounded in what the HAL actually exposes (physical IDs,
   `ULTRA_HIGH_RESOLUTION_SENSOR`, RAW/DNG, max FPS, CameraX extensions).
2. Audit the `ro.camerax.extensions.enabled` conflict (`props/vendor.prop` sets `true`,
   `props/odm.prop` sets `false`) and verify which extensions (HDR, Night, Bokeh) actually
   work without crashing.
3. Expand `overlay/ApertureOverlayAmethyst/res/values/config.xml` (`config_enableAuxCameras`,
   `config_additionalVideoConfigurations` for 4K30/60, lens exposure) and test everything
   upstream Aperture already ships (lens picker, RAW, QR, grid/level, frame rates, stabilization).

### Phase 2 — Minimal Aperture fork for remaining gaps (0.3b)

Only fork `packages/apps/Aperture` (`beslintony/android_packages_apps_Aperture`) for
capabilities upstream does not provide:

- Data-driven per-sensor/lens profiles using `Camera2Interop` (physical camera IDs,
  high-res stream toggle where the HAL exposes it, per-lens defaults & reset).
- Open watermark implementation and extra Pro-mode defaults if missing upstream.
- Keep the app open source (Apache-2.0) and upstreamable.
- Do not add the MIUI Camera device/vendor trees back to the manifest. If a
  user wants it, document it as an optional community add-on, not a release
  feature.
