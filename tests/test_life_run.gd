extends SceneTree
## Pure deterministic rulebook/save tests; no UI, network or random model output.
var failed: int = 0
var passed: int = 0
const TEMP: String = "user://ash_echo_model_test.cfg"


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, text: String) -> void:
	if value:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: " + text)


func _run() -> void:
	var good := LifeRun.new()
	check(not good.apply("beacon"), "achievement requires preparation")
	check(good.apply("talk:mira"), "first NPC contact recorded")
	var first: String = good.npc_line("mira")
	good.apply("talk:tavi")
	good.apply("talk:orin")
	check(first != good.npc_line("tavi") and first != good.npc_line("orin"), "three distinct authored voices")
	check(good.apply("share"), "share food accepted")
	check(not good.apply("steal") and not good.apply("share"), "cache cannot score twice")
	check(good.npc_line("mira").contains("remember"), "same-life memory callback")
	good.apply("equip")
	good.apply("study")
	check(not good.apply("study"), "same research cannot score twice")
	check(good.apply("beacon"), "prepared achievement succeeds")
	check(good.era == 1, "achievement alone cannot advance era")
	check(not good.apply("beacon"), "beacon cannot score twice")
	for i in range(3):
		check(good.apply("guard"), "warden reward accepted")
	check(not good.apply("guard"), "warden rewards capped at three")
	good.apply("die")
	check(good.score == 13, "3 share + 2 research + 5 beacon + 3 wardens")
	check(not good.apply("share"), "dead player cannot act")
	check(good.apply("buy_power"), "can buy cheat at judgment")
	check(not good.apply("buy_power"), "cheat cannot be bought twice")
	check(good.balance() == 11, "cheat cost deducted immediately")
	check(good.apply("body:noble"), "affordable body chosen")
	check(good.era == 2 and good.life == 2, "death plus achievement advances era")
	check(good.score == 0 and good.balance() == 0, "positive leftover expires")
	check(good.previous["body_cost"] == 7 and good.previous["purchases"] == 2 and good.previous["expired"] == 4, "body purchase and exact expired remainder recorded")
	check(good.body == "noble" and good.health == 4 and good.power_owned, "background and cheat applied")
	check(good.legacy_beacon and not good.beacon_lit, "world beacon persists, reward not reissued")
	check(not good.apply("steal"), "new body cannot farm used world cache")
	check(not good.apply("beacon"), "new life cannot farm beacon")
	check(not good.apply("rest"), "full health cannot over-heal")
	good.apply("talk:mira")
	check(good.remembered and good.completed, "new life NPC encounter completes loop")
	check(good.npc_line("mira").contains("don't know you") and good.npc_line("mira").contains("shared"), "NPC remembers deeds but not soul")
	for i in range(3):
		check(good.apply("pulse"), "finite charge can be spent")
	check(not good.apply("pulse") and good.energy == 0, "power cannot exceed charge budget")
	good.pulse_cooldown = 4.25
	check(good.save_to(TEMP) == OK, "save succeeds")
	var restored := LifeRun.new()
	check(restored.load_from(TEMP), "save restores")
	check(restored.journal == good.journal and restored.body == good.body and restored.energy == 0, "event replay restores facts and charges")
	check(restored.pulse_cooldown == 4.25, "cooldown survives reload")
	var bad := ConfigFile.new()
	bad.set_value("run", "version", 1)
	bad.set_value("run", "journal", ["body:noble"])
	bad.set_value("run", "pulse_cooldown", 0.0)
	bad.save(TEMP)
	var before: Array[String] = restored.journal.duplicate()
	check(not restored.load_from(TEMP) and restored.journal == before, "invalid event ordering rejected without mutation")
	bad.set_value("run", "journal", [])
	bad.set_value("run", "pulse_cooldown", -1.0)
	bad.save(TEMP)
	check(not restored.load_from(TEMP), "negative cooldown rejected")
	bad.set_value("run", "version", 99)
	bad.save(TEMP)
	check(not restored.load_from(TEMP), "future schema rejected")

	var negative := LifeRun.new()
	negative.apply("steal")
	negative.apply("die")
	check(negative.score == -4 and negative.balance() == 0, "negative judgment supported")
	check(not negative.apply("body:noble") and not negative.apply("buy_power"), "cannot overspend")
	check(not negative.apply("body:unknown"), "unknown body rejected")
	check(negative.apply("body:wanderer"), "debt never softlocks reincarnation")
	check(negative.debt == -4 and negative.era == 1, "debt carries, failed achievement stays in same era")
	negative.apply("talk:mira")
	check(negative.npc_line("mira").contains("stranger") and negative.npc_line("mira").contains("robbed"), "negative world memory does not identify soul")
	check(not negative.power_owned, "unbought cheat not granted next life")
	negative.apply("die")
	check(negative.score == -2 and negative.pending_debt() == -6, "empty-life farming increases debt")
	negative.apply("body:wanderer")
	check(negative.debt == -6 and negative.life == 3, "multiple reincarnations work")

	var same_era := LifeRun.new()
	same_era.apply("study")
	same_era.apply("die")
	same_era.apply("body:wanderer")
	check(not same_era.apply("study"), "research cannot be farmed by dying in same era")
	var hurt := LifeRun.new()
	for i in range(3):
		hurt.apply("hit")
	check(hurt.phase == "judgment" and hurt.health == 0, "actual damage can cause death")
	check(not hurt.apply("hit"), "dead player cannot take repeated damage")
	bad = ConfigFile.new()
	bad.set_value("run", "version", 1)
	bad.save(TEMP)
	check(not restored.load_from(TEMP), "missing journal/cooldown rejected without engine error")
	bad.set_value("run", "version", true)
	bad.set_value("run", "journal", [])
	bad.set_value("run", "pulse_cooldown", 0.0)
	bad.save(TEMP)
	check(not restored.load_from(TEMP), "boolean is not a schema number")
	check(negative.cache_legacy == "steal", "original world deed survives more than one reincarnation")
	DirAccess.remove_absolute(TEMP)
	print("LifeRun: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
