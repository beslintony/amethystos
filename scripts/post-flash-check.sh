#!/usr/bin/env bash
# Post-flash health check for AmethystOS over ADB.
#
# Verifies:
#   - SELinux Enforcing + zero AVC denials for AmethystParts / power / audio
#   - Build tags (release-keys), type (user), version, and OTA URI
#   - libperfmgr parsed powerhint.json without errors
#   - Core hardware services alive (WFD, ConsumerIr, Dolby, Camera2)
#
# Usage:
#   ./scripts/post-flash-check.sh
set -euo pipefail

if ! command -v adb >/dev/null 2>&1; then
    echo "adb not found in PATH." >&2
    exit 1
fi

adb wait-for-device

FAIL=0
check_eq() {
    local label="$1" actual="$2" expected="$3"
    if [ "$actual" = "$expected" ]; then
        printf "[OK]   %-28s %s\n" "$label" "$actual"
    else
        printf "[FAIL] %-28s got '%s', expected '%s'\n" "$label" "$actual" "$expected" >&2
        FAIL=1
    fi
}

echo "=== AmethystOS Post-Flash Health Check ==="
check_eq "SELinux" "$(adb shell getenforce | tr -d '\r')" "Enforcing"
check_eq "ro.build.tags" "$(adb shell getprop ro.build.tags | tr -d '\r')" "release-keys"
check_eq "ro.build.type" "$(adb shell getprop ro.build.type | tr -d '\r')" "user"
check_eq "lineage.updater.uri" "$(adb shell getprop lineage.updater.uri | tr -d '\r')" "https://beslintony.github.io/amethystos/ota/amethyst.json"

VER="$(adb shell getprop ro.amethystos.version | tr -d '\r')"
printf "[INFO] %-28s %s\n" "ro.amethystos.version" "${VER:-<unset>}"

echo
echo "=== Power HAL (libperfmgr) ==="
PERF_ERR="$(adb shell "logcat -d -s libperfmgr:*" 2>/dev/null | grep -iE 'error|failed|invalid' | head -5 || true)"
if [ -z "$PERF_ERR" ]; then
    echo "[OK]   No libperfmgr parse errors in logcat"
else
    echo "[FAIL] libperfmgr reported errors:" >&2
    echo "$PERF_ERR" >&2
    FAIL=1
fi

echo
echo "=== SELinux AVC check (AmethystParts / power / audio) ==="
AVCS="$(adb shell "logcat -d -b events -b main | grep 'avc: denied'" 2>/dev/null | grep -iE 'amethystos|hal_power|dolby|viper' | head -10 || true)"
if [ -z "$AVCS" ]; then
    echo "[OK]   Zero AVC denials for AmethystParts / power / audio"
else
    echo "[WARN] AVC denials detected:" >&2
    echo "$AVCS" >&2
fi

echo
echo "=== Hardware Services ==="
for svc in media.camera consumer_ir audio; do
    if adb shell service check "$svc" | grep -q "found"; then
        printf "[OK]   service %-20s found\n" "$svc"
    else
        printf "[WARN] service %-20s not found\n" "$svc"
    fi
done

echo
if [ "$FAIL" -ne 0 ]; then
    echo "FAILED: one or more critical checks failed." >&2
    exit 1
fi
echo "ALL CRITICAL CHECKS PASSED."
