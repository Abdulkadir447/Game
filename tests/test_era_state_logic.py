"""Pure-Python mirror of scripts/era_state.gd era logic.

Runs without Godot. Tests deterministic chunk rebuild, era overrides,
delta tracking per era.
"""


class EraState:
    CURRENT_ERA: int = 1

    def __init__(self) -> None:
        self.era_seed: int = 0
        self.era_overrides: dict[int, dict] = {}
        self.era_deltas: dict[int, dict[int, list]] = {}
        self.current_era: int = 1
        self._ready()

    def _ready(self) -> None:
        self.era_seed = self._hash_world_seed("ash_echo_v1")
        self.current_era = 1

    def _hash_world_seed(self, seed_string: str) -> int:
        h = 0
        for i in range(len(seed_string)):
            h = (h * 31 + ord(seed_string[i])) % 2147483647
        return h

    def set_era_overrides(self, era_id: int, overrides: dict) -> None:
        self.era_overrides[era_id] = overrides

    def get_era_overrides(self, era_id: int) -> dict:
        return self.era_overrides.get(era_id, {})

    def record_era_delta(self, era_id: int, chunk_id: int, key: str, old_value, new_value) -> None:
        if era_id not in self.era_deltas:
            self.era_deltas[era_id] = {}
        if chunk_id not in self.era_deltas[era_id]:
            self.era_deltas[era_id][chunk_id] = []
        self.era_deltas[era_id][chunk_id].append({
            "key": key,
            "old": old_value,
            "new": new_value,
            "era": era_id,
            "time": 0,
        })

    def rebuild_chunk(self, cx: int, cz: int, era_id: int) -> dict:
        import random
        rng = random.Random(self.era_seed + (cx * 731914) + (cz * 149357) + (era_id * 982451))

        result = {
            "cx": cx,
            "cz": cz,
            "era": era_id,
            "seed": rng.getstate(),
            "buildings": [],
            "props": [],
            "overrides": self.get_era_overrides(era_id),
            "deltas": [],
        }

        for _ in range(rng.randint(0, 3)):
            result["buildings"].append({
                "type": "house",
                "position": (rng.uniform(-32, 32), 0, rng.uniform(-32, 32)),
                "seed": rng.randint(0, 1000000),
            })

        return result

    def transition_era(self, new_era: int) -> None:
        self.current_era = new_era

    def get_current_era(self) -> int:
        return self.current_era

    def get_delta_count_for_era(self, era_id: int) -> int:
        count = 0
        if era_id in self.era_deltas:
            for chunk_id in self.era_deltas[era_id]:
                count += len(self.era_deltas[era_id][chunk_id])
        return count

    def get_seed(self) -> int:
        return self.era_seed


def test_deterministic_seed() -> None:
    era = EraState()
    assert era.get_seed() > 0

    # Same seed string → same seed value
    era2 = EraState()
    assert era.get_seed() == era2.get_seed()


def test_deterministic_chunk_rebuild() -> None:
    era = EraState()
    result1 = era.rebuild_chunk(0, 0, 1)
    result2 = era.rebuild_chunk(0, 0, 1)

    # Same inputs → same building positions
    assert result1["buildings"] == result2["buildings"]
    assert result1["era"] == result2["era"]
    assert result1["cx"] == result2["cx"]


def test_different_chunks_different_content() -> None:
    era = EraState()
    r1 = era.rebuild_chunk(0, 0, 1)
    r2 = era.rebuild_chunk(1, 0, 1)
    assert r1 != r2  # Different chunks should have different content


def test_era_overrides() -> None:
    era = EraState()
    era.set_era_overrides(1, {"faction": "valemen", "species": "human"})
    assert era.get_era_overrides(1) == {"faction": "valemen", "species": "human"}
    assert era.get_era_overrides(2) == {}  # Unknown era → empty


def test_era_delta_tracking() -> None:
    era = EraState()
    era.record_era_delta(1, 42, "death", None, "(10, 0, 20)")
    era.record_era_delta(1, 42, "contract", None, "active")
    era.record_era_delta(2, 42, "death", None, "(30, 0, 40)")

    assert era.get_delta_count_for_era(1) == 2
    assert era.get_delta_count_for_era(2) == 1


def test_era_transition() -> None:
    era = EraState()
    assert era.get_current_era() == 1
    era.transition_era(3)
    assert era.get_current_era() == 3


if __name__ == "__main__":
    test_deterministic_seed()
    test_deterministic_chunk_rebuild()
    test_different_chunks_different_content()
    test_era_overrides()
    test_era_delta_tracking()
    test_era_transition()
    print("All era state logic tests passed.")
