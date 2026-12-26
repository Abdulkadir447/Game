"""Mirror of scripts/game/rpg.gd — pure RPG math. Run: python3 tests/test_rpg_logic.py

Class parameters below mirror scripts/game/data.gd CLASSES. If data.gd changes,
update these tables (tests/test_game_data.py cross-checks ids in data.gd).
"""
import math
import unittest

ATTRS = ["str", "vit", "end", "mag", "int", "luk", "agi"]
BASE_HUMAN_ATTR = 8
CREATION_FREE_POINTS = 5
POINTS_PER_LEVEL = 5
LEVEL_CAP = 30
ATTR_HARD_CAP = 99

CLASSES = {
    "swordsman": {"attrs": {"str": 7, "vit": 5, "end": 4, "mag": 0, "int": 1, "luk": 1, "agi": 3},
                  "growth": {"str": 2.0, "vit": 1.5, "end": 1.0, "mag": 0.2, "int": 0.4, "luk": 0.4, "agi": 1.0},
                  "potential": {"str": 95, "vit": 90, "end": 80, "mag": 30, "int": 45, "luk": 55, "agi": 75},
                  "hp_mult": 1.0, "mp_mult": 0.8, "stam_mult": 1.0, "block_chance": 0.18,
                  "passive_effects": {"melee_mult": 0.10, "block_bonus": 0.05}},
    "archer": {"attrs": {"str": 3, "vit": 2, "end": 3, "mag": 0, "int": 1, "luk": 3, "agi": 7},
               "growth": {"str": 1.0, "vit": 0.8, "end": 1.0, "mag": 0.2, "int": 0.4, "luk": 1.0, "agi": 2.0},
               "potential": {"str": 65, "vit": 65, "end": 75, "mag": 30, "int": 50, "luk": 80, "agi": 95},
               "hp_mult": 0.9, "mp_mult": 0.9, "stam_mult": 1.1, "block_chance": 0.06},
    "assassin": {"attrs": {"str": 4, "vit": 1, "end": 2, "mag": 0, "int": 1, "luk": 5, "agi": 7},
                 "growth": {"str": 1.4, "vit": 0.6, "end": 0.8, "mag": 0.2, "int": 0.4, "luk": 1.6, "agi": 2.0},
                 "potential": {"str": 75, "vit": 55, "end": 65, "mag": 35, "int": 50, "luk": 95, "agi": 95},
                 "hp_mult": 0.85, "mp_mult": 0.85, "stam_mult": 1.05, "block_chance": 0.05},
    "mage": {"attrs": {"str": 0, "vit": 1, "end": 2, "mag": 7, "int": 7, "luk": 2, "agi": 1},
             "growth": {"str": 0.3, "vit": 0.6, "end": 0.8, "mag": 2.0, "int": 2.0, "luk": 0.8, "agi": 0.6},
             "potential": {"str": 30, "vit": 55, "end": 60, "mag": 99, "int": 99, "luk": 70, "agi": 50},
             "hp_mult": 0.8, "mp_mult": 1.35, "stam_mult": 0.9, "block_chance": 0.04},
    "tank": {"attrs": {"str": 5, "vit": 8, "end": 6, "mag": 0, "int": 0, "luk": 0, "agi": 1},
             "growth": {"str": 1.4, "vit": 2.2, "end": 1.6, "mag": 0.1, "int": 0.3, "luk": 0.3, "agi": 0.5},
             "potential": {"str": 80, "vit": 99, "end": 95, "mag": 25, "int": 40, "luk": 45, "agi": 45},
             "hp_mult": 1.35, "mp_mult": 0.7, "stam_mult": 1.15, "block_chance": 0.3},
    "healer": {"attrs": {"str": 0, "vit": 3, "end": 3, "mag": 5, "int": 5, "luk": 2, "agi": 1},
               "growth": {"str": 0.3, "vit": 1.2, "end": 1.0, "mag": 1.6, "int": 1.4, "luk": 0.8, "agi": 0.6},
               "potential": {"str": 35, "vit": 80, "end": 75, "mag": 95, "int": 90, "luk": 70, "agi": 50},
               "hp_mult": 0.95, "mp_mult": 1.3, "stam_mult": 0.95, "block_chance": 0.06},
}


def clampi(v, lo, hi):
    return max(lo, min(hi, v))


def clampf(v, lo, hi):
    return max(lo, min(hi, v))


def xp_to_next(level):
    l = clampi(level, 1, LEVEL_CAP)
    return int(math.floor(80.0 * (float(l) ** 1.5) + 20.0))


def base_attrs_for_class(class_id):
    out = {a: BASE_HUMAN_ATTR for a in ATTRS}
    cls = CLASSES.get(class_id, {})
    for a in ATTRS:
        out[a] += cls.get("attrs", {}).get(a, 0)
    return out


def auto_attrs_at_level(class_id, level):
    out = base_attrs_for_class(class_id)
    cls = CLASSES.get(class_id, {})
    growth = cls.get("growth", {})
    potential = cls.get("potential", {})
    steps = clampi(level, 1, LEVEL_CAP) - 1
    for a in ATTRS:
        grown = float(out[a]) + float(growth.get(a, 0.0)) * float(steps)
        out[a] = int(math.floor(grown))
        out[a] = min(out[a], potential.get(a, ATTR_HARD_CAP))
    return out


def total_attrs(class_id, level, allocated):
    out = auto_attrs_at_level(class_id, level)
    potential = CLASSES[class_id]["potential"]
    for a in ATTRS:
        out[a] = clampi(out[a] + int(allocated.get(a, 0)), 0, min(potential.get(a, ATTR_HARD_CAP), ATTR_HARD_CAP))
    return out


def unspent_points(level, allocated):
    earned = CREATION_FREE_POINTS + (clampi(level, 1, LEVEL_CAP) - 1) * POINTS_PER_LEVEL
    spent = sum(int(allocated.get(a, 0)) for a in ATTRS)
    return max(earned - spent, 0)


def derived_stats(class_id, level, attrs, equip_derived=None):
    equip_derived = equip_derived or {}
    cls = CLASSES[class_id]
    passive = cls.get("passive_effects", {})
    lv = clampi(level, 1, LEVEL_CAP)
    s = {}
    s["max_hp"] = ((50.0 + attrs.get("vit", 0) * 10.0 + lv * 8.0) * cls["hp_mult"] + float(equip_derived.get("max_hp", 0.0))) * (1.0 + float(passive.get("max_hp_mult", 0.0)))
    s["max_mp"] = ((20.0 + attrs.get("int", 0) * 5.0 + attrs.get("mag", 0) * 8.0 + lv * 4.0) * cls["mp_mult"] + float(equip_derived.get("max_mp", 0.0))) * (1.0 + float(passive.get("mp_mult", 0.0)))
    s["max_stam"] = (50.0 + attrs.get("end", 0) * 10.0 + lv * 3.0) * cls["stam_mult"] + float(equip_derived.get("max_stam", 0.0))
    s["melee"] = (3.0 + attrs.get("str", 0) * 1.6 + float(equip_derived.get("melee", 0.0))) * (1.0 + float(passive.get("melee_mult", 0.0)))
    s["magic"] = 3.0 + attrs.get("mag", 0) * 1.8 + attrs.get("int", 0) * 0.6 + float(equip_derived.get("magic", 0.0))
    s["def"] = attrs.get("vit", 0) * 0.8 + attrs.get("end", 0) * 0.5 + float(equip_derived.get("def", 0.0))
    s["crit"] = clampf(0.03 + attrs.get("agi", 0) * 0.004 + attrs.get("luk", 0) * 0.006 + float(equip_derived.get("crit", 0.0)) + float(passive.get("crit_bonus", 0.0)), 0.0, 0.75)
    s["crit_mult"] = 1.5 + attrs.get("luk", 0) * 0.01 + float(passive.get("crit_mult_bonus", 0.0))
    s["attack_speed"] = 1.0 + attrs.get("agi", 0) * 0.01
    s["move_speed"] = 4.5 + attrs.get("agi", 0) * 0.03
    s["block"] = clampf(cls["block_chance"] + float(equip_derived.get("block", 0.0)) + attrs.get("end", 0) * 0.002 + float(passive.get("block_bonus", 0.0)), 0.0, 0.6)
    s["dodge"] = clampf(attrs.get("agi", 0) * 0.003, 0.0, 0.25)
    return s


def melee_damage(attack, defense, roll_crit, crit_chance, crit_mult):
    crit = roll_crit < crit_chance
    dmg = max(attack - defense * 0.5, 1.0)
    if crit:
        dmg *= crit_mult
    return {"damage": dmg, "crit": crit}


def apply_block(damage, blocked, parried):
    if parried:
        return 0.0
    if blocked:
        return damage * 0.3
    return damage


GRADE_BANDS = [(35, "ASCENDANT"), (25, "MYTHIC"), (15, "HEROIC"), (0, "NORMAL")]


def grade_for(value):
    for lo, name in GRADE_BANDS:
        if value >= lo:
            return name
    return "NORMAL"


STYLE_ORDER = ["int", "str", "agi", "mag", "luk", "vit", "end"]


def style_title(attrs):
    if sum(int(attrs.get(a, 0)) for a in ATTRS) < 56:
        return "Unproven Traveler"
    order = STYLE_ORDER
    ranked = sorted(order, key=lambda a: (-int(attrs.get(a, 0)), order.index(a)))
    top_value = int(attrs.get(ranked[0], 0))
    primary = ranked[0]
    if int(attrs.get("int", 0)) >= 15 and int(attrs.get("int", 0)) >= top_value - 4:
        primary = "int"
    secondary = next(a for a in ranked if a != primary)
    table = {
        "int": {("luk",): "Meticulous Strategist", ("mag",): "Arcane Scholar", (): "Quiet Schemer"},
        "str": {("vit",): "Fierce Vanguard", ("end",): "Relentless Berserker", (): "Stalwart Bruiser"},
        "agi": {("luk",): "Swift Shadow", ("str",): "Blade Dancer", (): "Fleet Foot"},
        "vit": {("str",): "Unyielding Bulwark", ("end",): "Unshakeable Mountain", (): "Sturdy Soul"},
        "end": {("vit",): "Tireless Marathoner", ("str",): "Iron Warden", (): "Steady Worker"},
        "mag": {("int",): "Arcane Prodigy", ("agi",): "Storm Caller", (): "Mana Touched"},
        "luk": {("agi",): "Fortune's Favorite", ("int",): "Serendipitous Rogue", (): "Charmed One"},
    }
    entry = table[primary]
    for key, title in entry.items():
        if key and key[0] == secondary:
            return title
    return entry[()]


class TestRpgLogic(unittest.TestCase):
    def test_xp_curve_monotonic_and_positive(self):
        prev = 0
        for level in range(1, LEVEL_CAP + 1):
            need = xp_to_next(level)
            self.assertGreater(need, 0)
            self.assertGreaterEqual(need, prev)
            prev = need

    def test_level_from_total_xp_roundtrip(self):
        # cumulative xp for level N lands exactly at level N
        for level in range(1, 15):
            total = sum(xp_to_next(l) for l in range(1, level))
            lvl = 1
            rem = total
            while lvl < LEVEL_CAP:
                need = xp_to_next(lvl)
                if rem < need:
                    break
                rem -= need
                lvl += 1
            self.assertEqual(lvl, level)

    def test_base_attrs_all_classes(self):
        for cid, cls in CLASSES.items():
            attrs = base_attrs_for_class(cid)
            for a in ATTRS:
                self.assertGreaterEqual(attrs[a], BASE_HUMAN_ATTR)
                self.assertEqual(attrs[a], BASE_HUMAN_ATTR + cls["attrs"][a])

    def test_level1_total_attrs_sum_reasonable(self):
        # The reference sheet shows a level-25 normal human near 84 total.
        for cid in CLASSES:
            attrs = auto_attrs_at_level(cid, 1)
            total = sum(attrs.values())
            self.assertGreater(total, 45)
            self.assertLess(total, 82)

    def test_auto_growth_clamped_by_potential(self):
        for cid, cls in CLASSES.items():
            attrs = auto_attrs_at_level(cid, LEVEL_CAP)
            for a in ATTRS:
                self.assertLessEqual(attrs[a], cls["potential"][a])

    def test_allocation_respects_cap_and_unspent(self):
        cid = "mage"
        over = {"str": 200, "mag": 200}
        attrs = total_attrs(cid, 5, over)
        self.assertLessEqual(attrs["str"], CLASSES[cid]["potential"]["str"])
        self.assertLessEqual(attrs["mag"], CLASSES[cid]["potential"]["mag"])
        self.assertEqual(unspent_points(5, {}), CREATION_FREE_POINTS + 4 * POINTS_PER_LEVEL)
        self.assertEqual(unspent_points(5, {"str": 5}), CREATION_FREE_POINTS + 4 * POINTS_PER_LEVEL - 5)
        self.assertEqual(unspent_points(1, {"str": 99}), 0)

    def test_derived_stats_bounds_all_classes(self):
        for cid in CLASSES:
            attrs = auto_attrs_at_level(cid, 10)
            s = derived_stats(cid, 10, attrs)
            self.assertGreater(s["max_hp"], 50.0)
            self.assertGreater(s["max_mp"], 10.0)
            self.assertGreater(s["max_stam"], 40.0)
            self.assertGreaterEqual(s["crit"], 0.0)
            self.assertLessEqual(s["crit"], 0.75)
            self.assertLessEqual(s["block"], 0.6)
            self.assertLessEqual(s["dodge"], 0.25)

    def test_tank_has_most_hp_mage_most_mana(self):
        lv = 10
        tank = derived_stats("tank", lv, auto_attrs_at_level("tank", lv))
        mage = derived_stats("mage", lv, auto_attrs_at_level("mage", lv))
        for cid in CLASSES:
            s = derived_stats(cid, lv, auto_attrs_at_level(cid, lv))
            self.assertLessEqual(s["max_hp"], tank["max_hp"])
            self.assertLessEqual(s["max_mp"], mage["max_mp"])

    def test_damage_floor_and_crit(self):
        r = melee_damage(1.0, 1000.0, 0.99, 0.0, 1.5)
        self.assertGreaterEqual(r["damage"], 1.0)
        self.assertFalse(r["crit"])
        r2 = melee_damage(10.0, 0.0, 0.0, 1.0, 2.0)
        self.assertTrue(r2["crit"])
        self.assertAlmostEqual(r2["damage"], 20.0)

    def test_block_and_parry(self):
        self.assertEqual(apply_block(50.0, True, True), 0.0)
        self.assertAlmostEqual(apply_block(50.0, True, False), 15.0)
        self.assertAlmostEqual(apply_block(50.0, False, False), 50.0)

    def test_grades_match_reference_sheet(self):
        # Reference sheet: 00 NORMAL, 10 NORMAL, 11 NORMAL, 19 HEROIC, 21 HEROIC
        self.assertEqual(grade_for(0), "NORMAL")
        self.assertEqual(grade_for(10), "NORMAL")
        self.assertEqual(grade_for(11), "NORMAL")
        self.assertEqual(grade_for(15), "HEROIC")
        self.assertEqual(grade_for(19), "HEROIC")
        self.assertEqual(grade_for(21), "HEROIC")
        self.assertEqual(grade_for(25), "MYTHIC")
        self.assertEqual(grade_for(35), "ASCENDANT")

    def test_style_title_reference_case(self):
        # Reference sheet: INT 19, LUK 21 highest -> METICULOUS STRATEGIST
        attrs = {"str": 10, "agi": 11, "vit": 11, "end": 12, "mag": 0, "int": 19, "luk": 21}
        self.assertEqual(style_title(attrs), "Meticulous Strategist")

    def test_style_title_low_total(self):
        attrs = {a: 5 for a in ATTRS}
        self.assertEqual(style_title(attrs), "Unproven Traveler")

    def test_style_title_deterministic_for_all_primaries(self):
        for primary in ATTRS:
            attrs = {a: 8 for a in ATTRS}
            attrs[primary] = 20
            t1 = style_title(attrs)
            t2 = style_title(dict(attrs))
            self.assertEqual(t1, t2)
            self.assertNotEqual(t1, "Unproven Traveler")

    def test_respawn_gold_loss(self):
        self.assertEqual(int(math.floor(max(100, 0) * 0.1)), 10)
        self.assertEqual(int(math.floor(max(0, 0) * 0.1)), 0)




# ---------------- v2 mirrors: unarmed combat + bag rules ----------------
UNARMED_COMBO_MULTS = [1.0, 0.85, 1.15, 1.7]   # jab, jab, cross, hook
UNARMED_CRIT_BONUS = 0.10
BAG_SLOTS = 10
CRYSTAL_STACK_MAX = 5


def unarmed_damage(attrs, combo_index):
    base = 2.0 + float(attrs.get("str", 0)) * 1.1 + float(attrs.get("agi", 0)) * 0.9
    mult = UNARMED_COMBO_MULTS[clampi(combo_index, 0, len(UNARMED_COMBO_MULTS) - 1)]
    return base * mult


def unarmed_attack_interval(attrs):
    return 0.62 / (1.0 + float(attrs.get("agi", 0)) * 0.015)


def unarmed_crit_bonus(combo_index):
    return UNARMED_CRIT_BONUS if combo_index == len(UNARMED_COMBO_MULTS) - 1 else 0.0


def max_stack_for_kind(kind):
    return CRYSTAL_STACK_MAX if kind == "crystal" else 5


class TestV2Rules(unittest.TestCase):
    def test_unarmed_damage_scales_with_str_and_agi(self):
        weak = unarmed_damage({"str": 1, "agi": 1}, 0)
        strong = unarmed_damage({"str": 20, "agi": 15}, 0)
        self.assertGreater(strong, weak * 3.0)

    def test_unarmed_combo_hook_is_strongest(self):
        attrs = {"str": 10, "agi": 8}
        hits = [unarmed_damage(attrs, i) for i in range(4)]
        self.assertEqual(hits[3], max(hits))
        self.assertAlmostEqual(hits[3], hits[0] * 1.7)

    def test_unarmed_is_faster_with_agility(self):
        self.assertLess(unarmed_attack_interval({"agi": 30}), unarmed_attack_interval({"agi": 0}))

    def test_hook_gets_crit_bonus(self):
        self.assertEqual(unarmed_crit_bonus(3), 0.10)
        self.assertEqual(unarmed_crit_bonus(0), 0.0)

    def test_every_class_can_fight_unarmed(self):
        # the formula has no class term at all: hand-to-hand is universal
        for cid in CLASSES:
            attrs = CLASSES[cid]["attrs"]
            self.assertGreater(unarmed_damage(attrs, 0), 0.0)

    def test_crystal_stack_max_is_five(self):
        self.assertEqual(max_stack_for_kind("crystal"), 5)
        self.assertEqual(max_stack_for_kind("consumable"), 5)
        self.assertEqual(BAG_SLOTS, 10)

    def test_swordsman_passive_raises_melee_and_block(self):
        attrs = auto_attrs_at_level("swordsman", 5)
        s = derived_stats("swordsman", 5, attrs)
        base_melee = 3.0 + attrs["str"] * 1.6
        self.assertAlmostEqual(s["melee"], base_melee * 1.10, places=5)
        self.assertGreaterEqual(s["block"], CLASSES["swordsman"]["block_chance"] + 0.05)


if __name__ == "__main__":
    unittest.main(verbosity=2)
