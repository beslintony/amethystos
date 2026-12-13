#!/usr/bin/env bash
# Generate a signed incremental (delta) OTA zip between two archived AmethystOS
# target_files zips, shrinking monthly updates from ~2.3 GB to ~100-250 MB.
#
# Usage:
#   ./scripts/make-incremental-ota.sh <old_target_files.zip> <new_target_files.zip> <out_delta.zip>
set -euo pipefail

if [ "$#" -ne 3 ]; then
    echo "Usage: $0 <old_target_files.zip> <new_target_files.zip> <out_delta.zip>" >&2
    exit 2
fi

OLD_TF="$1"
NEW_TF="$2"
OUT_ZIP="$3"
SRC="${SRC:-$HOME/android/amethyst/lineage-24.0}"
KEYS="${AMETHYSTOS_KEYS:-$HOME/.amethystos/keys}"
OTA_TOOL="$SRC/out/host/linux-x86/bin/ota_from_target_files"

[ -f "$OLD_TF" ] || { echo "Old target_files not found: $OLD_TF" >&2; exit 1; }
[ -f "$NEW_TF" ] || { echo "New target_files not found: $NEW_TF" >&2; exit 1; }
[ -x "$OTA_TOOL" ] || { echo "ota_from_target_files not built at $OTA_TOOL" >&2; exit 1; }
[ -f "$KEYS/releasekey.pk8" ] || { echo "Release key not found in $KEYS" >&2; exit 1; }

echo "Generating signed incremental OTA: $OUT_ZIP ..."
"$OTA_TOOL" \
    -k "$KEYS/releasekey" \
    -i "$OLD_TF" \
    "$NEW_TF" \
    "$OUT_ZIP"

ls -lh "$OUT_ZIP"
sha256sum "$OUT_ZIP"
