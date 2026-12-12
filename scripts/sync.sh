#!/usr/bin/env bash
# Sync the AmethystOS source tree.
#
# Environment:
#   SRC        source tree (default: ~/android/amethyst/lineage-24.0)
#   JOBS       repo sync parallelism (default: 8)
#   BRANCH     LineageOS branch (default: lineage-24.0)
#   REPO       path to the repo launcher (default: repo from PATH, then ~/bin/repo)
set -euo pipefail

SRC="${SRC:-$HOME/android/amethyst/lineage-24.0}"
JOBS="${JOBS:-8}"
BRANCH="${BRANCH:-lineage-24.0}"
MANIFEST_REPO="${MANIFEST_REPO:-https://github.com/beslintony/amethystos}"

find_repo() {
    if command -v repo >/dev/null 2>&1; then
        command -v repo
    elif [ -x "$HOME/bin/repo" ]; then
        echo "$HOME/bin/repo"
    else
        echo "repo is not installed; installing to \$HOME/bin/repo" >&2
        mkdir -p "$HOME/bin"
        curl -fsSL https://storage.googleapis.com/git-repo-downloads/repo -o "$HOME/bin/repo"
        chmod a+x "$HOME/bin/repo"
        echo "$HOME/bin/repo"
    fi
}

REPO="$(find_repo)"
mkdir -p "$SRC"
cd "$SRC"

if [ ! -d .repo ]; then
    "$REPO" init -u https://github.com/LineageOS/android.git -b "$BRANCH" --git-lfs
else
    # Keep the manifest repository itself up to date.
    "$REPO" init -u https://github.com/LineageOS/android.git -b "$BRANCH" --git-lfs >/dev/null
fi

# Install our local manifest. repo only scans XML files directly in
# .repo/local_manifests, so copy the canonical file to the top level.
if [ -d .repo/local_manifests/.git ] &&
   git -C .repo/local_manifests remote get-url origin 2>/dev/null | grep -q 'beslintony/amethystos'; then
    git -C .repo/local_manifests fetch -q origin main
    git -C .repo/local_manifests reset -q --hard origin/main
else
    rm -rf .repo/local_manifests
    git clone -q -b main "$MANIFEST_REPO" .repo/local_manifests
fi
cp .repo/local_manifests/manifests/amethyst.xml .repo/local_manifests/amethyst.xml

echo "Syncing $BRANCH with $JOBS jobs..."
SYNC_ARGS=(sync -c -j"$JOBS" --no-clone-bundle --no-tags)
if [ "${FORCE_SYNC:-0}" = "1" ]; then
    SYNC_ARGS+=(--force-sync)
fi
"$REPO" "${SYNC_ARGS[@]}"

# The thermal HAL patch shipped with the device tree enables TYPE_SKIN
# reporting. Apply it only if it is not already present.
THERMAL_PATCH="../../../device/xiaomi/amethyst/patches/hardware_qcom-caf_thermal_quiet_therm.patch"
if [ -d hardware/qcom-caf/thermal ] && [ -f device/xiaomi/amethyst/patches/hardware_qcom-caf_thermal_quiet_therm.patch ]; then
    if git -C hardware/qcom-caf/thermal apply --check "$THERMAL_PATCH" 2>/dev/null; then
        git -C hardware/qcom-caf/thermal apply "$THERMAL_PATCH"
        echo "Applied thermal quiet_therm patch."
    fi
fi

# Link the release keys if they have already been generated.
KEYS="${AMETHYSTOS_KEYS:-$HOME/.amethystos/keys}"
if [ -f "$KEYS/keys.mk" ]; then
    mkdir -p vendor/lineage-priv
    ln -sfn "$KEYS" vendor/lineage-priv/keys
    echo "Linked signing keys from $KEYS"
else
    echo "No signing keys found at $KEYS; run scripts/keys.sh before building."
fi

echo "Sync complete: $SRC"
