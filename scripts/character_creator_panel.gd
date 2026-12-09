class_name CharacterCreatorPanel
extends PanelContainer
signal saved
signal closed
signal changed
signal before_review
var review_service: StructuralReview
var basket_service: CreationBasket
var _band: OptionButton
var _physical: LineEdit
var _last_quote: Dictionary = {}
var _book: CharacterCreator
var _selected: Array[String] = []
var _contexts: Dictionary = {}
var _active_trait: String = ""
var _search: LineEdit
var _available: ItemList
var _chosen: ItemList
var _name: LineEdit
var _background: LineEdit
var _definition: TextEdit
var _context: LineEdit
var _feedback: TextEdit
var _loading: bool = false
var _quote: Label
var _heading: Label


func _ready() -> void:
	# The gameplay theme uses translucent panels. Authoring text needs an opaque
	# surface so moving scenery/HUD cannot compete with definitions and trait lists.
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color(0.045, 0.065, 0.065, 1.0)
	surface.border_color = Color(0.36, 0.49, 0.43, 1.0)
	surface.set_border_width_all(1)
	surface.set_corner_radius_all(6)
	add_theme_stylebox_override("panel", surface)
	position = Vector2(120, 30)
	size = Vector2(1040, 650)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1000, 610)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	_heading = Label.new()
	_heading.add_theme_font_size_override("font_size", 23)
	box.add_child(_heading)
	_name = LineEdit.new()
	_name.placeholder_text = "Character name (required, up to 64 characters)"
	_name.max_length = 64
	box.add_child(_name)
	_background = LineEdit.new()
	_background.placeholder_text = "Optional background: band-neutral text or [band] text; no unpaid station claims. Structural only."
	_background.max_length = 2048
	box.add_child(_background)
	_search = LineEdit.new()
	_search.placeholder_text = "Search all 1,000 traits by word or source number. Repeated words retain separate IDs."
	_search.text_changed.connect(func(_text: String) -> void: _refresh_available())
	box.add_child(_search)
	var lists := HBoxContainer.new()
	lists.custom_minimum_size.y = 170
	box.add_child(lists)
	_available = ItemList.new()
	_available.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_available.item_activated.connect(func(index: int) -> void: add_trait(_available.get_item_metadata(index)))
	lists.add_child(_available)
	var actions := VBoxContainer.new()
	lists.add_child(actions)
	_button(actions, "Add →", func() -> void:
		var indices: PackedInt32Array = _available.get_selected_items()
		if not indices.is_empty():
			add_trait(_available.get_item_metadata(indices[0])))
	_button(actions, "← Remove", func() -> void:
		var indices: PackedInt32Array = _chosen.get_selected_items()
		if not indices.is_empty():
			remove_trait(_chosen.get_item_metadata(indices[0])))
	_chosen = ItemList.new()
	_chosen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chosen.item_selected.connect(func(index: int) -> void:
		_loading = true
		_active_trait = _chosen.get_item_metadata(index)
		_context.text = _contexts.get(_active_trait, "")
		_loading = false)
	lists.add_child(_chosen)
	_context = LineEdit.new()
	_context.placeholder_text = "Context for the selected trait (optional draft clarification, e.g. with allies / under pressure)"
	_context.max_length = 512
	_context.text_changed.connect(func(text: String) -> void:
		if not _loading and not _active_trait.is_empty():
			_contexts[_active_trait] = text)
	box.add_child(_context)
	_definition = TextEdit.new()
	_definition.placeholder_text = "Define this character (required, up to 2,048 characters / 8 personality traits). Token checking occurs at final review."
	_definition.custom_minimum_size.y = 85
	_definition.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.add_child(_definition)
	_quote = Label.new()
	_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote.add_theme_font_size_override("font_size", 13)
	box.add_child(_quote)
	_definition.text_changed.connect(_refresh_quote)
	var band_row := HBoxContainer.new()
	box.add_child(band_row)
	_band = OptionButton.new()
	for band: String in V1Rulebook.rules()["creation"]["band_prices"]:
		_band.add_item(band)
	_band.item_selected.connect(func(_i: int) -> void: _refresh_quote())
	band_row.add_child(_band)
	_physical = LineEdit.new()
	_physical.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_physical.placeholder_text = "Physical reasons: trait_####=poverty: reason; ... (zero premium)"
	band_row.add_child(_physical)
	_feedback = TextEdit.new()
	_feedback.editable = false
	_feedback.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_feedback.custom_minimum_size.y = 120
	box.add_child(_feedback)
	var buttons := HBoxContainer.new()
	box.add_child(buttons)
	_button(buttons, "Save draft & return", _save)
	_button(buttons, "Structural review / R1–R8", _review)
	_button(buttons, "Re-open once / free", _reopen)
	_button(buttons, "Cancel / return", func() -> void: closed.emit())
	var commit_row := HBoxContainer.new()
	box.add_child(commit_row)
	_button(commit_row, "Quote body basket", _quote_basket)
	_button(commit_row, "Commit displayed quote", _commit_basket)
	_button(commit_row, "Quote free draw only", _quote_draw)
	hide()


func _button(parent: Node, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 38
	button.pressed.connect(action)
	parent.add_child(button)


func open(book: CharacterCreator) -> void:
	_book = book
	var entry: Dictionary = book.current()
	var draft: Dictionary = entry["draft"]
	_band.select(0)
	if review_service != null:
		var review_state: Dictionary = review_service.current(book.current_body())
		if not review_state["approval"].is_empty():
			draft = review_state["approval"]["draft"]
			for i in range(_band.item_count):
				if _band.get_item_text(i) == review_state["approval"]["band"]:
					_band.select(i)
		elif not review_state["submissions"].is_empty():
			draft = review_state["submissions"].back()["draft"]
	_selected.clear()
	for id: String in draft.get("traits", []):
		_selected.append(id)
	_physical.text = ""
	for id: String in draft.get("physical_reasons", {}):
		_physical.text += id + "=" + str(draft["physical_reasons"][id]) + ";"
	_contexts = draft.get("contexts", {}).duplicate(true)
	_name.text = draft.get("name", "")
	_background.text = draft.get("background", "")
	_definition.text = draft.get("definition", "")
	_heading.text = "BODY %d / ROLE: %s / CHARACTER DEFINITION" % [book.current_body(), entry["role"]]
	_search.text = ""
	_active_trait = ""
	_context.text = ""
	_refresh_available()
	_refresh_chosen()
	_feedback.text = "STRUCTURAL ONLY — 2–8 traits for review. Add a line beginning Role reconciliation: followed by your clause. R5 checks presence, not quality or actual reconciliation. Background may be band-neutral. No semantic, PG or tokenizer certification. A missing item uses an empty quoted insertion anchor."
	_set_locked(_locked())
	show()
	_name.grab_focus()


func add_trait(id: String) -> void:
	if _locked():
		_feedback.text = "Re-open the prior record before editing. No semantic approval."
		return
	if TraitCatalogue.has(id) and not id in _selected:
		if _selected.size() >= 8:
			_feedback.text = "V1 permits at most eight personality traits. Remove one before adding another."
			return
		_selected.append(id)
		_refresh_chosen()


func remove_trait(id: String) -> void:
	if _locked():
		_feedback.text = "Re-open the prior record before editing. No semantic approval."
		return
	_selected.erase(id)
	_contexts.erase(id)
	if _active_trait == id:
		_active_trait = ""
		_context.text = ""
	_refresh_chosen()


func _refresh_available() -> void:
	_available.clear()
	for id: String in TraitCatalogue.search(_search.text):
		var index: int = _available.add_item(TraitCatalogue.caption(id))
		_available.set_item_metadata(index, id)


func _refresh_chosen() -> void:
	_chosen.clear()
	for id: String in _selected:
		var index: int = _chosen.add_item(TraitCatalogue.caption(id))
		_chosen.set_item_metadata(index, id)
	_refresh_quote()


func _save() -> void:
	if _definition.text.length() > 2048:
		_feedback.text = "Definition exceeds the approved 2,048-character v1 limit. Your current draft has not been replaced."
		return
	if not _book.save_draft({"name": _name.text, "background": _background.text, "definition": _definition.text, "traits": _selected.duplicate(), "contexts": _contexts.duplicate(true)}):
		_feedback.text = "Draft not saved. Choose a role, provide a name and definition, and select at least one valid trait. Approved definitions cannot be rewritten."
		return
	saved.emit()


func _refresh_quote() -> void:
	if not is_instance_valid(_quote):
		return
	var price_count: int = maxi(1, StructuralReview.personality_count({"traits": _selected}))
	var premium: int = V1Rulebook.trait_premium(price_count) if not _selected.is_empty() and _selected.size() <= 8 else -1
	if premium < 0:
		_quote.text = "V1 envelope: select 1–8 personality traits. %d / 2,048 characters. No semantic approval." % _definition.text.length()
		return
	var poverty: Dictionary = V1Rulebook.body_quote("poverty", price_count)
	var common: Dictionary = V1Rulebook.body_quote("common", price_count)
	var comfortable: Dictionary = V1Rulebook.body_quote("comfortable", price_count)
	if poverty.get("ok") != true or common.get("ok") != true or comfortable.get("ok") != true:
		_quote.text = "V1 rulebook unavailable; no quote or approval."
		return
	_quote.text = "V1 QUOTE ONLY · %d/8 traits · %d/2,048 characters · Personality premium %d Faith\nPoverty %d / Common %d / Comfortable %d. Physical premium 0. Higher bands require certified era stations. This is not a purchase; old demo Faith/coins cannot fund v1. Tokenizer + semantic review still pending." % [_selected.size(), _definition.text.length(), premium, poverty["cost"], common["cost"], comfortable["cost"]]


func review_form() -> Dictionary:
	var reasons: Dictionary = {}
	if is_instance_valid(_physical):
		for piece: String in _physical.text.split(";", false):
			var pair: PackedStringArray = piece.split("=", true, 1)
			if pair.size() == 2:
				reasons[pair[0].strip_edges()] = pair[1].strip_edges()
	return {"name": _name.text, "background": _background.text, "definition": _definition.text, "traits": _selected.duplicate(), "contexts": _contexts.duplicate(true), "physical_reasons": reasons}


func _review() -> void:
	if review_service == null:
		_feedback.text = "Structural review unavailable; no approval written."
		return
	before_review.emit()
	var result: Dictionary = review_service.submit(_book.current_body(), _book.current()["role"], review_form(), _band.get_item_text(_band.selected))
	var output: Array[String] = ["STRUCTURAL ONLY / semantic_approval=false"]
	for error: Dictionary in result.get("errors", []):
		output.append("%s / %s line %d / %s" % [error["code"], error["field"], int(error["line"]), JSON.stringify(error["text"])])
	if not result.get("approval", {}).is_empty():
		var record: Dictionary = result["approval"]
		_definition.text = record["draft"]["definition"]
		var stored: Dictionary = record["draft"].duplicate(true)
		stored.erase("physical_reasons")
		_book.save_draft(stored)
		_set_locked(true)
		output.append("source=%s / definition=%s / rules=%s" % [record["source"], record["definition_hash"], record["rules_version_hash"]])
		if not str(record["notice"]).is_empty():
			output.append(record["notice"])
	else:
		output.append(str(result.get("error", "Revise the enumerated fields and resubmit.")))
	_feedback.text = "\n".join(output)
	_last_quote = {}
	changed.emit()


func _reopen() -> void:
	before_review.emit()
	if review_service != null and review_service.reopen(_book.current_body()):
		_set_locked(false)
		_feedback.text = "Prior record voided. One free reopening consumed. No semantic approval."
		_last_quote = {}
		changed.emit()
	else:
		_feedback.text = "Reopening unavailable: requires a current record, unused free reopening and no first death."


func _quote_basket() -> void:
	if basket_service == null:
		return
	basket_service.refresh_quotes()
	var body: String = "body_%d" % _book.current_body()
	_last_quote = basket_service.quote([{"kind": "body", "body_id": body, "band": _band.get_item_text(_band.selected), "personality_count": StructuralReview.personality_count(review_form())}])
	_feedback.text = _quote_text(_last_quote)


func _quote_draw() -> void:
	if basket_service != null:
		basket_service.refresh_quotes()
		_last_quote = basket_service.quote([{"kind": "draw", "body_id": "body_%d" % _book.current_body()}])
		_feedback.text = _quote_text(_last_quote)


func _commit_basket() -> void:
	if basket_service == null or _last_quote.is_empty():
		_feedback.text = "Quote a basket first. No write occurred."
		return
	var result: Dictionary = basket_service.commit(_last_quote)
	_feedback.text = JSON.stringify(result, "  ") + "\nNo semantic approval or Judge inference."


func _quote_text(q: Dictionary) -> String:
	var lines: Array[String] = ["QUOTE / " + str(q["basket_id"]), "Total %d Faith / debtAfter %d / expires_at %d ms (60s lifetime)" % [int(q["total"]), int(q["debtAfter"]), int(q["expires_at"])]]
	for i in range(q["lines"].size()):
		lines.append("Line %d / %s / cost %d / eligible=%s / %s" % [i + 1, q["lines"][i]["kind"], int(q["lines"][i]["cost"]), str(q["eligible"][i]["eligible"]), JSON.stringify(q["eligible"][i]["reasons"])])
	for failure: Dictionary in q["failures"]:
		lines.append("%s / line %d" % [failure["code"], int(failure["index"]) + 1])
	lines.append("Positive settlement repays debt first; only the remainder credits this bank. Paid purchases stay blocked while debt remains.\nSTRUCTURAL ONLY. Legacy coins and Faith cannot fund this bank. Commit takes this exact quote.")
	return "\n".join(lines)


func _locked() -> bool:
	return review_service != null and _book != null and not review_service.current(_book.current_body())["approval"].is_empty()


func _set_locked(value: bool) -> void:
	_definition.editable = not value
	_name.editable = not value
	_background.editable = not value
	_physical.editable = not value
	_band.disabled = value
