# Edenvale — 500 profiles and A2 character authoring

## Play

1. Open the project in **Godot 4.3**, run VillageDemo (the default scene).
2. Choose hero, villain or extra at the academy, or Pause → Role / academy.
3. Select **Define this character / traits** (also available from Pause).
4. Enter a name, optional background and behavioural definition. Search the full
   trait list by word or number. Add/remove entries; select an added entry to write
   its context. Save draft. This does not award currency or AI approval.
5. Pause → **Character directory / 500 profiles** opens the resident browser.
   Search by name/ID/occupation; read biographies, contextual traits, goals, routine,
   relationships and individual witness memories.
6. Nearby extra residents use existing temporary animated body types; [E] talks
   to them and records a witnessed encounter. They are protected civilian targets.

Every reincarnation, including same-era rebirth, has a new role and definition.
Past roles do not restrict the next role. Old definitions persist in private
creation history; NPC-facing memories do not contain soul links. Draft checkpoint
validation is atomic: malformed current-body metadata does not partially replace
live state. Older checkpoints are enriched with the initial population, preserving
existing resident descriptions, positions and memories.

## Content actually created

- **1,000 numbered user trait entries**, source IDs `trait_0001`–`trait_1000`.
- **984 distinct spellings**: the 16 repeated labels are intentionally retained as
  different source entries, not lost by deduplication.
- **500 named persistent profiles** = nine original authored identities plus
  **491 generated draft adults**. Profiles include age, home, occupation,
  biography, two contextual traits, goals, routine text, relationships and reusable
  appearance metadata. Every source trait is referenced once in the initial set.
- Generated trait assignments are proposals, not the user's approved interpretation
  or proof of realistic behaviour. No good/bad/Faith weights are assigned.
- Content is checked in under `assets/characters/`. The offline deterministic
  `tools/build_character_content.py` reproduces it; play does not reroll identities.

## Review boundary — A2 is not fully final yet

[Approved v1 rules](RULEBOOK_V1.md) now supersede conflicting review/price assumptions.
[Old checklist proposal](CHARACTER_REVIEW_DRAFT.md) is retained as implementation history.

The character editor works locally for **drafts**. The engine supports a separately
injected approved versioned checklist and strict review-receipt validation/freeze,
but the shipped checklist has `approved: false`. There is no connected hosted
semantic reviewer or v1 Godot settlement bridge, and no secret embedded in the
client. The v1 Faith rubric itself is approved. A local save does not approve a personality. Test approvals use synthetic
TEST-ONLY criteria. Final A2 completion requires v1 review/tokenizer/default/reopen and
Godot integration, not reapproval of settled tables. Hosted qualification remains a
production launch gate; the demo-local cutoff is23December2026.

## Explicit limitations

This is **not 500 unique models, voices, trained NPC AIs or fully simulated agents**.
The original nine bodies remain; an explicit prototype rendering budget adds at
most two nearby reused bodies within 12m, refreshed each second. Inactive profiles
are not deleted, but not everyone walks the map at once. Routine/goal/relationship
text does not imply a complete autonomous planner. Only the existing seven-adult
worker simulation executes resource/research decisions; this update does not
pretend that all 500 have been integrated into that economy. Current bodies are
temporary stylised assets. Assistant-acquired CC0 human source bases are now
[registered](models/HUMAN_BASE_LICENSE_REGISTER.md), but not rigged/PG-costumed final replacements.

Name/background/context storage bounds remain64/2048/512characters. New definitions
are capped at2048characters and8selected traits under v1; broader old drafts
restore for editing without truncation. Actual tokenizer checking and free-text
claim counting still require final review integration. Local checkpoints are not cryptographic
anti-cheat or unlimited production persistence. Renderer budgets are not approved
NPC-model inference policy. V1 prices and luck probabilities are approved but not yet integrated into Godot;
no moral weights are assigned to source traits.
