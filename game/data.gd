extends RefCounted
## Spells, foes and rounds. Tune balance here.

# Slots: 0 bolt, 1 blast, 2 movement, 3 ward.
const SLOT_NAMES := ["Bolt", "Blast", "Step", "Ward"]
const MAX_LEVEL := 3

const SPELLS := {
	"ember": {"slot": 0, "name": "Ember Dart", "color": Color(1.0, 0.55, 0.2), "cd": 1.3, "dmg": 9.0, "kb": 430.0, "speed": 540.0, "range": 520.0, "r": 10.0, "desc": "A fiery dart with a solid shove."},
	"rime": {"slot": 0, "name": "Rime Shard", "color": Color(0.55, 0.85, 1.0), "cd": 1.25, "dmg": 8.0, "kb": 280.0, "speed": 620.0, "range": 520.0, "r": 9.0, "desc": "Slows whatever it hits for two seconds."},
	"sickle": {"slot": 0, "name": "Moon Sickle", "color": Color(0.85, 0.8, 1.0), "cd": 2.0, "dmg": 9.0, "kb": 360.0, "speed": 470.0, "range": 300.0, "r": 14.0, "desc": "Flies out in a curve, passes through foes and comes back."},
	"spark": {"slot": 0, "name": "Storm Needle", "color": Color(1.0, 0.95, 0.4), "cd": 0.9, "dmg": 6.0, "kb": 300.0, "speed": 980.0, "range": 560.0, "r": 7.0, "desc": "Very fast and quick to recast."},

	"quake": {"slot": 1, "name": "Quake Ring", "color": Color(0.85, 0.65, 0.35), "cd": 6.0, "dmg": 10.0, "kb": 700.0, "range": 190.0, "desc": "A wide cone of force in front of you that blasts everything in it away."},
	"star": {"slot": 1, "name": "Falling Star", "color": Color(1.0, 0.4, 0.3), "cd": 7.0, "dmg": 24.0, "kb": 760.0, "speed": 480.0, "range": 520.0, "r": 15.0, "desc": "A fireball that flies straight ahead and explodes on the first foe it hits."},
	"briar": {"slot": 1, "name": "Briar Snare", "color": Color(0.45, 0.85, 0.4), "cd": 8.0, "dmg": 7.0, "kb": 0.0, "speed": 520.0, "range": 400.0, "r": 11.0, "desc": "A thorn seed. Where it hits, or runs out of range, a patch grows that holds foes nearly still and scratches them."},
	"gale": {"slot": 1, "name": "Gale Fan", "color": Color(0.75, 1.0, 0.95), "cd": 5.0, "dmg": 4.0, "kb": 320.0, "speed": 560.0, "range": 300.0, "r": 11.0, "desc": "Five gusts in a wide fan. Great near the edge."},

	"blink": {"slot": 2, "name": "Blink", "color": Color(0.8, 0.55, 1.0), "cd": 6.0, "dmg": 0.0, "kb": 0.0, "range": 230.0, "desc": "Teleport a short way, even out of the lava."},
	"rush": {"slot": 2, "name": "Cinder Rush", "color": Color(1.0, 0.65, 0.3), "cd": 5.0, "dmg": 10.0, "kb": 520.0, "range": 250.0, "desc": "Charge forward and ram everything in the way."},
	"tether": {"slot": 2, "name": "Tether", "color": Color(0.4, 1.0, 0.75), "cd": 5.0, "dmg": 5.0, "kb": 620.0, "speed": 800.0, "range": 380.0, "r": 10.0, "desc": "A hook that yanks its target toward you."},

	"mirror": {"slot": 3, "name": "Mirror Ward", "color": Color(0.7, 0.9, 1.0), "cd": 8.0, "dmg": 0.0, "kb": 0.0, "range": 1.0, "desc": "Briefly reflects incoming spells."},
	"stone": {"slot": 3, "name": "Stone Skin", "color": Color(0.7, 0.7, 0.75), "cd": 11.0, "dmg": 0.0, "kb": 0.0, "range": 1.0, "desc": "Briefly cannot be shoved and takes half damage."},
	"mend": {"slot": 3, "name": "Kindle Mend", "color": Color(1.0, 0.75, 0.85), "cd": 12.0, "dmg": 20.0, "kb": 0.0, "range": 170.0, "desc": "Heals you and nearby allies."},
}

const WIZARD_HP := 100.0
const TEAM_NAMES := ["You", "Wren", "Bram"]
const TEAM_COLORS := [Color(0.3, 0.6, 1.0), Color(0.35, 0.85, 0.45), Color(1.0, 0.75, 0.25)]

const FOES := {
	"imp": {"name": "Cinder Imp", "hp": 20.0, "speed": 145.0, "r": 13.0, "resist": 0.0},
	"spitter": {"name": "Ash Spitter", "hp": 32.0, "speed": 95.0, "r": 17.0, "resist": 0.1},
	"brute": {"name": "Slag Brute", "hp": 80.0, "speed": 72.0, "r": 27.0, "resist": 0.5},
	"dummy": {"name": "Training Dummy", "hp": 300.0, "speed": 0.0, "r": 22.0, "resist": 0.0},
	"warden": {"name": "Magma Warden", "hp": 460.0, "speed": 58.0, "r": 46.0, "resist": 0.85},
}

# "rivals": computer wizards. "level": their spell level. "skill": 0..1 aim and reactions.
const ROUNDS := [
	{"name": "Imp Scramble", "foes": {"imp": 6}},
	{"name": "First Rivals", "rivals": 2, "level": 1, "skill": 0.25},
	{"name": "Ash and Embers", "foes": {"imp": 6, "spitter": 3}},
	{"name": "The Trio", "rivals": 3, "level": 1, "skill": 0.45},
	{"name": "Magma Warden", "foes": {"warden": 1, "imp": 4}, "boss": true},
	{"name": "Heavy Footsteps", "foes": {"brute": 3, "spitter": 3}},
	{"name": "Old Grudges", "rivals": 3, "level": 2, "skill": 0.65},
	{"name": "The Swarm", "foes": {"imp": 10, "brute": 2, "spitter": 3}},
	{"name": "The Ashen Archmage", "rivals": 2, "level": 2, "skill": 0.75, "archmage": true, "boss": true},
]


static func empty_loadout() -> Dictionary:
	return {"spells": ["", "", "", ""], "levels": [0, 0, 0, 0]}


static func spells_in(slot: int) -> Array:
	var out: Array = []
	for id in SPELLS:
		if SPELLS[id].slot == slot:
			out.append(id)
	return out


## Three spell offers for a loadout. An offer is {"id", "slot", "level", "kind": new|up|swap}.
static func offers(loadout: Dictionary, rng: RandomNumberGenerator) -> Array:
	var pool: Array = []
	var first: bool = loadout.spells[0] == ""
	for slot in 4:
		if first and slot != 0:
			continue
		var have: String = loadout.spells[slot]
		var lv: int = loadout.levels[slot]
		if have != "" and lv < MAX_LEVEL:
			pool.append({"id": have, "slot": slot, "level": lv + 1, "kind": "up", "w": 3.0})
		for id in spells_in(slot):
			if id != have:
				var kind := "new" if have == "" else "swap"
				pool.append({"id": id, "slot": slot, "level": maxi(1, lv), "kind": kind, "w": 4.0 if have == "" else 0.6})
	var out: Array = []
	while out.size() < 3 and not pool.is_empty():
		var total := 0.0
		for o in pool:
			total += o.w
		var roll := rng.randf() * total
		var pick: Dictionary = pool[pool.size() - 1]
		for o in pool:
			roll -= o.w
			if roll <= 0.0:
				pick = o
				break
		out.append(pick)
		pool.erase(pick)
		# Offer different slots when possible, so there is a real choice.
		if not first:
			var other: Array = pool.filter(func(o): return o.slot != pick.slot)
			if other.size() >= 3 - out.size():
				pool = other
	return out


static func take(loadout: Dictionary, offer: Dictionary) -> void:
	loadout.spells[offer.slot] = offer.id
	loadout.levels[offer.slot] = offer.level
