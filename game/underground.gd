extends RefCounted
## The Rootways: the underground beneath the First Meadow. One streamed area of chambers and tunnels,
## with a way down in every district. Walls are drawn round the open space; `field()` says how far a
## point is from it and is what really keeps bugs inside.
##
## Saved in the expedition's world state: `gates` (opened), `levers` (pulled), and `found` ("deep n").

const KEY := "underroot"
const HALF := Vector2(3600, 2400)
const CELL := 80.0       # the walls follow the open space at this grain
const TUNNEL := 125.0

const CHAMBERS := {
	"shaft0": {"name": "Buttercup Shaft", "at": Vector2(-2900, 1650), "r": 290.0, "tint": Color(0.36, 0.3, 0.18)},
	"shaft1": {"name": "Honey Shaft", "at": Vector2(2900, 1650), "r": 290.0, "tint": Color(0.4, 0.3, 0.14)},
	"shaft2": {"name": "Thistle Shaft", "at": Vector2(-2900, -1650), "r": 290.0, "tint": Color(0.2, 0.3, 0.25)},
	"shaft3": {"name": "Orchid Shaft", "at": Vector2(2900, -1650), "r": 290.0, "tint": Color(0.32, 0.22, 0.34)},
	"roots": {"name": "The Root Cavern", "at": Vector2(-1500, 1300), "r": 500.0, "tint": Color(0.3, 0.24, 0.16)},
	"mushrooms": {"name": "The Mushroom Chamber", "at": Vector2(0, 1600), "r": 460.0, "tint": Color(0.25, 0.22, 0.34)},
	"ants": {"name": "The Ant Galleries", "at": Vector2(1550, 1250), "r": 540.0, "tint": Color(0.38, 0.22, 0.14)},
	"lake": {"name": "The Still Lake", "at": Vector2(0, 0), "r": 720.0, "tint": Color(0.18, 0.26, 0.3)},
	"silk": {"name": "The Spider Tunnels", "at": Vector2(-1850, -150), "r": 500.0, "tint": Color(0.27, 0.27, 0.3)},
	"nest": {"name": "The Abandoned Nest", "at": Vector2(1850, -100), "r": 500.0, "tint": Color(0.34, 0.29, 0.2)},
	"deep": {"name": "The Tyrant's Hollow", "at": Vector2(0, -1600), "r": 500.0, "tint": Color(0.3, 0.16, 0.18)},
	"vault1": {"name": "The Glowcap Vault", "at": Vector2(-1350, -1350), "r": 270.0, "tint": Color(0.3, 0.3, 0.4)},
	"vault2": {"name": "The Lever Vault", "at": Vector2(1400, -1350), "r": 270.0, "tint": Color(0.4, 0.34, 0.18)},
	"vault3": {"name": "The Silk Larder", "at": Vector2(-3050, 250), "r": 270.0, "tint": Color(0.3, 0.3, 0.3)},
}
const TUNNELS := [["shaft0", "roots"], ["shaft1", "ants"], ["shaft2", "silk"], ["shaft3", "nest"],
	["roots", "mushrooms"], ["mushrooms", "ants"], ["roots", "lake"], ["ants", "lake"], ["silk", "lake"],
	["lake", "nest"], ["ants", "nest"], ["lake", "deep"], ["roots", "silk"], ["silk", "vault1"],
	["nest", "vault2"], ["silk", "vault3"]]
## Tunnels shut until something is done, by the pair of chambers they join.
const GATES := {"shortcut": ["roots", "silk"], "vault1": ["silk", "vault1"], "vault2": ["nest", "vault2"]}
## Each lever, where it stands, and the gate it helps to open: a gate wants all of its levers.
const LEVERS := [{"at": Vector2(-1780, 1500), "gate": "shortcut"}, {"at": Vector2(1780, 1500), "gate": "vault2"},
	{"at": Vector2(2120, -330), "gate": "vault2"}]
## The glowcaps: touch them smallest first.
const CAPS := [{"at": Vector2(-260, 1500), "pips": 3}, {"at": Vector2(230, 1450), "pips": 1},
	{"at": Vector2(270, 1810), "pips": 4}, {"at": Vector2(-200, 1820), "pips": 2}]
const WATER := 470.0     # the still lake, round its island and two causeways
const ISLAND := 150.0
const CAUSEWAY := 80.0

const CAMPS := [
	[-1420, 1180, {"cricket": 2}], [-1700, 1100, {"imp": 3}], [120, 1200, {"imp": 3}], [-60, 1900, {"spitter": 2}],
	[1350, 1050, {"imp": 4}], [1700, 1050, {"cricket": 2}], [-560, -360, {"spitter": 2}], [560, 380, {"cricket": 2}],
	[-1700, 100, {"trapdoor": 1}], [-2050, -380, {"imp": 3}], [1650, 80, {"imp": 3, "spitter": 1}],
	[-700, 700, {"imp": 2}], [700, -750, {"spitter": 2}], [-2900, 450, {"spitter": 2}], [-2250, 1450, {"imp": 2}],
]
## Chambers' own masters and their hoards: chest id, place, the camp, its name and how much stronger.
const HOARDS := [
	{"id": "deep tyrant", "at": Vector2(0, -1800), "lair": Vector2(0, -1530), "pack": {"brute": 1, "cricket": 2}, "name": "The Root Tyrant", "grow": 3.0, "gives": "part"},
	{"id": "deep brood", "at": Vector2(-2130, -30), "lair": Vector2(-1960, -30), "pack": {"trapdoor": 1}, "name": "The Broodmother", "grow": 2.6, "gives": "amber"},
	{"id": "deep grub", "at": Vector2(2150, 100), "lair": Vector2(1980, 100), "pack": {"brute": 1}, "name": "Old Grubmaw", "grow": 2.4, "gives": "amber"},
	{"id": "deep captain", "at": Vector2(1500, 1600), "lair": Vector2(1500, 1420), "pack": {"cricket": 1, "imp": 3}, "name": "Gallery Warden", "grow": 2.4, "gives": "xp"},
]
## Treasure with no master: behind a gate, or out on the island.
const CHESTS := [["deep vault1", Vector2(-1350, -1400), "part"], ["deep vault2", Vector2(1400, -1400), "shell"],
	["deep vault3", Vector2(-3100, 230), "amber"], ["deep island", Vector2(0, 0), "amber"]]


# ---------------------------------------------------------------- the shape of it

static func _mid(id: String) -> Vector2:
	return CHAMBERS[id].at


## How far outside the open space a point is; negative inside it. Gates are not counted.
static func field(p: Vector2) -> float:
	var best := INF
	var k := 0.0
	for id in CHAMBERS:
		var room: Dictionary = CHAMBERS[id]
		var off: Vector2 = p - room.at
		var d := off.length()
		k += 1.7
		if d - room.r * 1.14 < best:
			var a := off.angle()
			best = minf(best, d - room.r * (1.0 + 0.08 * sin(a * 3.0 + k) + 0.05 * sin(a * 5.0 + k * 2.0)))
	for pair in TUNNELS:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, _mid(pair[0]), _mid(pair[1]))) - TUNNEL)
	return best


## The line a shut gate lies along: across the middle of its tunnel.
static func gate_line(id: String) -> Array:
	var a := _mid(GATES[id][0])
	var b := _mid(GATES[id][1])
	var mid := a.lerp(b, (CHAMBERS[GATES[id][0]].r + (a.distance_to(b) - CHAMBERS[GATES[id][0]].r - CHAMBERS[GATES[id][1]].r) * 0.5) / a.distance_to(b))
	var across := a.direction_to(b).orthogonal() * (TUNNEL + 45.0)
	return [mid - across, mid + across]


## Segments round the open space, by walking a grid and joining where the field changes sign.
static func walls() -> Array:
	var out: Array = []
	var nx := int(HALF.x * 2.0 / CELL)
	var ny := int(HALF.y * 2.0 / CELL)
	var values := PackedFloat32Array()
	values.resize((nx + 1) * (ny + 1))
	for y in ny + 1:
		for x in nx + 1:
			values[y * (nx + 1) + x] = field(-HALF + Vector2(x, y) * CELL)
	for y in ny:
		for x in nx:
			var corners := [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x + 1, y + 1), Vector2i(x, y + 1)]
			var cuts: Array = []
			for i in 4:
				var c: Vector2i = corners[i]
				var e: Vector2i = corners[(i + 1) % 4]
				var u := values[c.y * (nx + 1) + c.x]
				var v := values[e.y * (nx + 1) + e.x]
				if (u < 0.0) != (v < 0.0):
					cuts.append(-HALF + Vector2(c).lerp(Vector2(e), u / (u - v)) * CELL)
			for i in range(0, cuts.size() - 1, 2):
				if cuts[i].distance_to(cuts[i + 1]) > 3.0:
					out.append({"t": "wall", "a": cuts[i], "b": cuts[i + 1], "cave": true, "look": "earth"})
	return out


static var _walls: Array = []  # the same every run, so worked out once


static func build(_run_seed: int) -> Dictionary:
	if _walls.is_empty():
		_walls = walls()
	var area := {"name": "The Rootways", "theme": "earth", "half": HALF, "start": _mid("shaft0") + Vector2(0, 90), "exits": "",
		"sites": [], "paths": [], "camps": [], "chests": [], "links": [], "spots": [], "f": [], "chiefs": {}, "aggro": 270.0}
	for id in CHAMBERS:
		var room: Dictionary = CHAMBERS[id]
		area.sites.append({"id": "deep " + id, "name": room.name, "at": room.at, "reach": Vector2.ONE * room.r * 0.8, "theme": "earth", "major": false, "lair": false, "fixed": true})
	area.f.append_array(_walls)
	for id in GATES:
		var line := gate_line(id)
		area.f.append({"t": "wall", "a": line[0], "b": line[1], "cave": true, "gate": id, "look": "earth"})
	# Traps: snapping roots, spore vents, a falling roof, a rolling stone and sticky silk.
	for p in [Vector2(-1330, 1420), Vector2(-1650, 1330)]:
		area.f.append({"t": "flytrap", "p": p, "r": 52.0})
	for i in 4:
		area.f.append({"t": "vent", "p": _mid("mushrooms") + Vector2.from_angle(TAU * i / 4.0) * 165.0, "r": 62.0, "period": 4.5, "phase": i * 1.1})
	area.f.append({"t": "cavein", "p": _mid("nest") + Vector2(-60, -60), "r": 300.0})
	area.f.append({"t": "pit", "box": Rect2(_mid("nest") + Vector2(-190, 150), Vector2(170, 120))})
	area.f.append({"t": "roller", "a": _mid("ants") + Vector2(-390, -140), "b": _mid("ants") + Vector2(390, -140), "r": 55.0, "w": 80.0, "period": 4.6, "phase": 0.0})
	for p in [Vector2(-1760, -360), Vector2(-2040, 190)]:
		area.f.append({"t": "sundew", "p": p, "r": 85.0})
	for p in [Vector2(-1260, 1080), Vector2(-1760, 1560), Vector2(1200, 1400), Vector2(1900, 1300), Vector2(-160, -1350), Vector2(220, -1420), Vector2(2000, -420)]:
		area.f.append({"t": "rock", "p": p, "r": 48.0})
	for camp in CAMPS:
		area.camps.append([camp[0], camp[1], camp[2], ""])
	for hoard in HOARDS:
		area.chiefs[area.camps.size()] = [hoard.name, hoard.grow]
		area.camps.append([hoard.lair.x, hoard.lair.y, hoard.pack, hoard.id])
		area.chests.append({"id": hoard.id, "at": hoard.at, "gives": hoard.gives, "major": false, "guarded": true})
	for chest in CHESTS:
		area.chests.append({"id": chest[0], "at": chest[1], "gives": chest[2], "major": false, "guarded": false})
	return area


# ---------------------------------------------------------------- the ways down

## One entrance in each district of the meadow, each to its own shaft. Laid after everything else.
static func entrances(land: Dictionary, under: Dictionary, run_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("rootways %d" % run_seed)
	var busy: Array = []
	for kind in ["landmarks", "clearings", "puzzles", "seeds", "rares"]:
		for one in land.finds[kind]:
			busy.append(one.at)
	for one in land.finds.burrows:
		busy.append_array(one.ends)
	for stages in land.quests.values():
		for spot in stages:
			busy.append_array(spot.get("points", []))
			if spot.has("at"):
				busy.append(spot.at)
	var ways: Array = []
	for district in 4:
		var side := Vector2(1 if district % 2 else -1, -1 if district >= 2 else 1)
		var p: Vector2 = side * land.half * 0.5
		for attempt in 6000:
			var try: Vector2 = (side * Vector2(rng.randf_range(0.08, 0.92), rng.randf_range(0.08, 0.9)) * land.half).round()
			var room := 1.0 if attempt < 2500 else 0.5
			if land.sites.any(func(s): return Rect2(s.at - s.reach, s.reach * 2.0).grow(190.0).has_point(try)):
				continue
			if land.camps.any(func(c): return Vector2(c[0], c[1]).distance_to(try) < 480.0 * room):
				continue
			if land.towns.any(func(t): return t.at.distance_to(try) < 700.0):
				continue
			if busy.any(func(o): return o.distance_to(try) < 260.0 * room):
				continue
			if land.f.any(func(f):
				if f.has("box"):
					return f.box.grow(170.0).has_point(try)
				if f.has("a"):
					return Geometry2D.get_closest_point_to_segment(try + Vector2(0, 60), f.a, f.b).distance_to(try + Vector2(0, 60)) < 150.0
				return f.has("p") and f.p.distance_to(try + Vector2(0, 50)) < f.get("r", 20.0) + 130.0):
				continue
			p = try
			break
		ways.append(p)
		var shaft := _mid("shaft%d" % district)
		land.links.append({"kind": "burrow", "box": Rect2(p - Vector2(65, 70), Vector2(130, 110)), "to": KEY, "at": shaft + Vector2(0, 80), "msg": "Down into the Rootways"})
		under.links.append({"kind": "stairs", "box": Rect2(shaft + Vector2(-55, -190), Vector2(110, 110)), "to": "first_meadow", "at": p + Vector2(0, 150), "msg": "Back up into the light"})
	land["ways_down"] = ways


# ---------------------------------------------------------------- playing

static func opened(w: Dictionary, gate: String) -> bool:
	return w.get("gates", []).has(gate)


static func _open(arena, w: Dictionary, gate: String, message: String) -> void:
	var gates: Array = w.get("gates", [])
	gates.append(gate)
	w.gates = gates
	arena.banner = message
	arena.banner_t = 3.5
	arena.shake = maxf(arena.shake, 6.0)
	Game.sfx("win", arena.me.pos)
	arena.Run.save(arena)


static func _discover(arena, w: Dictionary, n: int) -> void:
	var found: Array = w.get("found", [])
	if not found.has("deep %d" % n):
		found.append("deep %d" % n)
		w.found = found
		arena.banner = "A way into the Rootways" if arena.area != KEY else CHAMBERS["shaft%d" % n].name
		arena.banner_t = 3.0


static func in_water(p: Vector2) -> bool:
	var off := p - _mid("lake")
	return off.length() < WATER and off.length() > ISLAND and absf(off.x) > CAUSEWAY and absf(off.y) > CAUSEWAY


## The ways down are noticed from the meadow too.
static func look(arena) -> void:
	var ways: Array = arena.area_def().get("ways_down", [])
	for i in ways.size():
		if arena.me.pos.distance_to(ways[i]) < 330.0:
			_discover(arena, arena.world_state(), i)


static func step(arena) -> void:
	var w: Dictionary = arena.world_state()
	# Gates that have been opened stop being walls; the route grid has to hear about it.
	var changed := false
	for f in arena.map.everything:
		if f.has("gate") and opened(w, f.gate) and not f.get("open", false):
			f.open = true
			changed = true
	if changed:
		arena.map.grid = null
		arena.map._tall = 1
		arena.map.scouted = 0
		arena.map.known.clear()
		arena.map.routes.clear()
	# Nobody leaves the open space or slips past a shut gate, however hard they are thrown.
	var shut: Array = GATES.keys().filter(func(id): return not opened(w, id)).map(func(id): return gate_line(id))
	for a in arena.actors:
		if not a.alive:
			continue
		var over: float = field(a.pos) + a.radius * 0.6
		if over > 0.0:
			var away := Vector2(field(a.pos + Vector2(8, 0)) - field(a.pos - Vector2(8, 0)), field(a.pos + Vector2(0, 8)) - field(a.pos - Vector2(0, 8)))
			a.pos -= away.normalized() * over
			a.knock *= 0.5
		for line in shut:
			var near := Geometry2D.get_closest_point_to_segment(a.pos, line[0], line[1])
			var gap: float = a.pos.distance_to(near)
			if gap < a.radius + 14.0:
				var back: Vector2 = near.direction_to(a.pos) if gap > 0.5 else Vector2.DOWN
				a.pos = near + back * (a.radius + 14.0)
				a.knock = Vector2.ZERO
		if in_water(a.pos) and not a.flies():
			arena.impair(a, "slow", 0.15, null, "water")
	var me = arena.me
	for i in 4:
		if me.pos.distance_to(_mid("shaft%d" % i)) < 320.0:
			_discover(arena, w, i)
	for i in LEVERS.size():
		var pulled: Array = w.get("levers", [])
		if pulled.has(float(i)) or pulled.has(i) or me.pos.distance_to(LEVERS[i].at) > 55.0:
			continue
		pulled.append(i)
		w.levers = pulled
		var gate: String = LEVERS[i].gate
		var wanted := range(LEVERS.size()).filter(func(k): return LEVERS[k].gate == gate)
		var left := wanted.filter(func(k): return not (pulled.has(k) or pulled.has(float(k)))).size()
		if left == 0:
			_open(arena, w, gate, "Stone grinds somewhere: a way has opened.")
		else:
			arena.banner = "The lever holds. Something still waits for another."
			arena.banner_t = 3.0
			arena.Run.save(arena)
	if not opened(w, "vault1"):
		_caps(arena, w)


static func _caps(arena, w: Dictionary) -> void:
	var done: int = arena.puzzle_done.get("caps", 0)
	var me = arena.me
	for k in CAPS.size():
		var cap: Dictionary = CAPS[k]
		if me.pos.distance_to(cap.at) >= 55.0:
			continue
		if cap.pips <= done or arena.puzzle_last == "caps %d" % k:
			return
		arena.puzzle_last = "caps %d" % k
		if cap.pips != done + 1:
			arena.puzzle_done["caps"] = 0
			arena.say(cap.at, "The glowcaps dim.", Color(0.8, 0.7, 0.8))
			return
		arena.puzzle_done["caps"] = cap.pips
		arena.say(cap.at, "o".repeat(cap.pips), Color(0.7, 1.0, 0.9))
		if cap.pips == CAPS.size():
			_open(arena, w, "vault1", "The glowcaps sing: a way has opened.")
		return
	if arena.puzzle_last.begins_with("caps "):
		arena.puzzle_last = ""


# ---------------------------------------------------------------- the floor

static func draw_land(c: CanvasItem, blob: Callable) -> void:
	c.draw_rect(Rect2(-HALF - Vector2(900, 700), HALF * 2.0 + Vector2(1800, 1400)), Color(0.055, 0.04, 0.035))
	for pair in TUNNELS:
		c.draw_line(_mid(pair[0]), _mid(pair[1]), Color(0.27, 0.2, 0.14), TUNNEL * 2.0 + 30.0)
	for id in CHAMBERS:
		var room: Dictionary = CHAMBERS[id]
		c.draw_circle(room.at, room.r * 1.08, Color(0.27, 0.2, 0.14))
		blob.call(c, room.at, room.r * 0.95, Color(room.tint, 0.95))
	var lake := _mid("lake")
	c.draw_circle(lake, WATER + 16.0, Color(0.33, 0.3, 0.24))
	c.draw_circle(lake, WATER, Color(0.07, 0.24, 0.33))
	blob.call(c, lake + Vector2(-90, -110), WATER * 0.7, Color(0.16, 0.45, 0.52, 0.5))
	c.draw_rect(Rect2(lake - Vector2(WATER + 8.0, CAUSEWAY), Vector2(WATER * 2.0 + 16.0, CAUSEWAY * 2.0)), Color(0.3, 0.25, 0.18))
	c.draw_rect(Rect2(lake - Vector2(CAUSEWAY, WATER + 8.0), Vector2(CAUSEWAY * 2.0, WATER * 2.0 + 16.0)), Color(0.3, 0.25, 0.18))
	c.draw_circle(lake, ISLAND, Color(0.3, 0.25, 0.18))
	# Silk strung over the spiders' floor.
	var silk := _mid("silk")
	for i in 14:
		var way := Vector2.from_angle(TAU * i / 14.0)
		c.draw_line(silk, silk + way * 450.0, Color(0.9, 0.93, 1.0, 0.14), 3.0)
	for ring in [120.0, 220.0, 330.0, 430.0]:
		c.draw_arc(silk, ring, 0.0, TAU, 40, Color(0.9, 0.93, 1.0, 0.12), 3.0)


## Pebbles and patches of glowing mould, a tile at a time.
static func draw_tile(c: CanvasItem, tile: Rect2, blob: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("rootways %s" % tile.position)
	for i in 70:
		var p := tile.position + Vector2(rng.randf(), rng.randf()) * tile.size
		if field(p) < -20.0 and not in_water(p):
			c.draw_rect(Rect2(p, Vector2(8, 6) if i % 3 else Vector2(15, 7)), Color(0.18, 0.13, 0.09) if i % 2 else Color(0.42, 0.34, 0.24))
	for i in 5:
		var mid := tile.position + Vector2(rng.randf(), rng.randf()) * tile.size
		var glow: Color = [Color(0.35, 0.95, 0.8), Color(0.7, 0.55, 1.0), Color(0.95, 0.85, 0.4)][rng.randi() % 3]
		for k in 6:
			var p := mid + Vector2(rng.randf_range(-60, 60), rng.randf_range(-45, 45))
			if field(p) < -15.0:
				blob.call(c, p, 7.0, Color(glow, 0.25))
				blob.call(c, p, 2.6, Color(glow, 0.9))


## Levers, glowcaps and the bars of shut gates, flat on the ground in both kinds of graphics.
static func draw_floor(c: CanvasItem, arena, view: Rect2) -> void:
	var w: Dictionary = arena.world_state()
	var box := view.grow(200.0)
	for i in LEVERS.size():
		var at: Vector2 = LEVERS[i].at
		if box.has_point(at):
			var down: bool = w.get("levers", []).has(i) or w.get("levers", []).has(float(i))
			c.draw_circle(at, 30.0, Color(0.16, 0.12, 0.08))
			c.draw_line(at, at + (Vector2(26, 14) if down else Vector2(-6, -34)), Color(0.75, 0.55, 0.3), 9.0)
			c.draw_circle(at + (Vector2(26, 14) if down else Vector2(-6, -34)), 9.0, Color(0.5, 1.0, 0.6) if down else Color(1.0, 0.7, 0.3))
	for cap in CAPS:
		if box.has_point(cap.at):
			var lit: bool = opened(w, "vault1") or arena.puzzle_done.get("caps", 0) >= cap.pips
			c.draw_circle(cap.at, 34.0 + cap.pips * 5.0, Color(0.35, 0.95, 0.8, 0.5 if lit else 0.18))
			for k in cap.pips:
				var pip: Vector2 = cap.at + Vector2((k - (cap.pips - 1) * 0.5) * 17.0, 46.0 + cap.pips * 4.0)
				c.draw_circle(pip, 7.0, Color(0.8, 1.0, 0.95))
	for id in GATES:
		var line := gate_line(id)
		if not opened(w, id) and box.has_point(line[0].lerp(line[1], 0.5)):
			for k in 9:
				c.draw_circle(line[0].lerp(line[1], k / 8.0), 17.0, Color(0.4, 0.28, 0.16))
