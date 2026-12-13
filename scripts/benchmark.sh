#!/usr/bin/env bash
# Collect an AmethystOS hardware baseline over ADB.
#
# Captures:
#   - Build props, kernel version, SELinux mode, active audio/display props
#   - Kernel capabilities for Tier 2 tuning (EROFS, ZRAM algorithms, WALT)
#   - Thermal zones, CPU/GPU clocks, and top wakelocks / batterystats summary
#   - SystemUI gfxinfo frame-timing summary
#   - Full Camera2 characteristics dump (grounds 0.3 Aperture sensor profiles)
#
# Usage:
#   ./scripts/benchmark.sh [output-dir]
set -euo pipefail

STAMP="$(date -u +%Y%m%d-%H%M%S)"
OUT_DIR="${1:-$HOME/.amethystos/baselines/$STAMP}"
mkdir -p "$OUT_DIR"

if ! command -v adb >/dev/null 2>&1; then
    echo "adb not found in PATH." >&2
    exit 1
fi

adb wait-for-device
echo "Collecting AmethystOS baseline into $OUT_DIR ..."

adb shell '
echo "=== Identity ==="
getprop ro.amethystos.version
getprop ro.lineage.display.version
getprop ro.build.fingerprint
getprop ro.product.brand
getprop ro.product.model
echo "=== Kernel & SELinux ==="
uname -a
getenforce
echo "=== EROFS & Filesystems ==="
grep -E "erofs|f2fs|ext4" /proc/filesystems || true
echo "=== Kernel Config (EROFS / ZRAM / UVC) ==="
zcat /proc/config.gz 2>/dev/null | grep -E "^CONFIG_(EROFS_FS|ZRAM|CRYPTO_ZSTD|USB_CONFIGFS_F_UVC)=" || echo "config.gz unavailable"
echo "=== ZRAM ==="
cat /sys/block/zram0/comp_algorithm 2>/dev/null || true
cat /sys/block/zram0/disksize 2>/dev/null || true
cat /proc/sys/vm/swappiness 2>/dev/null || true
echo "=== CPU Governor & Idle ==="
for p in 0 4 7; do
    echo -n "policy$p: "
    cat /sys/devices/system/cpu/cpufreq/policy$p/scaling_governor 2>/dev/null || echo n/a
done
echo "=== Charging Control ==="
ls /sys/class/power_supply/battery/ 2>/dev/null | grep -iE "charge|input_suspend|bypass" || true
echo "=== Thermal Zones & mi_thermald ==="
echo -n "sconfig: "; cat /sys/class/thermal/thermal_message/sconfig 2>/dev/null || echo n/a
echo -n "balance_mode: "; cat /sys/class/thermal/thermal_message/balance_mode 2>/dev/null || echo n/a
for z in /sys/class/thermal/thermal_zone*; do
    [ -r "$z/type" ] && [ -r "$z/temp" ] && printf "%-28s %s\n" "$(cat "$z/type")" "$(cat "$z/temp")"
done | head -30
' > "$OUT_DIR/system-info.txt"

adb shell dumpsys gfxinfo com.android.systemui > "$OUT_DIR/gfxinfo-systemui.txt" || true
adb shell dumpsys power | grep -A 30 "Wake Locks:" > "$OUT_DIR/wakelocks.txt" || true
adb shell dumpsys batterystats --checkin > "$OUT_DIR/batterystats-checkin.txt" || true
adb shell dumpsys media.camera > "$OUT_DIR/camera2-dump.txt" || true
adb shell dumpsys media.audio_flinger > "$OUT_DIR/audio-flinger.txt" || true

echo "Baseline saved:"
ls -lh "$OUT_DIR"
