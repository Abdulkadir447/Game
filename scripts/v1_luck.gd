class_name V1Luck
extends RefCounted
## Real engine draw/pending state. No proposed catalogue is automatically eligible.
## Journal replay validates receipts and holdings before checkpoint adoption.
const RNG_VERSION: String = "sha256-rejection28-v1"
var _commands: Array = []
var _receipts: Array = []
var _holdings: Array = []
var _pool: Dictionary = {}
const PREVIOUS_HASH: String = "aa3765612eb0dc8b6669772ccf9ea64a3e25f2ee852ed17bd6a5d660aeeaad0d"
var _snapshot_hash: String = V1Rulebook.rule_hash()
var _requests: Array = [] # Player-owned, unrolled admission requests; never body lifecycle state.


static func checked_pool(value: Variant) -> Dictionary:
	if not value is Dictionary or value.size() != 3 or not value.get("version") is String or str(value["version"]).is_empty() or not value.get("entries") is Array or not value.get("retired") is Array:
		return {}
	var seen: Dictionary = {}
	for tier: Variant in value["retired"]:
		if not JudgeContract.whole(tier) or int(tier) < 1 or int(tier) > 3 or seen.has(int(tier)):
			return {}
		seen[int(tier)] = true
	seen.clear()
	for entry: Variant in value["entries"]:
		if not entry is Dictionary or not entry.get("id") is String or str(entry["id"]).is_empty() or seen.has(entry["id"]) or not JudgeContract.whole(entry.get("tier")) or int(entry["tier"]) < 1 or int(entry["tier"]) > 3:
			return {}
		if int(entry["tier"]) == 1 and not entry.get("strength") in ["weak", "strong"]:
			return {}
		# The publisher, not a player definition or LLM, supplies build/test receipts.
		if entry.get("built") != true or entry.get("tested") != true or entry.get("setting_fit") != true or not entry.get("implementation") is String or not entry.get("test_receipt") is String or str(entry["implementation"]).is_empty() or str(entry["test_receipt"]).is_empty():
			return {}
		seen[entry["id"]] = true
	return value.duplicate(true)


static func _number(seed_value: int, body: String, salt: String, size: int) -> int:
	# Rejection sampling avoids modulo bias; every draw is reproducible by version.
	var limit: int = 268435456 - (268435456 % size)
	for attempt in range(1024):
		var value: int = EraLedger.canonical([seed_value, body, salt, attempt]).sha256_text().substr(0, 7).hex_to_int()
		if value < limit:
			return value % size
	return -1 # Fail closed; never silently substitute a different draw.



func rebuild(value: Variant) -> bool:
	var pool: Dictionary = checked_pool(value)
	if pool.is_empty():
		return false
	_pool = pool
	_commands.append({"kind": "pool", "pool": pool.duplicate(true)})
	_serve_requests()
	return true


func _resolve(receipt: Dictionary) -> void:
	if receipt["status"] == "granted":
		return # Retirement changes future eligibility, never strips a holding.
	var tier: int = V1Rulebook.retired_tier(int(receipt["original_rolled_tier"]), _pool["retired"])
	if tier == 0:
		receipt["reason"] = "adjacent_tier_retired_no_cascade"
		return
	# Gate on published implementations, not surviving tiers: retirement must
	# not disable an otherwise built tranche or change the rolled tier.
	if _pool["entries"].size() < int(V1Rulebook.rules()["luck"]["playtest_admission_minimum"]):
		receipt["reason"] = "insufficient_built_tested_pool"
		return
	var held: Dictionary = {}
	for holding: Dictionary in _holdings:
		if holding["era_id"] == receipt["era_id"]:
			held[holding["power_id"]] = true
	var candidates: Array = []
	for entry: Dictionary in _pool["entries"]:
		if int(entry["tier"]) != tier or held.has(entry["id"]):
			continue
		if tier == 1 and int(receipt["original_rolled_tier"]) == 1:
			if entry["strength"] != ("weak" if receipt["bucket"] == "weak_t1" else "strong"):
				continue
		candidates.append(entry["id"])
	candidates.sort()
	if candidates.is_empty():
		receipt["reason"] = "eligible_pool_exhausted"
		return
	var selected: int = _number(int(receipt["seed"]), receipt["body_id"], "power:" + EraLedger.canonical(_pool).sha256_text(), candidates.size())
	if selected < 0:
		receipt["reason"] = "selection_entropy_unavailable"
		return
	var power: String = candidates[selected]
	receipt.merge({"status": "granted", "power_id": power, "granted_tier": tier, "resolved_pool_version": _pool["version"], "resolved_pool_hash": EraLedger.canonical(_pool).sha256_text(), "eligible_candidate_ids": candidates.duplicate(), "selection_index": selected}, true)
	receipt.erase("reason")
	_holdings.append({"body_id": receipt["body_id"], "era_id": receipt["era_id"], "power_id": power, "tier": tier})


func receipt_for(body: String) -> Dictionary:
	for receipt: Dictionary in _receipts:
		if receipt["body_id"] == body:
			return receipt.duplicate(true)
	for request: Dictionary in _requests:
		if request["body_id"] == body:
			return {"body_id": body, "era_id": request["era_id"], "seed": request["seed"], "status": "awaiting_admission", "reason": "player_pending_cap"}
	return {}


func pending_count() -> int:
	var count: int = 0
	for receipt: Dictionary in _receipts:
		if receipt["status"] == "pending":
			count += 1
	return count


func _serve_requests() -> void:
	# The queue is on the PLAYER, outside CharacterCreator/body state. Death never clears it.
	for receipt: Dictionary in _receipts:
		_resolve(receipt)
	for request: Dictionary in _requests:
		var admitted: bool = false
		for receipt: Dictionary in _receipts:
			admitted = admitted or receipt["body_id"] == request["body_id"]
		if admitted:
			continue
		if pending_count() >= int(V1Rulebook.rules()["luck"]["maximum_pending_per_player"]):
			break # No roll consumed. Owed requests persist FIFO; rebirth is not blocked.
		_admit(request["body_id"], request["era_id"], int(request["seed"]))


func draw(body: String, era: String, seed_value: int) -> Dictionary:
	if body.is_empty() or era.is_empty() or seed_value < 0 or seed_value > 2147483647 or _pool.is_empty() or V1Rulebook.rules().is_empty():
		return {"ok": false, "error": "invalid_draw_or_pool"}
	var previous: Dictionary = receipt_for(body)
	if not previous.is_empty():
		return {"ok": previous["era_id"] == era and int(previous["seed"]) == seed_value, "receipt": previous}
	var request: Dictionary = {"kind": "request", "body_id": body, "era_id": era, "seed": seed_value}
	_requests.append(request.duplicate(true))
	_commands.append(request)
	_serve_requests()
	return {"ok": true, "receipt": receipt_for(body)}


func _admit(body: String, era: String, seed_value: int) -> void:
	var roll: int = _number(seed_value, body, "bucket", 100)
	if roll < 0:
		return
	var weights: Dictionary = V1Rulebook.rules()["luck"]["bucket_weights"]
	var weak_end: int = int(weights["weak_t1"])
	var strong_end: int = weak_end + int(weights["strong_t1"])
	var two_end: int = strong_end + int(weights["tier_2"])
	var bucket: String = "weak_t1" if roll < weak_end else "strong_t1" if roll < strong_end else "tier_2" if roll < two_end else "tier_3"
	var tier: int = 1 if roll < strong_end else 2 if roll < two_end else 3
	var receipt: Dictionary = {"body_id": body, "era_id": era, "seed": seed_value, "rng_version": RNG_VERSION, "roll": roll, "bucket": bucket, "original_rolled_tier": tier, "original_pool_version": _pool["version"], "original_pool_hash": EraLedger.canonical(_pool).sha256_text(), "status": "pending"}
	_receipts.append(receipt)
	_resolve(receipt)


func snapshot() -> Dictionary:
	return {"schema": 1, "rng_version": RNG_VERSION, "rulebook_hash": _snapshot_hash, "commands": _commands.duplicate(true), "receipts": _receipts.duplicate(true), "holdings": _holdings.duplicate(true)}


func restore(value: Variant) -> bool:
	if not value is Dictionary or value.size() != 6 or value.get("schema") != 1 or value.get("rng_version") != RNG_VERSION or not value.get("rulebook_hash") in [V1Rulebook.rule_hash(), PREVIOUS_HASH] or not value.get("commands") is Array:
		return false
	var candidate := V1Luck.new()
	candidate._snapshot_hash = value["rulebook_hash"]
	for command: Variant in value["commands"]:
		if not command is Dictionary:
			return false
		if command.get("kind") == "migration":
			candidate._snapshot_hash = PREVIOUS_HASH
			break
	for command: Variant in value["commands"]:
		if not command is Dictionary:
			return false
		if command.get("kind") == "pool" and command.size() == 2:
			if not candidate.rebuild(command.get("pool")):
				return false
		elif command.get("kind") == "request" and command.size() == 4:
			if not command.get("body_id") is String or not command.get("era_id") is String or not JudgeContract.whole(command.get("seed")) or not candidate.receipt_for(command["body_id"]).is_empty():
				return false
			if candidate.draw(command["body_id"], command["era_id"], int(command["seed"])).get("ok") != true:
				return false
		elif command.get("kind") == "draw" and command.size() == 4 and candidate._snapshot_hash == PREVIOUS_HASH:
			if not command.get("body_id") is String or not command.get("era_id") is String or not JudgeContract.whole(command.get("seed")) or not candidate.receipt_for(command["body_id"]).is_empty() or int(command["seed"]) < 0 or int(command["seed"]) > 2147483647:
				return false
			candidate._serve_requests()
			candidate._requests.append(command.duplicate(true))
			candidate._commands.append(command.duplicate(true))
			candidate._admit(command["body_id"], command["era_id"], int(command["seed"]))
		elif command.get("kind") == "migration" and command.size() == 3 and candidate._snapshot_hash == PREVIOUS_HASH and command.get("from") == PREVIOUS_HASH and command.get("to") == V1Rulebook.rule_hash():
			candidate._snapshot_hash = V1Rulebook.rule_hash()
			candidate._commands.append(command.duplicate(true))
		else:
			return false
	if EraLedger.canonical(candidate.snapshot()) != EraLedger.canonical(value):
		return false
	if candidate._snapshot_hash == PREVIOUS_HASH:
		candidate._commands.append({"kind": "migration", "from": PREVIOUS_HASH, "to": V1Rulebook.rule_hash()})
		candidate._snapshot_hash = V1Rulebook.rule_hash()
	_snapshot_hash = candidate._snapshot_hash
	_commands = candidate._commands
	_receipts = candidate._receipts
	_holdings = candidate._holdings
	_pool = candidate._pool
	_requests = candidate._requests
	return true


func launch_ready() -> bool:
	return not _pool.is_empty() and _pool["entries"].size() >= int(V1Rulebook.rules()["luck"]["minimum_launch_pool"])
