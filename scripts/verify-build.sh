#!/usr/bin/env bash
# Verify a built AmethystOS zip before publishing it.
set -euo pipefail

SRC="${SRC:-$HOME/android/amethyst/lineage-24.0}"
OUT="$SRC/out/target/product/amethyst"
ZIP="${1:-$(ls -1 "$OUT"/lineage-24.0-*-amethyst.zip 2>/dev/null | tail -1)}"
KEYS="${AMETHYSTOS_KEYS:-$HOME/.amethystos/keys}"
PROD_PROP="$OUT/product/etc/build.prop"
[ -f "$PROD_PROP" ] || PROD_PROP="$OUT/product/build.prop"

[ -f "$ZIP" ] || { echo "zip not found: $ZIP" >&2; exit 1; }
[ -f "$OUT/recovery.img" ] || { echo "recovery.img not found in $OUT" >&2; exit 1; }
[ -f "$KEYS/releasekey.x509.pem" ] || { echo "release key not found in $KEYS" >&2; exit 1; }

echo "== Build properties"
grep -E '^ro\.build\.(type|tags|version\.incremental|date)=' "$OUT/system/build.prop" || true
grep -E '^(ro\.lineage\.(version|device|releasetype)|ro\.amethystos\.version|lineage\.updater\.uri)=' \
    "$PROD_PROP" 2>/dev/null || true

echo
echo "== Artifacts"
sha256sum "$ZIP" "$OUT/recovery.img"

echo
echo "== OTA certificate vs release key"
OTA_FP="$(unzip -p "$ZIP" META-INF/com/android/otacert | openssl x509 -noout -fingerprint -sha256)"
KEY_FP="$(openssl x509 -in "$KEYS/releasekey.x509.pem" -noout -fingerprint -sha256)"
echo "ota:     $OTA_FP"
echo "release: $KEY_FP"
[ "$OTA_FP" = "$KEY_FP" ] || { echo "ERROR: OTA certificate does not match releasekey" >&2; exit 1; }

echo
echo "== Product checks"
if ! grep -q '^ro\.build\.tags=release-keys$' "$OUT/system/build.prop"; then
    echo "ERROR: not signed with release keys (ro.build.tags)" >&2; exit 1
fi
if ! grep -q '^ro\.build\.type=user$' "$OUT/system/build.prop"; then
    echo "ERROR: not a user build (ro.build.type)" >&2; exit 1
fi
if ! grep -q '^lineage\.updater\.uri=https://beslintony\.github\.io/amethystos/ota/amethyst\.json$' "$PROD_PROP" 2>/dev/null; then
    echo "ERROR: lineage.updater.uri missing or wrong in $PROD_PROP" >&2; exit 1
fi

echo
echo "OK: $ZIP"
