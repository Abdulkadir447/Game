# A runtime integration — actual Godot game code

The village now executes the following native GDScript paths. These are not Python-only fixtures or documentation switches.

## Play the changes

1. Choose **Extra** for a new body. The game commits one 60/30/9/1 draw with its seed, RNG version, original tier, era and original pool hash/version. The current real pool contains **zero** built powers, so the result is explicitly **pending**, with no power or currency award.
2. Read it in the HUD, Academy → **View saved extra draw**, or Pause → **Extra luck / saved grants**. The pending receipt is also shown during legacy reincarnation. Continue exploring, enrolling or rebirthing; pending luck does not block these actions.
3. Save/load retains the exact receipt. Repeated role/menu actions do not reroll. Old pending receipts survive new bodies; heroes/villains do not receive extra draws. Explicit Replay is the only ordinary UI action that clears this run's history.
4. Open **Define this character / traits**. The real editor now displays conditional v1 body/trait prices as the selection changes; it rejects a ninth trait and overlength definitions without replacing the saved draft. The price is explicitly a **quote**, not a purchase or semantic approval. Old demo Faith/coins cannot fund v1 purchases.
5. Academy → **Manual blade lesson** → start. Walk to the north-gate straw dummy, aim and land an actual sword contact, let the blade recover, withdraw beyond range, then return for another aimed contact. Opening the menu, enrolling or repeatedly hitting without withdrawing cannot complete it.
6. Lesson progress saves per body. A new body must perform its own movement. No Faith, stat bonus, automatic technique or paid muscle-memory carry is awarded.

No gameplay touch buttons, third-person camera, forced academy enrollment or required hunt lesson were added. The dense forest, nine authored residents, children/elders and four encounters remain.

## Runtime code

- `scripts/v1_rulebook.gd`: native canonical/hash-checked approved JSON tables; trait/body/carry quotes, era/sovereignty/debt eligibility and one-step retirement helper. Cached rules are copied to callers and remain fixed for the running process.
- `scripts/v1_luck.gd`: versioned seeded rejection-sampling RNG, receipts, pending FIFO, minimum active built/tested pool, no same-era duplicate powers, original-tier retirement restoration, immutable existing holdings and journal-replay validation.
- `assets/rules/eligible_powers_v1.json`: deliberately empty live pool. The proposed forty powers are **not** enabled by a test flag or catalogue count.
- `scripts/academy_practice.gd`: manual lesson state machine, per-body event history and replay validation. Progress is driven by scene-confirmed sword contacts and movement, not completion buttons.
- `scripts/village_demo.gd`: actual role selection, HUD/menu/reincarnation, input/combat, load/save and lesson wiring. Checkpoint adoption remains atomic across independent subsystems. A v1 feature marker distinguishes removed required metadata from genuinely older checkpoints.
- `scripts/character_creator_panel.gd`: live native quotes and draft bounds, with opaque/readable menu presentation.

The queue's eligibility input is trusted engine/publisher data, not LLM output or background claims. Local replay checks detect inconsistent saves; they are not authenticated anti-cheat or production segmented infinite storage. Power activation is not implemented by a receipt, and no real power is granted from the empty live pool.

## Validation

- Local Python suite: **220 passed**, including the prior reference/harness suites. These are not engine or language-model results.
- First exact Godot 4.3 run at `8a8b876`: **43 new native checks +26 new scene checks**, all passing, together with existing regressions. [Successful run](https://github.com/Abdulkadir447/Game/actions/runs/48311279730). See `initial-native-engine-results.json`.
- Lesson/metadata run at `f7e018e`: **53 native +38 scene gameplay assertions passed**, but the workflow **failed** on one resource retained at exit. The failure is preserved in `lesson-precleanup-results.json`, not reported as a green build. Finite-effect test teardown and verbose diagnostics were added afterward.
- Final exact **Godot 4.3** validation at **`10879ba`**: **53 native domain checks +42 actual scene checks passed; 66 scripts compiled /0 broken**. Existing village139, creator56+30scene, world simulation77+30scene, era/control/combat/regression checks also passed. Both workflow jobs succeeded. [Successful final run](https://github.com/Abdulkadir447/Game/actions/runs/48314288958), Godot job148339407522. `final-engine-results.json` preserves the actual summary.
- The retained-resource failure is resolved in the final run: finite effects finish before test teardown, and verbose engine diagnostics remain enabled. Real menu backgrounds were made opaque for readability; captures explicitly use a1280×720 window and wait for frame completion.
- CI uses software OpenGL, **not target-PC performance evidence**. No production FPS/VRAM, model quality, real local/hosted inference or provider qualification is claimed.

`creator-preview.jpg` is a reconstructed thumbnail of the real first-run Godot renderer capture. `luck-menu.jpg` and `manual-practice.jpg` are recovered final-run renderer thumbnails. None is generated artwork. Full-resolution PNGs and logs are in the successful workflow's artifact.

Updated clean Godot source: `exports/KanoDash-Prototype.zip`; package size/hash and runtime revision are recorded in `source-package.json`. This is **source, not an EXE/APK**. Reference CC0 source meshes remain quarantined/excluded; no new user-PC Python/model dependency is required for these features.

## Still not completed

The final v1 Judge/settlement/purchase/review loop is not substituted with the old economy or reference fixtures. Hosted/session/privacy qualification, the required one real ~1B transport smoke, actual forty powers/activation, full semantic/tokenizer/default/reopen review, production human rig/animation/content and broader open-world/deep academy systems remain unfinished. This delivery completes the specified **draw/pending game wiring, conditional quote UI and basic manual lesson**, not all A1–A12.
