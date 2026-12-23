"""Mirror of scripts/game/inventory_model.gd and quest_model.gd.
Run: python3 tests/test_inventory_logic.py
"""
import unittest

EQUIP_SLOTS = ["weapon", "offhand", "helmet", "armor", "gloves", "boots", "ring", "amulet"]

ITEMS = {
    "wpn_sword_1": {"name": "Iron Shortsword", "kind": "weapon", "slot": "weapon", "classes": ["swordsman"], "tier": 1, "weight": 3.0, "value": 40, "stats": {"str": 2}, "derived": {"melee": 6.0}},
    "wpn_sword_2": {"name": "Knight's Blade", "kind": "weapon", "slot": "weapon", "classes": ["swordsman"], "tier": 2, "weight": 3.5, "value": 160, "stats": {"str": 5}, "derived": {"melee": 12.0}},
    "wpn_sword_3": {"name": "Warden's Edge", "kind": "weapon", "slot": "weapon", "classes": ["swordsman"], "tier": 3, "weight": 4.0, "value": 520, "stats": {"str": 9}, "derived": {"melee": 20.0}},
    "wpn_bow_1": {"name": "Ash Shortbow", "kind": "weapon", "slot": "weapon", "classes": ["archer"], "tier": 1, "weight": 2.0, "value": 40, "stats": {"agi": 2}, "derived": {"melee": 5.0}},
    "arm_medium_1": {"name": "Reinforced Gambeson", "kind": "armor", "slot": "armor", "classes": [], "tier": 1, "weight": 3.5, "value": 40, "stats": {"vit": 1}, "derived": {"def": 4.5}},
    "ring_1": {"name": "Copper Ring of Luck", "kind": "ring", "slot": "ring", "classes": [], "tier": 1, "weight": 0.1, "value": 80, "stats": {"luk": 3}, "derived": {"crit": 0.02}},
    "potion_health_s": {"name": "Small Health Potion", "kind": "consumable", "slot": "", "classes": [], "tier": 1, "weight": 0.3, "value": 12, "stats": {}, "derived": {}, "heal": {"hp": 60.0}},
    "mat_iron_ore": {"name": "Iron Ore", "kind": "material", "slot": "", "classes": [], "tier": 1, "weight": 1.0, "value": 8, "stats": {}, "derived": {}},
    "mat_relic": {"name": "Relic of the Isle", "kind": "quest", "slot": "", "classes": [], "tier": 1, "weight": 1.0, "value": 0, "stats": {}, "derived": {}},
}

STARTER_KIT = {
    "swordsman": {"weapon": "wpn_sword_1", "offhand": "", "armor": "arm_medium_1"},
    "archer": {"weapon": "wpn_bow_1", "offhand": "", "armor": "arm_medium_1"},
}


class Inventory:
    def __init__(self, class_id=""):
        self.class_id = class_id
        self.items = {}
        self.equipment = {slot: "" for slot in EQUIP_SLOTS}
        self.gold = 0

    def count_of(self, item_id):
        return self.items.get(item_id, 0)

    def has_item(self, item_id, count=1):
        return self.count_of(item_id) >= count

    def add_item(self, item_id, count=1):
        if count <= 0 or item_id not in ITEMS:
            return False
        self.items[item_id] = self.count_of(item_id) + count
        return True

    def remove_item(self, item_id, count=1):
        if count <= 0 or self.count_of(item_id) < count:
            return False
        left = self.count_of(item_id) - count
        if left == 0:
            del self.items[item_id]
        else:
            self.items[item_id] = left
        return True

    def add_gold(self, amount):
        self.gold = max(self.gold + amount, 0)

    def spend_gold(self, amount):
        if amount < 0 or self.gold < amount:
            return False
        self.gold -= amount
        return True

    def total_weight(self):
        w = sum(ITEMS[iid]["weight"] * c for iid, c in self.items.items())
        w += sum(ITEMS[iid]["weight"] for iid in self.equipment.values() if iid != "")
        return w

    def can_equip(self, item_id):
        if item_id not in ITEMS:
            return {"ok": False, "reason": "Unknown item."}
        d = ITEMS[item_id]
        slot = d.get("slot", "")
        if slot == "" or slot not in self.equipment:
            return {"ok": False, "reason": "cannot be equipped"}
        if self.count_of(item_id) <= 0:
            return {"ok": False, "reason": "not owned"}
        allowed = d.get("classes", [])
        if allowed and self.class_id not in allowed:
            return {"ok": False, "reason": "wrong class"}
        return {"ok": True, "reason": ""}

    def equip(self, item_id):
        check = self.can_equip(item_id)
        if not check["ok"]:
            return check
        slot = ITEMS[item_id]["slot"]
        current = self.equipment[slot]
        if current == item_id:
            return {"ok": True, "reason": ""}
        self.remove_item(item_id, 1)
        if current != "":
            self.add_item(current, 1)
        self.equipment[slot] = item_id
        return {"ok": True, "reason": ""}

    def unequip(self, slot):
        if slot not in self.equipment or self.equipment[slot] == "":
            return False
        cur = self.equipment[slot]
        self.equipment[slot] = ""
        self.add_item(cur, 1)
        return True

    def equip_bonus(self):
        attrs, derived = {}, {}
        for iid in self.equipment.values():
            if iid == "":
                continue
            for k, v in ITEMS[iid].get("stats", {}).items():
                attrs[k] = attrs.get(k, 0.0) + v
            for k, v in ITEMS[iid].get("derived", {}).items():
                derived[k] = derived.get(k, 0.0) + v
        return {"attrs": attrs, "derived": derived}

    def weapon_tier(self):
        w = self.equipment["weapon"]
        return ITEMS[w]["tier"] if w != "" else 0

    def use_consumable(self, item_id):
        if item_id not in ITEMS or ITEMS[item_id]["kind"] != "consumable":
            return {"ok": False}
        if self.count_of(item_id) <= 0:
            return {"ok": False}
        self.remove_item(item_id, 1)
        return {"ok": True, "heal": ITEMS[item_id].get("heal", {})}

    def to_dict(self):
        return {"items": dict(self.items), "equipment": dict(self.equipment), "gold": self.gold, "class_id": self.class_id}

    def from_dict(self, d):
        if not isinstance(d.get("items"), dict) or not isinstance(d.get("equipment"), dict):
            return False
        self.items = {k: int(v) for k, v in d["items"].items() if k in ITEMS and int(v) > 0}
        for slot in EQUIP_SLOTS:
            eq = str(d["equipment"].get(slot, ""))
            self.equipment[slot] = eq if (eq != "" and eq in ITEMS) else ""
        self.gold = max(int(d.get("gold", 0)), 0)
        return True


class TestInventory(unittest.TestCase):
    def test_add_remove_stack(self):
        inv = Inventory("swordsman")
        self.assertTrue(inv.add_item("potion_health_s", 3))
        self.assertEqual(inv.count_of("potion_health_s"), 3)
        self.assertTrue(inv.remove_item("potion_health_s", 2))
        self.assertEqual(inv.count_of("potion_health_s"), 1)
        self.assertFalse(inv.remove_item("potion_health_s", 5))
        self.assertTrue(inv.remove_item("potion_health_s", 1))
        self.assertNotIn("potion_health_s", inv.items)

    def test_unknown_item_rejected(self):
        inv = Inventory("swordsman")
        self.assertFalse(inv.add_item("no_such_item", 1))
        self.assertFalse(inv.add_item("potion_health_s", 0))

    def test_gold(self):
        inv = Inventory("swordsman")
        inv.add_gold(50)
        self.assertEqual(inv.gold, 50)
        self.assertTrue(inv.spend_gold(30))
        self.assertEqual(inv.gold, 20)
        self.assertFalse(inv.spend_gold(25))
        self.assertEqual(inv.gold, 20)
        inv.add_gold(-100)
        self.assertEqual(inv.gold, 0)

    def test_equip_class_restriction(self):
        inv = Inventory("swordsman")
        inv.add_item("wpn_bow_1", 1)
        res = inv.equip("wpn_bow_1")
        self.assertFalse(res["ok"])
        inv.add_item("wpn_sword_1", 1)
        res = inv.equip("wpn_sword_1")
        self.assertTrue(res["ok"])
        self.assertEqual(inv.equipment["weapon"], "wpn_sword_1")

    def test_equip_swaps_and_returns_old(self):
        inv = Inventory("swordsman")
        inv.add_item("wpn_sword_1", 1)
        inv.add_item("wpn_sword_2", 1)
        inv.equip("wpn_sword_1")
        inv.equip("wpn_sword_2")
        self.assertEqual(inv.equipment["weapon"], "wpn_sword_2")
        self.assertEqual(inv.count_of("wpn_sword_1"), 1)
        self.assertEqual(inv.count_of("wpn_sword_2"), 0)

    def test_unequip(self):
        inv = Inventory("swordsman")
        inv.add_item("ring_1", 1)
        inv.equip("ring_1")
        self.assertTrue(inv.unequip("ring"))
        self.assertEqual(inv.count_of("ring_1"), 1)
        self.assertFalse(inv.unequip("ring"))

    def test_equip_bonus_merges(self):
        inv = Inventory("swordsman")
        inv.add_item("wpn_sword_1", 1)
        inv.add_item("ring_1", 1)
        inv.add_item("arm_medium_1", 1)
        inv.equip("wpn_sword_1")
        inv.equip("ring_1")
        inv.equip("arm_medium_1")
        bonus = inv.equip_bonus()
        self.assertAlmostEqual(bonus["attrs"]["str"], 2.0)
        self.assertAlmostEqual(bonus["attrs"]["luk"], 3.0)
        self.assertAlmostEqual(bonus["attrs"]["vit"], 1.0)
        self.assertAlmostEqual(bonus["derived"]["melee"], 6.0)
        self.assertAlmostEqual(bonus["derived"]["def"], 4.5)
        self.assertAlmostEqual(bonus["derived"]["crit"], 0.02)

    def test_weapon_tier_and_upgrade(self):
        inv = Inventory("swordsman")
        inv.add_item("wpn_sword_1", 1)
        inv.equip("wpn_sword_1")
        self.assertEqual(inv.weapon_tier(), 1)
        inv.equipment["weapon"] = "wpn_sword_2"
        self.assertEqual(inv.weapon_tier(), 2)

    def test_consumable_use(self):
        inv = Inventory("swordsman")
        inv.add_item("potion_health_s", 2)
        res = inv.use_consumable("potion_health_s")
        self.assertTrue(res["ok"])
        self.assertAlmostEqual(res["heal"]["hp"], 60.0)
        self.assertEqual(inv.count_of("potion_health_s"), 1)
        res2 = inv.use_consumable("wpn_sword_1")
        self.assertFalse(res2["ok"])

    def test_weight(self):
        inv = Inventory("swordsman")
        inv.add_item("mat_iron_ore", 10)
        inv.add_item("wpn_sword_1", 1)
        inv.equip("wpn_sword_1")
        self.assertAlmostEqual(inv.total_weight(), 10 * 1.0 + 3.0)

    def test_serialization_roundtrip(self):
        inv = Inventory("swordsman")
        inv.add_item("potion_health_s", 2)
        inv.add_item("wpn_sword_1", 1)
        inv.equip("wpn_sword_1")
        inv.add_gold(77)
        d = inv.to_dict()
        inv2 = Inventory("swordsman")
        self.assertTrue(inv2.from_dict(d))
        self.assertEqual(inv2.items, inv.items)
        self.assertEqual(inv2.equipment, inv.equipment)
        self.assertEqual(inv2.gold, 77)

    def test_from_dict_drops_unknown(self):
        inv = Inventory("swordsman")
        bad = {"items": {"no_item": 3, "potion_health_s": 1}, "equipment": {"weapon": "no_item2"}, "gold": 5}
        self.assertTrue(inv.from_dict(bad))
        self.assertNotIn("no_item", inv.items)
        self.assertEqual(inv.equipment["weapon"], "")
        self.assertFalse(inv.from_dict({"items": "nope"}))


if __name__ == "__main__":
    unittest.main(verbosity=2)
