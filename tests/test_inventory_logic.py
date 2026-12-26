"""Mirror of scripts/game/inventory_model.gd (v2 slot-based bag).
10 slots, stacks of max 5; crystals stack per (monster, rank); quest items
live in a pouch. Run: python3 tests/test_inventory_logic.py
"""
import unittest

EQUIP_SLOTS = ["weapon", "offhand", "helmet", "armor", "gloves", "boots", "ring", "amulet"]
BAG_SLOTS = 10
STACK_MAX_DEFAULT = 5
CRYSTAL_STACK_MAX = 5

ITEMS = {
    "wpn_sword_1": {"name": "Iron Shortsword", "kind": "weapon", "slot": "weapon", "classes": ["swordsman"], "tier": 1, "weight": 3.0, "value": 40, "stats": {"str": 2}, "derived": {"melee": 6.0}},
    "wpn_sword_2": {"name": "Knight's Blade", "kind": "weapon", "slot": "weapon", "classes": ["swordsman"], "tier": 2, "weight": 3.5, "value": 160, "stats": {"str": 5}, "derived": {"melee": 12.0}},
    "wpn_bow_1": {"name": "Ash Shortbow", "kind": "weapon", "slot": "weapon", "classes": ["archer"], "tier": 1, "weight": 2.0, "value": 40, "stats": {"agi": 2}, "derived": {"melee": 5.0}},
    "arm_medium_1": {"name": "Reinforced Gambeson", "kind": "armor", "slot": "armor", "classes": [], "tier": 1, "weight": 3.5, "value": 40, "stats": {"vit": 1}, "derived": {"def": 4.5}},
    "ring_1": {"name": "Copper Ring of Luck", "kind": "ring", "slot": "ring", "classes": [], "tier": 1, "weight": 0.1, "value": 80, "stats": {"luk": 3}, "derived": {"crit": 0.02}},
    "potion_health_s": {"name": "Small Health Potion", "kind": "consumable", "slot": "", "classes": [], "tier": 1, "weight": 0.3, "value": 12, "stats": {}, "derived": {}, "heal": {"hp": 60.0}},
    "mat_iron_ore": {"name": "Iron Ore", "kind": "material", "slot": "", "classes": [], "tier": 1, "weight": 1.0, "value": 8, "stats": {}, "derived": {}},
    "mat_relic": {"name": "Relic of the Isle", "kind": "quest", "slot": "", "classes": [], "tier": 1, "weight": 1.0, "value": 0, "stats": {}, "derived": {}},
    "crystal_wolf_r1": {"name": "Wolf Magic Crystal", "kind": "crystal", "slot": "", "classes": [], "tier": 1, "weight": 0.2, "value": 12, "stats": {}, "derived": {}, "enemy": "wolf"},
    "crystal_bandit_r1": {"name": "Bandit Magic Crystal", "kind": "crystal", "slot": "", "classes": [], "tier": 1, "weight": 0.2, "value": 18, "stats": {}, "derived": {}, "enemy": "bandit"},
    "crystal_skeleton_r2": {"name": "Bone Magic Crystal", "kind": "crystal", "slot": "", "classes": [], "tier": 2, "weight": 0.2, "value": 35, "stats": {}, "derived": {}, "enemy": "skeleton"},
}

STARTER_KIT = {
    "swordsman": {"weapon": "wpn_sword_1", "offhand": "", "armor": "arm_medium_1"},
    "archer": {"weapon": "wpn_bow_1", "offhand": "", "armor": "arm_medium_1"},
}


def max_stack_for(item_id):
    d = ITEMS.get(item_id, {})
    return CRYSTAL_STACK_MAX if d.get("kind") == "crystal" else STACK_MAX_DEFAULT


class Inventory:
    def __init__(self, class_id=""):
        self.class_id = class_id
        self.slots = [None] * BAG_SLOTS   # None or {"id": str, "count": int}
        self.quest_items = {}
        self.items = {}                  # derived view
        self.equipment = {slot: "" for slot in EQUIP_SLOTS}
        self.gold = 0
        self._rebuild()

    def _rebuild(self):
        self.items = {}
        for entry in self.slots:
            if entry is not None:
                self.items[entry["id"]] = self.items.get(entry["id"], 0) + entry["count"]
        for qid, c in self.quest_items.items():
            self.items[qid] = self.items.get(qid, 0) + c

    def used_slots(self):
        return sum(1 for e in self.slots if e is not None)

    def count_of(self, item_id):
        return self.items.get(item_id, 0)

    def has_item(self, item_id, count=1):
        return self.count_of(item_id) >= count

    def add_item(self, item_id, count=1):
        if count <= 0 or item_id not in ITEMS:
            return False
        if ITEMS[item_id]["kind"] == "quest":
            self.quest_items[item_id] = self.quest_items.get(item_id, 0) + count
            self._rebuild()
            return True
        stack_max = max_stack_for(item_id)
        room = 0
        for entry in self.slots:
            if entry is None:
                room += stack_max
            elif entry["id"] == item_id:
                room += stack_max - entry["count"]
        if room < count:
            return False
        left = count
        for entry in self.slots:
            if left <= 0:
                break
            if entry is not None and entry["id"] == item_id and entry["count"] < stack_max:
                add_now = min(stack_max - entry["count"], left)
                entry["count"] += add_now
                left -= add_now
        for i in range(BAG_SLOTS):
            if left <= 0:
                break
            if self.slots[i] is None:
                put = min(stack_max, left)
                self.slots[i] = {"id": item_id, "count": put}
                left -= put
        self._rebuild()
        return True

    def remove_item(self, item_id, count=1):
        if count <= 0 or self.count_of(item_id) < count:
            return False
        if ITEMS[item_id]["kind"] == "quest":
            left_q = self.count_of(item_id) - count
            if left_q == 0:
                del self.quest_items[item_id]
            else:
                self.quest_items[item_id] = left_q
            self._rebuild()
            return True
        left = count
        i = BAG_SLOTS - 1
        while i >= 0 and left > 0:
            entry = self.slots[i]
            if entry is not None and entry["id"] == item_id:
                take = min(entry["count"], left)
                entry["count"] -= take
                left -= take
                if entry["count"] <= 0:
                    self.slots[i] = None
            i -= 1
        self._rebuild()
        return True

    def slot_at(self, index):
        if index < 0 or index >= BAG_SLOTS or self.slots[index] is None:
            return {}
        return dict(self.slots[index])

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
            if not self.add_item(current, 1):
                self.add_item(item_id, 1)
                return {"ok": False, "reason": "inventory full"}
        self.equipment[slot] = item_id
        return {"ok": True, "reason": ""}

    def unequip(self, slot):
        if slot not in self.equipment or self.equipment[slot] == "":
            return False
        cur = self.equipment[slot]
        if not self.add_item(cur, 1):
            return False
        self.equipment[slot] = ""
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
        return {"slots": [dict(e) if e is not None else None for e in self.slots],
                "quest_items": dict(self.quest_items),
                "equipment": dict(self.equipment), "gold": self.gold, "class_id": self.class_id}

    def from_dict(self, d):
        if not isinstance(d.get("equipment"), dict):
            return False
        self.slots = [None] * BAG_SLOTS
        self.quest_items = {}
        for slot in EQUIP_SLOTS:
            eq = str(d["equipment"].get(slot, ""))
            self.equipment[slot] = eq if (eq != "" and eq in ITEMS) else ""
        self.gold = max(int(d.get("gold", 0)), 0)
        if isinstance(d.get("slots"), list):
            for i, entry in enumerate(d["slots"][:BAG_SLOTS]):
                if isinstance(entry, dict):
                    iid = str(entry.get("id", ""))
                    c = int(entry.get("count", 0))
                    if iid in ITEMS and c > 0:
                        self.slots[i] = {"id": iid, "count": min(c, max_stack_for(iid))}
            if isinstance(d.get("quest_items"), dict):
                for qid, c in d["quest_items"].items():
                    if qid in ITEMS and int(c) > 0:
                        self.quest_items[qid] = int(c)
            self._rebuild()
            return True
        if isinstance(d.get("items"), dict):   # v1 migration
            for iid, c in d["items"].items():
                if iid in ITEMS and int(c) > 0:
                    self.add_item(iid, int(c))
            return True
        return False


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
        self.assertTrue(inv.spend_gold(30))
        self.assertFalse(inv.spend_gold(25))
        self.assertEqual(inv.gold, 20)
        inv.add_gold(-100)
        self.assertEqual(inv.gold, 0)

    def test_equip_class_restriction(self):
        inv = Inventory("swordsman")
        inv.add_item("wpn_bow_1", 1)
        self.assertFalse(inv.equip("wpn_bow_1")["ok"])
        inv.add_item("wpn_sword_1", 1)
        self.assertTrue(inv.equip("wpn_sword_1")["ok"])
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
        self.assertAlmostEqual(bonus["derived"]["melee"], 6.0)
        self.assertAlmostEqual(bonus["derived"]["crit"], 0.02)

    def test_consumable_use(self):
        inv = Inventory("swordsman")
        inv.add_item("potion_health_s", 2)
        res = inv.use_consumable("potion_health_s")
        self.assertTrue(res["ok"])
        self.assertAlmostEqual(res["heal"]["hp"], 60.0)
        self.assertEqual(inv.count_of("potion_health_s"), 1)
        self.assertFalse(inv.use_consumable("wpn_sword_1")["ok"])

    def test_weight(self):
        inv = Inventory("swordsman")
        inv.add_item("mat_iron_ore", 4)
        inv.add_item("wpn_sword_1", 1)
        inv.equip("wpn_sword_1")
        self.assertAlmostEqual(inv.total_weight(), 4 * 1.0 + 3.0)

    def test_serialization_roundtrip_slots(self):
        inv = Inventory("swordsman")
        inv.add_item("crystal_wolf_r1", 7)   # -> 5 + 2 in two slots
        inv.add_item("wpn_sword_1", 1)
        inv.equip("wpn_sword_1")
        inv.add_gold(77)
        d = inv.to_dict()
        inv2 = Inventory("swordsman")
        self.assertTrue(inv2.from_dict(d))
        self.assertEqual(inv2.slots, inv.slots)
        self.assertEqual(inv2.items, inv.items)
        self.assertEqual(inv2.gold, 77)

    def test_v1_save_migration(self):
        inv = Inventory("swordsman")
        v1 = {"items": {"potion_health_s": 3, "crystal_wolf_r1": 7, "mat_relic": 1},
              "equipment": {"weapon": "wpn_sword_1"}, "gold": 5}
        self.assertTrue(inv.from_dict(v1))
        self.assertEqual(inv.count_of("potion_health_s"), 3)
        self.assertEqual(inv.count_of("crystal_wolf_r1"), 7)
        self.assertEqual(inv.used_slots(), 3)   # potions(1) + crystals(2 slots)
        self.assertIn("mat_relic", inv.quest_items)  # quest -> pouch
        self.assertEqual(inv.equipment["weapon"], "wpn_sword_1")

    def test_from_dict_drops_unknown(self):
        inv = Inventory("swordsman")
        bad = {"items": {"no_item": 3, "potion_health_s": 1}, "equipment": {"weapon": "no_item2"}, "gold": 5}
        self.assertTrue(inv.from_dict(bad))
        self.assertNotIn("no_item", inv.items)
        self.assertEqual(inv.equipment["weapon"], "")
        self.assertFalse(inv.from_dict({"items": "nope"}))


class TestV2SlotRules(unittest.TestCase):
    def test_bag_is_exactly_ten_slots(self):
        inv = Inventory("swordsman")
        self.assertEqual(len(inv.slots), 10)
        # 10 different kinds of item fill 10 slots; the 11th fails
        kinds = ["wpn_sword_1", "wpn_sword_2", "wpn_bow_1", "arm_medium_1", "ring_1",
                 "potion_health_s", "mat_iron_ore", "crystal_wolf_r1", "crystal_bandit_r1",
                 "crystal_skeleton_r2"]
        for k in kinds:
            self.assertTrue(inv.add_item(k, 1), f"{k} should fit")
        self.assertEqual(inv.used_slots(), 10)
        # every slot used by a unique kind; anything new must spill -> full
        # bag refuses new stacks (wolf crystals still top up their own stack)
        self.assertTrue(inv.add_item("crystal_wolf_r1", 1))
        # bag full: nothing more fits into new stacks beyond capacity check
        inv2 = Inventory("swordsman")
        for k in kinds:
            inv2.add_item(k, 5 if ITEMS[k]["kind"] in ("crystal", "material", "consumable") else 1)
        # potions already at 5 -> adding more must spill to a NEW slot, but all 10 are used -> fail
        self.assertEqual(inv2.used_slots(), 10)
        self.assertFalse(inv2.add_item("potion_health_s", 1))

    def test_same_monster_same_rank_share_a_stack(self):
        inv = Inventory("swordsman")
        inv.add_item("crystal_wolf_r1", 3)
        inv.add_item("crystal_wolf_r1", 2)
        self.assertEqual(inv.used_slots(), 1, "same crystal merges into one stack")
        self.assertEqual(inv.slot_at(0), {"id": "crystal_wolf_r1", "count": 5})

    def test_more_than_five_spills_to_a_new_slot(self):
        inv = Inventory("swordsman")
        inv.add_item("crystal_wolf_r1", 7)
        self.assertEqual(inv.count_of("crystal_wolf_r1"), 7)
        stacks = [inv.slot_at(i) for i in range(10) if inv.slot_at(i)]
        self.assertEqual(sorted(s["count"] for s in stacks), [2, 5])

    def test_different_monster_is_a_different_slot(self):
        inv = Inventory("swordsman")
        inv.add_item("crystal_wolf_r1", 1)
        inv.add_item("crystal_bandit_r1", 1)
        inv.add_item("crystal_skeleton_r2", 1)
        self.assertEqual(inv.used_slots(), 3)

    def test_quest_items_use_the_pouch_not_slots(self):
        inv = Inventory("swordsman")
        for _ in range(20):
            self.assertTrue(inv.add_item("mat_relic", 1))
        self.assertEqual(inv.used_slots(), 0)
        self.assertEqual(inv.count_of("mat_relic"), 20)
        self.assertTrue(inv.remove_item("mat_relic", 5))
        self.assertEqual(inv.count_of("mat_relic"), 15)


if __name__ == "__main__":
    unittest.main(verbosity=2)
