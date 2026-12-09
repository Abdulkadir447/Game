# A · Product definition — decisions and honest implementation status

This page covers **A1–A12**. [Section B](ERA_SYSTEM.md) has now also been supplied;
C–G have not been supplied and are not invented.
Machine-readable decisions/status: `assets/rules/product_a.json`.

## User decisions resolving conflicts

- **A2:** select a role with **every new body**, including same-era rebirth.
- **A9:** user will provide realistic human models. Existing stylised supplied
  characters remain **temporary placeholders**, not a completed realism requirement.
- **A10 amended:** ordinary gameplay is local, but death judgment **requires hosted
  OpenRouter**. Consequently the full loop requires internet and is not wholly
  self-hosted/offline. The requested free model's availability/quotas are not guaranteed.
  No live Judge/model/authentication is implemented or called yet; no paid fallback
  is authorised. The current legacy demo's offline judgment is not that final service.

## A1–A12

| Item | Decision / implementation | Not finished |
|---|---|---|
| A1 | Optional contract and free exploration retained; roles do not determine a guaranteed winner. | Full open world, autonomous hero/villain simulation and emergent outcomes. A live local worker/resource/research sandbox now runs, but the finite village/forest is still a prototype. |
| A2 | Hero/villain/extra selection now appears in the playable start UI, is journalled per body, and resets on rebirth—even in the same era. Past roles impose no restriction. | Searchable trait/custom-definition creation now works; hosted semantic approval and final economy integration remain pending. See [A2 characters](CHARACTERS_A2.md). Selecting a label alone does not create full role-specific world AI. |
| A3 | Configured, once-per-body luck mechanism implemented. An approved versioned probability and explicit uniform skill pool are required; draw receipt replays without reroll and changed-policy saves fail validation. Award starts at tier 1. | Production probability/pool, prepared skills and actual activation are unconfigured. No real draw occurs in the village yet. Existing starter Echo is test equipment, **not** an extra's luck reward. |
| A4 | Previous `EraLedger` foundation permits all three roles to buy approved cheat items if affordable, with no moral-history restriction. | Approved prices, skill catalogue and live Judge/economy wiring. |
| A5 | First-person gameplay remains unchanged. | Preserve it in later features; overhead CI review images are not a player camera. |
| A6 | Strict PG design retained; civilians/children are not player combat targets. | Every new asset, dialogue, voice and model response still requires content review. A schema check cannot guarantee PG language. |
| A7 | Movement, aim, sword contact/recovery and finite Echo remain player-operated. Academy enrollment gives no automatic Faith/research/techniques. | Full technique depth, spell creation/combat, pills and advanced crafting. Manual material/procedure experiments now work in the local sandbox. Old Orin scoring is labelled **legacy**; it is not a finished manual-research system. |
| A8 | Fresh bodies start in a real academy courtyard/exterior on the current map. Stay/enroll voluntarily, withdraw without a fee, or walk away immediately. Enrolled students can explore without automatic expulsion. No lesson gates the hunt. | School interiors, curriculum, actual instruction/research and final academy-specific assets. Current exterior reuses a supplied cottage mesh. |
| A9 | Existing models explicitly identified as temporary. | User-provided realistic humans, rights review, fitting/rigging/animation work and believable behaviour/presentation. No photoreal humans are claimed. |
| A10 | Architecture now explicitly records local ordinary play plus **required** hosted Judge. Current new rules stay unconfigured. | Provider integration, approved rubric/model, private credentials, consent, outages/retries. No embedded key, paid service or hosted NPC inference is added. |
| A11 | Persistent ID/profile/memory data and explicit-budget proximity selection implemented/tested with 500 and 1,500 **synthetic fixtures**. The live roster now includes nine authored identities plus 491 generated draft profiles with the user’s traits; nearby reused bodies and the directory expose that content. Inactive selection does not delete identity/memory. | Generated-content review/refinement, unique realistic bodies/voices, deeper schedules/world placement and actual NPC inference. Draft IDs do not count as authored people. **The game does not yet contain 500 completed characters.** |
| A12 | Reporting the hunt now opens a **contract receipt**, not a final ending; continuing this life stays available. No forced restart or victory by role. | Full long-term emergent outcomes and activated endless era loop. |

This table is deliberately not “12/12 complete.” A product goal, reusable mechanism,
test fixture and finished playable feature are different things.

## Play the new start

Fresh prototype lives begin in the **Linden Academy courtyard**. Choose a role,
enroll or leave; role choice may be deferred while exploring and reopened from
Pause → Role / academy. [E] near the academy sign opens the same choices.
Leaving the grounds before enrolling records departure without penalty. Walking
away **while enrolled does not withdraw you**; withdrawal is explicit. Research,
classrooms, crafting and new skills are not faked by the enrollment button.

Older version-1 hunt checkpoints without the optional academy fields remain valid
and retain village entry, coins and life/hunt journals. New metadata is replay-
validated before any state is replaced; partial/corrupt metadata leaves the file
and current session state intact. Fresh body metadata is saved consistently even
between the legacy life model's rebirth event and camera reset. Rebirth resets
only the per-body role/attendance state, not the population or hunt completion.

Population profiles use external IDs, positions and witness-scoped text memories;
there is no automatic soul-link prompt. The nine original identities come from existing authored dialogue; 491 additional
profiles are generated content with contextual traits, goals and relationships. A caller may request nearby
IDs with an explicit radius and budget. The selector **does not** start models,
train/swap LoRAs or turn 1,500 synthetic profiles into an active 1,500-person town.
The actual inference budget remains unconfigured. Snapshot persistence is a small
prototype, not a production infinite-memory database or autonomous society.

## Scope that must remain visible

- No fixed narrative ending is imposed, but the current map is still bounded.
- Current contract/legacy Faith rules remain a prototype, not the approved final rubric.
- Luck tests use **TEST-ONLY** 0%/100% policies; they are not selected launch odds.
- A saved draw is validated against its exact approved policy hash. Missing/changed
  policy needs an explicit migration, never a silent reroll or a free power.
- Current stylised models and academy building are temporary—not visual realism.
- No HTTP/key/paid dependency is added by this section. Required OpenRouter judgment
  is a confirmed future dependency, not a functioning feature today.
- C–G, realistic human assets and approved launch luck/skill data remain required inputs.

Validated revision `e234369`: **64 Product A domain checks, 132 village checks,
73 era-foundation checks, 73 Python checks, 49 GDScripts / 0 broken**.
[Engine evidence, actual academy image and limitations](validation/product-a/README.md).

Section B decisions and the separate era/tactical foundation are now recorded in
[Era system](ERA_SYSTEM.md). The A validation counts above are historical, before
that change; they do not certify completion of B or autonomous world simulation.

**Live simulation update:** [World simulation](WORLD_SIMULATION.md) now documents
working adult NPC resource/research/adoption/founding, manual experiments and the
scene death-gate bridge. This advances A1/A7/A12, but is not the complete open world,
finished autonomous 500-character society, unrestricted invention or approved hosted Judge economy.

Latest world-simulation validation (`fe89dd2`) retains **139 village / 64 A checks**,
plus **77 simulation domain / 30 simulation scene / 89 Python checks**, all passing.
[Results and actual capture](validation/world-simulation/README.md).

## Character-authoring update

[A2 creator and 500 profiles](CHARACTERS_A2.md) now supersede the earlier
fixture-only population description. The [proposed review checklist](CHARACTER_REVIEW_DRAFT.md)
is awaiting your approval; no final semantic AI review is claimed.
