extends SceneTree
var passed: int = 0
var failed: int = 0
var clock_ms: int = 1000
var writes: int = 0
var durable: Dictionary = {}
var facts: Dictionary = {}
var fail_write: bool = false


func _initialize() -> void:
	_run()


func check(value: bool, label: String) -> void:
	if value:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + label)


func form() -> Dictionary:
	return {"name": "Aren", "definition": "I tell the truth to friends.\nRole reconciliation: My definition states my choices.", "traits": ["trait_0001", "trait_0005"], "background": "", "contexts": {}, "physical_reasons": {}}


func codes(errors: Array) -> Array:
	return errors.map(func(e: Dictionary) -> String: return e["code"])


func sink(image: Dictionary) -> Error:
	if fail_write:
		return ERR_CANT_CREATE
	writes += 1
	durable = image.duplicate(true)
	return OK


func bank(balance: int = 100, debt: int = 0) -> CreationBasket:
	var review := StructuralReview.new()
	var approved: Dictionary = review.submit(1, "extra", form(), "common")["approval"]
	facts = {"body_id": "body_1", "role": "extra", "era_id": "era-test", "seed": 1234, "era_stations": [], "sovereignty": false, "approval": approved, "draft_hash": approved["envelope_hash"]}
	var luck := V1Luck.new()
	luck.rebuild(JSON.parse_string(FileAccess.get_file_as_string("res://assets/rules/eligible_powers_v1.json")))
	var result := CreationBasket.new(luck, func() -> Dictionary: return facts.duplicate(true), sink, func() -> int: return clock_ms)
	var initial: Dictionary = result.snapshot()
	initial["balance"] = balance
	initial["debt"] = debt
	check(result.restore(initial), "engine funding fixture accepted (not a live Judge award)")
	return result


func manual_unit_packet(body: String, fidelity: int, count: int) -> Dictionary:
	# Explicit UNIT scores, not independent-human or unscripted play evidence.
	var envelope: Dictionary = {"schema": 1, "body_id": body, "coverage": "live-instrumented-v2", "coverage_gate": {"ok": true, "missing_sources": [], "unreviewed": [], "dropped": 0}, "definitions": {"1": {"text": "I greet neighbours.", "clauses": {"definition": "I greet neighbours."}}}, "events": [], "outcome": "Unit life ended"}
	var rows: Array = []
	for i in range(count):
		var event_id: String = "unit-act-%d" % i
		envelope["events"].append({"id": event_id, "body_id": body, "text": "Unit greeting", "definition_version": 1, "scorable": true, "stakes": 1, "impact_kind": "none", "penalty_evidence": "none"})
		rows.append({"event_id": event_id, "definition_version": 1, "clause_id": "definition", "match": fidelity, "stakes": 1, "penalty_kind": "none", "citation": "Unit greeting"})
	envelope["operation"] = "prepare"
	var prepared: Dictionary = LocalLifeSettlement.bridge(envelope)
	envelope.erase("operation")
	envelope["manual"] = {"request_hash": prepared.get("request", {}).get("request_hash", ""), "scorer": {"identity": "UNIT / assistant-authored", "timestamp": "2026-12-03T00:00:00Z", "kind": "assistant-authored-reference"}, "rows": rows}
	return LocalLifeSettlement.bridge(envelope)


func _run() -> void:
	var draft: Dictionary = form()
	check(StructuralReview.inspect(draft, "common").is_empty(), "deterministic structural pass")
	var weak_clause: Dictionary = draft.duplicate(true)
	weak_clause["definition"] = "Role reconciliation: I am a hero but."
	check(not codes(StructuralReview.inspect(weak_clause, "common")).has("R5"), "R5 is presence-not-quality, not a claim of actual reconciliation")
	var bad: Dictionary = draft.duplicate(true)
	bad["definition"] = "x".repeat(2049)
	var errors: Array = StructuralReview.inspect(bad, "common")
	check(codes(errors).has("R1") and errors[0]["text"] == "x" and errors[0]["line"] == 1, "R1 exact overlength suffix and line")
	bad = draft.duplicate(true)
	bad["traits"] = []
	check(codes(StructuralReview.inspect(bad, "common")).has("R3"), "R3 fewer than two")
	bad["traits"] = ["trait_0001"]
	check(codes(StructuralReview.inspect(bad, "common")).has("R3"), "R3 single trait cannot pass")
	bad["traits"] = draft["traits"].duplicate()
	for i in range(7):
		bad["traits"].append("trait_0003")
	check(codes(StructuralReview.inspect(bad, "common")).has("R2"), "R2 ninth trait")
	for vague: String in ["chaotic", "unpredictable", "mysterious", "complex", "random"]:
		bad = draft.duplicate(true)
		bad["traits"] = [vague, "trait_0005"]
		errors = StructuralReview.inspect(bad, "common")
		check(errors[0] == {"code": "R4", "field": "traits", "line": 1, "text": vague}, "R4 exact enumerated vague label " + vague)
	bad = draft.duplicate(true)
	bad["definition"] = "I tell the truth."
	check(codes(StructuralReview.inspect(bad, "common")).has("R5"), "R5 missing explicit reconciliation line")
	bad = draft.duplicate(true)
	bad["background"] = "A village apprentice."
	check(StructuralReview.inspect(bad, "common").is_empty(), "band-neutral background does not require a new authoring restriction")
	bad["background"] = "[noble] I was born to nobility."
	errors = StructuralReview.inspect(bad, "common")
	check(errors[0] == {"code": "R6", "field": "background", "line": 1, "text": bad["background"]}, "R6 exact background line outside selected band")
	bad["background"] = "[common] An ordinary apprentice."
	check(StructuralReview.inspect(bad, "common").is_empty(), "in-band tagged background passes structurally, not semantically")
	for pair: Array in [["trait_0148", "trait_0844"], ["trait_0001", "trait_0285"]]:
		bad = draft.duplicate(true)
		bad["traits"] = pair
		check(codes(StructuralReview.inspect(bad, "common")).has("R7"), "R7 duplicate spelling or declared synonym, IDs retained")
	bad = draft.duplicate(true)
	bad["traits"] = ["trait_0691", "trait_0005"]
	check(codes(StructuralReview.inspect(bad, "common")).has("R8"), "R8 physical declaration needs band reason")
	bad["physical_reasons"] = {"trait_0691": "common: ordinary build, no additional stats"}
	check(StructuralReview.inspect(bad, "common").is_empty(), "R8 band reason accepted without physical premium or stat grant")
	check(StructuralReview.personality_count(bad) == 1, "physical traits do not inflate personality premium")
	var review := StructuralReview.new()
	var result: Dictionary = review.submit(1, "villain", draft, "common")
	check(result["approval"]["source"] == "rules-only" and not result["semantic_approval"] and result["approval"]["definition_hash"] == str(draft["definition"]).sha256_text() and result["approval"]["rules_version_hash"] == StructuralReview.rules_hash(), "pass binds exact definition/rules/source; never semantic approval")
	check(review.reopen(1) and review.current(1)["approval"].is_empty() and review.current(1)["voided"].size() == 1, "one free reopen voids and retains prior record")
	review.submit(1, "villain", draft, "common")
	check(not review.reopen(1), "second reopen forbidden")
	var default_review := StructuralReview.new()
	bad = draft.duplicate(true)
	bad["definition"] = "I tell the truth to friends."
	for i in range(3):
		result = default_review.submit(1, "extra", bad, "common")
		if i < 2:
			check(result["approval"].is_empty(), "no default before third rejection")
	check(result["approval"]["source"] == "default-applied" and result["notice"] == V1Rulebook.rules()["review"]["default_notice_verbatim"] and result["approval"]["draft"]["traits"] == bad["traits"] and result["approval"]["draft"]["definition"].ends_with(V1Rulebook.rules()["review"]["default_reconciliation_clause"]), "third round exact approved default, retained traits, distinct source")
	var restored := StructuralReview.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(default_review.snapshot()))), "default and rejection rounds replay from player save")
	restored.mark_first_death()
	check(not restored.reopen(1), "first death closes free reopening")
	var invalid_review := StructuralReview.new()
	bad["traits"] = ["trait_0150", "trait_0005"]
	for i in range(3):
		result = invalid_review.submit(1, "extra", bad, "common")
	check(result["approval"].is_empty(), "default cannot launder unrelated structural failures")
	var b: CreationBasket = bank()
	var contents: Array = [{"kind": "body", "body_id": "body_1", "band": "common", "personality_count": 2}, {"kind": "power", "body_id": "body_1", "id": "trail_dot"}]
	var q: Dictionary = b.quote(contents)
	q["identity_probe"] = true
	check(b.quote(contents).has("identity_probe"), "quote returns exact same issued object")
	q.erase("identity_probe")
	check(q["total"] == 29 and q.has("lines") and q.has("debtAfter") and q.has("eligible"), "one body/trait/power price object")
	var partial: Array = contents.duplicate(true)
	partial.append({"kind": "power", "body_id": "body_1", "id": "unbuilt-proposal"})
	partial.append({"kind": "unknown", "body_id": "body_1"})
	var before: String = EraLedger.canonical(b.snapshot())
	var old_luck: String = EraLedger.canonical(b._luck.snapshot())
	var written: int = writes
	result = b.commit(b.quote(partial))
	check(not result["ok"] and result["failures"].size() >= 2 and before == EraLedger.canonical(b.snapshot()) and old_luck == EraLedger.canonical(b._luck.snapshot()) and writes == written, "partial failure returns ALL errors, every balance/luck byte-identical, zero writes")
	var stale: Dictionary = q.duplicate(true)
	stale["contents"][0]["personality_count"] = 3
	check(b.commit(stale)["failures"][0]["code"] == "stale_basket_id" and writes == written, "stale contents ID rejected outright")
	fail_write = true
	check(b.commit(q)["failures"][0]["code"] == "atomic_write_failed" and before == EraLedger.canonical(b.snapshot()) and writes == written, "failed durable write adopts no state")
	fail_write = false
	result = b.commit(q)
	check(result["ok"] and result["spent"] == 29 and result["expired"] == 71 and b.snapshot()["balance"] == 0 and writes == written + 1, "one durable write, exact remainder expiry, debt application")
	before = EraLedger.canonical(b.snapshot())
	clock_ms += 100000
	check(b.commit(q) == result and before == EraLedger.canonical(b.snapshot()) and writes == written + 1, "double commit returns first receipt unchanged, including after expiry")
	var copy := CreationBasket.new(b._luck)
	check(copy.restore(JSON.parse_string(JSON.stringify(b.snapshot()))) and EraLedger.canonical(copy.commit(q)) == EraLedger.canonical(result), "same receipt idempotent across reload")
	clock_ms = 1000
	b = bank()
	q = b.quote(contents)
	clock_ms = int(q["expires_at"]) - 1
	check(b.commit(q)["ok"], "one millisecond before expiry boundary is valid")
	clock_ms = 1000
	b = bank()
	q = b.quote(contents)
	before = EraLedger.canonical(b.snapshot())
	written = writes
	clock_ms = int(q["expires_at"])
	check(b.commit(q)["failures"].any(func(e: Dictionary) -> bool: return e["code"] == "quote_expired") and before == EraLedger.canonical(b.snapshot()) and writes == written, "expiry exactly at boundary rejects with zero writes")
	clock_ms = 1000
	b = bank(0, 10)
	var mixed: Array = [contents[0], {"kind": "draw", "body_id": "body_1"}]
	q = b.quote(mixed)
	check(q["eligible"][0]["reasons"].has("debt_blocks_purchase") and q["eligible"][1]["eligible"], "debt marks purchase individually, free draw untouched in same basket")
	before = EraLedger.canonical(b.snapshot())
	old_luck = EraLedger.canonical(b._luck.snapshot())
	written = writes
	check(not b.commit(q)["ok"] and before == EraLedger.canonical(b.snapshot()) and old_luck == EraLedger.canonical(b._luck.snapshot()) and writes == written, "mixed debt basket is atomic: rejected paid line cannot erase or consume draw")
	result = b.commit(b.quote([mixed[1]]))
	check(result["ok"] and result["debtAfter"] == 10 and not b._luck.receipt_for("body_1").is_empty() and writes == written + 1, "free draw commits with debt retained and one write")
	var pending_player := V1Luck.new()
	pending_player.rebuild({"version": "TEST-ONLY-dry", "entries": [], "retired": []})
	for i in range(1, 6):
		pending_player.draw("body_%d" % i, "era-test", i)
	check(pending_player.pending_count() == 3 and pending_player.receipt_for("body_4")["status"] == "awaiting_admission" and pending_player.receipt_for("body_5")["status"] == "awaiting_admission", "player cap3 committed pending; further owed unrolled requests persist without reroll")
	var pending_copy := V1Luck.new()
	check(pending_copy.restore(JSON.parse_string(JSON.stringify(pending_player.snapshot()))) and pending_copy.receipt_for("body_5")["status"] == "awaiting_admission", "unrolled FIFO requests also persist across save")
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/legacy_pending_rev3.json"))
	var migration := V1Luck.new()
	check(migration.restore(old) and EraLedger.canonical(migration.receipt_for("body_1")) == EraLedger.canonical(old["receipts"][0]), "accepted revision3 pending migrates without changing seed, tier or original receipt")
	var replay := V1Luck.new()
	check(replay.restore(migration.snapshot()) and replay.snapshot() == migration.snapshot(), "explicit old-to-current migration journal replays")
	var malformed_luck: Dictionary = migration.snapshot()
	malformed_luck["commands"].append("not a command")
	var prior_luck: String = EraLedger.canonical(replay.snapshot())
	check(not replay.restore(malformed_luck) and EraLedger.canonical(replay.snapshot()) == prior_luck, "malformed luck command fails closed before typed access without changing player state")
	var bank_before: String = EraLedger.canonical(b.snapshot())
	check(not b.credit_provisional({"provisional": true, "award": 999, "result": {"status": "pending"}}).get("ok") and EraLedger.canonical(b.snapshot()) == bank_before, "pending/unverified settlement cannot credit bank; zero writes or mutation")
	# Synthetic HTTP unit receipt ONLY: never used by the real internal life run.
	var unit_packet: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/local_adapter_http_unit_only.json"))
	var funded: CreationBasket = bank(0)
	var funding_before: String = EraLedger.canonical(funded.snapshot())
	written = writes
	fail_write = true
	check(not funded.credit_provisional(unit_packet).get("ok") and EraLedger.canonical(funded.snapshot()) == funding_before and writes == written, "unit-only local credit: sink failure leaves bank byte-identical")
	fail_write = false
	check(funded.credit_provisional(unit_packet).get("ok") and funded.snapshot()["balance"] == 1 and writes == written + 1, "unit-only validated local award funds bank provisionally once")
	check(funded.credit_provisional(unit_packet).get("duplicate") and writes == written + 1, "unit-only local award replay never credits or writes twice")
	var funded_reload := CreationBasket.new(funded._luck)
	check(funded_reload.restore(JSON.parse_string(JSON.stringify(funded.snapshot()))), "unit-only local funding replays frozen validator without another model call")
	var funded_quote: Dictionary = funded.quote([{"kind": "draw", "body_id": "body_1"}])
	check(funded.commit(funded_quote).get("ok") and funded.snapshot()["balance"] == 0, "unit-only local funding flows through shared basket planner and expires remainder")
	check(funded_reload.restore(JSON.parse_string(JSON.stringify(funded.snapshot()))), "unit-only funding plus basket audit replay through same credit and quote/commit functions")
	var debt_packet: Dictionary = manual_unit_packet("unit_debt", -2, 2)
	check(debt_packet.get("award") == -4, "unit debt originates from two validated per-act scores")
	for award: int in [0, 2, 4, 6, -2]:
		var repayment: CreationBasket = bank(0)
		check(repayment.credit_provisional(debt_packet).get("ok") and repayment.snapshot()["debt"] == 4, "unit credit creates real audited debt4")
		var packet: Dictionary = manual_unit_packet("unit_repayment", -2 if award < 0 else (0 if award == 0 else 2), maxi(1, absi(award) >> 1))
		var prior: String = EraLedger.canonical(repayment.snapshot())
		written = writes
		fail_write = true
		check(not repayment.credit_provisional(packet).get("ok") and EraLedger.canonical(repayment.snapshot()) == prior and writes == written, "repayment sink failure preserves debt and bank atomically")
		fail_write = false
		var paid: Dictionary = repayment.credit_provisional(packet)
		check(paid.get("ok") and paid["debtAfter"] == maxi(0, 4 - award) and paid["balance"] == maxi(0, award - 4), "award%d against debt4: debt%d bank%d" % [award, maxi(0, 4 - award), maxi(0, award - 4)])
		check(repayment.credit_provisional(packet).get("duplicate") and writes == written + 1, "repayment retry cannot clear debt or credit twice")
		var repaid_reload := CreationBasket.new(repayment._luck)
		check(repaid_reload.restore(JSON.parse_string(JSON.stringify(repayment.snapshot()))) and EraLedger.canonical(repaid_reload.snapshot()) == EraLedger.canonical(repayment.snapshot()), "debt repayment audit replays across reload")
	check(not b._luck.launch_ready(), "eight powers admit playtest, never satisfy launch minimum40")
	print("Creation block: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
