extends RefCounted
## The Emperor Dragonfly, boss of the Windshelf. It dashes along marked lines and beats up a gale that
## carries you towards the drop unless you shelter behind a standing stone. Each bout tires it, and it
## lands to rest: that is when it is open. It flies faster and longer at 65% and 30%.

const Data = preload("res://data.gd")
const Kit = preload("res://bosskit.gd")

const SECOND := 0.65
const THIRD := 0.3
const DASH := 900.0
const DASH_SPEED := 980.0
const WIND := 235.0     # faster than anyone walks
const BLOW := 2.8
const LEE := 250.0      # how far behind a stone the wind is broken
const REST := 3.4
const SKY := Color(0.65, 0.92, 1.0)


static func begin(a, _arena) -> void:
	a.mind = Kit.fresh("hunt", 1.0)
	a.mind.air = 26.0


static func struck(a, _arena) -> float:
	return Kit.OPEN if a.mind.state == "rest" else 1.0


static func finish(a, arena) -> void:
	Kit.quiet(a, arena)
	arena.gust = Vector2.ZERO


## Is `p` in the lee of a stone while it blows along `dir`?
static func sheltered(map, p: Vector2, dir: Vector2) -> bool:
	for f in map.here(p):
		if f.t == "rock" and (p - f.p).dot(dir) > 0.0 and (p - f.p).dot(dir) < LEE and absf((p - f.p).dot(dir.orthogonal())) < f.r + 12.0:
			return true
	return false


static func think(a, arena, delta: float, t) -> void:
	var m: Dictionary = a.mind
	a.move = Vector2.ZERO
	a.knock = Vector2.ZERO if m.state != "hunt" else a.knock
	m.t -= delta
	m.air = move_toward(m.air, 0.0 if m.state == "rest" else 26.0, delta * 70.0)
	if m.state != "blow":
		arena.gust = Vector2.ZERO
	if m.state in ["hunt", "fan"]:
		var stage := Kit.new_stage(a, arena, t, SECOND, THIRD)
		if stage > 0:
			Kit.tell(arena, "The wind is getting up!" if stage == 2 else "It beats its wings in a fury!")
			Kit.go(a, "hunt", 1.1)
			return
	var dir: Vector2 = a.facing
	var dist := 9999.0
	if t != null:
		dist = a.pos.distance_to(t.pos)
		dir = (t.pos - a.pos).normalized()
	match m.state:
		"hunt":
			if t == null:
				return
			a.facing = dir
			a.move = (dir * clampf((dist - 280.0) / 80.0, -1.0, 1.0) + dir.orthogonal() * a.strafe * 0.8).limit_length(1.0)
			if m.t <= 0.0:
				_next(a, arena, dir)
		"aim":
			a.facing = m.dir
			if m.t <= 0.0:
				m.gone = 0.0
				m.hit = false
				Kit.go(a, "dash", 2.0)
				Game.sfx("hit", a.pos)
		"dash":
			var step: float = DASH_SPEED * delta
			a.pos += m.dir * step
			m.gone += step
			if t != null and not m.hit and t.pos.distance_to(a.pos) < a.radius + t.radius + 12.0:
				m.hit = true
				arena.hit(t, 16.0, m.dir * 620.0, a)
			var room: Vector2 = Kit.ROOM - Vector2(a.radius, a.radius)
			if m.gone >= DASH or absf(a.pos.x) > room.x or absf(a.pos.y) > room.y:
				a.pos = a.pos.clamp(-room, room)
				Kit.go(a, "hunt", 0.3 if not m.plan.is_empty() and m.plan[0] == "dash" else 0.9)
		"wind":
			a.facing = m.dir
			if m.t <= 0.0:
				Kit.go(a, "blow", BLOW)
				Game.sfx("boom", a.pos)
		"blow":
			a.facing = m.dir
			arena.gust = m.dir * WIND
			if int(m.stage) == 3:
				# Leaves and grit come down the wind with it.
				m.grit = m.get("grit", 0.0) - delta
				if m.grit <= 0.0:
					m.grit = 0.45
					arena.spit(a, m.dir.rotated(randf_range(-0.7, 0.7)), 320.0, 7.0, 250.0)
					arena.shots[-1].color = SKY
			if m.t <= 0.0:
				Kit.go(a, "hunt", 0.8)
		"fan":
			if m.t <= 0.0:
				Kit.fan(a, arena, dir, 5 if int(m.stage) < 3 else 8, 1.2, 260.0, 8.0, SKY)
				Kit.go(a, "hunt", 0.9)
		"rest":
			# It settles where you can get at it: not on a stone, nor out over the drop.
			var spot: Vector2 = a.pos.clamp(Vector2(-690, -430), Vector2(690, 430))
			for f in arena.map.features:
				if f.t == "rock" and f.p.distance_to(spot) < f.r + a.radius + 8.0:
					var out: Vector2 = spot - f.p if spot != f.p else Vector2.DOWN
					spot = f.p + out.normalized() * (f.r + a.radius + 10.0)
			a.pos = a.pos.move_toward(spot, 320.0 * delta)
			if m.t <= 0.0:
				Kit.go(a, "hunt", 0.6)


static func _next(a, arena, dir: Vector2) -> void:
	var m: Dictionary = a.mind
	if m.plan.is_empty():
		m.plan = [["dash", "wind", "fan", "dash", "rest"], ["dash", "dash", "wind", "fan", "rest"], ["dash", "dash", "dash", "wind", "fan", "rest"]][int(m.stage) - 1].duplicate()
	m.dir = dir
	match m.plan.pop_front():
		"dash":
			Kit.go(a, "aim", [0.95, 0.8, 0.65][int(m.stage) - 1])
		"wind":
			if not m.has("told"):
				m.told = true
				Kit.tell(arena, "Get behind a stone!")
			Kit.go(a, "wind", 1.2)
		"fan":
			Kit.go(a, "fan", 0.6)
		"rest":
			arena.say(a.pos, "TIRED", Color(1.0, 0.9, 0.5))
			Kit.go(a, "rest", REST)


static func dodge(me, boss, arena) -> Vector2:
	var m: Dictionary = boss.mind
	if m.state in ["aim", "dash"]:
		return Kit.sidestep(me, boss, m.dir, boss.radius + me.radius + 45.0)
	if m.state in ["wind", "blow"]:
		if sheltered(arena.map, me.pos, m.dir):
			return Vector2.ZERO
		var best := Vector2.INF
		for f in arena.map.features:
			if f.t == "rock":
				var lee: Vector2 = f.p + m.dir * (f.r + 40.0)
				if lee.distance_to(me.pos) < best.distance_to(me.pos):
					best = lee
		return (best - me.pos).normalized() * 3.0 if best != Vector2.INF else -m.dir * 3.0
	return Vector2.ZERO


static func draw_warning(c: CanvasItem, a) -> void:
	var m: Dictionary = a.mind
	if m.state == "aim":
		Kit.draw_path(c, a.pos, m.dir, DASH, a.radius + 12.0)
	elif m.state in ["wind", "blow"]:
		# Streaks across the whole eyrie show which way it blows, faint until it does.
		var strong: float = 0.75 if m.state == "blow" else 0.3
		var side: Vector2 = m.dir.orthogonal()
		for i in 46:
			var lane := fposmod(i * 173.0, 2000.0) - 1000.0
			var along := fposmod(i * 331.0 + a.anim * (900.0 if m.state == "blow" else 220.0), 2000.0) - 1000.0
			var at: Vector2 = m.dir * along + side * lane
			c.draw_line(at, at + m.dir * (90.0 if m.state == "blow" else 40.0), Color(0.9, 0.98, 1.0, strong * 0.7), 3.0)


static func draw(c: CanvasItem, a) -> void:
	var m: Dictionary = a.mind
	var pen := Kit.Pen.new(c, a, Color(0.05, 0.14, 0.2))
	var blue := Color(0.2, 0.62, 0.78)
	var gold := Color(0.95, 0.8, 0.35)
	pen.blobs._blob(c, a.pos + Vector2(0, 16), a.radius * (1.2 - m.get("air", 0.0) * 0.012), Color(0, 0, 0, 0.28))
	if load("res://bugs.gd").atlas != null:
		var rest: bool = m.state == "rest"
		_models(c, a, pen, rest, 0.0 if rest else sin(a.anim * (60.0 if m.state in ["wind", "blow"] else 34.0)) * 0.12)
		return
	for k in 2:
		pen.limbs([Vector2(8, -14 + k * 10), Vector2(20, -22 + k * 14), Vector2(24, -34 + k * 24)], 3.0, blue.darkened(0.4))
	# The long tail, banded.
	for k in 7:
		pen.part(Vector2(0, 74 - k * 10), Vector2(6.0 + k * 0.5, 7), 0.0, gold if k % 3 == 1 else blue.darkened(0.06 * (k % 2)), 2.5)
	# Four glassy wings: spread and blurred in flight, flat and drooping at rest.
	var resting: bool = m.state == "rest"
	var beat: float = 0.0 if resting else sin(a.anim * (60.0 if m.state in ["wind", "blow"] else 34.0)) * 0.12
	for w in [[Vector2(40, -14), Vector2(37, 9), -0.16 + beat], [Vector2(37, 9), Vector2(34, 10), 0.3 - beat]]:
		var droop: float = 0.45 if resting else 0.0
		pen.pair(w[0] + Vector2(0, 18.0 * droop), w[1], w[2] + droop, Color(0.8, 0.96, 1.0, 0.72), 2.5)
		pen.pair(w[0] + Vector2(22, -2 + 28.0 * droop), Vector2(6, 3), w[2] + droop, blue.darkened(0.3), 0.0)
	pen.part(Vector2(0, -6), Vector2(14, 17), 0.0, blue)
	pen.pair(Vector2(5, -8), Vector2(2.5, 10), 0.2, gold, 0.0)
	pen.part(Vector2(0, -27), Vector2(11, 8), 0.0, blue.darkened(0.2))
	pen.pair(Vector2(9, -30), Vector2(9, 9), 0.0, Color(1.0, 0.4, 0.3) if int(m.stage) == 3 else Color(0.35, 0.9, 0.6), 2.5)
	pen.pair(Vector2(7, -33), Vector2(3, 3), 0.0, Color(1, 1, 1, 0.8), 0.0)
	pen.done()
	if resting:
		Kit.stars(c, a)

static func _models(c: CanvasItem, a, pen, resting: bool, beat: float) -> void:
	var light: Color = Color(1.8, 1.8, 1.8) if pen.flash else Color.WHITE
	var mirror := Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO)
	_piece(c, "emperor/leg", pen.xf, light, true)
	_piece(c, "emperor/tail", pen.xf, light)
	# Wings beat in flight and droop at rest.
	for w in [["emperor/forewing", Vector2(8, -14), beat - 0.05], ["emperor/hindwing", Vector2(8, 6), -beat]]:
		var turn: float = w[2] + (0.45 if resting else 0.0)
		var wing: Transform2D = Transform2D(turn, w[1]) * Transform2D(0.0, -w[1])
		_piece(c, w[0], pen.xf * wing, light)
		_piece(c, w[0], pen.xf * mirror * wing, light)
	_piece(c, "emperor/thorax", pen.xf, light)
	_piece(c, "emperor/head", pen.xf, light * Color(1.6, 0.65, 0.6) if int(a.mind.stage) == 3 else light)
	pen.done()
	if resting:
		Kit.stars(c, a)


## The same creature drawn from the 3D sprites; `both` also stamps a right-hand piece's mirror image.
static func _piece(c: CanvasItem, key: String, xf: Transform2D, light: Color, both: bool = false) -> void:
	var bugs = load("res://bugs.gd")
	bugs._stamp(c, key, xf, light)
	if both:
		bugs._stamp(c, key, xf * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO), light)
