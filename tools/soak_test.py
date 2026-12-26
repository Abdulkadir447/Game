#!/usr/bin/env python3
"""Phase 0 soak test harness for the 4 GB / 1.10 GHz floor spec.

Drives the player headlessly through the 256 m demo slice at fixed speed,
recording frame time, peak memory, chunk count, and load times.

Usage:
    GODOT=/path/to/Godot python3 tools/soak_test.py [--duration-seconds N] [--greybox]

Output:
    docs/validation/soak-baseline.json
"""

from __future__ import annotations

import argparse
import json
import os
import signal
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_GODOT = os.environ.get("GODOT", "godot")
DEFAULT_DURATION_SECONDS = 600  # 10 minutes per revised Phase 0
OUTPUT_PATH = ROOT / "docs" / "validation" / "soak-baseline.json"


def _read_proc_status(pid: int) -> dict[str, int]:
    """Read VmRSS (peak resident set size) from /proc/<pid>/status in kB."""
    try:
        with open(f"/proc/{pid}/status", "r", encoding="utf-8") as fh:
            data: dict[str, int] = {}
            for line in fh:
                if line.startswith("VmRSS:"):
                    data["VmRSS_kB"] = int(line.split()[1])
                elif line.startswith("VmPeak:"):
                    data["VmPeak_kB"] = int(line.split()[1])
            return data
    except FileNotFoundError:
        return {}


def run_soak(
    godot: str = DEFAULT_GODOT,
    duration_seconds: int = DEFAULT_DURATION_SECONDS,
    greybox: bool = False,
) -> dict:
    """Launch headless Godot soak test and collect metrics."""
    output: dict = {
        "hardware_target": {
            "ram_gb": 4,
            "cpu_ghz": 1.10,
            "gpu": "integrated",
            "resolution": "720p30",
        },
        "demo_slice_m": [256, 256],
        "duration_seconds": duration_seconds,
        "greybox": greybox,
        "started_at": time.time(),
        "completed": False,
        "exit_code": None,
        "frame_times_ms": [],
        "peak_memory_mb": None,
        "chunk_count": None,
        "load_times_ms": [],
        "errors": [],
    }

    args: list[str] = [
        godot,
        "--headless",
        "--path",
        str(ROOT),
        "--script",
        "res://tools/soak_test.gd",
        "--",
        f"--duration-seconds={duration_seconds}",
    ]
    if greybox:
        args.append("-greybox")

    print(f"[soak] Launching: {' '.join(args)}")
    start = time.monotonic()
    proc = subprocess.Popen(
        args,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )

    peak_rss_kb = 0
    assert proc.stdout is not None
    for raw in proc.stdout:
        line = raw.rstrip("\n")
        # Print through so the operator sees progress in CI logs.
        print(line, flush=True)

        # Sample memory roughly once per second of wall time.
        now = time.monotonic()
        if int(now - start) % 1 == 0:
            status = _read_proc_status(proc.pid)
            if "VmRSS_kB" in status:
                peak_rss_kb = max(peak_rss_kb, status["VmRSS_kB"])

        # Parse metrics printed by the Godot side.
        if line.startswith("[SOAK]"):
            _parse_soak_line(line, output)

    proc.wait()
    output["completed"] = proc.returncode == 0
    output["exit_code"] = proc.returncode
    output["elapsed_seconds"] = time.monotonic() - start
    output["peak_memory_mb"] = round(peak_rss_kb / 1024.0, 2)

    if output["frame_times_ms"]:
        output["frame_time_avg_ms"] = round(
            sum(output["frame_times_ms"]) / len(output["frame_times_ms"]), 3
        )
        output["frame_time_max_ms"] = round(max(output["frame_times_ms"]), 3)
        output["frame_time_p99_ms"] = round(
            sorted(output["frame_times_ms"])[int(len(output["frame_times_ms"]) * 0.99)],
            3,
        )

    return output


def _parse_soak_line(line: str, output: dict) -> None:
    """Parse a [SOAK] prefixed line from Godot stdout."""
    try:
        payload = json.loads(line[len("[SOAK] ") :])
    except (json.JSONDecodeError, IndexError):
        return

    kind = payload.get("kind")
    if kind == "frame_time":
        output["frame_times_ms"].append(float(payload["value"]))
    elif kind == "chunk_count":
        output["chunk_count"] = int(payload["value"])
    elif kind == "load_time":
        output["load_times_ms"].append(float(payload["value"]))
    elif kind == "error":
        output["errors"].append(payload.get("message", "unknown"))


def main() -> int:
    parser = argparse.ArgumentParser(description="Phase 0 soak test harness")
    parser.add_argument(
        "--duration-seconds",
        type=int,
        default=DEFAULT_DURATION_SECONDS,
        help="How long to run the soak (default 600s / 10 min)",
    )
    parser.add_argument(
        "--greybox",
        action="store_true",
        help="Run with greybox materials enabled",
    )
    parser.add_argument(
        "--godot",
        default=DEFAULT_GODOT,
        help="Path to Godot 4.3 executable",
    )
    args = parser.parse_args()

    result = run_soak(godot=args.godot, duration_seconds=args.duration_seconds, greybox=args.greybox)

    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT_PATH.write_text(json.dumps(result, indent=2), encoding="utf-8")
    print(f"\n[soak] Results written to {OUTPUT_PATH}")
    print(f"[soak] Completed: {result['completed']}, exit: {result['exit_code']}")
    if result["peak_memory_mb"] is not None:
        print(f"[soak] Peak memory: {result['peak_memory_mb']} MB")
    if result["chunk_count"] is not None:
        print(f"[soak] Chunk count: {result['chunk_count']}")
    if result["frame_time_avg_ms"] is not None:
        print(f"[soak] Avg frame time: {result['frame_time_avg_ms']} ms")
        print(f"[soak] Max frame time: {result['frame_time_max_ms']} ms")
    if result["errors"]:
        print(f"[soak] Errors: {len(result['errors'])}")

    return 0 if result["completed"] and not result["errors"] else 1


if __name__ == "__main__":
    sys.exit(main())
