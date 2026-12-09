class_name LifeRun
extends RefCounted
signal action_recorded
## Deterministic, offline domain model. Only accepted events enter the journal.
## Score/world memory are derived by replay, not trusted from saved numbers.

const SAVE_VERSION: int = 1
const MAX_EVENTS: int = 2000
const BODIES: Dictionary = {"wanderer": 0, "artisan": 3, "noble": 7}
const BODY_NAMES: Dictionary = {"wanderer": "Beggar", "artisan": "Artisan's child", "noble": "Noble heir"}
const NPCS: Array[String] = ["mira", "tavi", "orin"]
const RULES: Dictionary = {"share": 3, "steal": -4, "study": 2, "beacon": 5, "guard": 1, "empty_life": -2}

var journal: Array[String] = []
var phase: String = "alive"
var life: int = 1
var era: int = 1
var body: String = "wanderer"
var v1_band: String = "poverty"
var health: int = 3
var armed: bool = false
var energy: int = 3
var power_owned: bool = true
var pulse_cooldown: float = 0.0
var supply_choice: String = ""
var studied: bool = false
var beacon_lit: bool = false
var legacy_beacon: bool = false
var cache_used: bool = false
var cache_legacy: String = ""
var research_eras: Array[int] = []
var guards: int = 0
var debt: int = 0
var previous_debt: int = 0
var score: int = 0
var spent: int = 0
var purchased_power: bool = false
var death_reason: String = ""
var conversations: Dictionary = {"mira": 0, "tavi": 0, "orin": 0}
var previous: Dictionary = {}
var remembered: bool = false
var completed: bool = false


func apply(event: String) -> bool:
	if journal.size() >= MAX_EVENTS:
		return false
	if not _apply_event(event):
		return false
	journal.append(event)
	action_recorded.emit()
	return true


func _apply_event(event: String) -> bool:
	if phase == "judgment":
		if event.begins_with("v1_body:"):
			var band: String = event.trim_prefix("v1_body:")
			if not V1Rulebook.rules()["creation"]["band_prices"].has(band):
				return false
			_reincarnate("wanderer") # no unapproved stat/health/wealth grants
			v1_band = band
			return true
		if event == "buy_power":
			if purchased_power or balance() < 2:
				return false
			purchased_power = true
			spent += 2
			return true
		if event.begins_with("body:"):
			var chosen: String = event.trim_prefix("body:")
			if not BODIES.has(chosen) or balance() < int(BODIES[chosen]):
				return false
			_reincarnate(chosen)
			return true
		return false
	if phase != "alive":
		return false
	if event.begins_with("talk:"):
		var who: String = event.trim_prefix("talk:")
		if not conversations.has(who) or int(conversations[who]) >= 20:
			return false
		conversations[who] = int(conversations[who]) + 1
		if life > 1:
			remembered = true
			completed = true
		return true
	match event:
		"equip":
			if armed:
				return false
			armed = true
		"share", "steal":
			if cache_used or not supply_choice.is_empty():
				return false
			supply_choice = event
			cache_used = true
			cache_legacy = event
		"study":
			if studied or era in research_eras:
				return false
			studied = true
			research_eras.append(era)
		"beacon":
			if not armed or beacon_lit or legacy_beacon or not (studied or era in research_eras):
				return false
			beacon_lit = true
			legacy_beacon = true
		"guard":
			if not beacon_lit or guards >= 3:
				return false
			guards += 1
		"pulse":
			if not power_owned or energy < 1:
				return false
			energy -= 1
		"hit", "forest_hit":
			health -= 1
			if health <= 0:
				_die("Fell in Bramblewood" if event == "forest_hit" else "Fell to the wardens")
		"rest":
			if health == max_health() or beacon_lit:
				return false
			health = max_health()
		"die":
			_die("Returned willingly to the shrine")
		_:
			return false
	return true


func max_health() -> int:
	return 4 if body == "noble" else 3


func judgment_lines() -> Array[String]:
	var lines: Array[String] = []
	if supply_choice == "share":
		lines.append("Shared the food cache: +3")
	elif supply_choice == "steal":
		lines.append("Stole the community's food: -4")
	if studied:
		lines.append("Preserved academy knowledge: +2")
	if beacon_lit:
		lines.append("Lit the human refuge beacon: +5")
	if guards > 0:
		lines.append("Survived wardens: +%d (cap 3)" % guards)
	if supply_choice.is_empty() and not studied and not beacon_lit and guards == 0:
		lines.append("No meaningful deeds recorded: -2")
	return lines


func _die(reason: String) -> void:
	health = 0
	death_reason = reason
	score = 0
	if not supply_choice.is_empty():
		score += int(RULES[supply_choice])
	if studied:
		score += int(RULES["study"])
	if beacon_lit:
		score += int(RULES["beacon"])
	score += guards
	if supply_choice.is_empty() and not studied and not beacon_lit and guards == 0:
		score = -2
	previous_debt = debt
	spent = 0
	purchased_power = false
	phase = "judgment"


func balance() -> int:
	return maxi(0, score + debt - spent)


func pending_debt() -> int:
	return mini(0, score + debt)


func _reincarnate(chosen: String) -> void:
	previous = {"life": life, "body": body, "choice": supply_choice,
		"study": studied, "beacon": beacon_lit, "era": era, "score": score,
		"purchases": spent, "body_cost": int(BODIES[chosen]),
		"expired": balance() - int(BODIES[chosen])}
	if beacon_lit:
		era += 1
	debt = pending_debt()
	life += 1
	body = chosen
	v1_band = "poverty"
	health = 4 if body == "noble" else 3
	armed = body == "artisan"
	power_owned = purchased_power
	energy = 3
	pulse_cooldown = 0.0
	supply_choice = ""
	studied = false
	beacon_lit = false
	guards = 0
	conversations = {"mira": 0, "tavi": 0, "orin": 0}
	remembered = false
	phase = "alive"
	# All positive leftovers expire here. Debt alone crosses lives.
	score = 0
	spent = 0
	purchased_power = false


func npc_line(who: String) -> String:
	var returning: bool = int(conversations.get(who, 0)) > 1
	if who == "mira" and not supply_choice.is_empty():
		return "I remember what you did with the food. %s" % ("You have my thanks." if supply_choice == "share" else "Trust takes longer to restore than a meal.")
	if who == "orin" and studied:
		return "You already saved the lesson. Knowledge matters only when used."
	if life > 1:
		var deed: String = cache_legacy
		match who:
			"mira":
				if deed == "share":
					return "I don't know you, traveller. Someone shared our last food before they died. We still set a bowl aside in their honour."
				if deed == "steal":
					return "You're a stranger. A former traveller robbed our food cache. I won't blame you for them, but the store stays locked."
				return "You're new here. The last traveller is gone. We remember the dead, but you must make your own name."
			"tavi":
				return "New face! The last traveller %s. Their story stays; yours starts now." % ("left a refuge beacon burning" if legacy_beacon else "never lit the beacon")
			"orin":
				return "I have never taught you. The previous traveller %s. You may study here, or leave freely." % ("preserved our research" if not research_eras.is_empty() else "left no research")
	match who:
		"mira":
			return "Quiet hands keep people alive. Our cache feeds the weak. Will you share it, or take it for yourself?"
		"tavi":
			return "Still you! Good. Echo Pulse is no endless miracle: three charges per life, six seconds between casts." if returning else "Psst! I'm Tavi. Mischief, not cruelty. Try Echo Pulse near a warden; then get out of its way!"
		"orin":
			return "You already saved the lesson. Knowledge matters only when used." if studied else "I am Orin. Cold words, loyal hands. Study the beacon, then light it beyond the arch. Wardens will come. You may also walk away."
	return ""


func save_to(path: String) -> Error:
	var data := ConfigFile.new()
	data.set_value("run", "version", SAVE_VERSION)
	data.set_value("run", "journal", journal)
	data.set_value("run", "pulse_cooldown", pulse_cooldown)
	# Write and rename in the same directory: a failed write leaves old save intact.
	var error: Error = data.save(path + ".tmp")
	if error != OK:
		return error
	return DirAccess.rename_absolute(path + ".tmp", path)


func load_from(path: String) -> bool:
	var data := ConfigFile.new()
	if data.load(path) != OK:
		return false
	for key: String in ["version", "journal", "pulse_cooldown"]:
		if not data.has_section_key("run", key):
			return false
	var schema: Variant = data.get_value("run", "version", null)
	if not schema is int or schema != SAVE_VERSION:
		return false
	var events: Variant = data.get_value("run", "journal", null)
	var cooldown: Variant = data.get_value("run", "pulse_cooldown", null)
	if not events is Array or events.size() > MAX_EVENTS:
		return false
	if not (cooldown is float or cooldown is int):
		return false
	if not is_finite(float(cooldown)) or float(cooldown) < 0.0 or float(cooldown) > 6.0:
		return false
	var candidate := LifeRun.new()
	for event: Variant in events:
		if not event is String or not candidate.apply(event):
			return false
	# Replay only after all validation succeeds; a bad save never mutates this run.
	journal.clear()
	_reset_for_load()
	for event: String in candidate.journal:
		apply(event)
	pulse_cooldown = float(cooldown)
	return true


func _reset_for_load() -> void:
	phase = "alive"
	life = 1
	era = 1
	body = "wanderer"
	health = 3
	armed = false
	energy = 3
	power_owned = true
	pulse_cooldown = 0.0
	supply_choice = ""
	studied = false
	beacon_lit = false
	legacy_beacon = false
	cache_used = false
	cache_legacy = ""
	research_eras.clear()
	guards = 0
	debt = 0
	previous_debt = 0
	score = 0
	spent = 0
	purchased_power = false
	death_reason = ""
	conversations = {"mira": 0, "tavi": 0, "orin": 0}
	previous = {}
	remembered = false
	completed = false
