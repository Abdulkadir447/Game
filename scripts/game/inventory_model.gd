extends RefCounted
## Inventory + equipment model. No nodes. Emits through the `changed` signal.
## v2: the bag is SLOT-BASED — 10 slots, stacks of 5. Magic crystals obey the
## player's rule: same monster AND same rank share a stack; anything else
## takes a different slot, and more than 5 spills into a new slot.
## Quest items live in a separate pouch so the 10-slot rule can never
## softlock a quest. Mirrored by tests/test_inventory_logic.py.

const Data = preload("res://scripts/game/data.gd")
const Rpg = preload("res://scripts/game/rpg.gd")

signal changed

var slots: Array = []              # Array of BAG_SLOTS entries: null or {"id": String, "count": int}
var items: Dictionary = {}         # derived compat view: item_id -> total count (bag + pouch)
var quest_items: Dictionary = {}   # item_id -> count (never consumes bag slots)
var equipment: Dictionary = {}     # slot -> item_id ("" when empty)
var gold: int = 0
var class_id: String = ""
var base_carry: float = 20.0

func _init(p_class_id: String = "") -> void:
	class_id = p_class_id
	for slot in Data.EQUIP_SLOTS:
		equipment[slot] = ""
	gold = 0
	_reset_slots()

func _reset_slots() -> void:
	slots = []
	for _i in Data.BAG_SLOTS:
		slots.append(null)
	quest_items = {}
	_rebuild_items_view()

func _rebuild_items_view() -> void:
	items = {}
	for entry in slots:
		if entry != null:
			items[entry["id"]] = int(items.get(entry["id"], 0)) + int(entry["count"])
	for qid in quest_items:
		items[qid] = int(items.get(qid, 0)) + int(quest_items[qid])

# ---------------------------------------------------------------------------
# Bag basics
# ---------------------------------------------------------------------------
func used_slots() -> int:
	var n: int = 0
	for entry in slots:
		if entry != null:
			n += 1
	return n

func free_slots() -> int:
	return Data.BAG_SLOTS - used_slots()

func max_stack(item_id: String) -> int:
	return Rpg.max_stack_for(item_id)

func count_of(item_id: String) -> int:
	return int(items.get(item_id, 0))

func has_item(item_id: String, count: int = 1) -> bool:
	return count_of(item_id) >= count

func add_item(item_id: String, count: int = 1) -> bool:
	## Fills existing stacks of the SAME id first (crystals: same monster and
	## same rank share a stack, max 5), then open slots, max 5 per slot.
	## Returns false when the 10-slot bag cannot hold everything (nothing is
	## added in that case — all-or-nothing keeps drops predictable).
	if count <= 0:
		return false
	if not Data.ITEMS.has(item_id):
		push_error("inventory.add_item: unknown item id '%s'" % item_id)
		return false
	var def: Dictionary = Data.ITEMS[item_id]
	if str(def.get("kind", "")) == "quest":
		quest_items[item_id] = int(quest_items.get(item_id, 0)) + count
		_rebuild_items_view()
		changed.emit()
		return true
	var stack_max: int = max_stack(item_id)
	# simulate capacity first
	var room: int = 0
	for entry in slots:
		if entry == null:
			room += stack_max
		elif entry["id"] == item_id:
			room += stack_max - int(entry["count"])
	if room < count:
		return false
	var left: int = count
	# top up same-id stacks
	for entry in slots:
		if left <= 0:
			break
		if entry != null and entry["id"] == item_id and int(entry["count"]) < stack_max:
			var add_now: int = mini(stack_max - int(entry["count"]), left)
			entry["count"] = int(entry["count"]) + add_now
			left -= add_now
	# then open slots
	for i in slots.size():
		if left <= 0:
			break
		if slots[i] == null:
			var put: int = mini(stack_max, left)
			slots[i] = {"id": item_id, "count": put}
			left -= put
	_rebuild_items_view()
	changed.emit()
	return true

func add_item_report(item_id: String, count: int = 1) -> Dictionary:
	## {"ok", "reason"} — same rules as add_item but says why it failed.
	if add_item(item_id, count):
		return {"ok": true, "reason": ""}
	return {"ok": false, "reason": "Inventory full — %d slots, stacks of %d." % [Data.BAG_SLOTS, Data.STACK_MAX_DEFAULT]}

func remove_item(item_id: String, count: int = 1) -> bool:
	if count <= 0:
		return false
	var have: int = count_of(item_id)
	if have < count:
		return false
	var def: Dictionary = Data.ITEMS.get(item_id, {})
	if str(def.get("kind", "")) == "quest":
		var left_q: int = have - count
		if left_q == 0:
			quest_items.erase(item_id)
		else:
			quest_items[item_id] = left_q
		_rebuild_items_view()
		changed.emit()
		return true
	var left: int = count
	# peel from the back so partially used stacks clean up first
	var i: int = slots.size() - 1
	while i >= 0 and left > 0:
		var entry = slots[i]
		if entry != null and entry["id"] == item_id:
			var take: int = mini(int(entry["count"]), left)
			entry["count"] = int(entry["count"]) - take
			left -= take
			if int(entry["count"]) <= 0:
				slots[i] = null
		i -= 1
	_rebuild_items_view()
	changed.emit()
	return true

func slot_at(index: int) -> Dictionary:
	## UI helper: {"id","count"} or {} for an empty slot.
	if index < 0 or index >= slots.size() or slots[index] == null:
		return {}
	return {"id": slots[index]["id"], "count": int(slots[index]["count"])}

func add_gold(amount: int) -> void:
	gold = maxi(gold + amount, 0)
	changed.emit()

func spend_gold(amount: int) -> bool:
	if amount < 0 or gold < amount:
		return false
	gold -= amount
	changed.emit()
	return true

# ---------------------------------------------------------------------------
# Weight
# ---------------------------------------------------------------------------
func total_weight() -> float:
	var w: float = 0.0
	for item_id in items:
		var def: Dictionary = Data.ITEMS.get(item_id, {})
		w += float(def.get("weight", 0.0)) * float(items[item_id])
	for slot in equipment:
		var eq: String = equipment[slot]
		if eq != "":
			var edef: Dictionary = Data.ITEMS.get(eq, {})
			w += float(edef.get("weight", 0.0))
	return w

func carry_capacity(carry_from_attrs: float) -> float:
	return carry_from_attrs

func is_overweight(carry_from_attrs: float) -> bool:
	return total_weight() > carry_from_attrs

# ---------------------------------------------------------------------------
# Equipment
# ---------------------------------------------------------------------------
func can_equip(item_id: String) -> Dictionary:
	## {"ok": bool, "reason": String}
	if not Data.ITEMS.has(item_id):
		return {"ok": false, "reason": "Unknown item."}
	var def: Dictionary = Data.ITEMS[item_id]
	var slot: String = def.get("slot", "")
	if slot == "" or not equipment.has(slot):
		return {"ok": false, "reason": "%s cannot be equipped." % def.get("name", item_id)}
	if count_of(item_id) <= 0:
		return {"ok": false, "reason": "You do not have %s." % def.get("name", item_id)}
	var allowed: Array = def.get("classes", [])
	if not allowed.is_empty() and not allowed.has(class_id):
		return {"ok": false, "reason": "Your class cannot use %s." % def.get("name", item_id)}
	return {"ok": true, "reason": ""}

func equip(item_id: String) -> Dictionary:
	## Equips one from the pack; previous item returns to the pack (or fails
	## gracefully, keeping the old gear on, when the bag is full).
	var check: Dictionary = can_equip(item_id)
	if not check["ok"]:
		return check
	var def: Dictionary = Data.ITEMS[item_id]
	var slot: String = def.get("slot", "")
	var current: String = equipment.get(slot, "")
	if current == item_id:
		return {"ok": true, "reason": ""}
	remove_item(item_id, 1)
	if current != "":
		if not add_item(current, 1):
			# bag full: undo and keep current gear
			add_item(item_id, 1)
			return {"ok": false, "reason": "Inventory full — no room for your old %s." % Data.item_name(current)}
	equipment[slot] = item_id
	changed.emit()
	return {"ok": true, "reason": ""}

func unequip(slot: String) -> bool:
	if not equipment.has(slot):
		return false
	var current: String = equipment[slot]
	if current == "":
		return false
	if not add_item(current, 1):
		return false  # no room in the bag; keep it equipped
	equipment[slot] = ""
	changed.emit()
	return true

func equipped_item(slot: String) -> String:
	return equipment.get(slot, "")

func weapon_tier() -> int:
	var w: String = equipment.get("weapon", "")
	if w == "":
		return 0
	return int(Data.ITEMS.get(w, {}).get("tier", 0))

func upgrade_weapon() -> Dictionary:
	## Smith service: replaces the equipped weapon with the next tier.
	var w: String = equipment.get("weapon", "")
	if w == "":
		return {"ok": false, "reason": "No weapon equipped."}
	var def: Dictionary = Data.ITEMS.get(w, {})
	var tier: int = int(def.get("tier", 0))
	var next_id: String = Data.weapon_kind_item(class_id, tier + 1)
	if next_id == "":
		return {"ok": false, "reason": "Your weapon is already at its peak."}
	equipment["weapon"] = next_id
	changed.emit()
	return {"ok": true, "reason": "", "new_weapon": next_id}

# ---------------------------------------------------------------------------
# Bonuses
# ---------------------------------------------------------------------------
func equip_bonus() -> Dictionary:
	## Merged {"attrs": {...}, "derived": {...}} from all equipped items.
	var attrs: Dictionary = {}
	var derived: Dictionary = {}
	for slot in equipment:
		var item_id: String = equipment[slot]
		if item_id == "":
			continue
		var def: Dictionary = Data.ITEMS.get(item_id, {})
		var a: Dictionary = def.get("stats", {})
		for key in a:
			attrs[key] = float(attrs.get(key, 0.0)) + float(a[key])
		var d: Dictionary = def.get("derived", {})
		for key in d:
			derived[key] = float(derived.get(key, 0.0)) + float(d[key])
	return {"attrs": attrs, "derived": derived}

# ---------------------------------------------------------------------------
# Consumables
# ---------------------------------------------------------------------------
func use_consumable(item_id: String) -> Dictionary:
	## Returns {"ok", "reason", "heal": {...}} — caller applies healing.
	if not Data.ITEMS.has(item_id):
		return {"ok": false, "reason": "Unknown item."}
	var def: Dictionary = Data.ITEMS[item_id]
	if def.get("kind", "") != "consumable":
		return {"ok": false, "reason": "%s is not consumable." % def.get("name", item_id)}
	if count_of(item_id) <= 0:
		return {"ok": false, "reason": "You have none left."}
	remove_item(item_id, 1)
	return {"ok": true, "reason": "", "heal": def.get("heal", {})}

# ---------------------------------------------------------------------------
# Starter kit
# ---------------------------------------------------------------------------
func give_starter_kit(p_class_id: String) -> void:
	class_id = p_class_id
	var kit: Dictionary = Data.STARTER_KIT.get(p_class_id, {})
	for slot in kit:
		var item_id: String = kit[slot]
		if item_id != "" and Data.ITEMS.has(item_id):
			equipment[slot] = item_id
	add_item("potion_health_s", 3)
	add_item("food_bread", 2)
	gold = 15
	changed.emit()

# ---------------------------------------------------------------------------
# Serialization (v2 slots, with v1 migration)
# ---------------------------------------------------------------------------
func to_dict() -> Dictionary:
	var packed: Array = []
	for entry in slots:
		if entry == null:
			packed.append(null)
		else:
			packed.append({"id": entry["id"], "count": int(entry["count"])})
	return {"slots": packed, "quest_items": quest_items.duplicate(), "equipment": equipment.duplicate(), "gold": gold, "class_id": class_id}

func from_dict(d: Dictionary) -> bool:
	## Accepts the v2 slot format and migrates the v1 flat-items format.
	## Returns false when the dictionary is structurally invalid (fail loudly).
	if not (d.get("equipment") is Dictionary):
		push_error("inventory.from_dict: malformed save block")
		return false
	_reset_slots()
	for slot in Data.EQUIP_SLOTS:
		var eq: String = str(d["equipment"].get(slot, ""))
		equipment[slot] = eq if (eq != "" and Data.ITEMS.has(eq)) else ""
	gold = maxi(int(d.get("gold", 0)), 0)
	if d.get("slots") is Array:
		var saved: Array = d["slots"]
		for i in mini(saved.size(), Data.BAG_SLOTS):
			var entry = saved[i]
			if entry == null or not (entry is Dictionary):
				slots[i] = null
			else:
				var item_id: String = str(entry.get("id", ""))
				var c: int = int(entry.get("count", 0))
				if item_id != "" and Data.ITEMS.has(item_id) and c > 0:
					slots[i] = {"id": item_id, "count": mini(c, max_stack(item_id))}
				else:
					slots[i] = null
		if d.get("quest_items") is Dictionary:
			for qid in d["quest_items"]:
				if Data.ITEMS.has(qid) and int(d["quest_items"][qid]) > 0:
					quest_items[qid] = int(d["quest_items"][qid])
		_rebuild_items_view()
		changed.emit()
		return true
	# v1 migration: flat {"items": {id: count}} packed into slots (quest items -> pouch)
	if d.get("items") is Dictionary:
		for item_id in d["items"]:
			if not Data.ITEMS.has(item_id):
				push_error("inventory.from_dict: unknown item '%s' dropped" % item_id)
				continue
			var c2: int = int(d["items"][item_id])
			if c2 > 0:
				add_item(item_id, c2)  # overflow beyond 10 slots is dropped by design
		changed.emit()
		return true
	push_error("inventory.from_dict: no items or slots block")
	return false
