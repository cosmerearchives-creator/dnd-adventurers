extends RefCounted
## The Midnight Fen, the Great Wilds' third region: east of the Ancient Woodland, through a pass that
## opens when Old Thousandfoot falls. Its four great sites are the Adventure fen's, with their rules
## (fen.gd); its creatures and the False Moon are the fen's too.
##
## Hazards, like the woodland's, are not map features. Deep mire slows whoever wades it (fliers are
## spared). A wisp circles its spot and burns on touch. Both run off the expedition's clock.

const First = preload("res://firstmeadow.gd")
const Town = preload("res://town.gd")
const Wood = preload("res://woodland.gd")

const HALF := First.HALF
const ROWS := [
	["m_landing", "m_nest", "m_snail", "m_shallows", "m_nest", "m_pond", "m_boardwalk", "m_well"],
	["m_pond", "lanterns", "m_husk", "m_stone", "m_nest", "m_shallows", "cathedral", "m_nest"],
	["m_well", "m_shallows", "m_nest", "m_boardwalk", "m_well", "m_landing", "m_snail", "m_stone"],
	["m_husk", "m_boardwalk", "m_well", "m_landing", "m_stone", "m_nest", "m_shallows", "m_husk"],
	["m_nest", "mirrorpool", "m_shallows", "m_nest", "m_snail", "m_boardwalk", "festival", "m_nest"],
	["m_stone", "m_landing", "m_well", "m_husk", "m_shallows", "m_nest", "m_pond", "m_gate"],
]
const PASS_OUT := Vector2(7080, 0)   # where the pass stands in the woodland
const PASS_IN := Vector2(-7080, 0)   # and in the fen

const WISP_ORBIT := 150.0
const WISP_SPEED := 1.1              # radians a second
const WISP_REACH := 34.0
const WISP_REST := 1.5               # seconds before the same wisp burns again
const MIRE_DRAG := 0.55


static func layout() -> Dictionary:
	return First.layout(ROWS)


static func sites(known: Dictionary) -> Dictionary:
	var defs := {}
	defs.m_landing = {"name": "Drowned Landing", "theme": "fen", "camps": [[0, 0, {"imp": 2}]],
		"f": Wood._ring_of("rock", 5, 390.0, 40.0, 0.3) + Wood._ring_of("leaves", 3, 220.0, 105.0)}
	defs.m_shallows = {"name": "Sedge Shallows", "theme": "fen", "camps": [[-190, 110, {"imp": 2}], [200, -100, {"spitter": 1}]],
		"f": Wood._ring_of("leaves", 7, 280.0, 115.0)}
	var boards := []
	for s in [-1, 1]:
		boards.append({"t": "wall", "a": Vector2(-400, s * 150), "b": Vector2(-70, s * 150)})
		boards.append({"t": "wall", "a": Vector2(70, s * 150), "b": Vector2(400, s * 150)})
	defs.m_boardwalk = {"name": "Old Boardwalk", "theme": "fen", "camps": [[0, 0, {"imp": 2, "spitter": 1}], [230, 260, {"lure": 1}]], "f": boards}
	defs.m_gate = {"name": "The Sunken Stair", "theme": "fen", "camps": [], "f": Wood._ring_of("rock", 7, 300.0, 52.0, -PI / 2.0 + 0.45),
		"links": [{"kind": "burrow", "box": Rect2(-65, -70, 130, 110), "to": "drownedmoon", "at": Vector2(0, 480), "petals": 3, "msg": "The water goes still. Something bright waits below."}]}
	for pair in [["nest", "Rival's Raft"], ["pond", "Still Water"], ["well", "Dew Well"], ["husk", "Drifted Husk"], ["snail", "Trader Snail"], ["stone", "Sunken Stone"]]:
		var copy: Dictionary = known[pair[0]].duplicate(true)
		copy.name = pair[1]
		copy.theme = "fen"
		defs["m_" + pair[0]] = copy
	return defs


## The pass from the woodland, a way down to the Rootways, and the hazards.
static func connect_lands(wood: Dictionary, fen: Dictionary, under: Dictionary, run_seed: int) -> void:
	Town._clear(wood, PASS_OUT, 260.0)
	Town._clear(fen, PASS_IN, 260.0)
	wood.links.append({"kind": "pass", "box": Rect2(PASS_OUT - Vector2(70, 140), Vector2(140, 280)), "to": "marsh", "at": PASS_IN + Vector2(240, 0),
		"flag": "wood_boss", "shut": "Black water bars the way. It will drain when Old Thousandfoot falls.", "msg": "The Midnight Fen"})
	fen.links.append({"kind": "pass", "box": Rect2(PASS_IN - Vector2(70, 140), Vector2(140, 280)), "to": "woodland", "at": PASS_OUT - Vector2(240, 0), "msg": "The Ancient Woodland"})
	wood.paths.append([PASS_OUT - Vector2(120, 0), wood.sites[23].at])
	fen.paths.append([PASS_IN + Vector2(120, 0), fen.sites[16].at])
	fen["start"] = PASS_IN + Vector2(240, 0)
	# Down to the Root Cavern, and back up.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("fen %d" % run_seed)
	var down := Wood._open_spot(fen, rng, [], 300.0)
	var cave: Vector2 = load("res://underground.gd").CHAMBERS.roots.at + Vector2(230, 180)
	fen.links.append({"kind": "burrow", "box": Rect2(down - Vector2(65, 70), Vector2(130, 110)), "to": "underroot", "at": cave + Vector2(0, 150), "msg": "The water drains down among the roots"})
	under.links.append({"kind": "stairs", "box": Rect2(cave - Vector2(55, 55), Vector2(110, 110)), "to": "marsh", "at": down + Vector2(0, 150), "msg": "Up into the fen"})
	fen["ways_down"] = []
	var haz: Array = []
	var taken: Array = [down, fen.start]
	for i in 60:
		haz.append({"t": "mire", "p": Wood._open_spot(fen, rng, taken, 150.0), "r": 105.0 + rng.randf() * 55.0})
	for i in 45:
		haz.append({"t": "wisp", "p": Wood._open_spot(fen, rng, taken, WISP_ORBIT), "phase": rng.randf() * TAU})
	fen["hazards"] = haz


static func wisp_at(h: Dictionary, clock: float) -> Vector2:
	return h.p + Vector2.from_angle(clock * WISP_SPEED + h.phase) * Vector2(WISP_ORBIT, WISP_ORBIT * 0.7)


## Called every frame on the host while in the fen.
static func step(arena) -> void:
	if arena.area != "marsh":
		return
	var clock: float = float(arena.world_state().get("clock", 0.0))
	var haz: Array = arena.area_def().hazards
	for a in arena.actors:
		a.wade = 1.0
	for i in haz.size():
		var h: Dictionary = haz[i]
		if absf(h.p.x - arena.me.pos.x) > 1600.0 or absf(h.p.y - arena.me.pos.y) > 1200.0:
			continue
		if h.t == "mire":
			for a in arena.actors:
				if a.alive and not a.flies() and not a.boss() and a.dodge_t <= 0.0 and a.pos.distance_to(h.p) < h.r:
					a.wade = MIRE_DRAG
			continue
		var at := wisp_at(h, clock)
		var key := "wisp%d" % i
		if clock - float(arena.burst.get(key, -100.0)) < WISP_REST:
			continue
		for a in arena.actors:
			if a.alive and a.team == 0 and not a.under and a.dodge_t <= 0.0 and a.pos.distance_to(at) < WISP_REACH + a.radius:
				arena.burst[key] = clock
				arena.hit(a, 8.0, at.direction_to(a.pos) * 260.0, null)
				arena._ring(at, 62.0, Color(0.45, 1.0, 0.9))
				Game.sfx("boom", at)
				break


## Flat on the ground in both kinds of graphics.
static func draw_floor(c: CanvasItem, area: String, land: Dictionary, w: Dictionary, view: Rect2) -> void:
	if area != "marsh":
		return
	var clock: float = float(w.get("clock", 0.0))
	var Fen = load("res://fen.gd")
	for h in land.hazards:
		if not view.grow(220.0).has_point(h.p):
			continue
		if h.t == "mire":
			var rim := PackedVector2Array()
			for i in 28:
				var a := TAU * i / 28.0
				rim.append(h.p + Vector2.from_angle(a) * h.r * (1.0 + 0.09 * sin(5.0 * a + h.p.x)))
			c.draw_colored_polygon(rim, Color(0.03, 0.05, 0.09, 0.85))
			rim.append(rim[0])
			c.draw_polyline(rim, Color(0.3, 0.45, 0.35), 5.0)
			for i in 4:  # slow bubbles
				var k := fmod(clock * 0.5 + i * 0.27, 1.0)
				c.draw_arc(h.p + Vector2.from_angle(i * 2.3 + h.p.y) * h.r * 0.55, 4.0 + 9.0 * k, 0.0, TAU, 12, Color(0.55, 0.75, 0.6, 1.0 - k), 2.0)
		else:
			c.draw_arc(h.p, WISP_ORBIT * 0.85, 0.0, TAU, 48, Color(0.4, 0.9, 0.85, 0.14), 3.0)
			for k in range(1, 5):
				c.draw_circle(wisp_at(h, clock - k * 0.11), 11.0 - 2.0 * k, Color(0.45, 1.0, 0.9, 0.4 - 0.07 * k))
			Fen.dot_light(c, wisp_at(h, clock), Color(0.45, 1.0, 0.9), 11.0 + 2.0 * sin(clock * 7.0 + h.phase))
