extends RefCounted
## What there is to find in the Great Wilds: landmarks, secret clearings and the petal trails to them,
## caches, stone puzzles, hidden burrows, glimmer seeds and rare bugs. The same seed places them the
## same way. It only ever adds to the layout, after everything else, so saved camp numbers still fit.
## What you have found is `w.found`, a list of ids in the expedition's world state.

const Ecology = preload("res://ecology.gd")
const First = preload("res://firstmeadow.gd")
const Regions = preload("res://regions.gd")

## Two to a district. Each part is [model, metres east, metres south, metres tall, turn, lean].
const LANDMARKS := [
	["The Seed Clock", 0, [["obj_dandelion", 0.0, 0.0, 6.5, 0.0, 0.0], ["obj_dandelion", 1.1, 0.6, 3.0, 2.0, 0.3]]],
	["Wanderer's Stones", 0, [["rock_slab", 0.0, 0.0, 4.2, 0.4, 0.05], ["rock_slab", 1.4, 0.3, 2.6, 1.7, -0.25], ["rock_jagged", -1.2, 0.5, 1.8, 0.0, 0.15]]],
	["The Amber Lamps", 1, [["obj_lamp", 0.0, 0.0, 5.5, 0.0, 0.0], ["obj_lamp", -1.3, 0.4, 3.8, 1.0, -0.2], ["obj_lamp", 1.2, 0.7, 2.6, 2.2, 0.25]]],
	["The Broken Spout", 1, [["stump", 0.0, 0.0, 3.4, 0.0, 0.0], ["log", 0.3, 0.0, 1.3, 0.3, 0.9], ["obj_bloom", -0.9, 0.8, 1.6, 0.0, 0.0]]],
	["Grandmother Cap", 2, [["obj_mushrooms", 0.0, 0.0, 6.0, 0.0, 0.0], ["obj_mushrooms", 1.6, 0.8, 2.4, 2.4, 0.2]]],
	["The Leaning Bough", 2, [["log", 0.0, 0.0, 2.4, 0.2, 0.55], ["stump", -1.6, 0.0, 2.8, 0.0, 0.0], ["obj_mushrooms", 1.2, 0.9, 1.3, 1.0, 0.0]]],
	["Moonbell Spire", 3, [["obj_moonflower", 0.0, 0.0, 6.2, 0.0, 0.0], ["obj_moonflower", -1.0, 0.7, 3.2, 2.0, -0.25]]],
	["The Petal Throne", 3, [["obj_bloom", 0.0, 0.0, 4.6, 0.0, 0.0], ["rock_round", -1.8, 0.2, 1.6, 0.0, 0.0], ["rock_round", 1.8, 0.2, 1.6, 2.0, 0.0]]],
	# The Ancient Woodland, two to a district again.
	["The Gate Stump", 4, [["stump", 0.0, 0.0, 6.0, 0.0, 0.0], ["obj_mushrooms", 1.6, 0.6, 1.6, 1.0, 0.0]]],
	["The Listening Root", 4, [["log", 0.0, 0.0, 3.2, 0.5, 0.75], ["log", 0.8, 0.3, 2.2, 2.4, 0.9]]],
	["The Split Colossus", 5, [["log", 0.0, 0.0, 3.6, 0.0, 0.0], ["stump", -2.2, 0.0, 3.8, 0.0, 0.0], ["rock_slab", 2.0, 0.4, 2.0, 0.6, -0.2]]],
	["The Woodpecker's Post", 5, [["stump", 0.0, 0.0, 7.0, 1.2, 0.08], ["rock_round", 1.3, 0.5, 1.0, 0.0, 0.0]]],
	["The Lantern Caps", 6, [["obj_mushrooms", 0.0, 0.0, 5.5, 0.0, 0.0], ["obj_lamp", 1.5, 0.5, 2.8, 0.0, 0.2], ["obj_lamp", -1.4, 0.6, 2.0, 1.0, -0.2]]],
	["The Spore Chimney", 6, [["obj_mushrooms", 0.0, 0.0, 8.0, 2.0, 0.0]]],
	["The First Sapling", 7, [["obj_bloom", 0.0, 0.0, 3.0, 0.0, 0.0], ["stump", 0.0, -1.6, 4.5, 0.0, 0.0]]],
	["The Heartwood Ring", 7, [["stump", 0.0, -1.5, 3.0, 0.0, 0.0], ["stump", -1.6, 0.5, 3.0, 2.0, 0.0], ["stump", 1.6, 0.5, 3.0, 4.0, 0.0]]],
	# The Midnight Fen.
	["The Raft Wreck", 8, [["log", 0.0, 0.0, 1.8, 0.3, 0.9], ["log", 0.7, 0.5, 1.4, 1.9, 0.8], ["obj_lamp", -0.9, 0.2, 2.6, 0.0, 0.2]]],
	["The Tall Reeds", 8, [["obj_moonflower", 0.0, 0.0, 7.0, 0.0, 0.05], ["obj_moonflower", 0.9, 0.5, 4.5, 1.6, -0.1]]],
	["The Great Glimmer", 9, [["obj_lamp", 0.0, 0.0, 8.0, 0.0, 0.0], ["rock_round", 1.4, 0.4, 1.4, 0.0, 0.0]]],
	["The Hanging Lantern", 9, [["stump", 0.0, 0.0, 3.0, 0.0, 0.0], ["obj_lamp", 0.4, 0.3, 5.0, 2.0, 0.6]]],
	["The Sunken Colossus", 10, [["log", 0.0, 0.0, 3.4, 1.0, 0.35], ["stump", -1.8, 0.4, 2.6, 0.0, 0.2]]],
	["The Sleeping Cap", 10, [["obj_mushrooms", 0.0, 0.0, 6.5, 1.0, 0.1]]],
	["The Moon Gate Stones", 11, [["rock_slab", -1.5, 0.0, 4.4, 0.2, 0.2], ["rock_slab", 1.5, 0.0, 4.4, 3.3, 0.2]]],
	["The Silver Bloom", 11, [["obj_bloom", 0.0, 0.0, 5.0, 0.0, 0.0], ["obj_moonflower", 1.3, 0.6, 2.4, 1.0, 0.2]]],
]
const CLEARINGS := ["Dewdrop Nook", "The Quiet Ring", "Honeyed Hush", "Sunsmear Hollow",
	"Fern's Pocket", "The Under-Thistle", "Violet Rest", "Cloudsip Dell",
	"Under-Bark", "The Damp Cradle", "Splinter Nook", "Owl's Shadow", "Glowgill Hollow", "The Quiet Rot", "Acorn Vault", "Mossfall",
	"Lilypad Secret", "The Still Cup", "Reed Cradle", "Frog's Rest", "Moonwater Nook", "The Dim Raft", "Silver Sedge", "The Last Ripple"]
const RARES := [["imp", "Gilded Tick"], ["spitter", "Pearl Bile Bug"], ["brute", "Ancient Stag"], ["spitter", "Orchid Spitter"],
	["bark_skitter", "Silver Skitter"], ["sap_weevil", "Amber-Eyed Weevil"], ["timber_borer", "Ancient Borer"], ["spore_mite", "Moonspore Mite"],
	["wick_skipper", "Silver Skipper"], ["lantern_fly", "Elder Lantern Fly"], ["bog_lantern", "Ancient Bog Lantern"], ["dew_mender", "Pearl Mender"]]
const SEEDS := 6             # to a district
const BURROWS := [[0, 2], [1, 3], [4, 6], [5, 7], [8, 10], [9, 11]]  # the districts each hidden tunnel joins
const NEAR := 46.0           # how close counts as touching
const SIGHT := 420.0         # how close a landmark has to be to be discovered


static func _box(district: int) -> Rect2:
	var half: Vector2 = First.HALF
	return Rect2(Vector2(0 if district % 2 else -half.x, -half.y if district % 4 >= 2 else 0.0), half).grow(-550.0)


## An open spot in a district: clear of sites, camps, rocks, trails and everything already hidden.
static func _spot(land: Dictionary, rng: RandomNumberGenerator, district: int, taken: Array, room: float, camps: float, path_min: float) -> Vector2:
	var box := _box(district)
	var p := box.get_center()
	for attempt in 600:
		var ease := 1.0 if attempt < 400 else 0.55  # settle for less in a crowded district
		p = (box.position + Vector2(rng.randf(), rng.randf()) * box.size).round()
		if taken.any(func(t): return t.distance_to(p) < 620.0 * ease):
			continue
		if land.sites.any(func(s): return Rect2(s.at - s.reach, s.reach * 2.0).grow(240.0 * ease).has_point(p)):
			continue
		if land.camps.any(func(c): return Vector2(c[0], c[1]).distance_to(p) < camps * ease):
			continue
		if land.paths.any(func(l): return Geometry2D.get_closest_point_to_segment(p, l[0], l[1]).distance_to(p) < path_min * ease):
			continue
		if land.f.any(func(f): return f.t == "leaves" and f.p.distance_to(p) < f.r + minf(room, 120.0) * ease):
			continue  # nothing is buried in a hiding patch
		if not Ecology.clear_of(Ecology.obstacles(land, Rect2(p, Vector2.ZERO).grow(300.0)), p, room):
			continue
		break
	taken.append(p)
	return p


## Adds everything to the layout. Called once each time the region is generated.
static func place(land: Dictionary, run_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("discovery %d" % run_seed)
	var taken: Array = [land.start]
	var base: int = land.get("base", 0)  # this region's first district
	var finds := {"landmarks": [], "clearings": [], "puzzles": [], "burrows": [], "seeds": [], "rares": [], "trails": []}
	var add: Array = []  # features, added once every spot is chosen
	for i in range(base * 2, base * 2 + 8):
		var p := _spot(land, rng, LANDMARKS[i][1], taken, 170.0, 480.0, 170.0)
		finds.landmarks.append({"id": "land %d" % i, "name": LANDMARKS[i][0], "district": LANDMARKS[i][1], "at": p, "parts": LANDMARKS[i][2]})
		add.append({"t": "rock", "p": p, "r": 33.0, "look": "meadow", "landmark": true})
	for i in range(base * 2, base * 2 + 8):
		var district: int = i / 2
		var p := _spot(land, rng, district, taken, 220.0, 520.0, 430.0)
		finds.clearings.append({"id": "cache %d" % i, "name": CLEARINGS[i], "district": district, "at": p})
		# A faint line of fallen petals leads in from the nearest trail.
		var from := p
		var nearest := INF
		for path in land.paths:
			var q := Geometry2D.get_closest_point_to_segment(p, path[0], path[1])
			if q.distance_to(p) < nearest:
				nearest = q.distance_to(p)
				from = q
		var solid: Array = Ecology.obstacles(land, Rect2(from, Vector2.ZERO).expand(p))
		var steps := int(from.distance_to(p) / 85.0)
		for k in range(1, steps):
			var at := from.lerp(p, float(k) / steps) + from.direction_to(p).orthogonal() * sin(k * 1.3) * 45.0
			if at.distance_to(p) > 180.0 and Ecology.clear_of(solid, at):
				finds.trails.append({"at": at, "district": district})
	for district in range(base, base + 4):
		var p := _spot(land, rng, district, taken, 210.0, 520.0, 260.0)
		var count := 3 if district % 4 < 2 else 4
		var order: Array = range(1, count + 1)
		for k in range(count - 1, 0, -1):
			var j := rng.randi() % (k + 1)
			var held = order[k]
			order[k] = order[j]
			order[j] = held
		var stones: Array = []
		for k in count:
			stones.append({"at": p + Vector2.from_angle(TAU * k / count - PI / 2.0) * 150.0, "pips": order[k]})
		finds.puzzles.append({"id": "puzzle %d" % district, "district": district, "at": p, "stones": stones})
	for n in range(base / 2, base / 2 + 2):
		var ends: Array = []
		for district in BURROWS[n]:
			var p := _spot(land, rng, district, taken, 160.0, 520.0, 300.0)
			ends.append(p)
			add.append({"t": "leaves", "p": p, "r": 85.0, "look": "grove"})
		finds.burrows.append({"id": "burrow %d" % n, "ends": ends})
	for district in range(base, base + 4):
		for i in SEEDS:
			var p := _spot(land, rng, district, taken, 40.0, 200.0, 120.0)
			finds.seeds.append({"id": "seed %d" % (district * SEEDS + i), "district": district, "at": p})
	for district in range(base, base + 4):
		var p := _spot(land, rng, district, taken, 120.0, 650.0, 200.0)
		# Its camp goes on the end of the list, so it saves and stays dead like any other.
		finds.rares.append({"id": "rare %d" % district, "district": district, "at": p, "name": RARES[district][1], "camp": land.camps.size()})
		land.camps.append([p.x, p.y, {RARES[district][0]: 1}, "rare %d" % district])
	land.f.append_array(add)
	land["finds"] = finds


static func found(w: Dictionary, id: String) -> bool:
	return w.get("found", []).has(id)


## Everything that counts towards a district, as ids.
static func wanted(finds: Dictionary, district: int) -> Array:
	var out: Array = []
	for kind in ["landmarks", "clearings", "puzzles", "seeds", "rares"]:
		for one in finds[kind]:
			if one.district == district:
				out.append(one.id)
	return out


## Places you can travel back to: the trailhead, and every landmark you have found.
static func waypoints(land: Dictionary, w: Dictionary) -> Array:
	var out: Array = [{"name": land.sites[0].name, "at": land.start}]
	for one in land.finds.landmarks:
		if found(w, one.id):
			out.append({"name": one.name, "at": one.at + Vector2(0, 110)})
	for village in land.get("towns", []):
		if found(w, "town %d" % village.i):
			out.append({"name": village.name, "at": village.at + Vector2(0, 250)})
	return out


# ---------------------------------------------------------------- playing

## Looks for anything the party has come upon. Called every frame on the host.
static func step(arena) -> void:
	if not arena.land_finds():
		return
	var land: Dictionary = arena.area_def()
	var finds: Dictionary = land.finds
	var w: Dictionary = arena.world_state()
	var walkers: Array = arena.actors.filter(func(a): return a.alive and a.team == 0 and a.kind == "wizard")
	var near := func(p: Vector2, reach: float) -> bool:
		return walkers.any(func(a): return absf(a.pos.x - p.x) < reach and a.pos.distance_to(p) < reach)
	for one in finds.landmarks:
		if not found(w, one.id) and near.call(one.at, SIGHT):
			_claim(arena, one.id, one.district, "Discovered %s. You can travel here from the map." % one.name, 15, 0)
	for one in finds.clearings:
		if not found(w, one.id) and near.call(one.at, NEAR):
			_claim(arena, one.id, one.district, "%s: a hidden cache!" % one.name, 30, 0)
			for a in walkers:
				arena.heal(a, a.max_hp * 0.3)
	for one in finds.puzzles:
		if not found(w, one.id):
			_puzzle(arena, one, walkers)
	for one in finds.seeds:
		if not found(w, one.id) and near.call(one.at, NEAR):
			var have: int = finds.seeds.filter(func(s): return s.district == one.district and found(w, s.id)).size() + 1
			_claim(arena, one.id, one.district, "A glimmer seed (%d of %d in %s)." % [have, SEEDS, Regions.DISTRICTS[one.district]], 4, 1 if have == SEEDS else 0)
	for one in finds.rares:
		if not found(w, one.id) and w.cleared.has(arena.World.camp_id(arena.area, one.camp)):
			_claim(arena, one.id, one.district, "The %s is beaten!" % one.name, 30, 1)
	# Burrows: step in one mouth, come out of the other. Step clear before it takes you again.
	var inside := false
	for one in finds.burrows:
		for k in 2:
			if not near.call(one.ends[k], NEAR):
				continue
			inside = true
			if not arena.burrow_used:
				arena.burrow_used = true
				if not found(w, one.id):
					_claim(arena, one.id, -1, "A hidden burrow!", 10, 0)
				arena.move_party(one.ends[1 - k])
				return
	if not inside:
		arena.burrow_used = false


## Touch the stones in the order of their spots; a wrong one starts it again.
static func _puzzle(arena, one: Dictionary, walkers: Array) -> void:
	if walkers.is_empty() or one.at.distance_to(walkers[0].pos) > 420.0:
		return
	var done: int = arena.puzzle_done.get(one.id, 0)
	for k in one.stones.size():
		var stone: Dictionary = one.stones[k]
		if not walkers.any(func(a): return a.pos.distance_to(stone.at) < NEAR):
			continue
		if stone.pips <= done or arena.puzzle_last == "%s %d" % [one.id, k]:
			return
		arena.puzzle_last = "%s %d" % [one.id, k]
		if stone.pips != done + 1:
			arena.puzzle_done[one.id] = 0
			arena.say(stone.at, "The stones go quiet.", Color(0.8, 0.7, 0.7))
			return
		arena.puzzle_done[one.id] = stone.pips
		arena.say(stone.at, "o".repeat(stone.pips), Color(0.7, 0.95, 1.0))
		if stone.pips == one.stones.size():
			_claim(arena, one.id, one.district, "The stones open their keeping!", 40, 1)
		return
	if arena.puzzle_last.begins_with(one.id + " "):
		arena.puzzle_last = ""


static func _claim(arena, id: String, district: int, message: String, xp: int, jelly: int) -> void:
	var w: Dictionary = arena.world_state()
	if not w.has("found"):
		w.found = []
	if w.found.has(id):
		return
	w.found.append(id)
	w.amber = int(w.get("amber", 0)) + int({"cache": 8, "puzzle": 10, "seed": 3, "rare": 10}.get(id.get_slice(" ", 0), 0))
	arena.banner = message
	arena.banner_t = 3.0
	arena.reward(xp, jelly)
	if district >= 0 and wanted(arena.area_def().finds, district).all(func(one): return w.found.has(one)) and not w.found.has("district %d" % district):
		w.found.append("district %d" % district)
		arena.banner = "Everything in %s is found!" % Regions.DISTRICTS[district]
		arena.banner_t = 5.0
		arena.reward(60, 2)
	arena.Run.save(arena)


# ---------------------------------------------------------------- the floor

## Flat on the ground, in both kinds of graphics.
static func draw_floor(c: CanvasItem, land: Dictionary, w: Dictionary, view: Rect2) -> void:
	var finds: Dictionary = land.finds
	var box := view.grow(180.0)
	for petal in finds.trails:
		if box.has_point(petal.at):
			var colour := Color(Regions.PETALS[petal.district], 0.8)
			c.draw_circle(petal.at, 5.0, colour)
			c.draw_circle(petal.at + Vector2(9, 6), 3.0, colour)
	for one in finds.clearings:
		if box.has_point(one.at):
			c.draw_arc(one.at, 130.0, 0.5, TAU - 0.5, 32, Color(Regions.PETALS[one.district], 0.35), 7.0)
			if not found(w, one.id):
				c.draw_circle(one.at, 17.0, Color(0.25, 0.14, 0.05))
				c.draw_circle(one.at, 11.0, Color(1.0, 0.82, 0.35))
	for one in finds.burrows:
		for p in one.ends:
			if box.has_point(p):
				c.draw_circle(p, 40.0, Color(0.28, 0.19, 0.1))
				c.draw_circle(p, 29.0, Color(0.05, 0.03, 0.02))
	for one in finds.puzzles:
		if not box.has_point(one.at):
			continue
		var open := found(w, one.id)
		c.draw_circle(one.at, 24.0, Color(0.18, 0.2, 0.26))
		c.draw_circle(one.at, 14.0, Color(0.5, 0.95, 1.0) if open else Color(0.35, 0.38, 0.45))
		for stone in one.stones:
			c.draw_circle(stone.at, 34.0, Color(0.46, 0.47, 0.52))
			for k in stone.pips:
				var pip: Vector2 = stone.at + Vector2((k - (stone.pips - 1) * 0.5) * 17.0, 0)
				c.draw_circle(pip, 8.0, Color(0.06, 0.1, 0.16))
				c.draw_circle(pip, 6.0, Color(0.75, 0.97, 1.0))


## What stands up, for flat graphics: in 3D these are models (discovery3d.gd).
static func draw_standing(c: CanvasItem, land: Dictionary, w: Dictionary, view: Rect2, time: float) -> void:
	var box := view.grow(120.0)
	for one in land.finds.landmarks:
		if box.has_point(one.at):
			var colour: Color = Regions.PETALS[one.district]
			for i in 6:
				c.draw_circle(one.at + Vector2.from_angle(TAU * i / 6.0) * 46.0, 24.0, Color(colour, 0.9))
			c.draw_circle(one.at, 30.0, Color(0.35, 0.3, 0.28))
	for one in land.finds.seeds:
		if box.has_point(one.at) and not found(w, one.id):
			var r := 7.0 + sin(time * 4.0 + one.at.x) * 2.0
			c.draw_circle(one.at, r + 5.0, Color(1.0, 0.95, 0.5, 0.25))
			c.draw_circle(one.at, r, Color(1.0, 0.95, 0.6))
