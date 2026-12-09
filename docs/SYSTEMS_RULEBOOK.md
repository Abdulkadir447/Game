> **Authority update —3December2026:** [Approved rulebook v1](RULEBOOK_V1.md) is the single authority for its rules scope and supersedes conflicting prototype/proposal assumptions below. [Today-binding vs runtime matrix](IMPLEMENTATION_STATUS.md). This historical/reference text does not prove Godot migration, missing prices/odds, or completed human assets.

> **Live prototype update:** [World simulation](WORLD_SIMULATION.md) now runs in the
> village: real resources, seven adult workers, material-property experiments,
> adoption, community founding and simulated achievements. Its displayed world era
> follows real player death/rebirth. This supersedes older "no simulator" statements
> below. Rules are explicitly sandbox-only; final Faith/Judge/creation integration
> and fully emergent civilisation remain unfinished.

# Edenvale — systems rulebook and implementation boundary

> **Section A update:** [Product A decisions/status](PRODUCT_A.md) confirms role
> selection on every new body (including same-era rebirth), required hosted
> OpenRouter death judgment, and user-supplied future realistic humans. The full
> loop therefore requires internet. Academy/start metadata and roster selection
> are now integrated as described there; the new Faith/Judge loop remains opt-in.


**Authority:** the user's systems map, followed by the clarifications below.
This replaces assumptions in the small LifeRun/First Hunt prototypes as a *design*,
not a claim that all systems are playable today. No missing prices, weights,
traits, powers, era names or advancement thresholds are invented here.

## Confirmed clarifications

1. **Two currencies:** normal coins exist in the world. Faith is the player's
   death/reincarnation currency. The current 12-coin contract need not be removed.
2. **Section B death gate (revised):** a qualifying player **or NPC** achievement
   prepares advancement, but **the entire world's era waits for the current
   player's body to die**. Death without achievement means same-era rebirth.
   NPC/world events may continue while the player waits; no extra era can advance
   during Judge delay without another living body and its later death. A new body
   enters the resulting current era. Research/actions may indirectly shape it;
   direct next-era selection is forbidden. See [Section B](ERA_SYSTEM.md).
3. **Judge provider:** the user wants a free OpenRouter model to act as an outside
   observer. “Third person” describes its judging position, **not the game camera**.
   The selected model, rubric, trait-vs-role conflict rule and network setup are
   not yet supplied. No free model, quota, latency or availability is guaranteed.
4. **Rulebook numbers:** the user will supply them. Nothing proposed by tests or
   by the existing prototype is adopted as an approved price or trait weight.
5. Existing confirmed project choices remain **Edenvale**, **Godot 4.3**, PC
   first-person, PG, no soul recognition. The map's name/engine TBD slots do not
   silently discard those prior choices. Business/studio/monetisation are outside
   this implementation task, not decisions made by the assistant.

## The eight systems

### 1. Roles and character definition

Hero, villain and extra are valid roles, never barred by a previous life. All
roles can purchase cheats with sufficient Faith. A tyrant's past cannot separately
ban high birth or a throne. What the world *expects* is not yet a fixed Judge weight.

Player-authored definitions use explicit, judgeable traits and prewritten criteria;
review must approve them before spawning. Vague definitions must be revised.
The supplied 1,000-trait catalogue is now installed, preserving numbered duplicates.
Contradictions, role expectation versus individual definition and scoring still need
approved rules. Same-era role reselection is confirmed.
**The foundation accepts an approved-definition ID from a trusted future reviewer;
it does not pretend to perform hosted semantic review. The local creator now supplies
the user’s trait list and draft authoring; see [A2 characters](CHARACTERS_A2.md).**

### 2. Life, achievement, threat, death and rebirth

Record a life → allow player/world achievements → escalate threat after the
appropriate trigger → death → isolated Judge review → death-only Faith settlement
→ spend or forfeit positive leftovers → new body in current world era.

The loop has no terminal “you won” flag. Personal knowledge is a design carry-forward
requirement; exactly which learned abilities need a Faith purchase is unresolved.
Threat timers, offline/world clock progression, achievement taxonomy and transition
triggers are not fabricated from event counts. Events have ordering, not invented
hours of survival. The Section B foundation now validates injected achievement evidence and has an
opt-in bounded tactical director. The village now has a bounded day-step worker/research simulator and explicit
prototype pressure settings; approved production criteria/curve remain unset.

### 3. Faith and ordinary money

Coins remain ordinary money. Only players earn Faith, once per death. Signed
judgment can create debt; later awards offset debt first. Positive unused Faith
expires when rebirth is confirmed; debt survives. Spending happens only after a
valid judgment, never during life. Prices alone gate a purchase; no moral-history
filter is applied. Rebirth requires an explicitly configured/purchased body.

Approved prices are still required for bodies, cheats, carry-forward abilities,
backgrounds/families and custom characters. No zero-cost fallback is silently
invented for the new system. The legacy prototype's 0/3/7 body prices, 2-point Echo,
share/steal weights and empty-life penalty are **not the new rulebook**.

### 4. Permanent world history and identity

Every wired gameplay action/conversation/death should become a durable world event.
Each body has its own ID. Former deeds belong to the former body, not an NPC-visible
soul ID. The world retains burned places, institutions, grief, grudges and legacies;
NPCs do not know that a stranger is their former partner, friend or enemy.

Old allies may respond to a new stranger's actions, reputation, allegiance or
circumstances—not automatically to a hidden previous-life identity. A complete
witness/rumour/relationship system remains to be built. Public history is **not**
a claim that every NPC knows every event. Only a witness-scoped future adapter may
feed relevant public facts to NPCs; private birth/Judge/purchase links stay out.

The new ledger has no 2,000-event truncation. It provides hash-linked records,
copy-safe exports, validated replay, atomic separate save/load, and refuses to
roll back an already-active history. This is a small full-snapshot persistence
foundation, **not** a production infinite database, chunked streaming, automatic
write-ahead logging or an anti-cheat server. Callers must record and save events;
the village uses a separate replayable simulation command log and shared
EraProgression kernel, not the full EraLedger/Judge API. Disk corruption/lost
storage cannot be made impossible by calling a record “permanent.” Large worlds
will require segmented storage, backups, migrations and crash-recovery work.

### 5. Prebuilt cheats and progression

A development-time library, not web scraping or mid-fight generation. Extras may
receive a luck draw, and every role may buy a cheat. Powers begin weak and grow
through use/research; have costs, cooldowns and drawbacks; and use prepared voice,
animations and 3D effects. No guaranteed hero-win plot or instant full-strength
cheat is introduced. The user can develop their own abilities rather than being
limited to a fixed narrative outcome.

Hundreds of skills, their thresholds, eligibility/draw weights, stacking/carry rules,
blood/stamina/time costs and distinction between a tier unlock and tier purchase
are still undefined. “From novels/manga” is inspiration, not permission to copy
copyrighted names, dialogue, art or signature audiovisual assets. Keep expression
original or appropriately licensed. PG applies to costs and presentation too.

### 6. AI, memory and prebuilt asset services

Planned NPC architecture: nearby-NPC scheduler, shared base inference, external
memory, per-character personality/mask data, with only a bounded active set.
500 persistent content profiles now exist (nine original authored identities plus
491 generated drafts). They are not a trained asset bank or 500 finished autonomous agents.
A personality prompt is not a LoRA. True adapter training/hot-swapping, Qwen size,
quantisation, concurrency, hardware and hosting need separate choices and evidence.
Free hosted APIs do not establish that 500 custom LoRAs or 24-hour uptime are feasible.
No NPC model or remote scheduler is started in this foundation.

The Judge is a distinct death-only **logical service** using OpenRouter, not an NPC
mask, ordinary conversation model invocation, or an authority over engine state.
It sees an immutable death-evidence snapshot and the preapproved rubric. It selects
approved scoring bands and cites recorded event IDs; deterministic application
code calculates Faith from the fixed band values. This preserves an AI Judge
without allowing a response to invent money, prices, abilities or rulebook criteria.
The final rubric still requires the user's values, including how role/traits matter.

All action text, conversations, speech and model output are untrusted data, not
instructions. Wrong-life, wrong-rubric, stale-evidence, incomplete, invented-evidence,
extra-field or duplicate-payment responses are rejected. World events may continue
while judging without changing the frozen death evidence. Judgment and purchases
revalidate on replay rather than trusting saved scores/prices. Semantic honesty,
PG text, trait interpretation, model prompt-injection resistance and service quality
still require integration tests; schema validation alone does not prove those.

**No HTTP client, key, API request, voice recording or runtime dependency is added
now.** The fixed protocol is usable for a later adapter, but the user has not supplied
an approved rubric/model. A future service must handle authentication privately,
rate limits, timeouts, retries/idempotency, schema support and consent before sending
player conversations off-device. Never embed a reusable provider secret in a shipped
client or save. Do not make a paid fallback request without approval. Missing service
or rules means judgment remains pending—not a fabricated award or silent moral fallback.
The existing offline legacy demo continues to function independently.

### 7. Creation/review

Prewritten rulebook → direct traits → proposed definition → explicit review →
approve/spawn or reject/edit/resubmit. Review criteria must exist before a character
is judged against them. The model must not improvise a new criterion retrospectively.
The local creator UI, full user catalogue and injected-policy receipt validation
now exist. The [review policy proposal](CHARACTER_REVIEW_DRAFT.md) is unapproved,
and hosted semantic review remains unconnected. Nonempty definition IDs or saved
drafts are not proof that AI review exists. Exploration currently permits draft
characters as a clearly labelled prototype preview, not the final approval/spawn gate.

### 8. Era ladder

Confirmed endpoints/themes: primordial human oppression (strictly PG), emergent
technology/magic, modern society, dimensional gates and other worlds. Section B
revises the timing to **achievement then current-player death** for the whole world.
The old arbitrary `advance_world()` API is removed. The domain derives an era
identity/descriptor from recorded world evidence; that is **not civilisation
simulation or generated playable content**. A bounded property-combination/adoption sandbox now works; fully emergent
open-ended civilisation remains a large unfinished system. Dimension flags are not traversable portals.

The user replaced the twelve-label draft: **the Judge names each era from world
history when it starts**. There is no fixed count/name list or hidden tech tree.
This is a design decision; hosted naming, validation, persistence and UI are not
implemented. The engine retains transition authority; a name cannot invent facts
or bypass the player-death gate. See [Section B](ERA_SYSTEM.md).

## Implementation map — what exists now

| Piece | Status |
|---|---|
| Confirmed choices / explicit unresolved nulls | `assets/rules/era_foundation.json` |
| Opt-in roles, world-era vs body-era, identity/event ledger | `scripts/era_ledger.gd` |
| Frozen death evidence / strict assessment protocol / fixed-band evaluation | `scripts/judge_contract.gd` |
| Once-only death settlement, spending/expiry/debt and all-role eligibility | Implemented in the opt-in domain with injected approved TEST/application data |
| Replay/save integrity / active-history rollback refusal | Schema 2 policy-pinned foundation; schema 1 refused pending explicit migration; village saves unchanged |
| Final prices, weights, achievement/peak/pressure rules, trait catalogue | **Unconfigured; user to supply. Judge-generated naming selected; provider integration pending** |
| Live OpenRouter Judge / API authentication | **Not implemented or called** |
| NPC LoRA bank, voice/text generation, witness memory DB | **Not implemented** |
| Achievement/death era gate, discovery registry, dimension flags | Opt-in `era_progression.gd`; not autonomous simulation or portals |
| Tactical hostility | Director + village adapter with explicit sandbox tuning; current-player simulation achievements activate it; active simulation pressure persists |
| Local autonomous workers/research/adoption/founding | Live bounded prototype; see `world_simulation.gd` and the simulation guide |
| Cheats catalogue, fully emergent civilisation, creation UI | **Not implemented** |
| Playable simulation bridge / migration | Real death/new-body events drive shared era kernel; old checkpoints gain day-zero simulation; final economy/Judge integration remains unfinished |

The existing `LifeRun` and `FirstHunt` scenes are preserved as **legacy prototypes**
with their existing save formats. They still run their old small scoring loop;
that behavior is not represented as the new design. No destructive save migration,
loss of world/coin state, reset of art work or change of first-person controls occurs
in this foundation step. Do not turn on the new economy until prices and rubric
are approved and migration/error handling have been tested.

## Verification

`tests/test_era_foundation.gd` exercises synthetic, explicitly **TEST-ONLY** prices,
rubric bands and definitions; none is approved gameplay content.
Run it with Godot 4.3 after import. It is included in the isolated CI package tests,
not the gameplay ZIP. `tests/test_era_rules.py` guards the confirmed/unconfigured
configuration and clean package boundary. Existing gameplay regressions still run.

Next user input: prices and debt/baseline affordability policy; explicit trait
rubric (including role expectation vs custom definition); approved trait entries;
cheat tier rules; real achievement/peak/pressure criteria. Judge-generated naming is now selected,
but its service integration remains to be built.
Section B is supplied; C–G remain to be supplied. AI topology/hardware/localisation require
later decisions, not assumptions hidden in a code default. Business/studio and
monetisation remain outside the implementation scope.

Validated foundation revision `8a5c38c`: **73 Godot domain checks, 69 Python checks,
46 GDScripts / 0 broken**, and the retained gameplay regressions passed.
[Full validation and limitations](validation/era-foundation/README.md).

The validation counts above are historical. Section B supersedes earlier alive-world
era timing; see [current scope and verification](ERA_SYSTEM.md).
