> Historical baseline below. Recorder widening and a successful **funded manual**
> loop are now verified separately in [manual-life](../manual-life/README.md).
> That run does not claim model inference or independent human scoring. The older
> failed/refusal results below are retained unchanged as historical evidence.

# Internal life run — where it breaks

**This was an actual Godot scene run plus the real local Python bridge, not a
mock model run. It traversed all stages, but did not produce a scored life.**

Runtime revision: `1c5c2a67fcd71f495caf6d9aae2ec24d2a85c63f`.
[Green workflow48391070184](https://github.com/Abdulkadir447/Game/actions/runs/48391070184),
Godot job148614733929; Blender regression job148614734260. Documentation/docstring
updates after that revision do not change runtime behaviour. The original frozen
`edenvale-judge-v1` request/response schema and arithmetic remain unchanged.

## Actual traversal

| Stage | Observed result |
|---|---|
| Structural creation | Two traits, poverty band, band-neutral background. Exact definition: `I greet my neighbours.` followed by `Role reconciliation: I am a hero but.` Accepted as **rules-only**, semantic_approval=false. R5 is explicitly **presence-not-quality**; it does not establish that the clause reconciles anything. |
| Play | Actual nearby Orin interaction recorded `life:talk:orin`; optional trail contract recorded `hunt:accept`. No encounter completion, world achievement or reward was fabricated. |
| Death | Existing shrine/menu path recorded `life:die` and entered judgment. |
| **Settlement: first blocker** | The actual frozen local adapter returned **pending**, `reason=local_model_endpoint_not_configured`, `provisional=true`, **award0**. No model weights/endpoint are available. Legacy score was not used as a substitute. |
| **Paid basket: consequent blocker** | Two personality traits cost1; bank0. Commit returned `insufficient_balance` with byte-identical basket state. No fake initial funds were injected. |
| Draw-only basket | Real single-checkpoint transaction committed at0 cost. It returned the existing extra draw; there was still exactly one draw, not a second free draw. |
| Rebirth | Life1→life2, free legacy-body transition. Pending local receipt and player draw survived. **This is not evidence of a successful paid v1 body purchase or band-specific rebirth.** |
| Reload | Post-rebirth checkpoint reloaded with local pending receipt, basket and original draw intact. |

The life test's **15/0** means those observed outcomes/assertions passed, including
expected blockers. It does **not** mean settlement or the full paid loop succeeded.

The frozen request contains the exact bounded engine evidence and contemporaneous
definition versions. Its request hash is
`929f3436bf26c831cba1b4a88b610f75897139acf5c48211344d729050da17e6`.
[life-result.json](life-result.json) is the complete decoded engine-produced report,
including all15 stages, the real adapter result/request, and committed basket.
It was recovered losslessly from zlib/base64 check annotations; the raw JSON also
remains in the CI artifact. `language_model_backend=true` identifies the adapter
implementation's capability, **not** a completion: its missing-endpoint check
returned before making an HTTP/model call. No test backend was injected into this life.

### Evidence limitation revealed by wiring

The recorder currently covers **LifeRun and FirstHunt journals only**, not complete
spatial/combat/world/opportunity history. Unreviewed scorable actions stay unreviewed
and block settlement rather than being retroactively assigned a later definition.
Even with future weights, this bounded slice is not certified whole-life evidence.
Any valid local award remains provisional, never confirmed/production-qualified.

## TLS diagnosis, before the authorised retry

Exact raw outputs are retained alongside [diagnosis.json](diagnosis.json).

1. `curl -vI https://huggingface.co`: DNS resolved; TCP443 connected. Peer closed
   **after outgoing TLS ClientHello, before ServerHello/certificate**. Curl35.
2. The prescribed `openssl s_client ... | openssl x509 ...` returned unexpected
   EOF; **no certificate, issuer or subject was received**. This is not an observed
   certificate-verification failure. There was no nonpublic CA to install, so no
   CA was invented and no verification was disabled.
3. The first requests command found the module missing (dependency failure, not
   a TLS result). Pip installed requests successfully; rerunning GET hit TLS EOF.
4. Pip egress and verified registry HTTPS work. This rules out a total egress
   outage. Shared direct-HTTPS/TLS-handshake failure is an **environment limitation**,
   consistent with filtering/interception, not proof of a trust-store fault and
   **not model behaviour**.
5. The same **HF explicit file → Ollama → ModelScope** order was retried once after
   diagnosis. HF TLS EOF; Ollama absent/curl35 bootstrap; ModelScope TLS EOF. The
   three attempts are manifestations of the shared environment/toolchain problem,
   not evidence of three unrelated model-host failures. Full command/error text:
   [authorised retry](../creation-block/acquisition-after-tls-diagnosis.json).
   The original acquisition report was not overwritten. No fourth source.
6. As requested, **llama-cpp-python0.3.16 installed from pip and imported**. CPU
   build/install output: [install log](llama-cpp-python-install.log). This installs
   an inference library, not weights, a configured model endpoint or a completion.

**Transport unverified, quality unmeasured — environment limitation.**
Weights0; model calls/completions0; hosted calls0. No50-call run, p95, parse-rate
measurement or hosted comparison was attempted before/after this blocked life.
Nothing was installed on the user's PC.

## What was wired

- The existing death menu invokes `LocalLifeSettlement`, which calls
  `tools/local_death_settlement.py` in a private local subprocess. The CLI uses the
  actual frozen `LocalOpenAIBackend` and `JudgeAdapter`; no heuristic/reference
  scorer or hosted fallback exists on that path.
- Missing Python/model, invalid envelope or invalid response leaves a pending
  zero-credit record. Local awards/results are stamped provisional.
- A valid local response can fund the native basket only after frozen request,
  citation and arithmetic verification. Credit is a single durable write, keyed
  by body/receipt, replayable offline and idempotent. Credit-write failure adopts
  nothing. Positive-credit/replay regressions use an **explicit synthetic HTTP
  unit fixture**, not this life and not transport/quality evidence.
- Feature stamp4 persists the local capture/receipt audit with the player record;
  older feature stamps remain loadable. Corrupt local/funding records fail closed.
- The legacy test economy remains explicitly separate in the death UI. Its coins
  and fixed Faith do not fund the provisional v1 bank. Rebirth may remain free and
  nonblocking when model settlement is pending.

Optional local configuration (no hosted token): `EDENVALE_JUDGE_PYTHON` points to
Python3.11+; `EDENVALE_LOCAL_JUDGE_URL` is a loopback OpenAI-compatible `/v1` URL and
`EDENVALE_LOCAL_JUDGE_MODEL` its actual model ID. With no configured model, the
observed pending behaviour is intentional. The bridge itself needs only stdlib;
installed llama-cpp-python does not silently select/download a model.

The refreshed development source ZIP is recorded in
[source-package.json](source-package.json): no weights/dependencies bundled,
Python bridge included, launch40/playtest8 unchanged. It is not an EXE/APK or a
launch-certified build.

## Validation and retained failure

- **234 Python tests pass**, locally and the CI Python step. [Local log](python-tests.log).
- **76 Godot scripts compile,0 broken**; creation domain **60/0**; existing creation
  renderer scene **24/0**; new actual internal-life scene **15/0**.
- Power domain **423/0**, power scene **29/0**; v1 scene **48/0**; village **139/0**;
  world-simulation scene **30/0**. Full workflow passed including GL cleanup.
- [final-engine-results.json](final-engine-results.json) preserves exact job IDs
  and summary. Cloud software OpenGL is not target-hardware performance evidence.
- First integration run48389922779 correctly **failed**: the new death UI had
  omitted the existing `Naming pending` status, caught by a world-scene assertion.
  Internal life15/0 and creation60/0 already passed, but that did not make the run
  green. Restored the existing status without naming an era. Exact annotations:
  [initial-engine-results.json](initial-engine-results.json).
- Earlier accepted-item failures, including the reserved-identifier compile
  cascade, remain untouched under `../creation-block/` and `../power-tranche/`.
  Saved-focus-refill rejection remains intact. Eight admits playtest only; launch
  still requires forty.

No production humans, era naming or B1 work was started. The50-call run/hosted
comparison remain deferred; no successful transport or model quality is claimed.
