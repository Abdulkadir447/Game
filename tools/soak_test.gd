extends SceneTree

## Phase 0 soak test — runs headless inside Godot 4.3.
## Drives the player at fixed speed through the 256 m slice, printing
## [SOAK] JSON metrics to stdout for the Python wrapper to collect.
##
## Usage:
##   godot --headless --path . --script res://tools/soak_test.gd -- --duration-seconds=600 [-greybox]

const SLICE_SIZE: float = 256.0
const DRIVE_SPEED: float = 3.0  # m/s
const TARGET_FRAMES: int = 600  # 10 seconds at 60 FPS sampling window

var duration_seconds: int = 600
var start_time: float = 0.0
var frame_times: Array[float] = []
var last_frame_time: float = 0.0
var player: Node = null
var player_start: Vector3 = Vector3.ZERO
var drive_distance: float = 0.0
var chunk_count: int = 0
var load_times: Array[float] = []

func _initialize() -> void:
	var cli: Array[String] = OS.get_cmdline_args()
	for arg in cli:
		if arg.startswith("--duration-seconds="):
			duration_seconds = int(arg.split("=")[1])
	start_time = OS.get_ticks_msec()

	var packed: PackedScene = load("res://scenes/VillageDemo.tscn") as PackedScene
	if packed == null:
		_push_soak_error("could not load VillageDemo.tscn")
		quit(1)
		return

	var main: Node = packed.instantiate()
	root.add_child(main)

	await process_frame
	await process_frame

	player = main.get_node_or_null("Player")
	if player == null:
		_push_soak_error("Player node not found in VillageDemo.tscn")
		quit(1)
		return

	player_start = player.global_position

	# Report load time for the main scene.
	var load_ms: float = OS.get_ticks_msec() - start_time
	load_times.append(load_ms)
	_soak("load_time", load_ms)

	# Start the drive loop.
	set_process(true)
	_soak("started", 0)
	print(f"[SOAK] {{ \"kind\": \"started\", \"duration_seconds\": {duration_seconds} }}")

func _process(delta: float) -> void:
	var now: float = OS.get_ticks_msec()
	var elapsed_ms: float = now - start_time

	if elapsed_ms >= duration_seconds * 1000.0:
		_soak("completed", elapsed_ms)
		_print_summary()
		quit(0)
		return

	# Drive player forward at fixed speed through the slice.
	if player != null and is_instance_valid(player):
		player.global_position += Vector3(0, 0, -DRIVE_SPEED * delta)
		drive_distance += DRIVE_SPEED * delta

	# Sample frame time once per second.
	if now - last_frame_time >= 1000.0:
		var fps: float = Engine.get_frames_per_second()
		var frame_ms: float = 1000.0 / max(fps, 1.0)
		frame_times.append(frame_ms)
		last_frame_time = now
		_soak("frame_time", frame_ms)
		_soak("drive_distance_m", drive_distance)

		# Report chunk count from dense forest if available.
		var forest: Node = get_tree().root.get_node_or_null("DenseSuppliedForest")
		if forest != null:
			var dense: Object = forest.get_node_or_null("..")  # parent root
			# chunk count reported via DenseForest.print at build time; we capture it once.
			pass

func _push_soak_error(message: String) -> void:
	_soak("error", 0, message)

func _soak(kind: String, value: float, message: String = "") -> void:
	var payload: Dictionary = {"kind": kind, "value": value}
	if message:
		payload["message"] = message
	print_json(payload)

func _print_summary() -> void:
	if frame_times.is_empty():
		return
	var sorted_times: Array[float] = frame_times.duplicate()
	sorted_times.sort()
	var avg: float = 0.0
	for t in frame_times:
		avg += t
	avg /= float(frame_times.size())
	var p99_index: int = int(float(frame_times.size()) * 0.99) - 1
	if p99_index < 0:
		p99_index = 0
	print(f"[SOAK] {{ \"kind\": \"summary\", \"avg_frame_ms\": {avg:.3f}, \"max_frame_ms\": {sorted_times[-1]:.3f}, \"p99_frame_ms\": {sorted_times[p99_index]:.3f}, \"samples\": {frame_times.size()} }}")
	print(f"[SOAK] {{ \"kind\": \"drive_distance_m\", \"value\": {drive_distance:.1f} }}")
