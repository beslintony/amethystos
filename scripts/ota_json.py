#!/usr/bin/env python3
"""Generate the LineageOS Updater JSON entry for an AmethystOS OTA zip.

The LineageOS Updater (lineage-24.0) expects a top-level JSON array whose
objects contain:

  datetime  - build time as a UNIX timestamp
  files[]   - filename, sha256, size, url and optional ota_property_files
  type      - must equal ro.lineage.releasetype (UNOFFICIAL)
  version   - must equal ro.lineage.build.version (24.0)

The OTA zip itself is not modified.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import sys
import zipfile
from pathlib import Path

METADATA_PATH = "META-INF/com/android/metadata"


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def read_ota_metadata(zip_path: Path) -> dict[str, str]:
    try:
        with zipfile.ZipFile(zip_path) as zf:
            raw = zf.read(METADATA_PATH).decode("utf-8", "replace")
    except KeyError:
        return {}

    values: dict[str, str] = {}
    for line in raw.splitlines():
        line = line.strip()
        if not line or "=" not in line:
            continue
        key, value = line.split("=", 1)
        values[key] = value
    return values


def main() -> int:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--zip", required=True, type=Path, help="signed OTA zip")
    p.add_argument("--url", required=True, help="direct HTTPS URL of the zip")
    p.add_argument("--build-version", default="24.0", help="ro.lineage.build.version (default: 24.0)")
    p.add_argument("--type", default="UNOFFICIAL", help="ro.lineage.releasetype (default: UNOFFICIAL)")
    p.add_argument("--datetime", type=int, default=None, help="override UNIX build timestamp")
    p.add_argument("--os-patch-level", default=None, help="security patch level, e.g. 2026-12-05")
    p.add_argument("--os-sdk-level", type=int, default=None, help="SDK level, e.g. 37")
    p.add_argument("--out", type=Path, default=None, help="output file (default: stdout)")
    args = p.parse_args()

    if not args.url.startswith("https://"):
        p.error("--url must use https:// (the Updater enforces this)")
    if not args.zip.is_file():
        p.error(f"zip not found: {args.zip}")

    metadata = read_ota_metadata(args.zip)
    timestamp = args.datetime
    if timestamp is None:
        for key in ("post-timestamp", "pre-timestamp"):
            if key in metadata and metadata[key].lstrip("-").isdigit():
                timestamp = int(metadata[key])
                break
    if timestamp is None:
        timestamp = int(os.path.getmtime(args.zip))

    entry_file = {
        "filename": args.zip.name,
        "sha256": sha256(args.zip),
        "size": args.zip.stat().st_size,
        "url": args.url,
    }
    if "ota-property-files" in metadata:
        entry_file["ota_property_files"] = metadata["ota-property-files"].strip()
    if args.os_patch_level:
        entry_file["os_patch_level"] = args.os_patch_level
    if args.os_sdk_level is not None:
        entry_file["os_sdk_level"] = args.os_sdk_level

    payload = [
        {
            "datetime": timestamp,
            "files": [entry_file],
            "type": args.type,
            "version": args.build_version,
        }
    ]

    text = json.dumps(payload, indent=2) + "\n"
    if args.out:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(text, encoding="utf-8")
        print(f"Wrote {args.out}", file=sys.stderr)
    else:
        sys.stdout.write(text)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
