extends RefCounted
## Aether Isle v3 appearance bible. Pure data: how every human in the game
## looks (player presets, villagers, enemies) as cfg dicts for rig.humanoid /
## rig.wolf / rig.spider. Mirrored in tests/test_game_data.py.

const SKIN_TONES: Array = [
	Color(0.93, 0.8, 0.68), Color(0.87, 0.72, 0.6), Color(0.76, 0.6, 0.47),
	Color(0.58, 0.43, 0.32), Color(0.41, 0.3, 0.22),
]

const HAIR_COLORS: Array = [
	Color(0.16, 0.12, 0.09), Color(0.3, 0.21, 0.13), Color(0.55, 0.4, 0.24),
	Color(0.78, 0.63, 0.35), Color(0.62, 0.27, 0.15), Color(0.85, 0.84, 0.86),
]

const HAIR_STYLES_MALE: Array = ["short", "bald", "ponytail", "bun"]
const HAIR_STYLES_FEMALE: Array = ["long", "ponytail", "bun", "braid"]

# Class identity colours (cloth) + armor flavour per class.
const CLASS_LOOKS: Dictionary = {
	"swordsman": {"torso_set": "metal", "torso_color": Color(0.6, 0.63, 0.7),
		"pauldrons": Color(0.66, 0.68, 0.74), "tabard": Color(0.24, 0.34, 0.55),
		"bracers": Color(0.35, 0.26, 0.17)},
	"archer": {"torso_set": "leather", "torso_color": Color(0.42, 0.5, 0.33),
		"bracers": Color(0.33, 0.25, 0.15), "cape": Color(0.25, 0.34, 0.2)},
	"assassin": {"torso_set": "leather", "torso_color": Color(0.24, 0.2, 0.3),
		"hood": Color(0.17, 0.14, 0.23), "bracers": Color(0.2, 0.16, 0.25)},
	"mage": {"torso_set": "linen", "torso_color": Color(0.3, 0.38, 0.62),
		"robe_color": Color(0.26, 0.3, 0.55), "hood": Color(0.24, 0.28, 0.5)},
	"tank": {"torso_set": "metal", "torso_color": Color(0.5, 0.52, 0.56),
		"pauldrons": Color(0.62, 0.6, 0.55), "tabard": Color(0.45, 0.2, 0.2),
		"bracers": Color(0.4, 0.34, 0.24), "bulk_bonus": 0.18},
	"healer": {"torso_set": "linen", "torso_color": Color(0.9, 0.87, 0.78),
		"robe_color": Color(0.86, 0.83, 0.72), "cape": Color(0.85, 0.74, 0.42)},
}

# Villagers — one entry per Data.NPCS id. Missing keys fall back sanely.
const NPC_LOOKS: Dictionary = {
	"maren": {"gender": "female", "hair": Color(0.9, 0.9, 0.92), "hair_style": "bun",
		"skin": Color(0.86, 0.72, 0.6), "torso_set": "linen", "torso_color": Color(0.5, 0.4, 0.66),
		"robe_color": Color(0.42, 0.33, 0.58), "cape": Color(0.34, 0.26, 0.48), "scale": 0.94,
		"age_lines": true},
	"borin": {"gender": "male", "hair": Color(0.32, 0.23, 0.14), "hair_style": "short",
		"beard": true, "skin": Color(0.8, 0.65, 0.52), "torso_set": "linen",
		"torso_color": Color(0.62, 0.47, 0.26), "apron": Color(0.4, 0.3, 0.18), "bulk": 1.22},
	"ketta": {"gender": "female", "hair": Color(0.2, 0.14, 0.1), "hair_style": "ponytail",
		"skin": Color(0.78, 0.62, 0.5), "torso_set": "linen", "torso_color": Color(0.36, 0.26, 0.2),
		"apron": Color(0.28, 0.2, 0.14), "bracers": Color(0.25, 0.18, 0.12), "bulk": 1.08},
	"amara": {"gender": "female", "hair": Color(0.85, 0.75, 0.45), "hair_style": "long",
		"skin": Color(0.82, 0.68, 0.55), "torso_set": "linen", "torso_color": Color(0.92, 0.9, 0.8),
		"robe_color": Color(0.9, 0.88, 0.78), "cape": Color(0.85, 0.72, 0.4)},
	"mara": {"gender": "female", "hair": Color(0.5, 0.3, 0.2), "hair_style": "braid",
		"skin": Color(0.85, 0.7, 0.58), "torso_set": "linen", "torso_color": Color(0.7, 0.4, 0.35),
		"apron": Color(0.85, 0.8, 0.7)},
	"aldric": {"gender": "male", "hair": Color(0.28, 0.2, 0.13), "hair_style": "short",
		"beard": true, "skin": Color(0.79, 0.64, 0.52), "torso_set": "metal",
		"torso_color": Color(0.38, 0.42, 0.5), "pauldrons": Color(0.55, 0.57, 0.62),
		"tabard": Color(0.3, 0.36, 0.5), "bracers": Color(0.3, 0.24, 0.16), "bulk": 1.12},
	"vill_tobin": {"gender": "male", "hair": Color(0.55, 0.45, 0.28), "hair_style": "short",
		"skin": Color(0.8, 0.66, 0.5), "torso_set": "linen", "torso_color": Color(0.45, 0.5, 0.32),
		"bracers": Color(0.32, 0.25, 0.15), "hood": Color(0.4, 0.45, 0.28)},
	"vill_sigrid": {"gender": "female", "hair": Color(0.72, 0.58, 0.33), "hair_style": "ponytail",
		"skin": Color(0.86, 0.72, 0.6), "torso_set": "leather", "torso_color": Color(0.5, 0.4, 0.42),
		"cape": Color(0.4, 0.32, 0.36), "bracers": Color(0.3, 0.22, 0.16)},
	"vill_leif": {"gender": "male", "hair": Color(0.24, 0.19, 0.14), "hair_style": "short",
		"skin": Color(0.8, 0.67, 0.55), "torso_set": "linen", "torso_color": Color(0.4, 0.5, 0.42),
		"hood": Color(0.32, 0.4, 0.34), "bracers": Color(0.28, 0.22, 0.15)},
}

# Enemy looks. kind: humanoid / wolf / spider.
const ENEMY_LOOKS: Dictionary = {
	"wolf": {"kind": "wolf", "fur": Color(0.46, 0.44, 0.42), "size": 1.0},
	"spider": {"kind": "spider", "chitin": Color(0.25, 0.2, 0.28), "size": 1.0},
	"bandit": {"kind": "humanoid", "gender": "male", "hair": Color(0.2, 0.15, 0.1),
		"beard": true, "skin": Color(0.66, 0.52, 0.4), "torso_set": "leather",
		"torso_color": Color(0.4, 0.3, 0.22), "face_paint": Color(0.55, 0.15, 0.12),
		"bracers": Color(0.25, 0.18, 0.12), "bulk": 1.1, "weapon": "axe"},
	"bandit_archer": {"kind": "humanoid", "gender": "female", "hair": Color(0.5, 0.25, 0.12),
		"hair_style": "ponytail", "skin": Color(0.72, 0.57, 0.44), "torso_set": "leather",
		"torso_color": Color(0.45, 0.32, 0.22), "hood": Color(0.32, 0.22, 0.16),
		"cape": Color(0.3, 0.2, 0.14), "weapon": "bow"},
	"skeleton": {"kind": "humanoid", "gender": "male", "skin": Color(0.85, 0.83, 0.75),
		"hair_style": "bald", "torso_set": "linen", "torso_color": Color(0.78, 0.76, 0.68),
		"legs_color": Color(0.7, 0.68, 0.6), "bare": true, "eye_color": Color(0.95, 0.3, 0.2),
		"gaunt": true, "weapon": "sword"},
	"skeleton_guardian": {"kind": "humanoid", "gender": "male", "skin": Color(0.82, 0.8, 0.72),
		"hair_style": "bald", "torso_set": "metal", "torso_color": Color(0.45, 0.46, 0.5),
		"pauldrons": Color(0.5, 0.5, 0.52), "tabard": Color(0.3, 0.12, 0.14), "bare": true,
		"eye_color": Color(0.4, 1.0, 0.5), "gaunt": true, "scale": 1.45, "bulk": 1.15,
		"weapon": "greatsword"},
	"ashen_warden": {"kind": "humanoid", "gender": "male", "skin": Color(0.25, 0.2, 0.18),
		"hair_style": "bald", "torso_set": "metal", "torso_color": Color(0.22, 0.2, 0.22),
		"pauldrons": Color(0.8, 0.35, 0.12), "cape": Color(0.3, 0.12, 0.08), "bare": false,
		"eye_color": Color(1.0, 0.6, 0.2), "face_paint": Color(1.0, 0.45, 0.15),
		"scale": 1.7, "bulk": 1.25, "weapon": "greatsword", "ember": true},
}

static func player_cfg(gender: String, skin_i: int, hair_i: int, hair_style: String,
		class_id: String) -> Dictionary:
	## Full humanoid cfg for the player: body + class outfit.
	var cfg: Dictionary = {}
	cfg["gender"] = gender if BUILDS_HAS(gender) else "male"
	cfg["skin"] = SKIN_TONES[clampi(skin_i, 0, SKIN_TONES.size() - 1)]
	cfg["hair"] = HAIR_COLORS[clampi(hair_i, 0, HAIR_COLORS.size() - 1)]
	cfg["hair_style"] = hair_style
	var look: Dictionary = CLASS_LOOKS.get(class_id, CLASS_LOOKS["swordsman"])
	for k in look:
		if k == "bulk_bonus":
			cfg["bulk"] = 1.0 + float(look[k])
		else:
			cfg[k] = look[k]
	cfg["eye_color"] = Color(0.35, 0.5, 0.6)
	cfg["legs_color"] = Color(0.3, 0.28, 0.3) if str(look.get("torso_set", "")) != "metal" else Color(0.35, 0.35, 0.4)
	return cfg

static func BUILDS_HAS(gender: String) -> bool:
	return gender == "male" or gender == "female"

static func npc_cfg(npc_id: String) -> Dictionary:
	var look: Dictionary = NPC_LOOKS.get(npc_id, {})
	var cfg: Dictionary = look.duplicate()
	if not cfg.has("gender"):
		cfg["gender"] = "male"
	if not cfg.has("hair_style"):
		cfg["hair_style"] = "long" if str(cfg["gender"]) == "female" else "short"
	if not cfg.has("legs_color"):
		var tunic: Color = cfg.get("torso_color", Color(0.5, 0.5, 0.5))
		cfg["legs_color"] = tunic.darkened(0.35)
	return cfg

static func enemy_cfg(enemy_id: String) -> Dictionary:
	if ENEMY_LOOKS.has(enemy_id):
		return ENEMY_LOOKS[enemy_id].duplicate()
	# unknown id: still a dressed humanoid, never a naked grey default
	return {"kind": "humanoid", "gender": "male", "torso_set": "leather",
		"torso_color": Color(0.4, 0.34, 0.3), "beard": true}
