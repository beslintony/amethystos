#!/usr/bin/env bash
# Build AmethystOS.
#
# Environment:
#   SRC        source tree (default: ~/android/amethyst/lineage-24.0)
#   PRODUCT    lunch product (default: amethystos_amethyst)
#   VARIANT    user or userdebug (default: user)
#   JOBS       parallelism (default: nproc)
#   BUILD_ID   unofficial build id appended to the zip name (default: AmethystOS)
set -euo pipefail

SRC="${SRC:-$HOME/android/amethyst/lineage-24.0}"
PRODUCT="${PRODUCT:-amethystos_amethyst}"
VARIANT="${VARIANT:-user}"
JOBS="${JOBS:-$(nproc --all)}"
BUILD_ID="${BUILD_ID:-AmethystOS}"

cd "$SRC"

if [ ! -f build/envsetup.sh ]; then
    echo "No source tree at $SRC; run scripts/sync.sh first." >&2
    exit 1
fi
if [ ! -f device/xiaomi/amethyst/amethystos_amethyst.mk ]; then
    echo "AmethystOS product file is missing; the device tree is not on our fork." >&2
    echo "Run scripts/sync.sh again." >&2
    exit 1
fi
if [ ! -f vendor/lineage-priv/keys/keys.mk ]; then
    echo "Release keys are not installed." >&2
    echo "Run scripts/keys.sh (once) or link $AMETHYSTOS_KEYS to vendor/lineage-priv/keys." >&2
    exit 1
fi

RELEASE="$(sed -n 's/^aosp_target_release=//p' vendor/lineage/vars/aosp_target_release | tail -1)"
if [ -z "$RELEASE" ]; then
    echo "Could not read aosp_target_release from vendor/lineage/vars/aosp_target_release" >&2
    exit 1
fi
TARGET="${PRODUCT}-${RELEASE}-${VARIANT}"

if command -v ccache >/dev/null 2>&1; then
    export USE_CCACHE=1
    export CCACHE_EXEC="$(command -v ccache)"
    ccache -M 50G >/dev/null
    ccache -o compression=true >/dev/null
fi

export TARGET_UNOFFICIAL_BUILD_ID="$BUILD_ID"
unset OUT_DIR OUT_DIR_COMMON_BASE

# shellcheck disable=SC1091
. build/envsetup.sh
echo "Lunching $TARGET"
lunch "$TARGET"

# vendor/lineage/build/envsetup.sh clears LINEAGE_BUILD when PRODUCT does not
# start with "lineage_", which skips BoardConfigLineage.mk (kernel/QCOM/Soong
# vars). Restore it from the product's device suffix so LineageOS hooks run.
if [ -z "${LINEAGE_BUILD:-}" ]; then
    export LINEAGE_BUILD="${PRODUCT#*_}"
fi

echo "Building with -j$JOBS"
if [ "${BUILD_NICE:-1}" = "1" ]; then
    renice -n 19 -p $$ >/dev/null 2>&1 || true
    ionice -c 3 -p $$ >/dev/null 2>&1 || true
fi
m -j"$JOBS" bacon

OUT="out/target/product/amethyst"
echo
echo "Build finished."
echo "Zip:      $(ls -1 "$OUT"/lineage-*.zip 2>/dev/null | tail -1)"
echo "Recovery: $OUT/recovery.img"
