#!/usr/bin/env python3
"""Read-only terrain audit for the Aether Isle world-foundation pass.

This imports the existing deterministic Python mirror of world_gen.gd. It does
not edit project files, alter the generator, or require Godot/Blender.
"""
from __future__ import annotations

import importlib.util
import math
from pathlib import Path
from typing import Iterable

ROOT = Path(__file__).resolve().parents[1]
MIRROR_PATH = ROOT / "tests" / "test_world_gen_logic.py"
SPEC = importlib.util.spec_from_file_location("aether_world_gen_mirror", MIRROR_PATH)
if SPEC is None or SPEC.loader is None:
    raise RuntimeError(f"Could not load terrain mirror: {MIRROR_PATH}")
WORLD = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(WORLD)

# Candidate study lines only. They are NOT game content and are not consumed
# by the runtime world builder. The audit measures them against the existing
# terrain before any river or waterfall geometry is authored.
CANDIDATE_ROUTES: dict[str, tuple[tuple[float, float], ...]] = {
    "northflow_to_mirrorlake": (
        (-470.0, -1690.0),
        (-700.0, -1370.0),
        (-640.0, -1050.0),
        (-430.0, -790.0),
        (-160.0, -610.0),
        (160.0, -475.0),
        (500.0, -355.0),
        (760.0, -245.0),
        (950.0, -150.0),
    ),
    "elder_run_east_to_southeast": (
        (420.0, -1470.0),
        (740.0, -1250.0),
        (1030.0, -960.0),
        (1260.0, -610.0),
        (1390.0, -220.0),
        (1370.0, 180.0),
        (1190.0, 560.0),
        (970.0, 900.0),
        (850.0, 1280.0),
        (760.0, 1640.0),
    ),
    "mireflow_west_to_southern_bay": (
        (-1500.0, 460.0),
        (-1320.0, 760.0),
        (-1100.0, 1040.0),
        (-830.0, 1270.0),
        (-530.0, 1460.0),
        (-210.0, 1620.0),
        (110.0, 1770.0),
        (390.0, 1930.0),
        (560.0, 2050.0),
    ),
}


def polyline_samples(
    points: Iterable[tuple[float, float]], spacing_m: float = 20.0
) -> list[tuple[float, float]]:
    pts = list(points)
    result: list[tuple[float, float]] = []
    for start, end in zip(pts, pts[1:]):
        dx, dz = end[0] - start[0], end[1] - start[1]
        distance = math.hypot(dx, dz)
        steps = max(1, math.ceil(distance / spacing_m))
        for i in range(steps):
            t = i / steps
            result.append((start[0] + dx * t, start[1] + dz * t))
    result.append(pts[-1])
    return result


def route_report(name: str, points: tuple[tuple[float, float], ...]) -> None:
    samples = polyline_samples(points)
    heights = [WORLD.height_raw(x, z) for x, z in samples]
    dry = [h > 0.05 for h in heights]
    rises = [heights[i + 1] - heights[i] for i in range(len(heights) - 1)]
    horizontal = sum(
        math.dist(a, b) for a, b in zip(samples, samples[1:])
    )
    max_rise = max(rises, default=0.0)
    total_drop = heights[0] - heights[-1]
    dry_ratio = sum(dry) / max(1, len(dry))
    print(
        f"ROUTE {name}: length={horizontal:.0f}m "
        f"start={heights[0]:.1f}m end={heights[-1]:.1f}m "
        f"net_drop={total_drop:.1f}m dry_samples={dry_ratio:.1%} "
        f"max_20m_rise={max_rise:.2f}m"
    )
    # Ten evenly distributed checkpoints make the route profile easy to read.
    for k in range(11):
        idx = round(k * (len(samples) - 1) / 10)
        x, z = samples[idx]
        print(
            f"  {k:02d} x={x:7.1f} z={z:7.1f} "
            f"height={heights[idx]:7.2f}m "
            f"{'LAND' if heights[idx] > 0.05 else 'WATER/SEA'}"
        )


def main() -> None:
    # The underlying height functions lazily build the existing 129 x 129
    # erosion field. This measures the actual deterministic terrain mirror.
    print("AETHER ISLE WORLD FOUNDATION AUDIT")
    print(f"Terrain mirror: {MIRROR_PATH.relative_to(ROOT)}")
    print(
        "Generator: seed=%d erosion=%dx%d steps=%d"
        % (WORLD.SEED, WORLD.EROSION_RES, WORLD.EROSION_RES, WORLD.EROSION_STEPS)
    )
    for resolution in (64, 96, 128, 192):
        print(f"LAND_AREA samples={resolution}: {WORLD.land_area_km2(resolution):.4f} km2")

    protected = {
        "Oakheart": WORLD.LANDMARKS["oakheart"],
        "Bandit Glade": WORLD.LANDMARKS["bandit_camp"],
        "Whispering Ruins": WORLD.LANDMARKS["sunken_ruins"],
        "Mirrorlake": WORLD.LANDMARKS["lake"],
        "Mountain peak": WORLD.PEAK_POS,
        "Boss": (-420.0, -900.0),
        "Guardian": (-150.0, -240.0),
    }
    print("PROTECTED LOCATIONS")
    for name, (x, z) in protected.items():
        print(
            f"  {name}: x={x:.1f} z={z:.1f} "
            f"raw_height={WORLD.height_raw(x, z):.2f}m "
            f"walk_height={WORLD.height_at(x, z):.2f}m"
        )

    print("CANDIDATE DRAINAGE CORRIDORS (study only)")
    for name, points in CANDIDATE_ROUTES.items():
        route_report(name, points)


if __name__ == "__main__":
    main()
