extends RefCounted
## Inventory + equipment model. No nodes. Emits through the `changed` signal.
## Mirrored by tests/test_inventory_logic.py.

const Data = preload("res://scripts/game/data.gd")

signal changed

var items: Dictionary = {}          # item_id -> count
var equipment: Dictionary = {}      # slot -> item_id ("" when empty)
var gold: int = 0
var class_id: String = ""
var base_carry: float = 20.0

func _init(p_class_id: String = "") -> void:
	class_id = p_class_id
	for slot in Data.EQUIP_SLOTS:
		equipment[slot] = ""
	gold = 0
	items = {}

# ---------------------------------------------------------------------------
# Basics
# ---------------------------------------------------------------------------
func count_of(item_id: String) -> int:
	return int(items.get(item_id, 0))

func has_item(item_id: String, count: int = 1) -> bool:
	return count_of(item_id) >= count

func add_item(item_id: String, count: int = 1) -> bool:
	if count <= 0:
		return false
	if not Data.ITEMS.has(item_id):
		push_error("inventory.add_item: unknown item id '%s'" % item_id)
		return false
	items[item_id] = count_of(item_id) + count
	changed.emit()
	return true

func remove_item(item_id: String, count: int = 1) -> bool:
	if count <= 0:
		return false
	var have: int = count_of(item_id)
	if have < count:
		return false
	var left: int = have - count
	if left == 0:
		items.erase(item_id)
	else:
		items[item_id] = left
	changed.emit()
	return true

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
	## Equips one from the pack; previous item returns to the pack.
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
		add_item(current, 1)
	equipment[slot] = item_id
	changed.emit()
	return {"ok": true, "reason": ""}

func unequip(slot: String) -> bool:
	if not equipment.has(slot):
		return false
	var current: String = equipment[slot]
	if current == "":
		return false
	equipment[slot] = ""
	add_item(current, 1)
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
	## Does NOT check gold/materials (caller does); returns the change.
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
# Serialization
# ---------------------------------------------------------------------------
func to_dict() -> Dictionary:
	return {"items": items.duplicate(), "equipment": equipment.duplicate(), "gold": gold, "class_id": class_id}

func from_dict(d: Dictionary) -> bool:
	## Returns false when the dictionary is structurally invalid (fail loudly).
	if not (d.get("items") is Dictionary) or not (d.get("equipment") is Dictionary):
		push_error("inventory.from_dict: malformed save block")
		return false
	var new_items: Dictionary = {}
	for item_id in d["items"]:
		if not Data.ITEMS.has(item_id):
			push_error("inventory.from_dict: unknown item '%s' dropped" % item_id)
			continue
		var c: int = int(d["items"][item_id])
		if c > 0:
			new_items[item_id] = c
	items = new_items
	for slot in Data.EQUIP_SLOTS:
		var eq: String = str(d["equipment"].get(slot, ""))
		equipment[slot] = eq if (eq != "" and Data.ITEMS.has(eq)) else ""
	gold = maxi(int(d.get("gold", 0)), 0)
	changed.emit()
	return true
