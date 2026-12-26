class_name Persistence
extends Node

## Per-chunk delta records, append-only event log, version stamp.
## Save size budget: 512 KB. Refuse-and-backup on unknown version.

const SAVE_VERSION: int = 1
const SAVE_SIZE_BUDGET_KB: int = 512
const SAVE_PATH: String = "user://ash_echo_save_v1.cfg"

var delta_records: Dictionary = {}  # chunk_id → Array[delta]
var event_log: Array = []  # append-only events
var save_dirty: bool = false

## Record a delta for a chunk (position, old_value, new_value, timestamp).
func record_delta(chunk_id: int, key: String, old_value: Variant, new_value: Variant) -> void:
	if not delta_records.has(chunk_id):
		delta_records[chunk_id] = []
	var delta: Dictionary = {
		"key": key,
		"old": old_value,
		"new": new_value,
		"time": OS.get_ticks_msec(),
	}
	delta_records[chunk_id].append(delta)
	save_dirty = true

## Append an event to the event log.
func append_event(event_type: String, data: Dictionary) -> void:
	var event: Dictionary = {
		"type": event_type,
		"data": data,
		"time": OS.get_ticks_msec(),
		"seq": event_log.size(),
	}
	event_log.append(event)
	save_dirty = true

## Save to disk. Refuses if save exceeds budget or version unknown.
func save() -> Dictionary:
	var result: Dictionary = {"success": false, "reason": ""}

	# Build save data
	var save_data: Dictionary = {
		"version": SAVE_VERSION,
		"deltas": delta_records,
		"events": event_log,
	}

	var config: ConfigFile = ConfigFile.new()
	config.set_value("save", "version", str(SAVE_VERSION))
	config.set_value("save", "data", save_data.to_json())

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		result["reason"] = "could not open save file"
		return result

	config.save(file)
	file.close()

	# Check size
	var size_kb: float = FileAccess.get_len(SAVE_PATH) / 1024.0
	if size_kb > SAVE_SIZE_BUDGET_KB:
		result["reason"] = "save exceeds budget: %.1f KB > %d KB" % [size_kb, SAVE_SIZE_BUDGET_KB]
		_backup_corrupt_save()
		return result

	result["success"] = true
	result["size_kb"] = size_kb
	save_dirty = false
	return result

## Load from disk. Refuses unknown version with backup.
func load() -> Dictionary:
	var result: Dictionary = {"success": false, "reason": ""}

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		result["reason"] = "no save file found"
		return result

	var config: ConfigFile = ConfigFile.new()
	if config.load(file) != OK:
		result["reason"] = "save file corrupt"
		_backup_corrupt_save()
		return result
	file.close()

	var version_str: String = config.get_value("save", "version", "0")
	var version: int = version_str.to_int()
	if version != SAVE_VERSION:
		result["reason"] = "unknown save version: %d" % version
		_backup_corrupt_save()
		return result

	var data_str: String = config.get_value("save", "data", "{}")
	var data: Dictionary = JSON.parse(data_str).result

	delta_records = data.get("deltas", {})
	event_log = data.get("events", [])
	save_dirty = false

	result["success"] = true
	result["delta_count"] = delta_records.size()
	result["event_count"] = event_log.size()
	return result

## Backup a corrupt save before refusing.
func _backup_corrupt_save() -> void:
	var backup_path: String = SAVE_PATH + ".corrupt." + str(OS.get_ticks_msec())
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file != null:
		var backup: FileAccess = FileAccess.open(backup_path, FileAccess.WRITE)
		if backup != null:
			backup.store_buffer(file.get_buffer(file.get_length()))
			backup.close()
		file.close()

func get_delta_count() -> int:
	var count: int = 0
	for chunk_id in delta_records.keys():
		count += delta_records[chunk_id].size()
	return count

func get_event_count() -> int:
	return event_log.size()
