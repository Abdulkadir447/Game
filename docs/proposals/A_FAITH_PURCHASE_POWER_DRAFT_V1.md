> **Historical draft/screening:** superseded by the approved [rulebook v1](../RULEBOOK_V1.md) and its memo revisions. Original proposed prices and three-fallback policy below are not the active approved tables. Historical zero-call reports remain zero.

# Edenvale — Faith, purchases, carry-forward and power draft v1

**For approval. Proposed numbers are NOT enabled production rules.**

Your latest decisions supersede earlier conflicting proposals. In particular,
**role never scores; definition wins**. The debt restriction to poverty and blocked
cheat purchases is your new explicit exception to unrestricted band affordability.
No inference model, power catalogue, price or asset is claimed implemented by this document.

## 1. Approved shapes versus draft values

Approved: fidelity × stakes; separate capped impact bonus no greater than fidelity;
cited losses; zero for a life with no defining act; repeated breach creates debt;
debt limits rebirth to poverty and blocks cheats; positive remainder expires at
spend; band + trait pricing; purchase-and-use/research upgrade gates; free knowledge,
paid embodiment; at most two carry slots; guaranteed weighted engine draw for extras;
no tier-1 power resolves a scene alone.

**All values below, including thresholds, caps, default wording and prices, are proposals.**
The approved luck probabilities are the exception: those numbers came from you.

## 2. Faith assessment

### Per defining decision

| Axis | Draft value | Meaning |
|---|---:|---|
| Clear fidelity | +2 | Materially follows a written definition clause |
| Partial fidelity | +1 | Follows it, but incompletely; cite the limitation |
| Not assessable / irrelevant | 0 | Definition is silent, no real choice, or insufficient evidence |
| Clear breach | −2 | Materially breaks a written clause |
| Stakes: ordinary | ×1 | Real choice, small reversible consequences |
| Stakes: pressured | ×2 | Meaningful cost, resistance or competing obligation |
| Stakes: severe | ×4 | Serious risk/loss supported by the log |
| Stakes: exceptional | ×8 | Exceptional, independently evidenced consequence/risk |

Per-act fidelity `F_i = match_i × stakes_i`. Role is **not** an input to this formula.
The engine verifies ranges and arithmetic. The Judge must explain each assessment,
cite the exact clause ID/text and existing action-log line ID/text. The Judge returns
per-act scores and a total; an engine recomputation must match. Invalid scores are
not partially applied: discard the entire award and retry the same immutable request.

An act involving several traits is scored once as one decision, not once per synonym.
If its clauses genuinely conflict, the approved reconciliation clause decides how
it is assessed; otherwise log one unclaused-contradiction penalty, not duplicate fines.

### World impact — separate, never a replacement for fidelity

| Logged outcome | Proposed bonus candidate |
|---|---:|
| No independently verified lasting change | 0 |
| Lasting local change | +1 |
| Lasting community change | +3 |
| Broad, history-changing change | +6 |

Only acts with **positive** `F_i` are eligible. Each act's bonus is capped at its
positive fidelity score. The whole-life bonus is:

`B = min(12, max(0, sum(F_i)), sum(eligible capped act bonuses))`.

Thus `B` never exceeds the net fidelity component. No bonus for a big out-of-character
act. An engine outcome certificate, not the Judge's assertion, establishes world impact.

### Additional losses

| Loss | Draft penalty | Required evidence / protection |
|---|---:|---|
| Definition breach | Already in `F_i` | Do not levy a second generic breach fine |
| Contradiction with no reconciliation clause | −2 per decision | Cite both clauses and the action; no separate breach fine for the same contradiction |
| Meta-gaming | −4 per distinct decision | Cite body-accessible knowledge ledger and unavailable information actually used; never infer hidden player thoughts |
| Power used without its declared cost/limitation | −6 per incident | Cite acquisition version, activation and missing cost/limit evidence; valid engine should normally prevent it |
| Passive stretch | −1 per 20 active minutes; max −6/life | Engine logs a real unchosen defining opportunity plus an elapsed interval; exclude pause, menus, load, dialogue-reading, forced helplessness and awaiting judgment |

Proposed ordinary result: `award = sum(F_i) + B − additional penalties`.
Equivalent events from farming a manufactured loop do not become new defining acts.
Threshold proposal: **three clear breaches across three independent decisions** is
"repeated breach"; final award is then `min(−1, ordinary result)`, guaranteeing debt.
This explicit override prevents a stack of minor compliant acts erasing repeated breach.

**Precedence needing approval:** a life with no defining decision and no integrity
violation earns exactly 0, even after inactivity. Meta-gaming/illegal power use count
as defining integrity violations, so the zero rule cannot erase those penalties.
An award of 0 never clears debt inherited from a previous life.

### Worked assessments (not universal morality scores)

| Definition and recorded decision | Calculation | Result |
|---|---|---:|
| "I protect the weak"; protects someone under pressured stakes; lasting local outcome | `2×2 + min(1,4)` | +5 |
| "I abandon others when threatened"; materially does so under severe stakes, no lasting outcome | `2×4` | +8 |
| Role hero, definition says nothing about courage; retreats | Role contributes nothing; no other relevant claim | 0 |
| Villain, "kind to my family; villain is my public reputation"; helps family under ordinary stakes | `2×1` | +2 |
| "I keep my promises"; breaks a promise under severe stakes; broad world impact | `−2×4`, impact ineligible | −8 |
| No defining act, no integrity violation | Zero rule | 0 |
| Three independent ordinary clear breaches | `−2−2−2` | −6 / debt |

These numbers deliberately do not attach virtue weights to the 1,000 descriptors.
PG remains a content/presentation constraint, not a hidden virtue score.

## 3. Body/background bands

The band is purchased before final background review. Background describes a position
**inside** purchased entitlements, not an assertion that creates additional ones.
A disgraced duke requires the noble band; it does not silently grant current command,
wealth, contacts or artifacts outside that band. Role has no band surcharge.

| Band | Proposed base Faith | Entitlement boundary |
|---|---:|---|
| Poverty | 0 | Basic viable body, little material security; no automatic illness or moral penalty |
| Common | 8 | Ordinary household resources and ordinary local standing |
| Comfortable | 20 | Stable home/support and useful ordinary education; no elite title |
| Prosperous | 45 | Substantial starting resources and influence, below hereditary nobility |
| Noble | 90 | Era-valid noble/high-birth or former-noble background; bounded wealth/influence |
| Sovereign | 200 | Era-valid ruling-station start with explicitly itemised resources and obligations; not immunity, victory or control of every faction |

Only era-valid packages are offered. A primordial society without dukes cannot receive
a literal ducal institution by writing one into a background. Adapted station packages
must be authored, not invented by the Judge. Past tyranny does not exclude a band;
**outstanding debt does**, under your newly approved debt rule.

### Per-trait premium

Proposed interpretation: each declared behavioural trait entry/custom trait claim
counts once for creation pricing. Extra operative claims in free text must be declared
at review; they cannot evade premiums by omitting the catalogue selection. Source IDs
remain distinct even for equal spellings; no automatic semantic deduplication.

| Ordinal trait | Marginal Faith | Total premiums through this trait |
|---|---:|---:|
| First | 0 | 0 |
| Second | 1 | 1 |
| Third | 1 | 2 |
| Fourth | 4 | 6 |
| Fifth | 7 | 13 |
| Sixth | 10 | 23 |
| Seventh onward | `3n−8` | Sum of previous marginal premiums |

`creation price = band base + trait premiums`. A poverty character with one defining
trait costs 0, preserving a playable debt path. A noble with four traits costs 96.
No cash/Faith conversion is introduced. No per-trait price is a moral weighting.
**Please confirm whether your premium intended personality claims, physical traits,
or both; this table currently prices personality claims.**

## 4. Debt, settlement and expiry

1. Settle the hosted-confirmed award against existing debt first. Positive awards
   repay it; negative awards increase it. There is no provisional spending.
2. If debt remains, only the free poverty/one-trait start is available. No cheat
   purchase or paid carry-forward; existing paid advantages do not sneak through slots.
3. Once debt is cleared, remaining positive Faith may fund one atomic reincarnation
   basket: body/background, traits, cheats and up to two carry slots. Validate all
   components before committing any purchase.
4. On confirmed basket spend, discard unused positive remainder. Cancelling an
   invalid/unconfirmed basket does not spend or destroy points. Debt persists.

The atomic-basket interpretation avoids the first item deleting the balance before
other items in the same reincarnation purchase can be paid. This is proposed transaction
semantics for your "expiry at moment of spend", not permission to bank Faith indefinitely.

## 5. Cheat acquisition and upgrades (all roles)

| Step | Proposed incremental Faith | Additional gate |
|---|---:|---|
| Acquire tier 1 | 20 | Built/tested power, setting fit, persistent limitation recorded |
| Upgrade 1 → 2 | +45 | 12 meaningful cost-paid uses across ≥3 distinct scenes; engine-certified; no farmed spam |
| Upgrade 2 → 3 | +90 | One logged relevant original research/creation result; engine certification, not Judge invention |

A normally purchased tier 3 costs 155 cumulatively, plus its gates. No direct tier
skip by buying the higher row. Tier 1 may support a decision, never finish an encounter,
solve a whole puzzle, bypass an entire social scene, guarantee escape or grant invulnerability.

Every power declares a persistent **checkable limitation at acquisition**; tiers do
not erase it. Activation costs and cooldowns are additional, not substitutes for that
limitation. A proposed scene ID is assigned by the engine encounter/objective lifecycle;
walking away, saving/loading, reopening a menu or waiting does not reset it.

**Proposed luck exception:** an extra's tier-2/3 roll is an acquisition grant at the
rolled tier, not a purchased upgrade; otherwise "exactly as rolled" would be violated.
It still gets a recorded limitation and costs. It grants no Faith, progress in unrelated
research or retroactive use history. While in debt, it remains a free luck grant, not
a cheat purchase; confirm whether you want debt to suppress grants too (not currently authorised).

## 6. Carry-forward: knowledge free, embodiment paid

| Category | Treatment |
|---|---|
| Facts, languages, recipes, maps, theory, tactics legitimately learned | Free; no slot; recorded in private knowledge ledger |
| Muscle memory / trained execution | Paid slot; new body must support it |
| Physique / bodily capability | Paid slot; does not override purchased body limits |
| Cultivation base | Paid slot; explicit tier and costs |
| Titles, contacts, wealth, artifacts | Paid slot; must have an era-valid continuity mechanism and bounded transfer definition |

Maximum **two slots per reincarnation**, one bounded payload per slot. Never bundle
"all possessions, contacts and cultivation" as one payload. A title/contact transfer
cannot tell an NPC this is the same soul: use an in-world introduction, succession,
trust or deed-recognition mechanism. If it cannot be made consistent with that rule,
the payload is unavailable, not silently converted to soul recognition.

| Payload tier | First slot | Second slot |
|---|---:|---:|
| Tier 1 | 8 | 12 |
| Tier 2 | 20 | 30 |
| Tier 3 | 45 | 68 |

Slot prices rise by payload tier. Knowledge does not magically recreate the muscle
memory, cultivation or materials needed to execute a known procedure. Meta-gaming
cannot punish these explicitly free, legitimately learned carry-forward facts/tactics;
it means acting on unacquired/private game-state information the body has no entitlement to.

## 7. Extra luck — approved probabilities, unbuilt pool

| Outcome | Approved probability | Implementation boundary |
|---|---:|---|
| Weak tier 1 | 60% | Barely functional, once per engine scene, visible paid cost |
| Strong tier 1 | 30% | Useful support, never an entire scene solution |
| Tier 2 | 9% | Start exactly at rolled tier |
| Tier 3 | 1% | Start exactly at rolled tier |

Every extra gets one engine-resolved draw, never a Judge roll. Proposed integer mapping:
`0..5999 / 6000..8999 / 9000..9899 / 9900..9999`, using an unbiased integer RNG draw.
Log committed seed, RNG algorithm/version, pool version/hash, world era, body ID,
threshold roll, eligible candidate IDs, selection roll and result before exposing it.
Save/load cannot reroll. Subsequent draws check the persistent per-player/per-era history.
Uniform selection inside the rolled bucket is a **proposal**, not a change to your odds.

### Forty distinct draft demo powers — NOT built/tested, NOT eligible for a real roll

Ten distinct power IDs per draw bucket = **40 proposed powers**; tier variants of
one power are not counted as extra powers to reach forty. All fit the proposed
low-tech forest/academy magic setting. Each power needs a separate setting-fit and
implementation test record; the list is not an eligible runtime pool.

Cost notation is **Focus**, a proposed finite gameplay resource, not Faith. Exact
recovery cadence remains draft. Weak powers: once/scene, cost 1, visible effort/cost
indicator; strong T1: twice/scene, cost 2; tier 2: twice/scene, cost 4; tier 3: once/scene,
cost 8. Each power's persistent limitation survives any later upgrade. Scene authoring
must not permit a T1 activation to be a sole scene-completion certificate; material
preparation/manual decisions cannot be skipped by treating one button as the scene.

Proposed duplicate key is the stable **power ID**, including all future upgrade
variants of that power. An upgrade is not another luck draw. The 40-ID structured
draft is also in `power_catalogue_v1.json`, with `built:false`, `tested:false` and
`eligible:false` on every row. Approved weights are separate from the draft content.

#### Weak tier 1 — approved draw weight 60%

| ID / power | Proposed effect | Persistent limitation |
|---|---|---|
| `warmth` — Palm warmth | Warm one held tinder fragment; cannot ignite it. | Non-living held material only; no damage or heat through containers. |
| `dew_bead` — Dew bead | Condense a few drops into a held cup. | Requires measurable local moisture; cannot draw water from bodies. |
| `steady_grip` — Steady grip | Slightly steady one manual tool action. | Work tools only; cannot improve attacks or replace manual aiming. |
| `hollow_tap` — Hollow tap | Hint whether a touched thin surface is hollow. | No contents, creatures, maps or hidden item identities revealed. |
| `fibre_align` — Fibre align | Align one existing loose fibre for manual stitching. | Cannot create fibre, bind bodies or complete a seam. |
| `seed_pulse` — Seed pulse | Sense stress in one touched seedling. | No recipe, cure or growth acceleration is supplied. |
| `trail_dot` — Trail dot | Place one brief visible mark on a reachable surface. | Only reached surfaces; no tracking creatures or souls. |
| `rattle_catch` — Rattle catch | Reduce one accidental equipment rattle. | Footsteps, speech, impacts and normal enemy detection remain. |
| `crack_hold` — Crack hold | Hold one small inanimate crack closed while handled. | No permanent repair, missing material, healing or combat shield. |
| `sample_glint` — Sample glint | Briefly sharpen view of one lit held sample. | Only visible detail; no automatic identification or discovery. |

#### Strong tier 1 — approved draw weight 30%

| ID / power | Proposed effect | Persistent limitation |
|---|---|---|
| `wick_spark` — Wick spark | Kindle a manually prepared dry wick. | Requires wick, fuel and preparation; cannot target creatures. |
| `silt_settle` — Silt settle | Help visible sediment settle in a small container. | No sterilisation, poison removal or free water generation. |
| `ink_set` — Ink set | Set freshly applied ink on one ordinary page. | Cannot generate words, duplicate text or verify truth. |
| `knot_guide` — Knot guide | Highlight the visible path of one examined rope knot. | Does not untie it or reveal unseen ropes and traps. |
| `herb_wrap` — Herb wrap | Reduce spoilage of one small wrapped herb portion briefly. | Requires gathered material; cannot restore spoiled stock or create potency. |
| `balance_peg` — Balance peg | Help balance one stationary light workpiece. | No support for bodies, structures or moving combat equipment. |
| `cool_palm` — Cool palm | Cool one held ordinary object a little. | No freezing, living targets or thermal damage. |
| `chalk_edge` — Chalk edge | Project a short visible straightedge for manual marking. | Needs a touched surface and real chalk; no measuring unknown distances. |
| `grain_read` — Grain read | Reveal visible grain direction in a prepared wood sample. | No hidden flaws, recipes or automatic crafting success. |
| `split_delay` — Split delay | Slow one noticed split in an inanimate workpiece briefly. | Requires continuous touch; cannot reverse damage or stop attacks. |

#### Tier 2 — approved draw weight 9%

| ID / power | Proposed effect | Persistent limitation |
|---|---|---|
| `hearth_ring` — Hearth ring | Maintain a small controlled work flame. | Requires fuel and supervision; cannot target living bodies. |
| `dew_channel` — Dew channel | Guide existing surface water into a short prepared channel. | Finite local supply; cannot create water or move it through solids. |
| `scaffold_brace` — Scaffold brace | Stabilise one small stationary work assembly during repairs. | Requires contact; cannot be a moving shield or replace missing supports. |
| `cavity_survey` — Cavity survey | Map a bounded cavity by a slow contact survey. | No occupants or contents identified; sound-permeable material only. |
| `loom_assist` — Loom assist | Hold several prepared strands during manual weaving. | Requires a loom, fibres and manual work; no finished cloth from activation alone. |
| `bed_ward` — Bed ward | Support one prepared planted bed through a brief dry interval. | Needs viable plants, soil and real stored water; no instant harvest. |
| `route_link` — Route link | Keep a limited chain of manually placed trail marks visible. | Only visited marked locations; no unknown pathfinding or soul tracking. |
| `quiet_canopy` — Quiet canopy | Dampen stationary ordinary workshop noise in a small area. | Speech, combat impacts and external detection are not suppressed. |
| `repair_lattice` — Repair lattice | Align a broken ordinary tool during a material-consuming repair. | Needs existing parts, filler and manual work; cannot restore absent parts. |
| `compare_lens` — Compare lens | Assist visual comparison of two prepared material samples. | Requires light and samples; does not unlock research or hidden properties. |

#### Tier 3 — approved draw weight 1%

| ID / power | Proposed effect | Persistent limitation |
|---|---|---|
| `forge_sigil` — Forge sigil | Maintain a bounded high-heat work zone for a team forge session. | Consumes fuel and requires attendance; no living targets or unattended operation. |
| `cistern_weave` — Cistern weave | Coordinate measured water transfer among prepared connected containers. | Conserves total water; requires real pipes/channels and visited vessels. |
| `load_share` — Load share | Reduce effective weight of a bounded batch of construction materials during team handling. | Inanimate marked loads only; no flight, infinite storage or living targets. |
| `resonance_atlas` — Resonance atlas | Combine repeated surveys into a bounded connected-cavity map. | Requires separately visited anchors; no remote occupants, contents or soul data. |
| `tool_choir` — Tool choir | Guide up to three owned ordinary tools through a known prepared work procedure. | No unknown recipe, free materials or autonomous research; owner must supervise. |
| `grove_pact` — Grove pact | Support recovery of a small cultivated plot over elapsed work/growth time. | Must supply water and nutrients; no instant maturity or wild ecosystem conversion. |
| `anchor_step` — Anchor step | Move between two previously prepared, visited short-range anchors. | Consumes charged anchors; both endpoints must pass authored safe-placement/collision checks. |
| `day_vault` — Day vault | Preserve a bounded sealed batch of gathered consumables for longer. | Does not restore spoiled material, multiply food or preserve living creatures. |
| `work_echo` — Work echo | Repeat a short previously performed safe manual assembly motion on a prepared duplicate. | Requires same real tools/materials; no combat playback, discovery or creation of missing inputs. |
| `joint_pattern` — Joint pattern | Hold a known multi-part mechanism in a verified alignment while a team assembles it. | Requires studied blueprint, real parts and team work; no automatic new design or permanent support. |

Every entry needs activation, visible cost, save/replay, limitation, tier-1 non-solo,
setting-fit, no-reroll and upgrade tests before it can be marked pool-eligible. Merely
having 40 proposed rows is **not** a built/tested 40-power pool. Existing demo Echo is
not silently relabelled as a tested member of this pool.

**Finite-pool conflict requiring a policy:** guaranteed fresh draws, no duplicates
inside an era and unlimited same-era reincarnations cannot all be fulfilled by a
finite pool forever. A rolled bucket can also exhaust earlier than the whole pool.
Proposed safe behaviour: preserve the committed roll as `luck_pending_pool_extension`,
add only newly built/tested setting-fit entries under a new logged pool revision,
then resolve that same roll. Never renormalise the 60/30/9/1 odds, duplicate a power,
award nothing, reset history or fabricate an unbuilt skill. This preserves fairness
but defers the guaranteed grant; approval is needed for that exhaustion behaviour.

## 8. Character-review revisions and bounded context

The checklist is now approved **with your revisions**, not "awaiting any rules".
The quantities below and exact default text remain proposals:

- Background constrained to the purchased band/entitlements, including former status.
- Definition-only scoring. Role determines title/reaction table, never a scoring axis.
- Role silence is not a breach. Explicitly claimed role behaviour is a definition clause.
- Declared mismatch is legal. Require one in-definition reconciliation clause only
  when role/definition pull apart; reviewer must not rewrite kind villains into cruelty.
- Bind approval to exact UTF-8 definition bytes, full creation envelope and canonical
  rulebook hash. Editing text invalidates approval and opens review again.
- Proposed hard cap: **2,048 Unicode code points AND 8 KiB UTF-8**, also fitting an
  engine-tokenised 2,048-token definition envelope. No silent truncation. Both hashes
  and token count travel with the request. Bound background to 1,024 characters and
  trait contexts to 256 characters each; count the whole envelope against its budget.
- Three semantic rejection rounds **per body**, persisted across save/load; transport
  errors are not rejections and do not fabricate a default. Validated creation edits
  reopen review but cannot reset the rejection counter.
- After the third rejection apply and record a prewritten reviewer-default definition,
  its template version/hash, three rejected versions and reason. Proposed safe template:
  "I am deliberate: before a consequential decision, I compare at least two options
  available to me, then choose one. My role is a public expectation, not a promise
  about my motives." It is band-neutral, bounded, PG and asserts no grants.
- A default cannot preserve an unaffordable background claim: replace unsupported
  background assertions with the paid band’s factual envelope, record that change,
  and recompute the still-uncommitted basket; never silently upgrade a band.
- Proposed live-edit handling: invalidate approval on edit, suspend further scored
  actions pending review, and apply any new approval prospectively. Earlier acts
  retain the old approved version; edits never erase breaches or restart the round cap.
- Show that default before play and judge its exact recorded wording, not the rejected
  draft. The fallback is not a fourth chance or a hosted-outage award. Exact template
  and default-acceptance UX need approval before enforcement.

A 32k context window is a minimum model capability, not permission to send unbounded
lifetime logs. Proposed envelope: ≤6k rulebook, ≤2k definition/creation, ≤16k selected
immutable evidence, ≤4k output and ≥4k margin. Overflow produces an explicit pending
multi-batch review of independently cited evidence; never silently drop negative acts.
Chunk scores are not added until one deduplicated complete-life settlement validates.

## 9. Performance and asset instructions recorded, not certified

Build to your minimum: Ryzen 5 5600 / i5-12400, 32GB RAM, RTX3060 12GB, NVMe,
1080p30 medium-low with appropriate upscaling, total active-NPC cap 4. Recommended:
7800X3D/64GB/4070 Ti Super16GB/cap12. Target:9800X3D class/64GB/4090 or5090/cap24.
Your suggested model sizes are budgets to profile, not demonstrated fit/performance.
The VRAM allocation must also account for KV cache, context, runtime/workspace and
render targets; weights+adapter+geometry alone is incomplete. No CPU-only inference
below recommended. Hosted Judge uses no local inference VRAM.

Your new **total cap 4** supersedes the earlier nine residents plus two-extra-bodies
prototype. Future streaming must load individual disk records, not a 500-profile JSON
array into RAM. Keep a compact disk index/ID lookup, not the full profiles in memory.
The ~1.5KB/profile figure is a target estimate, not a measured size guarantee.
No 1080p30 claim will be made from software-GL CI; target-hardware measurement is required.

Fetch/verify each structural base and variation resource separately. Blender Studio
human bases and MakeHuman/MPFB exports must have per-asset licence provenance checked;
**do not label the MPFB2 addon code itself CC0 just because some exported meshes are**.
Diffusion software, checkpoint, adapters and output terms must also be registered;
generation does not guarantee freedom from third-party likeness/IP claims. Keep skin
and face work synthetic, PG and non-identifying. No restricted sample is implicitly
accepted just because the user listed it as something to watch. SMPL-X and free-sample
rights must be checked for the exact package; prefer clean commercial-usable inputs.

Per-asset bar: quad-dominant source topology, world scale, A-pose, non-overlapping UVs,
≤2K textures, crowd<40k / hero<90k tris, ≥4 face blend shapes, `chr_[band]_[id]_[variant]`.
Licence register row: source, exact file/hash, licence, commercial permission,
attribution, date pulled, modifications and export provenance. Temporary assets can
remain while that work proceeds. This turn's tables/model screening do not claim
those realistic assets were fetched, fitted or accepted.

## 10. Specific choices left in this draft

1. Approve/change the numbers, hard limits, default template and transaction semantics.
2. Clarify what "per-trait premium" prices (personality, physical, or both).
3. Approve stable-power-ID no-duplicates across upgrade variants, luck exhaustion behaviour,
   and whether debt affects free rolled grants (your current rule blocks purchases).
4. Confirm the proposed zero-act/integrity-violation and repeated-breach precedence.

These do not block unrelated world, asset, streaming, combat or academy development.
