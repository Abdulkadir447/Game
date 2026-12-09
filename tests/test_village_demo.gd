extends SceneTree
## Real-engine tests. Use a real Compatibility renderer/Xvfb, not dummy headless 3D.
var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + message)


func frames(count: int = 2) -> void:
	for i in range(count):
		await physics_frame


func _run() -> void:
	var model := FirstHunt.new()
	check(not model.apply("report"), "cannot claim an unearned reward")
	check(model.apply("accept"), "contract accepts")
	check(not model.apply("accept"), "accept is idempotent")
	check(not model.apply("defeat:fake"), "unknown encounter rejected")
	for id: String in FirstHunt.ENCOUNTERS:
		check(model.apply("defeat:" + id), "unique kill accepted " + id)
		check(not model.apply("defeat:" + id), "duplicate kill rejected " + id)
	check(model.complete() and model.apply("report"), "four clearings permit report")
	check(model.coins == 12 and not model.apply("report"), "reward exactly once")
	check(FirstHunt.from_events(Array(model.journal)).coins == 12, "hunt replays deterministically")
	check(FirstHunt.from_events(["report"]) == null, "tampered journal rejected")
	check(FirstHunt.from_events(123) == null, "invalid journal type rejected")
	var life := LifeRun.new()
	life.apply("forest_hit")
	life.apply("forest_hit")
	life.apply("forest_hit")
	check(life.phase == "judgment" and life.death_reason == "Fell in Bramblewood", "forest death reaches truthful judgment")
	check(life.apply("body:wanderer") and life.life == 2, "zero-cost body remains available")
	var packed: PackedScene = load("res://scenes/VillageDemo.tscn") as PackedScene
	var room = packed.instantiate()
	room.persistence = false
	root.add_child(room)
	await frames(5)
	check(room.paused and room.panel.visible, "demo opens with readable briefing")
	check(room.villagers.size() == 9, "nine named villagers")

	check(room.player.position.distance_to(room.ACADEMY_SPAWN) < 0.5, "new body starts in academy courtyard")
	check(room.nearest() == "Academy", "academy sign is interactable at spawn")
	check(room.has_node("AcademyExterior"), "academy has a real supplied exterior mesh")
	check(room.academy_start.role.is_empty(), "role is chosen, not assumed from a past life")
	check(room.population.report()["authored"] == 9 and not room.population.report()["target_met"], "real population count is honest, not padded to 500")
	room.choose("start_role:villain")
	check(room.academy_start.role == "villain", "villain available at creation UI")
	room.choose("academy_enroll")
	check(not room.paused and room.academy_start.membership == "enrolled" and room.run.score == 0, "optional enrollment gives no automatic Faith")
	room.choose("academy_leave")
	check(room.academy_start.membership == "withdrawn" and room.hunt.coins == 0, "withdrawal has no coin penalty")
	# Explicit TEST reset of the creation fixture, not a playable same-body role change.
	room.academy_start = AcademyStart.new(room.run.life)
	room.character_creator = CharacterCreator.new(room.run.life)
	room.choose("start_role:extra")
	check(room.academy_start.extra_luck_status() == "awaiting_approved_chance_and_skill_pool", "extra luck not invented or confused with starter Echo")
	room.choose("academy_leave")
	check(room.academy_start.membership == "left", "may leave without enrolling")


	check(room.world_builder.forest.tree_count >= 1000, "dense supplied forest is actually instantiated")
	check(room.world_builder.forest.batch_count < 180, "forest is batched, not one draw node per tree")
	check(room.world_builder.house_count == 12, "ten village cottages and two camp huts")

	check(room.world_builder.archive_prop_count == 26, "original 24 supplied props plus two simulation workstations")
	check(room.sword_pivot.get_child_count() == 1 and room.sword_pivot.has_node("SuppliedSword"), "supplied sword replaces all old block sword geometry")
	var sword_bounds: AABB = SuppliedArt.bounds(room.sword_pivot.get_node("SuppliedSword"))
	check(sword_bounds.size.y > 0.85 and sword_bounds.size.y < 0.96, "held sword is meter-scale, not source centimeters")
	check(sword_bounds.position.y < 0 and sword_bounds.end.y > 0.65, "sword pivot lies inside the grip, blade points up")
	var cottage: Node3D = room.get_node("SuppliedCottage1") as Node3D
	check(cottage != null and cottage.has_node("SolidFootprint"), "supplied cottage keeps simple interior collision")
	var cottage_bounds: AABB = SuppliedArt.bounds(cottage)
	check(cottage_bounds.size.y > 4.0 and cottage_bounds.size.y < 6.2, "supplied cottage transform is baked and grounded at usable scale")

	var tree_at: Vector3 = room.world_builder.layout.tree_positions[0]
	var probe := SphereShape3D.new()
	probe.radius = 0.22
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.collision_mask = 1
	query.exclude = [room.player.get_rid()]
	query.transform.origin = tree_at + Vector3.UP
	check(not room.get_world_3d().direct_space_state.intersect_shape(query).is_empty(), "dense tree trunks have real collision")
	var trails_open: bool = true
	for route: Dictionary in room.world_builder.layout.routes:
		if route["name"] in ["Village lanes", "South cottages", "Field lane"]:
			continue
		var route_points: Array[Vector2] = route["points"]
		for i in range(0, route_points.size(), 9):
			var at: Vector2 = route_points[i]
			if at.y > -22 or at.y < -90:
				continue
			query.transform.origin = Vector3(at.x, 1.0, at.y)
			trails_open = trails_open and room.get_world_3d().direct_space_state.intersect_shape(query).is_empty()
	check(trails_open, "sampled forest footpaths have no blocking colliders")

	var children: int = 0
	var elders: int = 0
	for actor: DemoActor in room.villagers:
		if actor.kind == "child":
			children += 1
			check(actor.model.scale.x < 0.8 and actor.route.size() == 4, "child scale and safe play route")
		if actor.kind == "elder":
			elders += 1
		for clip: String in ["idle", "walk", "attack", "hit", "defeat"]:
			check(actor.animator.has_animation("edenvale/" + clip), actor.actor_name + " has joint clip " + clip)
	check(children == 2 and elders == 2, "children and elders represented")
	check(room.enemies.size() == 4, "four authored beginner encounters")
	check(is_equal_approx(room.enemies[0].supplied_model.rotation.y, PI), "source +Z creature front is mapped to controller -Z")
	check(room.run.armed and room.run.score == 0, "starter blade without unearned Faith")
	check(room.camera.get_parent() == room.player, "first-person camera retained")
	check(room.view_animator.has_animation("slash") and room.view_animator.has_animation("backhand"), "two full arm/wrist sword clips")
	room.close_menu()
	var child: DemoActor = room.villagers[5]
	var origin: Vector3 = child.position
	await frames(75)
	check(child.position.distance_to(origin) > 0.2, "children actually move, not static props")
	check(child.skeleton != null and child.skeleton.get_bone_count() == 15, "supplied human has a real fitted skeleton")
	var bone: int = child.skeleton.find_bone("UpperArmL")
	child.animator.play("edenvale/walk")
	child.animator.seek(0.25, true)
	child.animator.advance(0)
	var first_rotation: Quaternion = child.skeleton.get_bone_pose_rotation(bone)
	child.animator.seek(0.75, true)
	child.animator.advance(0)
	check(first_rotation.angle_to(child.skeleton.get_bone_pose_rotation(bone)) > 0.1, "walk clip changes skinned arm bone")
	room.pause_menu()
	origin = child.position
	await frames(10)
	check(child.position == origin, "pause freezes NPC simulation")
	room.close_menu()
	room.hunt.apply("accept")
	var enemy: DemoActor = room.enemies[0]
	room.player.position = Vector3(-3, 0.1, -28.8)
	room.player.rotation = Vector3.ZERO
	room.look_pitch = -0.30
	room._camera_update()
	enemy.position = Vector3(-3, 0.1, -31)
	enemy.home = enemy.position
	room.attack_cooldown = 0
	var hp: int = enemy.health
	check(room.attack(), "sword attack accepted")
	check(enemy.health == hp, "no damage before contact frame")
	check(not room.attack(), "recovery prevents attack spam")
	await frames(20)
	check(enemy.health == hp - 1, "contact frame deals one hit only")
	await frames(25)
	check(enemy.health == hp - 1, "one swing cannot repeatedly damage")
	# Explicitly resolving a reversed facing must miss.
	room.player.rotation.y = PI
	room._camera_update()
	hp = enemy.health
	room._resolve_sword()
	check(enemy.health == hp, "facing away cannot hit")
	room.player.rotation.y = 0
	room._camera_update()
	# A real physics barrier must obstruct melee and Echo sight.
	var barrier: MeshInstance3D = room.block(room, Vector3(-3, 1, -30), Vector3(3, 2, 0.2), Color.WHITE, true)
	await frames(3)
	check(not room._clear_sight(Vector3(-3, 1, -29), Vector3(-3, 1, -31)), "world collision blocks strikes")
	barrier.queue_free()
	await frames(3)
	# Contact rechecks player distance, so stepping back dodges telegraphs.
	enemy.state = "attack"
	enemy.state_time = 0.49
	enemy.attack_resolved = false
	room.player.position = Vector3(-3, 0.1, -25)
	hp = room.run.health
	room._tick_enemy(enemy, 0.03)
	check(room.run.health == hp, "backstep evades telegraphed hit")
	room.player.position = Vector3(-3, 0.1, -20)
	enemy.position = Vector3(-3, 0.1, -21.4)
	enemy.state = "attack"
	enemy.state_time = 0.49
	enemy.attack_resolved = false
	room._tick_enemy(enemy, 0.03)
	check(room.run.health == hp, "village is a safe zone")
	var civilian_hp: int = child.health
	room.player.position = child.position + Vector3(0, 0, 1.5)
	room._resolve_sword()
	check(child.health == civilian_hp, "civilians and children are not attack targets")
	room.player.position = Vector3(-3, 0.1, -30)
	room._damage_enemy(enemy, 99)
	check(enemy.defeated and "slime_1" in room.hunt.defeated, "defeat animation and contract progress")
	var coins: int = room.hunt.coins
	room._damage_enemy(enemy, 99)
	check(room.hunt.defeated.size() == 1 and room.hunt.coins == coins, "corpse cannot farm rewards")
	for other: DemoActor in room.enemies:
		if not other.defeated:
			room._damage_enemy(other, 99)
	check(room.hunt.complete(), "all four clearings complete")
	room.choose("report_hunt")
	check(room.paused and room.title.text.contains("CONTRACT COMPLETE") and not room.title.text.contains("DEMO COMPLETE"), "contract completion is not a fixed ending")
	check(room.hunt.coins == 12 and room.run.score == 0, "coins do not become Faith")
	room.choose("report_hunt")
	check(room.hunt.coins == 12, "reward cannot repeat via UI")
	room.close_menu()
	room.player.position = Vector3(5.1, 0.1, 2)
	room.run.apply("forest_hit")
	var charges: int = room.run.energy
	room.choose("meal")
	check(room.run.health == room.run.max_health() and room.run.energy == charges, "meal heals but does not refill Echo")
	# Checkpoint replay and invalid-save preservation use dedicated test paths.
	var checkpoint: String = "user://test_first_hunt_checkpoint.cfg"
	check(room.write_checkpoint(checkpoint) == OK, "atomic checkpoint writes")
	room.hunt = FirstHunt.new()
	room.persistence = true
	room._load_demo(checkpoint)
	room.persistence = false
	check(room.hunt.coins == 12 and room.hunt.reported, "reward and contract restore from journals")
	check(room.academy_start.role == "extra" and room.academy_start.membership == "left", "academy and role replay with old-format checkpoint")
	check(room.population.report()["authored"] == 9, "resident registry restores with checkpoint")

	var legacy := ConfigFile.new()
	legacy.set_value("demo", "version", 1)
	legacy.set_value("demo", "hunt_events", Array(room.hunt.journal))
	legacy.set_value("demo", "life_events", Array(room.run.journal))
	legacy.save(checkpoint)
	room.persistence = true
	room._load_demo(checkpoint)
	room.persistence = false
	check(room.academy_start.legacy_entry and room.hunt.coins == 12, "old saves without academy fields remain valid")
	room._sync_body()
	check(room.player.position.z < 20, "old save is not forcibly moved to academy")

	var bad := ConfigFile.new()
	bad.set_value("demo", "version", 1)
	bad.set_value("demo", "hunt_events", ["report"])
	bad.set_value("demo", "life_events", [])
	bad.save(checkpoint)
	room.persistence = true
	room._load_demo(checkpoint)
	room.persistence = false
	check(not room.demo_save_error.is_empty() and room.hunt.coins == 12, "tampered checkpoint rejected without replacing valid state")
	var preserved := ConfigFile.new()
	preserved.load(checkpoint)
	check(preserved.get_value("demo", "hunt_events") == ["report"], "bad file preserved for explicit replay")
	room.demo_save_error = ""
	DirAccess.remove_absolute(checkpoint)
	room.show_settings()
	check(room.paused and room.menu_page == "settings", "settings inherited and accessible")
	room.choose("reset")
	check(room.hunt.coins == 0 and room.hunt.defeated.is_empty() and room.enemies.size() == 4, "explicit replay resets demo encounters")
	check(room.run.phase == "alive" and room.run.armed, "replay starts a fresh playable body")
	check(room.academy_start.role.is_empty() and room.player.position.z > 25, "fresh replay returns to academy with fresh role selection")
	# Exercise actual UI rebirth, not only the separate domain fixture.
	room.choose("start_role:hero")
	# TEST-ONLY trusted achievement adapter; ordinary contract never triggers it.
	var era := EraLedger.new({}, {}, {"approved": true, "version": "TEST-village-B", "criteria": {"power": {"scope": "humanity", "required_fact_kinds": ["TEST-power"]}}})
	era.begin_first_life("hero", "TEST-definition")
	era.record_world_fact("TEST-fact", "TEST-power", "humanity", {})
	era.certify_major_achievement("TEST-achievement", "body_1", "player", "power", ["TEST-fact"])
	var pressure: Dictionary = {"approved": true, "version": "TEST-village-B", "interval_seconds": 10, "approach_radius": 3, "flank_tolerance": 0.5, "attack_gap_seconds": 1, "initial_attackers": 2, "attackers_per_step": 1, "max_attackers": 4, "max_steps": 4, "max_concurrent_attacks": 2}
	check(not room.activate_achievement_pressure(era, "unknown", pressure), "dialogue or missing achievement cannot activate pressure")
	check(not room.activate_achievement_pressure(era, "TEST-achievement", {}), "no invented pressure defaults in scene")
	check(room.activate_achievement_pressure(era, "TEST-achievement", pressure), "trusted certified achievement can activate encounter adapter")
	room.paused = true
	room._refresh_ambush(5)
	check(room.ambush_director.status()["elapsed"] == 0, "pause freezes pressure clock")
	room.paused = false
	var pressure_health: int = room.run.health
	room._refresh_ambush(25)
	check(room.ambush_director.status()["desired_participants"] == 4 and room.run.health == pressure_health, "pressure rises without forced damage or death")
	check(room._ambush_goals.is_empty(), "academy safe zone excludes ambush goals")
	room.choose("die")
	check(not room.ambush_director.status()["active"], "judgment stops pressure for old body")
	check(room.run.phase == "judgment" and room.title.text.contains("LEGACY"), "offline preview is explicitly labelled legacy")
	var prior_era: int = room.run.era
	room.choose("body:wanderer")
	check(room.run.life == 2 and room.run.era == prior_era, "actual same-era new body is born")
	check(room.academy_start.body_number == 2 and room.academy_start.role.is_empty() and room.title.text.contains("CHOOSE"), "new body gets fresh role UI and academy metadata")
	room.choose("start_role:villain")
	check(room.academy_start.role == "villain" and room.population.report()["authored"] == 9, "same-era role changes without resetting residents")
	room.queue_free()
	await frames(5)
	root.get_node("AudioManager").stop_all()
	await create_timer(0.3).timeout
	print("Village demo: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
