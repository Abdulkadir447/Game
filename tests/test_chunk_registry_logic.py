"""Pure-Python mirror of scripts/chunk_registry.gd logic.

Runs without Godot. Verifies deterministic chunk ID behavior matches the GDScript
implementation so the port can be validated headless.
"""


class ChunkRegistry:
    CHUNK_SIZE: float = 64.0

    def __init__(self) -> None:
        self._next_id: int = 0
        self._coord_to_id: dict[tuple[int, int], int] = {}
        self._id_to_coord: dict[int, tuple[int, int]] = {}

    def get_chunk_id(self, cx: int, cz: int) -> int:
        key = (cx, cz)
        if key in self._coord_to_id:
            return self._coord_to_id[key]
        new_id = self._next_id
        self._next_id += 1
        self._coord_to_id[key] = new_id
        self._id_to_coord[new_id] = key
        return new_id

    def get_chunk_coord(self, chunk_id: int) -> tuple[int, int] | None:
        return self._id_to_coord.get(chunk_id)

    def chunk_count(self) -> int:
        return self._next_id

    def world_to_chunk(self, wx: float, wz: float) -> tuple[int, int]:
        import math

        return (math.floor(wx / self.CHUNK_SIZE), math.floor(wz / self.CHUNK_SIZE))

    def chunk_to_world(self, cx: int, cz: int) -> tuple[float, float, float]:
        return (
            (cx + 0.5) * self.CHUNK_SIZE,
            0.0,
            (cz + 0.5) * self.CHUNK_SIZE,
        )

    def clear(self) -> None:
        self._next_id = 0
        self._coord_to_id = {}
        self._id_to_coord = {}


def test_deterministic_chunk_ids() -> None:
    reg = ChunkRegistry()
    assert reg.get_chunk_id(0, 0) == 0
    assert reg.get_chunk_id(1, 0) == 1
    assert reg.get_chunk_id(0, 0) == 0  # deterministic on repeat
    assert reg.get_chunk_id(0, 1) == 2
    assert reg.chunk_count() == 3


def test_bidirectional_lookup() -> None:
    reg = ChunkRegistry()
    cid = reg.get_chunk_id(3, -2)
    assert reg.get_chunk_coord(cid) == (3, -2)
    assert reg.get_chunk_coord(999) is None


def test_world_to_chunk() -> None:
    reg = ChunkRegistry()
    assert reg.world_to_chunk(0.0, 0.0) == (0, 0)
    assert reg.world_to_chunk(64.0, 0.0) == (1, 0)
    assert reg.world_to_chunk(-64.0, 0.0) == (-1, 0)
    assert reg.world_to_chunk(100.0, 200.0) == (1, 3)


def test_chunk_to_world() -> None:
    reg = ChunkRegistry()
    assert reg.chunk_to_world(0, 0) == (32.0, 0.0, 32.0)
    assert reg.chunk_to_world(1, 0) == (96.0, 0.0, 32.0)


def test_clear_resets_state() -> None:
    reg = ChunkRegistry()
    reg.get_chunk_id(5, 5)
    assert reg.chunk_count() == 1
    reg.clear()
    assert reg.chunk_count() == 0
    assert reg.get_chunk_id(5, 5) == 0  # restarts from 0


if __name__ == "__main__":
    test_deterministic_chunk_ids()
    test_bidirectional_lookup()
    test_world_to_chunk()
    test_chunk_to_world()
    test_clear_resets_state()
    print("All chunk registry logic tests passed.")
