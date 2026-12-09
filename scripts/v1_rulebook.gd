class_name V1Rulebook
extends RefCounted
## Native runtime access to approved tables. Never substitutes legacy Faith/coins.
const PATH: String = "res://assets/rules/rulebook_v1.json"
const HASH_PATH: String = "res://assets/rules/rulebook_v1.sha256"
static var _book: Dictionary = {}
static var _hash: String = ""


static func rules() -> Dictionary:
	if not _book.is_empty():
		return _book.duplicate(true)
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not value is Dictionary or EraLedger.canonical(value).sha256_text() != rule_hash():
		return {}
	_book = value
	return _book.duplicate(true)


static func rule_hash() -> String:
	if _hash.is_empty():
		_hash = FileAccess.get_file_as_string(HASH_PATH).strip_edges()
	return _hash


static func trait_premium(count: int) -> int:
	var book: Dictionary = rules()
	if book.is_empty() or count < 1 or count > int(book["creation"]["maximum_traits"]):
		return -1
	var total: int = 0
	for i in range(count):
		total += int(book["creation"]["personality_trait_marginal_prices"][i])
	return total


static func body_quote(band: String, count: int, debt: int = 0, era_stations: Array = [], sovereignty: bool = false) -> Dictionary:
	var book: Dictionary = rules()
	var premium: int = trait_premium(count)
	if book.is_empty() or premium < 0 or debt < 0 or not book["creation"]["band_prices"].has(band):
		return {"ok": false, "error": "invalid_creation_envelope"}
	if band in book["creation"]["era_gate_bands"] and not band in era_stations:
		return {"ok": false, "error": "station_unavailable_in_era"}
	if band == "sovereign" and not sovereignty:
		return {"ok": false, "error": "sovereignty_unavailable"}
	var base: int = int(book["creation"]["band_prices"][band])
	if debt > 0 and (band != "poverty" or base + premium != 0):
		return {"ok": false, "error": "debt_allows_free_poverty_only"}
	return {"ok": true, "band": band, "trait_count": count, "band_cost": base, "personality_premium": premium, "physical_premium": 0, "cost": base + premium, "rulebook_hash": rule_hash()}


static func carry_quote(tiers: Array) -> Dictionary:
	var book: Dictionary = rules()
	if book.is_empty() or tiers.size() > int(book["carry"]["maximum_slots"]):
		return {"ok": false, "error": "carry_slot_cap"}
	var total: int = 0
	for i in range(tiers.size()):
		if not JudgeContract.whole(tiers[i]) or int(tiers[i]) < 1 or int(tiers[i]) > 3:
			return {"ok": false, "error": "invalid_carry_tier"}
		total += int(book["carry"]["slot_prices"][str(int(tiers[i]))][i])
	return {"ok": true, "cost": total, "tiers": tiers.duplicate(), "rulebook_hash": rule_hash()}


static func retired_tier(original: int, retired: Array) -> int:
	if original < 1 or original > 3:
		return 0
	if not original in retired:
		return original
	var adjacent: int = 2 if original == 1 else original - 1
	return 0 if adjacent in retired else adjacent
