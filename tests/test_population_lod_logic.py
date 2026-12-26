"""Pure-Python mirror of scripts/population_lod.gd tier logic."""


class PopulationLOD:
    ACTIVE_RADIUS: float = 20.0
    SIMULATED_RADIUS: float = 80.0
    MAX_ACTIVE: int = 6

    def __init__(self) -> None:
        self.profiles: dict[str, dict] = {}
        self.active_npcs: dict[str, dict] = {}
        self.simulated_npcs: dict[str, dict] = {}
        self.virtual_npcs: dict[str, dict] = {}
        self.player_position: tuple[float, float, float] = (0.0, 0.0, 0.0)

    def register_profile(self, profile_id: str, position: tuple[float, float, float], schedule: list) -> None:
        self.profiles[profile_id] = {
            "position": position,
            "schedule": schedule,
            "state": "virtual",
            "last_tick": 0.0,
        }

    def set_player_position(self, pos: tuple[float, float, float]) -> None:
        self.player_position = pos
        self._update_tiers()

    def _dist(self, profile_id: str) -> float:
        p = self.profiles[profile_id]["position"]
        dx = p[0] - self.player_position[0]
        dy = p[1] - self.player_position[1]
        dz = p[2] - self.player_position[2]
        return (dx * dx + dy * dy + dz * dz) ** 0.5

    def _update_tiers(self) -> None:
        new_active: list[str] = []
        new_simulated: list[str] = []
        new_virtual: list[str] = []

        for pid in self.profiles:
            dist = self._dist(pid)
            if dist < self.ACTIVE_RADIUS:
                new_active.append(pid)
            elif dist < self.SIMULATED_RADIUS:
                new_simulated.append(pid)
            else:
                new_virtual.append(pid)

        self._promote_to_active(new_active)
        self._promote_to_simulated(new_simulated)
        self._demote_to_virtual(new_virtual)

        while len(self.active_npcs) > self.MAX_ACTIVE:
            self._demote_excess_active()

    def _promote_to_active(self, ids: list[str]) -> None:
        for pid in ids:
            if pid in self.active_npcs:
                continue
            state = {}
            if pid in self.simulated_npcs:
                state = self.simulated_npcs.pop(pid)
                if isinstance(state, dict) and "state" in state:
                    state = state["state"]
            elif pid in self.virtual_npcs:
                state = self.virtual_npcs.pop(pid)
                if isinstance(state, dict) and "state" in state:
                    state = state["state"]
            self.active_npcs[pid] = {"position": self.profiles[pid]["position"], "state": state}

    def _promote_to_simulated(self, ids: list[str]) -> None:
        for pid in ids:
            if pid in self.simulated_npcs:
                continue
            if pid in self.active_npcs:
                state = self.active_npcs.pop(pid)
                self.simulated_npcs[pid] = state
            elif pid not in self.virtual_npcs:
                self.simulated_npcs[pid] = {}

    def _demote_to_virtual(self, ids: list[str]) -> None:
        for pid in ids:
            if pid in self.virtual_npcs:
                continue
            if pid in self.active_npcs:
                state = self.active_npcs.pop(pid)
                self.virtual_npcs[pid] = state
            elif pid in self.simulated_npcs:
                self.virtual_npcs[pid] = self.simulated_npcs.pop(pid)
            else:
                # Profile exists but was never promoted — initialize as virtual
                self.virtual_npcs[pid] = {}

    def _demote_excess_active(self) -> None:
        sorted_ids = sorted(
            self.active_npcs.keys(),
            key=lambda pid: self._dist(pid),
            reverse=True,
        )
        while len(self.active_npcs) > self.MAX_ACTIVE and sorted_ids:
            pid = sorted_ids.pop()
            state = self.active_npcs.pop(pid)
            self.simulated_npcs[pid] = state

    def get_active_count(self) -> int:
        return len(self.active_npcs)

    def get_profile_count(self) -> int:
        return len(self.profiles)


def test_tier_assignment() -> None:
    lod = PopulationLOD()
    lod.register_profile("npc1", (5.0, 0.0, 5.0), [])
    lod.register_profile("npc2", (50.0, 0.0, 50.0), [])
    lod.register_profile("npc3", (200.0, 0.0, 200.0), [])
    lod.set_player_position((0.0, 0.0, 0.0))

    assert "npc1" in lod.active_npcs
    assert "npc2" in lod.simulated_npcs
    assert "npc3" in lod.virtual_npcs
    assert lod.get_active_count() == 1


def test_active_cap() -> None:
    lod = PopulationLOD()
    for i in range(10):
        lod.register_profile("npc%d" % i, (float(i * 3), 0.0, 0.0), [])
    lod.set_player_position((0.0, 0.0, 0.0))
    assert lod.get_active_count() <= 6


def test_promote_demote_preserves_state() -> None:
    lod = PopulationLOD()
    lod.register_profile("npc1", (10.0, 0.0, 10.0), [])
    lod.set_player_position((0.0, 0.0, 0.0))
    # npc1 is active
    assert "npc1" in lod.active_npcs

    # Move player away - npc1 should demote through simulated to virtual
    lod.set_player_position((500.0, 0.0, 500.0))
    assert "npc1" in lod.virtual_npcs
    assert "npc1" not in lod.active_npcs

    # Move back - npc1 should promote back to active
    lod.set_player_position((0.0, 0.0, 0.0))
    assert "npc1" in lod.active_npcs


def test_no_state_loss_across_demote_promote() -> None:
    lod = PopulationLOD()
    lod.register_profile("npc1", (10.0, 0.0, 10.0), [])
    lod.set_player_position((0.0, 0.0, 0.0))
    # Give npc1 some state
    lod.active_npcs["npc1"]["state"]["custom"] = "data"

    # Demote and promote
    lod.set_player_position((500.0, 0.0, 500.0))
    lod.set_player_position((0.0, 0.0, 0.0))

    assert "npc1" in lod.active_npcs
    assert lod.active_npcs["npc1"]["state"].get("custom") == "data"


if __name__ == "__main__":
    test_tier_assignment()
    test_active_cap()
    test_promote_demote_preserves_state()
    test_no_state_loss_across_demote_promote()
    print("All population LOD logic tests passed.")
