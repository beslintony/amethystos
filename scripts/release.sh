#!/usr/bin/env bash
# Publish a signed AmethystOS build and refresh the OTA metadata.
#
# Usage:
#   AMETHYSTOS_VERSION=0.6.2 ./scripts/release.sh <zip> v0.6.2
#
# Environment:
#   AMETHYSTOS_VERSION  release version (default: derived from the tag)
#   ROM_VERSION         ro.lineage.build.version (default: 24.0)
#   SECURITY_PATCH      e.g. 2026-12-05 (optional, single-asset JSON only)
#   NOTES_FILE          release notes markdown (optional)
#   PRERELEASE          1 to mark the GitHub release as a pre-release
#   RECOVERY_IMG        recovery.img next to the zip (default: same dir)
#   VENDOR_BOOT_IMG     vendor_boot.img next to the zip (default: same dir)
#
# GitHub limits each release asset to 2 GiB. Builds with built-in GApps are
# larger, so they are split into parts and the Updater feed is kept empty:
# the LineageOS Updater downloads exactly one URL and cannot reassemble parts.
#
# Requires an authenticated `gh` CLI with repo scope.
set -euo pipefail

if [ "$#" -lt 1 ]; then
    echo "usage: AMETHYSTOS_VERSION=<ver> $0 <zip> [tag]" >&2
    exit 1
fi

ZIP="$1"
TAG="${2:-v$(date -u +%Y.%m.%d)}"
ROM_VERSION="${ROM_VERSION:-24.0}"
SECURITY_PATCH="${SECURITY_PATCH:-}"
REPO="beslintony/amethystos"
MAX_ASSET=$((2 * 1024 * 1024 * 1024))  # 2 GiB GitHub per-asset limit

if [ -n "${AMETHYSTOS_VERSION:-}" ]; then
    VERSION="$AMETHYSTOS_VERSION"
elif [[ "$TAG" =~ ^v?([0-9]+\.[0-9]+\.[0-9]+)$ ]]; then
    VERSION="${BASH_REMATCH[1]}"
else
    echo "Set AMETHYSTOS_VERSION (could not derive it from tag '$TAG')." >&2
    exit 1
fi

[ -f "$ZIP" ] || { echo "zip not found: $ZIP" >&2; exit 1; }
command -v gh >/dev/null || { echo "gh CLI is required" >&2; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "gh is not authenticated" >&2; exit 1; }

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if [ "${SKIP_VERIFY:-0}" != "1" ] && [ -x "$ROOT/scripts/verify-build.sh" ]; then
    echo "Running verify-build.sh gate..."
    "$ROOT/scripts/verify-build.sh" "$ZIP"
fi

DIST="$ROOT/dist"
mkdir -p "$DIST"
DATE="$(date -u +%Y%m%d)"
NAME="AmethystOS-${VERSION}-${DATE}-amethyst.zip"
OUT="$DIST/$NAME"
cp "$ZIP" "$OUT"
SIZE="$(stat -c%s "$OUT")"
SHA="$(sha256sum "$OUT" | cut -d' ' -f1)"
echo "Artifact: $OUT ($SIZE bytes, sha256 $SHA)"

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

IMAGES=()
for spec in "recovery:${RECOVERY_IMG:-}" "vendor_boot:${VENDOR_BOOT_IMG:-}"; do
    kind="${spec%%:*}"
    src="${spec#*:}"
    [ -n "$src" ] || src="$(dirname "$ZIP")/${kind}.img"
    if [ -f "$src" ]; then
        cp "$src" "$STAGE/${kind}.img"
        IMAGES+=("$STAGE/${kind}.img")
    fi
done

write_checksums() {
    local include_full="$1"
    (
        cd "$STAGE"
        sha256sum ./* > SHA256SUMS.txt
        if [ "$include_full" = "1" ]; then
            printf '\n# Reassembled full OTA zip:\n' >> SHA256SUMS.txt
            echo "$SHA  $NAME" >> SHA256SUMS.txt
        fi
    )
}

NOTES_ARGS=()
if [ -n "${NOTES_FILE:-}" ] && [ -f "$NOTES_FILE" ]; then
    NOTES_ARGS=(--notes-file "$NOTES_FILE")
else
    NOTES_ARGS=(--notes "AmethystOS $VERSION for the Redmi Note 14 Pro+ 5G (amethyst).")
fi

RELEASE_FLAGS=()
if [ "${PRERELEASE:-0}" = "1" ]; then
    RELEASE_FLAGS+=(--prerelease)
fi

if [ "$SIZE" -le "$MAX_ASSET" ]; then
    echo "Asset fits the 2 GiB limit; publishing a single zip and Updater entry."
    cp "$OUT" "$STAGE/$NAME"
    write_checksums 0
    ASSETS=("$STAGE/$NAME" "${IMAGES[@]}" "$STAGE/SHA256SUMS.txt")
else
    echo "Asset exceeds 2 GiB; publishing split parts and keeping the feed empty."
    split -b 1100M "$OUT" "$STAGE/$NAME.part"
    write_checksums 1
    ASSETS=("$STAGE/$NAME".part* "${IMAGES[@]}" "$STAGE/SHA256SUMS.txt")
fi

if gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1; then
    echo "Release $TAG exists; uploading/replacing assets"
    gh release upload "$TAG" "${ASSETS[@]}" --repo "$REPO" --clobber
else
    gh release create "$TAG" "${ASSETS[@]}" \
        --repo "$REPO" \
        --title "AmethystOS $VERSION" \
        --target main \
        "${RELEASE_FLAGS[@]}" \
        "${NOTES_ARGS[@]}"
fi

cd "$ROOT"
if [ "$SIZE" -le "$MAX_ASSET" ]; then
    URL="https://github.com/${REPO}/releases/download/${TAG}/${NAME}"
    OTA_ARGS=(
        --zip "$OUT"
        --url "$URL"
        --build-version "$ROM_VERSION"
        --type UNOFFICIAL
        --out "$ROOT/docs/ota/amethyst.json"
    )
    if [ -n "$SECURITY_PATCH" ]; then
        OTA_ARGS+=(--os-patch-level "$SECURITY_PATCH")
    fi
    python3 "$ROOT/scripts/ota_json.py" "${OTA_ARGS[@]}"
else
    # The Updater cannot reassemble *.zip.part* assets.
    printf '[]\n' > "$ROOT/docs/ota/amethyst.json"
fi

git add docs/ota/amethyst.json
if ! git diff --cached --quiet; then
    git commit -q -m "ota: publish $TAG (AmethystOS $VERSION)"
    git push -q origin main
fi

echo
echo "Release:  https://github.com/${REPO}/releases/tag/${TAG}"
echo "OTA JSON: https://beslintony.github.io/amethystos/ota/amethyst.json"
echo
echo "Wait for GitHub Pages to deploy, then verify with:"
echo "  curl -fsSL https://beslintony.github.io/amethystos/ota/amethyst.json | python3 -m json.tool"
