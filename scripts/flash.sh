#!/usr/bin/env bash
# Flash the AmethystOS recovery and sideload the ROM.
#
# Usage: ./scripts/flash.sh [zip] [recovery.img] [--yes] [--sideload]
#
# This script never formats data. It flashes the recovery from the current
# build, reboots into it, and (optionally) starts the sideload. Read
# docs/INSTALL.md first and back up the device.
set -euo pipefail

SRC="${SRC:-$HOME/android/amethyst/lineage-24.0}"
OUT="$SRC/out/target/product/amethyst"
ZIP=""
RECOVERY=""
ASSUME_YES=0
SIDELOAD=0

for arg in "$@"; do
    case "$arg" in
        --yes|-y) ASSUME_YES=1 ;;
        --sideload) SIDELOAD=1 ;;
        *.zip) ZIP="$arg" ;;
        *.img) RECOVERY="$arg" ;;
        *) echo "unknown argument: $arg" >&2; exit 1 ;;
    esac
done

ZIP="${ZIP:-$(ls -1 "$OUT"/lineage-24.0-*-amethyst.zip 2>/dev/null | tail -1)}"
RECOVERY="${RECOVERY:-$OUT/recovery.img}"

[ -f "$ZIP" ] || { echo "zip not found: $ZIP" >&2; exit 1; }
[ -f "$RECOVERY" ] || { echo "recovery not found: $RECOVERY" >&2; exit 1; }

ADB="$(command -v adb 2>/dev/null || true)"
[ -x "$ADB" ] || ADB="$SRC/out/host/linux-x86/bin/adb"
[ -x "$ADB" ] || ADB="$HOME/platform-tools/adb"
FASTBOOT="$(command -v fastboot 2>/dev/null || true)"
[ -x "$FASTBOOT" ] || FASTBOOT="$SRC/out/host/linux-x86/bin/fastboot"
[ -x "$FASTBOOT" ] || FASTBOOT="$HOME/platform-tools/fastboot"
[ -x "$ADB" ] || { echo "adb not found" >&2; exit 1; }
[ -x "$FASTBOOT" ] || { echo "fastboot not found" >&2; exit 1; }

echo "This will flash the recovery and reboot into it."
echo "It will NOT format data automatically."
echo "Zip:      $ZIP"
echo "Recovery: $RECOVERY"
echo
echo "Requirements: unlocked bootloader, HyperOS Global OS3.0.307.0.WOPMIXM,"
echo "a current backup (including persist). See docs/INSTALL.md."
echo

if [ "$ASSUME_YES" -ne 1 ]; then
    read -r -p "Continue? [y/N] " answer
    case "$answer" in
        y|Y|yes|YES) ;;
        *) echo "Aborted."; exit 0 ;;
    esac
fi

"$ADB" devices
"$ADB" reboot bootloader
sleep 3
"$FASTBOOT" devices
PRODUCT="$("$FASTBOOT" getvar product 2>&1 | awk 'NR==1{print $2}')"
SLOT="$("$FASTBOOT" getvar current-slot 2>&1 | awk 'NR==1{print $2}')"
[ "$PRODUCT" = "amethyst" ] || { echo "ERROR: product is '$PRODUCT', expected amethyst" >&2; exit 1; }
[ "$SLOT" = "a" ] || [ "$SLOT" = "b" ] || { echo "ERROR: unexpected slot '$SLOT'" >&2; exit 1; }

"$FASTBOOT" flash "recovery_${SLOT}" "$RECOVERY"
"$FASTBOOT" reboot recovery
echo
echo "Recovery is booting. In recovery:"
echo "  1. Factory reset -> Format data / factory reset (if coming from stock or a key change)"
echo "  2. Apply update -> Apply from ADB"
if [ "$SIDELOAD" -eq 1 ]; then
    echo "Waiting for adb..."
    "$ADB" wait-for-device
    "$ADB" sideload "$ZIP"
else
    echo "  3. Run: $ADB sideload '$ZIP'"
fi
