class_name CharacterCreatorPanel
extends PanelContainer
signal saved
signal closed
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
var _feedback: Label
var _loading: bool = false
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
	margin.add_child(box)
	_heading = Label.new()
	_heading.add_theme_font_size_override("font_size", 23)
	box.add_child(_heading)
	_name = LineEdit.new()
	_name.placeholder_text = "Character name (required, up to 64 characters)"
	_name.max_length = 64
	box.add_child(_name)
	_background = LineEdit.new()
	_background.placeholder_text = "Background (optional; not proof of powers or purchased status)"
	_background.max_length = 2048
	box.add_child(_background)
	_search = LineEdit.new()
	_search.placeholder_text = "Search all 1,000 traits by word or source number. Repeated words retain separate IDs."
	_search.text_changed.connect(func(_text: String) -> void: _refresh_available())
	box.add_child(_search)
	var lists := HBoxContainer.new()
	lists.custom_minimum_size.y = 210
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
	_definition.placeholder_text = "Define this character in your own words (required). What does each trait mean in their actions?"
	_definition.custom_minimum_size.y = 105
	_definition.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.add_child(_definition)
	_feedback = Label.new()
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.custom_minimum_size.y = 45
	box.add_child(_feedback)
	var buttons := HBoxContainer.new()
	box.add_child(buttons)
	_button(buttons, "Save draft & return", _save)
	_button(buttons, "Check review availability", func() -> void:
		_feedback.text = "Final approval pending: review rules await your approval and the hosted reviewer is not connected. No score or semantic approval is fabricated.")
	_button(buttons, "Cancel / return", func() -> void: closed.emit())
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
	_selected.clear()
	for id: String in draft.get("traits", []):
		_selected.append(id)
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
	_feedback.text = "DRAFT ONLY — select traits, add context and define your character. Saving is not AI approval. No Faith weights or automatic good/bad classifications."
	show()
	_name.grab_focus()


func add_trait(id: String) -> void:
	if TraitCatalogue.has(id) and not id in _selected:
		_selected.append(id)
		_refresh_chosen()


func remove_trait(id: String) -> void:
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


func _save() -> void:
	if _definition.text.length() > 4096:
		_feedback.text = "Definition exceeds the 4,096-character storage limit. Your current draft has not been replaced."
		return
	if not _book.save_draft({"name": _name.text.strip_edges(), "background": _background.text.strip_edges(), "definition": _definition.text.strip_edges(), "traits": _selected.duplicate(), "contexts": _contexts.duplicate(true)}):
		_feedback.text = "Draft not saved. Choose a role, provide a name and definition, and select at least one valid trait. Approved definitions cannot be rewritten."
		return
	saved.emit()
