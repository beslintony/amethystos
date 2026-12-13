#!/usr/bin/env python3
"""Parse `adb shell dumpsys media.camera` into AmethystOS per-sensor Aperture profiles.

Usage:
  ./scripts/parse-camera2.py <camera2-dump.txt> [output.json]
  ./scripts/parse-camera2.py --self-test
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path
from typing import Any


def parse_camera_dump(text: str) -> list[dict[str, Any]]:
    cameras: list[dict[str, Any]] = []
    # Match sections like "Device 0 is closed, or ..." / "== Camera HAL device ... (id 0) ==" / "Camera 0 static information:"
    blocks = re.split(r"(?m)^(?:==\s*Camera\s+\S+.*?==|Camera\s+(\d+)\s+static\s+information:|Device\s+(\d+)\s+static\s+info:)", text)
    if len(blocks) <= 1:
        # Fallback: split on lines starting with "Camera ID:" or "camera_id:"
        cam_headers = list(re.finditer(r"(?im)^(?:camera\s+id|device)\s*[:#]?\s*(\d+)\b", text))
        for idx, m in enumerate(cam_headers):
            start = m.start()
            end = cam_headers[idx + 1].start() if idx + 1 < len(cam_headers) else len(text)
            cameras.append(_parse_block(m.group(1), text[start:end]))
        return cameras

    # Group regex split output: [preamble, g1, g2, body, g1, g2, body, ...]
    i = 1
    while i + 2 < len(blocks):
        cam_id = blocks[i] or blocks[i + 1] or str(len(cameras))
        body = blocks[i + 2]
        cameras.append(_parse_block(cam_id, body))
        i += 3
    return cameras


def _parse_block(cam_id: str, body: str) -> dict[str, Any]:
    def find_first(pattern: str) -> str | None:
        m = re.search(pattern, body, re.IGNORECASE)
        return m.group(1).strip() if m else None

    facing_raw = find_first(r"android\.lens\.facing\b[^\n]*\[([^\]]+)\]") or "unknown"
    facing = "front" if "FRONT" in facing_raw.upper() else ("back" if "BACK" in facing_raw.upper() else facing_raw)

    focal_raw = find_first(r"android\.lens\.info\.availableFocalLengths\b[^\n]*\[([^\]]+)\]") or ""
    focals = [float(x) for x in re.findall(r"\d+(?:\.\d+)?", focal_raw)]

    aperture_raw = find_first(r"android\.lens\.info\.availableApertures\b[^\n]*\[([^\]]+)\]") or ""
    apertures = [float(x) for x in re.findall(r"\d+(?:\.\d+)?", aperture_raw)]

    pixel_raw = find_first(r"android\.sensor\.info\.pixelArraySize\b[^\n]*\[([^\]]+)\]") or ""
    dims = [int(x) for x in re.findall(r"\d+", pixel_raw)]
    megapixels = round((dims[0] * dims[1]) / 1_000_000, 1) if len(dims) >= 2 else None

    caps_raw = find_first(r"android\.request\.availableCapabilities\b[^\n]*\[([^\]]+)\]") or ""
    caps = [c.strip() for c in caps_raw.split(",") if c.strip()]

    role = _infer_role(facing, focals, megapixels)

    return {
        "id": cam_id,
        "facing": facing,
        "role": role,
        "focalLengthsMm": focals,
        "apertures": apertures,
        "pixelArray": dims[:2] if len(dims) >= 2 else [],
        "megapixels": megapixels,
        "supportsRaw": any("RAW" in c.upper() for c in caps),
        "supportsUltraHighRes": any("ULTRA_HIGH_RESOLUTION" in c.upper() for c in caps),
        "supportsLogicalMultiCam": any("LOGICAL_MULTI_CAMERA" in c.upper() for c in caps),
    }


def _infer_role(facing: str, focals: list[float], mp: float | None) -> str:
    if facing == "front":
        return "front"
    if focals:
        f = focals[0]
        if f < 2.5:
            return "ultrawide"
        if f > 7.0:
            return "telephoto"
    if mp is not None and mp <= 2.5:
        return "macro"
    return "main"


def emit_aperture_overlay(profiles: list[dict]) -> str:
    """Emit an ApertureOverlayAmethyst config.xml template grounded in real sensor IDs."""
    ignored_ids = [
        p["id"] for p in profiles
        if p.get("supportsLogicalMultiCam") and p["id"] not in ("0", "1")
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
        '        <item>0</item> <item>fhd</item> <item>24|30|60</item>',
        '        <item>0</item> <item>uhd</item> <item>24|30|60</item>',
        '        <item>1</item> <item>fhd</item> <item>30|60</item>',
        '    </string-array>',
        '</resources>',
    ])
    return "\n".join(lines) + "\n"


def _self_test() -> None:
    sample = """
Camera 0 static information:
  android.lens.facing (10005): byte[1] [BACK]
  android.lens.info.availableFocalLengths (90001): float[1] [5.43]
  android.lens.info.availableApertures (90000): float[1] [1.65]
  android.sensor.info.pixelArraySize (e0004): int32[2] [16320 12288]
  android.request.availableCapabilities (c0009): byte[3] [BACKWARD_COMPATIBLE RAW ULTRA_HIGH_RESOLUTION_SENSOR]

Camera 1 static information:
  android.lens.facing (10005): byte[1] [FRONT]
  android.lens.info.availableFocalLengths (90001): float[1] [3.52]
  android.lens.info.availableApertures (90000): float[1] [2.2]
  android.sensor.info.pixelArraySize (e0004): int32[2] [5184 3888]
  android.request.availableCapabilities (c0009): byte[1] [BACKWARD_COMPATIBLE]
"""
    parsed = parse_camera_dump(sample)
    assert len(parsed) == 2, parsed
    assert parsed[0]["role"] == "main" and parsed[0]["supportsUltraHighRes"] is True
    assert parsed[1]["role"] == "front" and parsed[1]["supportsRaw"] is False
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
