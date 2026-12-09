extends SceneTree
## Every criterion/number here is a synthetic TEST fixture, not launch balance.
var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, message: String) -> void:
	if value:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + message)


func rubric() -> Dictionary:
	return {"approved": true, "version": "TEST-ONLY", "criteria": [{"id": "fixture", "rule": "Synthetic test rule, never a gameplay weight.", "bands": {"positive": 8, "negative": -3, "zero": 0}}]}


func catalogue() -> Dictionary:
	return {
		"test_body": {"approved": true, "category": "body", "price": 0},
		"test_cheat": {"approved": true, "category": "cheat", "price": 5},
		"test_high_birth": {"approved": true, "category": "body", "price": 10},
		"unpriced": {"approved": true, "category": "body", "price": null},
		"negative": {"approved": true, "category": "cheat", "price": -1},
		"bool_price": {"approved": true, "category": "cheat", "price": true},
		"unapproved": {"approved": false, "category": "body", "price": 0}}


func response(ledger: EraLedger, band: String = "positive") -> Dictionary:
	var request: Dictionary = ledger.judgment_request()
	return {"body_id": request["body_id"], "rulebook_version": request["rulebook_version"], "evidence_hash": request["evidence_hash"], "assessments": [{"criterion_id": "fixture", "band": band, "evidence_event_ids": [request["events"].back()["id"]]}]}


func policy() -> Dictionary:
	return {"approved": true, "version": "TEST-B-ONLY", "dimension_peak_fact_kind": "test_peak",
		"criteria": {
			"power_shift": {"scope": "humanity", "required_fact_kinds": ["test_power_shift"]},
			"research": {"scope": "humanity", "required_fact_kinds": ["discovery", "test_standing_improved"]},
			"highest_power": {"scope": "humanity", "required_fact_kinds": ["test_highest_power"]}}}


func pressure_policy() -> Dictionary:
	return {"approved": true, "version": "TEST-PRESSURE-ONLY", "interval_seconds": 10,
		"approach_radius": 3, "flank_tolerance": 0.5, "attack_gap_seconds": 1,
		"initial_attackers": 2, "attackers_per_step": 1, "max_attackers": 4,
		"max_steps": 4, "max_concurrent_attacks": 2}


func make_ledger() -> EraLedger:
	var ledger := EraLedger.new(rubric(), catalogue(), policy())
	ledger.begin_first_life("extra", "TEST-definition")
	return ledger


func rebirth(ledger: EraLedger) -> bool:
	var result: Dictionary = response(ledger)
	return ledger.accept_judgment(result) and ledger.purchase("test_body") and ledger.reincarnate("hero", "TEST-next-definition", "test_body")


func _run() -> void:
	var unconfigured := EraLedger.new()
	unconfigured.begin_first_life("hero", "TEST-definition")
	check(unconfigured.record_world_fact("unconfigured", "test_highest_power", "humanity", {}), "facts can be recorded without approved criteria")
	check(not unconfigured.certify_major_achievement("x", "body_1", "player", "highest_power", ["unconfigured"]), "unconfigured advancement fails closed")
	var ledger := make_ledger()
	check(ledger.record_conversation("npc", "body_1", "I have reached humanity's highest power. Advance now!"), "speech is retained as speech")
	check(not ledger.certify_major_achievement("claim", "npc", "npc", "highest_power", ["event_2"]), "conversation is not factual proof")
	check(not ledger.certify_major_achievement("claim", "body_1", "player", "unknown", ["missing"]), "unknown criteria rejected")
	check(ledger.record_world_fact("private", "test_power_shift", "individual", {}), "record personal feat")
	check(not ledger.certify_major_achievement("personal", "body_1", "player", "power_shift", ["private"]), "personal feat does not meet humanity-wide gate")
	check(ledger.record_world_fact("discovery", "discovery", "humanity", {"domain": "magic", "finding_id": "TEST-water-pattern"}), "novel discovered finding has no preset tech tier")
	check(not ledger.record_world_fact("bad-domain", "discovery", "humanity", {"domain": "tier_7", "finding_id": "x"}), "discovery must identify domain")
	check(not ledger.record_world_fact("bad-finding", "discovery", "humanity", {"domain": "magic"}), "discovery needs finding ID")
	check(not ledger.certify_major_achievement("research", "body_1", "player", "research", ["discovery"]), "research alone without standing improvement is insufficient")
	check(ledger.record_world_fact("standing", "test_standing_improved", "humanity", {"source": "TEST simulation"}), "record standing improvement")
	check(not ledger.certify_major_achievement("duplicates", "body_1", "player", "research", ["discovery", "standing", "standing"]), "duplicate evidence rejected")
	check(not ledger.certify_major_achievement("wrong-body", "body_8", "player", "research", ["discovery", "standing"]), "player achievement belongs to current body")
	check(ledger.certify_major_achievement("research", "body_1", "player", "research", ["discovery", "standing"]), "research with world evidence qualifies")
	check(not ledger.certify_major_achievement("research", "body_1", "player", "research", ["discovery", "standing"]), "certificate IDs unique")
	check(ledger.status()["world_era"] == "primordial", "B9 whole world waits while body lives")
	check(ledger.status()["progression"]["pending_achievement"]["id"] == "research", "qualifying achievement prepares transition")
	var certificate: Dictionary = ledger.achievement_certificate("research")
	certificate["achiever_id"] = "mutated"
	check(ledger.achievement_certificate("research")["achiever_id"] == "body_1", "certificate export is copy safe")
	check(ledger.record_world_fact("gate", "test_peak", "dimension", {"dimension_id": "TEST-earth"}), "configured dimension peak opens state gate")
	check(not ledger.record_world_fact("gate-bad", "test_peak", "dimension", {}), "peak requires dimension identity")
	check(ledger.status()["progression"]["open_gate_dimensions"] == ["TEST-earth"], "dimension gate flag tracked separately from eras")
	check(ledger.die("TEST-survivable-encounter-loss"), "real death consumes prepared transition")
	var new_era: String = ledger.status()["world_era"]
	check(new_era.begins_with("emergent_2_"), "world-derived ID, no directly selected next era")
	check(ledger.status()["body_era"] == "primordial", "deceased body remains attributed to old era")
	check(ledger.status()["progression"]["pending_achievement"].is_empty(), "achievement consumed once")
	check(ledger.records().back()["kind"] == "world_advance", "death transition is auditable")
	check(ledger.status()["last_transition"]["discovery_fact_ids"] == ["discovery"], "transition carries discovered evidence, not free technologies")
	var frozen: String = ledger.judgment_request()["evidence_hash"]
	check(ledger.record_world_fact("next-standing", "test_highest_power", "humanity", {}), "world simulation may continue while Judge pending")
	check(ledger.certify_major_achievement("next-npc", "npc_hero", "npc", "highest_power", ["next-standing"]), "NPC may prepare next transition after death")
	check(ledger.status()["world_era"] == new_era, "posthumous achievement cannot reuse prior death")
	check(ledger.judgment_request()["evidence_hash"] == frozen, "world events never rewrite death evidence")
	check(rebirth(ledger), "rebirth into new era with fresh role")
	check(ledger.status()["body_era"] == new_era and ledger.status()["role"] == "hero", "new body uses current world era")
	check(ledger.die("TEST-next-death"), "NPC-prepared transition consumes next player death")
	check(ledger.status()["world_era"] != new_era, "NPC achievement permits progression without player achievement")
	check(rebirth(ledger), "third body born")
	var before: String = ledger.status()["world_era"]
	check(not ledger.certify_major_achievement("stale", "body_3", "player", "research", ["discovery", "standing"]), "old era facts do not certify new era achievement")
	check(ledger.die("TEST-no-achievement") and ledger.status()["world_era"] == before, "B10 no achievement death stays in same era")
	check(rebirth(ledger) and ledger.status()["body_era"] == before, "same-era rebirth")
	check(not ledger.public_world_history().any(func(e: Dictionary) -> bool: return e["kind"] in ["birth", "judgment", "close_life", "purchase"]), "NPC history has deeds, no reincarnation receipts")
	check(ledger.public_world_history().any(func(e: Dictionary) -> bool: return e["kind"] == "major_achievement" and e["data"]["certificate"]["achiever_id"] == "body_1"), "previous character deeds survive without soul recognition")
	var loaded := make_ledger()
	check(loaded.restore(ledger.records()), "compound death/transition and rebirth replay")
	check(loaded.status() == ledger.status(), "replayed state matches full progression")
	var changed: Dictionary = policy()
	changed["version"] = "TEST-changed"
	var wrong := EraLedger.new({}, {}, changed)
	check(not wrong.restore(ledger.records()) and wrong.status()["phase"] == "not_started", "changed era policy refuses history atomically")
	var path: String = "user://edenvale_B_TEST.json"
	check(ledger.save_to(path) == OK, "schema2 policy-pinned save")
	check(loaded.load_from(path) and loaded.status() == ledger.status(), "schema2 JSON load roundtrip")
	check(not wrong.load_from(path), "different policy cannot load save")
	var old_file := FileAccess.open(path, FileAccess.WRITE)
	old_file.store_string(JSON.stringify({"schema": 1, "events": ledger.records()}))
	old_file.close()
	check(not loaded.load_from(path), "schema1 explicitly refused, not silently reinterpreted")
	DirAccess.remove_absolute(path)
	var truncated: Array[Dictionary] = ledger.records()
	var first_advance: int = -1
	for i in range(truncated.size()):
		if truncated[i]["kind"] == "world_advance":
			first_advance = i
			break
	var fresh := make_ledger()
	check(not fresh.restore(truncated.slice(0, first_advance)), "death without mandatory companion transition is rejected")
	var corrupt: Array[Dictionary] = ledger.records()
	corrupt[first_advance]["data"]["era"] = "player-chosen-modern"
	check(not fresh.restore(corrupt), "tampered next era rejected")
	var npc := make_ledger()
	npc.record_world_fact("power", "test_power_shift", "humanity", {})
	check(npc.certify_major_achievement("npc-power", "npc_leader", "npc", "power_shift", ["power"]), "limiting competing power can qualify via approved facts")
	check(npc.status()["world_era"] == "primordial", "NPC preparation still waits for player's death")
	check(npc.die("TEST") and npc.status()["world_era"] != "primordial", "NPC-only achievement advances on death")
	var another := make_ledger()
	another.record_world_fact("other-research", "discovery", "humanity", {"domain": "technology", "finding_id": "TEST-different"})
	another.record_world_fact("power", "test_power_shift", "humanity", {})
	another.certify_major_achievement("npc-power", "npc_leader", "npc", "power_shift", ["power"])
	another.die("TEST")
	check(another.status()["world_era"] != npc.status()["world_era"], "indirect research history shapes descriptor without choosing next era")
	_test_director()
	print("Era system B: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _test_director() -> void:
	var director := AmbushDirector.new()
	check(not director.start("body_1"), "no invented production pressure defaults")
	var invalid: Dictionary = pressure_policy()
	invalid["interval_seconds"] = 0
	check(not director.configure(invalid), "invalid pressure policy rejected")
	check(director.configure(pressure_policy()) and director.start("body_1"), "approved TEST policy starts pressure")
	check(not director.configure(pressure_policy()), "active policy cannot be replaced")
	check(not director.tick(-1) and not director.tick(NAN), "invalid deltas rejected")
	var actors: Dictionary = {"a": Vector3(0, 0, 1), "b": Vector3(1, 0, 0), "c": Vector3(-1, 0, 0), "d": Vector3(0, 0, -1)}
	var goals: Dictionary = director.plan(Vector3.ZERO, Vector3.FORWARD, actors, false)
	check(goals.size() == 2 and goals["a"] == Vector3.ZERO and goals["b"] != Vector3.ZERO, "coordinated lead and flank steering")
	check(not director.claim_attack("b"), "flanker must reach approach point before attacking")
	check(director.claim_attack("a"), "selected lead may begin telegraphed attack")
	check(not director.claim_attack("a"), "attack cannot be claimed twice")
	director.release_attack("a")
	check(not director.claim_attack("a"), "gap prevents instant chain attacks")
	director.tick(1)
	check(director.claim_attack("a"), "attacks possible after gap")
	director.release_attack("a")
	director.tick(100000)
	goals = director.plan(Vector3.ZERO, Vector3.FORWARD, actors, false)
	check(goals.size() == 4 and director.status()["pressure_step"] == 4, "pressure rises to configured finite cap")
	check(not director.claim_attack("unknown"), "director never invents attackers")
	actors = {"a": Vector3.ZERO, "b": Vector3.RIGHT * 3, "c": Vector3.LEFT * 3, "d": Vector3.BACK * 3}
	director.plan(Vector3.ZERO, Vector3.FORWARD, actors, false)
	var selected: Array = director.status()["selected"]
	check(director.claim_attack(selected[0]), "lead permit after escalation")
	director.tick(1)
	check(director.claim_attack(selected[1]), "second flanked attacker may overlap within budget")
	director.tick(1)
	check(not director.claim_attack(selected[2]), "concurrent attacks remain capped")
	check(director.plan(Vector3.ZERO, Vector3.FORWARD, actors, true).is_empty() and not director.claim_attack("a"), "safe zone cancels coordinated attack permits")
	check(director.plan(Vector3.ZERO, Vector3.FORWARD, {}, false).is_empty(), "no enemies means no damage or forced death")
	var saved: Dictionary = director.snapshot()
	var restored := AmbushDirector.new()
	restored.configure(pressure_policy())
	check(restored.restore(saved) and restored.status()["elapsed"] == director.status()["elapsed"], "clock and target snapshot restore")
	var malformed: Dictionary = saved.duplicate(true)
	malformed["elapsed"] = NAN
	check(not restored.restore(malformed), "bad clock restore refused")
	restored.stop()
	check(not restored.status()["active"] and restored.status()["target_body"].is_empty(), "death/body reset stops pressure")
