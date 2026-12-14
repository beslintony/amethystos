# Full re-verification — AmethystOS 0.6.3 (2026-12-14, ~10:05)

Compared against the 0.6.2 morning audit (`REPORT.md` in this dir) and the
stock-firmware addendum. Fresh dumps: `/tmp/opencode/amethyst-audit-063/`.

## Timeline of what happened today

1. 08:17 — device tree `a79ad84` (hwdap) + dolby `a10240d` (v1: full stock
   runtime incl. Android 16 C2 service) committed; full build 08:19–08:25 ✅.
2. ~08:44 — v1 flashed; `vendor.dolby.media.c2@1.0-service` **SIGSEGV**
   (tombstone_13, 08:45): stock A16 C2 shims vs Android 17 media.c2 HIDL.
3. 08:17→09:37 — dolby amended to `9514a7f` ("keep Android 17 codec2": fork's
   A17 C2 service/store/soft-codecs kept, stock DAP runtime only), rebuilt 09:42.
4. ~09:59 — v2 flashed (device incremental `1797237333`), GitHub `v0.6.3`
   published (split zip parts + recovery/vendor_boot), local
   `releases/0.6.3/` archived with SHA256SUMS (verified matching).

## Device verification (0.6.3 v2, two boots checked)

| Check | 0.6.2 (morning) | 0.6.3 v2 (now) | Verdict |
|---|---|---|---|
| Dolby Pregain thread | 99.5% CPU, 186:58 | **0.0% CPU, TIME+ 0:00.00** (2 boots) | ✅ FIXED |
| audioserver uid drain | 405 mAh /charge-window | 0.066 mAh (fresh window, 19 min) | ✅ (window caveat) |
| SuspendControl delays | 215 s + 49 s failed (1746×) | 19.6 s + 2.0 s failed (181×) | ✅ ~10× better |
| userspace-abort wakelock | 10.4 s / 514× | 2.8 s / 261× (short window) | ✅ improved |
| post-flash-check | PASS | PASS | ✅ |
| SELinux AVC (logcat) | 0 real | 0 | ✅ |
| libperfmgr errors | 0 | 0 | ✅ |
| Fingerprint | 0 HAL deaths, 2 prints | 0 HAL deaths, 2 prints | ✅ |
| Dolby DMS + C2 services | swdap DMS alive | both alive, DAP effect registered | ✅ (see below) |
| MGLRU | assumed on | `lru_gen/enabled=0x3` on-device | ✅ |
| Thermal sconfig/balance | 0 / 1 | 0 / 1 | ✅ unchanged |
| Tombstones | 13× fingerprint (Dec 13) | +1× C2 service (v1, 08:45); **none since v2** | ✅ explained |

Caveats: battery/idle numbers come from a 19-min post-flash window (mostly
charging/suspended) — overnight coulomb re-measure still needed for a final
idle%/h. Gfxinfo at 4 min uptime is boot-transient, ignore.

Dolby C2 note: v1 crashed <1 min after boot at `BnHwComponentStore`
createInterface; v2's service (pid 1581) survives the same boot path and
Codec2Client enumerates stores cleanly. Component-level proof still needs an
actual Atmos playback (no `media.codec` cmd service exists on A17 to list
them cold). Minor: LunarisDolby shows 3× AppOps "op not finished (169)"
warnings in the first minutes — watch, likely benign service-start quirk.

## Build / release / repo verification

- `verify-build.sh` on `releases/0.6.3/AmethystOS-0.6.3-20261214-amethyst.zip`: **OK**
  (release-key cert match, powerhint 15 actions OK, recovery checks OK).
- SHA256SUMS in `releases/0.6.3/` matches the zip (ee3fa4c3…).
- GitHub `v0.6.3`: zip split into 3 parts + recovery.img + vendor_boot.img +
  SHA256SUMS.txt (no boot/init_boot/dtbo assets — same as 0.6.2 pattern).
- **OTA feed still empty** (`docs/ota/amethyst.json` = `[]` locally and on
  Pages). The v1 delta generated during review is **stale** (targeted the
  crashed build); regenerated v2 delta instead:
  `~/android/amethyst/scratch/amethystos-ota-062-to-063v2-delta.zip`
  (8.6 MB, sha256 8934b185…, package+payload signatures VERIFIED,
  pre=1797200778 → post=1797237333). Ready to publish any time via
  `ota_json.py` + asset upload.
- Dolby fix is properly recorded: fork `beslintony/android_hardware_dolby`
  branch `17.0-everpal` == `9514a7f` (pushed ✓), manifest pins it
  (`manifests/amethyst.xml:47`). Survives clean `repo sync` ✓.
- Device tree: `a79ad84` + `16ee016` (0.6.3 bump) committed, trees in sync.
- Maintainer repo: **no commits since 0.6.2 docs** — CHANGELOG still tops at
  0.6.2, ROADMAP still says "0.6.2 (current)", TESTING.md still 43 unchecked
  boxes. Docs lag the release.

## Still open

1. Publish delta + populate `amethyst.json` (one upload + one python call).
2. Archive target-files per build — still only in `out/.../target_files_intermediates`
   (v2, 09:37) + scratch recon tree; next build overwrites out/. Zip/archive now.
3. Overnight idle re-measure (coulomb-based, controlled signal) for a real 0.6.3 drain number.
4. Atmos playback test to exercise Dolby C2 components end-to-end.
5. Docs: CHANGELOG 0.6.3 entry (incl. v1 C2 crash + v2 fix), ROADMAP, TESTING matrix.
6. Scratch is 20 GB — clean after delta publish (keep delta zip + recon TF until then).
7. Experiments queued: ZRAM zstd one-liner, sconfig 0-vs-20 A/B, AdpfConfig cherry-pick.
