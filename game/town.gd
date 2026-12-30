extends RefCounted
## The Great Wilds' villages: who lives there, where they stand, what they sell and what troubles them.
## Built from the seed after everything else; it only clears scenery from the ground it takes and adds
## features and camps at the end of their lists, so saved camp numbers still fit.
## What you have done there is in the expedition's world state: `town` (village -> 1 asked, 2 solved),
## `amber` (the party's purse), `silk`, `lost`, `healed` and `clock`.

const First = preload("res://firstmeadow.gd")
const Critters = preload("res://critters.gd")

const RADIUS := 330.0       # ground cleared for a village
const SANCTUARY := 430.0    # hostile bugs give up this close to its middle
const TALK := 58.0          # how close starts a conversation
const HEAL_REST := 90.0     # seconds before a healer can mend you again
const TRADER_STAY := 180.0  # seconds the travelling trader spends in each village

const HUTS := [Vector2(-215, -150), Vector2(215, -160), Vector2(-240, 140)]
const HUT_R := 36.0
const BED := Vector2(185, 120)
const TRADER_AT := Vector2(0, 45)
const PLACES := {"elder": Vector2(0, -175), "healer": Vector2(-145, -20), "merchant": Vector2(145, -35),
	"villager": Vector2(-85, 155), "guard": Vector2(-290, 0), "guard2": Vector2(290, 0), "returned": Vector2(70, -100)}

const VILLAGES := [
	{"name": "Clover Hearth", "kind": "raid", "pack": {"imp": 3, "spitter": 1},
		"elder": ["Mother Dapple", "tumbler", Color(1.0, 0.85, 0.55)], "healer": ["Nib", "cricket", Color(0.75, 1.0, 0.7)],
		"merchant": ["Quillip", "snail", Color(1.0, 0.95, 0.9)], "villager": ["Little Fennick", "tumbler", Color(1.0, 0.6, 0.5)],
		"ask": "Sit, dear, sit. The ticks have settled on our gathering patch and nobody dares go. Would you chase them off?",
		"wait": "Still ticks in the patch, I hear. Do take care of yourself out there.",
		"thanks": "You did it! The gatherers are out already. Quillip has promised you a fair price from now on.",
		"after": "The patch is ours again. You will always have a seat at this hearth.",
		"chat": "I'm not scared of ticks. I was only hiding because it's a good game.",
		"chat_after": "I went all the way to the patch today. Nearly all the way.", "perk": "Prices here are lower."},
	{"name": "Waxwell Market", "kind": "lost",
		"elder": ["Steward Amberlin", "clicker", Color(1.0, 0.75, 0.35)], "healer": ["Sister Bloom", "emoth", Color(1.0, 0.95, 0.6)],
		"merchant": ["Old Tally", "snail", Color(1.0, 0.85, 0.6)], "villager": ["Burr", "cricket", Color(0.9, 0.8, 0.5)],
		"ask": "Order of business: our forager Posy set out three days ago. A snail is not fast, but she is not THAT slow. Find her?",
		"wait": "No word of Posy. I have her on the ledger as 'late', which is accurate and unhelpful.",
		"thanks": "Posy is home, with a full load and no sense of time. Her honey cakes are on sale again.",
		"after": "Posy accounted for. Books balanced. A rare and lovely day.",
		"chat": "Amberlin counts everything. Counted my legs once. Got it wrong.",
		"chat_after": "Have you tried Posy's honey cakes? Worth the three day wait.", "perk": "Posy sells honey cakes."},
	{"name": "Silkhollow", "kind": "silk",
		"elder": ["Weaver Moss", "spider", Color(0.85, 0.9, 1.0)], "healer": ["Dusk", "lacewing", Color(0.7, 1.0, 0.85)],
		"merchant": ["Pennyroyal", "snail", Color(0.85, 0.8, 1.0)], "villager": ["Thimble", "tumbler", Color(0.7, 0.75, 1.0)],
		"ask": "The wind took my silk, little one. Three bundles, snagged out in the wood. Without it our lanterns stay dark.",
		"wait": "Look where things snag. The wind is careless but not clever.",
		"thanks": "All three. Watch now... there. Lanterns. Dusk can work by their light, and mend you twice as often.",
		"after": "I sit and watch the lanterns. It is enough for an old spinner.",
		"chat": "It's very dark at night without the lanterns. Darker than it needs to be.",
		"chat_after": "I can see my own feet at night now! All of them!", "perk": "The healer is ready twice as often."},
	{"name": "Petal Rest", "kind": "raid", "pack": {"brute": 1, "spitter": 2},
		"elder": ["Captain Sorrel", "lacewing", Color(1.0, 0.7, 0.75)], "healer": ["Marigold", "emoth", Color(1.0, 0.8, 0.9)],
		"merchant": ["Sixpence", "snail", Color(0.95, 0.75, 0.9)], "villager": ["Pip", "cricket", Color(1.0, 0.75, 0.85)],
		"ask": "Traveller. There is a stag and its spitters camped on our road, and my guards cannot leave the gate. Can you?",
		"wait": "The road is still held. Come back in one piece.",
		"thanks": "The road is open. The travelling trader gives us better terms now, and so will you get them.",
		"after": "Quiet road, quiet gate. I could learn to like it.",
		"chat": "The Captain practises speeches to the flowers. Don't say I told you.",
		"chat_after": "Traders come from all over now. Well. One trader. Often.", "perk": "The travelling trader's prices are lower here."},
	# The Ancient Woodland's two.
	{"name": "Mosslight", "kind": "raid", "pack": {"bark_skitter": 3, "sap_weevil": 1},
		"elder": ["Keeper Lichen", "lacewing", Color(0.7, 1.0, 0.75)], "healer": ["Old Sorrow", "emoth", Color(0.8, 0.9, 1.0)],
		"merchant": ["Gnarl", "snail", Color(0.8, 0.7, 0.55)], "villager": ["Fig", "tumbler", Color(0.75, 1.0, 0.6)],
		"ask": "You came through the pass? Then you can walk where we cannot. Skitters hold our gathering ground. Clear it.",
		"wait": "The ground is still crawling. Mind the pale puffballs on your way.",
		"thanks": "Lamps out, baskets out. Gnarl will teach you a finer temper than the meadow knows.",
		"after": "The wood is loud again. Good loud.",
		"chat": "Don't step on the round pink ones. I did. Once. Twice.",
		"chat_after": "I can sleep with my lamp off now.", "perk": "Abilities can be tempered further here."},
	{"name": "Rootstead", "kind": "raid", "pack": {"timber_borer": 1, "spore_mite": 1, "bark_skitter": 2},
		"elder": ["Foreman Bract", "clicker", Color(0.85, 0.65, 0.4)], "healer": ["Moth Aunt", "emoth", Color(1.0, 0.85, 0.65)],
		"merchant": ["Husk", "snail", Color(0.7, 0.8, 0.6)], "villager": ["Splinter", "cricket", Color(0.9, 0.7, 0.45)],
		"ask": "Borers in the timber yard. My cutters won't go near. You look like you bite.",
		"wait": "Still chewing. I can hear it from here.",
		"thanks": "Yard's ours. You'll get a craftsman's temper from Husk, best in the wood.",
		"after": "Work, eat, sleep. Lovely.",
		"chat": "Look up sometimes. The wood drops things.",
		"chat_after": "Bract smiled today. It was horrible.", "perk": "Abilities can be tempered further here."},
	# The Midnight Fen's two.
	{"name": "Lilyreach", "kind": "raid", "pack": {"wick_skipper": 3, "lantern_fly": 1},
		"elder": ["Raftmother Vell", "emoth", Color(0.7, 0.95, 1.0)], "healer": ["Silt", "lacewing", Color(0.65, 1.0, 0.85)],
		"merchant": ["Bobbin", "snail", Color(0.75, 0.85, 1.0)], "villager": ["Minnow", "tumbler", Color(0.6, 0.9, 1.0)],
		"ask": "Dry feet! A visitor. Skippers have taken our drying raft, and we are out of places to be. Clear it?",
		"wait": "Still hopping about on it. Keep out of the deep mire on the way.",
		"thanks": "Our raft! Bobbin can temper your gifts as fine as anyone in the wood.",
		"after": "Water quiet, lamps lit. Stay a while.",
		"chat": "The little green lights are friends. The big ones are not.",
		"chat_after": "I slept on the raft. All night. Outside!", "perk": "Abilities can be tempered further here."},
	{"name": "Wickmere", "kind": "raid", "pack": {"bog_lantern": 1, "dew_mender": 1, "wick_skipper": 2},
		"elder": ["Lampwright Orro", "clicker", Color(1.0, 0.95, 0.6)], "healer": ["Granny Damp", "emoth", Color(0.85, 0.9, 1.0)],
		"merchant": ["Fennel", "snail", Color(0.9, 1.0, 0.7)], "villager": ["Dabble", "cricket", Color(0.7, 0.85, 1.0)],
		"ask": "I make lamps. I cannot make them with a bog lantern sitting in my oil store. You see the problem.",
		"wait": "Still sitting there. Glowing at me.",
		"thanks": "My oil, my store, my peace. Fennel will look after your tempering.",
		"after": "Every lamp in the fen is one of mine. Nearly.",
		"chat": "I saw a light as big as a house. Nobody believes me.",
		"chat_after": "They believe me a bit now.", "perk": "Abilities can be tempered further here."},
]
const TRADER := ["Wandering Mallow", "clicker", Color(0.6, 0.9, 1.0)]
const GUARD_NAMES := ["Guard Thorn", "Guard Husk"]


## A village is numbered by its district; the second and third regions have two apiece.
static func slot(i: int) -> int:
	return i if i < 8 else i - 2


static func def_of(i: int) -> Dictionary:
	return VILLAGES[slot(i)]


static func place(land: Dictionary, run_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("towns %d" % run_seed)
	var taken: Array = []
	for kind in ["landmarks", "clearings", "puzzles", "seeds", "rares"]:
		for one in land.finds[kind]:
			taken.append(one.at)
	for one in land.finds.burrows:
		taken.append_array(one.ends)
	var villages: Array = []
	var base: int = land.get("base", 0)
	for i in range(base, base + (2 if base > 0 else 4)):
		var at := _spot(land, rng, i, taken, 800.0, 560.0)
		var village := {"i": i, "name": def_of(i).name, "at": at}
		taken.append(at)
		_clear(land, at, RADIUS)
		for hut in HUTS:
			land.f.append({"t": "rock", "p": at + hut, "r": HUT_R, "look": "meadow", "hut": true})
		villages.append(village)
	# Troubles go in last, when every village is down.
	for village in villages:
		var def: Dictionary = def_of(village.i)
		if def.kind == "raid":
			var p := _near(land, rng, village, taken, 850.0, 1100.0)
			village.camp = land.camps.size()
			village.goal = p
			land.camps.append([p.x, p.y, def.pack, "raid %d" % village.i])
		elif def.kind == "lost":
			village.goal = _near(land, rng, village, taken, 900.0, 1500.0)
		else:
			var bundles: Array = []
			for k in 3:
				bundles.append(_near(land, rng, village, taken, 500.0, 1200.0))
			village.bundles = bundles
			village.goal = bundles[0]
	land["towns"] = villages


static func _box(district: int) -> Rect2:
	var half: Vector2 = First.HALF
	return Rect2(Vector2(0 if district % 2 else -half.x, -half.y if district % 4 >= 2 else 0.0), half).grow(-480.0)


## Beside a trail, so it is come across, and well away from sites, camps and secrets.
static func _spot(land: Dictionary, rng: RandomNumberGenerator, district: int, taken: Array, camps: float, secrets: float) -> Vector2:
	var box := _box(district)
	var p := box.get_center()
	for attempt in 6000:
		# Wishes give way as the search goes on; keeping clear of camps and sites never does.
		var ease := 1.0 if attempt < 500 else (0.75 if attempt < 900 else 0.55)
		var path: Array = land.paths[rng.randi() % land.paths.size()]
		var side: Vector2 = path[0].direction_to(path[1]).orthogonal() * (380.0 if rng.randf() < 0.5 else -380.0)
		p = (path[0].lerp(path[1], rng.randf()) + side).round()
		if attempt >= 1500:  # no room beside any trail: anywhere in the district will do
			p = (box.position + Vector2(rng.randf(), rng.randf()) * box.size).round()
		if not box.has_point(p):
			continue
		if taken.any(func(t): return t.distance_to(p) < maxf(secrets * ease, 420.0)):
			continue
		if land.sites.any(func(s): return Rect2(s.at - s.reach, s.reach * 2.0).grow(maxf(RADIUS * ease, 190.0)).has_point(p)):
			continue
		if land.camps.any(func(c): return Vector2(c[0], c[1]).distance_to(p) < maxf(camps * ease, SANCTUARY + 40.0)):
			continue
		if attempt < 3000 and land.get("logs", []).any(func(mid): return mid.distance_to(p) < 560.0):
			continue
		break
	return p


## A spot for a village's trouble: out from it, in the open.
static func _near(land: Dictionary, rng: RandomNumberGenerator, village: Dictionary, taken: Array, from: float, to: float) -> Vector2:
	var box := _box(village.i)
	var p: Vector2 = village.at + Vector2(from, 0)
	for attempt in 600:
		p = (village.at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(from, to)).round()
		if not box.has_point(p) or taken.any(func(t): return t.distance_to(p) < (320.0 if attempt < 400 else 160.0)):
			continue
		if land.sites.any(func(s): return Rect2(s.at - s.reach, s.reach * 2.0).grow(140.0).has_point(p)):
			continue
		if land.f.any(func(f):
			if f.has("box"):
				return f.box.grow(60.0).has_point(p)
			return f.has("p") and f.p.distance_to(p) < f.get("r", 20.0) + 45.0):
			continue
		break
	taken.append(p)
	return p


## Takes the scatter off a village's ground.
static func _clear(land: Dictionary, at: Vector2, radius: float) -> void:
	land.f = land.f.filter(func(f):
		if f.has("box"):
			return not f.box.grow(radius).has_point(at)
		if f.has("a"):
			return Geometry2D.get_closest_point_to_segment(at, f.a, f.b).distance_to(at) > radius
		return not f.has("p") or f.p.distance_to(at) > radius + f.get("r", 20.0))


# ---------------------------------------------------------------- who is where

static func state(w: Dictionary, i: int) -> int:
	return int(w.get("town", {}).get(str(i), 0))


static func trader_village(w: Dictionary) -> int:
	return int(float(w.get("clock", 0.0)) / TRADER_STAY) % 4  # the meadow's round


## Everyone standing in a village just now: {village, role, name, model, tint, at}.
static func people(village: Dictionary, w: Dictionary) -> Array:
	var def: Dictionary = def_of(village.i)
	var out: Array = []
	var add := func(role: String, who: Array, offset: Vector2) -> void:
		out.append({"village": village.i, "role": role, "name": who[0], "model": who[1], "tint": who[2], "at": village.at + offset})
	for role in ["elder", "healer", "merchant", "villager"]:
		add.call(role, def[role], PLACES[role])
	add.call("guard", [GUARD_NAMES[0], "clicker", Color(0.75, 0.75, 0.85)], PLACES.guard)
	add.call("guard", [GUARD_NAMES[1], "clicker", Color(0.75, 0.75, 0.85)], PLACES.guard2)
	if state(w, village.i) >= 2 and def.kind == "lost":
		add.call("forager", ["Posy", "snail", Color(1.0, 0.8, 0.9)], PLACES.returned)
	# Those brought home stay.
	var quests = load("res://quests.gd")
	for id in quests.LIST:
		var tale: Dictionary = quests.LIST[id]
		for k in tale.stages.size():
			var stage: Dictionary = tale.stages[k]
			if stage.kind == "escort" and tale.district == village.i and (quests.done(w, id) or quests.chapter(w, id) > k):
				add.call("home", stage.who, Vector2(-120.0 + 75.0 * k + (40.0 if tale.get("main", false) else 0.0), 90.0))
	if trader_village(w) == village.i:
		add.call("trader", TRADER, TRADER_AT)
	return out


## A village of this region by its number.
static func of(land: Dictionary, i: int) -> Dictionary:
	return land.towns[i - int(land.towns[0].i)]


## Whether what the elder asked for has been done.
static func ready(village: Dictionary, w: Dictionary, area: String) -> bool:
	match def_of(village.i).kind:
		"raid":
			return w.cleared.has("%s#%d" % [area, village.camp])
		"lost":
			return w.get("lost", false)
	return w.get("silk", []).size() >= village.bundles.size()


static func price(village: int, w: Dictionary, what: String) -> int:
	var cost: int = {"jelly": 20, "twist": 60, "rumour": 10, "chart": 25, "cake": 15, "bundle": 30, "pair": 32}[what]
	var cheap := state(w, village) >= 2 and ((village == 0 and what not in ["bundle", "pair"]) or (village == 3 and what in ["bundle", "pair"]))
	var share := 0.8 if cheap else 1.0
	if w.has("factions"):
		if int(w.factions.rep.get("hearth", 0)) >= 40:
			share *= 0.9
		if w.factions.damaged.any(func(v): return int(v) == village):
			share *= 1.5
	return int(cost * share)


static func heal_wait(village: int, w: Dictionary) -> float:
	var rest := HEAL_REST * (0.5 if village == 2 and state(w, village) >= 2 else 1.0)
	return maxf(0.0, float(w.get("healed", {}).get(str(village), -1000.0)) + rest - float(w.get("clock", 0.0)))


# ---------------------------------------------------------------- playing

static func step(arena, delta: float) -> void:
	if not arena.land_finds():
		return
	var land: Dictionary = arena.area_def()
	var w: Dictionary = arena.world_state()
	w.clock = float(w.get("clock", 0.0)) + delta
	var me = arena.me
	var near_someone := false
	for village in land.towns:
		var far: float = me.pos.distance_to(village.at)
		if far > 2200.0:
			continue
		# The guards keep the peace.
		for a in arena.actors:
			if a.team == 1 and a.alive and not a.boss() and not a.has_meta("raider") and a.pos.distance_to(village.at) < SANCTUARY:
				a.awake = false
				a.alert = false
				a.roams = false
				a.going_home = true
		if far < RADIUS + 60.0:
			arena.note_visit("town %d" % village.i, village.name)
		var kind: String = def_of(village.i).kind
		if state(w, village.i) == 1:
			if kind == "lost" and not w.get("lost", false) and me.alive and me.pos.distance_to(village.goal) < TALK:
				w.lost = true
				arena.say(village.goal, "Posy heads for home.", Color(1.0, 0.85, 0.9))
				arena.banner = "You found Posy. Tell the Steward."
				arena.banner_t = 3.0
				arena.Run.save(arena)
			elif kind == "silk":
				var silk: Array = w.get("silk", [])
				for k in village.bundles.size():
					if not float(k) in silk and not k in silk and me.alive and me.pos.distance_to(village.bundles[k]) < TALK:
						silk.append(k)
						w.silk = silk
						arena.banner = "Silk bundle (%d of 3)." % silk.size()
						arena.banner_t = 2.5
						Game.sfx("win", me.pos)
						arena.Run.save(arena)
		if far < RADIUS:
			for one in people(village, w):
				if me.pos.distance_to(one.at) < TALK:
					near_someone = true
					if not arena.town_left and me.alive and arena.me == arena.host_me and arena.Run.calm(arena):
						arena.open_talk(village, one)
			if me.pos.distance_to(village.at + BED) < TALK * 0.8:
				near_someone = true
				if not arena.town_left and me.alive and arena.me == arena.host_me and arena.Run.calm(arena):
					arena.open_talk(village, {"village": village.i, "role": "bed", "name": "Leaf Bed", "at": village.at + BED})
	if not near_someone:
		arena.town_left = false


# ---------------------------------------------------------------- drawing

## Trodden earth, the bed, and things lying about. Both kinds of graphics.
static func draw_floor(c: CanvasItem, land: Dictionary, w: Dictionary, view: Rect2) -> void:
	for village in land.towns:
		if view.grow(1600.0).has_point(village.at):
			c.draw_circle(village.at, RADIUS - 30.0, Color(0.55, 0.42, 0.22, 0.22))
			c.draw_circle(village.at, 135.0, Color(0.62, 0.48, 0.26, 0.28))
			c.draw_circle(village.at + BED, 40.0, Color(0.28, 0.55, 0.22))
			c.draw_circle(village.at + BED + Vector2(-12, -8), 17.0, Color(0.93, 0.93, 0.8))
		var def: Dictionary = def_of(village.i)
		if def.kind == "silk" and state(w, village.i) == 1:
			for k in village.bundles.size():
				if not float(k) in w.get("silk", []) and not k in w.get("silk", []):
					c.draw_circle(village.bundles[k], 17.0, Color(0.93, 0.95, 1.0, 0.9))
					c.draw_arc(village.bundles[k], 25.0, 0.0, TAU, 14, Color(1, 1, 1, 0.45), 3.0)


## The people, as the same stamps every creature uses; flat graphics also get the huts and names.
static func draw_people(c: CanvasItem, land: Dictionary, w: Dictionary, view: Rect2, time: float, me_at: Vector2, flat: bool) -> void:
	if not Critters.has() and not flat:
		return
	var bugs: GDScript = load("res://bugs.gd")
	var box := view.grow(120.0)
	for village in land.towns:
		if flat:
			for hut in HUTS:
				var p: Vector2 = village.at + hut
				if box.has_point(p):
					c.draw_circle(p, HUT_R + 10.0, Color(0.33, 0.5, 0.2))
					c.draw_circle(p, HUT_R * 0.6, Color(0.45, 0.63, 0.26))
					c.draw_circle(p + Vector2(0, HUT_R), 10.0, Color(0.14, 0.09, 0.05))
		var list: Array = people(village, w) if box.grow(400.0).has_point(village.at) else []
		if def_of(village.i).kind == "lost" and state(w, village.i) == 1 and not w.get("lost", false):
			list.append({"model": "snail", "tint": Color(1.0, 0.8, 0.9), "at": village.goal, "name": "Posy"})
		for one in list:
			if not box.has_point(one.at):
				continue
			if Critters.has():
				var angle: float = one.at.angle_to_point(me_at) if me_at.distance_to(one.at) < 230.0 else PI / 2.0 + sin(time * 0.6 + one.at.x) * 0.5
				_person(c, bugs, one, angle)
			if flat:
				c.draw_set_transform(Vector2.ZERO)
				c.draw_string(ThemeDB.fallback_font, one.at - Vector2(100, 34), one.name, HORIZONTAL_ALIGNMENT_CENTER, 200, 15, Color(1, 0.97, 0.85))
	c.draw_set_transform(Vector2.ZERO)


static func _person(c: CanvasItem, bugs: GDScript, one: Dictionary, angle: float) -> void:
	var p: Vector2 = one.at
	var tint: Color = one.tint
	if one.model == "snail":
		var turn := Transform2D(angle, Vector2(0.42, 0.42), 0.0, p)
		bugs._stamp(c, "prop_snail_body/top", turn, Color.WHITE)
		bugs._stamp(c, "prop_snail_shell/top", turn * Transform2D(0.0, Vector2(-18, 0)), tint)
		return
	var k: float = {"spider": 0.42, "clicker": 0.45, "cricket": 0.42, "lacewing": 0.44, "emoth": 0.42, "tumbler": 0.42}[one.model]
	var xf := Transform2D(angle + PI / 2.0, Vector2(k, k), 0.0, p)
	if one.model == "spider":
		bugs._stamp(c, "critter_spider/legs", xf, tint)
		bugs._stamp(c, "critter_spider/top", xf, tint)
	elif one.model == "tumbler":
		bugs._stamp(c, "tumbler/top", xf, tint)
	else:
		bugs._stamp(c, one.model + "/legs", xf, tint)
		bugs._stamp(c, one.model + "/calm", xf, tint)
