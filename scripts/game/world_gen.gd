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

# ---- v3 detailed terrain (technique from skills/blender/skills/blender-environment-kits)
# The island is built from a multi-scale landform stack (continental shape,
# rolling hills, ridged multifractal mountains, medium ground detail), then run
# through a thermal-erosion pass on a coarse grid, then topped up with fine
# analytic detail below the grid resolution. See docs/ARCHITECTURE.md.
const EROSION_RES: int = 129           # 2^7 + 1, the skill's recommended grid
const EROSION_STEPS: int = 14          # thermal relaxation passes
const EROSION_TALUS_DEG: float = 33.0  # skill default: material slides above 33 deg
const EROSION_RATE: float = 0.25       # skill default
const ROCK_SLOPE_DEG: float = 35.0     # skill default: rock above 35 deg
const SNOW_HEIGHT_FRAC: float = 0.72   # snow above 72% of the peak height
const SNOW_MAX_SLOPE_DEG: float = 40.0 # ... but it slides off slopes steeper than ~40 deg
const VILLAGE_PLAIN_RADIUS: float = 150.0  # the beginner valley stays gentle ground
const MOUNTAIN_RIDGE_AMP: float = 62.0
const PEAK_BOOST: float = 1.85

# Landmark flattening pads (lake deliberately absent: it stays water).
const PADS: Dictionary = {
	"oakheart": 68.0, "bandit_camp": 95.0, "sunken_ruins": 140.0,
}

static var _pad_height_cache: Dictionary = {}
static var _hf: PackedFloat32Array = PackedFloat32Array()   # eroded height grid
static var _hf_ready: bool = false
static var _road_h_cache: Dictionary = {}   # road endpoint heights never change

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

static func ridged_fbm(x: float, z: float, seed: int, octaves: int) -> float:
	## Ridged multifractal — sharp ridge lines and crests, the classic mountain
	## generator. Mirrors the environment-kits terrain skill's `--type ridged`.
	## Returns 0..1, where 1 is a ridge crest.
	var total: float = 0.0
	var amp: float = 1.0
	var freq: float = 1.0
	var weight: float = 1.0
	var norm: float = 0.0
	var o: int = 0
	while o < octaves:
		var n: float = value_noise(x * freq, z * freq, seed + o * 6151) * 2.0 - 1.0
		var sig: float = 1.0 - absf(n)          # fold into a ridge
		sig = sig * sig * weight
		weight = clampf(sig * 2.0, 0.0, 1.0)    # gain: crests sharpen, flanks fade
		total += sig * amp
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

static func shore_distance(x: float, z: float) -> float:
	## Metres inside the coastline: >0 on land, <=0 at sea.
	return island_radius_at(x, z) - sqrt(x * x + z * z)

static func inland_mask(shore: float) -> float:
	## 0 at the coast → 1 about half a kilometre inland. Hills and mountains
	## grow with it, so the shore stays a gentle plain and the interior gets
	## real relief instead of the old "flat sheet with bumps".
	var inland: float = clampf((shore - 26.0) / 520.0, 0.0, 1.0)
	return inland * inland * (3.0 - 2.0 * inland)

static func landforms(x: float, z: float, shore: float) -> float:
	## The multi-scale landform stack, before erosion. `shore` is metres inside
	## the coastline.
	var inland_s: float = inland_mask(shore)
	# continental: the slow rise and fall of whole districts (~900 m features)
	var cont: float = fbm2(x * 0.0011, z * 0.0011, SEED + 202, 4)
	# rolling hills (~220 m features)
	var hills: float = fbm2(x * 0.0046, z * 0.0046, SEED + 211, 4)
	# ridged multifractal: ridge lines and mountain ranges (~400 m, 5 octaves)
	var rid: float = ridged_fbm(x * 0.0024, z * 0.0024, SEED + 303, 5)
	# medium ground detail, tens of metres across — this is what reads as
	# "not flat" from the ground, and it survives erosion
	var med: float = fbm2(x * 0.017, z * 0.017, SEED + 317, 4)
	# mountains only grow well inland
	var mount: float = clampf((inland_s - 0.12) / 0.88, 0.0, 1.0)
	var h: float = 3.2
	h += cont * 24.0
	h += hills * 21.0
	h += rid * rid * MOUNTAIN_RIDGE_AMP * mount
	h += med * 7.0
	h *= inland_s
	# the named massif. A coastal mountain is perfectly natural, so it is masked
	# by how far it sits from the water rather than by the inland ramp — the
	# massif lies only ~400 m from its own shore and must not be flattened away.
	var peak_mask: float = clampf((shore - 40.0) / 130.0, 0.0, 1.0)
	h += PEAK_HEIGHT * PEAK_BOOST * _gauss(x, z, PEAK_POS.x, PEAK_POS.y, PEAK_SIGMA) * peak_mask
	# Flatten the play area and blend it smoothly — the environment-kits
	# skill's --flatten. The beginner village has to sit in calm, walkable
	# grass, so within the village plain the relief is damped back to gentle
	# rolling ground while still keeping its small-scale shape.
	var d_v: float = Vector2(x, z).distance_to(Data.VILLAGE_SPAWN)
	if d_v < VILLAGE_PLAIN_RADIUS:
		var plain: float = _smoothstep(VILLAGE_PLAIN_RADIUS, VILLAGE_PLAIN_RADIUS * 0.35, d_v)
		# Damp the amplitude rather than planing it flat: the meadow still rolls,
		# it just stops being a mountainside. Flattening it to a plane is what
		# made the village read as "flat with just bumps".
		var gentle: float = 5.4 + cont * 7.0 + hills * 6.0 + med * 2.4
		h = lerpf(h, maxf(gentle * inland_s + (1.0 - inland_s) * 3.0, 1.6), plain)
	return h

static func fine_detail(x: float, z: float) -> float:
	## Sub-grid ground detail: small rises, hollows and humps at walking scale.
	## Added analytically after the erosion pass so erosion cannot smear it flat.
	var a: float = fbm2(x * 0.055, z * 0.055, SEED + 331, 3)   # ~18 m features
	var b: float = fbm2(x * 0.145, z * 0.145, SEED + 347, 3)   # ~7 m features
	var c: float = fbm2(x * 0.34, z * 0.34, SEED + 353, 2)     # ~3 m features
	return (a - 0.5) * 4.2 + (b - 0.5) * 2.0 + (c - 0.5) * 0.85

static func _grid_to_world(i: int, j: int) -> Vector2:
	var step: float = (Data.WORLD_HALF * 2.0) / float(EROSION_RES - 1)
	return Vector2(-Data.WORLD_HALF + float(i) * step, -Data.WORLD_HALF + float(j) * step)

static func _build_heightfield() -> void:
	## Build the coarse height grid and run the skill's thermal erosion over it.
	## Thermal erosion relaxes anything steeper than the talus angle and lets the
	## debris fill the valleys, which is what turns blobby noise into landforms
	## that read as worn, natural ground.
	var n: int = EROSION_RES
	_hf.resize(n * n)
	var j: int = 0
	while j < n:
		var i: int = 0
		while i < n:
			var p: Vector2 = _grid_to_world(i, j)
			var shore: float = shore_distance(p.x, p.y)
			var h: float = 0.0
			if shore <= 0.0:
				h = maxf(shore * 0.05, -16.0)
			else:
				# the same coastal ramp the island has always had, so the
				# outline, the minimap and every landmark stay put
				var beach: float = clampf(shore / 26.0, 0.0, 1.0)
				h = 0.25 + beach * 3.6 + landforms(p.x, p.y, shore)
			_hf[j * n + i] = h
			i += 1
		j += 1
	_erode_heightfield()
	_hf_ready = true

static func _erode_heightfield() -> void:
	## Thermal erosion on the height grid (4-neighbourhood, no wrap-around).
	var n: int = EROSION_RES
	var cell: float = (Data.WORLD_HALF * 2.0) / float(n - 1)
	var talus: float = tan(deg_to_rad(EROSION_TALUS_DEG)) * cell
	var step_i: int = 0
	while step_i < EROSION_STEPS:
		var move: PackedFloat32Array = PackedFloat32Array()
		move.resize(n * n)
		var j: int = 0
		while j < n:
			var i: int = 0
			while i < n:
				var hc: float = _hf[j * n + i]
				# neighbours: +x, -x, +z, -z (skipping the outer border)
				for d in 4:
					var ni: int = i
					var nj: int = j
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
					var hn: float = _hf[nj * n + ni]
					# only erode land, and only downwards
					if hc <= 0.4:
						continue
					var excess: float = hc - hn - talus
					if excess > 0.0:
						var m: float = excess * EROSION_RATE * 0.25
						move[j * n + i] -= m
						move[nj * n + ni] += m
				i += 1
			j += 1
		var k: int = 0
		while k < n * n:
			_hf[k] += move[k]
			k += 1
		step_i += 1

static func ensure_heightfield() -> void:
	## Build and erode the height grid now (idempotent).
	if not _hf_ready:
		_build_heightfield()

static func _eroded_sample(x: float, z: float) -> float:
	## Bilinear sample of the eroded height grid.
	if not _hf_ready:
		_build_heightfield()
	var n: int = EROSION_RES
	var step: float = (Data.WORLD_HALF * 2.0) / float(n - 1)
	var fx: float = clampf((x + Data.WORLD_HALF) / step, 0.0, float(n - 1) - 0.001)
	var fz: float = clampf((z + Data.WORLD_HALF) / step, 0.0, float(n - 1) - 0.001)
	var i: int = int(floor(fx))
	var j: int = int(floor(fz))
	var tx: float = fx - float(i)
	var tz: float = fz - float(j)
	var h00: float = _hf[j * n + i]
	var h10: float = _hf[j * n + i + 1]
	var h01: float = _hf[(j + 1) * n + i]
	var h11: float = _hf[(j + 1) * n + i + 1]
	var a: float = h00 + (h10 - h00) * tx
	var b: float = h01 + (h11 - h01) * tx
	return a + (b - a) * tz

static func height_raw(x: float, z: float) -> float:
	## Height without landmark pads or road grading.
	var shore: float = shore_distance(x, z)
	if shore <= 0.0:
		return maxf(shore * 0.05, -16.0)
	# coastal ramp — unchanged, so the island outline and minimap are stable
	var beach: float = clampf(shore / 26.0, 0.0, 1.0)
	var inland_s: float = inland_mask(shore)
	var h: float = 0.25 + beach * 3.6
	# _build_heightfield already baked the beach ramp AND the landform stack into
	# the eroded grid, so deep inland we can sample the grid directly and skip the
	# (expensive) analytic landform call entirely. Only the coastal band, where the
	# blend is partial, still needs the un-eroded form.
	if inland_s >= 0.999:
		h = _eroded_sample(x, z)
	elif inland_s > 0.0:
		h = lerpf(h + landforms(x, z, shore), _eroded_sample(x, z), inland_s)
	else:
		h += landforms(x, z, shore)
	# fine ground detail at walking scale, on top of the eroded forms
	h += beach * fine_detail(x, z)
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
			# Endpoint heights are constants. Recomputing them on every call made
			# height_at() cost three full height evaluations instead of one.
			# They must be the PAD-FLATTENED ground height, not the raw field:
			# roads used to grade towards height_raw(), which inside a landmark pad
			# differs from the flattened pad by several metres — so the road cut a
			# raised channel through the village with 45-degree sides.
			var ka: String = "%d,%d" % [int(a.x), int(a.y)]
			var kb: String = "%d,%d" % [int(b.x), int(b.y)]
			if not _road_h_cache.has(ka):
				_road_h_cache[ka] = maxf(pad_flattened_height(a.x, a.y), 0.8)
			if not _road_h_cache.has(kb):
				_road_h_cache[kb] = maxf(pad_flattened_height(b.x, b.y), 0.8)
			best_h = lerpf(float(_road_h_cache[ka]), float(_road_h_cache[kb]), t)
	# Wide, gentle shoulder. The old mask blended from 3.6 m to 9 m, so wherever a
	# graded road sat above (or below) the natural ground it produced a 45-70
	# degree wall along both sides of the road. Roads now ease into the terrain
	# over ~25 m, like a proper cutting or embankment.
	# Two different widths, and conflating them was a bug:
	#   mask  — the visible road surface (used for the dirt colour and for
	#           keeping trees and grass off the road). Stays road-width.
	#   grade — the terrain grading shoulder (used to level the ground). Wide,
	#           so a road never cuts a wall into a hillside.
	# Using the wide shoulder for both painted a 27 m disc of dirt over the
	# whole village, which is why the meadow rendered as a brown plain.
	var mask: float = 1.0 - _smoothstep(ROAD_WIDTH * 0.35, ROAD_WIDTH * 1.05, best_dist)
	var grade: float = 1.0 - _smoothstep(ROAD_WIDTH * 0.5, ROAD_WIDTH * 3.0, best_dist)
	return {"dist": best_dist, "h": best_h, "mask": mask, "grade": grade}

static func pad_flattened_height(x: float, z: float) -> float:
	## Ground height with the landmark pads applied, but NOT the road grading.
	## Roads must grade against this, not against height_raw().
	var h: float = height_raw(x, z)
	# Landmark pads flatten the ground for building sites — flat under the
	# buildings, then blended back into the natural terrain over a WIDE band.
	# The old blend was only ~19 m wide, which was invisible while the island was
	# flat; once the terrain had real relief it cut a 60-degree cliff around the
	# entire village. (The environment-kits skill's --flatten says to blend
	# smoothly — this is the "smoothly" part.)
	for landmark_id in PADS:
		var lm: Dictionary = Data.LANDMARKS[landmark_id]
		var pos: Vector2 = lm.get("pos", Vector2.ZERO)
		var radius: float = float(PADS[landmark_id])
		var d: float = Vector2(x, z).distance_to(pos)
		var flat_r: float = radius * 0.42
		var blend_r: float = radius + 75.0
		if d < blend_r:
			var t: float = _smoothstep(blend_r, flat_r, d)
			h = lerpf(h, pad_height(landmark_id), t)
	return h

static func height_at(x: float, z: float) -> float:
	## Final ground height: raw field + landmark pads + road grading.
	var h: float = pad_flattened_height(x, z)
	# Roads grade smoothly between their endpoints.
	var info: Dictionary = road_info(x, z)
	var road_mask: float = float(info["grade"])
	if road_mask > 0.0:
		# Roads never re-grade a flattened building pad. The pad is the
		# authoritative flat ground under the village and every landmark; letting
		# the road grading win tilted the village by 8.5 degrees and put 37-degree
		# banks beside the buildings.
		var padm: float = pad_mask_at(x, z)
		h = lerpf(h, float(info["h"]), road_mask * 0.85 * (1.0 - padm))
	return h

# ---------------------------------------------------------------------------
# Biomes
# ---------------------------------------------------------------------------
static func slope_deg_at(x: float, z: float) -> float:
	## Ground slope in degrees, from central differences. Drives the skill's
	## slope-based terrain material (rock above 35 deg, snow sliding off 40 deg).
	var e: float = 1.5
	var hl: float = height_at(x - e, z)
	var hr: float = height_at(x + e, z)
	var hd: float = height_at(x, z - e)
	var hu: float = height_at(x, z + e)
	var gx: float = (hr - hl) / (2.0 * e)
	var gz: float = (hu - hd) / (2.0 * e)
	return rad_to_deg(atan(sqrt(gx * gx + gz * gz)))

static func slope_deg_coarse_at(x: float, z: float) -> float:
	## Slope from the eroded height grid alone. An order of magnitude cheaper than
	## slope_deg_at (no noise, no landform stack), and entirely good enough for
	## "is this spot a cliff?" scatter and spawn tests.
	var e: float = 6.0
	var gx: float = (_eroded_sample(x + e, z) - _eroded_sample(x - e, z)) / (2.0 * e)
	var gz: float = (_eroded_sample(x, z + e) - _eroded_sample(x, z - e)) / (2.0 * e)
	var h: float = _eroded_sample(x, z)
	if h < 1.0:
		return 0.0
	return rad_to_deg(atan(sqrt(gx * gx + gz * gz)))

static func curvature_at(x: float, z: float) -> float:
	## >0 in hollows/valleys, <0 on ridges/crests. Used as cheap ambient
	## occlusion so valleys read deeper and crests catch the light.
	var e: float = 4.0
	var hc: float = height_at(x, z)
	var avg: float = (height_at(x - e, z) + height_at(x + e, z)
		+ height_at(x, z - e) + height_at(x, z + e)) * 0.25
	return clampf((avg - hc) / (e * 0.6), -1.0, 1.0)

static func moisture_at(x: float, z: float) -> float:
	return fbm2(x * 0.0021, z * 0.0021, SEED + 404, 3)

static func pad_mask_at(x: float, z: float) -> float:
	var m: float = 0.0
	for landmark_id in PADS:
		var lm: Dictionary = Data.LANDMARKS[landmark_id]
		var pos: Vector2 = lm.get("pos", Vector2.ZERO)
		var radius: float = float(PADS[landmark_id])
		var d: float = Vector2(x, z).distance_to(pos)
		var flat_r: float = radius * 0.42
		var blend_r: float = radius + 75.0
		if d < blend_r:
			m = maxf(m, 1.0 - _smoothstep(flat_r, blend_r, d))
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
	if h > 92.0:
		return "mountain"
	if h > 58.0:
		return "highland"
	if h > 40.0 and _gauss(x, z, PEAK_POS.x, PEAK_POS.y, 600.0) > 0.25:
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
			return Color(0.44, 0.52, 0.3)
		"mountain":
			return Color(0.5, 0.49, 0.48)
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
