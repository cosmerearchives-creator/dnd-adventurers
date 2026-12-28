extends RefCounted
## The Orchid Mantis, the Bloom's boss. Her state lives in Actor.mind.
##   stage 1  she hides among false flowers: hers sways against the wind. Strike it and she reels
##            (open to harder blows); come too close first and she strikes you.
##   stage 2  (65% health) she hunts: marked lunges and fans of petals. The flytraps open, and a
##            lunge that ends up in one holds her.
##   stage 3  (25%) three lunges in a row, and the false flowers bite.

const Garden = preload("res://garden.gd")
const Data = preload("res://data.gd")

const STAGE_2 := 0.65
const STAGE_3 := 0.25
const OPEN := 1.5            # how much harder blows land while she reels or is held
const REEL := 2.6
const HELD := 3.2
const TRAP_REST := 9.0       # a trap that has held her needs this long to open again
const NOTICE := 112.0        # come nearer than this to her flower and she strikes
const SNAP := 0.6
const PATIENCE := 4.5        # left alone in hiding this long, she starts throwing petals
const LUNGE := 560.0
const LUNGE_SPEED := 900.0
const REACH := 14.0          # how far beyond her own body a lunge hits
const PINK := Color(1.0, 0.55, 0.75)
## Where she and the false flowers can stand, clear of the traps.
const SPOTS := [Vector2(-540, -330), Vector2(-190, -390), Vector2(190, -390), Vector2(540, -330), Vector2(-600, 60),
	Vector2(600, 60), Vector2(-230, -90), Vector2(230, -90), Vector2(-160, 290), Vector2(160, 290)]
const FALSE := 5


static func hiding(a) -> bool:
	return a.kind == "orchid" and a.mind.get("state", "") == "hide"


static func begin(a, arena) -> void:
	a.mind = {"state": "hide", "t": 0.0, "stage": 1, "acts": 0, "plan": [], "dir": Vector2.DOWN, "spot": a.pos, "fakes": [], "left": 0}
	for f in arena.map.features:
		if f.t == "flytrap":
			f.bud = true
	_hide(a, arena)


static func _go(a, state: String, t: float) -> void:
	a.mind.state = state
	a.mind.t = t


# ---------------------------------------------------------------- the false flowers

static func _clear(a, arena) -> void:
	for f in a.mind.fakes:
		if f.alive:
			f.alive = false
			arena._ring(f.pos, 46.0, PINK)
	var gone: Array = a.mind.fakes
	arena.actors = arena.actors.filter(func(o): return not o in gone)
	a.mind.fakes = []


static func _sprout(a, arena, spots: Array) -> void:
	for at in spots:
		var f = arena._make_foe("falseflower")
		f.team = 1
		f.max_hp = f.hp
		f.pos = at
		f.home = at
		f.awake = true
		f.anim = a.anim  # they all sway to the same wind
		arena.actors.append(f)
		a.mind.fakes.append(f)
		arena._ring(at, 46.0, PINK)
	a.mind.left = a.mind.fakes.size()


## Petals fly up, and she is one of the flowers again.
static func _hide(a, arena) -> void:
	_clear(a, arena)
	var away: Array = SPOTS.filter(func(p): return p.distance_to(arena.me.pos) > 240.0)
	away.shuffle()
	arena._ring(a.pos, 90.0, PINK)
	a.pos = away[0]
	a.placed = false
	a.knock = Vector2.ZERO
	# She leaves burns, venom and the rest behind, or they would give her away at once.
	a.burn_t = 0.0
	a.venom = 0.0
	a.venom_t = 0.0
	a.slow_t = 0.0
	a.marked_t = 0.0
	a.mind.spot = a.pos
	a.mind.erase("snap")
	a.mind.next = PATIENCE
	arena._ring(a.pos, 46.0, PINK)
	_sprout(a, arena, away.slice(1, FALSE))
	_go(a, "hide", 0.0)


## She has fallen: the bower goes quiet.
static func finish(a, arena) -> void:
	_clear(a, arena)
	arena.shots = arena.shots.filter(func(p): return p.from != a)
	arena.zones = arena.zones.filter(func(z): return z.get("from") != a)
	for f in arena.map.features:
		if f.t == "flytrap":
			f.bud = true
			f.erase("snap")


# ---------------------------------------------------------------- being hurt

## Called for every blow that lands: says how much harder it hits, and finds her out if she was hiding.
static func struck(a, arena) -> float:
	if hiding(a):
		_clear(a, arena)
		_go(a, "open", REEL)
		a.mind.acts = 0
		arena.say(a.pos, "FOUND", Color(1.0, 0.9, 0.5))
		arena._ring(a.pos, 100.0, PINK)
		arena.shake = 9.0
		Game.sfx("boom", a.pos)
	return OPEN if a.mind.get("state", "") in ["open", "held"] else 1.0


# ---------------------------------------------------------------- thinking

static func think(a, arena, delta: float, t) -> void:
	var m: Dictionary = a.mind
	a.move = Vector2.ZERO
	m.t -= delta
	var dir: Vector2 = a.facing
	var dist := 9999.0
	if t != null:
		dist = a.pos.distance_to(t.pos)
		if dist > 1.0:
			dir = (t.pos - a.pos) / dist
	if not m.state in ["open", "held"] and _new_stage(a, arena, t):
		return
	if int(m.stage) == 3:
		_bite(a, arena, delta, t)
	match m.state:
		"hide":
			_lurk(a, arena, delta, t, dir, dist)
		"open":
			a.knock = Vector2.ZERO
			if m.t <= 0.0:
				_go(a, "hunt", 0.5)
		"held":
			a.knock = Vector2.ZERO
			if m.t <= 0.0:
				_go(a, "hunt", 0.7)
		"rage":
			if m.t <= 0.0:
				_go(a, "hunt", 0.4)
		"hunt":
			a.facing = dir
			if t != null:
				a.move = dir if dist > 300.0 else (-dir if dist < 170.0 else dir.orthogonal() * a.strafe * 0.7)
			if m.t <= 0.0 and t != null:
				_next(a, arena, dir, dist)
		"swipe":
			if m.t <= 0.0:
				_go(a, "hunt", 0.6)
		"fan", "burst":
			if m.t <= 0.0:
				_petals(a, arena, m.dir, 7 if m.state == "fan" else 14, 1.3 if m.state == "fan" else TAU)
				_go(a, "hunt", 1.1)
		"aim":
			a.facing = m.dir
			a.knock = Vector2.ZERO
			if m.t <= 0.0:
				m.hit = false
				m.gone = 0.0
				_go(a, "lunge", 2.0)
				Game.sfx("hit", a.pos)
		"lunge":
			_lunge(a, arena, delta, t)


static func _lurk(a, arena, delta: float, t, dir: Vector2, dist: float) -> void:
	var m: Dictionary = a.mind
	a.pos = m.spot
	a.knock = Vector2.ZERO
	if m.has("snap"):
		m.snap -= delta
		if m.snap <= 0.0:
			_clear(a, arena)
			m.acts = 0
			_go(a, "hunt", 0.7)
		return
	if dist < NOTICE:
		m.snap = SNAP
		a.facing = dir
		arena.slam(a, a.pos, 128.0, SNAP, 16.0, 600.0)
		return
	if not m.has("told"):
		m.told = true
		arena.banner = "One of them sways against the wind."
		arena.banner_t = 4.0
	if t == null:
		return
	# Strike a false one and she answers from where she really is, a moment later.
	var left: int = m.fakes.filter(func(f): return f.alive).size()
	if left < int(m.left):
		m.left = left
		m.next = minf(m.next, 0.6)
	m.next -= delta
	if m.next <= 0.0:
		m.next = 3.4
		_petals(a, arena, dir, 3, 0.5)


## Health has fallen past a mark: she shakes you off and changes how she fights.
static func _new_stage(a, arena, t) -> bool:
	var m: Dictionary = a.mind
	var share: float = a.hp / a.max_hp
	var now := 3 if share <= STAGE_3 else (2 if share <= STAGE_2 else 1)
	if now <= int(m.stage):
		return false
	var was := int(m.stage)
	m.stage = now
	m.plan = []
	_clear(a, arena)
	arena._ring(a.pos, 190.0, PINK)
	arena.shake = 11.0
	Game.sfx("boom", a.pos)
	if t != null and a.pos.distance_to(t.pos) < 190.0:
		arena.shove(t, (t.pos - a.pos).normalized() * 620.0)
	if was == 1:
		for f in arena.map.features:
			if f.t == "flytrap":
				f.bud = false
				f.wait = 0.8
	arena.banner = "The flytraps open!" if now == 2 else "The false flowers bite!"
	arena.banner_t = 2.5
	if now == 3:
		var free: Array = SPOTS.filter(func(p): return p.distance_to(arena.me.pos) > 150.0 and p.distance_to(a.pos) > 90.0)
		free.shuffle()
		_sprout(a, arena, free.slice(0, FALSE))
	_go(a, "rage", 1.2)
	return true


static func _next(a, arena, dir: Vector2, dist: float) -> void:
	var m: Dictionary = a.mind
	if dist < 118.0 and not m.get("swiped", false):
		m.swiped = true
		arena.slam(a, a.pos + dir * 60.0, 92.0, 0.65, 15.0, 560.0)
		_go(a, "swipe", 0.65)
		return
	m.swiped = false
	var stage := int(m.stage)
	if m.plan.is_empty():
		if stage == 1 and int(m.acts) >= 2:
			_hide(a, arena)
			return
		m.plan = ["fan", "lunge"] if stage == 1 else (["lunge", "fan", "lunge", "burst"] if stage == 2 else ["lunge", "lunge", "lunge", "burst"])
	var act: String = m.plan.pop_front()
	m.acts = int(m.acts) + 1
	m.dir = dir
	if act == "lunge":
		# The first of a run is marked for longer than those that follow it.
		_go(a, "aim", 1.0 if stage == 1 else (0.9 if stage == 2 or m.plan.size() == 3 else 0.65))
	else:
		_go(a, act, 0.6)


static func _petals(a, arena, dir: Vector2, count: int, spread: float) -> void:
	for i in count:
		var k: float = (i - (count - 1) / 2.0) / count
		arena.spit(a, dir.rotated(spread * k), 250.0, 8.0, 280.0)
		arena.shots[-1].color = PINK


static func _lunge(a, arena, delta: float, t) -> void:
	var m: Dictionary = a.mind
	var step: float = LUNGE_SPEED * delta
	var before: Vector2 = a.pos
	a.pos += m.dir * step
	a.knock = Vector2.ZERO
	m.gone += step
	if t != null and not m.hit and t.pos.distance_to(a.pos) < a.radius + t.radius + REACH:
		m.hit = true
		arena.hit(t, 17.0, m.dir * 640.0, a)
	for f in arena.map.features:
		if f.t == "flytrap" and Garden.ready(f) and Geometry2D.get_closest_point_to_segment(f.p, before, a.pos).distance_to(f.p) < f.r * 0.9:
			Garden.hold_boss(arena.map, f, a, HELD, TRAP_REST, arena)
			_go(a, "held", HELD)
			m.plan = []
			arena.say(f.p, "CAUGHT", Color(0.8, 1.0, 0.5))
			arena.shake = 10.0
			return
	var room: Vector2 = Vector2(900, 600) - Vector2(a.radius, a.radius)
	if m.gone >= LUNGE or absf(a.pos.x) > room.x or absf(a.pos.y) > room.y:
		a.pos = a.pos.clamp(-room, room)
		_go(a, "hunt", 0.25 if int(m.stage) == 3 and not m.plan.is_empty() and m.plan[0] == "lunge" else 1.0)


## In the last stage the false flowers snap at whoever stands by them.
static func _bite(a, arena, delta: float, t) -> void:
	for f in a.mind.fakes:
		f.attack_t -= delta
		if f.alive and t != null and f.attack_t <= 0.0 and t.pos.distance_to(f.pos) < 88.0:
			f.attack_t = 2.6
			arena.slam(a, f.pos, 92.0, 0.7, 10.0, 300.0)


## Which way a computer player should step to get out of a lunge's way.
static func dodge(me, boss) -> Vector2:
	if boss == null or boss.kind != "orchid" or not boss.alive or not boss.mind.state in ["aim", "lunge"]:
		return Vector2.ZERO
	var to: Vector2 = me.pos - boss.pos
	var side: Vector2 = boss.mind.dir.orthogonal()
	var off: float = to.dot(side)
	if to.dot(boss.mind.dir) < -40.0 or absf(off) > boss.radius + me.radius + 45.0:
		return Vector2.ZERO
	return side * (1.0 if off >= 0.0 else -1.0) * 3.0


# ---------------------------------------------------------------- drawing

## The path of the lunge she is lining up.
static func draw_warning(c: CanvasItem, a) -> void:
	if a == null or a.kind != "orchid" or not a.alive:
		return
	var m: Dictionary = a.mind
	if m.state == "aim":
		var along: Vector2 = m.dir
		var side: Vector2 = along.orthogonal() * (a.radius + REACH)
		var tip: Vector2 = a.pos + along * LUNGE
		c.draw_colored_polygon(PackedVector2Array([a.pos - side, tip - side, tip + side, a.pos + side]), Color(1.0, 0.25, 0.3, 0.2))
		for s in [-1.0, 1.0]:
			c.draw_line(a.pos + side * s, tip + side * s, Color(1.0, 0.4, 0.4, 0.9), 3.0, true)
		for i in 5:
			var at: Vector2 = a.pos + along * (110.0 + i * 100.0)
			c.draw_polyline(PackedVector2Array([at - side * 0.5 - along * 24.0, at, at + side * 0.5 - along * 24.0]), Color(1.0, 0.55, 0.5, 0.8), 5.0, true)
	elif m.state in ["fan", "burst"]:
		var half: float = 0.65 if m.state == "fan" else PI
		var mid: float = m.dir.angle()
		c.draw_arc(a.pos, a.radius + 26.0, mid - half, mid + half, 30, Color(PINK, 0.9), 5.0, true)


## A flower as tall as a bug. `against` sways it the other way from the wind.
static func draw_flower(c: CanvasItem, p: Vector2, t: float, against: bool, angry: bool = false) -> void:
	var blobs = load("res://world.gd")
	var gust: float = (sin(t * 1.7) + 0.45 * sin(t * 3.1 + 1.0)) * (-1.0 if against else 1.0)
	blobs._blob(c, p + Vector2(0, 12), 50.0, Color(0, 0, 0, 0.25))
	var props = load("res://props.gd")
	if props.has():
		for i in 3:
			var way := Vector2.from_angle(TAU * i / 3.0 + 0.5)
			props.put(c, "false_flower_leaf", p + way * 40.0, Vector2(26, 56), way.angle() + PI / 2.0)
		var top: Vector2 = p + Vector2(12.0, 2.5) * gust
		for i in 5:
			var way := Vector2.from_angle(TAU * i / 5.0 - PI / 2.0 + 0.06 * gust)
			props.put(c, "false_flower_petal", top + way * 27.0, Vector2(38, 56), way.angle() + PI / 2.0, Color(1.0, 0.72, 0.72) if angry else Color.WHITE)
		props.put(c, "false_flower_centre", top, Vector2(30, 0), 0.0, Color(1.0, 0.45, 0.45) if angry else Color.WHITE)
		return
	for i in 3:
		var way := Vector2.from_angle(TAU * i / 3.0 + 0.5)
		Garden._oval(c, blobs, p + way * 40.0, Vector2(27, 12), way.angle(), Color(0.13, 0.24, 0.1))
		Garden._oval(c, blobs, p + way * 40.0, Vector2(23, 8.5), way.angle(), Color(0.33, 0.52, 0.24))
	var head: Vector2 = p + Vector2(12.0, 2.5) * gust
	for pass_ in 2:
		for i in 5:
			var way := Vector2.from_angle(TAU * i / 5.0 - PI / 2.0 + 0.06 * gust)
			var size := Vector2(25, 16) + Vector2(3.5, 3.5) * (1 - pass_)
			Garden._oval(c, blobs, head + way * 27.0, size, way.angle(), Color(0.32, 0.1, 0.2) if pass_ == 0 else (Color(1.0, 0.6, 0.66) if angry else Color(1.0, 0.82, 0.9)))
	for i in 5:
		var way := Vector2.from_angle(TAU * i / 5.0 - PI / 2.0 + 0.06 * gust)
		Garden._oval(c, blobs, head + way * 19.0, Vector2(13, 6), way.angle(), Color(0.93, 0.36, 0.6))
	blobs._blob(c, head, 12.0, Color(0.45, 0.1, 0.25))
	blobs._blob(c, head, 8.5, Color(0.85, 0.15, 0.2) if angry else Color(1.0, 0.85, 0.4))


static func draw(c: CanvasItem, a) -> void:
	var blobs = load("res://world.gd")
	var m: Dictionary = a.mind
	var state: String = m.get("state", "hunt")
	var xf := Transform2D(a.look.angle() + PI / 2.0, Vector2.ONE * a.radius / 36.0, 0.0, a.pos)
	var flash: bool = a.hurt_t > 0.0
	var ink := Color(0.3, 0.09, 0.19)
	var tone := func(col: Color) -> Color: return col.lerp(Color.WHITE, 0.55) if flash else col
	var pale: Color = tone.call(Color(1.0, 0.88, 0.93))
	var pink: Color = tone.call(Color(0.98, 0.58, 0.75))
	var deep: Color = tone.call(Color(0.85, 0.3, 0.52))
	var part := func(at: Vector2, size: Vector2, angle: float, col: Color, rim: float = 3.0):
		if rim > 0.0:
			c.draw_set_transform_matrix(xf * Transform2D(angle, size + Vector2(rim, rim), 0.0, at))
			blobs._blob(c, Vector2.ZERO, 1.0, ink)
		c.draw_set_transform_matrix(xf * Transform2D(angle, size, 0.0, at))
		blobs._blob(c, Vector2.ZERO, 1.0, col)
	var limb := func(points: Array, width: float, col: Color):
		c.draw_set_transform_matrix(xf)
		var line := PackedVector2Array(points)
		c.draw_polyline(line, ink, width + 4.0)
		c.draw_polyline(line, col, width)
	blobs._blob(c, a.pos + Vector2(0, 16), a.radius * 1.35, Color(0, 0, 0, 0.28))
	var walk: float = sin(a.anim * 11.0) * 5.0 if a.move != Vector2.ZERO else 0.0
	if load("res://bugs.gd").atlas != null:
		var light: Color = Color(1.8, 1.8, 1.8) if flash else Color.WHITE
		for k in 2:
			var swing: float = walk * (1.0 if k == 0 else -1.0)
			_piece(c, "orchid/leg%d" % k, xf.translated_local(Vector2(0, swing)), light)
			_piece(c, "orchid/leg%d" % k, xf * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(0, -swing)), light)
		_piece(c, "orchid/abdomen", xf, light)
		_piece(c, "orchid/thorax", xf, light)
		var pose := "folded"
		if state == "held" or state == "open":
			pose = "held"
		elif state in ["aim", "fan", "burst", "swipe"]:
			pose = "aim"
		elif state == "lunge":
			pose = "lunge"
		_piece(c, "orchid/" + pose, xf, light, true)
		# Her face flushes red in the last stage.
		_piece(c, "orchid/head", xf, light * Color(1.25, 0.6, 0.6) if int(m.get("stage", 1)) == 3 else light)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		_dazed(c, a, state, blobs)
		return
	# Walking legs, each with the petal lobe that makes her a flower.
	for s in [-1.0, 1.0]:
		for k in 2:
			var swing: float = walk * s * (1.0 if k == 0 else -1.0)
			var knee := Vector2(s * 33.0, (-6.0 if k == 0 else 17.0) + swing)
			limb.call([Vector2(s * 7.0, 2.0 + k * 8.0), knee, Vector2(s * 50.0, (-20.0 if k == 0 else 44.0) + swing)], 4.0, pink)
			part.call(knee * Vector2(0.78, 1.0), Vector2(16, 10), s * (-0.3 if k == 0 else 0.45), pale)
	# Abdomen, curled up like a bud, under folded wings.
	part.call(Vector2(0, 30), Vector2(17, 27), 0.0, pink)
	for i in 3:
		part.call(Vector2(0, 26 + i * 10), Vector2(12.0 - i * 2.0, 2.4), 0.0, deep, 0.0)
	for s in [-1.0, 1.0]:
		part.call(Vector2(s * 11.0, 24), Vector2(9, 24), -s * 0.22, pale, 2.5)
	# Thorax and head.
	part.call(Vector2(0, -12), Vector2(8.5, 23), 0.0, pale)
	part.call(Vector2(0, -8), Vector2(4, 12), 0.0, tone.call(Color(0.55, 0.75, 0.4)), 0.0)
	# The scythes: folded, spread wide while she takes aim, stretched out in the lunge.
	var elbow := Vector2(27, -32)
	var tip := Vector2(13, -60)
	if state == "held" or state == "open":
		elbow = Vector2(30, -20)
		tip = Vector2(44, -4)
	elif state in ["aim", "fan", "burst", "swipe"]:
		elbow = Vector2(38, -42)
		tip = Vector2(47, -78)
	elif state == "lunge":
		elbow = Vector2(17, -54)
		tip = Vector2(11, -92)
	for s in [-1.0, 1.0]:
		var side := Vector2(s, 1.0)
		limb.call([Vector2(s * 6.0, -24.0), elbow * side], 8.0, pale)
		limb.call([elbow * side, tip * side], 6.0, deep)
		for i in 3:
			var at: Vector2 = elbow.lerp(tip, 0.25 + i * 0.25) * side
			c.draw_line(at, at + (Vector2(-7.0, -2.0) * side), ink, 2.5)
	part.call(Vector2(0, -41), Vector2(13, 8.5), 0.0, pale)
	for s in [-1.0, 1.0]:
		part.call(Vector2(s * 11.0, -43), Vector2(5.5, 6.5), s * 0.4, Color(1.0, 0.25, 0.3) if int(m.get("stage", 1)) == 3 else Color(0.5, 0.25, 0.75), 2.0)
		c.draw_set_transform_matrix(xf)
		c.draw_line(Vector2(s * 4.0, -48), Vector2(s * 15.0, -68), ink, 2.5)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	_dazed(c, a, state, blobs)


static func _dazed(c: CanvasItem, a, state: String, blobs) -> void:
	if state == "open" or state == "held":
		for i in 4:
			var at: Vector2 = a.pos + Vector2(0, -8) + Vector2.from_angle(a.anim * 4.0 + TAU * i / 4.0) * Vector2(52, 30)
			blobs._blob(c, at, 6.5, Color(0.4, 0.25, 0.05))
			blobs._blob(c, at, 4.5, Color(1.0, 0.92, 0.4))

## The same creature drawn from the 3D sprites; `both` also stamps a right-hand piece's mirror image.
static func _piece(c: CanvasItem, key: String, xf: Transform2D, light: Color, both: bool = false) -> void:
	var bugs = load("res://bugs.gd")
	bugs._stamp(c, key, xf, light)
	if both:
		bugs._stamp(c, key, xf * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO), light)
