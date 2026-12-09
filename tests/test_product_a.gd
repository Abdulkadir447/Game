extends SceneTree
## Synthetic profiles/luck policies below are TEST FIXTURES, not authored game content.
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


func policy(numerator: int) -> Dictionary:
	return {"approved": true, "version": "TEST-ONLY", "selection": "uniform", "numerator": numerator, "denominator": 1, "skill_ids": ["test_original_skill"]}


func fixture(i: int, state: String = "draft") -> Dictionary:
	return {"id": "test_%04d" % i, "name": "Synthetic fixture %d" % i, "biography": "Test fixture only, not a finished human or game character.", "content_state": state, "position": [i, 0, 0]}


func _run() -> void:
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/rules/product_a.json"))
	check(spec["items"].size() == 12, "A1-A12 all have explicit implementation status")
	check(spec["rules_authority"] == "assets/rules/rulebook_v1.json", "approved v1 supersedes old prototype rules")
	check(spec["decisions"]["full_loop_requires_internet"], "required hosted Judge is not called fully offline")
	check(spec["decisions"]["human_visuals"].contains("not_runtime_replacements"), "CC0 sources are not finished realistic humans")
	check(spec["runtime_v1"]["actual_eligible_power_count"] == 8 and spec["runtime_v1"]["launch_pool_minimum"] == 40, "eight real powers admit playtest; forty remains launch minimum")
	for role: String in AcademyStart.ROLES:
		var start := AcademyStart.new(1)
		check(start.starts_on_campus(), "fresh body begins on campus " + role)
		check(not start.apply("enroll"), "enrollment requires chosen role " + role)
		check(start.apply("role:" + role), "role is available " + role)
		check(not start.apply("role:extra"), "cannot reroll selected role during same body " + role)
		check(start.apply("enroll") and start.membership == "enrolled", "voluntary enrollment " + role)
		check(start.apply("leave") and start.membership == "withdrawn", "voluntary withdrawal " + role)
		check(not start.apply("leave"), "withdrawal cannot be repeated " + role)
		check(AcademyStart.from_events(1, false, start.journal).membership == "withdrawn", "academy events replay " + role)
	var first := AcademyStart.new(1)
	check(first.apply("leave") and first.membership == "left", "can leave immediately before choosing role")
	check(first.apply("role:villain"), "leaving does not lock role selection")
	check(not first.apply("enroll"), "no implicit reenrollment after departure")
	var next := AcademyStart.new(2)
	check(next.apply("role:hero"), "new body can change role within same era")
	check(AcademyStart.new(1, true).starts_on_campus() == false, "old checkpoints retain village entry")
	check(AcademyStart.from_events(1, false, ["role:typo"]) == null, "invalid role rejected on load")
	check(AcademyStart.from_events(1, false, ["enroll"]) == null, "invalid enrollment ordering rejected")
	check(AcademyStart.from_events(1, null, []) == null, "partial save metadata rejected")
	var random := RandomNumberGenerator.new()
	random.seed = 73521
	var unknown := AcademyStart.new()
	unknown.apply("role:extra")
	var initial_state: int = random.state
	check(unknown.draw_extra(random).get("error") == "luck_unconfigured", "unconfigured luck does not grant anything")
	check(random.state == initial_state and unknown.journal.size() == 1, "unconfigured request consumes no roll and no attempt")
	var win_policy: Dictionary = policy(1)
	var extra := AcademyStart.new(1, false, win_policy)
	win_policy["numerator"] = 0
	extra.apply("role:extra")
	var draw: Dictionary = extra.draw_extra(random)
	check(draw["ok"] and draw["receipt"]["granted"] and draw["receipt"]["initial_tier"] == 1, "configured TEST draw grants only starting tier")
	initial_state = random.state
	check(extra.draw_extra(random) == draw and random.state == initial_state, "repeat request is idempotent, not another luck roll")
	check(extra.journal.size() == 2, "one role and one draw per body")
	var replay: AcademyStart = AcademyStart.from_events(1, false, extra.journal, policy(1))
	check(replay != null and replay.extra_luck_status() == "granted", "luck result replays without rerolling")
	check(AcademyStart.from_events(1, false, extra.journal, policy(0)) == null, "changed luck policy cannot silently rewrite saved result")
	var no_luck := AcademyStart.new(2, false, policy(0))
	no_luck.apply("role:extra")
	check(not no_luck.draw_extra(random)["receipt"]["granted"], "chance can fail, not a guaranteed extra reward")
	for role: String in ["hero", "villain"]:
		var other := AcademyStart.new(1, false, policy(1))
		other.apply("role:" + role)
		check(other.draw_extra(random).get("error") == "not_an_extra", "luck draw reserved for extras, purchases remain separate " + role)
	var invalid := policy(1)
	invalid["denominator"] = 0
	var bad := AcademyStart.new(1, false, invalid)
	bad.apply("role:extra")
	check(bad.draw_extra(random).get("error") == "luck_unconfigured", "invalid chance cannot become guaranteed power")

	var roster := CharacterRoster.new()
	for i in range(500):
		if not roster.register(fixture(i)):
			push_error("FAIL fixture registration")
	check(roster.report()["registered"] == 500, "500 persistent profile slots supported without 500 scene nodes")
	check(roster.report()["authored"] == 0 and not roster.report()["target_met"], "draft fixtures are not counted as authored residents")
	for i in range(500, 1500):
		roster.register(fixture(i))
	check(roster.report()["registered"] == 1500, "data layer expands beyond initial 500")
	var near: Array[String] = roster.nearby(Vector3.ZERO, 10000, 12)
	check(near.size() == 12 and near[0] == "test_0000" and near[11] == "test_0011", "explicit test budget selects nearest identities deterministically")
	check(roster.nearby(Vector3.ZERO, 2.0, 12).size() == 3, "radius restricts selected identities")
	check(roster.nearby(Vector3.ZERO, 10000, 0).is_empty(), "no implicit inference budget")
	check(roster.remember("test_0000", "A witnessed test fact."), "character memory exists outside a model")
	roster.nearby(Vector3(1000, 0, 0), 10, 4)
	check(roster.memories("test_0000").size() == 1, "sleeping/out-of-range identity does not lose memory")
	check(roster.move("test_0000", Vector3(5000, 0, 0)), "authoritative live position can update")
	check(roster.nearby(Vector3.ZERO, 2, 2)[0] == "test_0001", "selector uses updated positions")
	var detached: Dictionary = roster.profile("test_0000")
	detached["name"] = "mutated"
	check(roster.profile("test_0000")["name"] != "mutated", "profile export is copy-safe")
	check(not roster.register(fixture(0)), "duplicate identity rejected")
	var invalid_profile: Dictionary = fixture(2000)
	invalid_profile["position"] = [NAN, 0, 0]
	check(not roster.register(invalid_profile), "non-finite profile positions rejected")
	var path: String = "user://edenvale_test_product_a_roster.json"
	check(roster.save_to(path) == OK, "roster writes separate atomic snapshot")
	var restored := CharacterRoster.new()
	check(restored.load_from(path) and restored.report()["registered"] == 1500 and restored.memories("test_0000").size() == 1, "identity and memory survive save/load")
	var corrupt: Dictionary = roster.snapshot()
	corrupt["memories"].erase("test_0000")
	check(not restored.restore(corrupt) and restored.report()["registered"] == 1500, "invalid roster load is atomic")
	DirAccess.remove_absolute(path)
	print("Product A: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
