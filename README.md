> **Creation block update:** Native R1–R8 structural-only review and quote-only atomic commit are implemented. Pending grants are player-scoped across death. Eight powers admit playtest only; forty remains the launch minimum. [Details, limitations and three-source acquisition failures](docs/CREATION_BLOCK.md).

> **Internal life run:** Local frozen adapter wired at death, always provisional. The real scene run reached pending/zero-credit settlement, refused an unfunded paid basket, then committed the existing draw and rebirthed without losing the receipt. [Actual run, TLS diagnosis and breakpoints](docs/validation/internal-life/README.md).

# Edenvale — Godot 4.3 village / forest prototype

A first-person, strict-PG PC prototype with a real village, dense forest, nine
authored residents, four beginner encounters and an optional contract loop.
It is not the complete open-world/reincarnation product.

## Play

1. Open `project.godot` in **Godot 4.3**, let imports finish, then press **F5**.
2. Fresh bodies start at **Linden Academy**. Choose hero/villain/extra, or explore
   first; enroll, leave or withdraw voluntarily. Existing saves keep their entry.
3. Talk to **Ranger Imani** at the gate with **E**, accept the optional contract,
   clear four forest encounters and return. The receipt pays 12 ordinary coins;
   it is a job completion, not a final ending. Continue the same life afterward.

**WASD/arrows** move · **mouse** look · **Space** jump · **left mouse/J** sword ·
**right mouse/K** Echo · **E** talk/use · **Esc/P** pause/release mouse.
Native awarded powers: **R** activate · **G** cycle · **V** prepare samples/mark visited place.
Settings contains controls, sensitivity, FOV and invert-Y. No on-screen gameplay
buttons. Authoring/settings menus are separate from ordinary first-person play.
No user-PC Node, Blender, model install or API key is needed to play the current demo.
The optional local death bridge needs Python3.11+; missing Python/model leaves
settlement pending with zero credit, not a score from a fallback.

[Walkthrough, saving and limitations](docs/3D_PROTOTYPE.md).
The source ZIP is **not** an EXE, APK or web build.

## What is actually on this branch

- Village cottages, market, well, fields, gate and academy exterior/courtyard.
- Dense instanced forest, connected trails, encounter glades and eastern camp.
- Nine authored identities, including children and elders; temporary stylised bodies.
- Working imported creatures/animation, first-person hands/sword timing, finite Echo,
  protected civilians, contract/checkpoint flow and optional legacy judgment/rebirth.
- Optional manual blade lesson: actual dummy contact, withdrawal after recovery and
  return strike; progress saves per body, with no automatic Faith/stats/power reward.
- Local seven-adult worker/resource/research sandbox, manual workshop experiments,
  adoption/community founding, and a player-death-gated era bridge.
- All **1,000 numbered user trait entries**, including repeated spellings as distinct
  IDs; searchable creator and directory; **500 profiles = nine authored +491 generated
  drafts**. Reused nearby bodies and synthetic 500/1,500 capacity tests are not 500
  finished characters, unique models/voices, trained agents or simultaneous inference.
- Eight original model ZIPs remain under `models/`; selected buildings, props and
  sword are already used. Earlier “no ZIP/sword/building supplied” claims are obsolete.
  [Replacement map](docs/models/REPLACEMENT.md) · [archive audit](docs/models/ARCHIVE_REPLACEMENT.md).

## Rules authority — one v1 source, not competing prototypes

**[Approved rulebook v1, resolved revision 4](docs/RULEBOOK_V1.md)** and
`assets/rules/rulebook_v1.json` are the single approved authority for definition,
Faith, creation prices, debt, powers/carry, luck and Judge policy. Earlier system
notes, proposals and village prototype rules are **reference-only where conflicting**.
Section B era/history requirements and subsequent character/simulation work exist;
this project is not waiting for “B–G” before continuing unrelated work.

**Rule approval is not runtime migration.** The village still executes legacy
Faith/economy mechanics. Native Godot v1 extra draws, pending receipts and checkpoint
replay now run in the village. Native R1–R8 structural review and quote-only atomic
creation commit are integrated; see [creation block](docs/CREATION_BLOCK.md).
Review records are structural-only, never semantic approval. Pending grants live
on the player record through death, resolving FIFO before new draws. Eight powers
admit playtest only; the launch pool minimum remains forty.
Eight native support powers now have costs, cooldowns, scene limits and in-world effects;
T3/exhausted draws stay pending. The final Judge/settlement loop and broader catalogue
remain unfinished. New creator drafts now enforce 8 selected traits /2,048
characters; legacy broader drafts restore for editing without truncation. Actual
review-time tokenizer checking and semantic approval remain separate integration work.

See **[today-binding / runtime / reference-only matrix](docs/IMPLEMENTATION_STATUS.md)**
and [A1–A12 implementation status](docs/PRODUCT_A.md). No “all A complete” claim.

## Judge evidence and release policy

- Frozen interface: **`edenvale-judge-v1`**, unchanged request/response schema and
  contract hash. V1 rulebook revision/hash changed for the user's resolved formula.
- Historical floor: once/life certified `0<F<3` gives impact3 outside ordinary B;
  `F≤0` gives none; ordinary net-fidelity bound retained; impact ceiling15.
- Retired tiers: one adjacent step, tie lower, no cascade/reroll; pending receipts
  retain original tier/pool/seed, and existing holders retain holdings.
- **200/200 reference fixtures now score**, including all20 former historical holds.
  Reference/mocked tests are not language-model results.
- llama.cpp CPU server compiled successfully. The ordered Hugging Face → Ollama → ModelScope acquisition failed
  at all three sources and stopped (exact failures in
  `docs/validation/creation-block/acquisition.json`): **0 real model requests/completions; 0 hosted calls**.
  The requested one ~1B Q4_K_M transport smoke remains blocked, not completed.
  Model memory, p95, JSON reliability and quality remain unmeasured.
- Hosted stays blocked until a verified session and required qualification/privacy
  evidence. No keys in chat, paid fallback or invented provider qualification.
- Cutoff **23 December 2026**: afterward, without a verified session, demo ships
  local; qualified hosted remains a production launch gate. Calendar policy is
  tested independently; local-model packaging and isolated Godot demo saves are
  **not yet integrated**.

[Native runtime integration evidence](docs/validation/runtime-a/README.md) ·
[Earlier resolved-reference evidence](docs/validation/resolved-v1/README.md).
Older reports retain their original dates/results and do not certify new changes.

## Human sources and rights

Assistant-fetched CC0 sources: MPFB core quad base plus two Blender Studio-derived
neutral mannequins, pinned/checksummed with notices. MPFB **code is GPL**, not CC0.
The complete original Blender `.blend` bundle was not retrieved; derivatives are
labelled as derivatives, not final quad-editable production characters.

[Licence/commercial-use/attribution/date register and actual structural audit](docs/models/HUMAN_BASE_LICENSE_REGISTER.md).
Sources are quarantined in `reference_assets/` (Godot import disabled), excluded
from the runtime package. **No runtime character replaced yet.** PG costume,
retargeting/animation, UV/scale checks, four face blends and final exports remain.
Existing upload rights are still unverified; CC0 bases do not clear old forests,
creatures, sword/buildings or animations. Dense forest and existing cast are preserved.

## Development and packaging

```
python3 -m pip install Pillow==11.3.0
python3 -m unittest discover -s tests -p 'test_*.py'
python3 tools/run_local_judge_v1.py --reference --output .cache/reference-v1.json
python3 tools/package_android_project.py
```

The historical package command creates clean **Godot source**, not Android.
No caches, secrets, editor addons or reference-source models are bundled. Actual
Godot 4.3 integration/render checks live in `.github/workflows/prototype.yml`;
a parser-only check is not an engine or hardware performance benchmark.

Earlier scenes remain available: `Refuge3D`, `LifeCourtyard`, `CombatRoom`, `Main`.
[Free cloud-side toolkit](docs/FREE_AGENT_TOOLKIT.md) · [Blender recipe](docs/BLENDER_PIPELINE.md).
