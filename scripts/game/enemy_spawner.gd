extends Node3D
## Keeps a region populated with enemies, applies the population budget from
## the floor spec (only a handful fully simulated near the player, the rest
## frozen), and handles respawns plus the one-time boss spawns.

const Data = preload("res://scripts/game/data.gd")
const WorldGen = preload("res://scripts/game/world_gen.gd")

var enemy_id: String = "wolf"
var center: Vector2 = Vector2.ZERO
var radius: float = 60.0
var wanted_count: int = 3
var is_boss: bool = false
var is_guardian: bool = false
var seed_salt: int = 1

var _enemies: Array = []
var _respawn_queue: Array = []     # total-minutes timestamps
var _check_timer: float = 0.0

const ACTIVE_DISTANCE: float = 120.0
const FREEZE_DISTANCE: float = 150.0
const DESPAWN_DISTANCE: float = 260.0
const MAX_FULLY_ACTIVE: int = 8    # v3: no more 4 GB budget — richer encounters
const RESPAWN_SECONDS: float = 45.0

func configure(config: Dictionary) -> void:
	enemy_id = str(config.get("enemy", "wolf"))
	center = config.get("center", Vector2.ZERO)
	radius = float(config.get("radius", 60.0))
	wanted_count = int(config.get("count", 3))
	is_boss = bool(config.get("boss", false))
	is_guardian = bool(config.get("guardian", false))
	seed_salt = int(config.get("salt", 1))

func _ready() -> void:
	if is_boss or is_guardian:
		wanted_count = 1

func _player_distance() -> float:
	if Game.player == null or not is_instance_valid(Game.player):
		return 1e9
	var p: Vector3 = Game.player.global_position
	return Vector2(p.x, p.z).distance_to(center)

func _target_count() -> int:
	if is_boss or is_guardian:
		return 1
	var n: int = wanted_count
	if enemy_id == "wolf" and Game.is_night():
		n += 2  # wolves prowling after dark
	return n

func _process(delta: float) -> void:
	_check_timer -= delta
	if _check_timer > 0.0:
		return
	_check_timer = 0.5
	if is_boss and Game.is_boss_dead(enemy_id):
		_despawn_all()
		return
	var dist: float = _player_distance()
	if dist > DESPAWN_DISTANCE:
		_despawn_all()
		return
	if dist < ACTIVE_DISTANCE and not is_boss_dead_guardian_skip():
		_maintain_population()
	_update_activation(dist)

func is_boss_dead_guardian_skip() -> bool:
	if is_boss and Game.is_boss_dead(enemy_id):
		return true
	if is_guardian and Game.is_boss_dead(enemy_id):
		return true
	return false

func _maintain_population() -> void:
	_clean_dead()
	var target: int = _target_count()
	if _enemies.size() >= target:
		return
	# pop due respawns
	var now: float = float(Game.day_count - 1) * 1440.0 + Game.time_minutes
	while _respawn_queue.size() > 0 and _enemies.size() < target:
		if now >= float(_respawn_queue[0]):
			_respawn_queue.pop_front()
			_spawn_one()
		else:
			break
	# initial fill (no queue entries waiting means spawn immediately)
	while _enemies.size() + _respawn_queue.size() < target and _enemies.size() < target:
		_spawn_one()

func _clean_dead() -> void:
	var alive: Array = []
	for e in _enemies:
		if is_instance_valid(e):
			alive.append(e)  # fading corpses stay until queue_free completes
	_enemies = alive

func _count_alive() -> int:
	var n: int = 0
	for e in _enemies:
		if is_instance_valid(e) and e.is_alive():
			n += 1
	return n

func _spawn_one() -> void:
	var pos2: Vector2
	if is_boss or is_guardian:
		pos2 = center
	else:
		var ang: float = WorldGen.hash2(seed_salt, _enemies.size() * 37 + 11, WorldGen.SEED + 808) * TAU
		var r: float = (0.25 + 0.75 * WorldGen.hash2(seed_salt * 3, _enemies.size() * 53 + 7, WorldGen.SEED + 909)) * radius
		pos2 = center + Vector2(cos(ang), sin(ang)) * r
	# keep spawns off cliff faces and out of the sea — steeper terrain means the
	# first random point can easily land somewhere unwalkable
	var guard: int = 0
	while guard < 6 and (WorldGen.height_at(pos2.x, pos2.y) < 0.2
			or WorldGen.slope_deg_coarse_at(pos2.x, pos2.y) > 38.0):
		guard += 1
		var ang2: float = WorldGen.hash2(seed_salt + guard * 17, _enemies.size() * 29 + guard, WorldGen.SEED + 1010) * TAU
		pos2 = center + Vector2(cos(ang2), sin(ang2)) * radius * (0.2 + 0.7 * WorldGen.hash2(guard, seed_salt, WorldGen.SEED + 1011))
	var h: float = WorldGen.height_at(pos2.x, pos2.y)
	if h < 0.2:
		h = 0.5
	var enemy_script = load("res://scripts/game/enemy.gd")
	var enemy: CharacterBody3D = CharacterBody3D.new()
	enemy.set_script(enemy_script)
	enemy.call("configure", enemy_id, Vector3(pos2.x, h + 0.1, pos2.y))
	add_child(enemy)
	enemy.connect("died", _on_enemy_died)
	_enemies.append(enemy)
	enemy.call("set_active", _player_distance() < ACTIVE_DISTANCE)

func _on_enemy_died(enemy) -> void:
	if is_boss:
		Game.register_boss_death(enemy_id)
		return
	if is_guardian:
		Game.register_boss_death(enemy_id)
		return
	var now: float = float(Game.day_count - 1) * 1440.0 + Game.time_minutes
	_respawn_queue.append(now + (RESPAWN_SECONDS / 60.0) * 2.0)  # ~45 s in real time at 2 min/s

func _update_activation(dist: float) -> void:
	var player_pos: Vector3 = Vector3.ZERO
	var has_player: bool = Game.player != null and is_instance_valid(Game.player)
	if has_player:
		player_pos = Game.player.global_position
	# Sort by distance, fully simulate only the closest few.
	var sorted: Array = _enemies.filter(func(e) -> bool: return is_instance_valid(e) and e.is_alive())
	sorted.sort_custom(func(a, b) -> bool:
		return a.global_position.distance_squared_to(player_pos) < b.global_position.distance_squared_to(player_pos))
	var i: int = 0
	for e in sorted:
		if not has_player or dist > FREEZE_DISTANCE:
			e.call("set_active", false)
		elif i < MAX_FULLY_ACTIVE and e.global_position.distance_to(player_pos) < ACTIVE_DISTANCE:
			e.call("set_active", true)
			i += 1
		else:
			e.call("set_active", e.global_position.distance_to(player_pos) < ACTIVE_DISTANCE * 0.7)

func _despawn_all() -> void:
	for e in _enemies:
		if is_instance_valid(e):
			e.queue_free()
	_enemies.clear()
	_respawn_queue.clear()
