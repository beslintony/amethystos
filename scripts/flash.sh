#!/usr/bin/env bash
# Flash AmethystOS: recovery image via fastboot, then optionally sideload
# the ROM zip (full) or a signed delta OTA (much faster) via recovery ADB.
#
# Usage:
#   ./scripts/flash.sh [zip] [recovery.img] [--yes] [--sideload]
#   ./scripts/flash.sh --recovery-only [recovery.img] [--yes]
#   ./scripts/flash.sh --delta <delta.zip> [recovery.img] [--yes] [--sideload]
#   ./scripts/flash.sh --fastboot-update [zip] [--yes]
#       Full-zip flash via fastbootd (`fastboot update`): skips recovery
#       entirely; the payload's recovery partition is flashed too. Needs
#       the full zip (incremental deltas cannot be applied by fastboot).
#
# Speed/verification notes:
# - The zip/delta SHA-256 is verified before flashing starts (against a
#   SHA256SUMS file next to it when present, otherwise computed and shown).
#   Hashing runs in the background while the device reboots to bootloader.
# - If --delta is not given, a matching amethystos-ota-*-delta.zip next to
#   the release artifacts is auto-selected when the device's current
#   ro.build.version.incremental equals the delta's pre-build-incremental.
#   The recovery payload verifier still rejects a wrong-base delta, so a
#   mismatch can never silently corrupt the device.
# - --sideload triggers recovery sideload mode over ADB (no menu taps):
#   recovery adbd is always on in AmethystOS recovery.
#
# IMPORTANT (observed on hardware): recovery rejects packages whose
# timestamp is older than the recovery ramdisk's own build timestamp
# ("considered a downgrade", error 28/63-era checks). A separately
# built recoveryimage is ALWAYS newer than the last bacon zip, so
# flash the recovery from the SAME build as the zip (the default
# $OUT/recovery.img from the same bacon run) before sideloading or
# delta updates. Targeted recovery builds are for recovery-only
# flashes (--recovery-only), not for pairing with older zips.
#
# This script never formats data. Read docs/INSTALL.md first and back up.
set -euo pipefail

SRC="${SRC:-$HOME/android/amethyst/lineage-24.0}"
OUT="$SRC/out/target/product/amethyst"
ZIP=""
RECOVERY=""
DELTA=""
ASSUME_YES=0
SIDELOAD=0
RECOVERY_ONLY=0
FASTBOOT_UPDATE=0

for arg in "$@"; do
    case "$arg" in
        --yes|-y) ASSUME_YES=1 ;;
        --sideload) SIDELOAD=1 ;;
        --recovery-only) RECOVERY_ONLY=1 ;;
        --fastboot-update) FASTBOOT_UPDATE=1 ;;
        --delta) DELTA="__NEXT__" ;;
        *.zip) [ "$DELTA" = "__NEXT__" ] && DELTA="$arg" || ZIP="$arg" ;;
        *.img) RECOVERY="$arg" ;;
        *) echo "unknown argument: $arg" >&2; exit 1 ;;
    esac
done
[ "$DELTA" != "__NEXT__" ] || { echo "--delta needs a zip path" >&2; exit 1; }
if [ "$FASTBOOT_UPDATE" -eq 1 ]; then
    [ "$RECOVERY_ONLY" -eq 0 ] && [ "$SIDELOAD" -eq 0 ] && [ -z "$DELTA" ] \
        || { echo "--fastboot-update cannot combine with --recovery-only/--sideload/--delta" >&2; exit 1; }
fi

RECOVERY="${RECOVERY:-$OUT/recovery.img}"
[ -f "$RECOVERY" ] || { echo "recovery not found: $RECOVERY" >&2; exit 1; }

if [ "$RECOVERY_ONLY" -eq 0 ]; then
    ZIP="${ZIP:-$(ls -1 "$OUT"/lineage-24.0-*-amethyst.zip 2>/dev/null | tail -1)}"
    [ -f "$ZIP" ] || { echo "zip not found: $ZIP (or use --recovery-only)" >&2; exit 1; }
fi

ADB="$(command -v adb 2>/dev/null || true)"
[ -x "$ADB" ] || ADB="$SRC/out/host/linux-x86/bin/adb"
[ -x "$ADB" ] || ADB="$HOME/platform-tools/adb"
FASTBOOT="$(command -v fastboot 2>/dev/null || true)"
[ -x "$FASTBOOT" ] || FASTBOOT="$SRC/out/host/linux-x86/bin/fastboot"
[ -x "$FASTBOOT" ] || FASTBOOT="$HOME/platform-tools/fastboot"
[ -x "$ADB" ] || { echo "adb not found" >&2; exit 1; }
[ -x "$FASTBOOT" ] || { echo "fastboot not found" >&2; exit 1; }

# --- Verify payload hashes (background, overlapped with reboot below) ---
verify_file() {
    # $1 = file to verify. Uses a sibling SHA256SUMS entry when present.
    local f="$1" dir sums want
    dir="$(dirname "$f")"
    sums="$dir/SHA256SUMS"
    want=""
    if [ -f "$sums" ]; then
        want="$(awk -v b="$(basename "$f")" '$2 == b || $2 == "./" b {print $1; exit}' "$sums")"
    fi
    if [ -n "$want" ]; then
        echo "Verifying $(basename "$f") against SHA256SUMS..."
        (cd "$dir" && echo "$want  $(basename "$f")" | sha256sum -c -) || return 1
    else
        echo "No SHA256SUMS entry for $(basename "$f"); computing digest:"
        sha256sum "$f"
    fi
}

VERIFY_PID=""
if [ "$RECOVERY_ONLY" -eq 0 ]; then
    ( verify_file "$ZIP" ) &
    VERIFY_PID=$!
fi
( verify_file "$RECOVERY" ) &
VERIFY_RECOVERY_PID=$!

# --- Inspect the currently booted system (for auto-delta selection) ---
DEVICE_INCREMENTAL=""
if [ "$RECOVERY_ONLY" -eq 0 ] && [ "$FASTBOOT_UPDATE" -eq 0 ] && [ -z "$DELTA" ]; then
    DEVICE_INCREMENTAL="$("$ADB" shell getprop ro.build.version.incremental 2>/dev/null | tr -d '\r' || true)"
fi

pick_delta() {
    # Echo the delta zip to use, or nothing. Explicit --delta always wins;
    # otherwise auto-select a sibling delta whose pre-build-incremental
    # matches the running system.
    if [ -n "$DELTA" ]; then echo "$DELTA"; return; fi
    [ -n "$DEVICE_INCREMENTAL" ] || return
    local cand pre
    for cand in "$(dirname "$ZIP")"/amethystos-ota-*-delta.zip; do
        [ -f "$cand" ] || continue
        pre="$(unzip -p "$cand" META-INF/com/android/metadata 2>/dev/null \
              | sed -n 's/^pre-build-incremental=//p' | tr -d '\r')"
        if [ "$pre" = "$DEVICE_INCREMENTAL" ]; then echo "$cand"; return; fi
    done
}

USE_DELTA=""
if [ "$RECOVERY_ONLY" -eq 0 ] && [ "$FASTBOOT_UPDATE" -eq 0 ]; then
    USE_DELTA="$(pick_delta)"
fi

echo "This will flash the recovery and reboot into it."
echo "It will NOT format data automatically."
if [ "$FASTBOOT_UPDATE" -eq 1 ]; then
    echo "Mode:     fastboot update (full zip via fastbootd)"
elif [ "$RECOVERY_ONLY" -eq 1 ]; then
    echo "Mode:     recovery image only"
else
    echo "Zip:      $ZIP"
    [ -n "$USE_DELTA" ] && echo "Delta:    $USE_DELTA (incremental match: $DEVICE_INCREMENTAL)"
fi
echo "Recovery: $RECOVERY"
echo
echo "Requirements: unlocked bootloader, HyperOS Global OS3.0.307.0.WOPMIXM,"
echo "a current backup (including persist). See docs/INSTALL.md."
echo "Tip: a USB-3 cable/port is ~10x faster than USB-2 for sideloads."
lsusb -t 2>/dev/null | grep -i -m1 "super\|5000M" >/dev/null && echo "USB: SuperSpeed link detected." || true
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
for _ in $(seq 1 15); do
    "$FASTBOOT" devices 2>/dev/null | grep -q . && break
    sleep 1
done
"$FASTBOOT" devices
# getvar can race the fastboot client's "waiting for <serial>" line on
# stderr; retry until a value-shaped answer comes back.
getvar_retry() {
    local var="$1" val="" tries=0
    while [ $tries -lt 10 ]; do
        val="$("$FASTBOOT" getvar "$var" 2>&1 | sed -n "s/.*${var}: //p" | head -1 | tr -d '\r')"
        [ -n "$val" ] && [ "$val" != "waiting" ] && break
        tries=$((tries + 1)); sleep 1
    done
    echo "$val"
}
PRODUCT="$(getvar_retry product)"
SLOT="$(getvar_retry current-slot)"
[ "$PRODUCT" = "amethyst" ] || { echo "ERROR: product is '$PRODUCT', expected amethyst" >&2; exit 1; }
[ "$SLOT" = "a" ] || [ "$SLOT" = "b" ] || { echo "ERROR: unexpected slot '$SLOT'" >&2; exit 1; }

if [ "$FASTBOOT_UPDATE" -eq 1 ]; then
    # Hash verification must pass before fastboot streams the payload.
    wait "$VERIFY_PID" || { echo "ERROR: zip verification failed" >&2; exit 1; }
    wait "$VERIFY_RECOVERY_PID" || { echo "ERROR: recovery verification failed" >&2; exit 1; }
    echo "Flashing via fastboot update (device handles fastbootd internally)..."
    "$FASTBOOT" update "$ZIP"
    "$FASTBOOT" reboot
    echo "Done. First boot after a full update can take a few minutes."
    exit 0
fi

"$FASTBOOT" flash "recovery_${SLOT}" "$RECOVERY"
"$FASTBOOT" reboot recovery

# Hash verification must pass before any sideload starts.
if [ -n "$VERIFY_PID" ]; then wait "$VERIFY_PID" || { echo "ERROR: zip verification failed" >&2; exit 1; }; fi
wait "$VERIFY_RECOVERY_PID" || { echo "ERROR: recovery verification failed" >&2; exit 1; }

if [ "$RECOVERY_ONLY" -eq 1 ]; then
    echo "Recovery flashed. Device is rebooting into recovery."
    exit 0
fi

PAYLOAD="$ZIP"
[ -n "$USE_DELTA" ] && PAYLOAD="$USE_DELTA"

echo
echo "Recovery is booting."
if [ "$SIDELOAD" -eq 1 ]; then
    echo "Waiting for adb in recovery..."
    "$ADB" wait-for-device
    # Trigger sideload mode over ADB instead of menu taps (manual fallback
    # if this fails: Apply update -> Apply from ADB).
    "$ADB" reboot sideload || echo "adb reboot sideload failed; use the menu: Apply update -> Apply from ADB"
    "$ADB" wait-for-device
    # Hash the effective payload too when a delta was auto-picked.
    if [ -n "$USE_DELTA" ]; then verify_file "$USE_DELTA" || { echo "ERROR: delta verification failed" >&2; exit 1; }; fi
    "$ADB" sideload "$PAYLOAD"
else
    echo "In recovery: Apply update -> Apply from ADB, then run:"
    echo "  $ADB sideload '$PAYLOAD'"
fi
