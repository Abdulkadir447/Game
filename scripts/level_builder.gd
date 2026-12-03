extends Node2D
class_name LevelBuilder
## Builds the whole level from original pixel-art resources: tiles, coins,
## enemies, the goal flag and the parallax background.
## Edit the data tables below to redesign the level — no .tscn editing.
##
## Jump reach (speed 260, jump -520, gravity 1200):
##   max height ≈ 112px, max gap ≈ 200px. Keep steps < 90px high
##   and gaps < 180px wide so everything stays reachable.

const CoinScene: PackedScene = preload("res://scenes/Coin.tscn")
const EnemyScene: PackedScene = preload("res://scenes/Enemy.tscn")
const GoalScene: PackedScene = preload("res://scenes/Goal.tscn")

const GROUND_TOP: float = 600.0

# Tile-aligned Rect2(top-left, size), 32px cells with a 24px Y offset.
# Top at 600 for ground and 504 for floating wood (96px ascent).
var platforms: Array[Rect2] = [
	Rect2(-128, GROUND_TOP, 928, 224),
	Rect2(896, 504, 192, 32),
	Rect2(1152, GROUND_TOP, 704, 224),
	Rect2(1952, 504, 192, 32),
	Rect2(2208, GROUND_TOP, 800, 224),
	Rect2(3104, 504, 192, 32),
	Rect2(3360, GROUND_TOP, 704, 224),
]

# Ground coins sit at walking height; floater coins need a small hop.
var coin_positions: Array[Vector2] = [
	Vector2(200, 565), Vector2(320, 565), Vector2(440, 565),
	Vector2(950, 469), Vector2(1020, 469),
	Vector2(1250, 565), Vector2(1450, 565), Vector2(1650, 565),
	Vector2(2000, 469), Vector2(2080, 469),
	Vector2(2350, 565), Vector2(2550, 565), Vector2(2750, 565),
	Vector2(3150, 469), Vector2(3220, 469),
	Vector2(3500, 565), Vector2(3700, 565),
]

# x, patrol_min_x, patrol_max_x  (enemies spawn on the ground, y is set below)
var enemy_patrols: Array[Vector3] = [
	Vector3(1400, 1250, 1750),
	Vector3(2500, 2300, 2900),
]

var terrain: TileMapLayer

var spawn_point: Vector2 = Vector2(100, 520)
var goal_position: Vector2 = Vector2(3850, GROUND_TOP)


func build() -> void:
	_build_background()
	terrain = TileMapLayer.new()
	terrain.name = "Terrain"
	terrain.position = Vector2(0, 24)
	terrain.tile_set = preload("res://assets/tiles/world_tileset.tres")
	terrain.navigation_enabled = false
	add_child(terrain)
	for rect in platforms:
		_make_platform(rect)
	for pos in coin_positions:
		var coin: Coin = CoinScene.instantiate() as Coin
		coin.position = pos
		add_child(coin)
	for patrol in enemy_patrols:
		var enemy: Enemy = EnemyScene.instantiate() as Enemy
		enemy.position = Vector2(patrol.x, GROUND_TOP - 40.0)
		enemy.patrol_min_x = patrol.y
		enemy.patrol_max_x = patrol.z
		add_child(enemy)
	var goal: Goal = GoalScene.instantiate() as Goal
	goal.position = goal_position + Vector2(0, -32)
	add_child(goal)


# --- Platforms --------------------------------------------------------------

func _make_platform(rect: Rect2) -> void:
	var start := Vector2i(roundi(rect.position.x / 32.0), roundi((rect.position.y - 24.0) / 32.0))
	var size := Vector2i(roundi(rect.size.x / 32.0), roundi(rect.size.y / 32.0))
	for y in range(size.y):
		for x in range(size.x):
			var atlas_x: int = 2 if size.y == 1 else (0 if y == 0 else 1)
			terrain.set_cell(start + Vector2i(x, y), 0, Vector2i(atlas_x, 0))


# --- Original texture background, slow hills + faster clouds ---------------

func _build_background() -> void:
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -10
	add_child(sky_layer)
	var sky := TextureRect.new()
	sky.texture = preload("res://assets/background/sky.png")
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky_layer.add_child(sky)

	var parallax := ParallaxBackground.new()
	parallax.layer = -5
	add_child(parallax)
	_add_background_layer(parallax, "Hills", preload("res://assets/background/hills.png"), Vector2(0.3, 0.15), Vector2(0, 348))
	_add_background_layer(parallax, "Clouds", preload("res://assets/background/clouds.png"), Vector2(0.5, 0.2), Vector2(0, 60))


func _add_background_layer(background: ParallaxBackground, layer_name: String, texture: Texture2D, motion: Vector2, offset: Vector2) -> void:
	var layer := ParallaxLayer.new()
	layer.name = layer_name
	layer.motion_scale = motion
	layer.motion_mirroring = Vector2(texture.get_width(), 0)
	background.add_child(layer)
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.position = offset
	layer.add_child(sprite)
