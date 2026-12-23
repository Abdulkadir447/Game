extends RefCounted
## Static game data for Aether Isle. Pure data + tiny helpers.
## No class_name on purpose: this script is always used via preload(), so the
## game runs even before the editor has rebuilt the global class cache.
## Pure-logic portions are mirrored in tests/test_game_data.py and
## tests/test_rpg_logic.py so they are verified headlessly.

# ---------------------------------------------------------------------------
# Attributes — the seven attributes shown on the Status window radar chart.
# Order is clockwise from the top, matching the player's reference design:
# STRENGTH, VITALITY, ENDURANCE, MAGIC, INTELLECT, LUCK, AGILITY.
# ---------------------------------------------------------------------------
const ATTRS: Array = ["str", "vit", "end", "mag", "int", "luk", "agi"]

const ATTR_NAMES: Dictionary = {
	"str": "STRENGTH", "vit": "VITALITY", "end": "ENDURANCE", "mag": "MAGIC",
	"int": "INTELLECT", "luk": "LUCK", "agi": "AGILITY",
}

const ATTR_DESC: Dictionary = {
	"str": "Melee damage and carry weight",
	"vit": "Health and physical defence",
	"end": "Stamina, block stability and resilience",
	"mag": "Spell damage and mana reserve",
	"int": "Mana reserve, spell damage and skill growth",
	"luk": "Critical chance and fortune in loot",
	"agi": "Attack speed, movement speed and evasion",
}

# Grade bands exactly matching the reference status sheet:
# 00-14 NORMAL (white), 15-24 HEROIC (magenta), 25-34 MYTHIC (gold), 35+ ASCENDANT (cyan)
const GRADE_BANDS: Array = [
	{"min": 35, "name": "ASCENDANT", "color": Color(0.42, 0.91, 1.0)},
	{"min": 25, "name": "MYTHIC", "color": Color(1.0, 0.81, 0.42)},
	{"min": 15, "name": "HEROIC", "color": Color(0.82, 0.42, 1.0)},
	{"min": 0, "name": "NORMAL", "color": Color(0.92, 0.92, 0.95)},
]

const BASE_HUMAN_ATTR: int = 8       # every attribute starts here
const CREATION_FREE_POINTS: int = 5  # extra points spent at level 1
const POINTS_PER_LEVEL: int = 5
const SKILL_POINTS_PER_LEVEL: int = 1
const LEVEL_CAP: int = 30
const ATTR_HARD_CAP: int = 99
const AGE_MIN: int = 16
const AGE_MAX: int = 80
const AGE_DEFAULT: int = 25

# ---------------------------------------------------------------------------
# Classes — the six roles requested by the player.
# attrs: bonus on top of BASE_HUMAN_ATTR; growth: per automatic level;
# potential: MAX GROWTH POTENTIAL cap per attribute for this class.
# ---------------------------------------------------------------------------
const CLASSES: Dictionary = {
	"swordsman": {
		"name": "Swordsman", "role": "Warrior — melee damage / frontline",
		"style": "Fast sword combos, balanced offense and defense",
		"desc": "A disciplined blade for hire. Chains quick cuts into heavy finishers and holds the line with shield and steel.",
		"weapon_kind": "sword", "offhand_kind": "shield", "armor_kind": "medium",
		"color": Color(0.75, 0.78, 0.85), "glyph": "◆",
		"attrs": {"str": 7, "vit": 5, "end": 4, "mag": 0, "int": 1, "luk": 1, "agi": 3},
		"growth": {"str": 2.0, "vit": 1.5, "end": 1.0, "mag": 0.2, "int": 0.4, "luk": 0.4, "agi": 1.0},
		"potential": {"str": 95, "vit": 90, "end": 80, "mag": 30, "int": 45, "luk": 55, "agi": 75},
		"abilities": ["whirlwind", "charge", "battle_cry"],
		"hp_mult": 1.0, "mp_mult": 0.8, "stam_mult": 1.0,
		"block_chance": 0.18,
	},
	"archer": {
		"name": "Archer", "role": "Ranger — ranged physical damage",
		"style": "Bows, traps, kiting, long-range attacks",
		"desc": "A patient hunter. Pins enemies from afar, rains arrows on groups and leaps out of reach before the counterstrike lands.",
		"weapon_kind": "bow", "offhand_kind": "", "armor_kind": "light",
		"color": Color(0.55, 0.78, 0.5), "glyph": "▲",
		"attrs": {"str": 3, "vit": 2, "end": 3, "mag": 0, "int": 1, "luk": 3, "agi": 7},
		"growth": {"str": 1.0, "vit": 0.8, "end": 1.0, "mag": 0.2, "int": 0.4, "luk": 1.0, "agi": 2.0},
		"potential": {"str": 65, "vit": 65, "end": 75, "mag": 30, "int": 50, "luk": 80, "agi": 95},
		"abilities": ["power_shot", "volley", "disengage"],
		"hp_mult": 0.9, "mp_mult": 0.9, "stam_mult": 1.1,
		"block_chance": 0.06,
	},
	"assassin": {
		"name": "Assassin", "role": "Rogue — burst damage / stealth",
		"style": "High crit, backstabs, mobility, low defense",
		"desc": "A whisper with knives. Strikes from stealth for brutal criticals and vanishes into smoke before blades can answer.",
		"weapon_kind": "daggers", "offhand_kind": "", "armor_kind": "light",
		"color": Color(0.62, 0.5, 0.82), "glyph": "●",
		"attrs": {"str": 4, "vit": 1, "end": 2, "mag": 0, "int": 1, "luk": 5, "agi": 7},
		"growth": {"str": 1.4, "vit": 0.6, "end": 0.8, "mag": 0.2, "int": 0.4, "luk": 1.6, "agi": 2.0},
		"potential": {"str": 75, "vit": 55, "end": 65, "mag": 35, "int": 50, "luk": 95, "agi": 95},
		"abilities": ["shadow_strike", "smoke_bomb", "venom"],
		"hp_mult": 0.85, "mp_mult": 0.85, "stam_mult": 1.05,
		"block_chance": 0.05,
	},
	"mage": {
		"name": "Mage", "role": "Sorcerer — magic damage / AoE",
		"style": "Fire, ice, lightning spells; high damage but fragile",
		"desc": "A scholar of the storm. Unleashes fire, frost and chain lightning, but ends fights quickly or not at all.",
		"weapon_kind": "staff", "offhand_kind": "", "armor_kind": "light",
		"color": Color(0.45, 0.62, 0.95), "glyph": "★",
		"attrs": {"str": 0, "vit": 1, "end": 2, "mag": 7, "int": 7, "luk": 2, "agi": 1},
		"growth": {"str": 0.3, "vit": 0.6, "end": 0.8, "mag": 2.0, "int": 2.0, "luk": 0.8, "agi": 0.6},
		"potential": {"str": 30, "vit": 55, "end": 60, "mag": 99, "int": 99, "luk": 70, "agi": 50},
		"abilities": ["fireball", "frost_nova", "chain_lightning"],
		"hp_mult": 0.8, "mp_mult": 1.35, "stam_mult": 0.9,
		"block_chance": 0.04,
	},
	"tank": {
		"name": "Tank", "role": "Guardian — defense / crowd control",
		"style": "Shields, taunts, high HP, protects teammates",
		"desc": "A walking rampart. Taunts foes onto an iron shield, stuns with bash and outlasts everything that claws at it.",
		"weapon_kind": "mace", "offhand_kind": "shield", "armor_kind": "heavy",
		"color": Color(0.85, 0.68, 0.4), "glyph": "■",
		"attrs": {"str": 5, "vit": 8, "end": 6, "mag": 0, "int": 0, "luk": 0, "agi": 1},
		"growth": {"str": 1.4, "vit": 2.2, "end": 1.6, "mag": 0.1, "int": 0.3, "luk": 0.3, "agi": 0.5},
		"potential": {"str": 80, "vit": 99, "end": 95, "mag": 25, "int": 40, "luk": 45, "agi": 45},
		"abilities": ["taunt", "shield_bash", "fortify"],
		"hp_mult": 1.35, "mp_mult": 0.7, "stam_mult": 1.15,
		"block_chance": 0.3,
	},
	"healer": {
		"name": "Healer", "role": "Cleric — support / sustain",
		"style": "Healing, buffs, restoration, utility",
		"desc": "A keeper of the dawn light. Mends wounds, blesses the weary and smites what the light judges unworthy.",
		"weapon_kind": "holy_staff", "offhand_kind": "", "armor_kind": "light",
		"color": Color(0.95, 0.9, 0.6), "glyph": "✦",
		"attrs": {"str": 0, "vit": 3, "end": 3, "mag": 5, "int": 5, "luk": 2, "agi": 1},
		"growth": {"str": 0.3, "vit": 1.2, "end": 1.0, "mag": 1.6, "int": 1.4, "luk": 0.8, "agi": 0.6},
		"potential": {"str": 35, "vit": 80, "end": 75, "mag": 95, "int": 90, "luk": 70, "agi": 50},
		"abilities": ["heal", "smite", "blessing"],
		"hp_mult": 0.95, "mp_mult": 1.3, "stam_mult": 0.95,
		"block_chance": 0.06,
	},
}

const CLASS_IDS: Array = ["swordsman", "archer", "assassin", "mage", "tank", "healer"]

# ---------------------------------------------------------------------------
# Abilities. kind drives the effect dispatched by player.gd.
# power scales with rank: power + per_rank * (rank - 1).
# ---------------------------------------------------------------------------
const ABILITIES: Dictionary = {
	# Swordsman
	"whirlwind": {"name": "Whirlwind", "kind": "melee_aoe", "unlock_level": 1, "max_rank": 5,
		"cooldown": 6.0, "mana": 12.0, "stamina": 15.0, "power": 1.5, "per_rank": 0.35,
		"radius": 3.2, "range": 0.0, "buff": "", "buff_time": 0.0,
		"desc": "Spin your blade, striking every enemy around you."},
	"charge": {"name": "Shield Charge", "kind": "dash_strike", "unlock_level": 3, "max_rank": 5,
		"cooldown": 9.0, "mana": 10.0, "stamina": 20.0, "power": 1.8, "per_rank": 0.4,
		"radius": 1.6, "range": 9.0, "buff": "", "buff_time": 0.0,
		"desc": "Dash forward, striking the first enemy in your path."},
	"battle_cry": {"name": "Battle Cry", "kind": "buff_attack", "unlock_level": 6, "max_rank": 5,
		"cooldown": 20.0, "mana": 18.0, "stamina": 0.0, "power": 0.25, "per_rank": 0.06,
		"radius": 6.0, "range": 0.0, "buff": "attack_up", "buff_time": 12.0,
		"desc": "A rousing cry: attack power rises for a short time."},
	# Archer
	"power_shot": {"name": "Power Shot", "kind": "projectile_strong", "unlock_level": 1, "max_rank": 5,
		"cooldown": 5.0, "mana": 10.0, "stamina": 12.0, "power": 2.0, "per_rank": 0.45,
		"radius": 0.0, "range": 40.0, "buff": "", "buff_time": 0.0,
		"desc": "A fully drawn shot that hits like a battering ram."},
	"volley": {"name": "Arrow Volley", "kind": "rain_aoe", "unlock_level": 3, "max_rank": 5,
		"cooldown": 12.0, "mana": 16.0, "stamina": 10.0, "power": 1.2, "per_rank": 0.3,
		"radius": 3.5, "range": 22.0, "buff": "", "buff_time": 0.0,
		"desc": "Rain arrows on a target area."},
	"disengage": {"name": "Disengage Trap", "kind": "leap_back_slow", "unlock_level": 6, "max_rank": 5,
		"cooldown": 10.0, "mana": 12.0, "stamina": 15.0, "power": 0.6, "per_rank": 0.15,
		"radius": 2.5, "range": 6.0, "buff": "", "buff_time": 4.0,
		"desc": "Leap backwards leaving a snare that slows pursuers."},
	# Assassin
	"shadow_strike": {"name": "Shadow Strike", "kind": "teleport_strike", "unlock_level": 1, "max_rank": 5,
		"cooldown": 8.0, "mana": 14.0, "stamina": 10.0, "power": 2.2, "per_rank": 0.5,
		"radius": 1.4, "range": 12.0, "buff": "", "buff_time": 0.0,
		"desc": "Step through shadow to appear behind your target and strike."},
	"smoke_bomb": {"name": "Smoke Bomb", "kind": "smoke_stealth", "unlock_level": 3, "max_rank": 5,
		"cooldown": 14.0, "mana": 12.0, "stamina": 5.0, "power": 0.0, "per_rank": 0.0,
		"radius": 4.0, "range": 0.0, "buff": "stealth", "buff_time": 5.0,
		"desc": "Blinding smoke slows enemies and hides you from them."},
	"venom": {"name": "Venom Blade", "kind": "dot_strike", "unlock_level": 6, "max_rank": 5,
		"cooldown": 10.0, "mana": 10.0, "stamina": 8.0, "power": 0.8, "per_rank": 0.2,
		"radius": 1.6, "range": 0.0, "buff": "poison", "buff_time": 6.0,
		"desc": "A coated strike that poisons the target over time."},
	# Mage
	"fireball": {"name": "Fireball", "kind": "projectile_aoe", "unlock_level": 1, "max_rank": 5,
		"cooldown": 4.0, "mana": 16.0, "stamina": 0.0, "power": 2.0, "per_rank": 0.45,
		"radius": 2.8, "range": 30.0, "buff": "burn", "buff_time": 4.0,
		"desc": "Hurl a burst of fire that explodes on impact."},
	"frost_nova": {"name": "Frost Nova", "kind": "nova_root", "unlock_level": 3, "max_rank": 5,
		"cooldown": 12.0, "mana": 22.0, "stamina": 0.0, "power": 1.4, "per_rank": 0.3,
		"radius": 4.5, "range": 0.0, "buff": "slow", "buff_time": 5.0,
		"desc": "A ring of frost damages and slows everything nearby."},
	"chain_lightning": {"name": "Chain Lightning", "kind": "chain", "unlock_level": 6, "max_rank": 5,
		"cooldown": 14.0, "mana": 26.0, "stamina": 0.0, "power": 1.8, "per_rank": 0.4,
		"radius": 8.0, "range": 14.0, "buff": "", "buff_time": 0.0,
		"desc": "Lightning arcs between up to four nearby enemies."},
	# Tank
	"taunt": {"name": "Taunt", "kind": "taunt_buff", "unlock_level": 1, "max_rank": 5,
		"cooldown": 12.0, "mana": 8.0, "stamina": 10.0, "power": 0.2, "per_rank": 0.05,
		"radius": 7.0, "range": 0.0, "buff": "defense_up", "buff_time": 8.0,
		"desc": "Force nearby enemies to attack you and raise your defence."},
	"shield_bash": {"name": "Shield Bash", "kind": "melee_stun", "unlock_level": 3, "max_rank": 5,
		"cooldown": 8.0, "mana": 8.0, "stamina": 14.0, "power": 1.2, "per_rank": 0.25,
		"radius": 2.0, "range": 0.0, "buff": "stun", "buff_time": 2.0,
		"desc": "Bash an enemy with your shield, stunning it briefly."},
	"fortify": {"name": "Fortify", "kind": "buff_defense_heal", "unlock_level": 6, "max_rank": 5,
		"cooldown": 18.0, "mana": 14.0, "stamina": 0.0, "power": 0.3, "per_rank": 0.08,
		"radius": 0.0, "range": 0.0, "buff": "defense_up", "buff_time": 10.0,
		"desc": "Brace yourself: defence soars and wounds close slightly."},
	# Healer
	"heal": {"name": "Healing Light", "kind": "heal_self", "unlock_level": 1, "max_rank": 5,
		"cooldown": 6.0, "mana": 18.0, "stamina": 0.0, "power": 0.35, "per_rank": 0.09,
		"radius": 0.0, "range": 0.0, "buff": "", "buff_time": 0.0,
		"desc": "Knit your wounds with dawn light."},
	"smite": {"name": "Smite", "kind": "projectile_holy", "unlock_level": 3, "max_rank": 5,
		"cooldown": 5.0, "mana": 12.0, "stamina": 0.0, "power": 1.9, "per_rank": 0.42,
		"radius": 0.0, "range": 26.0, "buff": "", "buff_time": 0.0,
		"desc": "A bolt of holy fire that sears a single enemy."},
	"blessing": {"name": "Blessing", "kind": "buff_regen_attack", "unlock_level": 6, "max_rank": 5,
		"cooldown": 22.0, "mana": 24.0, "stamina": 0.0, "power": 0.04, "per_rank": 0.01,
		"radius": 0.0, "range": 0.0, "buff": "regen", "buff_time": 14.0,
		"desc": "A blessing of renewal: health regenerates and attacks empower."},
}

# ---------------------------------------------------------------------------
# Items. rarity: 0 common, 1 uncommon, 2 rare, 3 epic, 4 legendary.
# ---------------------------------------------------------------------------
const RARITY_COLORS: Array = [
	Color(0.85, 0.85, 0.85), Color(0.44, 0.87, 0.5), Color(0.44, 0.66, 1.0),
	Color(0.79, 0.5, 1.0), Color(1.0, 0.81, 0.42),
]
const RARITY_NAMES: Array = ["Common", "Uncommon", "Rare", "Epic", "Legendary"]

const ITEMS: Dictionary = {
	# --- Weapons: swordsman -------------------------------------------------
	"wpn_sword_1": {"name": "Iron Shortsword", "kind": "weapon", "slot": "weapon", "classes": ["swordsman"], "tier": 1, "rarity": 0, "value": 40, "weight": 3.0,
		"stats": {"str": 2}, "derived": {"melee": 6.0}, "desc": "A dependable, unglamorous blade."},
	"wpn_sword_2": {"name": "Knight's Blade", "kind": "weapon", "slot": "weapon", "classes": ["swordsman"], "tier": 2, "rarity": 1, "value": 160, "weight": 3.5,
		"stats": {"str": 5, "vit": 2}, "derived": {"melee": 12.0}, "desc": "Balanced steel, honed on a whetstone of pride."},
	"wpn_sword_3": {"name": "Warden's Edge", "kind": "weapon", "slot": "weapon", "classes": ["swordsman"], "tier": 3, "rarity": 3, "value": 520, "weight": 4.0,
		"stats": {"str": 9, "vit": 4, "end": 2}, "derived": {"melee": 20.0, "crit": 0.05}, "desc": "A blade that remembers every duel it has ended."},
	# --- Weapons: archer ----------------------------------------------------
	"wpn_bow_1": {"name": "Ash Shortbow", "kind": "weapon", "slot": "weapon", "classes": ["archer"], "tier": 1, "rarity": 0, "value": 40, "weight": 2.0,
		"stats": {"agi": 2}, "derived": {"melee": 5.0}, "desc": "Light, lively and forgiving."},
	"wpn_bow_2": {"name": "Yew Longbow", "kind": "weapon", "slot": "weapon", "classes": ["archer"], "tier": 2, "rarity": 1, "value": 160, "weight": 2.5,
		"stats": {"agi": 5, "luk": 2}, "derived": {"melee": 11.0, "crit": 0.03}, "desc": "Patient wood, deadly at distance."},
	"wpn_bow_3": {"name": "Galestring", "kind": "weapon", "slot": "weapon", "classes": ["archer"], "tier": 3, "rarity": 3, "value": 520, "weight": 3.0,
		"stats": {"agi": 9, "luk": 4}, "derived": {"melee": 19.0, "crit": 0.08}, "desc": "Its arrows fly straighter than the wind that looses them."},
	# --- Weapons: assassin --------------------------------------------------
	"wpn_daggers_1": {"name": "Rusty Dirk & Knife", "kind": "weapon", "slot": "weapon", "classes": ["assassin"], "tier": 1, "rarity": 0, "value": 40, "weight": 1.5,
		"stats": {"agi": 2, "luk": 1}, "derived": {"melee": 5.5, "crit": 0.03}, "desc": "Two apologies for weapons. They apologise to your enemies."},
	"wpn_daggers_2": {"name": "Nightfang Pair", "kind": "weapon", "slot": "weapon", "classes": ["assassin"], "tier": 2, "rarity": 1, "value": 160, "weight": 1.8,
		"stats": {"agi": 5, "luk": 3}, "derived": {"melee": 10.0, "crit": 0.07}, "desc": "Quiet as a held breath."},
	"wpn_daggers_3": {"name": "Dusk & Dawn", "kind": "weapon", "slot": "weapon", "classes": ["assassin"], "tier": 3, "rarity": 3, "value": 520, "weight": 2.0,
		"stats": {"agi": 8, "luk": 6}, "derived": {"melee": 17.0, "crit": 0.12}, "desc": "One blade ends the night. The other begins it."},
	# --- Weapons: mage ------------------------------------------------------
	"wpn_staff_1": {"name": "Apprentice Staff", "kind": "weapon", "slot": "weapon", "classes": ["mage"], "tier": 1, "rarity": 0, "value": 40, "weight": 2.5,
		"stats": {"mag": 2}, "derived": {"magic": 6.0, "max_mp": 10.0}, "desc": "Still smells of lesson candles."},
	"wpn_staff_2": {"name": "Emberwood Staff", "kind": "weapon", "slot": "weapon", "classes": ["mage"], "tier": 2, "rarity": 1, "value": 160, "weight": 2.8,
		"stats": {"mag": 5, "int": 3}, "derived": {"magic": 13.0, "max_mp": 25.0}, "desc": "Warm to the touch, even in rain."},
	"wpn_staff_3": {"name": "Stormconductor", "kind": "weapon", "slot": "weapon", "classes": ["mage"], "tier": 3, "rarity": 3, "value": 520, "weight": 3.0,
		"stats": {"mag": 9, "int": 6}, "derived": {"magic": 22.0, "max_mp": 45.0}, "desc": "Lightning recognizes a colleague."},
	# --- Weapons: tank ------------------------------------------------------
	"wpn_mace_1": {"name": "Iron Cudgel", "kind": "weapon", "slot": "weapon", "classes": ["tank"], "tier": 1, "rarity": 0, "value": 40, "weight": 4.0,
		"stats": {"str": 2, "vit": 1}, "derived": {"melee": 7.0}, "desc": "Subtlety was never the point."},
	"wpn_mace_2": {"name": "Sentinel's Mace", "kind": "weapon", "slot": "weapon", "classes": ["tank"], "tier": 2, "rarity": 1, "value": 160, "weight": 4.5,
		"stats": {"str": 4, "vit": 4}, "derived": {"melee": 13.0, "block": 0.05}, "desc": "Built to hold the line it defends."},
	"wpn_mace_3": {"name": "Mountainfall", "kind": "weapon", "slot": "weapon", "classes": ["tank"], "tier": 3, "rarity": 3, "value": 520, "weight": 5.0,
		"stats": {"str": 7, "vit": 8, "end": 4}, "derived": {"melee": 21.0, "block": 0.08}, "desc": "Every swing lands with the verdict of geography."},
	# --- Weapons: healer ----------------------------------------------------
	"wpn_holystaff_1": {"name": "Willow Crook", "kind": "weapon", "slot": "weapon", "classes": ["healer"], "tier": 1, "rarity": 0, "value": 40, "weight": 2.0,
		"stats": {"int": 2}, "derived": {"magic": 5.0, "max_mp": 12.0}, "desc": "A traveller's staff that learned a holier trade."},
	"wpn_holystaff_2": {"name": "Dawncrest Staff", "kind": "weapon", "slot": "weapon", "classes": ["healer"], "tier": 2, "rarity": 1, "value": 160, "weight": 2.2,
		"stats": {"int": 4, "mag": 3}, "derived": {"magic": 11.0, "max_mp": 30.0}, "desc": "Its tip glows faintly at first light."},
	"wpn_holystaff_3": {"name": "Aurora's Mercy", "kind": "weapon", "slot": "weapon", "classes": ["healer"], "tier": 3, "rarity": 3, "value": 520, "weight": 2.4,
		"stats": {"int": 8, "mag": 6, "vit": 3}, "derived": {"magic": 19.0, "max_mp": 55.0}, "desc": "Light bends toward the wounded when it is raised."},
	# --- Offhand ------------------------------------------------------------
	"off_shield_1": {"name": "Buckler", "kind": "offhand", "slot": "offhand", "classes": ["swordsman", "tank"], "tier": 1, "rarity": 0, "value": 30, "weight": 2.5,
		"stats": {"end": 1}, "derived": {"def": 3.0, "block": 0.05}, "desc": "Small shield, big relief."},
	"off_shield_2": {"name": "Kite Shield", "kind": "offhand", "slot": "offhand", "classes": ["swordsman", "tank"], "tier": 2, "rarity": 1, "value": 130, "weight": 3.5,
		"stats": {"end": 3, "vit": 2}, "derived": {"def": 7.0, "block": 0.1}, "desc": "A door you can carry."},
	# --- Armour -------------------------------------------------------------
	"arm_light_1": {"name": "Leather Jerkin", "kind": "armor", "slot": "armor", "classes": [], "tier": 1, "rarity": 0, "value": 35, "weight": 2.0,
		"stats": {"agi": 1}, "derived": {"def": 3.0}, "desc": "Supple leather, quiet in the brush."},
	"arm_light_2": {"name": "Ranger's Coat", "kind": "armor", "slot": "armor", "classes": [], "tier": 2, "rarity": 1, "value": 140, "weight": 2.5,
		"stats": {"agi": 3, "end": 1}, "derived": {"def": 6.0}, "desc": "Waxed against rain and remark."},
	"arm_heavy_1": {"name": "Chain Hauberk", "kind": "armor", "slot": "armor", "classes": [], "tier": 1, "rarity": 0, "value": 45, "weight": 5.0,
		"stats": {"vit": 2}, "derived": {"def": 6.0}, "desc": "Rings upon rings upon rings."},
	"arm_heavy_2": {"name": "Half-Plate", "kind": "armor", "slot": "armor", "classes": [], "tier": 2, "rarity": 1, "value": 180, "weight": 6.5,
		"stats": {"vit": 4, "end": 2}, "derived": {"def": 11.0}, "desc": "Half a plate is still a lot of plate."},
	"arm_medium_1": {"name": "Reinforced Gambeson", "kind": "armor", "slot": "armor", "classes": [], "tier": 1, "rarity": 0, "value": 40, "weight": 3.5,
		"stats": {"vit": 1, "end": 1}, "derived": {"def": 4.5}, "desc": "Quilted, layered, dependable."},
	"arm_medium_2": {"name": "Knight's Mail", "kind": "armor", "slot": "armor", "classes": [], "tier": 2, "rarity": 1, "value": 160, "weight": 4.5,
		"stats": {"vit": 3, "end": 2}, "derived": {"def": 8.5}, "desc": "The sound of it walking is its own warning."},
	"helm_1": {"name": "Leather Cap", "kind": "helmet", "slot": "helmet", "classes": [], "tier": 1, "rarity": 0, "value": 25, "weight": 1.0,
		"stats": {"vit": 1}, "derived": {"def": 1.5}, "desc": "Keeps the rain out and the pride in."},
	"helm_2": {"name": "Iron Helm", "kind": "helmet", "slot": "helmet", "classes": [], "tier": 2, "rarity": 1, "value": 110, "weight": 2.0,
		"stats": {"vit": 2, "end": 1}, "derived": {"def": 3.5}, "desc": "Hot, heavy, and worth both."},
	"glove_1": {"name": "Work Gloves", "kind": "gloves", "slot": "gloves", "classes": [], "tier": 1, "rarity": 0, "value": 20, "weight": 0.5,
		"stats": {"str": 1}, "derived": {"melee": 1.0}, "desc": "Calluses, but wearable."},
	"glove_2": {"name": "Grips of the Duelist", "kind": "gloves", "slot": "gloves", "classes": [], "tier": 2, "rarity": 1, "value": 95, "weight": 0.6,
		"stats": {"str": 2, "agi": 1}, "derived": {"melee": 2.5}, "desc": "The sword stops slipping. So do secrets."},
	"boot_1": {"name": "Trail Boots", "kind": "boots", "slot": "boots", "classes": [], "tier": 1, "rarity": 0, "value": 22, "weight": 1.0,
		"stats": {"end": 1}, "derived": {"max_stam": 6.0}, "desc": "Every mile agrees with them."},
	"boot_2": {"name": "Windstep Boots", "kind": "boots", "slot": "boots", "classes": [], "tier": 2, "rarity": 1, "value": 105, "weight": 1.0,
		"stats": {"end": 2, "agi": 2}, "derived": {"max_stam": 14.0}, "desc": "The road hurries to keep up."},
	"ring_1": {"name": "Copper Ring of Luck", "kind": "ring", "slot": "ring", "classes": [], "tier": 1, "rarity": 1, "value": 80, "weight": 0.1,
		"stats": {"luk": 3}, "derived": {"crit": 0.02}, "desc": "Tarnished, but the odds shine for it."},
	"ring_2": {"name": "Pathfinder's Ring", "kind": "ring", "slot": "ring", "classes": [], "tier": 2, "rarity": 2, "value": 220, "weight": 0.1,
		"stats": {"luk": 4, "agi": 2}, "derived": {"crit": 0.03}, "desc": "Its wearer always knows which way is somewhere."},
	"ring_warden": {"name": "Warden's Signet", "kind": "ring", "slot": "ring", "classes": [], "tier": 3, "rarity": 3, "value": 400, "weight": 0.1,
		"stats": {"str": 3, "vit": 3, "luk": 3}, "derived": {"crit": 0.04}, "desc": "Warm, like a hand that just let go."},
	"amulet_1": {"name": "Pendant of Vigor", "kind": "amulet", "slot": "amulet", "classes": [], "tier": 1, "rarity": 1, "value": 90, "weight": 0.2,
		"stats": {"vit": 3}, "derived": {"max_hp": 25.0}, "desc": "A heartbeat, steadied."},
	"amulet_2": {"name": "Sage's Locket", "kind": "amulet", "slot": "amulet", "classes": [], "tier": 2, "rarity": 2, "value": 240, "weight": 0.2,
		"stats": {"int": 4, "mag": 3}, "derived": {"max_mp": 30.0}, "desc": "It hums when a thought arrives."},
	"amulet_warden": {"name": "Ember of the Warden", "kind": "amulet", "slot": "amulet", "classes": [], "tier": 3, "rarity": 4, "value": 800, "weight": 0.2,
		"stats": {"str": 4, "vit": 4, "mag": 4, "luk": 4}, "derived": {"max_hp": 40.0, "max_mp": 30.0, "crit": 0.05}, "desc": "The last coal of a great fire. It has not agreed to die."},
	# --- Consumables --------------------------------------------------------
	"potion_health_s": {"name": "Small Health Potion", "kind": "consumable", "slot": "", "classes": [], "tier": 1, "rarity": 0, "value": 12, "weight": 0.3,
		"stats": {}, "derived": {}, "heal": {"hp": 60.0}, "desc": "Cherry-red and hopeful."},
	"potion_health_m": {"name": "Health Potion", "kind": "consumable", "slot": "", "classes": [], "tier": 2, "rarity": 1, "value": 30, "weight": 0.4,
		"stats": {}, "derived": {}, "heal": {"hp": 140.0}, "desc": "Bottled second chances."},
	"potion_mana_s": {"name": "Small Mana Potion", "kind": "consumable", "slot": "", "classes": [], "tier": 1, "rarity": 0, "value": 14, "weight": 0.3,
		"stats": {}, "derived": {}, "heal": {"mp": 50.0}, "desc": "Tastes like a thought you almost had."},
	"potion_mana_m": {"name": "Mana Potion", "kind": "consumable", "slot": "", "classes": [], "tier": 2, "rarity": 1, "value": 34, "weight": 0.4,
		"stats": {}, "derived": {}, "heal": {"mp": 120.0}, "desc": "Lightning, politely bottled."},
	"food_bread": {"name": "Hearth Bread", "kind": "consumable", "slot": "", "classes": [], "tier": 1, "rarity": 0, "value": 6, "weight": 0.3,
		"stats": {}, "derived": {}, "heal": {"stam": 60.0, "hp": 15.0}, "desc": "Baked like someone worries about you."},
	"food_fish": {"name": "Grilled Isle Fish", "kind": "consumable", "slot": "", "classes": [], "tier": 1, "rarity": 0, "value": 9, "weight": 0.3,
		"stats": {}, "derived": {}, "heal": {"stam": 90.0, "hp": 30.0}, "desc": "Crisp skin, flaky heart."},
	# --- Materials & quest items -------------------------------------------
	"mat_iron_ore": {"name": "Iron Ore", "kind": "material", "slot": "", "classes": [], "tier": 1, "rarity": 0, "value": 8, "weight": 1.0,
		"stats": {}, "derived": {}, "desc": "Raw iron, pulled from the island's bones."},
	"mat_herb": {"name": "Sunleaf Herb", "kind": "material", "slot": "", "classes": [], "tier": 1, "rarity": 0, "value": 5, "weight": 0.1,
		"stats": {}, "derived": {}, "desc": "Smells like tea and good decisions."},
	"mat_fish": {"name": "Fresh Catch", "kind": "material", "slot": "", "classes": [], "tier": 1, "rarity": 0, "value": 4, "weight": 0.4,
		"stats": {}, "derived": {}, "desc": "Still arguing about being caught."},
	"mat_wolf_pelt": {"name": "Wolf Pelt", "kind": "material", "slot": "", "classes": [], "tier": 1, "rarity": 0, "value": 7, "weight": 0.6,
		"stats": {}, "derived": {}, "desc": "Thick grey fur. The farmer will want proof."},
	"mat_bone": {"name": "Old Bone", "kind": "material", "slot": "", "classes": [], "tier": 1, "rarity": 0, "value": 4, "weight": 0.5,
		"stats": {}, "derived": {}, "desc": "It rattles when no one shakes it."},
	"mat_shipment_crate": {"name": "Shipment Crate", "kind": "quest", "slot": "", "classes": [], "tier": 1, "rarity": 1, "value": 0, "weight": 2.0,
		"stats": {}, "derived": {}, "desc": "Borin's lost cargo. Return it to Oakheart."},
	"mat_relic": {"name": "Relic of the Isle", "kind": "quest", "slot": "", "classes": [], "tier": 1, "rarity": 3, "value": 0, "weight": 1.0,
		"stats": {}, "derived": {}, "desc": "Older than the village. Older, perhaps, than the tide."},
	"mat_warden_core": {"name": "Wardstone Core", "kind": "quest", "slot": "", "classes": [], "tier": 1, "rarity": 4, "value": 0, "weight": 1.5,
		"stats": {}, "derived": {}, "desc": "The cold heart of the Ashen Warden."},
}

const EQUIP_SLOTS: Array = ["weapon", "offhand", "helmet", "armor", "gloves", "boots", "ring", "amulet"]

const STARTER_KIT: Dictionary = {
	"swordsman": {"weapon": "wpn_sword_1", "offhand": "off_shield_1", "armor": "arm_medium_1"},
	"archer": {"weapon": "wpn_bow_1", "offhand": "", "armor": "arm_light_1"},
	"assassin": {"weapon": "wpn_daggers_1", "offhand": "", "armor": "arm_light_1"},
	"mage": {"weapon": "wpn_staff_1", "offhand": "", "armor": "arm_light_1"},
	"tank": {"weapon": "wpn_mace_1", "offhand": "off_shield_1", "armor": "arm_heavy_1"},
	"healer": {"weapon": "wpn_holystaff_1", "offhand": "", "armor": "arm_light_1"},
}

# ---------------------------------------------------------------------------
# Enemies. ai: melee_pack / melee / ranged_kite / heavy / boss.
# loot: list of {id, chance, min, max}. gold: [min, max].
# ---------------------------------------------------------------------------
const ENEMIES: Dictionary = {
	"wolf": {"name": "Grey Wolf", "level": 1, "max_hp": 45.0, "melee": 7.0, "magic": 0.0, "def": 1.0,
		"speed": 5.2, "aggro_range": 11.0, "attack_range": 1.9, "attack_time": 1.3,
		"xp": 18, "gold": [2, 6], "ai": "melee_pack", "color": Color(0.5, 0.47, 0.44), "size": 0.85,
		"loot": [{"id": "mat_wolf_pelt", "chance": 0.4, "min": 1, "max": 1}]},
	"bandit": {"name": "Bandit", "level": 3, "max_hp": 85.0, "melee": 11.0, "magic": 0.0, "def": 3.0,
		"speed": 4.6, "aggro_range": 12.0, "attack_range": 2.0, "attack_time": 1.5,
		"xp": 30, "gold": [6, 14], "ai": "melee", "color": Color(0.55, 0.24, 0.22), "size": 1.0,
		"loot": [{"id": "potion_health_s", "chance": 0.2, "min": 1, "max": 1}, {"id": "food_bread", "chance": 0.15, "min": 1, "max": 1}]},
	"bandit_archer": {"name": "Bandit Archer", "level": 3, "max_hp": 62.0, "melee": 10.0, "magic": 0.0, "def": 1.0,
		"speed": 4.4, "aggro_range": 16.0, "attack_range": 12.0, "attack_time": 2.0,
		"xp": 30, "gold": [6, 14], "ai": "ranged_kite", "color": Color(0.3, 0.42, 0.28), "size": 1.0,
		"loot": [{"id": "potion_mana_s", "chance": 0.15, "min": 1, "max": 1}]},
	"skeleton": {"name": "Risen Skeleton", "level": 5, "max_hp": 115.0, "melee": 14.0, "magic": 0.0, "def": 4.0,
		"speed": 4.2, "aggro_range": 12.0, "attack_range": 2.0, "attack_time": 1.6,
		"xp": 40, "gold": [8, 18], "ai": "melee", "color": Color(0.88, 0.86, 0.78), "size": 1.0,
		"loot": [{"id": "mat_bone", "chance": 0.35, "min": 1, "max": 1}]},
	"skeleton_guardian": {"name": "Ruins Guardian", "level": 7, "max_hp": 330.0, "melee": 20.0, "magic": 0.0, "def": 8.0,
		"speed": 4.0, "aggro_range": 13.0, "attack_range": 2.6, "attack_time": 1.9,
		"xp": 150, "gold": [40, 60], "ai": "heavy", "color": Color(0.7, 0.85, 0.72), "size": 1.45,
		"loot": [{"id": "ring_warden", "chance": 0.25, "min": 1, "max": 1}, {"id": "mat_bone", "chance": 1.0, "min": 1, "max": 2}]},
	"ashen_warden": {"name": "The Ashen Warden", "level": 12, "max_hp": 950.0, "melee": 26.0, "magic": 18.0, "def": 10.0,
		"speed": 4.4, "aggro_range": 16.0, "attack_range": 3.2, "attack_time": 2.1,
		"xp": 600, "gold": [200, 300], "ai": "boss", "color": Color(0.22, 0.18, 0.2), "size": 1.9,
		"loot": [{"id": "amulet_warden", "chance": 1.0, "min": 1, "max": 1}, {"id": "mat_warden_core", "chance": 1.0, "min": 1, "max": 1}]},
}

# ---------------------------------------------------------------------------
# Landmarks on the island. Positions in world metres (origin = island centre).
# The world sheet is 5120 x 5120 m; land is roughly a 2.2 km radius => ~15 km2.
# ---------------------------------------------------------------------------
const WORLD_HALF: float = 2560.0
const ISLAND_RADIUS: float = 2185.0   # base land radius; noise adds +-220 m

const LANDMARKS: Dictionary = {
	"oakheart": {"name": "Oakheart Village", "pos": Vector2(0.0, 1560.0), "radius": 130.0,
		"desc": "A tight knot of hearths on the southern bay."},
	"farm": {"name": "Sunfield Farm", "pos": Vector2(-300.0, 1400.0), "radius": 90.0,
		"desc": "Wheat, fences and worry about wolves."},
	"dock": {"name": "Fisher's Rest", "pos": Vector2(430.0, 1650.0), "radius": 70.0,
		"desc": "A creaky pier with excellent views."},
	"bandit_camp": {"name": "Bandit Camp", "pos": Vector2(-1350.0, 300.0), "radius": 110.0,
		"desc": "Smoke, stolen crates and poor life choices."},
	"sunken_ruins": {"name": "Sunken Ruins", "pos": Vector2(-150.0, -250.0), "radius": 150.0,
		"desc": "Pillars older than the village, humming faintly."},
	"lake": {"name": "Mirror Lake", "pos": Vector2(950.0, -150.0), "radius": 190.0,
		"desc": "Still water holding up the sky."},
	"lighthouse": {"name": "Grey Lighthouse", "pos": Vector2(1450.0, -1050.0), "radius": 80.0,
		"desc": "Dark since the last keeper left."},
	"watcher_peak": {"name": "Watcher's Peak", "pos": Vector2(-350.0, -1750.0), "radius": 160.0,
		"desc": "The mountain watches back."},
}

const LANDMARK_IDS: Array = ["oakheart", "farm", "dock", "bandit_camp", "sunken_ruins", "lake", "lighthouse", "watcher_peak"]

# Fast-travel waystones. pos = where the stone stands.
const WAYSTONES: Dictionary = {
	"ws_village": {"name": "Oakheart Waystone", "pos": Vector2(30.0, 1500.0)},
	"ws_dock": {"name": "Bay Waystone", "pos": Vector2(400.0, 1610.0)},
	"ws_ruins": {"name": "Ruins Waystone", "pos": Vector2(-120.0, -80.0)},
	"ws_camp": {"name": "Forest Waystone", "pos": Vector2(-1250.0, 380.0)},
	"ws_peak": {"name": "Peak Trail Waystone", "pos": Vector2(-330.0, -1520.0)},
	"ws_lighthouse": {"name": "Cape Waystone", "pos": Vector2(1380.0, -980.0)},
}

# Dirt roads between landmarks: list of [Vector2 a, Vector2 b] segments.
const ROADS: Array = [
	[Vector2(0.0, 1500.0), Vector2(-150.0, -80.0)],
	[Vector2(-150.0, -80.0), Vector2(-1250.0, 380.0)],
	[Vector2(0.0, 1560.0), Vector2(-300.0, 1400.0)],
	[Vector2(0.0, 1560.0), Vector2(400.0, 1610.0)],
	[Vector2(-150.0, -80.0), Vector2(-330.0, -1520.0)],
	[Vector2(400.0, 1610.0), Vector2(1380.0, -980.0)],
]

const VILLAGE_SPAWN: Vector2 = Vector2(6.0, 1545.0)

# ---------------------------------------------------------------------------
# NPCs. home is absolute world position. services list shop/dialogue services.
# ---------------------------------------------------------------------------
const NPCS: Dictionary = {
	"maren": {"name": "Elder Maren", "role": "Village Elder", "home": Vector2(-20.0, 1530.0), "wander": 6.0,
		"tunic": Color(0.55, 0.45, 0.7), "hair": Color(0.9, 0.9, 0.92), "skin": Color(0.86, 0.72, 0.6),
		"quests": ["q_wake", "q_wolves", "q_relic", "q_warden", "s_atlas"],
		"greeting": "The tide brought you to Ashen Isle, traveller. Perhaps it meant to."},
	"borin": {"name": "Borin", "role": "Merchant", "home": Vector2(35.0, 1575.0), "wander": 3.0,
		"tunic": Color(0.7, 0.55, 0.3), "hair": Color(0.35, 0.25, 0.15), "skin": Color(0.8, 0.65, 0.52),
		"service": "shop", "stock": ["potion_health_s", "potion_mana_s", "food_bread", "wpn_sword_1", "wpn_bow_1", "wpn_daggers_1", "wpn_staff_1", "wpn_mace_1", "wpn_holystaff_1", "arm_light_1", "arm_medium_1", "arm_heavy_1", "helm_1", "glove_1", "boot_1"],
		"quests": ["q_shipment"],
		"greeting": "Borin's Goods! If it fit in a crate, I sell it. If it didn't, I sell the crate."},
	"ketta": {"name": "Ketta", "role": "Blacksmith", "home": Vector2(-70.0, 1585.0), "wander": 2.0,
		"tunic": Color(0.4, 0.28, 0.22), "hair": Color(0.2, 0.14, 0.1), "skin": Color(0.78, 0.62, 0.5),
		"service": "smith", "stock": ["wpn_sword_2", "wpn_bow_2", "wpn_daggers_2", "wpn_staff_2", "wpn_mace_2", "wpn_holystaff_2", "off_shield_2", "arm_medium_2", "arm_heavy_2", "helm_2", "glove_2", "boot_2"],
		"quests": ["q_steel"],
		"greeting": "Steel speaks. Most people don't listen. I do."},
	"amara": {"name": "Priestess Amara", "role": "Healer", "home": Vector2(60.0, 1535.0), "wander": 3.0,
		"tunic": Color(0.92, 0.9, 0.8), "hair": Color(0.85, 0.75, 0.45), "skin": Color(0.82, 0.68, 0.55),
		"service": "temple",
		"quests": ["s_herbs"],
		"greeting": "The light keeps a seat warm for you, always."},
	"mara": {"name": "Mara", "role": "Innkeeper", "home": Vector2(10.0, 1595.0), "wander": 4.0,
		"tunic": Color(0.72, 0.4, 0.35), "hair": Color(0.5, 0.3, 0.2), "skin": Color(0.85, 0.7, 0.58),
		"service": "inn",
		"quests": ["s_fish"],
		"greeting": "A bed, a meal, a rumour — the inn provides all three."},
	"tam": {"name": "Farmer Tam", "role": "Farmer", "home": Vector2(-290.0, 1395.0), "wander": 14.0,
		"tunic": Color(0.5, 0.55, 0.35), "hair": Color(0.6, 0.5, 0.3), "skin": Color(0.8, 0.66, 0.5),
		"quests": [],
		"greeting": "Wolves in the fold again. I count sheep at night; the count keeps changing."},
	"finn": {"name": "Old Finn", "role": "Fisherman", "home": Vector2(440.0, 1645.0), "wander": 5.0,
		"tunic": Color(0.35, 0.45, 0.6), "hair": Color(0.75, 0.75, 0.72), "skin": Color(0.76, 0.62, 0.5),
		"quests": [],
		"greeting": "Fish don't tell lies. That's why I prefer them to people."},
	"aldric": {"name": "Captain Aldric", "role": "Guard Captain", "home": Vector2(-40.0, 1512.0), "wander": 8.0,
		"tunic": Color(0.35, 0.4, 0.5), "hair": Color(0.3, 0.22, 0.15), "skin": Color(0.79, 0.64, 0.52),
		"service": "trainer",
		"quests": ["s_justice"],
		"greeting": "Keep your blade sharp and your sharper opinions sheathed."},
	"vill_odin": {"name": "Odin the Younger", "role": "Villager", "home": Vector2(20.0, 1520.0), "wander": 18.0,
		"tunic": Color(0.6, 0.6, 0.5), "hair": Color(0.55, 0.4, 0.25), "skin": Color(0.84, 0.7, 0.58),
		"quests": [],
		"greeting": "They say the ruins hum at night. I say good night to the ruins, politely."},
	"vill_sigrid": {"name": "Sigrid", "role": "Villager", "home": Vector2(-55.0, 1560.0), "wander": 16.0,
		"tunic": Color(0.65, 0.5, 0.55), "hair": Color(0.75, 0.6, 0.35), "skin": Color(0.86, 0.72, 0.6),
		"quests": [],
		"greeting": "Ketta's hammer is our clock. Breakfast, work, supper, sleep, in that order."},
	"vill_leif": {"name": "Leif", "role": "Villager", "home": Vector2(45.0, 1545.0), "wander": 20.0,
		"tunic": Color(0.45, 0.55, 0.45), "hair": Color(0.25, 0.2, 0.15), "skin": Color(0.8, 0.67, 0.55),
		"quests": [],
		"greeting": "I saw a light on the peak last week. A light with opinions."},
}

# ---------------------------------------------------------------------------
# Quests. objective types: talk, kill, gather, collect, discover, upgrade_weapon.
# Objectives are shown together; a quest is turn-in ready when all are complete.
# ---------------------------------------------------------------------------
const QUESTS: Dictionary = {
	"q_wake": {"name": "Wake of the Tide", "giver": "maren", "turnin": "maren", "main": true, "prereq": "", "require_level": 1,
		"desc": "You washed ashore with nothing. Elder Maren is waiting by the well in Oakheart.",
		"objectives": [{"type": "talk", "target": "maren", "count": 1, "text": "Speak with Elder Maren in Oakheart"}],
		"rewards": {"xp": 40, "gold": 10, "items": [{"id": "potion_health_s", "count": 2}], "title": ""}},
	"q_wolves": {"name": "Wolves at the Fold", "giver": "maren", "turnin": "maren", "main": true, "prereq": "q_wake", "require_level": 1,
		"desc": "Grey wolves have been raiding Farmer Tam's flocks. Thin the pack on the grasslands between the village and the farm.",
		"objectives": [{"type": "kill", "target": "wolf", "count": 5, "text": "Slay Grey Wolves"}],
		"rewards": {"xp": 120, "gold": 25, "items": [{"id": "potion_health_s", "count": 2}], "title": "Wolf Slayer"}},
	"q_shipment": {"name": "The Lost Shipment", "giver": "borin", "turnin": "borin", "main": true, "prereq": "q_wolves", "require_level": 2,
		"desc": "Borin's supply wagon never arrived. Follow the western road to the bandit camp, teach it manners, and recover the crate.",
		"objectives": [
			{"type": "kill", "target": "bandit", "count": 3, "text": "Defeat bandits"},
			{"type": "collect", "target": "mat_shipment_crate", "count": 1, "text": "Recover the Shipment Crate (camp treasure chest)"}],
		"rewards": {"xp": 200, "gold": 60, "items": [{"id": "ring_1", "count": 1}], "title": ""}},
	"q_relic": {"name": "Relic of the Isle", "giver": "maren", "turnin": "maren", "main": true, "prereq": "q_shipment", "require_level": 4,
		"desc": "The Sunken Ruins hold a relic of the isle — and its guardian. Follow the north road and bring the relic home.",
		"objectives": [
			{"type": "kill", "target": "skeleton_guardian", "count": 1, "text": "Defeat the Ruins Guardian"},
			{"type": "collect", "target": "mat_relic", "count": 1, "text": "Take the Relic from the ruins altar"}],
		"rewards": {"xp": 350, "gold": 120, "items": [{"id": "amulet_1", "count": 1}], "title": "Relic Bearer"}},
	"q_steel": {"name": "Steel for the Storm", "giver": "ketta", "turnin": "ketta", "main": true, "prereq": "q_relic", "require_level": 5,
		"desc": "Ketta can reforge your weapon for what waits on the peak. Bring iron ore from the mountain rocks and have her upgrade your weapon.",
		"objectives": [
			{"type": "gather", "target": "mat_iron_ore", "count": 3, "text": "Mine Iron Ore from rocky outcrops"},
			{"type": "upgrade_weapon", "target": "any", "count": 1, "text": "Have Ketta upgrade your weapon (Smith service)"}],
		"rewards": {"xp": 250, "gold": 80, "items": [], "title": ""}},
	"q_warden": {"name": "The Ashen Warden", "giver": "maren", "turnin": "maren", "main": true, "prereq": "q_steel", "require_level": 6,
		"desc": "The lights on Watcher's Peak have a name. Climb the northern trail and end the Ashen Warden's watch. Return to Maren.",
		"objectives": [
			{"type": "discover", "target": "watcher_peak", "count": 1, "text": "Reach Watcher's Peak"},
			{"type": "kill", "target": "ashen_warden", "count": 1, "text": "Defeat the Ashen Warden"}],
		"rewards": {"xp": 800, "gold": 300, "items": [], "title": "Warden's Bane"}},
	"s_herbs": {"name": "Herbal Remedy", "giver": "amara", "turnin": "amara", "main": false, "prereq": "q_wake", "require_level": 1,
		"desc": "Priestess Amara is low on sunleaf. Golden-flowered herbs grow in the grasslands and forest edges.",
		"objectives": [{"type": "gather", "target": "mat_herb", "count": 5, "text": "Gather Sunleaf Herbs"}],
		"rewards": {"xp": 80, "gold": 20, "items": [{"id": "potion_health_m", "count": 1}], "title": ""}},
	"s_fish": {"name": "Fish Supper", "giver": "mara", "turnin": "mara", "main": false, "prereq": "q_wake", "require_level": 1,
		"desc": "The inn's special is fish, and the inn is out of fish. Old Finn's pier and Mirror Lake are good spots.",
		"objectives": [{"type": "gather", "target": "mat_fish", "count": 3, "text": "Catch fish at the pier or lakeshore"}],
		"rewards": {"xp": 60, "gold": 15, "items": [{"id": "food_fish", "count": 2}], "title": ""}},
	"s_justice": {"name": "Bandit Justice", "giver": "aldric", "turnin": "aldric", "main": false, "prereq": "q_wolves", "require_level": 2,
		"desc": "Captain Aldric wants the western road safe again. The camp west of the ruins holds more than its share of bandits.",
		"objectives": [{"type": "kill", "target": "bandit", "count": 6, "text": "Defeat bandits (anywhere on the isle)"}],
		"rewards": {"xp": 180, "gold": 50, "items": [], "title": "Oakheart's Shield"}},
	"s_atlas": {"name": "Cartographer's Dream", "giver": "maren", "turnin": "maren", "main": false, "prereq": "q_wake", "require_level": 1,
		"desc": "Maren is making a map of the isle from stories. Walk to the four great landmarks so her map can be true.",
		"objectives": [
			{"type": "discover", "target": "sunken_ruins", "count": 1, "text": "Discover the Sunken Ruins"},
			{"type": "discover", "target": "bandit_camp", "count": 1, "text": "Discover the Bandit Camp"},
			{"type": "discover", "target": "watcher_peak", "count": 1, "text": "Discover Watcher's Peak"},
			{"type": "discover", "target": "lighthouse", "count": 1, "text": "Discover the Grey Lighthouse"}],
		"rewards": {"xp": 150, "gold": 40, "items": [{"id": "ring_2", "count": 1}], "title": "Isle Explorer"}},
}

# Titles granted outside quests (achievement counters on the player).
const KILL_TITLES: Array = [
	{"stat": "kills_wolf", "count": 10, "title": "Wolf Slayer"},
	{"stat": "kills_skeleton", "count": 10, "title": "Bone Breaker"},
	{"stat": "kills_bandit", "count": 12, "title": "Road Warden"},
]

const TITLE_NONE_FLAVOR: String = "You should train harder"

# Rumours offered by villagers/inn (flavour + hints).
const RUMOURS: Array = [
	"They say the ruins hum at night. Bring a blunt object. Or a scholar.",
	"Iron for Ketta's forge shows up in the rocky outcrops up the mountain trail.",
	"The waystones woke when you washed ashore. Step close to one and listen.",
	"Wolves fear fire and confident walking. In that order.",
	"The lighthouse keeper left in a hurry. The lamp still wants lighting.",
	"Mirror Lake is clear enough to count your regrets. I counted three.",
	"Bandits took Borin's whole wagon. The crate is in their biggest tent, doubtless.",
	"The Warden on the peak was once the isle's protector. Something soured.",
]

# ---------------------------------------------------------------------------
# Small helper lookups (kept here so both game code and tests share them).
# ---------------------------------------------------------------------------
static func attr_name(attr_id: String) -> String:
	return ATTR_NAMES.get(attr_id, attr_id.to_upper())

static func grade_for(value: int) -> Dictionary:
	for band in GRADE_BANDS:
		if value >= int(band["min"]):
			return band
	return GRADE_BANDS[GRADE_BANDS.size() - 1]

static func rarity_color(rarity: int) -> Color:
	if rarity < 0 or rarity >= RARITY_COLORS.size():
		return RARITY_COLORS[0]
	return RARITY_COLORS[rarity]

static func item_name(item_id: String) -> String:
	var item: Dictionary = ITEMS.get(item_id, {})
	return item.get("name", item_id)

static func class_name_of(class_id: String) -> String:
	var cls: Dictionary = CLASSES.get(class_id, {})
	return cls.get("name", "None")

static func weapon_kind_item(class_id: String, tier: int) -> String:
	## Returns the weapon item id for a class at a tier, or "" if none.
	var cls: Dictionary = CLASSES.get(class_id, {})
	if cls.is_empty():
		return ""
	var kind: String = cls.get("weapon_kind", "")
	for item_id in ITEMS:
		var item: Dictionary = ITEMS[item_id]
		if item.get("slot", "") == "weapon" and item.get("tier", 0) == tier:
			var allowed: Array = item.get("classes", [])
			if allowed.has(class_id):
				return item_id
	return ""

static func armor_kind_item(class_id: String, tier: int) -> String:
	var cls: Dictionary = CLASSES.get(class_id, {})
	if cls.is_empty():
		return ""
	var armor_kind: String = cls.get("armor_kind", "")
	var wanted: String = "arm_%s_%d" % [armor_kind, tier]
	if ITEMS.has(wanted):
		return wanted
	return ""

static func items_for_class_shop(class_id: String) -> Array:
	## Tier-2 weapon + armour the smith can sell to this class.
	var out: Array = []
	var w: String = weapon_kind_item(class_id, 2)
	if w != "":
		out.append(w)
	var a: String = armor_kind_item(class_id, 2)
	if a != "":
		out.append(a)
	return out

static func style_title(attrs: Dictionary) -> String:
	## Deterministic epithet from the two highest attributes.
	var total: int = 0
	for a in ATTRS:
		total += int(attrs.get(a, 0))
	if total < 56:
		return "Unproven Traveler"
	var order: Array = ["int", "str", "agi", "mag", "luk", "vit", "end"]
	var ranked: Array = order.duplicate()
	ranked.sort_custom(func(a, b) -> bool:
		var va: int = int(attrs.get(a, 0))
		var vb: int = int(attrs.get(b, 0))
		if va == vb:
			return order.find(a) < order.find(b)
		return va > vb)
	# The reference sheet shows INT 19 + LUK 21 as "Meticulous Strategist":
	# intellect within 4 points of the top value takes the primary seat.
	var top_value: int = int(attrs.get(ranked[0], 0))
	var primary: String = ranked[0]
	if int(attrs.get("int", 0)) >= 15 and int(attrs.get("int", 0)) >= top_value - 4:
		primary = "int"
	var secondary: String = ""
	for candidate in ranked:
		if candidate != primary:
			secondary = candidate
			break
	match primary:
		"int":
			if secondary == "luk":
				return "Meticulous Strategist"
			if secondary == "mag":
				return "Arcane Scholar"
			return "Quiet Schemer"
		"str":
			if secondary == "vit":
				return "Fierce Vanguard"
			if secondary == "end":
				return "Relentless Berserker"
			return "Stalwart Bruiser"
		"agi":
			if secondary == "luk":
				return "Swift Shadow"
			if secondary == "str":
				return "Blade Dancer"
			return "Fleet Foot"
		"vit":
			if secondary == "str":
				return "Unyielding Bulwark"
			if secondary == "end":
				return "Unshakeable Mountain"
			return "Sturdy Soul"
		"end":
			if secondary == "vit":
				return "Tireless Marathoner"
			if secondary == "str":
				return "Iron Warden"
			return "Steady Worker"
		"mag":
			if secondary == "int":
				return "Arcane Prodigy"
			if secondary == "agi":
				return "Storm Caller"
			return "Mana Touched"
		"luk":
			if secondary == "agi":
				return "Fortune's Favorite"
			if secondary == "int":
				return "Serendipitous Rogue"
			return "Charmed One"
	return "Unproven Traveler"
