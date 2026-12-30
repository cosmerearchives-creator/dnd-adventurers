extends RefCounted
## One Adventure run: the bug you are building, what rivals drop, and what a molt can grow.
## The run lives in Game.data.adventure (arena.adv) and is thrown away when it ends.
## See design/adventure-progression.md for why it works this way.

const Data = preload("res://data.gd")
const Bugs = preload("res://bugs.gd")
const Twist = preload("res://twist.gd")
const Growth = preload("res://growth.gd")

const VERSION := 6            # saved runs from before the new molting cannot be continued
const CHOICES := 3
const OWN_KIND := 0.5         # how often a dropped part is of the beaten rival's own kind
const UPGRADED := 0.25        # how often a part of its own kind comes upgraded
const UPGRADED_LEVEL := 2
const ULTIMATE_STAGE := 2     # ultimates turn up from the second world on, and always in the first drop there
const MEAL := 40              # XP from a rival once every slot is full
const FIRST_MOLT := 45        # an early first molt, to learn it by
const MOLT_COST := [110, 135, 140]  # every later one, by world: about six molts in each
const JELLY := 2              # how much royal jelly the Trader Snail gives
const MOLT_HEAL := 0.2
const SAFE_DISTANCE := 520.0  # no molting with a waking foe nearer than this
const TOLL := 0.1             # the share of your full health the Trader Snail keeps
## The worlds of a run in order, and how much tougher foes are in each.
## A run starts in the Bloom and goes on through two of the others, drawn when it begins.
const WORLDS := ["ember", "hollows", "windshelf", "yard", "depths", "reach", "stampede", "colony", "thorn", "fen"]
const FOE_HEALTH := [1.0, 1.4, 1.8]
const FOE_DAMAGE := [1.0, 1.2, 1.35]
const REACH := 46.0           # how close you stand to a part to look at it


static func fresh(base: String, seed_value: int, wilds := false) -> Dictionary:
	return {"v": VERSION, "seed": seed_value, "worlds": ["first_meadow"] if wilds else draw_worlds(seed_value), "bases": [base], "kits": [[Data.ELEMENTS[base].kit[Data.PRIMARY], "", "", "", "", "", ""]],
		"levels": [[1, 1, 1, 1, 1, 1, 1]], "body": {"gun": 0, "can": 0, "melee": 0, "leg": 0, "pack": 0, "head": 0, "shell": 0, "toll": 0}, "gifts": 0, "jelly": 0, "shells": 1, "hp": 1.0,
		"level": 1, "xp": 0, "points": 0, "molt": [], "world": {},
		"stage": 1, "twists": ["", "", "", "", "", "", ""], "cocoon": []}


static func draw_worlds(seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("worlds %d" % seed_value)
	var left := WORLDS.duplicate()
	var out := ["bloom"]
	for i in 2:
		out.append(left.pop_at(rng.randi() % left.size()))
	return out


## The saved run, with the numbers the save file turned into decimals put back. Empty if there is none.
static func saved(slot := "adventure") -> Dictionary:
	var adv: Dictionary = Game.data.get(slot, {})
	if int(adv.get("v", 0)) != VERSION:
		return {}
	if not adv.has("stage"):
		# Begun before there was a second world.
		adv.merge({"stage": 1, "twists": ["", "", "", "", "", "", ""], "cocoon": []})
	if not adv.has("worlds"):
		# Begun when the Cinderlands were the only other world.
		adv.worlds = ["bloom", "ember", "hollows"]
	fix(adv)
	for name in adv.get("friends", {}):
		fix(adv.friends[name])
	return adv


## Puts the whole numbers back that the save file turned into decimals.
static func fix(adv: Dictionary) -> void:
	for card in adv.get("cocoon",[]):
		card[0] = int(card[0])
	for key in ["stage", "seed", "shells", "level", "xp", "points", "gifts", "jelly"]:
		if adv.has(key):
			adv[key] = int(adv[key])
	for key in adv.body:
		adv.body[key] = int(adv.body[key])
	for row in adv.levels:
		for i in row.size():
			row[i] = int(row[i])


## The bugs whose parts can turn up, and which can be started as.
static func unlocked() -> Array:
	return Data.STARTERS + Game.data.get("unlocked", [])


static func world_key(adv: Dictionary) -> String:
	return adv.worlds[int(adv.get("stage", 1)) - 1]


static func last_world(adv: Dictionary) -> bool:
	return int(adv.get("stage", 1)) >= adv.worlds.size()


static func foe_health(adv: Dictionary) -> float:
	if adv.get("worlds", []).has("first_meadow"):
		return minf(1.0 + 0.07 * (instar(adv) - 1), 1.8)  # one long world, so it grows as you do
	return FOE_HEALTH[int(adv.get("stage", 1)) - 1]


static func foe_damage(adv: Dictionary) -> float:
	if adv.get("worlds", []).has("first_meadow"):
		return minf(1.0 + 0.04 * (instar(adv) - 1), 1.4)
	return FOE_DAMAGE[int(adv.get("stage", 1)) - 1]


## Which stage of growth you are at: one more for every molt you have been through.
static func instar(adv: Dictionary) -> int:
	return int(adv.level) + int(adv.gifts) - int(adv.points)


static func owned(adv: Dictionary) -> int:
	return adv.kits[0].filter(func(id): return id != "").size()


## Puts the run's parts and growth on your bug, keeping your share of health.
static func apply(arena) -> void:
	var me = arena.me
	var adv: Dictionary = arena.adv
	var share: float = me.hp / me.max_hp
	me.spells = adv.kits[0].duplicate()
	me.levels = adv.levels[0].duplicate()
	me.twists = adv.twists.duplicate()
	arena.apply_stats(me)
	me.max_hp *= 1.0 - TOLL * int(adv.body.toll)
	me.grown = {}
	for part in Growth.PARTS:
		if int(adv.body[part]) > 0:
			me.grown[part] = int(adv.body[part])
	me.speed *= 1.0 + Growth.of(me, "leg")
	me.relics = adv.get("worn", [])
	if me.relics.has("plate"):
		me.max_hp *= 1.2
	if me.relics.has("tarsus"):
		me.speed *= 1.12
	me.hp = me.max_hp * share
	me.growth = growth(adv)


## How far each body part has grown, for drawing (0 is as it came).
static func growth(adv: Dictionary) -> Dictionary:
	var out := {"body": mini(int(adv.body.shell), 5)}
	for part in Bugs.SLOT:
		out[part] = mini(int(adv.body[part]), 5)  # there is no highest level, but a bug must still fit the screen
	var silk := {}
	for part in Bugs.SLOT:
		if adv.twists[Bugs.SLOT[part]] != "":
			silk[part] = adv.twists[Bugs.SLOT[part]]
	if adv.twists[Data.SHIELD] != "":
		silk.body = adv.twists[Data.SHIELD]
	out.silk = silk
	return out


static func save(arena) -> void:
	if arena.adventure:
		arena._snapshot_camps()
	if arena.me != null and arena.me.alive:
		arena.adv.hp = arena.me.hp / arena.me.max_hp
	Game.save()


# ---------------------------------------------------------------- parts from rivals

## The slots a dropped part could fill. A part locks its slot, so only empty ones count.
static func open_slots(adv: Dictionary) -> Array:
	var out: Array = []
	for slot in Data.SLOTS:
		if adv.kits[0][slot] == "" and (slot != Data.ULTIMATE or int(adv.get("stage", 1)) >= ULTIMATE_STAGE
				or (adv.worlds.has("first_meadow") and int(adv.get("world", {}).get("petals", 0)) >= 2)):
			out.append(slot)
	return out


## Fills a drop up to three parts to choose from. `kind` is the beaten rival's ("" for a find).
static func roll(adv: Dictionary, kind: String, keep: Array = []) -> Array:
	var slots := open_slots(adv)
	var out: Array = keep.filter(func(o): return int(Data.ABILITIES[o.id].slot) in slots)
	if slots.is_empty():
		return out
	var others: Array = unlocked().filter(func(el): return el != kind)
	if Data.ULTIMATE in slots and out.size() < CHOICES and not out.any(func(o): return int(Data.ABILITIES[o.id].slot) == Data.ULTIMATE):
		slots = [Data.ULTIMATE]  # until you have one, every drop holds an ultimate
	for attempt in 120:
		if out.size() >= CHOICES:
			break
		var slot: int = slots[randi() % slots.size()]
		# Three different body parts if there are enough empty ones.
		if attempt < 60 and out.any(func(o): return int(Data.ABILITIES[o.id].slot) == slot):
			continue
		var own: bool = kind != "" and (others.is_empty() or randf() < OWN_KIND)
		var el: String = kind if own else others[randi() % others.size()]
		var id: String = Data.ELEMENTS[el].kit[slot]
		if out.any(func(o): return o.id == id):
			continue
		var better: bool = own and randf() < UPGRADED
		out.append({"id": id, "lv": UPGRADED_LEVEL if better else 1})
		slots = open_slots(adv)
	return out


## Leaves a choice of parts on the ground, or a meal once there is nothing left to fill.
static func drop(arena, pos: Vector2, kind: String) -> void:
	# Online, every player has a heap of their own, rolled from their own parts.
	var at: Vector2 = arena.map.safe_spot(pos)
	for p in arena.party():
		arena._as(p, func(): _drop_for(arena, pos, at, kind))
	save(arena)


static func _drop_for(arena, pos: Vector2, at: Vector2, kind: String) -> void:
	var opts := roll(arena.adv, kind)
	if opts.is_empty():
		arena.say(pos, "A rich meal", Color(1.0, 0.85, 0.5))
		arena._gain_xp(MEAL)
		return
	arena.world_state().drops.append({"area": arena.area, "x": at.x, "y": at.y, "kind": kind, "opts": opts, "who": arena.me.net_peer})


static func drops_here(arena) -> Array:
	return arena.world_state().drops.filter(func(d): return d.area == arena.area and int(d.get("who", 0)) == arena.me.net_peer)


## The drop you are standing on, or null.
static func drop_at(arena):
	for d in drops_here(arena):
		var at := Vector2(d.x, d.y)
		if arena.me.pos.distance_to(at) < REACH and absf(arena.me.level - arena.map.height(at)) <= 0.5:
			return d
	return null


## Attaches a part for the rest of the run.
static func take(arena, d: Dictionary, choice: int) -> void:
	var adv: Dictionary = arena.adv
	var opt: Dictionary = d.opts[choice]
	var slot: int = Data.ABILITIES[opt.id].slot
	if adv.kits[0][slot] != "":
		return
	adv.kits[0][slot] = opt.id
	adv.levels[0][slot] = int(opt.lv)
	arena.world_state().drops.erase(d)
	arena.me.cds[slot] = 0.0
	apply(arena)
	arena.banner = "%s is yours" % Data.ABILITIES[opt.id].name
	arena.banner_t = 2.5
	Game.sfx("win", arena.me.pos)
	save(arena)


# ---------------------------------------------------------------- molting

## Experience needed for the next molt: the same all through a world.
static func need(adv: Dictionary) -> int:
	return FIRST_MOLT if int(adv.level) <= 1 else MOLT_COST[int(adv.get("stage", 1)) - 1]


## The three parts the next molt can grow: any of the seven, owned or not, all as likely. Kept until
## you choose, so looking again changes nothing.
static func molt_parts(adv: Dictionary, but: Array = []) -> Array:
	if not adv.molt.is_empty():
		return adv.molt
	var all: Array = Growth.PARTS.filter(func(part): return not part in but and not Growth.full(part, int(adv.body[part])))
	all.shuffle()
	adv.molt = all.slice(0, CHOICES)
	return adv.molt


## Royal jelly: three other parts instead of the ones on offer.
static func reroll(arena) -> void:
	var adv: Dictionary = arena.adv
	if int(adv.jelly) <= 0:
		return
	var old: Array = molt_parts(adv).duplicate()
	adv.jelly = int(adv.jelly) - 1
	adv.molt = []
	molt_parts(adv, old)
	save(arena)


static func part_title(adv: Dictionary, part: String) -> String:
	var n := int(adv.body[part])
	return Data.PART_NAMES[Growth.PARTS.find(part)].capitalize() + ("" if n == 0 else "  (grown %d)" % n)


## Is it calm enough to curl up?
static func calm(arena) -> bool:
	for a in arena.actors:
		if a.alive and a.team == 1 and a.awake and a.pos.distance_to(arena.me.pos) < SAFE_DISTANCE:
			return false
	return true


static func can_molt(adv: Dictionary) -> bool:
	return int(adv.points) > 0 and not molt_parts(adv).is_empty()


static func grow(arena, part: String) -> void:
	var adv: Dictionary = arena.adv
	if int(adv.points) <= 0 or not part in molt_parts(adv):
		return
	leave_husk(arena)
	adv.body[part] = int(adv.body[part]) + 1
	adv.points = int(adv.points) - 1
	adv.molt = []
	apply(arena)
	arena.heal(arena.me, arena.me.max_hp * MOLT_HEAL)
	save(arena)


## Your old shell stays where you shed it.
static func leave_husk(arena) -> void:
	var me = arena.me
	arena.world_state().husks.append({"area": arena.area, "x": me.pos.x, "y": me.pos.y, "a": me.look.angle(),
		"parts": Bugs.build(me.spells, me.base)})


## Out of health with a shell to spare: you burst out of it instead of dying.
static func second_chance(arena) -> bool:
	var me = arena.me
	if int(arena.adv.shells) <= 0:
		return false
	arena.adv.shells = int(arena.adv.shells) - 1
	leave_husk(arena)
	me.hp = me.max_hp * 0.5
	me.burn_t = 0.0
	me.venom = 0.0
	me.venom_t = 0.0
	me.root_t = 0.0
	me.slow_t = 0.0
	me.stun_t = 0.0
	me.reborn_t = 2.0
	for o in arena.actors:
		if o.alive and o.team == 1 and o.pos.distance_to(me.pos) < 170.0:
			o.knock += (o.pos - me.pos).normalized() * 520.0 * (1.0 - o.resist)
	arena._ring(me.pos, 170.0, Color(1.0, 0.9, 0.6))
	arena.shake = 12.0
	arena.banner = "You burst out of your shell!"
	arena.banner_t = 2.5
	Game.sfx("boom", me.pos)
	save(arena)
	return true


# ---------------------------------------------------------------- the cocoon

## Awards are personal. Keep unspent selections until a new part is equipped.
static func award(adv: Dictionary, source: String) -> void:
	if not adv.has("prizes"):
		adv["prizes"] = []
	adv.prizes.append(source)


static func remaining(adv: Dictionary) -> int:
	return 2-int(adv.get("boss_picks",0)) if int(adv.get("pick_stage",0))==int(adv.stage) else 2


static func choose(arena, card: Array, boss: bool) -> bool:
	var adv: Dictionary = arena.adv
	if arena.leaving or (not boss and adv.get("prizes",[]).is_empty()):
		return false
	if not card.is_empty() and not Twist.take(adv,card):
		return false
	if card.is_empty() and not Twist.eligible(adv).is_empty():
		return false
	apply(arena)
	if not boss:
		adv.prizes.pop_front()
		save(arena)
		return true
	var left := remaining(adv)
	if not card.is_empty():
		left -= 1
	adv["pick_stage"] = int(adv.stage)
	adv["boss_picks"] = 2-left
	if left>0 and not Twist.eligible(adv).is_empty():
		save(arena)
		return false
	for i in left:
		award(adv,"Stored boss reward")
	adv["emerged"] = int(adv.stage)
	if arena.me == arena.host_me:
		adv.stage = int(adv.stage)+1
		adv.world = {}
		arena.world_state()
		arena.leaving = true
	save(arena)
	return true


static func emerge(arena, slot: int, twist: String) -> void:
	var card := [] if slot<0 else [slot,twist]
	if not choose(arena,card,true):
		var more := Twist.offers(arena.adv,true)
		choose(arena,more.pick_random() if not more.is_empty() else [],true)


# ---------------------------------------------------------------- sites that change you

## Pays the Trader Snail: a lasting share of your full health for parts to choose from, or a molt.
static func trade(arena, what: String, at: Vector2) -> void:
	var adv: Dictionary = arena.adv
	if what=="twist":
		if adv.jelly >= 2:
			adv.jelly -= 2
			award(adv,"Trader Snail")
		return
	adv.body.toll = int(adv.body.toll) + 1
	apply(arena)
	if what == "part":
		_drop_for(arena, at, arena.map.safe_spot(at), "")  # the wares are for whoever paid
		arena.banner = "The snail leaves you its wares."
	elif what == "jelly":
		adv.jelly = int(adv.jelly) + JELLY
		arena.banner = "Royal Jelly! Reroll a molt or a twist."
	else:
		adv.points = int(adv.points) + 1
		adv.gifts = int(adv.gifts) + 1
		arena.banner = "Your shell is cracking!"
	arena.banner_t = 2.5
	Game.sfx("win", arena.me.pos)


## The abilities of other kinds that the Molting Stone could put in a slot.
static func swaps(adv: Dictionary, slot: int) -> Array:
	if adv.twists[slot] != "":
		return []
	var out: Array = []
	for el in unlocked():
		var id: String = Data.ELEMENTS[el].kit[slot]
		if id != adv.kits[0][slot] and not id in out:
			out.append(id)
	return out


## A twist binds its part for the rest of the run.
static func swap(arena, slot: int, id: String) -> void:
	var adv: Dictionary = arena.adv
	if adv.twists[slot] != "":
		return
	leave_husk(arena)
	adv.kits[0][slot] = id
	arena.me.cds[slot] = 0.0
	apply(arena)
	arena.banner = "%s is yours" % Data.ABILITIES[id].name
	arena.banner_t = 2.5
	Game.sfx("win", arena.me.pos)
