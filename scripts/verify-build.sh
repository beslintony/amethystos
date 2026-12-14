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
echo "== PowerHAL & Recovery checks"
POWERHINT="$OUT/vendor/etc/powerhint.json"
if [ -f "$POWERHINT" ]; then
    python3 - "$POWERHINT" <<'PY'
import json, sys
cfg = json.load(open(sys.argv[1]))
nodes = {n["Name"]: set(n["Values"]) for n in cfg["Nodes"]}
bad = []
for i, a in enumerate(cfg["Actions"]):
    n, v = a.get("Node"), a.get("Value")
    if n not in nodes or v not in nodes[n]:
        bad.append(f"Action[{i}] {n}={v!r}")
if bad:
    print("ERROR: invalid powerhint.json entries:", ", ".join(bad), file=sys.stderr)
    sys.exit(1)
print(f"powerhint.json OK ({len(cfg['Actions'])} Actions / {len(nodes)} Nodes)")
PY
fi

REC_ROOT="$OUT/recovery/root"
if [ -d "$REC_ROOT" ]; then
    [ -f "$REC_ROOT/init.recovery.qcom.rc" ] || { echo "ERROR: /init.recovery.qcom.rc missing in recovery root" >&2; exit 1; }
    [ -f "$REC_ROOT/system/bin/pd-mapper" ] || { echo "ERROR: /system/bin/pd-mapper missing in recovery root" >&2; exit 1; }
    [ -d "$REC_ROOT/vendor/firmware_mnt" ] || { echo "ERROR: /vendor/firmware_mnt missing in recovery root" >&2; exit 1; }
    if grep -q 'firmware_mnt.*bind' "$REC_ROOT/init.recovery.qcom.rc"; then
        echo "ERROR: forbidden firmware_mnt bind-mount in init.recovery.qcom.rc (breaks sideload unmount)" >&2; exit 1
    fi
    # Every recovery init wait must be time-bounded so boot can never hang.
    if grep -E '^[[:space:]]*wait[[:space:]]+[^[:space:]]+[[:space:]]*$' "$REC_ROOT/init.recovery.qcom.rc" >/dev/null; then
        echo "ERROR: unbounded wait in init.recovery.qcom.rc (recovery boot hang risk)" >&2; exit 1
    fi
    echo "recovery root OK (init.recovery.qcom.rc, pd-mapper, firmware_mnt, no bind-mount, bounded waits)"
fi

echo
echo "== Thermal config checks"
# sconfig IDs used by AmethystParts / init.amethystos.rc must have a shipped
# Global config file, otherwise mi_thermald silently keeps the boot config.
for cfg in thermal-gl-normal.conf thermal-gl-phone.conf thermal-gl-class0.conf \
           thermal-gl-video.conf thermal-gl-camera.conf thermal-gl-mgame.conf \
           thermal-gl-dolbyvision.conf; do
    [ -f "$OUT/odm/etc/$cfg" ] || { echo "ERROR: /odm/etc/$cfg missing (sconfig fallback risk)" >&2; exit 1; }
done
echo "thermal configs OK (normal/phone/class0/video/camera/mgame/dolbyvision)"

echo
echo "OK: $ZIP"
