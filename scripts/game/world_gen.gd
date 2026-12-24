extends RefCounted
## Deterministic island generation math for Aether Isle.
## Every function here is pure and engine-independent (custom integer hash
## noise instead of FastNoiseLite) so tests/test_world_gen_logic.py can mirror
## it exactly. The island carries ~15 km2 of land inside a 5120 x 5120 m sheet.

const Data = preload("res://scripts/game/data.gd")

const SEED: int = 20261223

# Terrain shaping constants
const NOISY_RADIUS_AMP: float = 440.0
const CAPE_POS: Vector2 = Vector2(1650.0, -1200.0)
const CAPE_DEPTH: float = 430.0
const CAPE_SIGMA: float = 420.0
const BAY_POS: Vector2 = Vector2(560.0, 2050.0)
const BAY_DEPTH: float = 560.0
const BAY_SIGMA: float = 420.0
const PEAK_POS: Vector2 = Vector2(-350.0, -1750.0)
const PEAK_HEIGHT: float = 58.0
const PEAK_SIGMA: float = 300.0
const LAKE_POS: Vector2 = Vector2(950.0, -150.0)
const LAKE_RADIUS: float = 190.0
const LAKE_DEPTH: float = -2.5
const ROAD_WIDTH: float = 9.0

# Landmark flattening pads (lake deliberately absent: it stays water).
const PADS: Dictionary = {
	"oakheart": 68.0, "bandit_camp": 95.0, "sunken_ruins": 140.0,
}

static var _pad_height_cache: Dictionary = {}

# ---------------------------------------------------------------------------
# Hash / noise primitives (mirrored bit-for-bit in Python — keep int64 safe)
# ---------------------------------------------------------------------------
static func hash2(ix: int, iz: int, seed: int) -> float:
	var h: int = (ix * 73856093) ^ (iz * 19349663) ^ (seed * 83492791)
	h = h & 0x7FFFFFFF
	h = (h ^ (h >> 13)) & 0x7FFFFFFF
	h = (h * 1274126177) & 0x7FFFFFFF
	h = (h ^ (h >> 16)) & 0x7FFFFFFF
	return float(h & 0xFFFFFF) / 16777216.0

static func _smooth(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)

static func value_noise(x: float, z: float, seed: int) -> float:
	var ix: int = int(floor(x))
	var iz: int = int(floor(z))
	var fx: float = x - float(ix)
	var fz: float = z - float(iz)
	var v00: float = hash2(ix, iz, seed)
	var v10: float = hash2(ix + 1, iz, seed)
	var v01: float = hash2(ix, iz + 1, seed)
	var v11: float = hash2(ix + 1, iz + 1, seed)
	var sx: float = _smooth(fx)
	var sz: float = _smooth(fz)
	var a: float = v00 + (v10 - v00) * sx
	var b: float = v01 + (v11 - v01) * sx
	return a + (b - a) * sz

static func fbm2(x: float, z: float, seed: int, octaves: int) -> float:
	var total: float = 0.0
	var amp: float = 1.0
	var freq: float = 1.0
	var norm: float = 0.0
	var o: int = 0
	while o < octaves:
		total += value_noise(x * freq, z * freq, seed + o * 7919) * amp
		norm += amp
		amp *= 0.5
		freq *= 2.0
		o += 1
	return total / norm

static func _gauss(x: float, z: float, cx: float, cz: float, sigma: float) -> float:
	var dx: float = x - cx
	var dz: float = z - cz
	return exp(-((dx * dx + dz * dz) / (2.0 * sigma * sigma)))

static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	if edge0 == edge1:
		return 0.0
	var t: float = clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return _smooth(t)

# ---------------------------------------------------------------------------
# Height field
# ---------------------------------------------------------------------------
static func island_radius_at(x: float, z: float) -> float:
	var r_noise: float = (fbm2(x * 0.0012, z * 0.0012, SEED + 101, 3) - 0.5) * NOISY_RADIUS_AMP
	var cape: float = CAPE_DEPTH * _gauss(x, z, CAPE_POS.x, CAPE_POS.y, CAPE_SIGMA)
	var bay: float = BAY_DEPTH * _gauss(x, z, BAY_POS.x, BAY_POS.y, BAY_SIGMA)
	return Data.ISLAND_RADIUS + r_noise + cape - bay

static func height_raw(x: float, z: float) -> float:
	## Height without landmark pads or road grading.
	var r: float = sqrt(x * x + z * z)
	var isl: float = island_radius_at(x, z)
	var base: float = (isl - r) / 320.0
	var h: float = 0.0
	if base <= 0.0:
		h = maxf(base * 16.0, -16.0)
	else:
		if base < 1.0:
			h = 0.25 + base * 9.75
		else:
			h = 10.0 + fbm2(x * 0.004, z * 0.004, SEED + 202, 4) * 26.0 * minf(base - 1.0, 1.6)
		var land_mask: float = minf(base, 1.0)
		h += PEAK_HEIGHT * _gauss(x, z, PEAK_POS.x, PEAK_POS.y, PEAK_SIGMA) * land_mask
		var ridge_mask: float = clampf((h - 24.0) / 30.0, 0.0, 1.0)
		h += fbm2(x * 0.0028, z * 0.0028, SEED + 303, 3) * 18.0 * ridge_mask
	var d_lake: float = Vector2(x, z).distance_to(LAKE_POS)
	if d_lake < LAKE_RADIUS:
		var t: float = _smoothstep(LAKE_RADIUS, LAKE_RADIUS * 0.62, d_lake)
		h = lerpf(h, LAKE_DEPTH, t)
	return h

static func pad_height(landmark_id: String) -> float:
	if _pad_height_cache.has(landmark_id):
		return float(_pad_height_cache[landmark_id])
	var lm: Dictionary = Data.LANDMARKS.get(landmark_id, {})
	if lm.is_empty():
		return 0.0
	var pos: Vector2 = lm.get("pos", Vector2.ZERO)
	var h: float = height_raw(pos.x, pos.y)
	# Never let a pad sink under the waves (a flooded village helps nobody).
	h = maxf(h, 1.2)
	_pad_height_cache[landmark_id] = h
	return h

static func road_info(x: float, z: float) -> Dictionary:
	## Nearest road segment: {"dist", "h" (graded height), "mask" 0..1}
	var best_dist: float = 1e9
	var best_h: float = 0.0
	var p: Vector2 = Vector2(x, z)
	for seg in Data.ROADS:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var ab: Vector2 = b - a
		var len2: float = ab.length_squared()
		var t: float = 0.0
		if len2 > 0.0001:
			t = clampf((p - a).dot(ab) / len2, 0.0, 1.0)
		var proj: Vector2 = a + ab * t
		var d: float = p.distance_to(proj)
		if d < best_dist:
			best_dist = d
			var ha: float = maxf(height_raw(a.x, a.y), 0.8)
			var hb: float = maxf(height_raw(b.x, b.y), 0.8)
			best_h = lerpf(ha, hb, t)
	var mask: float = 1.0 - _smoothstep(ROAD_WIDTH * 0.4, ROAD_WIDTH, best_dist)
	return {"dist": best_dist, "h": best_h, "mask": mask}

static func height_at(x: float, z: float) -> float:
	## Final ground height: raw field + landmark pads + road grading.
	var h: float = height_raw(x, z)
	# Landmark pads flatten the ground for building sites.
	for landmark_id in PADS:
		var lm: Dictionary = Data.LANDMARKS[landmark_id]
		var pos: Vector2 = lm.get("pos", Vector2.ZERO)
		var radius: float = float(PADS[landmark_id])
		var d: float = Vector2(x, z).distance_to(pos)
		if d < radius:
			var t: float = _smoothstep(radius, radius * 0.72, d)
			h = lerpf(h, pad_height(landmark_id), t)
	# Roads grade smoothly between their endpoints.
	var info: Dictionary = road_info(x, z)
	var road_mask: float = float(info["mask"])
	if road_mask > 0.0:
		h = lerpf(h, float(info["h"]), road_mask * 0.85)
	return h

# ---------------------------------------------------------------------------
# Biomes
# ---------------------------------------------------------------------------
static func moisture_at(x: float, z: float) -> float:
	return fbm2(x * 0.0021, z * 0.0021, SEED + 404, 3)

static func pad_mask_at(x: float, z: float) -> float:
	var m: float = 0.0
	for landmark_id in PADS:
		var lm: Dictionary = Data.LANDMARKS[landmark_id]
		var pos: Vector2 = lm.get("pos", Vector2.ZERO)
		var radius: float = float(PADS[landmark_id])
		var d: float = Vector2(x, z).distance_to(pos)
		if d < radius:
			m = maxf(m, 1.0 - _smoothstep(radius * 0.7, radius, d))
	return m

static func biome_at(x: float, z: float) -> String:
	var h: float = height_at(x, z)
	if h < 0.05:
		return "sea"
	var info: Dictionary = road_info(x, z)
	if float(info["mask"]) > 0.45:
		return "road"
	if h < 1.8:
		return "beach"
	if pad_mask_at(x, z) > 0.5:
		return "pad"
	var d_lake: float = Vector2(x, z).distance_to(LAKE_POS)
	if d_lake < LAKE_RADIUS + 14.0 and h < 3.0:
		return "beach"
	if h > 44.0:
		return "mountain"
	if h > 30.0:
		return "highland"
	if h > 22.0 and _gauss(x, z, PEAK_POS.x, PEAK_POS.y, 600.0) > 0.25:
		return "highland"
	# v2: the island IS a monster forest — grass survives only near the village
	var d_village: float = Vector2(x, z).distance_to(Data.VILLAGE_SPAWN)
	if d_village < 150.0:
		return "grass"
	if moisture_at(x, z) > 0.16:
		return "forest"
	return "grass"

static func biome_color(biome: String) -> Color:
	match biome:
		"sea":
			return Color(0.25, 0.32, 0.34)
		"beach":
			return Color(0.83, 0.76, 0.55)
		"grass":
			return Color(0.42, 0.62, 0.3)
		"forest":
			return Color(0.24, 0.42, 0.22)
		"highland":
			return Color(0.5, 0.55, 0.38)
		"mountain":
			return Color(0.52, 0.5, 0.48)
		"road":
			return Color(0.55, 0.44, 0.3)
		"pad":
			return Color(0.62, 0.56, 0.42)
	return Color(0.42, 0.62, 0.3)

static func terrain_color_at(x: float, z: float) -> Color:
	## Vertex colour with a little deterministic variation so flat shading
	## still reads as natural ground.
	var biome: String = biome_at(x, z)
	var base: Color = biome_color(biome)
	var v: float = (value_noise(x * 0.35, z * 0.35, SEED + 505) - 0.5) * 0.1
	return Color(clampf(base.r + v, 0.0, 1.0), clampf(base.g + v, 0.0, 1.0), clampf(base.b + v, 0.0, 1.0))

# ---------------------------------------------------------------------------
# Deterministic scatter inside a chunk (used for decor, gatherables, spawns)
# ---------------------------------------------------------------------------
static func scatter_in_chunk(cx: int, cz: int, salt: int, count: int, chunk_size: float) -> Array:
	## Array of Vector2 world positions, deterministic per (cx, cz, salt).
	var out: Array = []
	var i: int = 0
	while i < count:
		var hx: float = hash2(cx * 131 + i, cz * 131 + salt, SEED + 606 + salt)
		var hz: float = hash2(cx * 131 + salt, cz * 131 + i, SEED + 707 + salt)
		out.append(Vector2((float(cx) + hx) * chunk_size, (float(cz) + hz) * chunk_size))
		i += 1
	return out

# ---------------------------------------------------------------------------
# Region rules (what spawns where)
# ---------------------------------------------------------------------------
static func enemy_region_at(x: float, z: float) -> Dictionary:
	## {"enemy": id or "", "density": 0..1} for natural (non-landmark) spawns.
	## v2: rings of monsters by distance from the beginner village — the
	## further out you walk into the forest, the worse it gets.
	var h: float = height_at(x, z)
	if h < 0.3:
		return {"enemy": "", "density": 0.0}
	var p: Vector2 = Vector2(x, z)
	var d: float = p.distance_to(Data.VILLAGE_SPAWN)
	# the village itself is safe
	if d < 100.0:
		return {"enemy": "", "density": 0.0}
	# fixed flavour pockets first
	if p.distance_to(Vector2(-1350.0, 300.0)) < 300.0:
		return {"enemy": "bandit", "density": 0.7}
	if p.distance_to(Vector2(-150.0, -250.0)) < 260.0 and p.distance_to(Vector2(-150.0, -250.0)) > 60.0:
		return {"enemy": "skeleton", "density": 0.6}
	# ring 1: wolves just past the tree line (100 - 560 m)
	if d < 560.0:
		return {"enemy": "wolf", "density": 0.5}
	# ring 2: bandits + archers in the mid forest (560 - 1300 m)
	if d < 1300.0:
		var pick: float = hash2(int(x / 97.0), int(z / 97.0), SEED + 41)
		if pick > 0.62:
			return {"enemy": "bandit_archer", "density": 0.4}
		return {"enemy": "bandit", "density": 0.45}
	# ring 3: bones in the deep forest (1300 - 1900 m)
	if d < 1900.0:
		var pick2: float = hash2(int(x / 89.0), int(z / 89.0), SEED + 57)
		if pick2 > 0.55:
			return {"enemy": "skeleton", "density": 0.5}
		return {"enemy": "bandit_archer", "density": 0.35}
	# ring 4: the deepest wood — ranks 3-5 stalk here
	var pick3: float = hash2(int(x / 83.0), int(z / 83.0), SEED + 73)
	if pick3 > 0.72:
		return {"enemy": "skeleton_guardian", "density": 0.25}
	return {"enemy": "skeleton", "density": 0.4}

static func gatherable_at(x: float, z: float) -> String:
	## What resource node (if any) naturally belongs at this point.
	var biome: String = biome_at(x, z)
	var h: float = height_at(x, z)
	if biome == "grass" or biome == "forest":
		return "mat_herb"
	if biome == "highland" or biome == "mountain":
		if h > 16.0:
			return "mat_iron_ore"
	return ""

# Fixed interactable placements (chests, altar, fish spots) — hand placed.
const FIXED_NODES: Array = [
	{"type": "chest", "id": "chest_camp", "pos": Vector2(-1360.0, 280.0), "items": [{"id": "potion_health_s", "count": 2}], "gold": 25},
	{"type": "chest", "id": "chest_ruins_altar", "pos": Vector2(-150.0, -260.0), "items": [{"id": "mat_relic", "count": 1}], "gold": 0},
	{"type": "chest", "id": "chest_deepwood", "pos": Vector2(-980.0, 760.0), "items": [{"id": "ring_1", "count": 1}, {"id": "potion_mana_m", "count": 1}], "gold": 30},
	{"type": "chest", "id": "chest_forest", "pos": Vector2(-900.0, 900.0), "items": [{"id": "potion_health_m", "count": 1}], "gold": 15},
	{"type": "fish", "id": "fish_lake_a", "pos": Vector2(880.0, -40.0)},
	{"type": "fish", "id": "fish_lake_b", "pos": Vector2(1030.0, -260.0)},
	{"type": "campfire", "id": "fire_camp", "pos": Vector2(-1330.0, 330.0)},
	{"type": "shrine", "id": "shrine_village", "pos": Vector2(28.0, 1544.0)},
]

const BOSS_SPAWN: Dictionary = {"enemy": "ashen_warden", "pos": Vector2(-420.0, -900.0)}
const GUARDIAN_SPAWN: Dictionary = {"enemy": "skeleton_guardian", "pos": Vector2(-150.0, -240.0)}

# ---------------------------------------------------------------------------
# Measurement (used by tests and the map screen)
# ---------------------------------------------------------------------------
static func land_area_km2(samples_per_side: int) -> float:
	## Monte-grid estimate of land area: cells with height > 0.05.
	var half: float = Data.WORLD_HALF
	var step: float = (half * 2.0) / float(samples_per_side)
	var land: int = 0
	var total: int = samples_per_side * samples_per_side
	var iz: int = 0
	while iz < samples_per_side:
		var z: float = -half + (float(iz) + 0.5) * step
		var ix: int = 0
		while ix < samples_per_side:
			var x: float = -half + (float(ix) + 0.5) * step
			if height_raw(x, z) > 0.05:
				land += 1
			ix += 1
		iz += 1
	var cell_area: float = step * step
	return (float(land) * cell_area) / 1000000.0

static func is_in_world(x: float, z: float) -> bool:
	return absf(x) <= Data.WORLD_HALF and absf(z) <= Data.WORLD_HALF

static func landmark_at(x: float, z: float) -> String:
	## Returns landmark id when (x,z) is inside its discovery radius, else "".
	var p: Vector2 = Vector2(x, z)
	for lm_id in Data.LANDMARK_IDS:
		var lm: Dictionary = Data.LANDMARKS[lm_id]
		var pos: Vector2 = lm.get("pos", Vector2.ZERO)
		var radius: float = float(lm.get("radius", 60.0))
		if p.distance_to(pos) <= radius:
			return lm_id
	return ""
