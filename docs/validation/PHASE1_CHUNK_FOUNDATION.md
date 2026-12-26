# Phase 1 — Chunk Foundation (execution work order)

**Depends on:** Phase 0 complete (budget table committed, soak harness wired in CI)
**Blocks:** Phase 2 (Terrain and collision)
**Hardware target:** 4 GB RAM, 1.10 GHz CPU, integrated graphics, 720p30, 50 ms frame budget

---

## Goal

The map becomes bigger than memory. A 64 m chunk grid with registry, stable IDs, floating origin, streaming manager, and synchronous teleport flush.

---

## Non-negotiable rules (from roadmap)

1. Greybox only — no textures, audio, or animation beyond existing sword timing
2. Every task ships its headless test in the same commit — no test, no merge
3. No hardcoded world coordinates — everything resolves through the chunk registry
4. Deterministic — same seed, same chunk, same result
5. One phase per branch, merged only on green acceptance
6. New dependency needs a licence-register entry in the same PR
7. Profiler runs before and after every phase — numbers in PR body

---

## Task 1.1 — Chunk registry data structure

**Files to create:** `scripts/chunk_registry.gd`

**Specification:**
```gdscript
class_name ChunkRegistry
extends RefCounted

## Immutable chunk coordinate → stable ID mapping.
## 64 m chunks, integer grid coordinates.
## Deterministic: chunk_id(x, z) is pure function of coordinates.

const CHUNK_SIZE: float = 64.0

var _next_id: int = 0
var _coord_to_id: Dictionary = {}   # Vector2i → int
var _id_to_coord: Dictionary = {}   # int → Vector2i

func _init() -> void:
	_next_id = 0
	_coord_to_id = {}
	_id_to_coord = {}

## Returns stable chunk ID for grid coordinates. Creates new ID if unseen.
## Must be deterministic: same coords always → same ID.
func get_chunk_id(cx: int, cz: int) -> int:
	var key: Vector2i = Vector2i(cx, cz)
	if _coord_to_id.has(key):
		return _coord_to_id[key]
	var new_id: int = _next_id
	_next_id += 1
	_coord_to_id[key] = new_id
	_id_to_coord[new_id] = key
	return new_id

## Returns grid coordinates for a chunk ID, or null if unknown.
func get_chunk_coord(chunk_id: int) -> Vector2i:
	return _id_to_coord.get(chunk_id, null)

## Returns total chunk count.
func chunk_count() -> int:
	return _next_id

## World position → chunk grid coordinates.
func world_to_chunk(wx: float, wz: float) -> Vector2i:
	return Vector2i(floori(wx / CHUNK_SIZE), floori(wz / CHUNK_SIZE))

## Chunk grid coordinates → world position (chunk center).
func chunk_to_world(cx: int, cz: int) -> Vector3:
	return Vector3((cx + 0.5) * CHUNK_SIZE, 0, (cz + 0.5) * CHUNK_SIZE)
```

**Headless test:** `tests/test_chunk_registry.gd`
- `get_chunk_id(0, 0)` returns 0, `get_chunk_id(1, 0)` returns 1
- `get_chunk_id(0, 0)` called twice returns same ID (deterministic)
- `get_chunk_coord(0)` == Vector2i(0, 0)
- `world_to_chunk(64.0, 0.0)` == Vector2i(1, 0)
- `chunk_to_world(0, 0)` == Vector3(32, 0, 32)

**Acceptance:** All assertions pass headless. No Godot scene needed.

---

## Task 1.2 — Floating origin with rebase

**Files to create:** `scripts/floating_origin.gd`

**Specification:**
```gdscript
class_name FloatingOrigin
extends Node3D

## Recenters the world when the player moves too far from origin.
## Prevents floating-point jitter at large coordinates.

const REBASE_THRESHOLD: float = 2000.0  # 2 km

var origin: Vector3 = Vector3.ZERO
var rebase_count: int = 0

func _ready() -> void:
	origin = Vector3.ZERO

## Call every frame with player position. Returns true if rebase occurred.
func maybe_rebase(player_position: Vector3) -> bool:
	if player_position.distance_to(origin) < REBASE_THRESHOLD:
		return false
	_rebase(player_position)
	return true

func _rebase(new_origin: Vector3) -> void:
	var offset: Vector3 = new_origin - origin
	origin = new_origin
	rebase_count += 1
	# Move all children opposite to offset so world appears stationary.
	for child in get_children():
		if child is Node3D:
			child.global_position -= offset
	# Emit signal so chunk registry and streaming can update.
	rebased.emit(offset)

signal rebased(offset: Vector3)
```

**Headless test:** `tests/test_floating_origin.gd`
- Rebase fires when player moves > 2 km from origin
- Rebase count increments correctly
- Child Node3D positions are adjusted by offset
- No rebase when within threshold

**Acceptance:** All assertions pass headless.

---

## Task 1.3 — Streaming manager

**Files to create:** `scripts/chunk_streamer.gd`

**Specification:**
```gdscript
class_name ChunkStreamer
extends Node

## Manages chunk load/unload based on player position.
## Load radius: 2 chunks (128 m). Unload radius: 3 chunks (192 m).
## Per-frame load budget: 6 ms.

const LOAD_RADIUS: int = 2
const UNLOAD_RADIUS: int = 3
const PER_FRAME_LOAD_BUDGET_MS: float = 6.0

var registry: ChunkRegistry = null
var player_position: Vector3 = Vector3.ZERO
var loaded_chunks: Dictionary = {}  # chunk_id → ChunkInstance
var load_queue: Array[Dictionary] = []

func set_registry(reg: ChunkRegistry) -> void:
	registry = reg

func set_player_position(pos: Vector3) -> void:
	player_position = pos
	_update_streaming()

func _update_streaming() -> void:
	var center: Vector2i = registry.world_to_chunk(player_position.x, player_position.z)
	# Determine which chunks should be loaded
	var wanted: Array[int] = []
	for cx in range(center.x - LOAD_RADIUS, center.x + LOAD_RADIUS + 1):
		for cz in range(center.z - LOAD_RADIUS, center.z + LOAD_RADIUS + 1):
			wanted.append(registry.get_chunk_id(cx, cz))
	# Unload chunks outside unload radius
	var to_unload: Array[int] = []
	for chunk_id in loaded_chunks.keys():
		var coord: Vector2i = registry.get_chunk_coord(chunk_id)
		if abs(coord.x - center.x) > UNLOAD_RADIUS or abs(coord.z - center.z) > UNLOAD_RADIUS:
			to_unload.append(chunk_id)
	for chunk_id in to_unload:
		_unload_chunk(chunk_id)
	# Queue chunks not yet loaded
	for chunk_id in wanted:
		if not loaded_chunks.has(chunk_id):
			load_queue.append({"chunk_id": chunk_id})
	# Process load queue within per-frame budget
	_process_load_queue()

func _process_load_queue() -> void:
	var start: float = OS.get_ticks_msec()
	while load_queue.size() > 0:
		if OS.get_ticks_msec() - start > PER_FRAME_LOAD_BUDGET_MS:
			break  # Defer remaining to next frame
		var item: Dictionary = load_queue.pop_front()
		_load_chunk(item["chunk_id"])

func _load_chunk(chunk_id: int) -> void:
	# Placeholder: actual chunk loading implemented in Phase 2
	var coord: Vector2i = registry.get_chunk_coord(chunk_id)
	loaded_chunks[chunk_id] = {"coord": coord, "loaded_at": OS.get_ticks_msec()}

func _unload_chunk(chunk_id: int) -> void:
	loaded_chunks.erase(chunk_id)

func get_loaded_count() -> int:
	return loaded_chunks.size()
```

**Headless test:** `tests/test_chunk_streamer.gd`
- Chunks within load radius are loaded, chunks outside unload radius are unloaded
- Per-frame load budget respected (no more than one chunk loaded per frame when budget is tight)
- Player movement triggers load/unload correctly
- Chunk count bounded by load radius area

**Acceptance:** All assertions pass headless.

---

## Task 1.4 — Teleport flush

**Files to modify:** `scripts/chunk_streamer.gd`

**Specification:**
Add to ChunkStreamer:
```gdscript
## Teleport player and flush streaming synchronously.
## All chunks at destination loaded before returning.
func teleport(new_position: Vector3) -> void:
	player_position = new_position
	# Force synchronous load of all chunks at destination
	var center: Vector2i = registry.world_to_chunk(new_position.x, new_position.z)
	for cx in range(center.x - LOAD_RADIUS, center.x + LOAD_RADIUS + 1):
		for cz in range(center.z - LOAD_RADIUS, center.z + LOAD_RADIUS + 1):
			var chunk_id: int = registry.get_chunk_id(cx, cz)
			if not loaded_chunks.has(chunk_id):
				_load_chunk(chunk_id)
	# Unload everything outside unload radius immediately
	_update_streaming()
```

**Headless test:** `tests/test_chunk_streamer.gd` (additional)
- After teleport, all chunks within load radius of destination are loaded
- Chunks outside unload radius of destination are unloaded
- No deferred loads remain after teleport

**Acceptance:** All assertions pass headless.

---

## Task 1.5 — Height clamp

**Files to modify:** `scripts/chunk_streamer.gd`

**Specification:**
Add to ChunkStreamer:
```gdscript
const HEIGHT_CLAMP: float = 200.0

func set_player_position(pos: Vector3) -> void:
	player_position = Vector3(pos.x, clamp(pos.y, -10.0, HEIGHT_CLAMP), pos.z)
	_update_streaming()
```

**Headless test:** `tests/test_chunk_streamer.gd` (additional)
- Player Y clamped to 200 max
- Player Y clamped to -10 min

**Acceptance:** All assertions pass headless.

---

## Task 1.6 — Wire into VillageDemo

**Files to modify:** `scripts/demo_world.gd`, `scenes/VillageDemo.tscn`

**Specification:**
1. Instantiate ChunkRegistry, FloatingOrigin, ChunkStreamer as autoloads or children of VillageDemo root
2. Replace hardcoded world bounds (the 164×200 ground box, the hill boxes at ±100) with chunk-based streaming
3. All existing props use chunk coordinates via `registry.chunk_to_world()`
4. No hardcoded world coordinates remain in demo_world.gd

**Headless test:** Extend `tests/test_village_demo.gd` or create `tests/test_demo_world_chunked.gd`
- ChunkRegistry produces stable IDs for the village area
- ChunkStreamer loads chunks around player start position
- All props are within loaded chunks
- No hardcoded coordinates > chunk grid resolution

**Acceptance:** All assertions pass headless or with Godot headless.

---

## Task 1.7 — Update budget table with Phase 1 numbers

**Files to modify:** `docs/validation/budget-table.json`

**Specification:**
After running soak test on Phase 1 build, update:
- `baseline.captured`: true
- `baseline.frame_time_ms`: measured average
- `baseline.peak_memory_mb`: measured peak
- `baseline.chunk_count`: measured count
- `baseline.load_times_ms`: measured load times

**Acceptance:** Budget table contains real measured numbers, not null.

---

## Phase 1 acceptance criteria (all must pass)

- [ ] ChunkRegistry: deterministic chunk IDs, bidirectional lookup
- [ ] FloatingOrigin: rebase fires at 2 km, child positions adjusted
- [ ] ChunkStreamer: load/unload by radius, per-frame budget respected
- [ ] Teleport flush: synchronous load at destination
- [ ] Height clamp: Y clamped to [-10, 200]
- [ ] VillageDemo wired: no hardcoded world coordinates, chunk-based placement
- [ ] Soak test runs 10 km without leaking chunks
- [ ] Memory bounded under 1.5 GB
- [ ] No hitch over 6 ms from streaming
- [ ] Budget table updated with real numbers

---

## Risk register

| Risk | Mitigation |
|------|-----------|
| Streaming hitches > 6 ms | Halve load radius to 1, add haze |
| Memory > 1.5 GB | Reduce chunk size to 32 m, fewer instances |
| Floating-point jitter at edges | Rebase threshold 2 km is conservative |
| Chunk leak on teleport | Teleport flush unloads outside radius first |

---

## Never cut

- Persistence (Phase 5 runs in parallel)
- Deterministic rebuild
- Headless tests
- Budget table

---

## Branch strategy

Create branch `phase1-chunk-foundation` from `arena/af0fa675-game`. Each task is a commit. Merge only when all headless tests pass.
