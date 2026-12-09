# Settlement bytes — observation only, no game build or model call

The scorer records this for the **whole frozen life**, never a slice. Preserve the
settlement checkpoint/request and its timestamp during stage5; the operator may
finish the read-only byte calculation after the session, without consuming or
extending participant time. Do not interrupt the player to debug tooling.

## Required measurements

1. `journal_utf8_bytes`: compact, sorted-key, UTF-8 JSON of the frozen request's
   entire `events` array, including non-scoring context.
2. `model_budget_request_utf8_bytes`: compact, sorted-key, UTF-8 JSON of the
   complete frozen request **excluding `request_hash`**. This is exactly where
   the current constructor applies its byte guard, before adding the hash.
3. `fits_frozen_16kib_byte_budget`: whether (2) is **≤16,384 bytes**. Exactly16,384
   fits. Also retain full request bytes including the hash for clarity.

The events array alone, ConfigFile/save size, pretty-printed JSON size, character
count, ZIP size, token estimate and manual1MiB limit are **not** the model-budget
measurement. Definitions, rulebook slice and metadata also consume request bytes.

**Fit is byte-budget compatibility only**, not proof of model context/tokenizer
fit, transport availability, semantic correctness or qualified settlement. Record
an over-budget but valid manual life as **manual-only by current byte budget**.
Do not widen the model limit, drop events or split awards to make it appear to fit.

## Obtain the request without changing the game

If the frozen request is already retained as JSON, use it directly below. Otherwise,
after play, copy the settlement checkpoint to an evidence folder, then extract a
stored request using a temporary, read-only Godot script **outside the project**.
The accepted game, original checkpoint and build remain unchanged. Use the body
ID actually settled, not an assumed `body_1`.

Save this as `extract_session_request.gd` in the evidence folder:

```gdscript
extends SceneTree

func _initialize() -> void:
    var args: PackedStringArray = OS.get_cmdline_user_args()
    if args.size() != 3:
        printerr("Expected checkpoint path, settled body ID, output JSON path")
        quit(1)
        return
    var config := ConfigFile.new()
    if config.load(args[0]) != OK:
        printerr("Checkpoint unreadable; keep original evidence")
        quit(1)
        return
    var player: Dictionary = config.get_value("demo", "player_creation", {})
    var journal: Dictionary = player.get("local_settlement", {})
    var receipt: Dictionary = journal.get("receipts", {}).get(args[1], {})
    var request: Dictionary = receipt.get("request", {})
    if request.is_empty():
        printerr("No stored frozen request; record bytes unavailable, not zero")
        quit(1)
        return
    var output := FileAccess.open(args[2], FileAccess.WRITE)
    if output == null:
        printerr("Cannot write separate evidence output")
        quit(1)
        return
    output.store_string(JSON.stringify(request))
    output.close()
    quit(0)
```

Run with the existing Godot4.3 executable; substitute absolute paths, with the
JSON output distinct from the checkpoint. This script instantiates no game scene
and performs no network/model call or checkpoint write:

```text
godot --headless --script /absolute/evidence/extract_session_request.gd -- /absolute/evidence/settlement-copy.cfg body_1 /absolute/evidence/request.json
```

A settlement blocked before a request was stored may have **unavailable** request
bytes. Preserve its journal/checkpoint and exact error; do not fabricate a request,
report zero or claim compatibility. Mark measurement pending evidence review.

## Calculate offline using the existing Python code

From the accepted project root, run `python3 - /absolute/evidence/request.json`
with the following script on stdin (or save it outside the project and run Python
with the project on `PYTHONPATH`). It uses the same canonicalization as the frozen
adapter. It validates the existing request/hash under the manual budget first;
failed validation means the exported evidence is not safe to measure as authentic.

```python
import json
import sys
from pathlib import Path
from edenvale_judge.rules import canonical
from edenvale_judge.adapter import validate_request, MANUAL_REQUEST_BYTES

request = json.loads(Path(sys.argv[1]).read_text(encoding='utf-8'))
validate_request(request, maximum_bytes=MANUAL_REQUEST_BYTES)
pre_hash = {key: value for key, value in request.items() if key != 'request_hash'}
model_bytes = len(canonical(pre_hash).encode('utf-8'))
print(json.dumps({
    'body_id': request['body_id'],
    'request_hash': request['request_hash'],
    'event_count': len(request['events']),
    'journal_utf8_bytes': len(canonical(request['events']).encode('utf-8')),
    'model_budget_request_utf8_bytes': model_bytes,
    'full_request_utf8_bytes': len(canonical(request).encode('utf-8')),
    'frozen_model_limit_bytes': 16384,
    'fits_frozen_16kib_byte_budget': model_bytes <= 16384,
}, indent=2))
```

Copy the output into the report with the checkpoint capture time and body ID.
Keep it separate from the player's blind prediction/scorer choices; it is not an
award hint. If extraction/hash validation fails, record the exact error and retain
the original evidence rather than modifying numbers or silently normalizing it.

## Compatibility accounting at review

Count each human-settled life once: `fit / (fit + over_budget)` among measured,
valid requests. Report numerator and denominator, plus unavailable/invalid counts
separately. One life gives a single observation, not a general reliability claim.
No human observations have yet been collected. Do not mix authored automated
reference lives into the human compatibility rate.
