extends RefCounted
## Static game data: heroes, enemies, levels and upgrades.

const CLASSES := {
	"swordsman": {
		"name": "Swordsman", "color": Color(0.4, 0.8, 1.0), "weapon": "sword",
		"hp": 155.0, "speed": 235.0, "armor": 2, "damage": 30.0, "cooldown": 0.66,
		"range": 135.0, "pierce": 0,
		"ability": "Whirlwind", "ability_cd": 7.0,
		"desc": "Tough melee fighter. Slashes nearby foes in a wide arc.",
		"ability_desc": "Whirlwind: spin and hit everything around you.",
	},
	"shooter": {
		"name": "Shooter", "color": Color(1.0, 0.85, 0.35), "weapon": "longbow",
		"hp": 95.0, "speed": 250.0, "armor": 0, "damage": 15.0, "cooldown": 0.42,
		"range": 540.0, "pierce": 0,
		"ability": "Arrow Rain", "ability_cd": 8.0,
		"desc": "Nimble bow wielder. Rapidly looses arrows at the closest enemy.",
		"ability_desc": "Arrow Rain: a hail of arrows on the nearest crowd.",
	},
	"sorcerer": {
		"name": "Sorcerer", "color": Color(0.8, 0.5, 1.0), "weapon": "staff",
		"hp": 85.0, "speed": 220.0, "armor": 0, "damage": 26.0, "cooldown": 1.0,
		"range": 480.0, "pierce": 0,
		"ability": "Arcane Nova", "ability_cd": 10.0,
		"desc": "Casts homing orbs that explode and hit groups of enemies.",
		"ability_desc": "Arcane Nova: a huge blast centred on you.",
	},
}

const CLASS_ORDER := ["swordsman", "shooter", "sorcerer"]

const ENEMIES := {
	"grunt": {"hp": 22.0, "speed": 95.0, "dmg": 8.0, "r": 15.0, "xp": 1, "color": Color(0.95, 0.3, 0.3), "size": 1.0, "weapon": "none", "heavy": false},
	"runner": {"hp": 12.0, "speed": 175.0, "dmg": 6.0, "r": 13.0, "xp": 1, "color": Color(1.0, 0.6, 0.2), "size": 0.85, "weapon": "none", "heavy": false},
	"thrower": {"hp": 18.0, "speed": 90.0, "dmg": 9.0, "r": 15.0, "xp": 2, "color": Color(0.45, 0.9, 0.4), "size": 1.0, "weapon": "spear", "heavy": false},
	"brute": {"hp": 120.0, "speed": 65.0, "dmg": 18.0, "r": 26.0, "xp": 5, "color": Color(0.7, 0.4, 1.0), "size": 1.75, "weapon": "club", "heavy": true},
	"bomber": {"hp": 16.0, "speed": 145.0, "dmg": 24.0, "r": 14.0, "xp": 2, "color": Color(1.0, 0.9, 0.25), "size": 0.9, "weapon": "bomb", "heavy": false},
	"boss": {"hp": 900.0, "speed": 72.0, "dmg": 28.0, "r": 44.0, "xp": 25, "color": Color(0.85, 0.12, 0.2), "size": 2.9, "weapon": "boss", "heavy": true},
}

const LEVEL_NAMES := [
	"Grassy Outskirts", "Dusty Road", "Bone Fields", "Haunted Grove", "Ember Wastes",
	"Frozen Pass", "Shadow Marsh", "Iron Fortress", "Storm Peaks", "Throne of Ink",
]
const LEVEL_WAVES := [5, 6, 6, 7, 8, 8, 9, 10, 10, 12]
const GROUNDS := [
	Color(0.13, 0.19, 0.13), Color(0.2, 0.17, 0.12), Color(0.17, 0.16, 0.15), Color(0.1, 0.14, 0.13),
	Color(0.2, 0.11, 0.09), Color(0.14, 0.17, 0.21), Color(0.11, 0.13, 0.1), Color(0.15, 0.15, 0.17),
	Color(0.12, 0.12, 0.18), Color(0.12, 0.08, 0.13),
]

# Level-up choices. An empty "classes" list means every hero can roll it; about half of each
# hero's pool is unique to that hero.
const RUN_UPGRADES := [
	# Shared
	{"id": "damage", "name": "Sharpened Strikes", "desc": "+20% damage", "max": 8, "classes": []},
	{"id": "atk_speed", "name": "Fury", "desc": "+15% attack speed", "max": 8, "classes": []},
	{"id": "vitality", "name": "Toughness", "desc": "+25 max HP and heal 25", "max": 6, "classes": []},
	{"id": "move", "name": "Swift Feet", "desc": "+10% move speed", "max": 5, "classes": []},
	{"id": "magnet", "name": "Magnet", "desc": "+40% pickup range", "max": 4, "classes": []},
	{"id": "regen", "name": "Regeneration", "desc": "+1.5 HP per second", "max": 5, "classes": []},
	{"id": "crit", "name": "Precision", "desc": "+8% chance to deal double damage", "max": 5, "classes": []},
	# Swordsman
	{"id": "wide_arc", "name": "Wide Arc", "desc": "Slashes sweep 30 degrees wider and reach 10% further", "max": 4, "classes": ["swordsman"]},
	{"id": "twin_slash", "name": "Twin Slash", "desc": "Slash in +1 more direction at once", "max": 3, "classes": ["swordsman"]},
	{"id": "shockwave", "name": "Shockwave", "desc": "Slashes send a piercing wave forward (more often per rank)", "max": 3, "classes": ["swordsman"]},
	{"id": "iron_skin", "name": "Iron Skin", "desc": "+2 armor (8% less damage taken)", "max": 5, "classes": ["swordsman"]},
	{"id": "bloodthirst", "name": "Bloodthirst", "desc": "Heal 1 HP per kill", "max": 4, "classes": ["swordsman"]},
	{"id": "thorns", "name": "Retaliate", "desc": "When hit, strike everything next to you", "max": 3, "classes": ["swordsman"]},
	{"id": "blades", "name": "Orbiting Swords", "desc": "+1 sword circling you", "max": 4, "classes": ["swordsman"]},
	{"id": "whirl_mastery", "name": "Whirlwind Mastery", "desc": "Whirlwind: -15% cooldown, +15% size", "max": 4, "classes": ["swordsman"]},
	# Shooter (bow)
	{"id": "multishot", "name": "Split Arrows", "desc": "+1 arrow per shot", "max": 4, "classes": ["shooter"]},
	{"id": "pierce", "name": "Piercing Arrows", "desc": "Arrows pass through +1 enemy", "max": 4, "classes": ["shooter"]},
	{"id": "longbow", "name": "Longbow", "desc": "+15% range and arrow speed", "max": 3, "classes": ["shooter"]},
	{"id": "fire_arrows", "name": "Fire Arrows", "desc": "Arrows burst into flame on impact (bigger per rank)", "max": 3, "classes": ["shooter"]},
	{"id": "poison", "name": "Poison Tips", "desc": "Arrows poison: 30% damage per second for 3s", "max": 3, "classes": ["shooter"]},
	{"id": "hunters_mark", "name": "Hunter's Mark", "desc": "Critical hits deal +50% more damage", "max": 3, "classes": ["shooter"]},
	{"id": "evasion", "name": "Evasion", "desc": "+8% chance to dodge an attack", "max": 4, "classes": ["shooter"]},
	{"id": "rain_mastery", "name": "Volley Mastery", "desc": "Arrow Rain: -15% cooldown, +15% size", "max": 4, "classes": ["shooter"]},
	# Sorcerer
	{"id": "multicast", "name": "Multicast", "desc": "+1 orb per cast", "max": 4, "classes": ["sorcerer"]},
	{"id": "big_blast", "name": "Volatile Orbs", "desc": "+15% explosion size", "max": 5, "classes": ["sorcerer"]},
	{"id": "frost", "name": "Frost Orbs", "desc": "Explosions slow enemies (stronger per rank)", "max": 3, "classes": ["sorcerer"]},
	{"id": "lightning", "name": "Chain Lightning", "desc": "Lightning hits +1 nearby enemy every 2s", "max": 4, "classes": ["sorcerer"]},
	{"id": "wisps", "name": "Arcane Wisps", "desc": "+1 wisp orbiting you", "max": 4, "classes": ["sorcerer"]},
	{"id": "shield", "name": "Arcane Shield", "desc": "A barrier blocks one hit, recharging every 10s (faster per rank)", "max": 3, "classes": ["sorcerer"]},
	{"id": "nova_mastery", "name": "Nova Mastery", "desc": "Arcane Nova: -15% cooldown, +15% size", "max": 4, "classes": ["sorcerer"]},
]

const FALLBACK_UPGRADES := [
	{"id": "heal", "name": "Second Breath", "desc": "Heal 30% of max HP", "max": 999, "classes": []},
	{"id": "gold", "name": "Pouch of Gold", "desc": "+15 gold", "max": 999, "classes": []},
]

const PERM_UPGRADES := [
	{"id": "vitality", "name": "Vitality", "desc": "+12 max HP", "max": 10, "cost": 30, "growth": 1.45},
	{"id": "strength", "name": "Strength", "desc": "+6% damage", "max": 10, "cost": 40, "growth": 1.5},
	{"id": "haste", "name": "Haste", "desc": "+5% attack speed", "max": 8, "cost": 40, "growth": 1.5},
	{"id": "swiftness", "name": "Swiftness", "desc": "+4% move speed", "max": 5, "cost": 35, "growth": 1.5},
	{"id": "armor", "name": "Plating", "desc": "+1 armor (4% less damage taken)", "max": 5, "cost": 50, "growth": 1.6},
	{"id": "recovery", "name": "Recovery", "desc": "+0.4 HP regen per second", "max": 5, "cost": 45, "growth": 1.55},
	{"id": "magnetism", "name": "Magnetism", "desc": "+20% pickup range", "max": 5, "cost": 25, "growth": 1.45},
	{"id": "wisdom", "name": "Wisdom", "desc": "+8% XP gained (more level-ups)", "max": 5, "cost": 60, "growth": 1.6},
	{"id": "greed", "name": "Greed", "desc": "+15% gold earned", "max": 5, "cost": 50, "growth": 1.6},
	{"id": "reroll", "name": "Fortune", "desc": "+1 level-up reroll per level", "max": 3, "cost": 80, "growth": 1.8},
	{"id": "second_wind", "name": "Second Wind", "desc": "Revive once per level at 50% HP", "max": 1, "cost": 300, "growth": 1.0},
]


static func level_count() -> int:
	return LEVEL_NAMES.size()


static func level(i: int) -> Dictionary:
	return {
		"index": i,
		"name": LEVEL_NAMES[i],
		"waves": LEVEL_WAVES[i],
		"hp_mult": 1.0 + 0.38 * i,
		"dmg_mult": 1.0 + 0.18 * i,
		"levelups": 10 + i + (1 if i == LEVEL_NAMES.size() - 1 else 0),
		"gold": 40 + 30 * i,
		"spawn_interval": maxf(0.45, 1.0 - 0.05 * i),
		"ground": GROUNDS[i],
		"difficulty": i + 1,
	}


static func perm(id: String) -> Dictionary:
	for u in PERM_UPGRADES:
		if u.id == id:
			return u
	return {}
