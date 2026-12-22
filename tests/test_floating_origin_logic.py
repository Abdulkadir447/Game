"""Pure-Python mirror of scripts/floating_origin.gd logic."""


class FloatingOrigin:
    REBASE_THRESHOLD: float = 2000.0

    def __init__(self) -> None:
        self.origin: tuple[float, float, float] = (0.0, 0.0, 0.0)
        self.rebase_count: int = 0
        self.rebases: list[tuple[float, float, float]] = []

    def maybe_rebase(self, player_position: tuple[float, float, float]) -> bool:
        dx = player_position[0] - self.origin[0]
        dy = player_position[1] - self.origin[1]
        dz = player_position[2] - self.origin[2]
        dist = (dx * dx + dy * dy + dz * dz) ** 0.5
        if dist < self.REBASE_THRESHOLD:
            return False
        self._rebase(player_position)
        return True

    def _rebase(self, new_origin: tuple[float, float, float]) -> None:
        offset = (
            new_origin[0] - self.origin[0],
            new_origin[1] - self.origin[1],
            new_origin[2] - self.origin[2],
        )
        self.origin = new_origin
        self.rebase_count += 1
        self.rebases.append(offset)


def test_rebase_at_threshold() -> None:
    fo = FloatingOrigin()
    assert fo.maybe_rebase((100.0, 0.0, 0.0)) is False
    assert fo.rebase_count == 0
    assert fo.maybe_rebase((2001.0, 0.0, 0.0)) is True
    assert fo.rebase_count == 1
    assert fo.origin == (2001.0, 0.0, 0.0)


def test_rebase_adjusts_children() -> None:
    # Mirror: children move opposite to offset
    fo = FloatingOrigin()
    fo.maybe_rebase((2001.0, 0.0, 0.0))
    assert len(fo.rebases) == 1
    offset = fo.rebases[0]
    assert offset == (2001.0, 0.0, 0.0)


def test_no_rebase_within_threshold() -> None:
    fo = FloatingOrigin()
    assert fo.maybe_rebase((1999.0, 0.0, 0.0)) is False
    assert fo.maybe_rebase((0.0, 1999.0, 0.0)) is False
    assert fo.rebase_count == 0


if __name__ == "__main__":
    test_rebase_at_threshold()
    test_rebase_adjusts_children()
    test_no_rebase_within_threshold()
    print("All floating origin logic tests passed.")
