#!/usr/bin/env bash
# Apply (or check) AmethystOS upstream LineageOS patches cleanly after repo sync.
#
# Usage:
#   ./scripts/apply-patches.sh          # apply any unapplied patches
#   ./scripts/apply-patches.sh --check  # verify status without modifying trees
set -euo pipefail

SRC="${SRC:-$HOME/android/amethyst/lineage-24.0}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PATCH_DIR="$ROOT/patches"
CHECK_ONLY=0
[ "${1:-}" = "--check" ] && CHECK_ONLY=1

declare -a MAP=(
    "frameworks/base|0001-frameworks-base.patch"
    "packages/apps/Settings|0002-packages-apps-Settings.patch"
    "packages/apps/Updater|0003-packages-apps-Updater.patch"
    "packages/apps/LineageParts|0004-packages-apps-LineageParts.patch"
    "vendor/lineage|0005-vendor-lineage.patch"
    "bootable/recovery|0006-bootable-recovery.patch"
    "system/update_engine|0009-system-update_engine.patch"
    "packages/apps/Launcher3|0010-packages-apps-Launcher3.patch"
    "hardware/qcom-caf/bootctrl|0011-hardware-qcom-caf-bootctrl.patch"
)

for entry in "${MAP[@]}"; do
    repo="${entry%%|*}"
    patch_file="$PATCH_DIR/${entry##*|}"
    target="$SRC/$repo"
    [ -f "$patch_file" ] || { echo "SKIP: missing $patch_file"; continue; }
    [ -d "$target/.git" ] || [ -f "$target/.git" ] || { echo "ERROR: missing git repo $target" >&2; exit 1; }

    if git -C "$target" apply --reverse --check "$patch_file" 2>/dev/null; then
        echo "OK (already applied): $repo"
    elif git -C "$target" apply --check "$patch_file" 2>/dev/null; then
        if [ "$CHECK_ONLY" = "1" ]; then
            echo "PENDING (clean apply): $repo"
        else
            git -C "$target" apply "$patch_file"
            echo "APPLIED: $repo"
        fi
    else
        echo "CONFLICT: $repo ($patch_file)" >&2
        exit 1
    fi
done
