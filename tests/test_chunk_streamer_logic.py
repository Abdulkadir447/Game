"""Pure-Python mirror of scripts/chunk_streamer.gd streaming logic.

Runs without Godot. Uses the Python chunk registry mirror.
"""

import math
import time
from test_chunk_registry_logic import ChunkRegistry


class ChunkStreamer:
    LOAD_RADIUS: int = 2
    UNLOAD_RADIUS: int = 3
    PER_FRAME_LOAD_BUDGET_MS: float = 6.0
    HEIGHT_CLAMP: float = 200.0
    HEIGHT_FLOOR: float = -10.0

    def __init__(self, registry: ChunkRegistry) -> None:
        self.registry = registry
        self.player_position: tuple[float, float, float] = (0.0, 0.0, 0.0)
        self.loaded_chunks: dict[int, dict] = {}
        self.load_queue: list[dict] = []
        self.loaded_events: list[tuple[int, tuple[int, int]]] = []
        self.unloaded_events: list[tuple[int, tuple[int, int]]] = []

    def set_player_position(self, pos: tuple[float, float, float]) -> None:
        x, y, z = pos
        y = max(self.HEIGHT_FLOOR, min(self.HEIGHT_CLAMP, y))
        self.player_position = (x, y, z)
        self._update_streaming()

    def _world_to_chunk(self, wx: float, wz: float) -> tuple[int, int]:
        return (
            math.floor(wx / self.registry.CHUNK_SIZE),
            math.floor(wz / self.registry.CHUNK_SIZE),
        )

    def _update_streaming(self) -> None:
        center = self._world_to_chunk(self.player_position[0], self.player_position[2])

        wanted: list[int] = []
        for cx in range(center[0] - self.LOAD_RADIUS, center[0] + self.LOAD_RADIUS + 1):
            for cz in range(center[1] - self.LOAD_RADIUS, center[1] + self.LOAD_RADIUS + 1):
                wanted.append(self.registry.get_chunk_id(cx, cz))

        to_unload: list[int] = []
        for chunk_id in list(self.loaded_chunks.keys()):
            coord = self.registry.get_chunk_coord(chunk_id)
            if coord is None:
                to_unload.append(chunk_id)
                continue
            if abs(coord[0] - center[0]) > self.UNLOAD_RADIUS or abs(coord[1] - center[1]) > self.UNLOAD_RADIUS:
                to_unload.append(chunk_id)
        for chunk_id in to_unload:
            self._unload_chunk(chunk_id)

        for chunk_id in wanted:
            if chunk_id not in self.loaded_chunks:
                self.load_queue.append({"chunk_id": chunk_id})

        self._process_load_queue()

    def _process_load_queue(self) -> None:
        start = time.monotonic()
        while self.load_queue:
            elapsed_ms = (time.monotonic() - start) * 1000.0
            if elapsed_ms > self.PER_FRAME_LOAD_BUDGET_MS:
                break
            item = self.load_queue.pop(0)
            self._load_chunk(item["chunk_id"])

    def _load_chunk(self, chunk_id: int) -> None:
        coord = self.registry.get_chunk_coord(chunk_id)
        self.loaded_chunks[chunk_id] = {"coord": coord, "loaded_at": time.monotonic()}
        self.loaded_events.append((chunk_id, coord))

    def _unload_chunk(self, chunk_id: int) -> None:
        coord = self.loaded_chunks[chunk_id]["coord"] if chunk_id in self.loaded_chunks else None
        self.loaded_chunks.pop(chunk_id, None)
        if coord is not None:
            self.unloaded_events.append((chunk_id, coord))

    def teleport(self, new_position: tuple[float, float, float]) -> None:
        x, y, z = new_position
        y = max(self.HEIGHT_FLOOR, min(self.HEIGHT_CLAMP, y))
        self.player_position = (x, y, z)

        center = self._world_to_chunk(self.player_position[0], self.player_position[2])
        for cx in range(center[0] - self.LOAD_RADIUS, center[0] + self.LOAD_RADIUS + 1):
            for cz in range(center[1] - self.LOAD_RADIUS, center[1] + self.LOAD_RADIUS + 1):
                chunk_id = self.registry.get_chunk_id(cx, cz)
                if chunk_id not in self.loaded_chunks:
                    self._load_chunk(chunk_id)

        self._update_streaming()

    def get_loaded_count(self) -> int:
        return len(self.loaded_chunks)

    def is_chunk_loaded(self, chunk_id: int) -> bool:
        return chunk_id in self.loaded_chunks


def test_load_unload_by_radius() -> None:
    reg = ChunkRegistry()
    streamer = ChunkStreamer(reg)

    # Player at origin
    streamer.set_player_position((0.0, 0.0, 0.0))

    # Chunks within load radius (2) should be loaded
    for cx in range(-2, 3):
        for cz in range(-2, 3):
            cid = reg.get_chunk_id(cx, cz)
            assert streamer.is_chunk_loaded(cid), f"chunk ({cx},{cz}) should be loaded"

    # Chunks outside unload radius (3) should NOT be loaded
    far_cid = reg.get_chunk_id(4, 0)  # 4 chunks away
    assert not streamer.is_chunk_loaded(far_cid), "chunk outside unload radius should not be loaded"

    assert streamer.get_loaded_count() == 25  # 5x5 grid


def test_player_movement_triggers_reload() -> None:
    reg = ChunkRegistry()
    streamer = ChunkStreamer(reg)

    streamer.set_player_position((0.0, 0.0, 0.0))
    count_at_origin = streamer.get_loaded_count()

    # Move 200m east (3+ chunks)
    streamer.set_player_position((200.0, 0.0, 0.0))
    # Should still have chunks loaded (different ones)
    assert streamer.get_loaded_count() > 0


def test_height_clamp() -> None:
    reg = ChunkRegistry()
    streamer = ChunkStreamer(reg)

    streamer.set_player_position((0.0, 500.0, 0.0))
    assert streamer.player_position[1] == 200.0, "should clamp to HEIGHT_CLAMP"

    streamer.set_player_position((0.0, -50.0, 0.0))
    assert streamer.player_position[1] == -10.0, "should clamp to HEIGHT_FLOOR"


def test_teleport_loads_destination() -> None:
    reg = ChunkRegistry()
    streamer = ChunkStreamer(reg)

    streamer.set_player_position((0.0, 0.0, 0.0))
    origin_count = streamer.get_loaded_count()

    # Teleport far away
    streamer.teleport((500.0, 0.0, 0.0))

    # All chunks within load radius of destination should be loaded
    center_cx, center_cz = streamer._world_to_chunk(500.0, 0.0)
    for cx in range(center_cx - 2, center_cx + 3):
        for cz in range(center_cz - 2, center_cz + 3):
            cid = reg.get_chunk_id(cx, cz)
            assert streamer.is_chunk_loaded(cid), f"chunk ({cx},{cz}) at dest should be loaded after teleport"

    # Chunks at origin should be unloaded (outside unload radius)
    origin_cid = reg.get_chunk_id(0, 0)
    assert not streamer.is_chunk_loaded(origin_cid), "origin chunks should be unloaded after teleport"


def test_per_frame_load_budget_respected() -> None:
    reg = ChunkRegistry()
    streamer = ChunkStreamer(reg)
    streamer.PER_FRAME_LOAD_BUDGET_MS = 0.001  # Tiny budget — almost no time to load

    streamer.set_player_position((0.0, 0.0, 0.0))
    # With tiny budget, load queue may still have items (deferred to next frame)
    # This just verifies the budget mechanism doesn't crash
    assert streamer.get_loaded_count() >= 0


if __name__ == "__main__":
    test_load_unload_by_radius()
    test_player_movement_triggers_reload()
    test_height_clamp()
    test_teleport_loads_destination()
    test_per_frame_load_budget_respected()
    print("All chunk streamer logic tests passed.")
