class_name ManualSettlementPanel
extends PanelContainer
## Blank per-act inputs, not an auto-scorer. Same frozen validator as local/model.
signal submitted(submission: Dictionary)
signal closed
const SCOPE_NOTICE: String = "PASSIVITY OUT OF SCOPE: the eligible-opportunity penalty clock is not wired. Opportunity logs are context only. Do not invent or score passivity penalties. Positive awards repay debt first; only the remainder enters the bank. Paid purchases stay blocked while debt remains."
var _identity: LineEdit
var _timestamp: LineEdit
var _kind: OptionButton
var _rows: Array = []
var _request: Dictionary = {}
var _list: VBoxContainer
var scope_notice: Label
var feedback: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)
	var scroll := ScrollContainer.new()
	margin.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var title := Label.new()
	title.text = "MANUAL / PROVISIONAL — no model or network. Enter EACH act, not a lump total."
	_list.add_child(title)
	scope_notice = Label.new()
	scope_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scope_notice.text = SCOPE_NOTICE
	_list.add_child(scope_notice)
	_identity = LineEdit.new()
	_identity.placeholder_text = "Scorer identity (required; stored in receipt)"
	_list.add_child(_identity)
	_timestamp = LineEdit.new()
	_timestamp.text = Time.get_datetime_string_from_system(true) + "Z"
	_list.add_child(_timestamp)
	_kind = OptionButton.new()
	_kind.add_item("human")
	_kind.add_item("assistant-authored-reference")
	_list.add_child(_kind)
	feedback = Label.new()
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(feedback)
	hide()


func open(request: Dictionary) -> void:
	_timestamp.text = Time.get_datetime_string_from_system(true) + "Z"
	_request = request.duplicate(true)
	scope_notice.text = SCOPE_NOTICE + "\nFrozen journal: %d / %d events (includes non-scoring context)." % [request["events"].size(), LocalLifeSettlement.MAX_BODY_EVENTS]
	for child: Node in _list.get_children():
		if child.has_meta("act_row"):
			_list.remove_child(child)
			child.queue_free()
	_rows.clear()
	feedback.text = "Fidelity: -2 / 0 / 1 / 2. Stakes: 1 / 2 / 4 / 8; must equal engine evidence. Citation must EXACTLY match this act. Scores/total are engine-derived and verified."
	for event: Dictionary in request["events"]:
		if not event["scorable"]:
			continue
		var box := VBoxContainer.new()
		box.set_meta("act_row", true)
		_list.add_child(box)
		var label := Label.new()
		label.text = "%s / definition %d / engine stakes %d\n%s" % [event["id"], int(event["definition_version"]), int(event["stakes"]), event["text"]]
		label.text += "\nFrozen definition: " + str(request["definitions"][str(int(event["definition_version"]))]["text"]) + "\nEngine context: " + JSON.stringify(event.get("detail", {}))
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 900
		box.add_child(label)
		var fidelity := LineEdit.new()
		fidelity.placeholder_text = "Enter fidelity (-2, 0, 1, 2)"
		box.add_child(fidelity)
		var stakes := LineEdit.new()
		stakes.placeholder_text = "Enter stakes (must match engine)"
		box.add_child(stakes)
		var citation := LineEdit.new()
		citation.placeholder_text = "Enter exact citation for THIS act (required even if scored zero)"
		box.add_child(citation)
		_rows.append({"event": event, "fidelity": fidelity, "stakes": stakes, "citation": citation})
	for item: Array in [["Validate every act / submit provisional settlement", _submit], ["Back", func() -> void: hide(); closed.emit()]]:
		var button := Button.new()
		button.set_meta("act_row", true)
		button.text = item[0]
		button.pressed.connect(item[1])
		_list.add_child(button)
	show()


func _submit() -> void:
	var rows: Array = []
	for row: Dictionary in _rows:
		if not row["fidelity"].text.is_valid_int() or not row["stakes"].text.is_valid_int():
			feedback.text = "Every act requires explicit integer fidelity and stakes; nothing submitted."
			return
		var event: Dictionary = row["event"]
		rows.append({"event_id": event["id"], "definition_version": int(event["definition_version"]), "clause_id": "definition", "match": int(row["fidelity"].text), "stakes": int(row["stakes"].text), "penalty_kind": event.get("penalty_evidence", "none"), "citation": row["citation"].text})
	submitted.emit({"request_hash": _request["request_hash"], "scorer": {"identity": _identity.text, "timestamp": _timestamp.text, "kind": _kind.get_item_text(_kind.selected)}, "rows": rows})
