class_name CreationBasket
extends RefCounted
## One pricing implementation and one atomic persistent write. No legacy coins/Faith.
## Caller receives the issued quote object; commit accepts that object and nothing else.
const QUOTE_LIFETIME_MS: int = 60000
var _state: Dictionary = {"schema": 1, "balance": 0, "debt": 0, "version": 0, "receipts": {}, "entitlements": [], "audit": []}
var _issued: Dictionary = {}
var _seals: Dictionary = {}
var _clock: Callable
var _sink: Callable
var _authority: Callable
var _luck: V1Luck


func _init(luck: V1Luck = null, authority: Callable = Callable(), sink: Callable = Callable(), clock: Callable = Callable()) -> void:
	_luck = luck if luck != null else V1Luck.new()
	_authority = authority
	_sink = sink
	_clock = clock


func now_ms() -> int:
	return int(_clock.call()) if _clock.is_valid() else Time.get_ticks_msec()


func authority() -> Dictionary:
	return _authority.call() if _authority.is_valid() else {}


static func basket_id(contents: Array) -> String:
	return EraLedger.canonical(contents).sha256_text()


func quote(contents: Array) -> Dictionary:
	var id: String = basket_id(contents)
	var facts: Dictionary = authority()
	var binding: String = EraLedger.canonical({"state": _state, "facts": facts, "luck": _luck.snapshot(), "rules": V1Rulebook.rule_hash()}).sha256_text()
	if _issued.has(id) and _issued[id]["binding"] == binding:
		return _issued[id] # Same object; a stale quote cannot be refreshed by commit.
	var lines: Array = []
	var eligible: Array = []
	var failures: Array = []
	var total: int = 0
	var kinds: Dictionary = {}
	for i in range(contents.size()):
		var codes: Array = []
		var cost: int = 0
		var line: Variant = contents[i]
		var kind: String = str(line.get("kind", "")) if line is Dictionary else ""
		if not line is Dictionary:
			codes.append("invalid_line")
		elif kind == "body":
			if line.size() != 4 or not line.get("band") is String or not JudgeContract.whole(line.get("personality_count")) or int(line.get("personality_count", -1)) < 0:
				codes.append("invalid_body_line")
			else:
				var price: Dictionary = V1Rulebook.body_quote(line["band"], maxi(1, int(line["personality_count"])), 0, facts.get("era_stations", []), facts.get("sovereignty", false))
				if price.get("ok") != true:
					codes.append(price.get("error", "invalid_price"))
				else:
					cost = int(price["cost"])
				var approval: Dictionary = facts.get("approval", {})
				if approval.get("structurally_approved") != true or approval.get("semantic_approval") != false or approval.get("rules_version_hash") != StructuralReview.rules_hash() or approval.get("band") != line["band"] or StructuralReview.personality_count(approval.get("draft", {})) != int(line["personality_count"]) or approval.get("envelope_hash") != facts.get("draft_hash"):
					codes.append("current_structural_record_required")
		elif kind == "power":
			var entry: Dictionary = PowerRuntime.catalogue().get(str(line.get("id", "")), {})
			if line.size() != 3 or entry.is_empty() or int(entry.get("tier", 0)) != 1:
				codes.append("unsupported_power_purchase_or_tier_skip")
			else:
				cost = int(V1Rulebook.rules()["cheats"]["incremental_prices"]["1"])
				for holding: Dictionary in _luck.snapshot()["holdings"]:
					if holding["power_id"] == line["id"]:
						codes.append("power_already_owned")
		elif kind == "draw":
			if line.size() != 2 or facts.get("role") != "extra" or not facts.get("body_id") is String or not facts.get("era_id") is String or not JudgeContract.whole(facts.get("seed")):
				codes.append("free_draw_not_available")
		else:
			codes.append("unsupported_line")
		if line is Dictionary and (line.get("body_id") != facts.get("body_id") or not line.get("body_id") is String):
			codes.append("wrong_body")
		var unique_kind: String = kind + (":" + str(line.get("id", "")) if kind == "power" and line is Dictionary else "")
		if kinds.has(unique_kind):
			codes.append("duplicate_line_kind")
		kinds[unique_kind] = true
		if int(_state["debt"]) > 0 and kind != "draw" and cost > 0:
			codes.append("debt_blocks_purchase")
		total += cost
		lines.append({"index": i, "kind": kind, "cost": cost})
		eligible.append({"index": i, "eligible": codes.is_empty(), "reasons": codes.duplicate()})
		for code: String in codes:
			failures.append({"index": i, "code": code})
	for previous: Dictionary in _state["audit"]:
		if previous["quote"]["contents"][0]["body_id"] == facts.get("body_id"):
			failures.append({"index": -1, "code": "body_basket_already_committed"})
	if contents.is_empty():
		failures.append({"index": -1, "code": "empty_basket"})
	if total > int(_state["balance"]):
		failures.append({"index": -1, "code": "insufficient_balance"})
	var result: Dictionary = {"basket_id": id, "contents": contents.duplicate(true), "facts": facts.duplicate(true), "luck_before": _luck.snapshot(), "lines": lines, "total": total, "debtAfter": int(_state["debt"]), "eligible": eligible, "failures": failures, "binding": binding, "state_version": _state["version"], "expires_at": now_ms() + QUOTE_LIFETIME_MS, "rulebook_hash": V1Rulebook.rule_hash()}
	_issued[id] = result
	_seals[id] = EraLedger.canonical(result)
	return result


func commit(issued_quote: Dictionary) -> Dictionary:
	var id: String = str(issued_quote.get("basket_id", ""))
	if not issued_quote.get("contents") is Array or basket_id(issued_quote["contents"]) != id:
		return {"ok": false, "failures": [{"index": -1, "code": "stale_basket_id"}]}
	# A sealed receipt is idempotent even after expiry, a later death or reload.
	if _state["receipts"].has(id):
		var first: Dictionary = _state["receipts"][id]
		if first["quote_hash"] != EraLedger.canonical(issued_quote).sha256_text():
			return {"ok": false, "failures": [{"index": -1, "code": "stale_basket_id"}]}
		return first.duplicate(true)
	if not _issued.has(id) or _seals.get(id) != EraLedger.canonical(issued_quote):
		return {"ok": false, "failures": [{"index": -1, "code": "unissued_or_modified_quote"}]}
	var failures: Array = issued_quote["failures"].duplicate(true)
	if now_ms() >= int(issued_quote["expires_at"]):
		failures.append({"index": -1, "code": "quote_expired"})
	# EXACT same public price function, not a second commit price implementation.
	var checked: Dictionary = quote(issued_quote["contents"])
	if EraLedger.canonical(checked) != EraLedger.canonical(issued_quote):
		failures.append({"index": -1, "code": "stale_basket_id"})
	if not failures.is_empty():
		return {"ok": false, "failures": failures}
	var candidate_luck := V1Luck.new()
	if not candidate_luck.restore(_luck.snapshot()):
		return {"ok": false, "failures": [{"index": -1, "code": "invalid_player_luck"}]}
	var next: Dictionary = _state.duplicate(true)
	var facts: Dictionary = authority()
	var draw_receipt: Dictionary = {}
	for line: Dictionary in issued_quote["contents"]:
		if line["kind"] == "draw":
			var draw: Dictionary = candidate_luck.draw(facts["body_id"], facts["era_id"], int(facts["seed"]))
			if draw.get("ok") != true:
				return {"ok": false, "failures": [{"index": -1, "code": "draw_admission_failed"}]}
			draw_receipt = draw.get("receipt", {})
		else:
			next["entitlements"].append(line.duplicate(true))
	# Prepare commit, then expiry, then debt application in the transaction image.
	# No live balance is touched until the single durable write succeeds.
	var spent: int = int(issued_quote["total"])
	var remainder: int = int(next["balance"]) - spent
	next["balance"] -= spent
	next["balance"] = 0
	next["debt"] = int(issued_quote["debtAfter"])
	next["version"] += 1
	var receipt: Dictionary = {"ok": true, "basket_id": id, "quote_hash": EraLedger.canonical(issued_quote).sha256_text(), "spent": spent, "expired": remainder, "debtAfter": next["debt"], "order": ["commit", "expire_remainder", "apply_debt"], "draw": draw_receipt}
	next["receipts"][id] = receipt.duplicate(true)
	next["audit"].append({"quote": issued_quote.duplicate(true), "receipt": receipt.duplicate(true)})
	var image: Dictionary = {"basket": next, "luck": candidate_luck.snapshot()}
	if _sink.is_valid() and _sink.call(image) != OK:
		return {"ok": false, "failures": [{"index": -1, "code": "atomic_write_failed"}]}
	_state = next # One live state adoption; failures above perform zero writes.
	_luck.restore(candidate_luck.snapshot())
	return receipt.duplicate(true)


func credit_provisional(packet: Dictionary) -> Dictionary:
	# Only a replay-verified frozen response from local or explicit manual source
	# may fund v1. Legacy fixed scores and pending transport cannot fund it.
	if not LocalLifeSettlement.verify(packet):
		return {"ok": false, "error": "unverified_local_settlement"}
	for funding: Dictionary in _state.get("fundings", []):
		if funding["packet"]["body_id"] == packet["body_id"]:
			return {"ok": funding["packet"] == packet, "provisional": true, "duplicate": true}
	if int(_state["balance"]) != 0:
		return {"ok": false, "error": "unspent_previous_settlement"}
	var next: Dictionary = _state.duplicate(true)
	# Settle debt FIRST. A positive award is never credited alongside old debt.
	# A negative award increases debt; zero leaves it unchanged. One durable image.
	var award: int = int(packet["award"])
	var old_debt: int = int(next["debt"])
	var repaid: int = mini(maxi(0, award), old_debt)
	next["debt"] = old_debt - repaid + maxi(0, -award)
	next["balance"] = maxi(0, award) - repaid
	if not next.has("fundings"):
		next["fundings"] = []
	next["fundings"].append({"before_version": next["version"], "packet": packet.duplicate(true)})
	if _sink.is_valid() and _sink.call({"basket": next, "luck": _luck.snapshot()}) != OK:
		return {"ok": false, "error": "atomic_write_failed"}
	_state = next
	return {"ok": true, "provisional": true, "balance": next["balance"], "debtAfter": next["debt"]}


func snapshot() -> Dictionary:
	return _state.duplicate(true)


func restore(value: Variant) -> bool:
	if not value is Dictionary or not value.size() in [7, 8] or value.get("schema") != 1 or not JudgeContract.whole(value.get("balance")) or int(value["balance"]) < 0 or not JudgeContract.whole(value.get("debt")) or int(value["debt"]) < 0 or not JudgeContract.whole(value.get("version")) or int(value["version"]) < 0 or not value.get("receipts") is Dictionary or not value.get("entitlements") is Array or not value.get("audit") is Array:
		return false
	if int(value["balance"]) > 0 and int(value["debt"]) > 0:
		return false
	if value["audit"].size() != int(value["version"]) or value["receipts"].size() != value["audit"].size():
		return false
	var fundings: Variant = value.get("fundings", [])
	if not fundings is Array or (value.size() == 8 and not value.has("fundings")):
		return false
	var funding_pos: int = 0
	for funding: Variant in fundings:
		if not funding is Dictionary or funding.size() != 2 or not funding.get("packet") is Dictionary or not JudgeContract.whole(funding.get("before_version")) or int(funding["before_version"]) < 0 or int(funding["before_version"]) > value["audit"].size():
			return false
	if not value["audit"].is_empty() or not fundings.is_empty():
		var replay_state: Dictionary = {}
		var replay_luck: Dictionary = {}
		for event: Variant in value["audit"]:
			if not event is Dictionary or event.size() != 2 or not event.get("quote") is Dictionary or not event.get("receipt") is Dictionary:
				return false
			var q: Dictionary = event["quote"]
			var r: Dictionary = event["receipt"]
			if not q.get("contents") is Array or q["contents"].is_empty() or not q.get("facts") is Dictionary or not q.get("luck_before") is Dictionary or not JudgeContract.whole(q.get("expires_at")) or not JudgeContract.whole(r.get("spent")) or int(r["spent"]) < 0 or not JudgeContract.whole(r.get("expired")) or int(r["expired"]) < 0 or not JudgeContract.whole(r.get("debtAfter")) or int(r["debtAfter"]) < 0:
				return false
			var luck := V1Luck.new()
			if not luck.restore(q["luck_before"]) or (not replay_luck.is_empty() and not _luck_extends(replay_luck, luck.snapshot())):
				return false
			var saved_facts: Dictionary = q["facts"]
			var issued_time: int = int(q["expires_at"]) - QUOTE_LIFETIME_MS
			var verifier := CreationBasket.new(luck, func() -> Dictionary: return saved_facts, Callable(), func() -> int: return issued_time)
			if replay_state.is_empty():
				replay_state = verifier.snapshot()
				if fundings.is_empty() or int(fundings[0]["before_version"]) > 0:
					replay_state["balance"] = int(r["spent"]) + int(r["expired"])
					replay_state["debt"] = int(r["debtAfter"])
			verifier._state = replay_state.duplicate(true)
			while funding_pos < fundings.size() and int(fundings[funding_pos]["before_version"]) == int(verifier._state["version"]):
				if verifier.credit_provisional(fundings[funding_pos]["packet"]).get("ok") != true:
					return false
				funding_pos += 1
			# Reuse the SAME quote function and commit planner during replay.
			var checked: Dictionary = verifier.quote(q["contents"])
			if EraLedger.canonical(checked) != EraLedger.canonical(q) or EraLedger.canonical(verifier.commit(checked)) != EraLedger.canonical(r):
				return false
			replay_state = verifier.snapshot()
			replay_luck = luck.snapshot()
		if replay_state.is_empty():
			replay_state = CreationBasket.new().snapshot()
		while funding_pos < fundings.size() and int(fundings[funding_pos]["before_version"]) == int(replay_state["version"]):
			var verifier := CreationBasket.new(_luck)
			verifier._state = replay_state.duplicate(true)
			if verifier.credit_provisional(fundings[funding_pos]["packet"]).get("ok") != true:
				return false
			replay_state = verifier.snapshot()
			funding_pos += 1
		if funding_pos != fundings.size():
			return false
		if not replay_luck.is_empty() and not _luck_extends(replay_luck, _luck.snapshot()):
			return false
		if EraLedger.canonical(replay_state) != EraLedger.canonical(value):
			return false
	_state = value.duplicate(true)
	_issued.clear()
	_seals.clear()
	return true


func refresh_quotes() -> void:
	# Explicit user refresh, never invoked by commit (expiry cannot self-renew).
	_issued.clear()
	_seals.clear()


static func _luck_extends(before: Dictionary, after: Dictionary) -> bool:
	var old: Array = before.get("commands", [])
	var newer: Array = after.get("commands", [])
	if newer.size() < old.size():
		return false
	for i in range(old.size()):
		if EraLedger.canonical(old[i]) != EraLedger.canonical(newer[i]):
			return false
	return true
