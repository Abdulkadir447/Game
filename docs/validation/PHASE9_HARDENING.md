# Phase 9 — Hardening (4 GB / 1.10 GHz)

**Depends on:** Phase 8 complete
**Blocks:** Phase 10 (art gate)

## Goal

Prove the demo doesn't fall over on the floor spec.

## Tasks

### 9.1 — 10-minute soak
Run `tools/soak_test.py --duration-seconds 600 --greybox` headless.
- Record frame times, peak memory, chunk count, load times
- Zero crashes, zero script errors

### 9.2 — Memory ceiling test
- Peak RSS must stay under 1.5 GB (4 GB total, leave headroom for OS)
- Memory flat over the 10-minute soak (no unbounded growth)

### 9.3 — Hitch counter
- Zero hitches over 12 ms during the soak
- Streaming hitch under 6 ms per frame

### 9.4 — Save-thrash test
- Rapid save/load cycle 100 times
- No corruption, no lost deltas
- Save file stays under 512 KB

### 9.5 — Floor-spec capture
- Commit `docs/validation/soak-baseline.json` with real measured numbers
- Capture screenshots of the greybox demo at 720p30

## Acceptance

| Criterion | Threshold |
|-----------|-----------|
| Soak duration | 10 minutes clean |
| Peak memory | Under 1.5 GB |
| Max hitch | Under 12 ms |
| Streaming hitch | Under 6 ms per frame |
| Save size | Under 512 KB |
| Save/thrash | 100 cycles, zero corruption |

**Blocked by:** Godot must be fixed to run the soak test.

## Never cut

- Persistence
- Deterministic rebuild
- Headless tests
- Budget table
