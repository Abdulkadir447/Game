"""Integrity tests that parse scripts/game/data.gd itself (no duplicated tables).
Run: python3 tests/test_game_data.py
"""
import re
import unittest
from pathlib import Path

DATA_GD = Path(__file__).resolve().parent.parent / "scripts" / "game" / "data.gd"
TEXT = DATA_GD.read_text()


def extract_ids(section_start, section_end_pattern=r"\nconst [A-Z_]+"):
    """Extract quoted keys of a top-level const dictionary block."""
    start = TEXT.index(section_start)
    rest = TEXT[start + len(section_start):]
    m = re.search(section_end_pattern, rest)
    block = rest[:m.start()] if m else rest
    return re.findall(r'^\t"([a-z_0-9]+)":\s*\{', block, re.M)


class TestGameData(unittest.TestCase):
    def test_six_classes_present(self):
        for cid in ["swordsman", "archer", "assassin", "mage", "tank", "healer"]:
            self.assertIn(f'"{cid}": {{', TEXT, f"class {cid} missing")

    def test_class_ids_array_matches_classes(self):
        m = re.search(r'const CLASS_IDS: Array = \[(.*?)\]', TEXT)
        self.assertIsNotNone(m)
        ids = re.findall(r'"([a-z]+)"', m.group(1))
        self.assertEqual(sorted(ids), sorted(["swordsman", "archer", "assassin", "mage", "tank", "healer"]))

    def test_every_class_has_three_defined_abilities(self):
        ability_ids = set(extract_ids("const ABILITIES: Dictionary = {"))
        for cid in ["swordsman", "archer", "assassin", "mage", "tank", "healer"]:
            m = re.search(r'"' + cid + r'": \{.*?"abilities": \[(.*?)\]', TEXT, re.S)
            self.assertIsNotNone(m, f"abilities list missing for {cid}")
            abilities = re.findall(r'"([a-z_]+)"', m.group(1))
            self.assertEqual(len(abilities), 3, f"{cid} must have exactly 3 active skills")
            for ab in abilities:
                if ab == "affinity":
                    # v2: the mage 3rd slot resolves at runtime from the rolled
                    # affinity (fire/water/earth/wind) instead of a fixed id
                    self.assertEqual(cid, "mage", "only the mage has an affinity slot")
                    continue
                self.assertIn(ab, ability_ids, f"ability {ab} of {cid} not defined in ABILITIES")

    def test_starter_kit_items_exist(self):
        item_ids = set(extract_ids("const ITEMS: Dictionary = {"))
        m = re.search(r'const STARTER_KIT: Dictionary = \{(.*?)\n\}', TEXT, re.S)
        self.assertIsNotNone(m)
        for item_id in re.findall(r'"((?:wpn|off|arm)_[a-z0-9_]+)"', m.group(1)):
            self.assertIn(item_id, item_ids, f"starter item {item_id} not defined")

    def test_quest_cross_references(self):
        quest_block_start = TEXT.index("const QUESTS: Dictionary = {")
        rest = TEXT[quest_block_start:]
        m = re.search(r'\nconst KILL_TITLES', rest)
        block = rest[:m.start()]
        quest_ids = set(re.findall(r'^\t"([a-z_0-9]+)":\s*\{', block, re.M))
        npc_ids = set(extract_ids("const NPCS: Dictionary = {"))
        enemy_ids = set(extract_ids("const ENEMIES: Dictionary = {"))
        item_ids = set(extract_ids("const ITEMS: Dictionary = {"))
        landmark_ids = set(re.findall(r'"([a-z_]+)": \{"name"', TEXT[TEXT.index("const LANDMARKS"):TEXT.index("const LANDMARK_IDS")]))
        # givers and turn-ins must be real NPCs
        for giver in re.findall(r'"giver": "([a-z_]+)"', block):
            self.assertIn(giver, npc_ids, f"quest giver {giver} is not an NPC")
        for turnin in re.findall(r'"turnin": "([a-z_]+)"', block):
            self.assertIn(turnin, npc_ids, f"quest turnin {turnin} is not an NPC")
        # prereqs must be real quests
        for prereq in re.findall(r'"prereq": "([a-z_0-9]+)"', block):
            self.assertIn(prereq, quest_ids, f"prereq {prereq} is not a quest")
        # objective targets
        for typ, target in re.findall(r'\{"type": "([a-z_]+)", "target": "([a-z_0-9]+)"', block):
            if typ == "kill":
                self.assertIn(target, enemy_ids, f"kill target {target} is not an enemy")
            elif typ in ("gather", "collect"):
                self.assertIn(target, item_ids, f"{typ} target {target} is not an item")
            elif typ == "discover":
                self.assertIn(target, landmark_ids, f"discover target {target} is not a landmark")
            elif typ == "talk":
                self.assertIn(target, npc_ids, f"talk target {target} is not an NPC")
        # reward items
        for rid in re.findall(r'\{"id": "([a-z_0-9]+)", "count": \d+\}\]', block):
            self.assertIn(rid, item_ids, f"reward item {rid} not defined")

    def test_npc_quests_exist(self):
        quest_ids = set(extract_ids("const QUESTS: Dictionary = {"))
        npc_start = TEXT.index("const NPCS: Dictionary = {")
        rest = TEXT[npc_start:]
        m = re.search(r'\n# -', rest)
        block = rest[:m.start()] if m else rest
        for qlist in re.findall(r'"quests": \[(.*?)\]', block):
            for qid in re.findall(r'"([a-z_0-9]+)"', qlist):
                self.assertIn(qid, quest_ids, f"npc references unknown quest {qid}")

    def test_enemy_loot_items_exist(self):
        item_ids = set(extract_ids("const ITEMS: Dictionary = {"))
        enemy_start = TEXT.index("const ENEMIES: Dictionary = {")
        rest = TEXT[enemy_start:]
        m = re.search(r'\n# -', rest)
        block = rest[:m.start()] if m else rest
        for lid in re.findall(r'\{"id": "([a-z_0-9]+)", "chance"', block):
            self.assertIn(lid, item_ids, f"enemy loot item {lid} not defined")

    def test_shop_stock_items_exist(self):
        item_ids = set(extract_ids("const ITEMS: Dictionary = {"))
        npc_start = TEXT.index("const NPCS: Dictionary = {")
        block = TEXT[npc_start:TEXT.index("const QUESTS:")]
        for slist in re.findall(r'"stock": \[(.*?)\]', block):
            for iid in re.findall(r'"([a-z_0-9]+)"', slist):
                self.assertIn(iid, item_ids, f"shop stock item {iid} not defined")

    def test_seven_attributes_on_radar(self):
        m = re.search(r'const ATTRS: Array = \[(.*?)\]', TEXT)
        attrs = re.findall(r'"([a-z]+)"', m.group(1))
        self.assertEqual(len(attrs), 7)
        self.assertEqual(attrs, ["str", "vit", "end", "mag", "int", "luk", "agi"])

    def test_landmark_ids_match_landmarks(self):
        lm_block = TEXT[TEXT.index("const LANDMARKS"):TEXT.index("const LANDMARK_IDS")]
        defined = set(re.findall(r'"([a-z_]+)": \{"name"', lm_block))
        m = re.search(r'const LANDMARK_IDS: Array = \[(.*?)\]', TEXT)
        listed = set(re.findall(r'"([a-z_]+)"', m.group(1)))
        self.assertEqual(defined, listed)

    def test_quest_chain_is_connected(self):
        # v2 main quests: village -> wolves -> crystals -> deepwood -> relic
        # -> steel -> warden
        expected_chain = ["q_wake", "q_wolves", "q_crystals", "q_deepwood", "q_relic", "q_steel", "q_warden"]
        quest_start = TEXT.index("const QUESTS: Dictionary = {")
        block = TEXT[quest_start:TEXT.index("const KILL_TITLES")]
        for i in range(1, len(expected_chain)):
            m = re.search(r'"' + expected_chain[i] + r'": \{.*?"prereq": "([a-z_0-9]*)"', block, re.S)
            self.assertIsNotNone(m)
            self.assertEqual(m.group(1), expected_chain[i - 1],
                             f"{expected_chain[i]} prereq should be {expected_chain[i-1]}")

    def test_world_size_supports_15km2_claim(self):
        # land radius ~2185 m => pi*r^2 ~= 15.0 km2 before noise/bay adjustments
        m = re.search(r'const ISLAND_RADIUS: float = ([0-9.]+)', TEXT)
        self.assertIsNotNone(m)
        r = float(m.group(1))
        area = 3.141592653589793 * r * r / 1_000_000.0
        self.assertGreater(area, 13.5)
        self.assertLess(area, 16.5)
        m2 = re.search(r'const WORLD_HALF: float = ([0-9.]+)', TEXT)
        half = float(m2.group(1))
        self.assertGreaterEqual(half, r + 250.0, "world sheet must fit island plus sea ring")

    def test_no_class_name_in_game_scripts(self):
        # Robustness rule: game scripts must not rely on the global class cache.
        game_dir = DATA_GD.parent
        for gd in game_dir.glob("*.gd"):
            content = gd.read_text()
            self.assertIsNone(re.search(r"(?m)^\\s*class_name\\s+\\w", content),
                              f"{gd.name} must not declare class_name")


    # ---------------- v2 rules (Aether Isle v2 redesign) ----------------
    def test_v2_every_class_has_a_passive(self):
        for cid in ["swordsman", "archer", "assassin", "mage", "tank", "healer"]:
            m = re.search(r'"' + cid + r'": \{.*?"passive": \{"id": "[a-z_]+", "name": "([^"]+)"', TEXT, re.S)
            self.assertIsNotNone(m, f"{cid} passive missing")

    def test_v2_affinities_defined(self):
        m = re.search(r'const AFFINITY_IDS: Array = \[(.*?)\]', TEXT)
        self.assertIsNotNone(m)
        ids = re.findall(r'"([a-z]+)"', m.group(1))
        self.assertEqual(sorted(ids), ["earth", "fire", "water", "wind"])
        ability_ids = set(extract_ids("const ABILITIES: Dictionary = {"))
        block_start = TEXT.index("const AFFINITIES: Dictionary = {")
        block = TEXT[block_start:TEXT.index("const BAG_SLOTS")]
        for skill in re.findall(r'"skill": "([a-z_]+)"', block):
            self.assertIn(skill, ability_ids, f"affinity skill {skill} not in ABILITIES")

    def test_v2_tank_parry_rule(self):
        # parry success keeps it ready; whiff goes on an 8s cooldown
        m = re.search(r'"shield_parry": \{[^}]*"cooldown": ([0-9.]+)', TEXT)
        self.assertIsNotNone(m)
        self.assertEqual(float(m.group(1)), 8.0)
        self.assertIn('"kind": "parry_stance"', TEXT)

    def test_v2_bag_rules_constants(self):
        self.assertRegex(TEXT, r'const BAG_SLOTS: int = 10\b')
        self.assertRegex(TEXT, r'const CRYSTAL_STACK_MAX: int = 5\b')

    def test_v2_enemies_have_rank_and_crystal(self):
        enemy_start = TEXT.index("const ENEMIES: Dictionary = {")
        rest = TEXT[enemy_start:]
        m = re.search(r'\n# -', rest)
        block = rest[:m.start()] if m else rest
        item_ids = set(extract_ids("const ITEMS: Dictionary = {"))
        entries = re.findall(r'"[a-z_]+": \{"name"[^\n]*\n?[^\n]*?"crystal"', block)
        self.assertGreaterEqual(block.count('"rank"'), 6, "every enemy needs a rank")
        for cid in re.findall(r'"crystal": \{"id": "([a-z_0-9]+)"', block):
            self.assertIn(cid, item_ids, f"crystal drop {cid} is not a defined item")

    def test_v2_village_npcs_multiple_and_inside_village(self):
        npc_start = TEXT.index("const NPCS: Dictionary = {")
        block = TEXT[npc_start:TEXT.index("const QUESTS:")]
        homes = re.findall(r'"home": Vector2\((-?[0-9.]+), (-?[0-9.]+)\)', block)
        self.assertGreaterEqual(len(homes), 7, "village needs multiple NPCs")
        for hx, hz in homes:
            x, z = float(hx), float(hz)
            self.assertLess(abs(x - 0.0), 45.0, f"NPC home x={x} outside the small village")
            self.assertLess(abs(z - 1560.0), 45.0, f"NPC home z={z} outside the small village")

    def test_v2_crystal_items_keyed_by_monster_and_rank(self):
        item_ids = set(extract_ids("const ITEMS: Dictionary = {"))
        crystal_ids = [i for i in item_ids if i.startswith("crystal_")]
        self.assertGreaterEqual(len(crystal_ids), 6, "one crystal kind per monster family/rank")

    def test_v2_landmarks_village_plus_forest(self):
        m = re.search(r'const LANDMARK_IDS: Array = \[(.*?)\]', TEXT)
        ids = re.findall(r'"([a-z_]+)"', m.group(1))
        self.assertIn("oakheart", ids, "beginner village landmark missing")
        self.assertLessEqual(len(ids), 4, "v2 island is village + forest POIs only")


if __name__ == "__main__":
    unittest.main(verbosity=2)
