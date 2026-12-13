#!/usr/bin/env bash
# List or install curated open-source apps from apps/recommended-apps.json.
#
# Usage:
#   ./scripts/install-apps.sh --list              # print catalog & source URLs
#   ./scripts/install-apps.sh <apk-file...>       # install local APKs via adb
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CATALOG="$SCRIPT_DIR/../apps/recommended-apps.json"

if [ "${1:-}" = "--list" ] || [ "$#" -eq 0 ]; then
    python3 - "$CATALOG" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
print(f"=== {data['name']} ===")
print(data['notes'])
print()
for a in data['apps']:
    print(f"  {a['role']:<28} {a['name']:<18} ({a['license']})")
    print(f"    package: {a['package']}")
    print(f"    source:  {a['source']}")
    print(f"    notes:   {a['why']}\n")
PY
    exit 0
fi

if ! command -v adb >/dev/null 2>&1; then
    echo "adb not found in PATH." >&2
    exit 1
fi

adb wait-for-device
for apk in "$@"; do
    if [ ! -f "$apk" ]; then
        echo "APK not found: $apk" >&2
        exit 1
    fi
    echo "Installing $apk ..."
    adb install -r "$apk"
done
echo "Done."
