extends RefCounted
## Pure RPG math: experience curves, attribute growth, derived stats, combat
## formulas, grades. No nodes, no side effects. Mirrored by tests/test_rpg_logic.py.

const Data = preload("res://scripts/game/data.gd")

# ---------------------------------------------------------------------------
# Experience
# ---------------------------------------------------------------------------
static func xp_to_next(level: int) -> int:
	## XP needed to advance FROM this level to the next. Monotonic in level.
	var l: int = clampi(level, 1, Data.LEVEL_CAP)
	return int(floor(80.0 * pow(float(l), 1.5) + 20.0))

static func total_xp_for_level(level: int) -> int:
	## Cumulative XP required to reach `level` from 1 (level 1 => 0).
	var total: int = 0
	var l: int = 1
	while l < level:
		total += xp_to_next(l)
		l += 1
	return total

static func level_from_total_xp(total_xp: int) -> Dictionary:
	## Returns {"level": int, "into": xp into current level, "need": next needs}
	var level: int = 1
	var remaining: int = maxi(total_xp, 0)
	while level < Data.LEVEL_CAP:
		var need: int = xp_to_next(level)
		if remaining < need:
			return {"level": level, "into": remaining, "need": need}
		remaining -= need
		level += 1
	return {"level": Data.LEVEL_CAP, "into": 0, "need": 0}

# ---------------------------------------------------------------------------
# Attributes
# ---------------------------------------------------------------------------
static func base_attrs_for_class(class_id: String) -> Dictionary:
	## Level-1 attributes before free point allocation.
	var out: Dictionary = {}
	for a in Data.ATTRS:
		out[a] = Data.BASE_HUMAN_ATTR
	var cls: Dictionary = Data.CLASSES.get(class_id, {})
	if cls.is_empty():
		return out
	var bonus: Dictionary = cls.get("attrs", {})
	for a in Data.ATTRS:
		out[a] = int(out[a]) + int(bonus.get(a, 0))
	return out

static func auto_attrs_at_level(class_id: String, level: int) -> Dictionary:
	## Attributes from base + automatic growth up to `level` (no allocation).
	var out: Dictionary = base_attrs_for_class(class_id)
	var cls: Dictionary = Data.CLASSES.get(class_id, {})
	var growth: Dictionary = cls.get("growth", {})
	var steps: int = clampi(level, 1, Data.LEVEL_CAP) - 1
	var potential: Dictionary = cls.get("potential", {})
	for a in Data.ATTRS:
		var grown: float = float(out[a]) + float(growth.get(a, 0.0)) * float(steps)
		out[a] = int(floor(grown))
		var cap: int = int(potential.get(a, Data.ATTR_HARD_CAP))
		out[a] = mini(int(out[a]), cap)
	return out

static func total_attrs(class_id: String, level: int, allocated: Dictionary) -> Dictionary:
	## Automatic growth + player-allocated points, clamped by class potential.
	var out: Dictionary = auto_attrs_at_level(class_id, level)
	var cls: Dictionary = Data.CLASSES.get(class_id, {})
	var potential: Dictionary = cls.get("potential", {})
	for a in Data.ATTRS:
		var plus: int = int(allocated.get(a, 0))
		var cap: int = int(potential.get(a, Data.ATTR_HARD_CAP))
		out[a] = clampi(int(out[a]) + plus, 0, mini(cap, Data.ATTR_HARD_CAP))
	return out

static func unspent_points(level: int, allocated: Dictionary) -> int:
	## Creation points + per-level points minus already allocated.
	var earned: int = Data.CREATION_FREE_POINTS + (clampi(level, 1, Data.LEVEL_CAP) - 1) * Data.POINTS_PER_LEVEL
	var spent: int = 0
	for a in Data.ATTRS:
		spent += int(allocated.get(a, 0))
	return maxi(earned - spent, 0)

static func unspent_skill_points(level: int, ability_ranks: Dictionary) -> int:
	var earned: int = clampi(level, 1, Data.LEVEL_CAP) - 1
	var spent: int = 0
	for ab in ability_ranks:
		spent += int(ability_ranks[ab])
	return maxi(earned - spent, 0)

static func growth_potential(class_id: String) -> Dictionary:
	## MAX GROWTH POTENTIAL display: cap and descriptor per attribute.
	var cls: Dictionary = Data.CLASSES.get(class_id, {})
	var potential: Dictionary = cls.get("potential", {})
	var growth: Dictionary = cls.get("growth", {})
	var out: Dictionary = {}
	for a in Data.ATTRS:
		var cap: int = int(potential.get(a, Data.ATTR_HARD_CAP))
		var g: float = float(growth.get(a, 0.0))
		var trend: String = "Slow"
		if g >= 1.5:
			trend = "Rapid"
		elif g >= 0.9:
			trend = "Steady"
		elif g >= 0.5:
			trend = "Modest"
		out[a] = {"cap": cap, "growth": g, "trend": trend}
	return out

# ---------------------------------------------------------------------------
# Derived stats. equip_bonus is the merged bonus dict from inventory model:
# {"attrs": {...}, "derived": {...}}
# ---------------------------------------------------------------------------
static func empty_bonus() -> Dictionary:
	return {"attrs": {}, "derived": {}}

static func merge_attrs(attrs: Dictionary, equip_bonus: Dictionary) -> Dictionary:
	var out: Dictionary = attrs.duplicate()
	var bonus_attrs: Dictionary = equip_bonus.get("attrs", {})
	for a in Data.ATTRS:
		out[a] = int(out.get(a, 0)) + int(bonus_attrs.get(a, 0))
	return out

static func derived_stats(class_id: String, level: int, attrs: Dictionary, equip_bonus: Dictionary) -> Dictionary:
	## attrs should already include equipment attribute bonuses (see merge_attrs).
	## Returns the full derived stat block used by player, enemies and the UI.
	var cls: Dictionary = Data.CLASSES.get(class_id, {})
	var hp_mult: float = float(cls.get("hp_mult", 1.0))
	var mp_mult: float = float(cls.get("mp_mult", 1.0))
	var stam_mult: float = float(cls.get("stam_mult", 1.0))
	var block_base: float = float(cls.get("block_chance", 0.05))
	var lv: int = clampi(level, 1, Data.LEVEL_CAP)
	var b: Dictionary = equip_bonus.get("derived", {})
	var passive: Dictionary = cls.get("passive", {}).get("effects", {})

	var s: Dictionary = {}
	s["max_hp"] = (50.0 + float(attrs.get("vit", 0)) * 10.0 + float(lv) * 8.0) * hp_mult + float(b.get("max_hp", 0.0))
	s["max_hp"] *= 1.0 + float(passive.get("max_hp_mult", 0.0))
	s["max_mp"] = (20.0 + float(attrs.get("int", 0)) * 5.0 + float(attrs.get("mag", 0)) * 8.0 + float(lv) * 4.0) * mp_mult + float(b.get("max_mp", 0.0))
	s["max_mp"] *= 1.0 + float(passive.get("mp_mult", 0.0))
	s["max_stam"] = (50.0 + float(attrs.get("end", 0)) * 10.0 + float(lv) * 3.0) * stam_mult + float(b.get("max_stam", 0.0))
	s["melee"] = 3.0 + float(attrs.get("str", 0)) * 1.6 + float(b.get("melee", 0.0))
	s["melee"] *= 1.0 + float(passive.get("melee_mult", 0.0))
	s["magic"] = 3.0 + float(attrs.get("mag", 0)) * 1.8 + float(attrs.get("int", 0)) * 0.6 + float(b.get("magic", 0.0))
	s["def"] = float(attrs.get("vit", 0)) * 0.8 + float(attrs.get("end", 0)) * 0.5 + float(b.get("def", 0.0))
	s["crit"] = clampf(0.03 + float(attrs.get("agi", 0)) * 0.004 + float(attrs.get("luk", 0)) * 0.006 + float(b.get("crit", 0.0)) + float(passive.get("crit_bonus", 0.0)), 0.0, 0.75)
	s["crit_mult"] = 1.5 + float(attrs.get("luk", 0)) * 0.01 + float(passive.get("crit_mult_bonus", 0.0))
	s["attack_speed"] = 1.0 + float(attrs.get("agi", 0)) * 0.01
	s["move_speed"] = 4.5 + float(attrs.get("agi", 0)) * 0.03
	s["block"] = clampf(block_base + float(b.get("block", 0.0)) + float(attrs.get("end", 0)) * 0.002 + float(passive.get("block_bonus", 0.0)), 0.0, 0.6)
	s["dodge"] = clampf(float(attrs.get("agi", 0)) * 0.003, 0.0, 0.25)
	s["lifesteal"] = clampf(float(b.get("lifesteal", 0.0)), 0.0, 0.3)
	s["resist_fire"] = clampf(float(b.get("resist_fire", 0.0)) + float(attrs.get("vit", 0)) * 0.002, 0.0, 0.6)
	s["resist_ice"] = clampf(float(b.get("resist_ice", 0.0)) + float(attrs.get("end", 0)) * 0.002, 0.0, 0.6)
	s["resist_lightning"] = clampf(float(b.get("resist_lightning", 0.0)) + float(attrs.get("agi", 0)) * 0.002, 0.0, 0.6)
	s["resist_poison"] = clampf(float(b.get("resist_poison", 0.0)) + float(attrs.get("end", 0)) * 0.003, 0.0, 0.6)
	return s

static func carry_weight(attrs: Dictionary) -> float:
	return 20.0 + float(attrs.get("str", 0)) * 2.5 + float(attrs.get("vit", 0)) * 0.5

# ---------------------------------------------------------------------------
# Combat formulas (deterministic given a roll in [0,1)).
# ---------------------------------------------------------------------------
static func melee_damage(attack: float, defense: float, roll_crit: float, crit_chance: float, crit_mult: float) -> Dictionary:
	## Returns {"damage": float, "crit": bool}. Damage never below 1.
	var crit: bool = roll_crit < crit_chance
	var dmg: float = attack - defense * 0.5
	if dmg < 1.0:
		dmg = 1.0
	if crit:
		dmg *= crit_mult
	return {"damage": dmg, "crit": crit}

static func magic_damage(power: float, magic_stat: float, defense: float) -> float:
	var dmg: float = power * magic_stat - defense * 0.25
	return maxf(dmg, 1.0)

static func apply_block(damage: float, blocked: bool, parried: bool) -> float:
	if parried:
		return 0.0
	if blocked:
		return damage * 0.3
	return damage

static func dodge_hits(roll: float, dodge_chance: float) -> bool:
	## True when the attack is fully avoided.
	return roll < dodge_chance

static func attack_interval(base_time: float, attack_speed: float) -> float:
	return base_time / maxf(attack_speed, 0.2)

static func respawn_gold_loss(gold: int) -> int:
	return int(floor(float(maxi(gold, 0)) * 0.1))

# ---------------------------------------------------------------------------
# Grades & presentation helpers
# ---------------------------------------------------------------------------
static func attr_grade(value: int) -> Dictionary:
	return Data.grade_for(value)

static func format_attr(value: int) -> String:
	if value < 10:
		return "%02d" % value
	return "%d" % value

static func ability_power(ability_id: String, rank: int) -> float:
	var ab: Dictionary = Data.ABILITIES.get(ability_id, {})
	if ab.is_empty():
		return 0.0
	var r: int = clampi(rank, 1, int(ab.get("max_rank", 1)))
	return float(ab.get("power", 0.0)) + float(ab.get("per_rank", 0.0)) * float(r - 1)

static func upgrade_cost(current_tier: int) -> Dictionary:
	## Smith weapon upgrade: gold + ore count to go from tier to tier+1.
	var next_tier: int = current_tier + 1
	if next_tier > 3:
		return {}
	return {"gold": 60 * next_tier * next_tier, "ore": next_tier, "next_tier": next_tier}


# ---------------------------------------------------------------------------
# Class passives — 3 active skills + 1 passive is the rule of this isle.
# ---------------------------------------------------------------------------
static func passive_effects(class_id: String) -> Dictionary:
	return Data.CLASSES.get(class_id, {}).get("passive", {}).get("effects", {})

static func passive_info(class_id: String) -> Dictionary:
	return Data.CLASSES.get(class_id, {}).get("passive", {})


# ---------------------------------------------------------------------------
# Unarmed (hand-to-hand) — every class fights with fists when the weapon is
# stowed. jab-jab-cross-hook combo; fast, short reach, no steel required.
# ---------------------------------------------------------------------------
static func unarmed_damage(attrs: Dictionary, combo_index: int) -> float:
	var base: float = 2.0 + float(attrs.get("str", 0)) * 1.1 + float(attrs.get("agi", 0)) * 0.9
	var mult: float = float(Data.UNARMED_COMBO_MULTS[clampi(combo_index, 0, Data.UNARMED_COMBO_MULTS.size() - 1)])
	return base * mult

static func unarmed_attack_interval(attrs: Dictionary) -> float:
	# fists are quicker than steel
	return 0.62 / (1.0 + float(attrs.get("agi", 0)) * 0.015)

static func unarmed_crit_bonus(combo_index: int) -> float:
	# the hook (4th hit) finds jaws
	return Data.UNARMED_CRIT_BONUS if combo_index == Data.UNARMED_COMBO_MULTS.size() - 1 else 0.0


# ---------------------------------------------------------------------------
# Bag rules — 10 slots, stacks of 5. "Same" crystal = same monster + same rank.
# ---------------------------------------------------------------------------
static func max_stack_for(item_id: String) -> int:
	var def: Dictionary = Data.ITEMS.get(item_id, {})
	if str(def.get("kind", "")) == "crystal":
		return Data.CRYSTAL_STACK_MAX
	return Data.STACK_MAX_DEFAULT

static func crystal_id_for_enemy(enemy_id: String) -> String:
	## Same monster, same rank -> same crystal id -> same stack.
	var def: Dictionary = Data.ENEMIES.get(enemy_id, {})
	if def.is_empty():
		return ""
	return str(def.get("crystal", {}).get("id", ""))
