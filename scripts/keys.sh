#!/usr/bin/env bash
# Generate the AmethystOS release keys once, outside the source tree.
#
# Environment:
#   SRC              source tree (default: ~/android/amethyst/lineage-24.0)
#   AMETHYSTOS_KEYS  key directory (default: ~/.amethystos/keys)
#
# The key directory is never committed. Back it up; without it you cannot
# update an installed phone without wiping data.
set -euo pipefail

SRC="${SRC:-$HOME/android/amethyst/lineage-24.0}"
KEYS="${AMETHYSTOS_KEYS:-$HOME/.amethystos/keys}"
SUBJECT="${KEY_SUBJECT:-/C=DE/ST=Berlin/L=Berlin/O=AmethystOS/OU=AmethystOS/CN=AmethystOS/}"

MAKE_KEY="$SRC/development/tools/make_key"
if [ ! -x "$MAKE_KEY" ]; then
    echo "make_key not found at $MAKE_KEY; sync the source tree first." >&2
    exit 1
fi

mkdir -p "$KEYS"
chmod 700 "$KEYS"
cd "$KEYS"

for c in releasekey platform shared media networkstack sdk_sandbox bluetooth nfc testkey release; do
    if [ -f "$c.pk8" ] && [ -f "$c.x509.pem" ]; then
        echo "Keeping existing $c"
        continue
    fi
    rm -f "$c.pk8" "$c.x509.pem"
    echo "Generating $c"
    # make_key's EXIT trap returns 1 even on success; verify the files instead.
    "$MAKE_KEY" "$c" "$SUBJECT" </dev/null >/dev/null || true
    if [ ! -f "$c.pk8" ] || [ ! -f "$c.x509.pem" ]; then
        echo "Failed to generate $c" >&2
        exit 1
    fi
done

printf 'PRODUCT_DEFAULT_DEV_CERTIFICATE := vendor/lineage-priv/keys/releasekey\n' > keys.mk
chmod 600 ./*.pk8
chmod 644 ./*.x509.pem keys.mk

mkdir -p "$SRC/vendor/lineage-priv"
ln -sfn "$KEYS" "$SRC/vendor/lineage-priv/keys"

echo
echo "Keys are in $KEYS"
echo "Platform certificate SHA-256:"
openssl x509 -in releasekey.x509.pem -noout -fingerprint -sha256
echo
echo "BACK UP $KEYS NOW. Losing it means no more updates without a data wipe."
