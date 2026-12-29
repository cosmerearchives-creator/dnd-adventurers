extends RefCounted
## The Silk maps. The edge of the floor is a wall of webs and there are webs on the ground:
##   `cobweb`  (p, r)  a web on the ground
##   `weaver`  (rx, ry) a giant spider walking round outside the wall (the Weaver's Web only)
## Anything that walks and touches a web is stuck for STICK seconds and then cannot be caught
## again for FREE seconds. Shots stop at the wall. If a weaver walks the map it turns towards
## whoever touched a web and spits a web at them: the one hit is helpless for WRAP seconds (any
## blow, a friend's shove too, breaks the web), and right after that the weaver drops on the spot.
## Whoever has not walked away by then is carried off. A side that has two of its wizards carried
## off has lost the round.

const STICK := 0.5
const FREE := 0.5
const WRAP := 2.0
const DROP_WARN := 1.2   # the shadow shows this long before the spider lands
const GRAB_WAIT := 0.5   # after the web lets go the spider is still coming down
const ESCAPE := 50.0     # how far you must be from where you were caught
const SPIT_AIM := 0.55
const SPIT_SPEED := 560.0
const COOLDOWN := 2.5
const WALK := 0.32       # radians a second round the outside
const MEMORY := 3.0      # how long a touched web is remembered

const WEB := Color(0.93, 0.94, 1.0)


# ---------------------------------------------------------------- touching webs

static func wrappable(a) -> bool:
	return a.alive and a.wrap_t <= 0.0 and not (a.flies() or a.boss() or a.kind == "dummy" or a.kind == "errand" or a.under)


static func stuck_by(a) -> bool:
	return a.web_guard > 0.0 or not wrappable(a)


## A bug walked into a web (a cobweb, or the wall at its edge).
static func stick(arena, a) -> void:
	if stuck_by(a):
		return
	a.root_t = maxf(a.root_t, STICK)
	a.web_guard = STICK + FREE
	a.knock *= 0.2
	a.rush_t = 0.0
	arena._ring(a.pos, a.radius + 10.0, WEB)
	arena.say(a.pos + Vector2(0, -30), "STUCK", Color(0.9, 0.92, 1.0))
	for f in arena.map.features:
		if f.t == "weaver":
			f.touched.append({"who": a, "t": MEMORY})


## Any blow breaks the web round a bug.
static func broken(arena, a) -> void:
	if a.wrap_t <= 0.0:
		return
	a.wrap_t = 0.0
	a.stun_t = 0.0
	a.web_guard = FREE
	arena._ring(a.pos, a.radius + 16.0, WEB)
	arena.say(a.pos + Vector2(0, -30), "FREE", Color(0.9, 1.0, 0.9))
	for f in arena.map.features:
		if f.t == "weaver":
			f.grabs = f.grabs.filter(func(g): return g.who != a)
	a.grab_spot = Vector2.INF


## Which way a computer player should lean to keep clear of webs, and away from the spot where the
## spider is about to land.
static func steer(a, arena) -> Vector2:
	if a.grab_spot != Vector2.INF and a.wrap_t <= 0.0:
		var out: Vector2 = a.pos - a.grab_spot
		return (out.normalized() if out != Vector2.ZERO else Vector2.RIGHT) * 6.0
	var push := Vector2.ZERO
	for f in arena.map.features:
		if f.t == "cobweb":
			var away: Vector2 = a.pos - f.p
			if away.length() < f.r + 46.0:
				push += away.normalized() * 1.6
	return push


# ---------------------------------------------------------------- the weaver

static func _spot(f: Dictionary) -> Vector2:
	return Vector2(cos(f.ang) * f.rx, sin(f.ang) * f.ry)


static func _ready_up(f: Dictionary) -> void:
	if f.has("ang"):
		return
	f.ang = PI * 0.5
	f.p = _spot(f)
	f.look = Vector2.DOWN
	f.mode = "walk"
	f.timer = 0.0
	f.cool = 1.5
	f.aim_at = null
	f.touched = []
	f.grabs = []
	f.spits = []
	f.landed = []
	f.dir = 1.0 if randf() < 0.5 else -1.0


static func update(map, delta: float, arena) -> void:
	for a in arena.actors:
		if a.web_guard > 0.0:
			a.web_guard = maxf(0.0, a.web_guard - delta)
		if a.wrap_t > 0.0:
			a.wrap_t = maxf(0.0, a.wrap_t - delta)
			a.stun_t = maxf(a.stun_t, a.wrap_t)
			a.casts.clear()
	for f in map.features:
		if f.t == "weaver":
			_ready_up(f)
			_run(map, f, delta, arena)


static func _run(map, f: Dictionary, delta: float, arena) -> void:
	f.cool -= delta
	for t in f.touched:
		t.t -= delta
	f.touched = f.touched.filter(func(t): return t.t > 0.0 and t.who.alive and t.who.wrap_t <= 0.0)
	match f.mode:
		"walk":
			f.ang += f.dir * WALK * delta
			var now: Vector2 = _spot(f)
			if now != f.p:
				f.look = f.look.lerp((now - f.p).normalized(), 0.2).normalized()
			f.p = now
			if f.cool <= 0.0 and not f.touched.is_empty():
				var best = null
				for t in f.touched:
					if best == null or t.who.pos.distance_to(f.p) < best.pos.distance_to(f.p):
						best = t.who
				f.aim_at = best
				f.mode = "aim"
				f.timer = SPIT_AIM
		"aim":
			if f.aim_at == null or not f.aim_at.alive or f.aim_at.wrap_t > 0.0:
				f.mode = "walk"
			else:
				f.look = (f.aim_at.pos - f.p).normalized()
				f.timer -= delta
				if f.timer <= 0.0:
					f.spits.append({"pos": f.p, "vel": f.look * SPIT_SPEED, "t": 2.0})
					f.touched = f.touched.filter(func(t): return t.who != f.aim_at)
					f.cool = COOLDOWN
					f.mode = "walk"
					f.aim_at = null
	_fly(map, f, delta, arena)
	_grab(map, f, delta, arena)
	for l in f.landed:
		l.t -= delta
	f.landed = f.landed.filter(func(l): return l.t > 0.0)


## The spat webs: the first bug one reaches is wrapped.
static func _fly(map, f: Dictionary, delta: float, arena) -> void:
	var keep: Array = []
	for s in f.spits:
		s.t -= delta
		s.pos += s.vel * delta
		var hit = null
		for o in arena.actors:
			if wrappable(o) and o.level <= 0.6 and s.pos.distance_to(o.pos) < 14.0 + o.radius:
				hit = o
				break
		if hit != null:
			web_up(arena, f, hit)
		elif s.t > 0.0 and map.solid_at(s.pos, 8.0) == null:
			keep.append(s)
	f.spits = keep


static func web_up(arena, f: Dictionary, a) -> void:
	a.wrap_t = WRAP
	a.stun_t = maxf(a.stun_t, WRAP)
	a.rush_t = 0.0
	a.casts.clear()
	arena._ring(a.pos, a.radius + 14.0, WEB)
	arena.say(a.pos + Vector2(0, -30), "WEBBED", Color(0.9, 0.92, 1.0))
	Game.sfx("hit", a.pos)
	f.grabs.append({"who": a, "spot": a.pos, "t": WRAP + GRAB_WAIT})


static func _grab(map, f: Dictionary, delta: float, arena) -> void:
	var keep: Array = []
	for g in f.grabs:
		g.t -= delta
		var who = g.who
		if not who.alive:
			continue
		if g.t > GRAB_WAIT:
			who.grab_spot = Vector2.INF   # still in the web
		else:
			who.grab_spot = g.spot       # free, and the spider is coming down
		if g.t > 0.0:
			keep.append(g)
			continue
		who.grab_spot = Vector2.INF
		var took: bool = who.pos.distance_to(g.spot) <= ESCAPE
		f.landed.append({"pos": g.spot, "t": 0.7, "took": took})
		arena.shake = maxf(arena.shake, 6.0)
		if took and not (arena.practice and who.team == 0):
			carry_off(arena, map, who)
	f.grabs = keep


static func carry_off(arena, map, who) -> void:
	arena.say(who.pos + Vector2(0, -30), "CARRIED OFF", Color(1.0, 0.8, 0.8))
	if who.kind == "wizard":
		map.taken[who.team] += 1
	arena._die(who)


## Has the weaver carried off two of this side's wizards?
static func lost(map, team: int) -> bool:
	return map.taken[team] >= 2


# ---------------------------------------------------------------- drawing

static func backdrop(c: CanvasItem, t: float, centre: Vector2, half: Vector2) -> void:
	c.draw_rect(Rect2(centre - half, half * 2.0), Color(0.07, 0.06, 0.1))
	var line := Color(0.8, 0.82, 1.0, 0.05)
	for i in 24:
		var d := Vector2.from_angle(TAU * i / 24.0)
		c.draw_line(d * 120.0, d * 1500.0, line, 2.0)
	for r in range(180, 1500, 150):
		var ring := PackedVector2Array()
		for i in 25:
			var k := TAU * i / 24.0
			ring.append(Vector2.from_angle(k) * (r - 14.0 * (0.5 + 0.5 * sin(k * 12.0))))
		c.draw_polyline(ring, line, 2.0, true)
	for i in 18:
		var p := Vector2(fposmod(i * 211.7, 1600.0) - 800.0, fposmod(i * 137.1 + sin(t * 0.4 + i) * 20.0, 1000.0) - 500.0)
		c.draw_circle(p, 2.0, Color(0.8, 0.85, 1.0, 0.18))


## The wall: a silk rope all the way round with threads running out and in.
static func rim(c: CanvasItem, outlines: Array, pieces: Array) -> void:
	for i in outlines.size():
		c.draw_polyline(outlines[i], Color(0.55, 0.57, 0.75, 0.22), 56.0, true)
		c.draw_polyline(outlines[i], Color(0.8, 0.82, 0.95, 0.4), 30.0, true)
		var centre := Vector2.ZERO
		for p in pieces[i]:
			centre += p
		centre /= maxf(1.0, pieces[i].size())
		var path: PackedVector2Array = outlines[i]
		for k in path.size() - 1:
			var a: Vector2 = path[k]
			var b: Vector2 = path[k + 1]
			var n := maxi(1, int(a.distance_to(b) / 34.0))
			for s in n:
				var at: Vector2 = a.lerp(b, float(s) / n)
				var out: Vector2 = (b - a).orthogonal().normalized()
				if out.dot(at - centre) < 0.0:
					out = -out
				c.draw_line(at - out * 14.0, at + out * 34.0, Color(0.95, 0.96, 1.0, 0.55), 2.0, true)
		c.draw_polyline(outlines[i], Color(0.97, 0.98, 1.0, 0.95), 5.0, true)


static func draw_cobweb(c: CanvasItem, f: Dictionary, t: float) -> void:
	if c.get_viewport().disable_3d:  # the 3D view strings a real one (wells3d.gd)
		c.draw_circle(f.p, f.r, Color(0.9, 0.92, 1.0, 0.12))
		return
	var r: float = f.r
	c.draw_circle(f.p, r, Color(0.9, 0.92, 1.0, 0.1))
	for i in 8:
		c.draw_line(f.p, f.p + Vector2.from_angle(TAU * i / 8.0) * r, Color(0.95, 0.96, 1.0, 0.75), 2.0, true)
	for ring in [0.4, 0.7, 1.0]:
		var pts := PackedVector2Array()
		for i in 9:
			var k := TAU * i / 8.0
			var sag: float = 0.86 if i % 2 == 1 else 1.0
			pts.append(f.p + Vector2.from_angle(k) * r * ring * sag)
		c.draw_polyline(pts, Color(0.95, 0.96, 1.0, 0.7), 2.0, true)
	c.draw_circle(f.p + Vector2(r * 0.45, -r * 0.2), 3.0, Color(0.7, 0.9, 1.0, 0.7 + 0.2 * sin(t * 2.0 + f.p.x)))


static func _legs(c: CanvasItem, at: Vector2, face: Vector2, size: float, phase: float, color: Color) -> void:
	for side in [-1.0, 1.0]:
		for i in 4:
			var spread: float = (float(i) - 1.5) * 0.55
			var base: Vector2 = face.rotated(side * (PI * 0.5 + spread * 0.7))
			var wiggle: float = sin(phase * 5.0 + i * 1.7 + (side + 1.0)) * 0.18
			var knee: Vector2 = at + base.rotated(wiggle) * size * 0.9 + face * (spread * size * 0.2)
			var foot: Vector2 = knee + base.rotated(wiggle - side * 0.5) * size * 0.95
			c.draw_polyline(PackedVector2Array([at + base * size * 0.25, knee, foot]), color, maxf(2.0, size * 0.09), true)


static func draw_spider(c: CanvasItem, at: Vector2, face: Vector2, size: float, phase: float, alpha: float = 1.0) -> void:
	var giants = load("res://giants.gd")
	if giants.has():
		_weaver(giants, c, Transform2D(face.angle() + PI / 2.0, at) * Transform2D.IDENTITY.scaled(Vector2.ONE * size / 52.0), phase, Color(1, 1, 1, alpha))
		c.draw_set_transform(Vector2.ZERO)
		return
	var body := Color(0.2, 0.15, 0.22, alpha)
	_legs(c, at, face, size, phase, Color(0.14, 0.1, 0.17, alpha))
	c.draw_circle(at - face * size * 0.75, size * 0.75, body)
	c.draw_circle(at - face * size * 0.75, size * 0.45, Color(0.52, 0.2, 0.28, alpha))
	c.draw_circle(at + face * size * 0.2, size * 0.5, Color(0.26, 0.2, 0.3, alpha))
	for e in [-1.0, 1.0]:
		var eye: Vector2 = at + face * size * 0.55 + face.orthogonal() * e * size * 0.2
		c.draw_circle(eye, size * 0.11, Color(1.0, 0.35, 0.3, alpha))


## Drawn at size 52, head up.
static func _weaver(giants, c: CanvasItem, base: Transform2D, phase: float, light: Color) -> void:
	for side in [-1.0, 1.0]:
		for i in 4:
			var wiggle := sin(phase * 5.0 + i * 1.7 + side) * 8.0
			var root := Vector2(side * 14, -14 + i * 8)
			var tip := Vector2(side * (82 if i == 1 or i == 2 else 68), -68 + i * 40 + wiggle)
			giants.limb(c, base, "weaver/leg", root, tip, (root + tip) / 2.0 + Vector2(side * 4, -34), 0.0, light)
	for side in [-1.0, 1.0]:
		giants.limb(c, base, "weaver/fang", Vector2(side * 11, -30), Vector2(side * 7, -58), Vector2(side * 24, -46), 0.0, light)
	giants.part(c, base, "weaver/abdomen", Vector2(0, 36), Vector2(0, 84), 0.0, light)
	giants.part(c, base, "weaver/head", Vector2(0, -13), Vector2(56, 0), 0.0, light)


## Above the bugs: the weaver, what it spat, and where it is about to land.
static func draw_over(c: CanvasItem, map, t: float) -> void:
	for f in map.features:
		if f.t != "weaver" or not f.has("ang"):
			continue
		for g in f.grabs:
			if g.t < DROP_WARN + GRAB_WAIT:
				var k: float = 1.0 - clampf((g.t - GRAB_WAIT * 0.3) / (DROP_WARN + GRAB_WAIT), 0.0, 1.0)
				c.draw_circle(g.spot, 12.0 + 54.0 * k, Color(0, 0, 0, 0.12 + 0.3 * k))
				c.draw_arc(g.spot, ESCAPE, 0, TAU, 32, Color(1.0, 0.6, 0.6, 0.3 + 0.4 * k), 2.0, true)
				if g.t < 0.3:
					draw_spider(c, g.spot + Vector2(0, -400.0 * g.t), Vector2.DOWN, 50.0, t * 3.0)
		for l in f.landed:
			draw_spider(c, l.pos, Vector2.DOWN, 50.0, t * 3.0, clampf(l.t / 0.35, 0.0, 1.0))
		for s in f.spits:
			c.draw_circle(s.pos, 13.0, Color(0.85, 0.88, 1.0, 0.35))
			c.draw_circle(s.pos, 8.0, WEB)
		if f.mode == "aim" and f.aim_at != null:
			var k: float = 1.0 - f.timer / SPIT_AIM
			c.draw_line(f.p, f.p + f.look * 240.0, Color(1.0, 1.0, 1.0, 0.15 + 0.4 * k), 2.0 + 3.0 * k, true)
		draw_spider(c, f.p, f.look, 52.0, t)


## The web round a bug that was spat on.
static func draw_wrap(c: CanvasItem, p: Vector2, r: float, left: float) -> void:
	c.draw_circle(p, r + 8.0, Color(0.92, 0.94, 1.0, 0.45))
	for i in 7:
		var k := TAU * i / 7.0
		c.draw_line(p + Vector2.from_angle(k) * (r + 8.0), p + Vector2.from_angle(k + 2.5) * (r + 8.0), Color(1, 1, 1, 0.9), 2.0, true)
	c.draw_arc(p, r + 8.0, 0, TAU, 28, Color(1, 1, 1, 0.95), 3.0, true)
	if left < 0.5:
		c.draw_arc(p, r + 14.0, 0, TAU * (left / 0.5), 24, Color(1.0, 0.6, 0.6), 3.0, true)
