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
EROSION_RES = 129
EROSION_STEPS = 14
EROSION_TALUS_DEG = 33.0
EROSION_RATE = 0.25
ROCK_SLOPE_DEG = 35.0
SNOW_HEIGHT_FRAC = 0.72
SNOW_MAX_SLOPE_DEG = 40.0
VILLAGE_PLAIN_RADIUS = 150.0
VILLAGE_SPAWN_POS = (2.0, 1546.0)
MOUNTAIN_RIDGE_AMP = 62.0
PEAK_BOOST = 1.85

# v2: small beginner village + forest POIs only
PADS = {"oakheart": 68.0, "bandit_camp": 95.0, "sunken_ruins": 140.0}
LANDMARKS = {
    "oakheart": (0.0, 1560.0), "bandit_camp": (-1350.0, 300.0),
    "sunken_ruins": (-150.0, -250.0), "lake": (950.0, -150.0),
}
VILLAGE_SPAWN = (2.0, 1546.0)
ROADS = [
    ((0.0, 1560.0), (-140.0, 1480.0)),
    ((0.0, 1560.0), (150.0, 1430.0)),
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


def ridged_fbm(x, z, seed, octaves):
    total = 0.0
    amp = 1.0
    freq = 1.0
    weight = 1.0
    norm = 0.0
    o = 0
    while o < octaves:
        n = value_noise(x * freq, z * freq, seed + o * 6151) * 2.0 - 1.0
        sig = 1.0 - abs(n)
        sig = sig * sig * weight
        weight = clampf(sig * 2.0, 0.0, 1.0)
        total += sig * amp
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


def shore_distance(x, z):
    return island_radius_at(x, z) - math.sqrt(x * x + z * z)


def inland_mask(shore):
    inland = clampf((shore - 26.0) / 520.0, 0.0, 1.0)
    return inland * inland * (3.0 - 2.0 * inland)


def landforms(x, z, shore):
    inland_s = inland_mask(shore)
    cont = fbm2(x * 0.0011, z * 0.0011, SEED + 202, 4)
    hills = fbm2(x * 0.0046, z * 0.0046, SEED + 211, 4)
    rid = ridged_fbm(x * 0.0024, z * 0.0024, SEED + 303, 5)
    med = fbm2(x * 0.017, z * 0.017, SEED + 317, 4)
    mount = clampf((inland_s - 0.12) / 0.88, 0.0, 1.0)
    h = 3.2
    h += cont * 24.0
    h += hills * 21.0
    h += rid * rid * MOUNTAIN_RIDGE_AMP * mount
    h += med * 7.0
    h *= inland_s
    peak_mask = clampf((shore - 40.0) / 130.0, 0.0, 1.0)
    h += PEAK_HEIGHT * PEAK_BOOST * gauss(x, z, PEAK_POS[0], PEAK_POS[1], PEAK_SIGMA) * peak_mask
    d_v = math.hypot(x - VILLAGE_SPAWN_POS[0], z - VILLAGE_SPAWN_POS[1])
    if d_v < VILLAGE_PLAIN_RADIUS:
        plain = smoothstep(VILLAGE_PLAIN_RADIUS, VILLAGE_PLAIN_RADIUS * 0.35, d_v)
        gentle = 5.4 + cont * 7.0 + hills * 6.0 + med * 2.4
        h = h + (max(gentle * inland_s + (1.0 - inland_s) * 3.0, 1.6) - h) * plain
    return h


def fine_detail(x, z):
    a = fbm2(x * 0.055, z * 0.055, SEED + 331, 3)
    b = fbm2(x * 0.145, z * 0.145, SEED + 347, 3)
    c = fbm2(x * 0.34, z * 0.34, SEED + 353, 2)
    return (a - 0.5) * 4.2 + (b - 0.5) * 2.0 + (c - 0.5) * 0.85


_hf = None


def _grid_to_world(i, j):
    step = (WORLD_HALF * 2.0) / float(EROSION_RES - 1)
    return (-WORLD_HALF + float(i) * step, -WORLD_HALF + float(j) * step)


def _build_heightfield():
    global _hf
    n = EROSION_RES
    _hf = [0.0] * (n * n)
    j = 0
    while j < n:
        i = 0
        while i < n:
            p = _grid_to_world(i, j)
            shore = shore_distance(p[0], p[1])
            if shore <= 0.0:
                h = max(shore * 0.05, -16.0)
            else:
                beach = clampf(shore / 26.0, 0.0, 1.0)
                h = 0.25 + beach * 3.6 + landforms(p[0], p[1], shore)
            _hf[j * n + i] = h
            i += 1
        j += 1
    _erode_heightfield()


def _erode_heightfield():
    n = EROSION_RES
    cell = (WORLD_HALF * 2.0) / float(n - 1)
    talus = math.tan(math.radians(EROSION_TALUS_DEG)) * cell
    step_i = 0
    while step_i < EROSION_STEPS:
        move = [0.0] * (n * n)
        j = 0
        while j < n:
            i = 0
            while i < n:
                hc = _hf[j * n + i]
                for d in range(4):
                    ni, nj = i, j
                    if d == 0:
                        ni = i + 1
                    elif d == 1:
                        ni = i - 1
                    elif d == 2:
                        nj = j + 1
                    else:
                        nj = j - 1
                    if ni < 0 or nj < 0 or ni >= n or nj >= n:
                        continue
                    hn = _hf[nj * n + ni]
                    if hc <= 0.4:
                        continue
                    excess = hc - hn - talus
                    if excess > 0.0:
                        m = excess * EROSION_RATE * 0.25
                        move[j * n + i] -= m
                        move[nj * n + ni] += m
                i += 1
            j += 1
        k = 0
        while k < n * n:
            _hf[k] += move[k]
            k += 1
        step_i += 1


def _eroded_sample(x, z):
    if _hf is None:
        _build_heightfield()
    n = EROSION_RES
    step = (WORLD_HALF * 2.0) / float(n - 1)
    fx = clampf((x + WORLD_HALF) / step, 0.0, float(n - 1) - 0.001)
    fz = clampf((z + WORLD_HALF) / step, 0.0, float(n - 1) - 0.001)
    i = int(math.floor(fx))
    j = int(math.floor(fz))
    tx = fx - float(i)
    tz = fz - float(j)
    h00 = _hf[j * n + i]
    h10 = _hf[j * n + i + 1]
    h01 = _hf[(j + 1) * n + i]
    h11 = _hf[(j + 1) * n + i + 1]
    a = h00 + (h10 - h00) * tx
    b = h01 + (h11 - h01) * tx
    return a + (b - a) * tz


def height_raw(x, z):
    shore = shore_distance(x, z)
    if shore <= 0.0:
        return max(shore * 0.05, -16.0)
    beach = clampf(shore / 26.0, 0.0, 1.0)
    h = 0.25 + beach * 3.6 + landforms(x, z, shore)
    inland_s = inland_mask(shore)
    if inland_s > 0.0:
        h = h + (_eroded_sample(x, z) - h) * inland_s
    h += beach * fine_detail(x, z)
    d_lake = math.hypot(x - LAKE_POS[0], z - LAKE_POS[1])
    if d_lake < LAKE_RADIUS:
        t = smoothstep(LAKE_RADIUS, LAKE_RADIUS * 0.62, d_lake)
        h = h + (LAKE_DEPTH - h) * t
    return h


def slope_deg_at(x, z):
    e = 1.5
    hl = height_at(x - e, z)
    hr = height_at(x + e, z)
    hd = height_at(x, z - e)
    hu = height_at(x, z + e)
    gx = (hr - hl) / (2.0 * e)
    gz = (hu - hd) / (2.0 * e)
    return math.degrees(math.atan(math.sqrt(gx * gx + gz * gz)))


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
            ha = max(pad_flattened_height(a[0], a[1]), 0.8)
            hb = max(pad_flattened_height(b[0], b[1]), 0.8)
            best_h = ha + (hb - ha) * t
    mask = 1.0 - smoothstep(ROAD_WIDTH * 0.35, ROAD_WIDTH * 1.05, best_dist)
    grade = 1.0 - smoothstep(ROAD_WIDTH * 0.5, ROAD_WIDTH * 3.0, best_dist)
    return {"dist": best_dist, "h": best_h, "mask": mask, "grade": grade}


def pad_flattened_height(x, z):
    h = height_raw(x, z)
    for landmark_id, radius in PADS.items():
        pos = LANDMARKS[landmark_id]
        d = math.hypot(x - pos[0], z - pos[1])
        flat_r = radius * 0.42
        blend_r = radius + 75.0
        if d < blend_r:
            t = smoothstep(blend_r, flat_r, d)
            h = h + (pad_height(landmark_id) - h) * t
    return h


def height_at(x, z):
    h = pad_flattened_height(x, z)
    info = road_info(x, z)
    if info["grade"] > 0.0:
        padm = pad_mask_at(x, z)
        h = h + (info["h"] - h) * info["grade"] * 0.85 * (1.0 - padm)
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


def _gd_source():
    import os
    p = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                     "scripts", "game", "world_gen.gd")
    with open(p) as fh:
        return fh.read()


class TestWorldGen(unittest.TestCase):
    def test_mirror_thresholds_match_gdscript(self):
        """The Python mirror silently drifted from world_gen.gd once (biome
        height thresholds were updated in the GDScript only), which let a real
        regression through. Read the real source and compare the numbers."""
        import re
        gd = _gd_source()
        m = re.search(r"if h > ([0-9.]+):\s*return \"mountain\"", gd)
        self.assertIsNotNone(m, "could not find the mountain threshold in world_gen.gd")
        self.assertEqual(float(m.group(1)), 92.0)
        m = re.search(r"if h > ([0-9.]+):\s*return \"highland\"", gd)
        self.assertIsNotNone(m, "could not find the highland threshold in world_gen.gd")
        self.assertEqual(float(m.group(1)), 58.0)
        for name, val in (("EROSION_RES", EROSION_RES), ("EROSION_STEPS", EROSION_STEPS),
                          ("EROSION_RATE", EROSION_RATE), ("MOUNTAIN_RIDGE_AMP", MOUNTAIN_RIDGE_AMP),
                          ("PEAK_BOOST", PEAK_BOOST), ("VILLAGE_PLAIN_RADIUS", VILLAGE_PLAIN_RADIUS)):
            mm = re.search(r"const " + name + r":\s*\w+\s*=\s*([0-9.]+)", gd)
            self.assertIsNotNone(mm, "const %s missing from world_gen.gd" % name)
            self.assertEqual(float(mm.group(1)), float(val),
                             "%s drifted: gd=%s py=%s" % (name, mm.group(1), val))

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

    def test_terrain_has_real_relief(self):
        """The ground must not be 'flat with just bumps'. A 64 m chunk of
        forest near the village should contain several metres of relief."""
        total = 0.0
        n = 0
        for k in range(120):
            rx = VILLAGE_SPAWN[0] + (hash2(k, 7, 4242) - 0.5) * 900.0
            rz = VILLAGE_SPAWN[1] + (hash2(k, 19, 4343) - 0.5) * 900.0
            if shore_distance(rx, rz) <= 60.0:
                continue
            hs = [height_at(rx + a * 16.0, rz + b * 16.0) for a in range(5) for b in range(5)]
            total += max(hs) - min(hs)
            n += 1
        avg = total / max(n, 1)
        self.assertGreater(avg, 2.5, "terrain is flat again: only %.2f m relief" % avg)

    def test_village_stays_gentle_and_walkable(self):
        """Detailed terrain must not put the beginner village on a cliff."""
        self.assertLess(slope_deg_at(*VILLAGE_SPAWN), 12.0)
        self.assertLess(height_at(*VILLAGE_SPAWN), 20.0)

    def test_terrain_is_mostly_walkable(self):
        walkable = 0
        total = 0
        for k in range(400):
            x = (hash2(k, 3, 5150) - 0.5) * 3600.0
            z = (hash2(k, 5, 5250) - 0.5) * 3600.0
            if shore_distance(x, z) < 80.0:
                continue
            total += 1
            if slope_deg_at(x, z) < 40.0:
                walkable += 1
        self.assertGreater(walkable / max(total, 1), 0.95)

    def test_peak_is_high(self):
        self.assertGreater(height_raw(PEAK_POS[0], PEAK_POS[1]), 45.0)

    def test_village_and_pois_are_dry(self):
        for lm in ("oakheart", "bandit_camp", "sunken_ruins"):
            px, pz = LANDMARKS[lm]
            self.assertGreater(height_at(px, pz), 0.5, f"{lm} is flooded")

    def test_village_spawn_is_dry_and_in_village(self):
        sx, sz = VILLAGE_SPAWN
        self.assertGreater(height_at(sx, sz), 0.5)
        ox, oz = LANDMARKS["oakheart"]
        self.assertLess(math.hypot(sx - ox, sz - oz), 30.0, "spawn must sit in the small village")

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




# ---------------- v2 mirrors: forest island + monster rings ----------------
def moisture_at(x, z):
    return fbm2(x * 0.0021, z * 0.0021, SEED + 404, 3)


def biome_at(x, z):
    h = height_at(x, z)
    if h < 0.05:
        return "sea"
    info = road_info(x, z)
    if info["mask"] > 0.45:
        return "road"
    if h < 1.8:
        return "beach"
    if pad_mask_at(x, z) > 0.5:
        return "pad"
    d_lake = math.hypot(x - LAKE_POS[0], z - LAKE_POS[1])
    if d_lake < LAKE_RADIUS + 14.0 and h < 3.0:
        return "beach"
    if h > 92.0:
        return "mountain"
    if h > 58.0:
        return "highland"
    if h > 40.0 and gauss(x, z, PEAK_POS[0], PEAK_POS[1], 600.0) > 0.25:
        return "highland"
    d_village = math.hypot(x - VILLAGE_SPAWN[0], z - VILLAGE_SPAWN[1])
    if d_village < 150.0:
        return "grass"
    if moisture_at(x, z) > 0.16:
        return "forest"
    return "grass"


def pad_mask_at(x, z):
    m = 0.0
    for landmark_id, radius in PADS.items():
        pos = LANDMARKS[landmark_id]
        d = math.hypot(x - pos[0], z - pos[1])
        flat_r = radius * 0.42
        blend_r = radius + 75.0
        if d < blend_r:
            m = max(m, 1.0 - smoothstep(flat_r, blend_r, d))
    return m


def enemy_region_at(x, z):
    """Mirror of the v2 distance-from-village monster rings."""
    h = height_at(x, z)
    if h < 0.3:
        return {"enemy": "", "density": 0.0}
    d = math.hypot(x - VILLAGE_SPAWN[0], z - VILLAGE_SPAWN[1])
    if d < 100.0:
        return {"enemy": "", "density": 0.0}
    if d < 560.0:
        return {"enemy": "wolf", "density": 0.5}
    if d < 1300.0:
        pick = hash2(int(x / 97.0), int(z / 97.0), SEED + 41)
        if pick > 0.62:
            return {"enemy": "bandit_archer", "density": 0.4}
        return {"enemy": "bandit", "density": 0.45}
    if d < 1900.0:
        pick2 = hash2(int(x / 89.0), int(z / 89.0), SEED + 57)
        if pick2 > 0.55:
            return {"enemy": "skeleton", "density": 0.5}
        return {"enemy": "bandit_archer", "density": 0.35}
    pick3 = hash2(int(x / 83.0), int(z / 83.0), SEED + 73)
    if pick3 > 0.72:
        return {"enemy": "skeleton_guardian", "density": 0.25}
    return {"enemy": "skeleton", "density": 0.4}


class TestV2WorldRules(unittest.TestCase):
    def test_village_ground_is_safe(self):
        for dx, dz in ((0, 0), (40, 10), (-30, -25), (20, 30)):
            x, z = VILLAGE_SPAWN[0] + dx, VILLAGE_SPAWN[1] + dz
            if height_at(x, z) > 0.3:
                self.assertEqual(enemy_region_at(x, z)["enemy"], "", "no spawns inside the village")

    def test_wolf_ring_just_past_the_tree_line(self):
        found_wolf = 0
        for d in range(120, 400, 40):
            for ang in range(0, 360, 45):
                x = VILLAGE_SPAWN[0] + d * math.cos(math.radians(ang))
                z = VILLAGE_SPAWN[1] + d * math.sin(math.radians(ang))
                if height_at(x, z) > 0.3 and enemy_region_at(x, z)["enemy"] == "wolf":
                    found_wolf += 1
        self.assertGreater(found_wolf, 10, "the first ring around the village is wolves")

    def test_rings_get_worse_with_distance(self):
        # sample one dry point per ring and confirm the enemy family changes
        def ring_enemies(d_lo, d_hi):
            kinds = set()
            for d in range(d_lo, d_hi, 60):
                for ang in range(0, 360, 30):
                    x = VILLAGE_SPAWN[0] + d * math.cos(math.radians(ang))
                    z = VILLAGE_SPAWN[1] + d * math.sin(math.radians(ang))
                    if height_at(x, z) > 0.3:
                        e = enemy_region_at(x, z)["enemy"]
                        if e:
                            kinds.add(e)
            return kinds
        near = ring_enemies(120, 480)
        mid = ring_enemies(700, 1200)
        deep = ring_enemies(1400, 1850)
        self.assertIn("wolf", near)
        self.assertTrue({"bandit", "bandit_archer"} & mid)
        self.assertTrue({"skeleton", "skeleton_guardian", "bandit_archer"} & deep)

    def test_island_is_forest_with_a_grass_skirt(self):
        forest = 0
        grass = 0
        total = 0
        half = 2000.0
        step = 125.0
        x = -half
        while x <= half:
            z = -half
            while z <= half:
                b = biome_at(x, z)
                if b in ("forest", "grass"):
                    total += 1
                    if b == "forest":
                        forest += 1
                    else:
                        grass += 1
                z += step
            x += step
        self.assertGreater(total, 100)
        self.assertGreater(forest / total, 0.7, "v2: the island is a monster forest")
        # just outside the palisade pad but inside the 150 m skirt: grass
        self.assertEqual(biome_at(97.0, 1506.0), "grass")


if __name__ == "__main__":
    unittest.main(verbosity=2)
