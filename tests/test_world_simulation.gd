extends SceneTree
## Explicit prototype sandbox values, not approved production achievement/economy rules.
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


func _run() -> void:
	var world := WorldSimulation.new()
	check(world.status()["prototype_only"], "sandbox is explicitly marked prototype")
	check(world.status()["agents"].size() == 7, "seven real adult workers, not synthetic 500-person claim")
	check(not world.status()["agents"].has("Nia") and not world.status()["agents"].has("Ben"), "children are not assigned labour or research")
	check(world.status()["era_id"] == "primordial", "starts in initial world condition")
	check(world.player_experiment("fibre", "herb", "weave"), "player can manually combine materials")
	check(world.player_experiment("stone", "stone", "shape"), "same-material experiment consumes two units")
	check(world.player_experiment("crystal", "crystal", "attune"), "resonant experiment creates a magical property result")
	check(not world.player_experiment("herb", "fibre", "weave"), "commutative recipe prevents duplicate discovery farming")
	check(not world.player_experiment("invent_money", "fibre", "weave"), "unknown material rejected")
	check(not world.player_experiment("stone", "herb", "give_faith"), "unknown operation rejected")
	check(world.status()["stock"]["stone"] == 3, "experiments consume actual stock")
	check(world.status()["findings"]["fibre+herb/weave"]["effect"] == "cultivation", "material properties determine effect, not era tier")
	check(world.status()["findings"]["crystal+crystal/attune"]["domain"] == "magic", "resonance can produce magic without hidden tech level")
	check(world.status()["progression"]["pending_achievement"].is_empty(), "discovery without adoption/improved standing is insufficient")
	world.step()
	check(not world.status()["settlements"]["linden"]["adopted"].is_empty(), "NPCs adopt useful discoveries using real resources")
	var prepared: Dictionary = world.pressure_achievement()
	check(prepared.get("achiever_kind") == "player" and prepared.get("achiever_id") == "body_1", "player's adopted research can prepare achievement")
	check(world.status()["human_power"] > 9, "adopted ward/shelter has actual world power effect")
	check(world.status()["era_id"] == "primordial", "achievement does not advance world while body lives")
	world.step()
	world.step()
	check(world.player_gather("food"), "manual fieldwork remains possible")
	check(world.events().back()["data"]["amount"] > 4, "adopted cultivation improves real harvest output")
	check(world.player_gather("timber") and world.player_gather("stone") and world.player_gather("herb"), "remaining manual daily work accepted")
	var before_reject: Dictionary = world.snapshot()
	check(not world.player_gather("fibre"), "work budget prevents immediate infinite resource spam")
	check(world.snapshot() == before_reject, "rejected actions cannot mutate history or resources")
	var era: String = world.status()["era_id"]
	check(world.player_death("TEST-loss"), "death recorded from trusted lifecycle")
	check(world.status()["era_id"] != era and world.status()["era_number"] == 2, "prepared achievement consumes player death")
	check(world.status()["era_name"].contains("Naming pending"), "no fake Judge-generated name")
	check(not world.player_death("duplicate") and not world.player_gather("food"), "dead body cannot die twice or work")
	check(not world.begin_body(3) and world.begin_body(2), "new body is sequential, not a reset")
	var current: String = world.status()["era_id"]
	check(world.player_death("TEST-no-achievement") and world.status()["era_id"] == current, "death without new achievement stays in same era")
	check(world.begin_body(3), "same-era new body supported")
	var memories: Array = world.status()["agents"]["Orin"]["memories"]
	check(memories.any(func(text: String) -> bool: return text.contains("body_1 discovered")), "NPC retains previous character's specific deed")
	check(not memories.any(func(text: String) -> bool: return text.contains("body_3") or text.contains("soul")), "new body's hidden identity never substituted into old deeds")
	var json_snapshot: Variant = JSON.parse_string(JSON.stringify(world.snapshot()))
	var restored: WorldSimulation = WorldSimulation.from_snapshot(json_snapshot)
	check(restored != null and restored.status() == world.status(), "JSON save replays full world state")
	check(restored != null and restored.events() == world.events(), "replay reconstructs actual history, not just counters")
	var detached: Dictionary = world.status()
	detached["stock"]["food"] = -999
	check(world.status()["stock"]["food"] >= 0, "status exports cannot mutate authoritative world")
	var bad: Dictionary = world.snapshot()
	bad["rules_hash"] = "different rules"
	check(WorldSimulation.from_snapshot(bad) == null, "rules mismatch requires explicit migration")
	bad = world.snapshot()
	bad["commands"].append({"kind": "set_era", "era": "modern"})
	check(WorldSimulation.from_snapshot(bad) == null, "no direct era selection even on replay")
	bad = world.snapshot()
	bad["commands"][0]["extra"] = "ignore rules"
	check(WorldSimulation.from_snapshot(bad) == null, "unexpected command fields rejected")
	bad = world.snapshot()
	bad["state_hash"] = "forged"
	check(WorldSimulation.from_snapshot(bad) == null, "state inconsistency rejected")
	_test_autonomy()
	print("World simulation: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _test_autonomy() -> void:
	var first := WorldSimulation.new(100)
	var same := WorldSimulation.new(100)
	var other := WorldSimulation.new(200)
	for _day in range(100):
		first.step()
		same.step()
		other.step()
	check(first.snapshot() == same.snapshot(), "seeded NPC simulation is reproducible")
	check(first.status()["findings"] != other.status()["findings"], "different world seeds change research history")
	check(first.status()["findings"].size() > 0, "NPCs discover without player research")
	check(first.status()["settlements"].size() > 1, "NPC builder founds community after resource accumulation")
	check(not first.pressure_achievement().is_empty(), "NPC achievements emerge from simulated actions")
	check(first.pressure_achievement().get("achiever_kind") == "npc", "waiting player need not be main achiever")
	check(first.status()["era_id"] == "primordial" and first.status()["body_alive"], "100 days never force player death or era jump")
	check(first.events().any(func(event: Dictionary) -> bool: return event["kind"] == "tribute"), "stronger rival extracts actual food tribute")
	check(first.events().any(func(event: Dictionary) -> bool: return event["kind"] == "food_consumed"), "population consumes actual food")
	for resource: String in first.status()["stock"]:
		check(first.status()["stock"][resource] >= 0, "resource stock nonnegative: " + resource)
	for site: String in first.status()["nodes"]:
		for resource: String in first.status()["nodes"][site]:
			var amount: int = first.status()["nodes"][site][resource]
			check(amount >= 0 and amount <= 40, "resource depletion/regrowth bounded: " + site + "/" + resource)
	var copy: WorldSimulation = WorldSimulation.from_snapshot(first.snapshot())
	check(copy != null and copy.snapshot() == first.snapshot(), "long autonomous history roundtrip")
	first.step()
	if copy != null:
		copy.step()
	check(copy != null and copy.snapshot() == first.snapshot(), "future RNG continuation preserved by replay")
	check(first.player_death("TEST-waiting-player"), "waiting player can eventually die")
	check(first.status()["era_number"] == 2, "NPC-only progression opens on player death")
	var prior: String = first.status()["era_id"]
	for _i in range(3):
		first.step()
	check(first.status()["era_id"] == prior, "world events after death cannot reuse same death gate")
