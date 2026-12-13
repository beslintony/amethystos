#!/usr/bin/env bash
# Publish a signed AmethystOS build and refresh the OTA metadata.
#
# Usage:
#   ./scripts/release.sh <zip> [tag]
#
# Environment:
#   AMETHYSTOS_VERSION  release version (default: 0.1.0)
#   ROM_VERSION         ro.lineage.build.version (default: 24.0)
#   SECURITY_PATCH      e.g. 2026-12-05 (optional, written to the JSON)
#   NOTES_FILE          release notes markdown (optional)
#   PRERELEASE          1 to mark the GitHub release as a pre-release
#
# Requires an authenticated `gh` CLI with repo scope.
set -euo pipefail

if [ "$#" -lt 1 ]; then
    echo "usage: $0 <zip> [tag]" >&2
    exit 1
fi

ZIP="$1"
TAG="${2:-v$(date -u +%Y.%m.%d)}"
VERSION="${AMETHYSTOS_VERSION:-0.1.0}"
ROM_VERSION="${ROM_VERSION:-24.0}"
SECURITY_PATCH="${SECURITY_PATCH:-}"
REPO="beslintony/amethystos"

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

NAME="AmethystOS-${VERSION}-$(date -u +%Y%m%d)-amethyst.zip"
OUT="$DIST/$NAME"
cp "$ZIP" "$OUT"
SHA="$(sha256sum "$OUT" | cut -d' ' -f1)"
SIZE="$(stat -c%s "$OUT")"
echo "Artifact: $OUT ($SIZE bytes, sha256 $SHA)"

ASSETS=("$OUT")
RECOVERY_SRC="${RECOVERY_IMG:-$(dirname "$ZIP")/recovery.img}"
if [ -f "$RECOVERY_SRC" ]; then
    RECOVERY_OUT="$DIST/AmethystOS-${VERSION}-$(date -u +%Y%m%d)-amethyst-recovery.img"
    cp "$RECOVERY_SRC" "$RECOVERY_OUT"
    ASSETS+=("$RECOVERY_OUT")
    echo "Recovery: $RECOVERY_OUT"
fi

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

cd "$ROOT"
git add docs/ota/amethyst.json
if ! git diff --cached --quiet; then
    git commit -q -m "ota: publish $TAG (AmethystOS $VERSION)"
    git push -q origin main
fi

echo
echo "Release:  https://github.com/${REPO}/releases/tag/${TAG}"
echo "OTA JSON: https://beslintony.github.io/amethystos/ota/amethyst.json"
echo "Asset:    $URL"
echo
echo "Wait for GitHub Pages to deploy, then verify with:"
echo "  curl -fsSL https://beslintony.github.io/amethystos/ota/amethyst.json | python3 -m json.tool"
