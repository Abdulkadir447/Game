extends RefCounted
## Versioned save/load for Aether Isle. Single JSON slot under user://.
## Fails loudly (push_error + false), never silently.

const Data = preload("res://scripts/game/data.gd")

const SAVE_VERSION: int = 2
const SAVE_PATH: String = "user://aether_isle_save_v1.json"   # same file, versioned inside
const MIN_SUPPORTED_VERSION: int = 1                          # v1 saves migrate
const SETTINGS_PATH: String = "user://aether_isle_settings.cfg"

# ---------------------------------------------------------------------------
# Save
# ---------------------------------------------------------------------------
static func build_save_dict(player_state: Dictionary, inventory_dict: Dictionary,
		quest_dict: Dictionary, world_flags: Dictionary, time_minutes: float) -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"game": "aether_isle",
		"player": player_state.duplicate(true),
		"inventory": inventory_dict.duplicate(true),
		"quests": quest_dict.duplicate(true),
		"world": world_flags.duplicate(true),
		"time_minutes": time_minutes,
	}

static func validate_save_dict(d: Dictionary) -> Dictionary:
	## {"ok": bool, "reason": String, "data": Dictionary}
	if d.is_empty():
		return {"ok": false, "reason": "Save file is empty or unreadable.", "data": {}}
	var version: int = int(d.get("version", -1))
	if version < MIN_SUPPORTED_VERSION or version > SAVE_VERSION:
		return {"ok": false, "reason": "Save version %s is not supported (expected %d or an older v1)." % [str(d.get("version", "missing")), SAVE_VERSION], "data": {}}
	if str(d.get("game", "")) != "aether_isle":
		return {"ok": false, "reason": "Save file belongs to another game.", "data": {}}
	for key in ["player", "inventory", "quests", "world"]:
		if not (d.get(key) is Dictionary):
			return {"ok": false, "reason": "Save is missing the '%s' block." % key, "data": {}}
	var player: Dictionary = d["player"]
	if not Data.CLASSES.has(str(player.get("class_id", ""))):
		return {"ok": false, "reason": "Save has an unknown class id.", "data": {}}
	var level: int = int(player.get("level", 0))
	if level < 1 or level > Data.LEVEL_CAP:
		return {"ok": false, "reason": "Save has an out-of-range level.", "data": {}}
	return {"ok": true, "reason": "", "data": d}

static func save_game(save_dict: Dictionary) -> bool:
	var tmp_path: String = SAVE_PATH + ".tmp"
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		push_error("save_game: cannot open '%s' for writing (error %d)" % [tmp_path, FileAccess.get_open_error()])
		return false
	f.store_string(JSON.stringify(save_dict, "\t"))
	f.close()
	var dir: DirAccess = DirAccess.open("user://")
	if dir == null:
		push_error("save_game: cannot open user:// directory")
		return false
	if dir.file_exists(SAVE_PATH):
		dir.remove(SAVE_PATH)
	var err: int = dir.rename(tmp_path, SAVE_PATH)
	if err != OK:
		push_error("save_game: rename failed with error %d" % err)
		return false
	return true

static func load_game() -> Dictionary:
	## {"ok": bool, "reason": String, "data": Dictionary}
	if not has_save():
		return {"ok": false, "reason": "No save file exists.", "data": {}}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {"ok": false, "reason": "Could not open the save file (error %d)." % FileAccess.get_open_error(), "data": {}}
	var text: String = f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if parsed == null or not (parsed is Dictionary):
		return {"ok": false, "reason": "The save file is corrupted (not valid JSON).", "data": {}}
	return validate_save_dict(_json_numbers(parsed))

static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

static func delete_save() -> bool:
	if not has_save():
		return true
	var dir: DirAccess = DirAccess.open("user://")
	if dir == null:
		return false
	return dir.remove(SAVE_PATH) == OK

static func save_size_bytes() -> int:
	if not has_save():
		return 0
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return 0
	var n: int = f.get_length()
	f.close()
	return n

static func save_dir_hint() -> String:
	return ProjectSettings.globalize_path("user://")

# JSON returns all numbers as floats; coerce known integer fields recursively.
static func _json_numbers(d: Dictionary) -> Dictionary:
	var int_keys: Array = ["version", "level", "xp", "age", "gold", "kills", "deaths",
		"playtime_seconds", "unlocked_waystones", "skin", "hair_color"]
	var out: Dictionary = {}
	for key in d:
		var v = d[key]
		if v is Dictionary:
			out[key] = _json_numbers(v)
		elif v is Array:
			out[key] = _json_numbers_array(v)
		elif v is float and int_keys.has(str(key)):
			out[key] = int(v)
		else:
			out[key] = v
	return out

static func _json_numbers_array(a: Array) -> Array:
	var out: Array = []
	for v in a:
		if v is Dictionary:
			out.append(_json_numbers(v))
		elif v is Array:
			out.append(_json_numbers_array(v))
		elif v is float and is_equal_approx(v, round(v)):
			out.append(int(v))
		else:
			out.append(v)
	return out

# ---------------------------------------------------------------------------
# Settings (ConfigFile; separate from the save slot)
# ---------------------------------------------------------------------------
const SETTINGS_DEFAULTS: Dictionary = {
	# v3: the low-spec restrictions are GONE — high quality out of the box.
	"render_scale": 1.0,
	"view_distance": 2,      # 0 low, 1 medium, 2 high
	"shadows": true,
	"fps_cap": 60,
	"music_volume": 0.6,
	"sfx_volume": 0.8,
	"mouse_sens": 0.5,
	"show_fps": false,
}

static func load_settings() -> Dictionary:
	var out: Dictionary = SETTINGS_DEFAULTS.duplicate()
	var cfg: ConfigFile = ConfigFile.new()
	var err: int = cfg.load(SETTINGS_PATH)
	if err != OK:
		return out  # First run: defaults, not an error.
	for key in SETTINGS_DEFAULTS:
		if cfg.has_section_key("settings", key):
			out[key] = cfg.get_value("settings", key)
	return out

static func save_settings(settings: Dictionary) -> bool:
	var cfg: ConfigFile = ConfigFile.new()
	for key in SETTINGS_DEFAULTS:
		cfg.set_value("settings", key, settings.get(key, SETTINGS_DEFAULTS[key]))
	var err: int = cfg.save(SETTINGS_PATH)
	if err != OK:
		push_error("save_settings: ConfigFile save failed with error %d" % err)
		return false
	return true
