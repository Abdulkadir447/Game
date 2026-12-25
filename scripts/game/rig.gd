extends RefCounted
## Aether Isle v3 character foundry. Articulated procedural humanoids (male &
## female builds), a quadruped wolf, and a weapon forge. Every model is a
## pivot tree: Node3D joints (hips/spine/chest/neck/head, shoulders/elbows,
## hips/knees) with lathe-turned limbs — so code can pose and animate them
## (walk cycles, A-pose previews, attack swings). Works headless: the joint
## tree still exists, meshes are simply skipped.

const MeshKit = preload("res://scripts/game/meshkit.gd")
const Materials = preload("res://scripts/game/materials.gd")

# Build proportions per gender (metres, 1.0 = reference male)
const BUILDS: Dictionary = {
	"male": {"height": 1.0, "shoulder": 1.0, "hip": 1.0, "chest": 1.0, "limb": 1.0,
		"head": 1.0, "waist": 1.0, "jaw": 1.0},
	"female": {"height": 0.93, "shoulder": 0.86, "hip": 1.1, "chest": 0.94, "limb": 0.88,
		"head": 0.96, "waist": 0.84, "jaw": 0.86},
}

# ---------------------------------------------------------------- humanoid
static func humanoid(cfg: Dictionary) -> Node3D:
	## cfg: gender male/female, skin, hair, hair_style short/long/bald/bun/ponytail,
	## torso_set linen/leather/metal, torso_color, sleeve_color, legs_color,
	## boots_color, belt_color, scale (float), bulk (float), bare (bool: sleeves=skin),
	## robe_color (Color or null → tunic skirt), apron (Color or null), hood (Color or null),
	## cape (Color or null), tabard (Color or null), face_paint (Color or null),
	## eye_color, jaw (float), pauldrons (Color or null), bracers (Color or null)
	var gender: String = str(cfg.get("gender", "male"))
	var b: Dictionary = BUILDS.get(gender, BUILDS["male"])
	var bulk: float = float(cfg.get("bulk", 1.0))
	var scale: float = float(cfg.get("scale", 1.0))
	var skin: Color = cfg.get("skin", Color(0.87, 0.72, 0.6))
	var hair_col: Color = cfg.get("hair", Color(0.25, 0.18, 0.12))
	var torso_color: Color = cfg.get("torso_color", Color(0.5, 0.5, 0.55))
	var torso_set: String = str(cfg.get("torso_set", "linen"))
	var legs_color: Color = cfg.get("legs_color", torso_color.darkened(0.3))
	var boots_color: Color = cfg.get("boots_color", Color(0.28, 0.2, 0.14))
	var bare: bool = bool(cfg.get("bare", false))

	var h: float = float(b["height"]) * scale
	var shoulder: float = float(b["shoulder"]) * bulk * scale
	var hipw: float = float(b["hip"]) * bulk * scale
	var limb: float = float(b["limb"]) * (0.94 + bulk * 0.06) * scale
	var chest: float = float(b["chest"]) * bulk * scale
	var waist: float = float(b["waist"]) * bulk * scale
	var head_s: float = float(b["head"]) * scale

	var root: Node3D = Node3D.new()
	root.name = "Humanoid"

	# Skin must go through Materials.skin(), NOT the character shader with the
	# "linen" PBR set — that albedo is near-white and blew the whole head out
	# into a featureless white egg (see Materials.skin's own note).
	var mat_skin: Material = Materials.skin(skin)
	# Metallic must stay LOW on characters. In GL Compatibility there is no
	# reflection probe, so a high-metallic surface has nothing to reflect except
	# the bright sky and blows straight out to pure white (245,245,250) — that is
	# what the "two white balls on the shoulders" actually were: the deltoid and
	# pectoral spheres rendered as mirror-bright metal, not a modelling problem.
	var mat_torso: Material = Materials.character(torso_set, torso_color,
		0.2 if torso_set == "metal" else 0.0, 1.55)
	var mat_sleeve: Material = mat_skin if bare else Materials.character(str(cfg.get("sleeve_set", torso_set)),
		cfg.get("sleeve_color", torso_color.darkened(0.08)), 0.12, 1.55)
	var mat_legs: Material = Materials.character(str(cfg.get("legs_set", "linen")), legs_color, 0.0, 1.45)
	var mat_boots: Material = Materials.character("leather", boots_color, 0.0, 1.35)
	var mat_belt: Material = Materials.character("leather", cfg.get("belt_color", Color(0.32, 0.2, 0.11)), 0.0, 1.0)

	# ---- joint tree
	var hips: Node3D = _joint(root, "hips", Vector3(0, 0.94 * h, 0))
	var spine: Node3D = _joint(hips, "spine", Vector3(0, 0.06 * h, 0))
	var chest_j: Node3D = _joint(spine, "chest", Vector3(0, 0.24 * h, 0))
	var neck: Node3D = _joint(chest_j, "neck", Vector3(0, 0.26 * h, 0))
	var head: Node3D = _joint(neck, "head", Vector3(0, 0.1 * h, 0))

	var shoulder_x: float = 0.21 * shoulder
	var upper_len: float = 0.3 * limb
	var fore_len: float = 0.27 * limb
	var arm_down: float = 0.06 * h
	for side in [-1.0, 1.0]:
		var tag: String = "l" if side < 0.0 else "r"
		var sh: Node3D = _joint(chest_j, "shoulder_" + tag, Vector3(side * shoulder_x, arm_down, 0))
		var elbow: Node3D = _joint(sh, "elbow_" + tag, Vector3(0, -upper_len, 0))
		_joint(elbow, "hand_" + tag, Vector3(0, -fore_len, 0))

	var hip_x: float = 0.11 * hipw
	var thigh_len: float = 0.42 * h
	var shin_len: float = 0.42 * h
	for side in [-1.0, 1.0]:
		var tag2: String = "l" if side < 0.0 else "r"
		var leg: Node3D = _joint(hips, "leg_" + tag2, Vector3(side * hip_x, -0.02 * h, 0))
		var knee: Node3D = _joint(leg, "knee_" + tag2, Vector3(0, -thigh_len, 0))
		_joint(knee, "foot_" + tag2, Vector3(0, -shin_len, 0))

	# ---- meshes (skipped headless, joints remain)
	if not MeshKit.headless():
		_torso_meshes(hips, spine, chest_j, h, shoulder, hipw, chest, waist, mat_torso, mat_belt, cfg)
		_head_meshes(head, head_s, gender, skin, hair_col, cfg, mat_skin)
		_arm_meshes(chest_j, upper_len, fore_len, limb, shoulder, mat_sleeve, mat_skin, cfg)
		_leg_meshes(hips, thigh_len, shin_len, h, limb, mat_legs, mat_boots, cfg)
		_extras(root, hips, chest_j, head, h, shoulder, hipw, cfg)

	# remember the hip height for pose/animation code, then stand idle
	root.set_meta("hip_rest", hips.position.y)
	pose_idle(root)
	return root

static func _joint(parent: Node3D, jname: String, pos: Vector3) -> Node3D:
	var j: Node3D = Node3D.new()
	j.name = jname
	j.position = pos
	parent.add_child(j)
	return j

static func _flatten_sphere(radius: float, flat: float) -> ArrayMesh:
	## A sphere squashed on Z, used for muscle masses that must hug the body.
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 16
	var rings: int = 10
	var r: int = 0
	while r < rings:
		var t0: float = PI * float(r) / float(rings)
		var t1: float = PI * float(r + 1) / float(rings)
		var s: int = 0
		while s < segs:
			var p0: float = TAU * float(s) / float(segs)
			var p1: float = TAU * float(s + 1) / float(segs)
			var v00: Vector3 = Vector3(sin(t0) * cos(p0), cos(t0), sin(t0) * sin(p0) * flat) * radius
			var v10: Vector3 = Vector3(sin(t0) * cos(p1), cos(t0), sin(t0) * sin(p1) * flat) * radius
			var v01: Vector3 = Vector3(sin(t1) * cos(p0), cos(t1), sin(t1) * sin(p0) * flat) * radius
			var v11: Vector3 = Vector3(sin(t1) * cos(p1), cos(t1), sin(t1) * sin(p1) * flat) * radius
			st.add_vertex(v00)
			st.add_vertex(v01)
			st.add_vertex(v10)
			st.add_vertex(v10)
			st.add_vertex(v01)
			st.add_vertex(v11)
			s += 1
		r += 1
	st.generate_normals()
	return st.commit()

static func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3,
		rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func _lathe(profile_pts: Array, radius_scale: float, height_scale: float,
		segments: int = 16) -> ArrayMesh:
	var prof: Array = []
	for p in profile_pts:
		prof.append(Vector2(float(p[0]) * radius_scale, float(p[1]) * height_scale))
	return MeshKit.lathe(prof, segments)

static func _torso_meshes(hips: Node3D, spine: Node3D, chest_j: Node3D, h: float,
		shoulder: float, hipw: float, chest: float, waist: float, mat_torso: Material,
		mat_belt: Material, cfg: Dictionary) -> void:
	## The torso is built as an anatomically profiled stack: a hip block that
	## flares, a waist that tucks in, a ribcage that widens again and a shoulder
	## yoke with real trapezius mass. The old version was three narrow lathes
	## with visible gaps between them, which read as a flat plank from the front.
	var skin: Color = cfg.get("skin", Color(0.87, 0.72, 0.6))
	var mat_skin: Material = Materials.skin(skin)
	var is_female: bool = str(cfg.get("gender", "male")) == "female"

	# --- pelvis / hip block: widest at the hip bone, closing over the belt
	_part(hips, _lathe([
		[0.135, -0.19], [0.168, -0.11], [0.192, -0.02], [0.188, 0.07], [0.158, 0.15],
	], hipw * 1.16, h, 18), mat_torso, Vector3(0, 0, 0))
	# --- abdomen / waist: tucks in, so the silhouette has a waist at all
	var waist_r: float = (0.142 if is_female else 0.155) * waist * 1.12
	_part(spine, _lathe([
		[waist_r * 1.03, -0.09], [waist_r, 0.02], [waist_r * 1.02, 0.13],
		[waist_r * 1.14, 0.22],
	], 1.0, h, 18), mat_torso, Vector3(0, 0.02 * h, 0))
	# --- ribcage: widens from the waist to the armpits, then the shoulder yoke
	var chest_r: float = chest * 1.2
	_part(chest_j, _lathe([
		[0.155, -0.1], [0.182, -0.01], [0.208, 0.09], [0.216, 0.17],
		[0.2, 0.24], [0.155, 0.3], [0.095, 0.34],
	], chest_r, h, 20), mat_torso, Vector3(0, 0, 0))
	# --- pectoral / chest mass, so the front is not a flat board.
	# These were far too large and sat too high, so they read as two great white
	# balls on the upper chest — which is the single thing that made the status
	# avatar look wrong. (Found by colour-coding every shoulder part and
	# re-rendering: the balls came back yellow, i.e. these spheres, not the
	# pauldrons.) They are now low, flat and tucked INTO the ribcage so they
	# only break up the front plane instead of sticking out of it.
	for side in [-1.0, 1.0]:
		var pec: float = (0.072 if is_female else 0.082) * chest
		_part(chest_j, _flatten_sphere(pec, 0.5), mat_torso,
			Vector3(side * 0.082 * chest, 0.085 * h, 0.082 * chest))
		if is_female:
			_part(chest_j, _flatten_sphere(0.062 * chest, 0.62), mat_torso,
				Vector3(side * 0.072 * chest, 0.062 * h, 0.108 * chest))
	# --- trapezius / shoulder yoke: the wedge that joins neck to shoulder.
	# Without this the neck was a post stuck on top of a box.
	_part(chest_j, _lathe([
		[0.062, 0.29], [0.115, 0.325], [0.168, 0.3], [0.15, 0.265],
	], chest * 1.12, h, 18), mat_torso, Vector3(0, 0, 0))
	# --- shoulder caps (deltoid mass) closing the gap out to each arm
	for side2 in [-1.0, 1.0]:
		_part(chest_j, MeshKit.sphere_mesh(0.088 * shoulder, 14, 10), mat_torso,
			Vector3(side2 * 0.195 * shoulder, 0.235 * h, 0))
	# --- belt + buckle
	_part(hips, _lathe([[0.176, -0.055], [0.184, 0.02], [0.176, 0.075]], hipw * 1.1, h, 18),
		mat_belt, Vector3(0, 0.1 * h, 0))
	if not MeshKit.headless():
		_part(hips, MeshKit.box_mesh(Vector3(0.085, 0.085, 0.035)),
			Materials.character("metal", Color(0.8, 0.66, 0.3), 0.25, 1.3, 4.0),
			Vector3(0, 0.1 * h, 0.185 * hipw))
	# --- neck column (real skin now, not linen-tinted white)
	_part(chest_j, _lathe([[0.056, 0.26], [0.05, 0.34], [0.052, 0.4]], 1.0, h, 14),
		mat_skin, Vector3(0, 0, 0))

static func _head_meshes(head: Node3D, head_s: float, gender: String, skin: Color,
		hair_col: Color, cfg: Dictionary, mat_skin: Material) -> void:
	## A head that actually reads as a head. The old version was a small smooth
	## egg with 2-3 cm boxes for features, which at portrait distance was below a
	## pixel — so the face was blank. Everything here is sized to read at the
	## distance the status window and dialogue camera actually use.
	var jaw: float = float(cfg.get("jaw", BUILDS[gender]["jaw"]))
	var is_female: bool = gender == "female"
	var hw: float = 0.105 * head_s
	# cranium + brow + cheek + jaw as one shaped profile (18 segments: smooth)
	_part(head, _lathe([
		[0.042, -0.035], [0.078 * jaw, 0.0], [0.094, 0.045], [0.103, 0.105],
		[0.107, 0.16], [0.1, 0.215], [0.078, 0.262], [0.038, 0.285],
	], head_s, 1.0, 18), mat_skin, Vector3(0, 0, 0))
	# jaw / chin wedge (narrower on a female build, squarer on a male one)
	_part(head, _lathe([
		[0.05 * jaw, -0.05], [0.072 * jaw, -0.012], [0.086 * jaw, 0.04],
	], head_s, 1.0, 14), mat_skin, Vector3(0, -0.01 * head_s, 0.022 * head_s))
	# cheekbones — catch the light and give the face a front plane
	for side in [-1.0, 1.0]:
		_part(head, MeshKit.sphere_mesh(0.05 * head_s, 12, 8), mat_skin,
			Vector3(side * hw * 0.66, 0.078 * head_s, hw * 0.5))
	# ears
	for side2 in [-1.0, 1.0]:
		_part(head, MeshKit.sphere_mesh(0.03 * head_s, 10, 8), mat_skin,
			Vector3(side2 * hw * 1.03, 0.1 * head_s, -0.005 * head_s))
	# nose: a real wedge, not a speck
	_part(head, MeshKit.box_mesh(Vector3(0.03, 0.062, 0.042) * head_s), mat_skin,
		Vector3(0, 0.095 * head_s, hw * 0.98), Vector3(-12, 0, 0))
	_part(head, MeshKit.box_mesh(Vector3(0.042, 0.024, 0.03) * head_s), mat_skin,
		Vector3(0, 0.068 * head_s, hw * 0.94))
	# eyes: sclera + iris + pupil + brow, sized to read at portrait distance
	var eye_col: Color = cfg.get("eye_color", Color(0.96, 0.96, 0.93))
	var iris_col: Color = cfg.get("iris_color", Color(0.32, 0.44, 0.5))
	for side3 in [-1.0, 1.0]:
		var ex: float = side3 * hw * 0.4
		var ew: float = (0.03 if is_female else 0.028) * head_s
		_part(head, MeshKit.box_mesh(Vector3(ew * 2.0, ew * 1.35, 0.02 * head_s)),
			MeshKit._flat(eye_col), Vector3(ex, 0.135 * head_s, hw * 0.88))
		_part(head, MeshKit.box_mesh(Vector3(ew * 1.15, ew * 1.2, 0.02 * head_s)),
			MeshKit._flat(iris_col), Vector3(ex, 0.135 * head_s, hw * 0.96))
		_part(head, MeshKit.box_mesh(Vector3(ew * 0.55, ew * 0.6, 0.02 * head_s)),
			MeshKit._flat(Color(0.06, 0.05, 0.05)), Vector3(ex, 0.135 * head_s, hw * 1.01))
		# brow: thicker and lower on a male build
		_part(head, MeshKit.box_mesh(Vector3(ew * 2.5, (0.016 if is_female else 0.024) * head_s, 0.022 * head_s)),
			MeshKit._flat(hair_col.darkened(0.25)), Vector3(ex, (0.176 if is_female else 0.172) * head_s, hw * 0.86))
	# mouth + lower lip + a hint of shadow under it
	var lip: Color = skin.lerp(Color(0.72, 0.42, 0.4), 0.45)
	_part(head, MeshKit.box_mesh(Vector3(0.062 * head_s, 0.014 * head_s, 0.02 * head_s)),
		MeshKit._flat(skin.darkened(0.45)), Vector3(0, 0.028 * head_s, hw * 0.84))
	_part(head, MeshKit.box_mesh(Vector3(0.05 * head_s, 0.018 * head_s, 0.022 * head_s)),
		MeshKit._flat(lip), Vector3(0, 0.008 * head_s, hw * 0.83))
	# hair — a shaped cap with a hairline, not a helmet
	var style: String = str(cfg.get("hair_style", "short"))
	var mat_hair: Material = Materials.character("linen", hair_col, 0.0, 1.25, 2.0)
	if style != "bald":
		_part(head, _lathe([
			[0.113, 0.135], [0.118, 0.2], [0.108, 0.255], [0.086, 0.295], [0.04, 0.315],
		], head_s, 1.0, 18), mat_hair, Vector3(0, 0.01 * head_s, -0.008))
		# fringe over the forehead
		_part(head, _lathe([[0.1, 0.2], [0.108, 0.235], [0.09, 0.262]], head_s, 1.0, 16),
			mat_hair, Vector3(0, 0.01 * head_s, 0.022 * head_s))
	match style:
		"long":
			_part(head, _lathe([[0.1, -0.3], [0.118, -0.06], [0.122, 0.1]], head_s, 1.0, 16),
				mat_hair, Vector3(0, 0.08 * head_s, -0.05))
			for side4 in [-1.0, 1.0]:
				_part(head, _lathe([[0.032, -0.34], [0.05, -0.14], [0.055, 0.06]], head_s, 1.0, 12),
					mat_hair, Vector3(side4 * hw * 0.92, 0.08 * head_s, -0.02 * head_s))
		"ponytail":
			_part(head, _lathe([[0.02, -0.32], [0.045, -0.19], [0.052, -0.02], [0.032, 0.06]],
				head_s, 1.0, 12), mat_hair, Vector3(0, 0.14 * head_s, -0.125),
				Vector3(-18, 0, 0))
		"bun":
			_part(head, MeshKit.sphere_mesh(0.068 * head_s, 14, 10), mat_hair,
				Vector3(0, 0.245 * head_s, -0.095))
		"braid":
			_part(head, _lathe([[0.022, -0.28], [0.036, -0.11], [0.042, 0.04]], head_s, 1.0, 10),
				mat_hair, Vector3(0.02, 0.1 * head_s, -0.12), Vector3(-10, 0, 0))
	# beard / stubble for male elders and brutes
	if bool(cfg.get("beard", false)):
		_part(head, _lathe([[0.062, -0.1], [0.088, -0.03], [0.094, 0.04]], head_s, 1.0, 14),
			mat_hair, Vector3(0, 0.0, 0.032))
	# war paint / face marks
	if cfg.get("face_paint", null) != null:
		_part(head, MeshKit.box_mesh(Vector3(0.1, 0.022, 0.014) * head_s),
			MeshKit._flat(cfg["face_paint"]), Vector3(0, 0.186 * head_s, hw * 0.9))

static func _arm_meshes(chest_j: Node3D, upper_len: float, fore_len: float, limb: float,
		shoulder: float, mat_sleeve: Material, mat_skin: Material, cfg: Dictionary) -> void:
	## Limbs with real anatomy: a deltoid cap over the shoulder, a bicep that
	## swells and tapers into the elbow, a forearm that tapers to the wrist, and
	## a hand with a thumb block. The old limbs were plain tapered tubes with a
	## visible break at each joint — they read as sticks.
	var bare: bool = bool(cfg.get("bare", false))
	for side in [-1.0, 1.0]:
		var tag: String = "l" if side < 0.0 else "r"
		var sh: Node3D = chest_j.get_node("shoulder_" + tag)
		var elbow: Node3D = sh.get_node("elbow_" + tag)
		var hand: Node3D = elbow.get_node("hand_" + tag)
		var r: float = 0.072 * limb
		# deltoid cap: closes the shoulder joint so the arm does not float
		_part(sh, MeshKit.sphere_mesh(0.068 * limb * shoulder, 14, 10),
			mat_skin if bare else mat_sleeve, Vector3(side * 0.008, -0.028, 0))
		# upper arm: bicep swell, then taper into the elbow
		_part(sh, _lathe([
			[r * 0.86, 0.03], [r * 1.06, -upper_len * 0.28], [r * 0.96, -upper_len * 0.6],
			[r * 0.74, -upper_len],
		], 1.0, 1.0, 14), mat_sleeve, Vector3.ZERO)
		# elbow joint mass
		_part(elbow, MeshKit.sphere_mesh(r * 0.78, 12, 8),
			mat_skin if bare else mat_sleeve, Vector3.ZERO)
		# forearm: fuller near the elbow, slim at the wrist
		_part(elbow, _lathe([
			[r * 0.82, 0.0], [r * 0.86, -fore_len * 0.26], [r * 0.66, -fore_len * 0.72],
			[r * 0.54, -fore_len],
		], 1.0, 1.0, 14), mat_skin if bare else mat_sleeve, Vector3.ZERO)
		# hand: palm + thumb block, so hands are not white stubs
		_part(hand, MeshKit.box_mesh(Vector3(0.072, 0.095, 0.05) * limb), mat_skin,
			Vector3(0, -0.048 * limb, 0.006))
		_part(hand, MeshKit.box_mesh(Vector3(0.028, 0.05, 0.028) * limb), mat_skin,
			Vector3(side * 0.04 * limb, -0.03 * limb, 0.022))
		if cfg.get("bracers", null) != null:
			_part(elbow, _lathe([[r * 0.9, -fore_len * 0.2], [r * 0.94, -fore_len * 0.45],
				[r * 0.74, -fore_len * 0.84]], 1.0, 1.0, 14),
				Materials.character("leather", cfg["bracers"], 0.0, 1.4), Vector3.ZERO)
		# Pauldrons. These used to be a bare SphereMesh per shoulder, which read
		# as two grey balls stuck on the body. Now they are a shaped, flattened
		# cap that hugs the deltoid, with a raised rim.
		if cfg.get("pauldrons", null) != null:
			# Pauldrons must read as ARMOUR, not as balls. They used to be a bare
			# SphereMesh, and even as a lathe the round profile still rendered as
			# two big white spheres. Now: a low, wide, flattened shell that sits
			# on top of the shoulder, with a distinct raised rim at its lower edge
			# and a darker, less mirror-bright metal so it does not blow out white.
			var pd_col: Color = (cfg["pauldrons"] as Color).darkened(0.34)
			var mat_pd: Material = Materials.character("metal", pd_col, 0.18, 1.7, 4.0)
			var pd: float = limb * shoulder
			_part(sh, _lathe([
				[0.052, 0.052], [0.104, 0.044], [0.136, 0.022], [0.142, -0.004],
				[0.118, -0.022],
			], pd, 0.62, 18), mat_pd, Vector3(side * 0.03, 0.045, 0),
				Vector3(0, 0, side * -24.0))
			# raised rim along the lower edge — this is what makes it read as a
			# plate of armour rather than a sphere
			_part(sh, _lathe([[0.142, -0.006], [0.152, -0.018], [0.139, -0.032]],
				pd, 0.62, 18), mat_pd, Vector3(side * 0.03, 0.045, 0),
				Vector3(0, 0, side * -24.0))

static func _leg_meshes(hips: Node3D, thigh_len: float, shin_len: float, h: float, limb: float,
		mat_legs: Material, mat_boots: Material, cfg: Dictionary) -> void:
	## Legs with thigh mass, a knee, a calf swell and a shaped boot. The old
	## legs were two straight tapered tubes per side with a box on the end.
	for side in [-1.0, 1.0]:
		var tag: String = "l" if side < 0.0 else "r"
		var leg: Node3D = hips.get_node("leg_" + tag)
		var knee: Node3D = leg.get_node("knee_" + tag)
		var foot: Node3D = knee.get_node("foot_" + tag)
		var r: float = 0.096 * limb
		# thigh: fullest at the hip, tapering to the knee
		_part(leg, _lathe([
			[r * 1.12, 0.04], [r * 1.1, -thigh_len * 0.22], [r * 0.94, -thigh_len * 0.62],
			[r * 0.74, -thigh_len],
		], 1.0, 1.0, 14), mat_legs, Vector3.ZERO)
		# knee
		_part(knee, MeshKit.sphere_mesh(r * 0.76, 12, 8), mat_legs, Vector3.ZERO)
		# shin / calf: calf swell at the back, tapering to the ankle
		_part(knee, _lathe([
			[r * 0.74, 0.0], [r * 0.9, -shin_len * 0.24], [r * 0.72, -shin_len * 0.6],
			[r * 0.58, -shin_len * 0.72],
		], 1.0, 1.0, 14), mat_legs, Vector3.ZERO)
		# boot shaft + toe
		_part(knee, _lathe([
			[r * 0.66, -shin_len * 0.42], [r * 0.72, -shin_len * 0.68], [r * 0.78, -shin_len],
		], 1.0, 1.0, 14), mat_boots, Vector3.ZERO)
		_part(foot, MeshKit.box_mesh(Vector3(0.105, 0.075, 0.235) * limb), mat_boots,
			Vector3(0, -0.032 * limb, 0.05 * limb))
		_part(foot, MeshKit.box_mesh(Vector3(0.1, 0.05, 0.1) * limb), mat_boots,
			Vector3(0, -0.052 * limb, 0.115 * limb))

static func _extras(root: Node3D, hips: Node3D, chest_j: Node3D, head: Node3D, h: float,
		shoulder: float, hipw: float, cfg: Dictionary) -> void:
	## Clothing was sized against the old narrow torso; the body underneath is
	## broader now, so every garment is cut to clear it instead of clipping in.
	# robe / tunic skirt over the hips (mages, elders, priestesses)
	if cfg.get("robe_color", null) != null:
		var mat_robe: Material = Materials.character("linen", cfg["robe_color"], 0.0, 1.1)
		_part(hips, _lathe([[0.265, -0.58], [0.235, -0.26], [0.205, 0.03]], hipw * 1.2, h, 18),
			mat_robe, Vector3.ZERO)
	# apron (smith, innkeeper)
	if cfg.get("apron", null) != null:
		_part(hips, MeshKit.box_mesh(Vector3(0.37, 0.56, 0.055)),
			Materials.character("leather", cfg["apron"], 0.0, 1.0),
			Vector3(0, -0.2 * h, 0.2 * hipw))
	# Tabard (guards, knights). This used to be a single flat box covering the
	# ENTIRE chest, which is what made the status-window avatar look like it was
	# wearing a blue plank. A real tabard is a narrow panel hanging from the
	# chest to mid-thigh and tapering, so it is built as a shaped lathe strip
	# front and back instead.
	if cfg.get("tabard", null) != null:
		var mat_tab: Material = Materials.character("linen", cfg["tabard"], 0.0, 1.1)
		var tw: float = 0.135 * shoulder
		for zs in [1.0, -1.0]:
			_part(chest_j, _lathe([
				[tw * 0.86, -0.42], [tw, -0.24], [tw * 1.05, -0.04], [tw * 0.96, 0.14],
			], 1.0, h, 14), mat_tab, Vector3(0, -0.06 * h, zs * 0.205 * shoulder))
		# a belt-line band so it reads as cloth hanging from the waist, not a box
		_part(hips, _lathe([[0.185, -0.045], [0.192, 0.02], [0.185, 0.075]],
			hipw * 1.08, h, 16), mat_tab, Vector3(0, 0.11 * h, 0))
	# cape hanging from the shoulders
	if cfg.get("cape", null) != null:
		var mat_cape: Material = Materials.character("linen", cfg["cape"], 0.0, 1.15)
		_part(chest_j, MeshKit.box_mesh(Vector3(0.54, 0.8, 0.055) * Vector3(shoulder, 1, 1)),
			mat_cape, Vector3(0, -0.34 * h, -0.225 * shoulder), Vector3(6, 0, 0))
	# hood over the head (assassin, mages) — cut to clear the fuller skull
	if cfg.get("hood", null) != null:
		_part(head, _lathe([[0.145, 0.02], [0.152, 0.16], [0.118, 0.29], [0.05, 0.345]],
			1.1, 1.0, 16), Materials.character("linen", cfg["hood"], 0.0, 1.2),
			Vector3(0, -0.01, -0.015))
		_part(head, MeshKit.box_mesh(Vector3(0.18, 0.21, 0.065)),
			Materials.character("linen", cfg["hood"], 0.0, 1.2), Vector3(0, 0.065, 0.105))

# ------------------------------------------------------------------ posing
static func _j(model: Node3D, jname: String) -> Node3D:
	return model.find_child(jname, true, false) as Node3D

static func pose_apose(model: Node3D) -> void:
	## The status-window stance: upright, arms spread OUTWARD ~52 deg, palms open.
	## IMPORTANT direction: the left shoulder sits at negative X and the right at
	## positive X, and each elbow hangs straight down (-Y) from its shoulder. A
	## Z-rotation of +θ swings a downward limb toward +X (right), -θ toward -X
	## (left). So to spread the arms AWAY from the body (an A-pose):
	##   left  (side -1) -> rotation.z NEGATIVE (elbow out to the left)
	##   right (side +1) -> rotation.z POSITIVE (elbow out to the right)
	## i.e. side * +deg. A previous version used side * -deg, which folded BOTH
	## arms INWARD across the body — the inverse of an A-pose.
	## The elbow must bend the SAME direction as the shoulder (side * +deg too),
	## NOT the opposite. The hand's world angle = shoulder_angle + elbow_angle
	## (nested Z-rotations add). With elbow = side * -deg the forearm bent BACK
	## toward the body, so the hands (the widest point of an A) swung INWARD —
	## "hands facing inward". With side * +deg the hand continues past the elbow
	## (e.g. left -52 + -12 = -64 deg, hand wider than elbow) = a true A-pose.
	if model == null:
		return
	for side in [-1.0, 1.0]:
		var tag: String = "l" if side < 0.0 else "r"
		var sh: Node3D = _j(model, "shoulder_" + tag)
		var el: Node3D = _j(model, "elbow_" + tag)
		if sh != null:
			sh.rotation = Vector3(0, 0, side * deg_to_rad(52.0))
		if el != null:
			el.rotation = Vector3(0, 0, side * deg_to_rad(12.0))
	for tag2 in ["l", "r"]:
		var lg: Node3D = _j(model, "leg_" + tag2)
		if lg != null:
			lg.rotation = Vector3.ZERO
		var kn: Node3D = _j(model, "knee_" + tag2)
		if kn != null:
			kn.rotation = Vector3.ZERO
	var spine: Node3D = _j(model, "spine")
	if spine != null:
		spine.rotation = Vector3.ZERO
	var chest_j: Node3D = _j(model, "chest")
	if chest_j != null:
		chest_j.rotation = Vector3.ZERO
	var hips: Node3D = _j(model, "hips")
	if hips != null:
		hips.rotation = Vector3.ZERO
		hips.position.y = _hip_rest(model)
	var head: Node3D = _j(model, "head")
	if head != null:
		head.rotation = Vector3.ZERO

static func pose_idle(model: Node3D) -> void:
	if model == null:
		return
	for side in [-1.0, 1.0]:
		var tag: String = "l" if side < 0.0 else "r"
		var sh: Node3D = _j(model, "shoulder_" + tag)
		var el: Node3D = _j(model, "elbow_" + tag)
		if sh != null:
			sh.rotation = Vector3(0.06, 0, side * deg_to_rad(6.0))
		if el != null:
			el.rotation = Vector3(-0.15, 0, 0)
	var hips: Node3D = _j(model, "hips")
	if hips != null:
		hips.rotation = Vector3.ZERO
		hips.position.y = _hip_rest(model)

static func _hip_rest(model: Node3D) -> float:
	if model.has_meta("hip_rest"):
		return float(model.get_meta("hip_rest"))
	var hips: Node3D = _j(model, "hips")
	if hips == null:
		return 0.94
	model.set_meta("hip_rest", hips.position.y)
	return hips.position.y

static func apply_gait(model: Node3D, phase: float, amount: float, arm_swing: float = 1.0) -> void:
	## Walk cycle: hips bob, legs swing opposite, arms counter-swing.
	if model == null:
		return
	var s: float = sin(phase) * amount
	var leg_l: Node3D = _j(model, "leg_l")
	var leg_r: Node3D = _j(model, "leg_r")
	var knee_l: Node3D = _j(model, "knee_l")
	var knee_r: Node3D = _j(model, "knee_r")
	var sh_l: Node3D = _j(model, "shoulder_l")
	var sh_r: Node3D = _j(model, "shoulder_r")
	var el_l: Node3D = _j(model, "elbow_l")
	var el_r: Node3D = _j(model, "elbow_r")
	var hips: Node3D = _j(model, "hips")
	var spine: Node3D = _j(model, "spine")
	var chest_j: Node3D = _j(model, "chest")
	if leg_l != null:
		leg_l.rotation.x = s * 0.75
	if leg_r != null:
		leg_r.rotation.x = -s * 0.75
	if knee_l != null:
		knee_l.rotation.x = maxf(-sin(phase + 0.6), 0.0) * amount * 0.9
	if knee_r != null:
		knee_r.rotation.x = maxf(sin(phase + 0.6), 0.0) * amount * 0.9
	if sh_l != null:
		sh_l.rotation = Vector3(-s * 0.55 * arm_swing + 0.06, 0, deg_to_rad(6.0))
	if sh_r != null:
		sh_r.rotation = Vector3(s * 0.55 * arm_swing + 0.06, 0, deg_to_rad(-6.0))
	if el_l != null:
		el_l.rotation.x = -0.25 - absf(s) * 0.2
	if el_r != null:
		el_r.rotation.x = -0.25 - absf(s) * 0.2
	if hips != null:
		hips.position.y = _hip_rest(model) + absf(cos(phase)) * 0.035 * amount
	if spine != null:
		spine.rotation.y = s * 0.08
	if chest_j != null:
		chest_j.rotation.y = -s * 0.1

static func apply_attack(model: Node3D, t: float, kind: String = "slash") -> void:
	## t 0..1 through the swing. slash / stab / smash / cast / punch / bow.
	if model == null:
		return
	var wind: float = clampf(t * 2.2, 0.0, 1.0)
	var strike: float = clampf((t - 0.35) * 3.2, 0.0, 1.0)
	var recover: float = clampf((t - 0.72) * 3.6, 0.0, 1.0)
	var sh_r: Node3D = _j(model, "shoulder_r")
	var el_r: Node3D = _j(model, "elbow_r")
	var chest_j: Node3D = _j(model, "chest")
	var spine: Node3D = _j(model, "spine")
	var sh_l: Node3D = _j(model, "shoulder_l")
	match kind:
		"slash":
			if sh_r != null:
				sh_r.rotation = Vector3(-0.4 - wind * 1.9 + strike * 2.6 - recover * 0.7,
					-wind * 0.5 + strike * 1.0, deg_to_rad(-6.0) - wind * 0.5 + strike * 0.7 - recover * 0.2)
			if el_r != null:
				el_r.rotation.x = -0.6 - wind * 0.9 + strike * 0.9
			if chest_j != null:
				chest_j.rotation.y = -wind * 0.5 + strike * 1.0 - recover * 0.5
		"smash":
			if sh_r != null:
				sh_r.rotation = Vector3(-wind * 2.6 + strike * 3.4 - recover * 0.8, 0, deg_to_rad(-8.0))
			if sh_l != null:
				sh_l.rotation = Vector3(-wind * 2.4 + strike * 3.2 - recover * 0.8, 0, deg_to_rad(8.0))
			if spine != null:
				spine.rotation.x = -wind * 0.25 + strike * 0.55 - recover * 0.3
		"stab":
			if sh_r != null:
				sh_r.rotation = Vector3(-0.3 - wind * 0.4 - strike * 1.3 + recover * 0.5, 0, deg_to_rad(-4.0))
			if el_r != null:
				el_r.rotation.x = -1.2 + strike * 1.1
			if chest_j != null:
				chest_j.rotation.y = -wind * 0.35 + strike * 0.6 - recover * 0.25
		"punch":
			if sh_r != null:
				sh_r.rotation = Vector3(-0.7 - strike * 0.9 + wind * 0.1, 0, deg_to_rad(-10.0))
			if el_r != null:
				el_r.rotation.x = -1.6 + strike * 1.45
			if chest_j != null:
				chest_j.rotation.y = -wind * 0.3 + strike * 0.5 - recover * 0.2
			if sh_l != null:
				sh_l.rotation = Vector3(-0.7, 0, deg_to_rad(10.0))
		"cast":
			if sh_r != null:
				sh_r.rotation = Vector3(-1.1 - wind * 0.5 + strike * 0.35, 0, deg_to_rad(-14.0))
			if el_r != null:
				el_r.rotation.x = -0.9 + strike * 0.6
			if sh_l != null:
				sh_l.rotation = Vector3(-0.9, 0, deg_to_rad(14.0))
			if chest_j != null:
				chest_j.rotation.x = -wind * 0.2 + strike * 0.25 - recover * 0.05
		"bow":
			if sh_l != null:
				sh_l.rotation = Vector3(-1.5, 0, deg_to_rad(4.0))
			if sh_r != null:
				sh_r.rotation = Vector3(-1.3 + strike * 0.15, 0, deg_to_rad(-30.0))
			if el_r != null:
				el_r.rotation.x = -1.9 + wind * 0.15 + strike * 0.25
			if chest_j != null:
				chest_j.rotation.y = -0.5

static func apply_block(model: Node3D, active: bool) -> void:
	var sh_l: Node3D = _j(model, "shoulder_l")
	var sh_r: Node3D = _j(model, "shoulder_r")
	var el_l: Node3D = _j(model, "elbow_l")
	var el_r: Node3D = _j(model, "elbow_r")
	if sh_l == null:
		return
	if active:
		sh_l.rotation = Vector3(-1.1, 0, deg_to_rad(18.0))
		if el_l != null:
			el_l.rotation.x = -1.4
		if sh_r != null:
			sh_r.rotation = Vector3(-0.9, 0, deg_to_rad(-14.0))
		if el_r != null:
			el_r.rotation.x = -1.5
	else:
		pose_idle(model)

static func apply_stagger(model: Node3D, t: float) -> void:
	## Flinch backwards. t 0..1.
	if model == null:
		return
	var back: float = sin(clampf(t, 0.0, 1.0) * PI)
	var spine: Node3D = _j(model, "spine")
	var chest_j: Node3D = _j(model, "chest")
	var head: Node3D = _j(model, "head")
	if spine != null:
		spine.rotation.x = -back * 0.5
	if chest_j != null:
		chest_j.rotation.x = -back * 0.3
	if head != null:
		head.rotation.x = -back * 0.5

static func apply_death(model: Node3D) -> void:
	## Crumple: knees fold, torso topples.
	if model == null:
		return
	for tag in ["l", "r"]:
		var knee: Node3D = _j(model, "knee_" + tag)
		var sh: Node3D = _j(model, "shoulder_" + tag)
		if knee != null:
			knee.rotation.x = 1.4
		if sh != null:
			sh.rotation = Vector3(0.4, 0, deg_to_rad(20.0 if tag == "l" else -20.0))
	var spine: Node3D = _j(model, "spine")
	var hips: Node3D = _j(model, "hips")
	if spine != null:
		spine.rotation.x = 0.9
	if hips != null:
		hips.position.y = _hip_rest(model) - 0.45

# ---------------------------------------------------------------- quadrupeds
static func wolf(cfg: Dictionary) -> Node3D:
	## Grey wolf: long body, snout, ears, tail, four legs. cfg: fur, size, alpha (dark dire)
	var fur: Color = cfg.get("fur", Color(0.44, 0.42, 0.4))
	var fur_dark: Color = fur.darkened(0.25)
	var s: float = float(cfg.get("size", 1.0))
	var root: Node3D = Node3D.new()
	root.name = "Wolf"
	var body_j: Node3D = _joint(root, "body", Vector3(0, 0.62 * s, 0))
	var neck_j: Node3D = _joint(body_j, "neck", Vector3(0, 0.12 * s, 0.5 * s))
	var head_j: Node3D = _joint(neck_j, "head", Vector3(0, 0.08 * s, 0.22 * s))
	var tail_j: Node3D = _joint(body_j, "tail", Vector3(0, 0.16 * s, -0.62 * s))
	var leg_defs: Array = [
		["leg_fl", Vector3(-0.16 * s, -0.05 * s, 0.4 * s)],
		["leg_fr", Vector3(0.16 * s, -0.05 * s, 0.4 * s)],
		["leg_bl", Vector3(-0.15 * s, -0.02 * s, -0.44 * s)],
		["leg_br", Vector3(0.15 * s, -0.02 * s, -0.44 * s)],
	]
	for ld in leg_defs:
		var leg: Node3D = _joint(body_j, ld[0], ld[1])
		_joint(leg, str(ld[0]).replace("leg", "knee"), Vector3(0, -0.28 * s, 0))
	if not MeshKit.headless():
		var mat_fur: Material = Materials.character("linen", fur, 0.0, 1.3, 2.5)
		var mat_dark: Material = Materials.character("linen", fur_dark, 0.0, 1.35, 2.5)
		_part(body_j, MeshKit.sphere_mesh(0.3 * s, 10, 7), mat_fur,
			Vector3(0, 0, 0), Vector3.ZERO).scale = Vector3(0.95, 0.9, 2.1)
		_part(body_j, MeshKit.sphere_mesh(0.26 * s, 10, 7), mat_fur,
			Vector3(0, 0.02 * s, 0.32 * s)).scale = Vector3(1.0, 1.0, 1.2)  # chest
		_part(neck_j, MeshKit.cyl_mesh(0.14 * s, 0.19 * s, 0.34 * s, 8), mat_fur,
			Vector3(0, 0.04 * s, 0.1 * s), Vector3(72, 0, 0))
		_part(head_j, MeshKit.sphere_mesh(0.17 * s, 10, 6), mat_fur, Vector3(0, 0, 0.05 * s))
		_part(head_j, MeshKit.box_mesh(Vector3(0.14, 0.12, 0.26) * s), mat_fur,
			Vector3(0, -0.02 * s, 0.22 * s))  # snout
		_part(head_j, MeshKit.box_mesh(Vector3(0.05, 0.045, 0.05) * s), MeshKit._flat(Color(0.08, 0.07, 0.06)),
			Vector3(0, 0.0, 0.35 * s))  # nose
		for side in [-1.0, 1.0]:
			_part(head_j, MeshKit.cone_mesh(0.06 * s, 0.14 * s, 5), mat_dark,
				Vector3(side * 0.09 * s, 0.15 * s, -0.02 * s), Vector3(0, 0, side * -14.0))  # ears
			_part(head_j, MeshKit.box_mesh(Vector3(0.035, 0.035, 0.02) * s),
				Materials.glow(Color(1.0, 0.75, 0.3), 1.2) if bool(cfg.get("alpha", false)) else MeshKit._flat(Color(0.9, 0.75, 0.3)),
				Vector3(side * 0.07 * s, 0.06 * s, 0.14 * s))
		_part(tail_j, MeshKit.cyl_mesh(0.03 * s, 0.09 * s, 0.5 * s, 6), mat_dark,
			Vector3(0, -0.14 * s, -0.2 * s), Vector3(-120, 0, 0))
		for ld2 in leg_defs:
			var leg2: Node3D = body_j.get_node(ld2[0])
			var knee2: Node3D = leg2.get_node(str(ld2[0]).replace("leg", "knee"))
			_part(leg2, MeshKit.cyl_mesh(0.07 * s, 0.09 * s, 0.3 * s, 6), mat_fur, Vector3(0, -0.14 * s, 0))
			_part(knee2, MeshKit.cyl_mesh(0.05 * s, 0.06 * s, 0.26 * s, 6), mat_dark, Vector3(0, -0.12 * s, 0))
			_part(knee2, MeshKit.box_mesh(Vector3(0.1, 0.06, 0.14) * s), mat_dark, Vector3(0, -0.26 * s, 0.03 * s))
	return root

static func wolf_gait(model: Node3D, phase: float, amount: float) -> void:
	if model == null:
		return
	var s: float = sin(phase) * amount
	var leg_fl: Node3D = _j(model, "leg_fl")
	var leg_fr: Node3D = _j(model, "leg_fr")
	var leg_bl: Node3D = _j(model, "leg_bl")
	var leg_br: Node3D = _j(model, "leg_br")
	var body_j: Node3D = _j(model, "body")
	var tail_j: Node3D = _j(model, "tail")
	var neck_j: Node3D = _j(model, "neck")
	if leg_fl != null:
		leg_fl.rotation.x = s * 0.7
	if leg_fr != null:
		leg_fr.rotation.x = -s * 0.7
	if leg_bl != null:
		leg_bl.rotation.x = -s * 0.75
	if leg_br != null:
		leg_br.rotation.x = s * 0.75
	if body_j != null:
		body_j.position.y = float(model.get_meta("body_rest", body_j.position.y)) + absf(cos(phase * 2.0)) * 0.04 * amount
		if not model.has_meta("body_rest"):
			model.set_meta("body_rest", body_j.position.y)
	if tail_j != null:
		tail_j.rotation.x = sin(phase * 0.5) * 0.2
		tail_j.rotation.y = sin(phase) * 0.25
	if neck_j != null:
		neck_j.rotation.x = sin(phase * 2.0 + 0.5) * 0.06 * amount

static func wolf_lunge(model: Node3D, t: float) -> void:
	if model == null:
		return
	var body_j: Node3D = _j(model, "body")
	var neck_j: Node3D = _j(model, "neck")
	var crouch: float = sin(clampf(t, 0.0, 1.0) * PI)
	if body_j != null:
		body_j.rotation.x = -crouch * 0.35
	if neck_j != null:
		neck_j.rotation.x = crouch * 0.5

static func spider(cfg: Dictionary) -> Node3D:
	## Forest crawler: bulb abdomen, cephalothorax, eight angled legs.
	var chitin: Color = cfg.get("chitin", Color(0.25, 0.2, 0.28))
	var s: float = float(cfg.get("size", 1.0))
	var root: Node3D = Node3D.new()
	root.name = "Spider"
	var body_j: Node3D = _joint(root, "body", Vector3(0, 0.42 * s, 0))
	if not MeshKit.headless():
		var mat_c: Material = Materials.character("leather", chitin, 0.1, 0.8)
		_part(body_j, MeshKit.sphere_mesh(0.28 * s, 8, 6), mat_c, Vector3(0, 0.05 * s, -0.25 * s)).scale = Vector3(1.0, 0.9, 1.35)
		_part(body_j, MeshKit.sphere_mesh(0.18 * s, 8, 6), mat_c, Vector3(0, 0.02 * s, 0.22 * s))
		for side in [-1.0, 1.0]:
			for i in 4:
				_part(body_j, MeshKit.box_mesh(Vector3(0.5, 0.04, 0.05) * s), mat_c,
					Vector3(side * 0.4 * s, -0.05 * s, 0.3 * s - float(i) * 0.18 * s),
					Vector3(0, side * (18.0 - float(i) * 10.0), side * -28.0))
			_part(body_j, MeshKit.sphere_mesh(0.04 * s, 8, 5), Materials.glow(Color(0.9, 0.2, 0.2), 1.6),
				Vector3(side * 0.08 * s, 0.1 * s, 0.36 * s))   # eye
	return root

# --------------------------------------------------------------- weapon forge
static func weapon(kind: String, tier: int = 1, tint: Color = Color(0.78, 0.78, 0.84)) -> Node3D:
	## Returns a Node3D whose origin is the GRIP; +Y is the blade direction.
	var root: Node3D = Node3D.new()
	root.name = "Weapon_" + kind
	if MeshKit.headless():
		return root
	var mat_blade: Material = Materials.character("metal", tint, 0.85, 0.45, 3.0)
	var mat_wood: Material = Materials.character("wood", Color(0.4, 0.28, 0.16), 0.0, 1.1, 2.0) if false else Materials.pbr("wood", Color(0.9, 0.85, 0.8), 1.0)
	var mat_grip: Material = Materials.character("leather", Color(0.3, 0.21, 0.13), 0.0, 1.0, 3.0)
	var mat_gold: Material = Materials.character("metal", Color(0.85, 0.68, 0.32), 0.9, 0.5, 3.0)
	var glow_col: Color = Color(0.5, 0.7, 1.0) if tier >= 3 else Color(0.7, 0.85, 1.0)
	match kind:
		"sword":
			_part_blade(root, mat_blade, mat_gold, mat_grip, 0.82, 0.05, tier)
		"greatsword":
			_part_blade(root, mat_blade, mat_gold, mat_grip, 1.15, 0.07, tier, true)
		"daggers":
			_part_blade(root, mat_blade, mat_gold, mat_grip, 0.42, 0.035, tier)
		"mace":
			_part(root, MeshKit.cyl_mesh(0.028, 0.032, 0.62, 7), mat_wood, Vector3(0, 0.12, 0))
			_part(root, MeshKit.sphere_mesh(0.11, 8, 6), mat_blade, Vector3(0, 0.5, 0))
			for i in 4:
				var ang: float = float(i) * TAU / 4.0
				_part(root, MeshKit.cone_mesh(0.035, 0.12, 5), mat_blade,
					Vector3(cos(ang) * 0.12, 0.5, sin(ang) * 0.12), Vector3(90.0 * sin(ang), 0, -90.0 * cos(ang)))
			_part(root, MeshKit.cyl_mesh(0.034, 0.03, 0.2, 7), mat_grip, Vector3(0, -0.22, 0))
		"bow":
			var arc: int = 5
			for i in arc:
				var t: float = float(i) / float(arc - 1)
				var ang: float = lerpf(-0.9, 0.9, t)
				_part(root, MeshKit.box_mesh(Vector3(0.035, 0.2, 0.05)), mat_wood,
					Vector3(sin(ang) * 0.26, cos(ang) * 0.34 - 0.2, 0), Vector3(0, 0, -rad_to_deg(ang)))
			_part(root, MeshKit.box_mesh(Vector3(0.012, 0.62, 0.012)), MeshKit._flat(Color(0.85, 0.8, 0.7)),
				Vector3(-0.26, 0, 0))  # string
			_part(root, MeshKit.cyl_mesh(0.032, 0.032, 0.14, 6), mat_grip, Vector3(0, -0.2, 0))
		"staff", "holy_staff":
			_part(root, MeshKit.cyl_mesh(0.026, 0.034, 1.5, 7), mat_wood, Vector3(0, 0.35, 0))
			_part(root, MeshKit.cyl_mesh(0.04, 0.04, 0.26, 7), mat_grip, Vector3(0, -0.24, 0))
			_part(root, MeshKit.cone_mesh(0.05, 0.12, 6), mat_gold, Vector3(0, 1.14, 0))
			var gem_col: Color = glow_col if kind == "staff" else Color(1.0, 0.9, 0.5)
			_part(root, MeshKit.sphere_mesh(0.075, 10, 7), Materials.glow(gem_col, 1.8),
				Vector3(0, 1.26, 0))   # floating gem
			_part(root, MeshKit.cyl_mesh(0.05, 0.05, 0.06, 6), mat_gold, Vector3(0, 1.16, 0))
		"shield":
			_part(root, MeshKit.cyl_mesh(0.34, 0.3, 0.07, 12), mat_wood, Vector3(0, 0, 0),
				Vector3(90, 0, 0))
			_part(root, MeshKit.cyl_mesh(0.36, 0.36, 0.03, 12), mat_blade, Vector3(0, 0, 0.015),
				Vector3(90, 0, 0))
			_part(root, MeshKit.sphere_mesh(0.09, 8, 5), mat_blade, Vector3(0, 0, 0.05))
			_part(root, MeshKit.box_mesh(Vector3(0.5, 0.1, 0.02)), mat_gold, Vector3(0, 0, 0.05))
		"axe":
			_part(root, MeshKit.cyl_mesh(0.028, 0.032, 0.8, 7), mat_wood, Vector3(0, 0.1, 0))
			_part(root, MeshKit.box_mesh(Vector3(0.3, 0.22, 0.045)), mat_blade, Vector3(0.1, 0.42, 0))
			_part(root, MeshKit.cyl_mesh(0.034, 0.03, 0.18, 7), mat_grip, Vector3(0, -0.28, 0))
		_:
			_part_blade(root, mat_blade, mat_gold, mat_grip, 0.8, 0.05, tier)
	return root

static func _part_blade(root: Node3D, mat_blade: Material, mat_gold: Material, mat_grip: Material,
		length: float, width: float, tier: int, great: bool = false) -> void:
	# grip → guard → blade → tip. Origin at grip centre.
	_part(root, MeshKit.cyl_mesh(0.026, 0.03, 0.22, 7), mat_grip, Vector3(0, -0.06, 0))
	_part(root, MeshKit.sphere_mesh(0.045, 6, 4), mat_gold, Vector3(0, -0.19, 0))  # pommel
	var gw: float = 0.24 if great else 0.17
	_part(root, MeshKit.box_mesh(Vector3(gw, 0.035, 0.05)), mat_gold, Vector3(0, 0.07, 0))  # guard
	# blade: tapered via thin box + cone tip, fuller groove hint
	_part(root, MeshKit.box_mesh(Vector3(width, length, 0.016)), mat_blade, Vector3(0, 0.07 + length * 0.5, 0))
	_part(root, MeshKit.cone_mesh(width * 0.52, 0.12, 4), mat_blade,
		Vector3(0, 0.07 + length + 0.06, 0), Vector3(0, 45, 0))
	if tier >= 2:
		_part(root, MeshKit.box_mesh(Vector3(width * 0.3, length * 0.9, 0.02)), mat_gold,
			Vector3(0, 0.07 + length * 0.5, 0))
	if tier >= 3:
		_part(root, MeshKit.box_mesh(Vector3(width * 1.6, 0.05, 0.02)), Materials.glow(Color(0.55, 0.75, 1.0), 1.4),
			Vector3(0, 0.12, 0))
