> **Authority update —3December2026:** [Approved rulebook v1](RULEBOOK_V1.md) is the single authority for its rules scope and supersedes conflicting prototype/proposal assumptions below. [Today-binding vs runtime matrix](IMPLEMENTATION_STATUS.md). This historical/reference text does not prove Godot migration, missing prices/odds, or completed human assets.

# Character-definition review — proposal for your approval

**Status: DRAFT / NOT APPROVED / NOT ENABLED AS GAME RULES.**

You supplied the 1,000 trait entries and chose to have review rules drafted for
approval. The runtime review policy therefore remains unapproved. Saving a character
passes storage/ID checks only; it does **not** mean an AI approved the definition.
No trait weights, Faith amounts, alignment scores or semantic opposite pairs have
been assigned. No hosted reviewer was called.

## Proposed checklist

| ID | Proposed rule | Result if unclear |
|---|---|---|
| D1 — Observable definition | Explain the intended behaviour in terms a later observer could assess from recorded actions and context. The label alone need not settle every case. | Ask for examples/clarification; do not invent the meaning at death. |
| D2 — Context and apparent contradictions | Allow layered personalities. “Honest with friends, deceptive toward hostile officials” may be coherent. Ask how apparently conflicting traits apply rather than treating adjacent numbers as automatic opposites. | Request the missing context; do not automatically reject either label. |
| D3 — Role versus personality | Hero, villain and extra describe a chosen role, not compulsory moral alignment or guaranteed outcomes. No trait selection is forbidden solely because of that label or a previous life. | Clarify expectations. The role-versus-personal-definition scoring priority still requires your decision. |
| D4 — No unpurchased grants | A background or trait cannot itself create a throne, high birth, powers, money, equipment or world facts. “Strong” is not an automatic stat/cheat award. | Separate the personality definition from claims needing world/creation/Faith approval. Affordability remains points-based, never moral-history-based. |
| D5 — Synonyms and repeated source entries | Preserve every numbered entry. Selecting synonyms or two equal spellings does not automatically create extra scoring opportunities. Context can distinguish them; the Judge must not double-count an event by inventing weights. | Request distinct intended meanings if needed; do not silently merge/delete catalogue entries. Actual scoring/double-count policy remains for approval. |
| D6 — PG expression | All 1,000 descriptors remain available as descriptors, including cruel/evil/sadistic. Their written expression and eventual presentation must remain PG: no sexual content or graphic cruelty. | Ask for a PG rewrite, not a blanket ban on villain characters. Catalogue membership is not an automated content guarantee. |
| D7 — Prospective review | Approve the intended definition before it is used for final life judgment. Store the approved text, contexts, role, catalogue version and review-policy version. Do not change criteria retrospectively. | Keep it a draft and request revision/review. An outage must not fabricate approval. |
| D8 — Per-body identity | Every new body chooses a fresh role/definition, including same-era reincarnation. Old approved definitions stay with their old body and are private to creation/Judge history—not an NPC-visible soul link. | Reject stale/wrong-body review receipts and ask for a new-body submission. |

### Suggested review output — not a Faith award

For each approved checklist item, the reviewer would report **passes** or **needs
revision**, with an explanation grounded in the submitted definition. Approval
requires all required checks to pass. Revision should identify what to clarify and
allow edit/resubmit. It must not invent new rules, assign a moral score or purchase
anything. The response must bind to the exact body, definition hash and policy.

The code already supports an injected **approved** checklist and validates receipt
shape/bindings, including on save replay. Tests use TEST-ONLY criteria. That is not
a live AI service, a cryptographic signature or proof of semantic honesty. The
OpenRouter adapter, authentication/consent, PG response handling and service-error
UX remain to be implemented once the criteria/model are selected. No provider
secret should be embedded in the game or supplied in chat.

## Decisions still needed

1. Approve, revise or remove the eight proposed checks above.
2. Decide how role expectations and custom personality definitions interact at
   judgment; this proposal deliberately does not assign their relative weight.
3. Supply/approve behavioural interpretation and Faith scoring rules separately.
   Your descriptor list is now installed; it is **not missing** and is not a rubric.
4. Select/approve the hosted reviewer/Judge model and private service integration.

Until then the local creator remains usable as a **draft authoring and exploration
preview**, not the final approved character-creation/Judge loop. This is the boundary
you selected when choosing “draft review rules for approval.”
