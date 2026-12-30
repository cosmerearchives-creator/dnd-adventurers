extends RefCounted
## The Ancient Woodland, the Great Wilds' second region: the same size as the First Meadow and east of
## it, through a pass that opens when the Orchid Mantis falls. Its sites have ids of their own
## ("w_..."), as what you have opened and seen is remembered by those ids across both regions.
##
## Hazards are not map features (nothing steers round them). Puffballs burst into a choking cloud when
## brushed; dead wood drops from the canopy on a fixed beat. Both run off the expedition's clock, so a
## friend's screen shows the same thing.

const First = preload("res://firstmeadow.gd")
const Town = preload("res://town.gd")

const HALF := First.HALF
const ROWS := [
	["w_grove", "w_nest", "w_snail", "w_thicket", "w_nest", "w_pond", "w_logs", "w_well"],
	["w_pond", "w_roots", "w_husk", "w_stone", "w_nest", "w_thicket", "w_fallen", "w_nest"],
	["w_well", "w_thicket", "w_nest", "w_logs", "w_well", "w_grove", "w_snail", "w_stone"],
	["w_husk", "w_logs", "w_well", "w_grove", "w_stone", "w_nest", "w_thicket", "w_husk"],
	["w_nest", "w_fungal", "w_thicket", "w_nest", "w_snail", "w_logs", "w_hollow", "w_nest"],
	["w_stone", "w_grove", "w_well", "w_husk", "w_thicket", "w_nest", "w_pond", "w_gate"],
]
const PASS_OUT := Vector2(7080, 0)    # where the pass stands in the First Meadow
const PASS_IN := Vector2(-7080, 0)    # and in the woodland
const HEART_NEEDED := 3

const PUFF_REACH := 62.0
const PUFF_SWELL := 0.7
const PUFF_BURST := 108.0
const PUFF_REGROW := 14.0
const FALL_WARN := 1.2
const FALL_REACH := 96.0


static func layout() -> Dictionary:
	return First.layout(ROWS)


static func _ring_of(t: String, n: int, far: float, r: float, turn := 0.0) -> Array:
	var out: Array = []
	for i in n:
		out.append({"t": t, "p": (Vector2.from_angle(TAU * i / n + turn) * far).round(), "r": r})
		if t == "tree":
			out[-1].canopy = 120
	return out


static func sites(known: Dictionary) -> Dictionary:
	var defs := {}
	var grove: Array = _ring_of("tree", 7, 400.0, 46.0, 0.3)
	defs.w_grove = {"name": "Old Grove", "theme": "woodland", "camps": [[0, 0, {"imp": 2}]], "f": grove + _ring_of("leaves", 3, 210.0, 100.0)}
	defs.w_thicket = {"name": "Fern Thicket", "theme": "woodland", "camps": [[-190, 110, {"imp": 2}], [200, -100, {"spitter": 1}]],
		"f": _ring_of("leaves", 6, 260.0, 112.0) + _ring_of("rock", 3, 410.0, 44.0, 0.5)}
	var logs := []
	for s in [-1, 1]:
		logs.append({"t": "wall", "a": Vector2(-390, s * 190), "b": Vector2(60, s * 190)})
		logs.append({"t": "wall", "a": Vector2(160, s * 60), "b": Vector2(390, s * 290)})
	defs.w_logs = {"name": "Deadwood Run", "theme": "woodland", "camps": [[0, 0, {"imp": 2, "spitter": 1}]], "f": logs}
	# The four great sites; three of their hearts open the lair.
	var roots := []
	for i in 6:
		var way := Vector2.from_angle(TAU * i / 6.0)
		roots.append({"t": "wall", "a": (way * 190.0).round(), "b": (way * 450.0).round()})
	defs.w_roots = {"name": "The Root Knot", "theme": "woodland", "major": true, "guarded": true, "chest": [0, 0, "part"],
		"camps": [[260, 150, {"brute": 1}], [-260, -150, {"spitter": 2}], [0, -330, {"imp": 3}]], "f": roots}
	var fallen := [{"t": "wall", "a": Vector2(-470, -60), "b": Vector2(-90, -60)}, {"t": "wall", "a": Vector2(90, -60), "b": Vector2(470, -60)},
		{"t": "wall", "a": Vector2(-260, 240), "b": Vector2(260, 240)}]
	defs.w_fallen = {"name": "The Fallen Giant", "theme": "woodland", "major": true, "guarded": true, "chest": [0, -240, "shell"],
		"camps": [[-220, -240, {"brute": 1}], [220, -240, {"rival": 1}], [0, 90, {"imp": 3}]], "f": fallen + _ring_of("leaves", 2, 420.0, 100.0)}
	defs.w_fungal = {"name": "The Fungal Cathedral", "theme": "woodland", "major": true, "guarded": true, "chest": [0, 0, "amber"],
		"camps": [[0, -230, {"spitter": 2}], [230, 140, {"imp": 3}], [-230, 140, {"brute": 1}]], "f": _ring_of("rock", 8, 440.0, 58.0, 0.4)}
	defs.w_hollow = {"name": "The Hollow Trunk", "theme": "woodland", "major": true, "guarded": true, "chest": [0, -60, "part"],
		"camps": [[0, 170, {"brute": 1, "imp": 1}], [-250, -60, {"rival": 1}], [250, -60, {"spitter": 2}]],
		"f": _ring_of("tree", 10, 420.0, 56.0, 0.31)}
	defs.w_gate = {"name": "The Rotting Stair", "theme": "woodland", "camps": [], "f": _ring_of("rock", 7, 300.0, 52.0, -PI / 2.0 + 0.45),
		"links": [{"kind": "burrow", "box": Rect2(-65, -70, 130, 110), "to": "rotheart", "at": Vector2(0, 480), "need": "heartwood", "petals": HEART_NEEDED, "msg": "Something vast turns under the roots."}]}
	# The meadow's small places again, under woodland names.
	for pair in [["nest", "Rival's Hollow"], ["pond", "Black Pool"], ["well", "Sap Well"], ["husk", "Old Husk"], ["snail", "Trader Snail"], ["stone", "Standing Stone"]]:
		var copy: Dictionary = known[pair[0]].duplicate(true)
		copy.name = pair[1]
		copy.theme = "woodland"
		defs["w_" + pair[0]] = copy
	return defs


## The pass between the regions, a way down from the woodland to the Rootways, and the hazards.
static func connect_lands(meadow: Dictionary, wood: Dictionary, under: Dictionary, run_seed: int) -> void:
	for pair in [[meadow, PASS_OUT], [wood, PASS_IN]]:
		var land: Dictionary = pair[0]
		Town._clear(land, pair[1], 260.0)
	var out_box := Rect2(PASS_OUT - Vector2(70, 140), Vector2(140, 280))
	var in_box := Rect2(PASS_IN - Vector2(70, 140), Vector2(140, 280))
	meadow.links.append({"kind": "pass", "box": out_box, "to": "woodland", "at": PASS_IN + Vector2(240, 0), "flag": "boss",
		"shut": "Thorns bar the pass. They will part when the Orchid Mantis falls.", "msg": "The Ancient Woodland"})
	wood.links.append({"kind": "pass", "box": in_box, "to": "first_meadow", "at": PASS_OUT - Vector2(240, 0), "msg": "The First Meadow"})
	wood.paths.append([PASS_IN + Vector2(120, 0), wood.sites[16].at])
	wood["start"] = PASS_IN + Vector2(240, 0)
	# Down into the Abandoned Nest, and back up.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("woodland %d" % run_seed)
	var down := _open_spot(wood, rng, [], 300.0)
	var nest: Vector2 = load("res://underground.gd").CHAMBERS.nest.at
	wood.links.append({"kind": "burrow", "box": Rect2(down - Vector2(65, 70), Vector2(130, 110)), "to": "underroot", "at": nest + Vector2(0, 90), "msg": "Down among the deepest roots"})
	under.links.append({"kind": "stairs", "box": Rect2(nest + Vector2(-55, -230), Vector2(110, 110)), "to": "woodland", "at": down + Vector2(0, 150), "msg": "Up into the woodland"})
	wood["ways_down"] = []
	var haz: Array = []
	var taken: Array = [down, wood.start]
	for i in 70:
		haz.append({"t": "puff", "p": _open_spot(wood, rng, taken, 90.0)})
	# A thick bed of them in the Fungal Cathedral.
	for site in wood.sites:
		if site.id.begins_with("w_fungal"):
			for i in 9:
				haz.append({"t": "puff", "p": site.at + Vector2.from_angle(TAU * i / 9.0 + 0.2) * (185.0 + 70.0 * (i % 2))})
	for i in 40:
		haz.append({"t": "fall", "p": _open_spot(wood, rng, taken, 130.0), "period": 7.0 + rng.randf() * 3.0, "phase": rng.randf() * 7.0})
	wood["hazards"] = haz


static func _open_spot(land: Dictionary, rng: RandomNumberGenerator, taken: Array, room: float) -> Vector2:
	var p := Vector2.ZERO
	for attempt in 600:
		p = Vector2(rng.randf_range(-0.92, 0.92) * HALF.x, rng.randf_range(-0.9, 0.9) * HALF.y).round()
		if taken.any(func(t): return t.distance_to(p) < 260.0):
			continue
		if land.sites.any(func(s): return Rect2(s.at - s.reach, s.reach * 2.0).grow(room).has_point(p)):
			continue
		if land.towns.any(func(t): return t.at.distance_to(p) < 640.0):
			continue
		if land.camps.any(func(c): return Vector2(c[0], c[1]).distance_to(p) < 240.0):
			continue
		if land.f.any(func(f):
			if f.has("box"):
				return f.box.grow(90.0).has_point(p)
			if f.has("a"):
				return Geometry2D.get_closest_point_to_segment(p, f.a, f.b).distance_to(p) < 90.0
			return f.has("p") and f.t == "rock" and f.p.distance_to(p) < f.r + 70.0):
			continue
		break
	taken.append(p)
	return p


# ---------------------------------------------------------------- playing

## Called every frame on the host while in the woodland.
static func step(arena) -> void:
	if arena.area != "woodland":
		return
	var w: Dictionary = arena.world_state()
	var clock: float = float(w.get("clock", 0.0))
	var puffs: Dictionary = w.get("puffs", {})
	var haz: Array = arena.area_def().hazards
	for i in haz.size():
		var h: Dictionary = haz[i]
		if absf(h.p.x - arena.me.pos.x) > 1400.0 or absf(h.p.y - arena.me.pos.y) > 1000.0:
			continue
		var key := str(i)
		if h.t == "puff":
			if puffs.has(key):
				var since: float = clock - float(puffs[key])
				if since >= PUFF_REGROW:
					puffs.erase(key)
				elif since >= PUFF_SWELL and not arena.burst.has(key):
					arena.burst[key] = true
					_hurt(arena, h.p, PUFF_BURST, 7.0, true)
					arena._ring(h.p, PUFF_BURST, Color(0.95, 0.55, 0.85))
					Game.sfx("boom", h.p)
			elif arena.actors.any(func(a): return a.alive and (a.team == 0 or a.awake) and not a.flies() and a.pos.distance_to(h.p) < PUFF_REACH):
				puffs[key] = clock
				arena.burst.erase(key)
		else:
			var beat: int = int((clock + h.phase) / h.period)
			if arena.burst.has(key) and arena.burst[key] != beat:
				_hurt(arena, h.p, FALL_REACH, 12.0, false)
				arena.shake = maxf(arena.shake, 4.0)
				Game.sfx("boom", h.p)
			arena.burst[key] = beat
	w.puffs = puffs


static func _hurt(arena, at: Vector2, reach: float, dmg: float, choke: bool) -> void:
	for a in arena.actors:
		if not a.alive or a.under or a.boss() or a.dodge_t > 0.0 or a.pos.distance_to(at) > reach + a.radius:
			continue
		arena.hit(a, dmg, at.direction_to(a.pos) * (180.0 if choke else 380.0), null)
		if choke and a.alive:
			arena.impair(a, "slow", 1.8, null)


# ---------------------------------------------------------------- drawing

## Flat on the ground in both kinds of graphics: the pass, and the hazards with their warnings.
static func draw_floor(c: CanvasItem, area: String, land: Dictionary, w: Dictionary, view: Rect2) -> void:
	for link in land.links:
		if link.kind == "pass" and view.grow(300.0).intersects(link.box):
			var mid: Vector2 = link.box.get_center()
			var open: bool = not link.has("flag") or w.get(link.flag, false)
			for i in range(-3, 4):
				c.draw_circle(mid + Vector2(0, i * 46.0), 30.0, Color(0.72, 0.6, 0.4) if open else Color(0.3, 0.16, 0.1))
			for s in [-1.0, 1.0]:
				c.draw_circle(mid + Vector2(0, s * 190.0), 62.0, Color(0.24, 0.15, 0.09))
				c.draw_circle(mid + Vector2(0, s * 190.0), 40.0, Color(0.38, 0.25, 0.14))
			if not open:
				for i in range(-6, 7):
					c.draw_line(mid + Vector2(-55, i * 24.0), mid + Vector2(55, i * 24.0 + 34.0), Color(0.16, 0.08, 0.06), 7.0)
	if area != "woodland":
		return
	var clock: float = float(w.get("clock", 0.0))
	var puffs: Dictionary = w.get("puffs", {})
	var haz: Array = land.hazards
	for i in haz.size():
		var h: Dictionary = haz[i]
		if not view.grow(150.0).has_point(h.p):
			continue
		if h.t == "puff":
			var since: float = clock - float(puffs[str(i)]) if puffs.has(str(i)) else -1.0
			if since > PUFF_SWELL:
				c.draw_circle(h.p, 9.0 + 12.0 * (since / PUFF_REGROW), Color(0.55, 0.35, 0.5))
				if since < PUFF_SWELL + 0.5:
					c.draw_circle(h.p, PUFF_BURST, Color(0.95, 0.55, 0.85, 0.3))
				continue
			var swell := 1.0 + (0.45 * since / PUFF_SWELL if since >= 0.0 else 0.04 * sin(clock * 3.0 + i))
			c.draw_circle(h.p, 27.0 * swell, Color(0.72, 0.3, 0.56))
			c.draw_circle(h.p + Vector2(-7, -8) * swell, 7.0 * swell, Color(1.0, 0.9, 0.95))
			c.draw_circle(h.p + Vector2(10, 5) * swell, 5.0 * swell, Color(1.0, 0.9, 0.95))
			if since >= 0.0:
				c.draw_arc(h.p, PUFF_BURST, 0.0, TAU, 32, Color(1.0, 0.45, 0.7, 0.9), 4.0)
		else:
			c.draw_arc(h.p, 34.0, 0.3, 4.2, 14, Color(0.25, 0.16, 0.08, 0.6), 7.0)
			var left: float = h.period - fmod(clock + h.phase, h.period)
			if left < FALL_WARN:
				var k := 1.0 - left / FALL_WARN
				c.draw_circle(h.p, FALL_REACH, Color(1.0, 0.25, 0.2, 0.18))
				c.draw_circle(h.p, FALL_REACH * k, Color(0.12, 0.07, 0.04, 0.55))
				c.draw_arc(h.p, FALL_REACH, 0.0, TAU, 36, Color(1.0, 0.4, 0.3, 0.9), 4.0)
