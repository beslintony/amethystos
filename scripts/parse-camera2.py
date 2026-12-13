#!/usr/bin/env python3
"""Parse `adb shell dumpsys media.camera` into structured per-sensor Aperture profiles.

Supports both legacy single-line and Android 17 multi-line Camera HAL static dumps.

Usage:
  ./scripts/parse-camera2.py <camera2-dump.txt> [output.json]
  ./scripts/parse-camera2.py <camera2-dump.txt> --emit-overlay
  ./scripts/parse-camera2.py --self-test
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path


def _extract_value(block: str, key: str) -> str:
    # Android 17 multi-line format:
    #   android.lens.facing (80005): byte[1]
    #     [BACK ]
    m = re.search(rf"{re.escape(key)} \([^)]+\): [^\n]*\n\s*\[([^\]]+)\]", block)
    if m:
        return m.group(1).strip()
    # Legacy single-line format:
    #   android.lens.facing (10005): byte[1] [BACK]
    m = re.search(rf"{re.escape(key)} \([^)]+\): [^\n]*\[([^\]]+)\]", block)
    return m.group(1).strip() if m else ""


def parse_camera_dump(text: str) -> list[dict]:
    # Prefer Android 17 HAL static information blocks when present
    hal_parts = re.split(
        r"== Camera HAL device device@[^/]+/[^/]+/(\d+) .*? static information: ==",
        text,
    )
    if len(hal_parts) > 2:
        pairs = [
            (hal_parts[i], hal_parts[i + 1].split("== Camera HAL device")[0])
            for i in range(1, len(hal_parts), 2)
        ]
    else:
        legacy_parts = re.split(r"Camera (\d+) static information:", text)
        pairs = [
            (legacy_parts[i], legacy_parts[i + 1])
            for i in range(1, len(legacy_parts), 2)
        ]

    cameras: list[dict] = []
    for cam_id, block in pairs:
        facing_raw = _extract_value(block, "android.lens.facing").upper()
        facing = (
            "front" if "FRONT" in facing_raw
            else "back" if "BACK" in facing_raw
            else "external" if "EXTERNAL" in facing_raw
            else "unknown"
        )
        focals = [float(x) for x in re.findall(r"[0-9]+(?:\.[0-9]+)?", _extract_value(block, "android.lens.info.availableFocalLengths"))]
        apertures = [float(x) for x in re.findall(r"[0-9]+(?:\.[0-9]+)?", _extract_value(block, "android.lens.info.availableApertures"))]
        px_nums = [int(x) for x in re.findall(r"\d+", _extract_value(block, "android.sensor.info.pixelArraySize"))]
        pixel_array = px_nums[:2] if len(px_nums) >= 2 else []
        megapixels = round((pixel_array[0] * pixel_array[1]) / 1_000_000.0, 1) if len(pixel_array) == 2 else None
        caps = _extract_value(block, "android.request.availableCapabilities")

        supports_raw = "RAW" in caps
        supports_uhr = "ULTRA_HIGH_RESOLUTION_SENSOR" in caps
        supports_logical = "LOGICAL_MULTI_CAMERA" in caps
        is_system_cam = "SYSTEM_CAMERA" in caps

        if is_system_cam:
            role = "system_camera"
        elif facing == "front":
            role = "front"
        elif cam_id == "0":
            role = "main"
        elif megapixels is not None and megapixels <= 4.5:
            role = "macro"
        elif focals and focals[0] < 2.5:
            role = "ultrawide"
        elif focals and focals[0] >= 6.0:
            role = "telephoto"
        else:
            role = "aux"

        cameras.append({
            "id": cam_id,
            "facing": facing,
            "role": role,
            "focalLengthsMm": [round(f, 2) for f in focals],
            "apertures": [round(a, 2) for a in apertures],
            "pixelArray": pixel_array,
            "megapixels": megapixels,
            "supportsRaw": supports_raw,
            "supportsUltraHighRes": supports_uhr,
            "supportsLogicalMultiCam": supports_logical,
            "isSystemCamera": is_system_cam,
        })
    return cameras


def emit_aperture_overlay(profiles: list[dict]) -> str:
    """Emit an ApertureOverlayAmethyst config.xml grounded in real sensor IDs."""
    ignored_ids = [
        p["id"] for p in profiles
        if (p.get("supportsLogicalMultiCam") or p.get("isSystemCamera")) and p["id"] not in ("0", "1")
    ]
    lines = [
        '<?xml version="1.0" encoding="utf-8"?>',
        '<!-- Generated from real Camera2 dump by scripts/parse-camera2.py -->',
        '<resources>',
        '    <bool name="config_enableAuxCameras">true</bool>',
        '    <bool name="config_ignoreLogicalAuxCameras">true</bool>',
        '    <bool name="config_enableHighResolution">true</bool>',
    ]
    if ignored_ids:
        lines.append('    <string-array name="config_ignoredAuxCameraIds" translatable="false">')
        for cid in ignored_ids:
            lines.append(f'        <item>{cid}</item>')
        lines.append('    </string-array>')
    lines.extend([
        '    <string-array name="config_additionalVideoConfigurations" translatable="false">',
        '        <item>0</item> <item>hd</item> <item>60|120</item>',
        '        <item>0</item> <item>fhd</item> <item>24|30|60</item>',
        '        <item>0</item> <item>uhd</item> <item>24|30|60</item>',
        '        <item>1</item> <item>fhd</item> <item>30|60</item>',
        '        <item>2</item> <item>fhd</item> <item>30</item>',
        '    </string-array>',
        '</resources>',
    ])
    return "\n".join(lines) + "\n"


def _self_test() -> None:
    sample = """
== Camera HAL device device@1.1/vendor_qti/0 (v1.2) static information: ==
      android.lens.facing (80005): byte[1]
        [BACK ]
      android.lens.info.availableFocalLengths (90002): float[1]
        [6.19 ]
      android.lens.info.availableApertures (90000): float[1]
        [1.65 ]
      android.sensor.info.pixelArraySize (f0006): int32[2]
        [4080 3060 ]
      android.request.availableCapabilities (c000c): byte[3]
        [BACKWARD_COMPATIBLE RAW ULTRA_HIGH_RESOLUTION_SENSOR ]
== Camera HAL device device@1.1/vendor_qti/3 (v1.2) static information: ==
      android.lens.facing (80005): byte[1]
        [BACK ]
      android.lens.info.availableFocalLengths (90002): float[1]
        [2.02 ]
      android.lens.info.availableApertures (90000): float[1]
        [2.40 ]
      android.sensor.info.pixelArraySize (f0006): int32[2]
        [1600 1200 ]
      android.request.availableCapabilities (c000c): byte[2]
        [BACKWARD_COMPATIBLE RAW ]
"""
    parsed = parse_camera_dump(sample)
    assert len(parsed) == 2, parsed
    assert parsed[0]["role"] == "main" and parsed[0]["supportsUltraHighRes"] is True
    assert parsed[1]["role"] == "macro" and parsed[1]["megapixels"] == 1.9
    overlay = emit_aperture_overlay(parsed)
    assert "<bool name=\"config_enableHighResolution\">true</bool>" in overlay
    print("self-test OK:", json.dumps(parsed))


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__.strip(), file=sys.stderr)
        return 2
    if sys.argv[1] == "--self-test":
        _self_test()
        return 0

    src = Path(sys.argv[1])
    profiles = parse_camera_dump(src.read_text(errors="replace"))
    if "--emit-overlay" in sys.argv[2:]:
        sys.stdout.write(emit_aperture_overlay(profiles))
        return 0
    out = json.dumps({"device": "amethyst", "cameras": profiles}, indent=2) + "\n"
    if len(sys.argv) >= 3:
        Path(sys.argv[2]).write_text(out)
        print(f"Wrote {len(profiles)} camera profiles to {sys.argv[2]}")
    else:
        sys.stdout.write(out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
