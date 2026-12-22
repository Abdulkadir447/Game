# Feature freeze — Phase 0 baseline

**Effective immediately.** No new gameplay features, art, audio, or systems work is
merged until Phase 0 passes and the baseline budget table is committed.

## What is frozen

- All gameplay systems: contract flow, death, settlement, rebirth, creation block
- All world systems: chunk streaming, navigation, population LOD, persistence
- All content: models, textures, audio, scenes, scripts
- The `arena/af0fa675-game` branch accepts only Phase 0 baseline work

## What is allowed (Phase 0 only)

- `--greybox` flag implementation
- `tools/soak_test.py` and `tools/soak_test.gd` harness
- `docs/validation/budget-table.json` frame budget table
- CI wiring for the soak test (non-blocking, then blocking)
- Bug fixes that do not change behavior or add features
- Documentation updates

## Exit criteria

Phase 0 is complete when:

- Baseline numbers are committed (`docs/validation/budget-table.json`)
- `--greybox` flag works in both scenes (VillageDemo and LifeCourtyard)
- Soak harness runs the full 256 m slice headless without crashing
- Soak test is wired into CI as non-blocking

Only then does Phase 1 (chunk foundation) begin.

## Hardware target

Floor spec: **4 GB RAM, 1.10 GHz CPU**, integrated graphics, 720p30.
Frame budget: **50 ms**. All baseline numbers are captured on this target.
