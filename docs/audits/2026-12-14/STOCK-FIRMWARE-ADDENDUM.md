# Stock firmware mining — 2026-12-14

Sources on disk:
- Global: `firmware/amethyst/` — OS3.0.304.0.WOPMIXM (tgz + extracted EROFS
  partitions `vendor_a`, `odm_a`, ...)
- EEA: `firmware/eea_extracted/.../images/super.unsparse.img` — OS3.0.307.0.WOPEUXM
  (lpunpack'd `vendor_a`/`odm_a` to `~/android/amethyst/scratch/eea_vendor/`)
- Extracts: `~/android/amethyst/scratch/stock_etc/` (Global vendor /etc, 251 MB),
  `/tmp/opencode/stock/vendor_audio/`

Tools: `fsck.erofs --extract --path=...` (stock partitions are EROFS), `lpunpack`.

## Confirmed stock = ours (0.6.3)

| Item | Stock | Ours | Verdict |
|---|---|---|---|
| `audio_effects.xml` dap | `libhwdap.so` | `libhwdap.so` (0.6.3) | ✅ exact (Global 304 & EEA 307 identical files) |
| spatializer | `libswspatializer.so` + `libshoebox.so` | same (0.6.3) | ✅ |
| `adsp_sleep_monitor.conf` (vendor) | LPI_PANIC 1 / LPM_PANIC 1 | 1/1 (committed a79ad84) | ✅ exact |
| `adsp_sleep_monitor.conf` (odm) | 0/0 | 0/0 (blob) | ✅ both partitions match stock |
| PAL `resourcemanager_volcano_mtp.xml` | LPI votes VOICE_UI+SENSOR_PCM_DATA, avoid CONTEXT_PROXY; `use_disable_lpm=1` | identical values (odm blob, 307) | ✅ |
| `thermal-map.conf`, `thermald-devices.conf`, `thermal-engine.conf` | — | byte-identical to stock 304 | ✅ |
| `init.qti.kernel.rc` | stock | byte-identical (blob) | ✅ (memory-boot at `on init`, kernel-post-boot at boot_completed) |

## Divergences (deliberate or candidate)

1. **init.target.rc** (69 diff lines vs stock 304): ours adds
   `write .../thermal_message/sconfig 0` + SmartPA-ready block. Stock 304 rc
   only *chowns* sconfig — no value write found in stock init (daemon default
   governs, value unknown). Other ROMs write 20 at boot_completed.
   → sconfig is a three-way unknown (stock-daemon-default vs 0 vs 20): A/B test.
2. **WCNSS_qcom_cfg.ini**: mostly identical base. Ours differs:
   `gThermalMitigationEnable=1` (stock 0 — restored deliberately in 0.6.1),
   `rx_wakelock_timeout=0` + 5 GHz prefs (ours added, not stock),
   stock ships typo `gEnableBmissNoity=1` (we removed in 0.3 — correct call),
   NUD tracking stock=3.
3. **Power stack**: stock = QTI perf2 HAL + `powerhint.xml` opcode table +
   `perf/perfboostselection.xml`. Ours = Lineage libperfmgr + `powerhint.json`
   (ecosystem norm; perf2-hal blob still runs for legacy clients).
4. **Display**: stock ships 6 per-panel `display_id_*.xml` + layout config;
   ours ships one generic `displayconfig.xml`. Works on device (all panel
   variants untested — note for completeness, low priority).
5. **Partitions**: stock dynamic partitions are **EROFS** (all of them, both
   regions). Kernel mounts EROFS fine. EROFS remains our own experiment to
   retry — no other ROM ships it.

## EEA vs Global (config-level)

- `audio_effects.xml`: **identical** (empty diff between EEA 307 and Global 304).
- adsp conf: vendor 1/1, odm 0/0 in both regions.
- Vendor fingerprint differs as expected
  (`Xiaomi/mivendor_sm7635_eea/.../OS3.0.307.0.WOPEUXM`).
- No config-level blockers for running our Global-307 blob set on EEA firmware.
  Remaining EEA risk is modem/bootchain (not in super; untouched by ROM) and
  untested-on-EEA-device status — ROADMAP item stands, now de-risked on configs.

## Scratch cleanup note

`~/android/amethyst/scratch/` now holds ~15 GB of audit artifacts
(old payload/images, recon TF, stock /etc, EEA vendor). Delete after the
0.6.3 flash is verified; keep the 8.8 MB delta zip.
