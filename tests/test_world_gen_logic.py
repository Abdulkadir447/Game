"""Mirror of scripts/game/world_gen.gd — deterministic island math.
Run: python3 tests/test_world_gen_logic.py

Constants mirror the GDScript; keep them in sync when tuning the island.
"""
import math
import unittest

SEED = 20261223
WORLD_HALF = 2560.0
ISLAND_RADIUS = 2185.0
NOISY_RADIUS_AMP = 440.0
CAPE_POS = (1650.0, -1200.0)
CAPE_DEPTH = 430.0
CAPE_SIGMA = 420.0
BAY_POS = (560.0, 2050.0)
BAY_DEPTH = 560.0
BAY_SIGMA = 420.0
PEAK_POS = (-350.0, -1750.0)
PEAK_HEIGHT = 58.0
PEAK_SIGMA = 300.0
LAKE_POS = (950.0, -150.0)
LAKE_RADIUS = 190.0
LAKE_DEPTH = -2.5
ROAD_WIDTH = 9.0

PADS = {"oakheart": 135.0, "farm": 95.0, "dock": 80.0, "bandit_camp": 115.0,
        "sunken_ruins": 155.0, "lighthouse": 75.0, "watcher_peak": 170.0}
LANDMARKS = {
    "oakheart": (0.0, 1560.0), "farm": (-300.0, 1400.0), "dock": (430.0, 1650.0),
    "bandit_camp": (-1350.0, 300.0), "sunken_ruins": (-150.0, -250.0),
    "lake": (950.0, -150.0), "lighthouse": (1450.0, -1050.0), "watcher_peak": (-350.0, -1750.0),
}
ROADS = [
    ((0.0, 1500.0), (-150.0, -80.0)),
    ((-150.0, -80.0), (-1250.0, 380.0)),
    ((0.0, 1560.0), (-300.0, 1400.0)),
    ((0.0, 1560.0), (400.0, 1610.0)),
    ((-150.0, -80.0), (-330.0, -1520.0)),
    ((400.0, 1610.0), (1380.0, -980.0)),
]

MASK = 0x7FFFFFFF


def clampf(v, lo, hi):
    return max(lo, min(hi, v))


def hash2(ix, iz, seed):
    h = (ix * 73856093) ^ (iz * 19349663) ^ (seed * 83492791)
    h &= MASK
    h = (h ^ (h >> 13)) & MASK
    h = (h * 1274126177) & MASK
    h = (h ^ (h >> 16)) & MASK
    return float(h & 0xFFFFFF) / 16777216.0


def smooth(t):
    return t * t * (3.0 - 2.0 * t)


def value_noise(x, z, seed):
    ix = int(math.floor(x))
    iz = int(math.floor(z))
    fx = x - float(ix)
    fz = z - float(iz)
    v00 = hash2(ix, iz, seed)
    v10 = hash2(ix + 1, iz, seed)
    v01 = hash2(ix, iz + 1, seed)
    v11 = hash2(ix + 1, iz + 1, seed)
    sx = smooth(fx)
    sz = smooth(fz)
    a = v00 + (v10 - v00) * sx
    b = v01 + (v11 - v01) * sx
    return a + (b - a) * sz


def fbm2(x, z, seed, octaves):
    total = 0.0
    amp = 1.0
    freq = 1.0
    norm = 0.0
    o = 0
    while o < octaves:
        total += value_noise(x * freq, z * freq, seed + o * 7919) * amp
        norm += amp
        amp *= 0.5
        freq *= 2.0
        o += 1
    return total / norm


def gauss(x, z, cx, cz, sigma):
    dx = x - cx
    dz = z - cz
    return math.exp(-((dx * dx + dz * dz) / (2.0 * sigma * sigma)))


def smoothstep(edge0, edge1, x):
    if edge0 == edge1:
        return 0.0
    t = clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
    return smooth(t)


def island_radius_at(x, z):
    r_noise = (fbm2(x * 0.0012, z * 0.0012, SEED + 101, 3) - 0.5) * NOISY_RADIUS_AMP
    cape = CAPE_DEPTH * gauss(x, z, CAPE_POS[0], CAPE_POS[1], CAPE_SIGMA)
    bay = BAY_DEPTH * gauss(x, z, BAY_POS[0], BAY_POS[1], BAY_SIGMA)
    return ISLAND_RADIUS + r_noise + cape - bay


def height_raw(x, z):
    r = math.sqrt(x * x + z * z)
    isl = island_radius_at(x, z)
    base = (isl - r) / 320.0
    if base <= 0.0:
        h = max(base * 16.0, -16.0)
    else:
        if base < 1.0:
            h = 0.25 + base * 9.75
        else:
            h = 10.0 + fbm2(x * 0.004, z * 0.004, SEED + 202, 4) * 26.0 * min(base - 1.0, 1.6)
        land_mask = min(base, 1.0)
        h += PEAK_HEIGHT * gauss(x, z, PEAK_POS[0], PEAK_POS[1], PEAK_SIGMA) * land_mask
        ridge_mask = clampf((h - 24.0) / 30.0, 0.0, 1.0)
        h += fbm2(x * 0.0028, z * 0.0028, SEED + 303, 3) * 18.0 * ridge_mask
    d_lake = math.hypot(x - LAKE_POS[0], z - LAKE_POS[1])
    if d_lake < LAKE_RADIUS:
        t = smoothstep(LAKE_RADIUS, LAKE_RADIUS * 0.62, d_lake)
        h = h + (LAKE_DEPTH - h) * t
    return h


_pad_cache = {}


def pad_height(landmark_id):
    if landmark_id in _pad_cache:
        return _pad_cache[landmark_id]
    pos = LANDMARKS[landmark_id]
    h = max(height_raw(pos[0], pos[1]), 1.2)
    _pad_cache[landmark_id] = h
    return h


def road_info(x, z):
    best_dist = 1e9
    best_h = 0.0
    for a, b in ROADS:
        abx, abz = b[0] - a[0], b[1] - a[1]
        len2 = abx * abx + abz * abz
        t = 0.0
        if len2 > 0.0001:
            t = clampf(((x - a[0]) * abx + (z - a[1]) * abz) / len2, 0.0, 1.0)
        px, pz = a[0] + abx * t, a[1] + abz * t
        d = math.hypot(x - px, z - pz)
        if d < best_dist:
            best_dist = d
            ha = max(height_raw(a[0], a[1]), 0.8)
            hb = max(height_raw(b[0], b[1]), 0.8)
            best_h = ha + (hb - ha) * t
    mask = 1.0 - smoothstep(ROAD_WIDTH * 0.4, ROAD_WIDTH, best_dist)
    return {"dist": best_dist, "h": best_h, "mask": mask}


def height_at(x, z):
    h = height_raw(x, z)
    for landmark_id, radius in PADS.items():
        pos = LANDMARKS[landmark_id]
        d = math.hypot(x - pos[0], z - pos[1])
        if d < radius:
            t = smoothstep(radius, radius * 0.72, d)
            h = h + (pad_height(landmark_id) - h) * t
    info = road_info(x, z)
    if info["mask"] > 0.0:
        h = h + (info["h"] - h) * info["mask"] * 0.85
    return h


def land_area_km2(samples):
    half = WORLD_HALF
    step = (half * 2.0) / float(samples)
    land = 0
    for iz in range(samples):
        z = -half + (iz + 0.5) * step
        for ix in range(samples):
            x = -half + (ix + 0.5) * step
            if height_raw(x, z) > 0.05:
                land += 1
    return (land * step * step) / 1_000_000.0


class TestWorldGen(unittest.TestCase):
    def test_hash2_range_and_determinism(self):
        for ix in (-50, -1, 0, 1, 37):
            for iz in (-50, -3, 0, 9, 41):
                v1 = hash2(ix, iz, SEED)
                v2 = hash2(ix, iz, SEED)
                self.assertEqual(v1, v2)
                self.assertGreaterEqual(v1, 0.0)
                self.assertLess(v1, 1.0)

    def test_hash2_distribution_even(self):
        total = 0.0
        n = 0
        for ix in range(-20, 20):
            for iz in range(-20, 20):
                total += hash2(ix, iz, 12345)
                n += 1
        mean = total / n
        self.assertGreater(mean, 0.4)
        self.assertLess(mean, 0.6)

    def test_value_noise_range(self):
        for x in (-123.4, -0.5, 0.0, 17.25, 999.9):
            for z in (-88.1, 0.0, 3.14):
                v = value_noise(x, z, SEED)
                self.assertGreaterEqual(v, 0.0)
                self.assertLessEqual(v, 1.0)

    def test_height_deterministic(self):
        for x, z in ((0.0, 1500.0), (-1350.0, 300.0), (950.0, -150.0), (123.4, -987.6)):
            self.assertEqual(height_at(x, z), height_at(x, z))

    def test_sea_below_zero_at_world_edge(self):
        for x, z in ((2500.0, 2500.0), (-2500.0, -2500.0), (0.0, 2500.0), (2500.0, 0.0)):
            self.assertLess(height_raw(x, z), 0.0)

    def test_landmark_pads_are_dry_and_flat(self):
        for landmark_id, radius in PADS.items():
            px, pz = LANDMARKS[landmark_id]
            centre_h = height_at(px, pz)
            self.assertGreater(centre_h, 0.5, f"{landmark_id} pad is under water")
            # Points well inside the pad (>=62% radius) approach pad height
            for dx, dz in ((radius * 0.4, 0.0), (-radius * 0.4, 0.0), (0.0, radius * 0.4)):
                h = height_at(px + dx, pz + dz)
                self.assertLess(abs(h - centre_h), 0.6, f"{landmark_id} pad not flat")

    def test_lake_is_water(self):
        self.assertLess(height_raw(LAKE_POS[0], LAKE_POS[1]), 0.0)

    def test_peak_is_high(self):
        self.assertGreater(height_raw(PEAK_POS[0], PEAK_POS[1]), 45.0)

    def test_village_and_farm_are_dry(self):
        for lm in ("oakheart", "farm", "bandit_camp", "sunken_ruins", "lighthouse", "watcher_peak"):
            px, pz = LANDMARKS[lm]
            self.assertGreater(height_at(px, pz), 0.5, f"{lm} is flooded")

    def test_dock_near_shore(self):
        # The dock must be on land but close to water so the pier makes sense.
        px, pz = LANDMARKS["dock"]
        self.assertGreater(height_at(px, pz), 0.3)
        water_near = False
        for d in range(20, 260, 20):
            for ang in range(0, 360, 30):
                x = px + d * math.cos(math.radians(ang))
                z = pz + d * math.sin(math.radians(ang))
                if height_raw(x, z) < -0.5:
                    water_near = True
                    break
            if water_near:
                break
        self.assertTrue(water_near, "no water within 260 m of the dock")

    def test_land_area_is_about_15_km2(self):
        area = land_area_km2(96)
        self.assertGreater(area, 13.0, f"land area {area:.2f} km2 too small for a 15 km2 island")
        self.assertLess(area, 17.0, f"land area {area:.2f} km2 too large for a 15 km2 island")

    def test_land_area_estimate_stable_across_resolution(self):
        a1 = land_area_km2(64)
        a2 = land_area_km2(112)
        self.assertLess(abs(a1 - a2) / max(a2, 0.001), 0.12)

    def test_roads_are_graded_and_dry(self):
        for a, b in ROADS:
            for t in (0.0, 0.25, 0.5, 0.75, 1.0):
                x = a[0] + (b[0] - a[0]) * t
                z = a[1] + (b[1] - a[1]) * t
                info = road_info(x, z)
                self.assertLess(info["dist"], 1.5)
                self.assertGreater(height_at(x, z), 0.3, f"road point ({x:.0f},{z:.0f}) is under water")

    def test_continuity_no_cliffs_from_noise(self):
        # Adjacent samples 1 m apart should differ by < 2.5 m except at pads/lake edges.
        x, z = 300.0, 900.0
        h0 = height_at(x, z)
        h1 = height_at(x + 1.0, z)
        self.assertLess(abs(h1 - h0), 2.5)


if __name__ == "__main__":
    unittest.main(verbosity=2)
