extends RefCounted
## The First Meadow's small, harmless life: ant files, butterflies, bees, ladybirds, snails, crickets
## and hunters after greenfly. It is scenery that moves. It takes no part in combat, gives nothing, is
## never saved or sent to friends (each screen has its own), and only exists near the camera.

const World = preload("res://world.gd")
const Maps = preload("res://maps.gd")
const Critters = preload("res://critters.gd")

const RANGE := Vector2(750, 600)    # half the area kept alive round the camera
const SEEN := Vector2(850, 700)     # and how far off one is still worth drawing
const FLYERS := ["butterfly", "moth", "bee", "lacewing"]
## How near a bug or a shot may come before each takes fright.
const FRIGHT := {"ant": 75.0, "butterfly": 130.0, "moth": 130.0, "bee": 100.0, "lacewing": 140.0,
	"ladybird": 70.0, "snail": 90.0, "cricket": 140.0, "aphid": 80.0, "hunter": 150.0}

var chunks := {}          # chunk -> Array of creatures
var threats: Array = []
var time := 0.0
var crowd := 1.0          # phones keep fewer
var bugs: GDScript = load("res://bugs.gd")


func _init() -> void:
	if OS.has_feature("mobile") or OS.has_feature("web"):
		crowd = 0.6


func all() -> Array:
	var out: Array = []
	for key in chunks:
		out.append_array(chunks[key])
	return out


func step(arena, delta: float) -> void:
	time += delta
	var at: Vector2 = arena.me.pos if arena.camera_mode() != 0 else arena.cam.position
	var wanted := Maps.chunks_in(Rect2(at - RANGE, RANGE * 2))
	for key in chunks.keys():
		if not key in wanted:
			chunks.erase(key)
	for key in wanted:
		if not chunks.has(key):
			chunks[key] = populate(arena, key)
	threats.clear()
	for a in arena.actors:
		if a.alive and (a.team == 0 or a.awake):
			threats.append(a.pos)
	for s in arena.shots:
		threats.append(s.pos)
	for key in chunks:
		for c in chunks[key]:
			_live(arena, c, delta, chunks[key])


## Ledges, pits and rocks of the whole layout near a box: the live map only knows what is close by.
static func obstacles(land: Dictionary, box: Rect2) -> Array:
	var near := box.grow(200.0)
	return land.f.filter(func(f): return (f.t in ["pit", "high", "ramp"] and near.intersects(f.box)) or (f.t == "rock" and near.has_point(f.p)))


static func clear_of(solid: Array, p: Vector2, room := 12.0) -> bool:
	for f in solid:
		if f.t == "rock":
			if p.distance_to(f.p) < f.r + room:
				return false
		elif f.box.grow(room).has_point(p):
			return false
	return true


## The same creatures every time you come back to a patch of ground.
func populate(arena, key: Vector2i) -> Array:
	var land: Dictionary = World.AREAS[arena.area]
	var origin := Vector2(key) * Maps.CHUNK
	var box := Rect2(-land.half, land.half * 2).intersection(Rect2(origin, Maps.CHUNK))
	var out: Array = []
	if box.size.x < 100 or box.size.y < 100:
		return out
	var lively := 1.0  # a district whose story is finished has its creatures back
	if arena.has_method("world_state") and land.has("quests"):
		var w: Dictionary = arena.world_state()
		var here: int = World.First.district(box.get_center()) + int(land.get("base", 0))
		if w.get("quest", {}).get(["vale", "honey", "thistle", "heights", "roots", "rot", "", "", "reeds", "tide", "", ""][here], {}).get("done", false):
			lively = 1.6
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("life %d %d %d" % [int(arena.adv.get("seed", 0)), key.x, key.y])
	var district: int = World.First.district(box.get_center())
	var somewhere := func() -> Vector2:
		return box.position + Vector2(rng.randf(), rng.randf()) * box.size
	var solid := obstacles(land, box)
	var add := func(kind: String, p: Vector2, count: int, spread: float) -> void:
		for i in maxi(1, int(round(count * crowd * lively))):
			var home: Vector2 = p + Vector2(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread))
			var roll := rng.randf()
			if kind in FLYERS or clear_of(solid, home):
				out.append(creature(kind, home, roll))
	# Ants file along whichever trail crosses this ground.
	for path in land.paths:
		var middle := Geometry2D.get_closest_point_to_segment(box.get_center(), path[0], path[1])
		if box.has_point(middle):
			var way: Vector2 = path[0].direction_to(path[1])
			var side := way.orthogonal() * rng.randf_range(90, 125)
			var walkable := true
			for step_at in 13:  # no file across a pit or through a rock
				walkable = walkable and clear_of(solid, middle + way * (step_at * 35.0 - 210.0) + side)
			if not walkable:
				continue
			for i in maxi(2, int(round((5 if district == 2 else 4) * crowd))):
				var ant := creature("ant", middle, rng.randf())
				ant.a = middle - way * 210 + side
				ant.b = middle + way * 210 + side
				ant.along = i * 0.07
				ant.pos = ant.a.lerp(ant.b, ant.along)
				out.append(ant)
			break
	match district:
		0:  # Buttercup Vale
			add.call("butterfly", somewhere.call(), 4, 120)
			add.call("ladybird", somewhere.call(), 3, 90)
			add.call("cricket", somewhere.call(), 2, 120)
		1:  # The Honeybanks
			add.call("bee", somewhere.call(), 4, 110)
			add.call("butterfly", somewhere.call(), 2, 100)
			add.call("snail", somewhere.call(), 1, 60)
		2:  # Thistlewood
			add.call("lacewing", somewhere.call(), 2, 140)
			add.call("snail", somewhere.call(), 2, 120)
			add.call("cricket", somewhere.call(), 2, 100)
		3:  # Orchid Heights
			add.call("moth", somewhere.call(), 4, 130)
			add.call("ladybird", somewhere.call(), 2, 90)
			add.call("lacewing", somewhere.call(), 1, 80)
	if rng.randf() < 0.55:  # a hunter and its greenfly
		var lair: Vector2 = somewhere.call()
		add.call("aphid", lair, 5, 80)
		add.call("hunter", lair + Vector2(170, 0).rotated(rng.randf() * TAU), 1, 20)
	return out


func creature(kind: String, home: Vector2, roll: float) -> Dictionary:
	return {"kind": kind, "home": home, "pos": home, "goal": home, "vel": Vector2.ZERO, "angle": roll * TAU,
		"wait": roll * 2.0, "fright": 0.0, "air": 0.0, "roll": roll, "gone": 0.0, "rest": 0.0,
		"a": home, "b": home, "along": 0.0, "dir": 1.0}


func _threat(p: Vector2, reach: float):
	for t in threats:
		if absf(t.x - p.x) < reach and absf(t.y - p.y) < reach and t.distance_squared_to(p) < reach * reach:
			return t
	return null


func _open(arena, p: Vector2) -> bool:
	return arena.map.height(p) == 0 and arena.map.solid_at(p, 8.0) == null


## Moves a step, turning back from rocks, ledges and pits unless it can fly over them.
func _travel(arena, c: Dictionary, velocity: Vector2, delta: float) -> void:
	var next: Vector2 = c.pos + velocity * delta
	if not c.kind in FLYERS and not _open(arena, next):
		c.goal = c.home
		c.wait = 0.0
		next = c.pos - velocity * delta
		if not _open(arena, next):
			return
	c.pos = next
	if velocity.length_squared() > 4.0:
		c.angle = rotate_toward(c.angle, velocity.angle(), delta * 9.0)


func _live(arena, c: Dictionary, delta: float, neighbours: Array) -> void:
	if c.gone > 0.0:  # eaten: another hatches at home later
		c.gone -= delta
		if c.gone <= 0.0:
			c.pos = c.home
		return
	var threat = _threat(c.pos, FRIGHT[c.kind])
	if threat != null:
		c.fright = 1.1
		c.goal = c.pos + threat.direction_to(c.pos) * 150.0
	else:
		c.fright = maxf(0.0, c.fright - delta)
	var scared: bool = c.fright > 0.0
	c.wait -= delta
	match c.kind:
		"ant":
			if scared:
				_travel(arena, c, c.pos.direction_to(c.goal) * 95.0, delta)
				return
			var line: Vector2 = c.a.lerp(c.b, c.along)
			if c.pos.distance_to(line) > 6.0:
				_travel(arena, c, c.pos.direction_to(line) * 55.0, delta)
				return
			c.along += c.dir * delta * 0.09
			if c.along >= 1.0 or c.along <= 0.0:
				c.dir = -c.dir
				c.along = clampf(c.along, 0.0, 1.0)
			c.angle = (c.b - c.a).angle() + (0.0 if c.dir > 0 else PI)
			c.pos = c.a.lerp(c.b, c.along)
		"butterfly", "moth", "bee", "lacewing":
			if not scared and c.wait <= 0.0:
				c.wait = 1.0 + fposmod(c.roll * 7.3 + time, 2.0)
				c.goal = c.home + Vector2.from_angle(c.roll * 40.0 + time * 1.7) * (50.0 + 120.0 * fposmod(c.roll * 3.1 + time * 0.3, 1.0))
			var speed := 170.0 if scared else (75.0 if c.kind == "bee" else 55.0)
			var gap: Vector2 = c.goal - c.pos
			c.vel = c.vel.move_toward(gap.limit_length(1.0) * speed if gap.length() > 8.0 else Vector2.ZERO, delta * 320.0)
			_travel(arena, c, c.vel + Vector2.from_angle(time * 5.0 + c.roll * 20.0) * 16.0, delta)
			c.air = move_toward(c.air, (1.9 if scared else 0.75) + sin(time * 2.3 + c.roll * 9.0) * 0.22, delta * 2.5)
		"cricket":  # sits, then springs
			if c.rest > 0.0:
				c.rest -= delta
				c.pos += c.vel * delta
				c.air = sin(clampf(c.rest / 0.38, 0.0, 1.0) * PI) * 0.65
			else:
				c.air = 0.0
				if scared or c.wait <= 0.0:
					c.wait = 1.6 + c.roll * 3.0
					var way: Vector2 = c.pos.direction_to(c.goal) if scared else Vector2.from_angle(c.roll * 50.0 + time)
					if c.pos.distance_to(c.home) > 220.0 and not scared:
						way = c.pos.direction_to(c.home)
					if _open(arena, c.pos + way * 90.0):
						c.rest = 0.38
						c.vel = way * 230.0
						c.angle = way.angle()
		"snail":
			if not scared:  # it draws in until you have gone
				if c.wait <= 0.0:
					c.wait = 7.0
					c.goal = c.home + Vector2.from_angle(c.roll * 30.0 + time) * 90.0
				if c.pos.distance_to(c.goal) > 4.0:
					_travel(arena, c, c.pos.direction_to(c.goal) * 9.0, delta)
		"ladybird", "aphid":
			if not scared and c.wait <= 0.0:
				c.wait = 1.2 + c.roll * 2.5
				c.goal = c.home + Vector2.from_angle(c.roll * 60.0 + time * 2.0) * (20.0 if c.kind == "aphid" else 90.0)
			var pace := (60.0 if c.kind == "aphid" else 90.0) if scared else (9.0 if c.kind == "aphid" else 30.0)
			if c.pos.distance_to(c.goal) > 4.0:
				_travel(arena, c, c.pos.direction_to(c.goal) * pace, delta)
		"hunter":
			_hunt(arena, c, delta, scared, neighbours)
	# Nothing strays for good.
	if not scared and c.kind != "ant" and c.pos.distance_to(c.home) > 320.0:
		c.goal = c.home


func _hunt(arena, c: Dictionary, delta: float, scared: bool, neighbours: Array) -> void:
	if scared:
		_travel(arena, c, c.pos.direction_to(c.goal) * 120.0, delta)
		return
	if c.rest > 0.0:  # busy eating
		c.rest -= delta
		return
	var prey = null
	var nearest := 260.0
	for o in neighbours:
		if o.kind == "aphid" and o.gone <= 0.0 and o.pos.distance_to(c.pos) < nearest and c.wait <= 0.0:
			nearest = o.pos.distance_to(c.pos)
			prey = o
	if prey == null:
		if c.pos.distance_to(c.goal) < 6.0:
			c.goal = c.home + Vector2.from_angle(c.roll * 70.0 + time) * 80.0
		_travel(arena, c, c.pos.direction_to(c.goal) * 22.0, delta)
		return
	if nearest < 14.0:
		prey.gone = 14.0
		c.rest = 3.0
		c.wait = 6.0  # full for a while
		return
	# The greenfly sees it coming.
	prey.goal = prey.pos + c.pos.direction_to(prey.pos) * 60.0
	if nearest < 70.0:
		prey.fright = maxf(prey.fright, 0.3)
	_travel(arena, c, c.pos.direction_to(prey.pos) * 68.0, delta)


## Listed for the 3D view (or painted flat) with the same stamps as every other creature.
func draw(c: CanvasItem, view: Rect2, at: Vector2) -> void:
	if not Critters.has():
		return
	view = view.intersection(Rect2(at - SEEN, SEEN * 2))
	for key in chunks:
		for one in chunks[key]:
			if one.gone <= 0.0 and view.has_point(one.pos):
				_draw_one(c, one)
	c.draw_set_transform(Vector2.ZERO)
	bugs.air = 0.0


func _draw_one(c: CanvasItem, o: Dictionary) -> void:
	var p: Vector2 = o.pos
	var angle: float = o.angle
	var beat: float = time * 24.0 + o.roll * 30.0
	bugs.air = o.air
	if not bugs.world3d.has(c):
		p.y -= o.air * 40.0  # flat graphics have no height: lift it up the screen
		bugs.air = 0.0
	match o.kind:
		"ant":
			var walk := Transform2D(sin(beat * 0.5) * 0.09, Vector2.ZERO)  # no jaws: they are too small to see
			_stamp(c, "critter_ant/legs", _xf(p, angle, 0.2) * walk, Color(0.75, 0.42, 0.28))
			_stamp(c, "critter_ant/top", _xf(p, angle, 0.2), Color(0.75, 0.42, 0.28))
		"hunter":
			Critters.spider(c, p, angle, 0.23, beat * 0.3, Color(1.0, 0.8, 0.6))
		"bee":
			Critters.wasp(c, p, angle, 0.21, time + o.roll)
		"aphid":
			_stamp(c, "critter_ant/top", _xf(p, angle, 0.13), Color(0.6, 1.0, 0.45))
		"ladybird":
			_stamp(c, "tumbler/top", _xf(p, angle, 0.22), Color(1.0, 0.55, 0.5))
		"butterfly", "moth", "lacewing":
			var kind: String = "lacewing" if o.kind == "lacewing" else "emoth"
			var tint: Color = {"butterfly": Color(1.0, 0.9, 0.35), "moth": Color(1.0, 0.65, 1.0), "lacewing": Color.WHITE}[o.kind]
			var k := 0.38 if o.kind != "moth" else 0.32
			var spread := 0.45 + 0.55 * absf(sin(beat * 0.5))
			_stamp(c, kind + "/legs", _xf(p, angle, k) * Transform2D(0.0, Vector2(spread, 1.0), 0.0, Vector2.ZERO), tint)
			_stamp(c, kind + "/calm", _xf(p, angle, k), tint)
		"cricket":
			_stamp(c, "cricket/legs", _xf(p, angle, 0.29), Color.WHITE)
			_stamp(c, "cricket/calm", _xf(p, angle, 0.29), Color.WHITE)
		"snail":
			var hiding: bool = o.fright > 0.0
			var turn := Transform2D(angle, Vector2(0.3, 0.3), 0.0, p)
			if not hiding:
				_stamp(c, "prop_snail_body/top", turn, Color.WHITE)
			_stamp(c, "prop_snail_shell/top", turn * Transform2D(0.0, Vector2(-18, 0)), Color.WHITE)


static func _xf(p: Vector2, angle: float, k: float) -> Transform2D:
	return Transform2D(angle + PI / 2.0, Vector2(k, k), 0.0, p)


func _stamp(c: CanvasItem, key: String, xf: Transform2D, light: Color) -> void:
	bugs._stamp(c, key, xf, light)
