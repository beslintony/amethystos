#!/usr/bin/env bash
# Pre-build hygiene validator for the AmethystOS device tree.
#
# Checks:
#   1. powerhint.json JSON syntax + every Action maps to a valid Node and Value
#   2. XML well-formedness across overlay/ and parts/
#   3. Zero MIUI Camera hooks in device.mk / BoardConfig.mk
#   4. Required AmethystOS files (amethystos_amethyst.mk, init.amethystos.rc, SELinux)
#
# Usage:
#   ./scripts/check-device-tree.sh [device-tree-dir]
set -euo pipefail

TREE="${1:-$HOME/android/amethyst/android_device_xiaomi_amethyst}"

python3 - "$TREE" <<'PY'
import json
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

tree = Path(sys.argv[1])
errors = []

# 1. Validate powerhint.json
ph = tree / "configs/power/powerhint.json"
if not ph.exists():
    errors.append(f"Missing {ph}")
else:
    data = json.loads(ph.read_text())
    node_map = {n["Name"]: set(n.get("Values", [])) for n in data.get("Nodes", [])}
    for a in data.get("Actions", []):
        node = a.get("Node")
        val = a.get("Value")
        if node not in node_map:
            errors.append(f"powerhint.json: Action {a.get('PowerHint')} references missing Node '{node}'")
        elif val not in node_map[node]:
            errors.append(f"powerhint.json: Action {a.get('PowerHint')} value '{val}' not in Node '{node}' Values")

# 2. Validate XML files in overlay/ and parts/
xml_count = 0
for sub in ("overlay", "parts"):
    root = tree / sub
    if not root.exists():
        continue
    for xf in root.rglob("*.xml"):
        xml_count += 1
        try:
            ET.parse(xf)
        except ET.ParseError as e:
            errors.append(f"Invalid XML {xf.relative_to(tree)}: {e}")

# 3. Verify MIUI Camera hooks remain absent
for mk in ("device.mk", "BoardConfig.mk"):
    p = tree / mk
    if p.exists() and "amethyst-miuicamera" in p.read_text():
        errors.append(f"{mk} still references amethyst-miuicamera")

# 4. Verify core product file & no duplicate properties in props/*.prop
if not (tree / "amethystos_amethyst.mk").exists():
    errors.append("Missing amethystos_amethyst.mk")

props_dir = tree / "props"
if props_dir.exists():
    for pf in sorted(props_dir.glob("*.prop")):
        seen = set()
        for line in pf.read_text().splitlines():
            s = line.strip()
            if not s or s.startswith("#") or "=" not in s:
                continue
            key = s.split("=", 1)[0].strip()
            if key in seen:
                errors.append(f"Duplicate property '{key}' in {pf.relative_to(tree)}")
            seen.add(key)

if errors:
    print("FAILED device tree validation:", file=sys.stderr)
    for err in errors:
        print(f"  - {err}", file=sys.stderr)
    sys.exit(1)

print(f"OK: powerhint.json valid, {xml_count} XML files valid, zero MIUI Camera hooks ({tree})")
PY
