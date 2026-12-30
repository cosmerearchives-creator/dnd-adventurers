extends RefCounted
## Progression (Great Wilds). Two things outlive an expedition: unlocked bugs (`Game.data.unlocked`,
## shared with Adventure) and abilities you have had equipped (`Game.data.abilities`), one of which a
## new expedition may start with. Relics last the expedition (`adv.relics`, two worn: `adv.worn`).
## Everything is read from what the world says has been done, so nothing can be missed.

const Data = preload("res://data.gd")
const Quests = preload("res://quests.gd")

## Which bug each great deed unlocks: a district's story, or a master's hoard in the Rootways.
const STORY_BUGS := {"vale": "fire", "honey": "crab", "thistle": "spider", "heights": "wasp"}
const HOARD_BUGS := {"deep captain": "ant", "deep brood": "plasma", "deep grub": "air", "deep tyrant": "firefly"}

## id -> name, what it does, and the deed that gives it: a `found` rare foe or an opened hoard.
const RELICS := {
	"plate": {"name": "Stag's Plate", "desc": "A fifth more health.", "from": "rare 0"},
	"tarsus": {"name": "Swift Tarsus", "desc": "Walk an eighth faster.", "from": "rare 1"},
	"fang": {"name": "Amber Fang", "desc": "Your blows land an eighth harder.", "from": "rare 2"},
	"gland": {"name": "Quick Gland", "desc": "Abilities recharge an eighth sooner.", "from": "rare 3"},
	"nectar": {"name": "Nectar Drop", "desc": "A felled foe restores a little health.", "from": "deep captain"},
	"nose": {"name": "Amber Nose", "desc": "Felled foes leave more amber.", "from": "deep grub"},
	"moss": {"name": "Deep Moss", "desc": "You slowly mend when nothing is hunting you.", "from": "deep brood"},
	"hair": {"name": "Strider's Hair", "desc": "Slows, roots and stuns last half as long.", "from": "deep tyrant"},
}
const WORN := 2

## Tempering at a village merchant: which slots each one can work, and the price of the next level.
const TEMPER := [[0, 3], [1, 2], [4, 6], [5, 0], [1, 5, 0], [3, 6, 2], [0, 4, 3], [2, 5, 6]]  # past the meadow they go further
const PRICE := [40, 80, 140]  # to level 2, 3, and (in the woodland) 4


static func wilds(adv: Dictionary) -> bool:
	return adv.get("worlds", []).has("first_meadow")


static func _deed(w: Dictionary, id: String) -> bool:
	return w.get("found", []).has(id) or w.get("chests", []).has(id)


static func abilities() -> Array:
	return Game.data.get("abilities", [])


## What a new expedition may bring: remembered abilities for slots other than the primary.
static func bringable() -> Array:
	var out: Array = abilities().filter(func(id): return Data.ABILITIES.has(id) and Data.ABILITIES[id].slot != Data.PRIMARY)
	out.sort_custom(func(a, b): return Data.ABILITIES[a].slot < Data.ABILITIES[b].slot)
	return out


static func unlock(arena, el: String) -> void:
	var list: Array = Game.data.get("unlocked", [])
	if list.has(el) or Data.STARTERS.has(el):
		return
	list.append(el)
	Game.data["unlocked"] = list
	if not arena.pool.has(el):
		arena.pool.append(el)
	arena.banner = "%s unlocked, for every run from now on!" % Data.BUGS[el]
	arena.banner_t = 5.0
	Game.sfx("win", arena.me.pos)
	Game.save()


## Writes down, on this device, the bugs the world has unlocked and the abilities this player has had.
static func remember(arena, kit: Array) -> void:
	var w: Dictionary = arena.world_state()
	for id in STORY_BUGS:
		if Quests.done(w, id):
			unlock(arena, STORY_BUGS[id])
	for id in HOARD_BUGS:
		if w.get("chests", []).has(id):
			unlock(arena, HOARD_BUGS[id])
	var known := abilities()
	for slot in Data.SLOTS:
		var id: String = kit[slot]
		if slot != Data.PRIMARY and id != "" and not known.has(id):
			known.append(id)
			Game.data["abilities"] = known
			Game.save()


static func step(arena) -> void:
	var adv: Dictionary = arena.adv
	if not wilds(adv):
		return
	var w: Dictionary = arena.world_state()
	if arena.me == arena.host_me:  # a friend's finds are written down on their own device
		remember(arena, adv.kits[0])
	var mine: Array = adv.get("relics", [])
	for id in RELICS:
		if not mine.has(id) and _deed(w, RELICS[id].from):
			mine.append(id)
			adv.relics = mine
			var worn: Array = adv.get("worn", [])
			if worn.size() < WORN:
				worn.append(id)
				adv.worn = worn
				arena.Run.apply(arena)
			arena.banner = "Relic: %s. %s" % [RELICS[id].name, RELICS[id].desc]
			arena.banner_t = 5.0
			arena.Run.save(arena)


## Puts a relic on, or takes it off; a third pushes the oldest off.
static func wear(arena, id: String) -> void:
	var adv: Dictionary = arena.adv
	if not adv.get("relics", []).has(id):
		return
	var worn: Array = adv.get("worn", [])
	if worn.has(id):
		worn.erase(id)
	else:
		worn.append(id)
		while worn.size() > WORN:
			worn.pop_front()
	adv.worn = worn
	arena.Run.apply(arena)
	arena.Run.save(arena)


static func temper_price(adv: Dictionary, slot: int, village: int = 0) -> int:
	var level: int = adv.levels[0][slot]
	return PRICE[level - 1] if adv.kits[0][slot] != "" and level <= (3 if village >= 4 else 2) else 0
