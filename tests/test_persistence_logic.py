"""Pure-Python mirror of scripts/persistence.gd save/load logic.

Runs without Godot. Tests delta records, event log, version stamp, budget.
"""


class Persistence:
    SAVE_VERSION: int = 1
    SAVE_SIZE_BUDGET_KB: int = 512

    def __init__(self) -> None:
        self.delta_records: dict[int, list] = {}
        self.event_log: list = []
        self.save_dirty: bool = False

    def record_delta(self, chunk_id: int, key: str, old_value, new_value) -> None:
        if chunk_id not in self.delta_records:
            self.delta_records[chunk_id] = []
        self.delta_records[chunk_id].append({
            "key": key,
            "old": old_value,
            "new": new_value,
            "time": 0,
        })
        self.save_dirty = True

    def append_event(self, event_type: str, data: dict) -> None:
        self.event_log.append({
            "type": event_type,
            "data": data,
            "time": 0,
            "seq": len(self.event_log),
        })
        self.save_dirty = True

    def get_delta_count(self) -> int:
        return sum(len(deltas) for deltas in self.delta_records.values())

    def get_event_count(self) -> int:
        return len(self.event_log)

    def check_budget(self, size_kb: float) -> bool:
        return size_kb <= self.SAVE_SIZE_BUDGET_KB


def test_record_delta() -> None:
    p = Persistence()
    p.record_delta(0, "contract:01", None, "active")
    p.record_delta(0, "contract:01", "active", "completed")
    p.record_delta(1, "death", None, "(10, 0, 20)")

    assert p.get_delta_count() == 3
    assert len(p.delta_records[0]) == 2
    assert len(p.delta_records[1]) == 1


def test_append_event() -> None:
    p = Persistence()
    p.append_event("death", {"pos": (0, 0, 0)})
    p.append_event("rebirth", {"pos": (5, 0, 5)})

    assert p.get_event_count() == 2
    assert p.event_log[0]["seq"] == 0
    assert p.event_log[1]["seq"] == 1


def test_budget_check() -> None:
    p = Persistence()
    assert p.check_budget(512.0) is True  # exactly at budget
    assert p.check_budget(512.1) is False  # over budget
    assert p.check_budget(100.0) is True


def test_dirty_flag() -> None:
    p = Persistence()
    assert p.save_dirty is False
    p.record_delta(0, "test", None, "value")
    assert p.save_dirty is True
    p.append_event("test", {})
    assert p.save_dirty is True


if __name__ == "__main__":
    test_record_delta()
    test_append_event()
    test_budget_check()
    test_dirty_flag()
    print("All persistence logic tests passed.")
