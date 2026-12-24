"""Mirror of scripts/game/save_load.gd schema validation. Run: python3 tests/test_save_schema.py"""
import unittest

SAVE_VERSION = 2
MIN_SUPPORTED_VERSION = 1   # v1 saves migrate (inventory items -> slots, mage gets an affinity)
CLASS_IDS = {"swordsman", "archer", "assassin", "mage", "tank", "healer"}
LEVEL_CAP = 30


def validate_save_dict(d):
    if not isinstance(d, dict) or not d:
        return {"ok": False, "reason": "Save file is empty or unreadable."}
    version = int(d.get("version", -1))
    if version < MIN_SUPPORTED_VERSION or version > SAVE_VERSION:
        return {"ok": False, "reason": "version"}
    if d.get("game", "") != "aether_isle":
        return {"ok": False, "reason": "wrong game"}
    for key in ("player", "inventory", "quests", "world"):
        if not isinstance(d.get(key), dict):
            return {"ok": False, "reason": f"missing {key}"}
    player = d["player"]
    if str(player.get("class_id", "")) not in CLASS_IDS:
        return {"ok": False, "reason": "unknown class"}
    level = int(player.get("level", 0))
    if level < 1 or level > LEVEL_CAP:
        return {"ok": False, "reason": "bad level"}
    return {"ok": True, "reason": ""}


def valid_save():
    return {
        "version": 1,
        "game": "aether_isle",
        "player": {"name": "Giyoung", "age": 25, "class_id": "mage", "level": 3, "xp": 10,
                   "allocated": {"str": 1}, "ability_ranks": {"fireball": 1}, "title": "", "titles": [],
                   "pos": [1.0, 2.0, 1540.0], "hp": 90.0, "mp": 40.0, "stam": 80.0,
                   "kills": 4, "deaths": 0, "playtime_seconds": 400.0, "rep": 0},
        "inventory": {"items": {"potion_health_s": 2}, "equipment": {"weapon": "wpn_staff_1"}, "gold": 33, "class_id": "mage"},
        "quests": {"active": {"q_wake": {"progress": [1]}}, "completed": [], "tracked": ""},
        "world": {"opened": [], "dead_bosses": [], "gathered": {}, "discovered": ["oakheart"],
                  "waystones": ["ws_village"], "activated_waystones": ["ws_village"]},
        "time_minutes": 420.0,
    }


class TestSaveSchema(unittest.TestCase):
    def test_valid_save_passes(self):
        self.assertTrue(validate_save_dict(valid_save())["ok"])

    def test_empty_fails(self):
        self.assertFalse(validate_save_dict({})["ok"])

    def test_wrong_version_fails(self):
        d = valid_save()
        d["version"] = 99
        self.assertFalse(validate_save_dict(d)["ok"])

    def test_wrong_game_fails(self):
        d = valid_save()
        d["game"] = "other"
        self.assertFalse(validate_save_dict(d)["ok"])

    def test_missing_blocks_fail(self):
        for key in ("player", "inventory", "quests", "world"):
            d = valid_save()
            del d[key]
            self.assertFalse(validate_save_dict(d)["ok"], key)

    def test_bad_class_fails(self):
        d = valid_save()
        d["player"]["class_id"] = "necromancer"
        self.assertFalse(validate_save_dict(d)["ok"])

    def test_bad_level_fails(self):
        for bad in (0, -3, 31, 999):
            d = valid_save()
            d["player"]["level"] = bad
            self.assertFalse(validate_save_dict(d)["ok"], bad)

    def test_json_roundtrip_preserves_validity(self):
        import json
        d = valid_save()
        d2 = json.loads(json.dumps(d))
        self.assertTrue(validate_save_dict(d2)["ok"])

    def test_save_is_small(self):
        import json
        size = len(json.dumps(valid_save()))
        self.assertLess(size, 16 * 1024, "save should stay tiny (16 KiB reference budget)")




def valid_save_v2():
    return {
        "version": 2,
        "game": "aether_isle",
        "player": {"name": "Giyoung", "age": 25, "class_id": "mage", "affinity": "wind", "level": 3, "xp": 10,
                   "allocated": {"str": 1}, "ability_ranks": {"magic_bullet": 1}, "title": "", "titles": [],
                   "pos": [1.0, 2.0, 1546.0], "hp": 90.0, "mp": 40.0, "stam": 80.0, "unarmed": True,
                   "kills": 4, "deaths": 0, "playtime_seconds": 400.0, "rep": 0},
        "inventory": {"slots": [{"id": "crystal_wolf_r1", "count": 5}, {"id": "crystal_wolf_r1", "count": 2}] + [None] * 8,
                      "quest_items": {"mat_relic": 1},
                      "equipment": {"weapon": "wpn_staff_1"}, "gold": 33, "class_id": "mage"},
        "quests": {"active": {"q_crystals": {"progress": [2]}}, "completed": ["q_wake", "q_wolves"], "tracked": "q_crystals"},
        "world": {"opened": [], "dead_bosses": [], "gathered": {}, "discovered": ["oakheart"],
                  "activated_waystones": ["ws_village"]},
        "time_minutes": 420.0,
    }


class TestV2SaveSchema(unittest.TestCase):
    def test_v2_save_passes(self):
        self.assertTrue(validate_save_dict(valid_save_v2())["ok"])

    def test_v1_save_still_accepted_for_migration(self):
        d = valid_save()   # version 1, flat items inventory
        self.assertTrue(validate_save_dict(d)["ok"])

    def test_future_version_rejected(self):
        d = valid_save_v2()
        d["version"] = 3
        self.assertFalse(validate_save_dict(d)["ok"])

    def test_v2_bag_has_ten_slots(self):
        inv = valid_save_v2()["inventory"]
        self.assertEqual(len(inv["slots"]), 10)
        stacks = [s for s in inv["slots"] if s]
        self.assertTrue(all(s["count"] <= 5 for s in stacks))

    def test_v2_mage_carries_affinity_and_unarmed(self):
        player = valid_save_v2()["player"]
        self.assertIn(player["affinity"], ("fire", "water", "earth", "wind"))
        self.assertIsInstance(player["unarmed"], bool)


if __name__ == "__main__":
    unittest.main(verbosity=2)
