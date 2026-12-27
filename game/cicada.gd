extends RefCounted
## The Thunder Cicada, boss of the Humming Yard. Lit pylons feed it: while any is lit, blows hardly
## hurt it. Touch each lit pylon to ground it; once all are dark it falls silent and is open.
## Two pylons feed it at first, three from 65% and all four, joined by lightning, from 30%.

const Data = preload("res://data.gd")
const Kit = preload("res://bosskit.gd")

const SECOND := 0.65
const THIRD := 0.3
const FED := 0.35     # how much of a blow gets through while it is fed
const SILENT := 6.0
const TOUCH := 52.0
const SPARK := Color(1.0, 0.93, 0.35)


static func pylons(map) -> Array:
	return map.features.filter(func(f): return f.t == "pylon")


static func lit(map) -> Array:
	return pylons(map).filter(func(f): return f.get("lit", false))


static func begin(a, arena) -> void:
	a.mind = Kit.fresh("hunt", 1.2)
	_light(a, arena)


static func struck(a, arena) -> float:
	if a.mind.state == "silent":
		return Kit.OPEN
	if lit(arena.map).is_empty():
		return 1.0
	if a.mind.get("hum", 0.0) <= 0.0:
		a.mind.hum = 0.8
		arena.say(a.pos, "CHARGED", SPARK)
	return FED


static func finish(a, arena) -> void:
	Kit.quiet(a, arena)
	for f in pylons(arena.map):
		f.lit = false
	arena.map.features = arena.map.features.filter(func(f): return f.t != "arc")


static func _light(a, arena) -> void:
	var all := pylons(arena.map)
	all.shuffle()
	for i in all.size():
		all[i].lit = i < int(a.mind.stage) + 1


static func think(a, arena, delta: float, t) -> void:
	var m: Dictionary = a.mind
	a.move = Vector2.ZERO
	m.t -= delta
	m.hum = m.get("hum", 0.0) - delta
	if m.state != "silent":
		if t != null:
			for f in lit(arena.map):
				if f.p.distance_to(t.pos) < TOUCH:
					f.lit = false
					arena._ring(f.p, 70.0, SPARK)
					Game.sfx("hit", f.p)
					if lit(arena.map).is_empty():
						arena.say(a.pos, "SILENCED", Color(1.0, 0.9, 0.5))
						arena.shake = 9.0
						m.plan = []
						m.air = 0.0
						Kit.go(a, "silent", SILENT)
						return
		if m.state == "hunt":
			var stage := Kit.new_stage(a, arena, t, SECOND, THIRD)
			if stage > 0:
				_light(a, arena)
				Kit.tell(arena, "Another pylon wakes!" if stage == 2 else "Lightning leaps between the pylons!")
				if stage == 3:
					var p: Array = pylons(arena.map).map(func(f): return f.p)
					p.sort_custom(func(x, y): return x.angle() < y.angle())
					for i in p.size():
						arena.map.features.append({"t": "arc", "a": p[i], "b": p[(i + 1) % p.size()], "period": 5.0, "phase": i * 1.25, "wait": 0.0})
				Kit.go(a, "hunt", 1.2)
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
			a.move = dir * 0.7 if dist > 260.0 else Vector2.ZERO
			if m.t <= 0.0:
				_next(a, arena, t, dir, dist)
		"song":
			a.knock = Vector2.ZERO
			if m.t <= 0.0:
				_ring_of_sound(a, arena, m.dir)
				m.left = int(m.left) - 1
				if int(m.left) > 0:
					m.dir = m.dir.rotated(randf_range(0.9, 1.6) * (1.0 if randf() < 0.5 else -1.0))
					Kit.go(a, "song", 1.0)
				else:
					Kit.go(a, "hunt", 1.4)
		"bolts":
			a.facing = dir
			m.beat = m.get("beat", 0.0) - delta
			if m.beat <= 0.0 and t != null:
				m.beat = 0.6
				arena.slam(a, t.pos + t.move * 30.0, 58.0, 0.95, 10.0, 420.0)
			if m.t <= 0.0:
				Kit.go(a, "hunt", 1.3)
		"hop":
			# Up, and down on a marked spot.
			a.knock = Vector2.ZERO
			var k: float = clampf(1.0 - m.t / m.long, 0.0, 1.0)
			a.pos = m.from.lerp(m.mark, k)
			m.air = sin(k * PI) * 90.0
			if m.t <= 0.0:
				m.air = 0.0
				Kit.go(a, "hunt", 0.9)
		"silent":
			a.knock = Vector2.ZERO
			if m.t <= 0.0:
				_light(a, arena)
				arena._ring(a.pos, 120.0, SPARK)
				Kit.go(a, "hunt", 0.8)


## A ring of sound with one gap in it, towards `gap`.
static func _ring_of_sound(a, arena, gap: Vector2) -> void:
	var count := 26
	for i in count:
		var way := Vector2.from_angle(gap.angle() + TAU * i / count)
		if absf(way.angle_to(gap)) < 0.5:
			continue
		arena.spit(a, way, 195.0, 7.0, 260.0)
		arena.shots[-1].color = SPARK
		arena.shots[-1].life = 3.6
	arena._ring(a.pos, 90.0, SPARK)
	Game.sfx("boom", a.pos)


static func _next(a, arena, t, dir: Vector2, dist: float) -> void:
	var m: Dictionary = a.mind
	var stage := int(m.stage)
	if m.plan.is_empty():
		m.plan = [["song", "bolts", "hop"], ["bolts", "song", "hop", "song"], ["song", "bolts", "hop", "hop", "song"]][stage - 1].duplicate()
	var act: String = "hop" if dist < 105.0 and not m.near else m.plan.pop_front()
	m.near = act == "hop"
	match act:
		"song":
			if not m.has("told"):
				m.told = true
				Kit.tell(arena, "The lit pylons feed it. Touch them to ground them!", 4.0)
			m.left = 1 if stage == 1 else 2
			m.dir = dir.rotated(randf_range(-0.9, 0.9))
			Kit.go(a, "song", 1.0)
		"bolts":
			m.beat = 0.0
			Kit.go(a, "bolts", 1.4 if stage == 1 else 2.0)
		"hop":
			m.from = a.pos
			m.mark = (t.pos if t != null else Vector2.ZERO).clamp(Vector2(-760, -460), Vector2(760, 460))
			m.long = 1.1 if stage < 3 else 0.95
			arena.slam(a, m.mark, 92.0, m.long, 13.0, 560.0)
			Kit.go(a, "hop", m.long)


static func dodge(me, boss, arena) -> Vector2:
	if boss.mind.state == "silent":
		return Vector2.ZERO
	if boss.mind.state == "song":
		# Stand where the ring has its gap.
		var gap: Vector2 = boss.pos + boss.mind.dir * clampf(me.pos.distance_to(boss.pos), 120.0, 260.0)
		return (gap - me.pos).limit_length(60.0) / 20.0
	var best := Vector2.INF
	for f in lit(arena.map):
		if f.p.distance_to(me.pos) < best.distance_to(me.pos):
			best = f.p
	return (best - me.pos).normalized() * 2.6 if best != Vector2.INF else Vector2.ZERO


static func draw_warning(c: CanvasItem, a) -> void:
	var m: Dictionary = a.mind
	if m.state == "song":
		# The gap shows before it sings.
		var mid: float = m.dir.angle()
		c.draw_arc(a.pos, a.radius + 34.0, mid + 0.5, mid + TAU - 0.5, 48, Color(SPARK, 0.85), 6.0, true)
		for s in [-0.5, 0.5]:
			c.draw_line(a.pos + Vector2.from_angle(mid + s) * (a.radius + 20.0), a.pos + Vector2.from_angle(mid + s) * 260.0, Color(0.6, 1.0, 0.7, 0.5), 4.0, true)


## A crackling line from every lit pylon to it.
static func draw_feed(c: CanvasItem, a, map) -> void:
	if a.mind.state == "silent":
		return
	for f in lit(map):
		var line := PackedVector2Array()
		for i in 11:
			var k := i / 10.0
			line.append(f.p.lerp(a.pos, k) + (a.pos - f.p).normalized().orthogonal() * sin(k * PI) * randf_range(-14.0, 14.0))
		c.draw_polyline(line, Color(0.5, 0.75, 1.0, 0.35), 8.0)
		c.draw_polyline(line, Color(1.0, 0.97, 0.7, 0.9), 2.5)


static func draw(c: CanvasItem, a) -> void:
	var m: Dictionary = a.mind
	var pen := Kit.Pen.new(c, a, Color(0.07, 0.08, 0.16))
	var body := Color(0.28, 0.32, 0.55)
	var silent: bool = m.state == "silent"
	var glow := Color(0.5, 0.5, 0.45) if silent else SPARK
	pen.blobs._blob(c, a.pos + Vector2(0, 14), a.radius * (1.3 - m.get("air", 0.0) * 0.005), Color(0, 0, 0, 0.28))
	if load("res://bugs.gd").atlas != null:
		_models(c, a, pen, glow, silent)
		return
	for k in 3:
		pen.limbs([Vector2(14, -14 + k * 10), Vector2(32, -24 + k * 17), Vector2(38, -38 + k * 30)], 4.5, body.darkened(0.3))
	pen.part(Vector2(0, 24), Vector2(22, 32), 0.0, body)
	for k in 4:
		pen.part(Vector2(0, 12 + k * 11), Vector2(19 - k * 3, 3), 0.0, glow if (k + int(a.anim * 8.0)) % 4 == 0 and not silent else body.darkened(0.3), 0.0)
	# Long veined wings along its sides, lifted when it sings.
	var lift: float = 0.35 if m.state in ["song", "hop"] else 0.0
	pen.pair(Vector2(21 + 14.0 * lift, 24), Vector2(13, 43), -0.2 - lift, Color(0.72, 0.85, 1.0, 0.75), 2.5)
	pen.pair(Vector2(21 + 14.0 * lift, 22), Vector2(2, 34), -0.2 - lift, Color(0.35, 0.45, 0.75), 0.0)
	# The drums under its wings.
	pen.pair(Vector2(13, 2), Vector2(8, 8), 0.0, glow, 2.5)
	pen.part(Vector2(0, -14), Vector2(24, 15), 0.0, body.lightened(0.1))
	pen.part(Vector2(0, -12), Vector2(10, 5), 0.0, glow, 0.0)
	pen.part(Vector2(0, -30), Vector2(22, 10), 0.0, body)
	pen.pair(Vector2(22, -32), Vector2(7.5, 7.5), 0.0, Color(1.0, 0.35, 0.3) if int(m.stage) == 3 else Color(0.95, 0.5, 0.2), 2.5)
	for x in [-5.0, 0.0, 5.0]:
		pen.part(Vector2(x, -34 - absf(x) * -0.4), Vector2(1.8, 1.8), 0.0, glow, 0.0)
	pen.done()
	if silent:
		Kit.stars(c, a)

static func _models(c: CanvasItem, a, pen, glow: Color, silent: bool) -> void:
	var light: Color = Color(1.8, 1.8, 1.8) if pen.flash else Color.WHITE
	_piece(c, "thunder/leg", pen.xf, light, true)
	_piece(c, "thunder/thorax", pen.xf, light)
	# The wings lift away from the body while it sings.
	var lift: float = 0.35 if a.mind.state in ["song", "hop"] else 0.0
	var root := Vector2(10, -12)
	var wing: Transform2D = Transform2D(-lift, root) * Transform2D(0.0, -root)
	var mirror := Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO)
	_piece(c, "thunder/wing", pen.xf * wing, light)
	_piece(c, "thunder/wing", pen.xf * mirror * wing, light)
	pen.pair(Vector2(13, 2), Vector2(7, 7), 0.0, glow, 2.5)
	for k in 4:
		if (k + int(a.anim * 8.0)) % 4 == 0 and not silent:
			pen.part(Vector2(0, 12 + k * 11), Vector2(12 - k * 2, 2.5), 0.0, glow, 0.0)
	_piece(c, "thunder/head", pen.xf, light * Color(1.5, 0.7, 0.7) if int(a.mind.stage) == 3 else light)
	pen.done()
	if silent:
		Kit.stars(c, a)


## The same creature drawn from the 3D sprites; `both` also stamps a right-hand piece's mirror image.
static func _piece(c: CanvasItem, key: String, xf: Transform2D, light: Color, both: bool = false) -> void:
	var bugs = load("res://bugs.gd")
	bugs._stamp(c, key, xf, light)
	if both:
		bugs._stamp(c, key, xf * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO), light)
