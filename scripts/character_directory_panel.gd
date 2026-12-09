class_name CharacterDirectoryPanel
extends PanelContainer
signal closed
var _roster: CharacterRoster
var _search: LineEdit
var _list: ItemList
var _details: RichTextLabel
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
	position = Vector2(100, 40)
	size = Vector2(1080, 620)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	var box := VBoxContainer.new()
	margin.add_child(box)
	_heading = Label.new()
	_heading.add_theme_font_size_override("font_size", 23)
	box.add_child(_heading)
	_search = LineEdit.new()
	_search.placeholder_text = "Search names, IDs or occupations across all 500 persistent profiles"
	_search.text_changed.connect(func(_text: String) -> void: _refresh())
	box.add_child(_search)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(row)
	_list = ItemList.new()
	_list.custom_minimum_size = Vector2(310, 450)
	_list.item_selected.connect(func(index: int) -> void: show_profile(_list.get_item_metadata(index)))
	row.add_child(_list)
	_details = RichTextLabel.new()
	_details.bbcode_enabled = false
	_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_details)
	var back := Button.new()
	back.text = "Return / profiles are not 500 unique models or trained AIs"
	back.custom_minimum_size.y = 38
	back.pressed.connect(func() -> void: closed.emit())
	box.add_child(back)
	hide()


func open(roster: CharacterRoster) -> void:
	_roster = roster
	var stats: Dictionary = roster.report()
	_heading.text = "CHARACTER DIRECTORY / %d profiles / %d generated drafts" % [stats["registered"], stats["generated"]]
	_search.text = ""
	_refresh()
	_details.text = "Select a character to inspect their identity, contextual traits, goals, relationships and routine. Existing nine authored identities are retained; generated personality assignments await content review. Nearby bodies reuse temporary stylised models."
	show()
	_search.grab_focus()


func _refresh() -> void:
	_list.clear()
	if _roster == null:
		return
	for id: String in _roster.search(_search.text):
		var profile: Dictionary = _roster.profile(id)
		var index: int = _list.add_item(profile["name"])
		_list.set_item_metadata(index, id)


func show_profile(id: String) -> void:
	var profile: Dictionary = _roster.profile(id)
	if profile.is_empty():
		return
	var lines: Array[String] = ["%s / %s" % [profile["name"], id], "%s / age %s / %s" % [profile.get("occupation", "resident"), profile.get("age", "unknown"), profile.get("home", "linden")], "Content: " + str(profile["content_state"]), "", profile["biography"], "", "CONTEXTUAL TRAITS / NOT SCORED"]
	for item: Dictionary in profile.get("traits", []):
		lines.append(TraitCatalogue.caption(item["trait_id"]) + ": " + str(item["context"]))
	lines.append("\nGOALS")
	for goal: String in profile.get("goals", []):
		lines.append("• " + goal)
	lines.append("\nRELATIONSHIPS")
	for relationship: Dictionary in profile.get("relationships", []):
		var other: Dictionary = _roster.profile(relationship["entity_id"])
		lines.append("%s: %s" % [relationship["kind"], other.get("name", relationship["entity_id"])])
	lines.append("\nROUTINE (profile plan, not full autonomous job AI)")
	for step: String in profile.get("schedule", []):
		lines.append(step)
	lines.append("\nWITNESSED MEMORIES")
	for fact: String in _roster.memories(id):
		lines.append(fact)
	_details.text = "\n".join(lines)
