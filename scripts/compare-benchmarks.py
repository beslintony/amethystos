#!/usr/bin/env python3
"""Compare two AmethystOS benchmark.sh baseline directories and print a Markdown report.

Usage:
  ./scripts/compare-benchmarks.py <baseline_dir> <candidate_dir>
  ./scripts/compare-benchmarks.py --self-test
"""

from __future__ import annotations

import re
import sys
import tempfile
from pathlib import Path


def parse_system_info(text: str) -> dict[str, str]:
    info: dict[str, str] = {}
    section = ""
    temps: list[int] = []
    for raw in text.splitlines():
        line = raw.strip()
        if not line:
            continue
        if line.startswith("=== ") and line.endswith(" ==="):
            section = line[4:-4]
            continue
        if section == "Identity":
            if "version" not in info:
                info["version"] = line
            elif "lineage" not in info:
                info["lineage"] = line
        elif section == "Kernel & SELinux":
            if line in ("Enforcing", "Permissive", "Disabled"):
                info["selinux"] = line
            elif "kernel" not in info:
                info["kernel"] = line.split()[2] if len(line.split()) >= 3 else line
        elif section == "EROFS & Filesystems":
            if "erofs" in line:
                info["erofs"] = "supported"
        elif section == "ZRAM":
            if "[" in line and "]" in line and "zram_algo" not in info:
                m = re.search(r"\[([^\]]+)\]", line)
                if m:
                    info["zram_algo"] = m.group(1)
        elif section == "Thermal Zones & mi_thermald":
            if line.startswith("sconfig:"):
                info["sconfig"] = line.split(":", 1)[1].strip()
            else:
                parts = line.split()
                if len(parts) >= 2 and parts[-1].lstrip("-").isdigit():
                    val = int(parts[-1])
                    if 1000 < val < 120000:
                        temps.append(val)
    info.setdefault("erofs", "not listed")
    if temps:
        info["peak_temp_c"] = f"{max(temps) / 1000.0:.1f}°C"
    else:
        info["peak_temp_c"] = "n/a"
    return info


def parse_gfxinfo(text: str) -> dict[str, str]:
    out: dict[str, str] = {}
    patterns = {
        "total_frames": r"Total frames rendered:\s*(\d+)",
        "janky_frames": r"Janky frames:\s*(\d+\s*\([^)]+\))",
        "p90_ms": r"90th percentile:\s*(\d+ms)",
        "p95_ms": r"95th percentile:\s*(\d+ms)",
        "p99_ms": r"99th percentile:\s*(\d+ms)",
    }
    for key, pat in patterns.items():
        m = re.search(pat, text)
        out[key] = m.group(1) if m else "n/a"
    return out


def load_run(directory: Path) -> dict[str, str]:
    sys_text = (directory / "system-info.txt").read_text(errors="replace") if (directory / "system-info.txt").exists() else ""
    gfx_text = (directory / "gfxinfo-systemui.txt").read_text(errors="replace") if (directory / "gfxinfo-systemui.txt").exists() else ""
    wl_text = (directory / "wakelocks.txt").read_text(errors="replace") if (directory / "wakelocks.txt").exists() else ""

    data = parse_system_info(sys_text)
    data.update(parse_gfxinfo(gfx_text))
    wl_lines = [l for l in wl_text.splitlines() if "PARTIAL_WAKE_LOCK" in l or "FULL_WAKE_LOCK" in l]
    data["active_wakelocks"] = str(len(wl_lines))
    return data


def format_report(base_name: str, base: dict[str, str], cand_name: str, cand: dict[str, str]) -> str:
    rows = [
        ("AmethystOS version", "version"),
        ("Kernel", "kernel"),
        ("SELinux", "selinux"),
        ("EROFS kernel support", "erofs"),
        ("ZRAM algorithm", "zram_algo"),
        ("Thermal sconfig", "sconfig"),
        ("Peak thermal zone", "peak_temp_c"),
        ("SystemUI total frames", "total_frames"),
        ("SystemUI janky frames", "janky_frames"),
        ("SystemUI p90 frame time", "p90_ms"),
        ("SystemUI p95 frame time", "p95_ms"),
        ("SystemUI p99 frame time", "p99_ms"),
        ("Active wake locks", "active_wakelocks"),
    ]
    lines = [
        f"# AmethystOS Benchmark Comparison: `{base_name}` vs `{cand_name}`",
        "",
        f"| Metric | `{base_name}` | `{cand_name}` |",
        "| --- | --- | --- |",
    ]
    for label, key in rows:
        lines.append(f"| {label} | {base.get(key, 'n/a')} | {cand.get(key, 'n/a')} |")
    return "\n".join(lines) + "\n"


def self_test() -> None:
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        a = root / "0.1.0"
        b = root / "0.2.0"
        a.mkdir()
        b.mkdir()
        (a / "system-info.txt").write_text(
            "=== Identity ===\n0.1.0\n24.0-amethyst\n=== Kernel & SELinux ===\n"
            "Linux localhost 6.1.118-android14 #1 SMP\nEnforcing\n"
            "=== EROFS & Filesystems ===\nnodev erofs\n=== ZRAM ===\nlzo [lz4] zstd\n"
            "=== Thermal Zones & mi_thermald ===\nsconfig: 0\nquiet_therm 36200\n"
        )
        (a / "gfxinfo-systemui.txt").write_text(
            "Total frames rendered: 1200\nJanky frames: 48 (4.00%)\n"
            "90th percentile: 9ms\n95th percentile: 12ms\n99th percentile: 18ms\n"
        )
        (b / "system-info.txt").write_text(
            "=== Identity ===\n0.2.0\n24.0-amethyst\n=== Kernel & SELinux ===\n"
            "Linux localhost 6.1.118-android14 #1 SMP\nEnforcing\n"
            "=== EROFS & Filesystems ===\nnodev erofs\n=== ZRAM ===\nlzo lz4 [zstd]\n"
            "=== Thermal Zones & mi_thermald ===\nsconfig: 0\nquiet_therm 34800\n"
        )
        (b / "gfxinfo-systemui.txt").write_text(
            "Total frames rendered: 1250\nJanky frames: 25 (2.00%)\n"
            "90th percentile: 7ms\n95th percentile: 9ms\n99th percentile: 14ms\n"
        )
        report = format_report("0.1.0", load_run(a), "0.2.0", load_run(b))
        assert "| ZRAM algorithm | lz4 | zstd |" in report
        assert "| Peak thermal zone | 36.2°C | 34.8°C |" in report
        assert "| SystemUI janky frames | 48 (4.00%) | 25 (2.00%) |" in report
    print("self-test OK")


def main() -> int:
    if len(sys.argv) == 2 and sys.argv[1] == "--self-test":
        self_test()
        return 0
    if len(sys.argv) != 3:
        print("Usage: compare-benchmarks.py <baseline_dir> <candidate_dir>", file=sys.stderr)
        return 2
    base_dir = Path(sys.argv[1])
    cand_dir = Path(sys.argv[2])
    if not base_dir.is_dir() or not cand_dir.is_dir():
        print("Both arguments must be benchmark output directories.", file=sys.stderr)
        return 1
    print(format_report(base_dir.name, load_run(base_dir), cand_dir.name, load_run(cand_dir)), end="")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
