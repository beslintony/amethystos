# AmethystOS 0.6.2 live audit — 2026-12-14

Device: 24115RA8EG (`amethyst_global`), flashed 0.6.2, uptime 8h21m at audit.
Baseline dump: `/tmp/opencode/amethyst-audit-062/` (`benchmark.sh` output +
`batterystats-full.txt`, `camera-profiles.json`, audio-flight logs).

## Measured performance (this boot)

| Metric | Value | Verdict |
|---|---|---|
| `post-flash-check.sh` | ALL PASS (SELinux, tags, updater URI, libperfmgr, services) | ✅ |
| SELinux AVC | 0 real denials (2 hits were my own shell commands) | ✅ |
| libperfmgr / WALT | 0 parse errors, governor `walt` all policies | ✅ |
| SystemUI gfxinfo | 20,052 frames, 2.63% janky, p50 13ms / p99 36ms | ⚠️ p50 > 8.3ms 120Hz budget |
| Launcher3 gfxinfo | 7,751 frames, 2.83% janky, p50 9ms | ⚠️ borderline 120Hz |
| Thermal (idle/doze) | zones 32–37.6 °C, battery 26.7 °C, `sconfig=0` | ✅ cool, no throttle |
| Memory | 11.6 GB total, 7.2 GB available, swap 1,100/6,143 MB, ZRAM 385 MB phys → 1,090 MB (2.8×) | ✅ |
| LMKD | PSI mode on, **0 kills** this boot | ✅ |
| Fingerprint | pid up 8h21m, 2 prints, 8 accept / 3 reject, 0 HAL deaths | ✅ (see tombstones below) |
| Screen-off drain | 144 mAh / 5h24m realtime = **0.55%/h** | ✅ under 1.5%/h guardrail |
| Suspend | 4h57m of 6h46m suspended; longest idle 2h00m | ✅ works, but see aborts |
| Screen-on drain | 399 mAh / 41m54s ≈ **11.7%/h** (YouTube session) | ❌ inflated by audio spin |
| Load average | 4.5–5.8 at doze | ❌ one core pegged |

## P0 — Dolby Pregain thread spins at 100% CPU (the big one)

- Thread 4484 `Dolby Pregain H` in `android.hardware.audio.service` (pid 1539):
  **99.5% CPU, 186:58 cumulative** — 3h07m of CPU in an 8h21m boot.
- `dumpsys cpuinfo` window: 99% (29% user + 69% kernel). Still spinning with
  screen off/dozing: policies sit at 1.50 / 2.01 / 2.21 GHz, GPU 362 MHz @ 5%
  in doze instead of idling down.
- Batterystats attributes **405 mAh (uid 1041 audioserver)** estimated since
  last charge — ~88% of the 461 mAh computed drain. Order-of-magnitude:
  ~1 core × ~0.4 W × 3.1 h ≈ 1.2 Wh ≈ 5% battery per boot-hour-set.
- Suspend aborts correlate: kernel wakelock `userspace-abort` 514×/10s,
  `SuspendControl.*SuspendDelay` 3m35s + 2m47s + 48s failed, partial wakelocks
  8m36s. The thread burns while the system tries to sleep; deep-suspend still
  wins most of the time (hence the OK screen-off number).
- Root cause on 0.6.2: `audio_effects.xml` (sku_volcano) maps `dap` →
  `libswdap.so` (software DAP, built by hardware/dolby Lunaris fork). On-device
  `/vendor/lib64/soundfx/` has `libswdap.so`, **no** `libhwdap.so`/`libshoebox.so`.

### Fix status: staged, not yet built/flashed

- Device tree (uncommitted): `dap → libhwdap.so`, adds `libshoebox.so`,
  `spatializer → libswspatializer.so` (`configs/audio/audio_effects_dolby.xml`).
- `hardware/dolby` checkout has local modifications adding `libhwdap` +
  `libshoebox` prebuilt modules to `dolby.mk`/`Android.bp`; the prebuilts exist
  in `hardware/dolby/proprietary/vendor/lib64/soundfx/`.
- **Caveat:** both swDAP and hwDAP link `libdlbpreg` and `libhwdap.so` itself
  references `PregainSynchronizer`. The HW path is expected to feed the handler
  from DSP instead of busy-looping, but this is **unproven until flashed**.
  Acceptance test: `top -H -p <audio pid>` → Pregain thread ≈0%, audioserver
  mAh/charge collapses, `userspace-abort` wakelock disappears.
- **Flag:** the same uncommitted diff adds
  `configs/audio/adsp_sleep_monitor.conf` (`LPI_PANIC 1 / LPM_PANIC 1`) copied
  to vendor, shadowing the ODM blob's `0/0`. Enabling panic-on-ADSP-sleep-failure
  is risky and unjustified in-tree — drop it or document HyperOS evidence
  before shipping. (If the HAL reads vendor first, this changes behavior;
  test could panic the modem/DSP path.)

## Battery — what the numbers really say

- Coulomb discharge since last charge (01:22): 543 mAh; screen-off share
  144 mAh over 5h24m realtime (**0.55%/h**, deep-doze 124 mAh) — passes the
  ≤1.5%/h release criterion already, *despite* the spinning thread, because
  suspend dominates. Fixing P0 should push this toward ~0.2–0.3%/h.
- Screen-on is the problem period: 399 mAh in 42 min. CPU 260 mAh screen-on —
  the Pregain spin + YouTube decode/audio.
- Modem pollutes the picture: WWAN voice `OUT_OF_SERVICE` 100% of the window
  (indoor, GSM emergency-only, data via IWLAN/Wi-Fi Calling). Batterystats
  *model* charges 316–362 mAh to `mobile_radio`, but connectivity accounting
  says 68.3 mAh cellular drain. Don't tune idle drain against model numbers —
  use coulomb `Discharge:`/`Screen off discharge:` and a controlled
  signal/airplane-mode run (ROADMAP 0.7 idle audit, not yet done).
- Top kernel wakelocks: `qup_uart` 2m54s ×139 paired with `hal_bluetooth_lock`
  2m52s ×139 (BT UART wakeups — worth a look only after P0), `omapi_timer_wakelock`
  1m26s ×63.
- Top app drains since charge: audioserver 405 (P0), Morphe YouTube 71.9,
  system 38.7, GMS 3.85. Wi‑Fi itself is cheap (3.9 mAh, great RSSI 98.5%).

## Still not working / gaps

1. **In-ROM OTA is dead.** Zip is 2.54 GB → GitHub release ships 3 split parts
   (`.partaa/.partab/.partac`, 1.15 GB each) + `recovery.img` + `vendor_boot.img`
   + `SHA256SUMS.txt`, but **no boot/init_boot/dtbo assets**, and
   `docs/ota/amethyst.json` is `[]` — the Updater feed is empty. Local release
   dir has all images; GitHub doesn't. Delta-OTA helper
   (`scripts/make-incremental-ota.sh`) exists but is unused for 0.6.2.
2. **EROFS still not enabled** (Tier‑2 in PERFORMANCE.md). Kernel supports it
   (`CONFIG_EROFS_FS=y`, in `/proc/filesystems`), tree is ext4 everywhere
   (`BoardConfig.mk` BOARD_*IMAGE_FILE_SYSTEM_TYPE + `fstab.qcom`). It was
   reverted in 0.3.1 for a first_stage_mount break — retry carefully, because
   EROFS is also the cleanest lever on OTA size (30–40%) and thus on gap #1.
3. **Camera ceiling.** Live Camera2 dump (7 IDs incl. 2 external logical):
   main 12.5 MP binned, ultrawide 8.1, telephoto present on this Global SKU,
   macro 1.9, front 5.0 (binned). `supportsUltraHighRes=false` everywhere —
   the 200 MP full-res mode is **not exposed to Camera2/Open HAL at all**, so
   no Aperture feature can unlock it. Parser shows tele focal == main focal
   (6.19 mm) — verify tele is a real distinct lens at runtime (zoom switch
   test) rather than a logical duplicate. `ro.camerax.extensions.enabled=true`
   effective, but vendor=true vs odm=false conflict documented in CAMERA.md
   was never functionally audited (HDR/Night/Bokeh untested on hardware log).
4. **Fingerprint crash-loop history.** 13 tombstones, all
   `android.hardware.biometrics.fingerprint-service.xiaomi` SIGSEGV
   (instruction abort, uptime 0s), newest 2026‑12‑13 21:56 — i.e. during that
   day's pre-release flash iterations, **before** the final 0.6.2 vendor build
   (22:49). Current boot: zero HAL deaths, unlocks working. Not a current
   regression, but there's no soak/regression record: `docs/TESTING.md`
   matrix is entirely unchecked, including UDFPS and 4K recording.
5. **Upstream pinning incomplete** (ROADMAP 0.7): 5 local patches
   (frameworks/base, Settings, Updater, LineageParts, vendor/lineage) verified
   applied today via `apply-patches.sh --check` ✅, but `hardware/dolby`
   carries *unrecorded* local modifications (the P0 packaging above is not in
   `patches/`). A clean `repo sync` would silently lose the hwdap fix.
6. **Unmeasured Tier‑2s:** ZRAM algorithm (zstd vs lz4 — `/sys/block/zram0`
   is permission-denied from shell; only ratio 2.8× known), MGLRU support,
   Codec2/HWC3 `PresentOrValidate` patch, SF latch swap test
   (`latch_unsignaled=1, auto_latch_unsignaled=0` currently), display idle
   timer (600 ms now), OSS kernel (still prebuilt GKI 6.1.138).
7. **Charge control untouched by default:** `lineage_charge_control_level`
   unset; bypass charging `false` in device.mk. Fine as a default, but the
   80% limit story in PERFORMANCE.md §Charging isn't proven on this kernel.

## Verified good (already in 0.6.2)

- Tier‑1 power/battery work is live: `ro.dalvik.vm.enable_uffd_gc=true`,
  PSI LMKD (`use_psi=true`, `use_minfree_levels=false`), 6 GB ZRAM,
  `debug.sf.enable_adpf_cpu_hint=true`, SF transaction tracing off,
  `set_idle_timer_ms=600`, dexpreopt `speed` for Aperture/Settings/SystemUI/
  TrebuchetQuickStep, refresh `peak=120.0 / min=0.0` (idle-drop unpin works),
  recovery ADSP battery per 0.6.2 notes (not re-flashed this audit).
- `check-device-tree.sh` passes; dev tree == build tree (`diff -qr` clean);
  maintainer repo clean on `main` @ `2b582f8`.
- Signed `user`/`release-keys` confirmed on device; boot identity spoof
  (vendor fingerprint) intact.

## Prioritized optimization plan

| # | Action | Expected win | Acceptance test |
|---|---|---|---|
| P0 | Build 0.6.3 with hwdap XML + dolby packaging; **drop or justify adsp_sleep_monitor panic flip**; record dolby mods as a numbered patch | −1 core busy-loop; screen-on drain ↓ est. 3–5%/h; suspend aborts → ~0 | `top -H` Pregain ≈ 0%; rerun `benchmark.sh`; batterystats audioserver ≪ 405 mAh/charge |
| P0 | Promote dolby local mods into `patches/0006-*.patch` + manifest pin | fix survives `repo sync` | `apply-patches.sh --check` covers hardware/dolby |
| P1 | Controlled idle audit: fixed-signal + airplane runs, coulomb-based, before/after P0 | trustworthy ≤1.5%/h claim | `compare-benchmarks.py` report checked into docs |
| P1 | Restore OTA: delta zip via `make-incremental-ota.sh` (or EROFS shrink below 2 GiB), populate `amethyst.json`, upload missing boot images | in-ROM updates work | Updater lists 0.6.3; sideload delta boots |
| P1 | EROFS retry for system/product/vendor (fix the 0.3.1 first_stage_mount lesson), ext4 data partition stays | −30–40% RO images, faster cold launch, smaller OTA | cold-boot app-launch timing vs baseline; OTA sideload |
| P2 | Frame-pacing mini-matrix: latch swap, idle timer 600→800, INTERACTION GPU floor 688↔763 MHz — one variable at a time, gfxinfo after | p50 SystemUI 13 ms → <10 ms | `dumpsys gfxinfo` reset→fixed scroll workload |
| P2 | Camera acceptance pass: tele distinctness, 4K60 30-min soak, extensions audit; document 200 MP ceiling in release notes | closes TESTING.md camera block | `parse-camera2.py` profiles + soak log |
| P2 | Fill TESTING.md on next flash (UDFPS across temp/AOD, refresh switching) | reg. protection | matrix signed off in release notes |
| P3 | ZRAM zstd A/B (needs measurement path), MGLRU check, OSS-kernel side build | cold-app retention | LMKD kills + launch timing |

## Method / artifacts

- Live device over ADB (chmod +x'd `/home/bax/platform-tools/adb`),
  `scripts/post-flash-check.sh` ✅, `scripts/benchmark.sh` →
  `/tmp/opencode/amethyst-audit-062/`, `scripts/parse-camera2.py` on the dump,
  `check-device-tree.sh` ✅, `apply-patches.sh --check` ✅ (5/5).
- No device state was modified (read-only dumpsys/logcat/getprop only).
