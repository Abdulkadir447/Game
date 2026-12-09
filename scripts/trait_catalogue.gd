class_name TraitCatalogue
extends RefCounted
## Entries are source-number identities, not deduplicated words or moral scores.
const PATH: String = "res://assets/characters/trait_catalogue.json"
static var _entries: Dictionary = {}
static var _hash: String = ""


static func _load() -> void:
	if not _entries.is_empty():
		return
	var text: String = FileAccess.get_file_as_string(PATH)
	var data: Dictionary = JSON.parse_string(text)
	for entry: Dictionary in data["traits"]:
		_entries[entry["id"]] = entry.duplicate(true)
	_hash = text.sha256_text()


static func catalogue_hash() -> String:
	_load()
	return _hash


static func has(id: String) -> bool:
	_load()
	return _entries.has(id)


static func entry(id: String) -> Dictionary:
	_load()
	return _entries.get(id, {}).duplicate(true)


static func search(query: String = "") -> Array[String]:
	_load()
	var result: Array[String] = []
	var needle: String = query.strip_edges().to_lower()
	for id: String in _entries:
		var item: Dictionary = _entries[id]
		if needle.is_empty() or str(item["label"]).contains(needle) or id.contains(needle) or str(item["source_index"]) == needle:
			result.append(id)
	return result


static func caption(id: String) -> String:
	var item: Dictionary = entry(id)
	return "#%d %s" % [item["source_index"], item["label"]] if not item.is_empty() else "Unknown trait"
