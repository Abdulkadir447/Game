# Edenvale — Section B: era system

## Confirmed decisions

- **The entire world's era waits for the current player's body to die.** A major
  achievement by the player **or an NPC** prepares a transition; it cannot advance
  the era while the body lives. This explicitly replaces the earlier alive-world
  advancement interpretation. Ordinary world events may still continue.
- Death without a prepared qualifying achievement means a new body in the **same
  era**, with a fresh role choice. No achievement means no automatic era jump.
- A player can wait instead of becoming the main achiever. NPC achievements count,
  but do not bypass that player-death gate. There is no survival deadline.
- Post-achievement hostility means **tactical encounter AI**, not ML training.
  Pressure may escalate, but must not impose death or unavoidable damage.
- No next-era selection menu. Research/actions may **indirectly shape** the future.
- Technology/magic are to emerge from player/NPC/world events, not a fixed hidden
  technology ladder. Dimension peaks open gates for continuation, not a final win.
- NPCs remember the old character's deeds, never identify the new body as the same
  soul. Strict PG applies to primordial oppression and all later content.

## Implementation boundary

This is a **domain foundation plus an opt-in encounter adapter**, not seventeen
finished gameplay features. `LifeRun` still drives the playable academy/village.
It has not been replaced by `EraLedger`; its old beacon-era behavior is legacy,
not a demonstration of B9. No production achievement criteria or pressure values
are enabled. No timer, dialogue, model response or four-monster contract grants
an era achievement. No live ML, hosted model or generation call was added.

`EraProgression` records trusted world-simulation facts, validates evidence against
injected approved/versioned criteria, and prepares one transition. Player identity,
current-era evidence, humanity-wide scope, unique facts and required fact kinds
are checked. Research fixtures require both discovery and improved standing.
These are **structural evidence predicates**, not a simulator proving that a race
lost power or an invention actually works. The future simulation must establish
those facts and attribution. Public scripting APIs are not a security/anti-cheat
boundary. Raw player/NPC/LLM claims must never be wired to those trusted APIs.

At death, `EraLedger` emits death plus a deterministic transition descriptor; replay
reconstructs both atomically. A hash-derived descriptor reflects accumulated facts
(including research), but **does not generate a civilisation, technologies, magic,
models, terrain, inhabitants or a playable modern era**. Discoveries remain records;
they do not unlock hidden tiers. Dimension peak facts currently open **state flags**,
not traversable portals. Autonomous NPC research and the world simulation remain
future work. There is no claim that hash descriptors satisfy fully emergent B16.

`AmbushDirector` provides nearest-participant selection, lead/side approach goals,
attack permits with a finite concurrency/gap budget, and capped step escalation.
The village adapter uses existing enemies, collision, visibility, leash, safe zone,
telegraph, contact-time hit checks and recovery; it does not spawn attackers or
force damage. Pause freezes its clock; judgment/body reset stops it. There is no
navmesh pathfinding, predictive learning, encounter spawning or difficulty balance
claim. Approved values are injected; all numbers in tests are **TEST ONLY**.
The adapter can only be activated by trusted code with a certificate for the current
player body/current era, not an NPC certificate. NPCs can independently prepare
world advancement without targeting the player's body as the achiever.
Director snapshot validation exists, but **village checkpoints do not save active
pressure yet**; no production pressure is enabled, and save/reload integration must
be completed before enabling it. Cross-system body IDs need a single authoritative
life loop, not merely matching strings in the adapter.

### Save compatibility

The separate foundation snapshot is now **schema 2**, pinned to the exact era-policy
hash. Replay rejects tampered evidence, forged eras, missing companion transitions,
changed rules and history rollback. Schema 1 foundation saves are **explicitly
refused**, because they allowed alive-world transitions; no silent reinterpretation
or destructive migration is attempted. Keep a backup for a future explicit migration.
The independent legacy village checkpoint format and older academy-less saves are
unchanged. Production segmented history/crash recovery remain future work.

## B1–B17 status

| Item | Current status | Still required |
|---|---|---|
| B1 Primordial, few weak humans under oppression | Initial era ID and PG constraint recorded | Playable primordial population, factions, liberation mechanics and reviewed PG portrayal; current village is not that society |
| B2 Many eras through modern society | Repeatable descriptor transitions, no fixed ending | Actual worlds/content and civilisation simulation, not just era IDs |
| B3 Major achievement prerequisite | Implemented/tested in opt-in domain, fail-closed without approved policy | Approved real criteria and authoritative world producers |
| B4 Limit/destroy another race's power | Configurable humanity-wide evidence path, synthetic test | Faction simulation and approved measurable conditions; no graphic depiction |
| B5 Research improves humanity's standing | Discovery + standing evidence path tested | Manual research, invention effects, validation and world adoption |
| B6 Humanity reaches highest era power | Configurable evidence path tested | Emergent power comparison/era ceiling rules, not arbitrary stat thresholds |
| B7 Post-achievement coordinated AI | Opt-in director + village steering/attack adapter | Approved tuning, integrated authoritative life loop, active-pressure persistence, encounter/nav design |
| B8 Rising but survivable pressure | Capped participation/concurrency; no direct damage or kill timer | Playtested balance and more encounter patterns; structural constraints alone do not prove fair difficulty |
| B9 Whole world waits for player death | Implemented/tested in opt-in ledger, including NPC achievements | Replace legacy village era logic after economy/Judge/save migration is approved |
| B10 No achievement → same era/new body | Implemented/tested in domain; per-body roles retained | Unified playable life loop |
| B11 Deeds remembered, no soul recognition | Body-attributed public history; private reincarnation receipts excluded | Witness/rumour/reputation integration; public log is not universal NPC knowledge |
| B12 Wait; NPC can become main achiever | NPC certificate path tested; player action not required | Autonomous NPC goals, actions and research; no synthetic hero spawned on a timer |
| B13 Progress without player achievement | NPC-prepared, player-death-gated transition tested | Real simulation producing NPC achievements |
| B14 No direct next-era choice | Direct advance API removed; evidence-derived descriptor, no selection UI | Meaningful simulated indirect consequences |
| B15 Peak opens dimension gates | Configured dimension identity/state flag tested | Peak rules, actual portals, destinations, traversal and continuation content |
| B16 Fully emergent tech/magic | Event discovery registry, no hidden fixed tech tiers | Core invention/research/adoption/civilisation simulation — **not implemented** |
| B17 Draft count/names for approval | Noncanonical 12-label proposal below | User approval/revision; names are NOT runtime progression rules |

## Proposed era labels — DRAFT, NOT CANON

**Proposal: 12 descriptive labels for the first dimension**, then an open-ended
continuation in other dimensions. These are vocabulary for recognising a world's
condition, **not mandatory sequential levels** or a hidden research tree. A world
may skip labels, combine them or deserve a new label based on its actual history.
If you want exactly twelve compulsory consecutive eras, that needs another design
decision because it would constrain the fully emergent requirement.

| # | Proposed label | Possible descriptive meaning, not an advancement rule |
|---|---|---|
| 1 | **Primordial Age** | Few vulnerable humans, oppressed by stronger peoples; PG portrayal |
| 2 | **Age of First Sparks** | Early human discoveries and collective survival knowledge |
| 3 | **Age of Unbound Clans** | Communities begin establishing autonomy and solidarity |
| 4 | **Age of Woven Settlements** | Durable settlements and exchanges of knowledge |
| 5 | **Age of River Crowns** | Larger institutions, rival societies and organised authority |
| 6 | **Age of Great Cities** | Dense centres of learning, trade, culture and conflict |
| 7 | **Age of Artificers** | Widespread invention through technology, magic or their combination |
| 8 | **Age of Linked Nations** | Long-distance networks and powerful competing societies |
| 9 | **Age of Industry and Aether** | Large-scale production and energy systems, whatever their discovered basis |
| 10 | **Age of Modern Convergence** | Complex modern society shaped by the world's own discoveries |
| 11 | **Age of the Planetary Horizon** | Humanity approaches the current dimension's demonstrated limits |
| 12 | **Age of Open Gates** | Dimensional travel becomes possible; the game continues elsewhere |

Names do **not** grant inventions or demand monarchies, industry, emancipation in
a prescribed century, or any inevitable outcome. The words “crowns”, “river” and
“aether” can be renamed if the emergent world does not support them. This table is
only a proposal for discussion; none of these twelve labels is loaded as a ladder.

## Validation

`tests/test_era_system.gd`: death gate, research/power/NPC evidence, same-era rebirth,
indirect descriptor influence, discovery/gate records, atomic replay, policy pinning,
schema refusal and bounded tactical behavior. `tests/test_village_demo.gd` also
exercises trusted pressure activation, pause, safe area, no forced damage, and death
reset alongside the existing real combat/checkpoint regressions. Tests supply
synthetic approved fixtures; **no launch criteria/pressure defaults are adopted**.

Remaining user inputs: approve/revise the draft labels; supply achievement/peak
criteria and pressure balance when ready; continue Sections **C–G**. The existing
Faith prices/rubric, realistic-human assets and required hosted Judge remain open.

Validated `5918038`: **76 Section B, 139 village, 73 era-foundation, 64 Product A,
80 Python checks; 52 GDScripts / 0 broken**, plus retained gameplay regressions.
[Engine evidence and exact limitations](validation/era-system/README.md).
