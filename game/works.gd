extends RefCounted
## What the Hollows, the Windshelf and the Humming Yard are made of, as map features:
## `roller`  (a, b, r, period, phase) a boulder rolling from a to b, again and again
## `cavein`  (p, r) ground the roof falls on while you are there
## `span`    (box, dir, period, phase, up) wind that carries you over a pit, while it blows
## `updraft` (p, r, to) throws whoever steps on it up to `to`
## `whirl`   (p, orbit, eye, spin, angle, r) a whirlwind going round p; r is how far out it reaches
## `pylon`   (p, r) a pylon; a set of them with `site` is the Humming Yard's landmark, played in order

const ROLL := 270.0
const HOP := 0.75
const SPAN_WARN := 1.2
const STONE := 58.0      # how wide a falling stone strikes
const FLASH := 0.75      # each pylon of the tune
const PAUSE := 1.5


# ---------------------------------------------------------------- where things are

static func roller_at(map, f: Dictionary, ahead: float = 0.0) -> Vector2:
	var k: float = fposmod(map.time + f.phase + ahead, f.period) * ROLL / f.a.distance_to(f.b)
	return f.a.lerp(f.b, k) if k < 1.0 else Vector2.INF


static func whirl_at(map, f: Dictionary, ahead: float = 0.0) -> Vector2:
	return f.p + Vector2.from_angle(f.angle + (map.time + ahead) * f.spin) * f.orbit


static func blowing(map, f: Dictionary) -> bool:
	return map._fixed_only or map._cycle(f) < f.up


## Does a wind bridge hold you up here?
static func carried(map, p: Vector2) -> bool:
	for f in map.here(p):
		if f.t == "span" and f.box.has_point(p) and blowing(map, f):
			return true
	return false


static func danger(map, f: Dictionary, p: Vector2) -> bool:
	if f.t == "roller":
		for ahead in [0.0, 0.25, 0.5, 0.8]:
			var at := roller_at(map, f, ahead)
			if at != Vector2.INF and at.distance_to(p) < f.r + 24.0:
				return true
	elif f.t == "whirl":
		for ahead in [0.0, 0.3, 0.6]:
			if whirl_at(map, f, ahead).distance_to(p) < f.eye + 30.0:
				return true
	return false


static func bad_start(f: Dictionary, p: Vector2) -> bool:
	if f.t == "roller":
		return Geometry2D.get_closest_point_to_segment(p, f.a, f.b).distance_to(p) < f.r + 24.0
	if f.t == "whirl":
		return absf(p.distance_to(f.p) - f.orbit) < f.eye + 24.0
	if f.t == "span":
		return f.box.grow(24.0).has_point(p)
	return (f.t == "updraft" or f.t == "pylon") and p.distance_to(f.p) < f.r + 24.0


# ---------------------------------------------------------------- every frame

static func drop_stone(arena, at: Vector2) -> void:
	if arena.map.height(at) < 0.0:
		return
	arena.zones.append({"kind": "stone", "pos": at, "r": STONE, "delay": 1.0, "max": 1.0, "team": 2, "from": null, "color": Color(0.7, 0.6, 0.5)})


## A falling stone hurts anyone.
static func land(arena, z: Dictionary) -> void:
	arena._ring(z.pos, z.r, z.color)
	arena.shake = maxf(arena.shake, 4.0)
	Game.sfx("hit", z.pos)
	for o in arena.actors:
		if o.alive and not o.under and o.pos.distance_to(z.pos) < z.r + o.radius * 0.5:
			_hurt(arena, o, 11.0, (o.pos - z.pos).normalized() * 300.0)


## The land's own blows: bosses shrug them off, and foes take more so that luring them pays.
static func _hurt(arena, o, amount: float, kb: Vector2) -> void:
	if o.boss() or (o.team == 1 and not o.awake):
		return
	if o.team == 0:
		amount *= arena.Run.foe_damage(arena.adv) if arena.adventure else 1.0
	else:
		amount *= 2.0
	arena.shove(o, kb)
	arena.terrain(o, amount, Color(0.9, 0.8, 0.65))


static func update(map, delta: float, arena) -> void:
	for f in map.features:
		match f.t:
			"roller":
				var at := roller_at(map, f)
				if at == Vector2.INF:
					f.hits = []
					continue
				for o in arena.actors:
					if o.alive and not o.flies() and not o.under and not f.get("hits", []).has(o) and o.pos.distance_to(at) < f.r + o.radius * 0.7:
						if not f.has("hits"):
							f.hits = []
						f.hits.append(o)
						var along: Vector2 = (f.b - f.a).normalized()
						var off: float = signf((o.pos - at).dot(along.orthogonal()))
						_hurt(arena, o, 14.0, along * 260.0 + along.orthogonal() * (off if off != 0.0 else 1.0) * 420.0)
			"whirl":
				var at := whirl_at(map, f)
				for o in arena.actors:
					if o.alive and not o.flies() and not o.under and not o.boss() and o.port_t <= 0.0 and o.pos.distance_to(at) < f.eye + o.radius * 0.5:
						o.port_t = 0.9
						arena._ring(at, f.eye + 12.0, Color(0.8, 0.96, 1.0))
						_hurt(arena, o, 5.0, (o.pos - f.p).normalized() * 560.0)
			"cavein":
				if arena.me != null and arena.me.alive and arena.me.pos.distance_to(f.p) < f.r:
					f.next = f.get("next", 0.8) - delta
					if f.next <= 0.0:
						f.next = randf_range(0.5, 0.85)
						var at: Vector2 = arena.me.pos + arena.me.move * 60.0 if randf() < 0.4 else f.p + Vector2.from_angle(randf() * TAU) * f.r * sqrt(randf())
						if at.distance_to(f.p) < f.r:
							drop_stone(arena, at)
			"updraft":
				for o in arena.actors:
					if o.alive and not o.flies() and not o.boss() and o.hop.is_empty() and o.pos.distance_to(f.p) < f.r and absf(o.level - map.height(f.p)) < 0.4:
						o.hop = {"from": o.pos, "to": f.to, "t": 0.0}
						o.rush_t = 0.0
						o.knock = Vector2.ZERO
						arena._ring(f.p, 50.0, Color(0.8, 0.96, 1.0))
						Game.sfx("hit", f.p)
	for o in arena.actors:
		if o.alive and not o.hop.is_empty():
			o.hop.t += delta / HOP
			var k: float = clampf(o.hop.t, 0.0, 1.0)
			o.pos = o.hop.from.lerp(o.hop.to, k)
			o.lift = sin(k * PI) * 110.0
			o.placed = false
			if k >= 1.0:
				o.hop = {}
	_tune(map, delta, arena)


# ---------------------------------------------------------------- the pylons' tune

## The order this run's pylons want to be touched in.
static func order(arena) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("tune %d" % int(arena.adv.get("seed", 0)))
	var out := [0, 1, 2, 3]
	for i in [3, 2, 1]:
		var k: int = rng.randi() % (int(i) + 1)
		var keep = out[i]
		out[i] = out[k]
		out[k] = keep
	return out


## They flash one after the other, over and over. Touch them in that order and the chest is yours.
static func _tune(map, delta: float, arena) -> void:
	var set_: Array = map.features.filter(func(f): return f.t == "pylon" and f.has("site"))
	if set_.size() < 4 or not arena.adventure or arena.me == null:
		return
	var spot: Dictionary = {}
	for s in arena.World.AREAS[arena.area].get("spots", []):
		if s.kind == "pylons":
			spot = s
	if spot.is_empty():
		return
	var done: bool = arena.world_state().used.has(spot.id)
	set_.sort_custom(func(a, b): return a.site < b.site)
	var first: Dictionary = set_[0]
	first.beat = first.get("beat", 0.0) + delta
	var want := order(arena)
	var got: int = first.get("got", 0)
	var beat: float = fposmod(first.beat, FLASH * 4.0 + PAUSE)
	for i in 4:
		var f: Dictionary = set_[i]
		f.lit = done or want.find(i) < got
		f.flash = not done and int(beat / FLASH) == want.find(i) and fposmod(beat, FLASH) < FLASH * 0.75
		var touched: bool = arena.me.alive and arena.me.pos.distance_to(f.p) < f.r + 22.0
		if touched and not f.get("near", false) and not done and not f.lit:
			if want[got] == i:
				got += 1
				first.got = got
				arena._ring(f.p, 90.0, Color(1.0, 0.95, 0.4))
				Game.sfx("win" if got == 4 else "hit", f.p)
				arena.banner = "%d of 4 pylons sing." % got
				arena.banner_t = 2.0
				if got == 4:
					arena.use_spot(spot)
					arena.banner = "The yard hums in tune!"
					arena.Run.drop(arena, spot.at + Vector2(0, 70), "")
					arena._win_petal()
					return
			else:
				first.got = 0
				first.beat = -0.5
				arena._ring(f.p, 120.0, Color(1.0, 0.4, 0.3))
				arena.banner = "Out of tune! Watch the order they flash in."
				arena.banner_t = 2.5
				arena.terrain(arena.me, 10.0, Color(1.0, 0.95, 0.5))
				arena.shove(arena.me, (arena.me.pos - f.p).normalized() * 520.0)
				map.stun(arena.me, 0.7, arena)
		f.near = touched


# ---------------------------------------------------------------- drawing

static func draw(c: CanvasItem, map, view: Rect2) -> void:
	var blobs = load("res://world.gd")
	for f in map.features:
		if not f.t in ["roller", "cavein", "span", "updraft", "whirl", "pylon"] or not map._seen(f, view):
			continue
		match f.t:
			"cavein":
				for i in 26:
					var at: Vector2 = f.p + Vector2.from_angle(i * 2.4) * f.r * sqrt((i + 0.5) / 26.0)
					blobs._blob(c, at, 7.0 + 5.0 * (i % 3), Color(0.3, 0.23, 0.17))
					blobs._blob(c, at - Vector2(1.5, 2.0), 5.0 + 4.0 * (i % 3), Color(0.52, 0.42, 0.32))
			"roller":
				var way: Vector2 = (f.b - f.a).normalized()
				c.draw_line(f.a, f.b, Color(0.3, 0.22, 0.16, 0.55), f.r * 1.5)
				for end in [f.a, f.b]:
					blobs._blob(c, end, f.r + 14.0, Color(0.1, 0.07, 0.05))
				var at := roller_at(map, f)
				if at != Vector2.INF and not c.get_viewport().disable_3d:
					blobs._blob(c, at + Vector2(0, 10), f.r + 4.0, Color(0, 0, 0, 0.35))
					blobs._blob(c, at, f.r, Color(0.13, 0.1, 0.09))
					blobs._blob(c, at, f.r - 4.0, Color(0.5, 0.42, 0.34))
					for i in 5:
						# Its pits roll over the top, so you see it turn.
						var k := fposmod(map.time * ROLL / (f.r * PI) + i * 0.2, 1.0) * 2.0 - 1.0
						var pit: Vector2 = at + way * k * f.r * 0.85 + way.orthogonal() * sin(i * 2.6) * f.r * 0.55 * sqrt(1.0 - k * k)
						blobs._blob(c, pit, f.r * 0.15 * sqrt(1.0 - k * k) + 1.0, Color(0.33, 0.27, 0.22))
			"span":
				var cyc: float = map._cycle(f)
				if cyc < f.up:
					var dying: bool = cyc > f.up - SPAN_WARN
					c.draw_rect(f.box, Color(0.7, 0.93, 1.0, 0.16 + (0.14 * sin(map.time * 22.0) if dying else 0.14)))
					map._draw_gale(c, f)
				else:
					# Asleep: only its posts, and dots that fill as it gets ready to blow again.
					var k: float = (cyc - f.up) / (f.period - f.up)
					for i in 7:
						var at: Vector2 = f.box.get_center() + f.dir * (i - 3) * (absf(f.dir.x) * f.box.size.x + absf(f.dir.y) * f.box.size.y) / 7.0
						blobs._blob(c, at, 5.0, Color(0.85, 0.97, 1.0, 0.85 if i < int(k * 7.0) else 0.2))
			"updraft":
				blobs._blob(c, f.p, f.r + 8.0, Color(0.2, 0.28, 0.36))
				blobs._blob(c, f.p, f.r, Color(0.55, 0.8, 0.92))
				for i in 4:
					var k := fposmod(map.time * 0.9 + i * 0.25, 1.0)
					c.draw_arc(f.p - Vector2(0, k * 46.0), f.r * (0.9 - 0.4 * k), 0, TAU, 28, Color(0.95, 1.0, 1.0, 0.8 * (1.0 - k)), 3.0, true)
				# Which way it throws you.
				var way: Vector2 = (f.to - f.p).normalized()
				for i in 2:
					var tip: Vector2 = f.p + way * (f.r + 24.0 + i * 18.0)
					c.draw_polyline(PackedVector2Array([tip - way * 10.0 + way.orthogonal() * 10.0, tip, tip - way * 10.0 - way.orthogonal() * 10.0]), Color(0.9, 1.0, 1.0, 0.8), 4.0, true)
			"whirl":
				c.draw_arc(f.p, f.orbit, 0, TAU, 72, Color(0.85, 0.95, 1.0, 0.16), 4.0)
				var at := whirl_at(map, f)
				for i in 6:
					var up := Vector2(sin(map.time * 5.0 + i) * 5.0, -i * 11.0)
					var wide: float = f.eye * (0.45 + i * 0.13)
					c.draw_arc(at + up, wide, map.time * 11.0 + i, map.time * 11.0 + i + 4.6, 22, Color(0.82, 0.93, 1.0, 0.75 - i * 0.08), 6.0)
			"pylon":
				_draw_pylon(c, blobs, map, f)


static func _draw_pylon(c: CanvasItem, blobs, map, f: Dictionary) -> void:
	var on: bool = f.get("lit", false)
	var hot: bool = on or f.get("flash", false)
	var light := Color(1.0, 0.95, 0.45) if hot else Color(0.35, 0.38, 0.5)
	blobs._blob(c, f.p + Vector2(0, 8), f.r + 10.0, Color(0, 0, 0, 0.35))
	if hot:
		blobs._blob(c, f.p, f.r + 34.0 + 4.0 * sin(map.time * 9.0), Color(1.0, 0.95, 0.4, 0.22))
	blobs._blob(c, f.p, f.r + 5.0, Color(0.07, 0.08, 0.14))
	blobs._blob(c, f.p, f.r, Color(0.28, 0.3, 0.42))
	for i in 3:
		c.draw_arc(f.p - Vector2(0, i * 9.0), f.r * (0.72 - i * 0.12), 0, TAU, 28, light.darkened(0.12 * (2 - i)), 5.0, true)
	blobs._blob(c, f.p - Vector2(0, 26), 10.0, Color(0.07, 0.08, 0.14))
	blobs._blob(c, f.p - Vector2(0, 26), 7.5, light)


## The shadow of a stone on its way down, and the stone.
static func draw_stone(c: CanvasItem, z: Dictionary) -> void:
	var blobs = load("res://world.gd")
	var k: float = 1.0 - clampf(z.delay / z.max, 0.0, 1.0)
	blobs._blob(c, z.pos, z.r * (0.5 + 0.5 * k), Color(0, 0, 0, 0.16 + 0.3 * k))
	c.draw_arc(z.pos, z.r, 0, TAU, 36, Color(1.0, 0.45, 0.3, 0.8), 3.0, true)
	var at: Vector2 = z.pos - Vector2(0, (1.0 - k) * 420.0)
	if k > 0.35 and not c.get_viewport().disable_3d:
		blobs._blob(c, at, 27.0, Color(0.14, 0.1, 0.08))
		blobs._blob(c, at, 23.0, Color(0.5, 0.41, 0.32))
		blobs._blob(c, at - Vector2(6, 7), 9.0, Color(0.62, 0.53, 0.42))


## All that shows of a bug under the ground: a ripple of earth.
static func draw_under(c: CanvasItem, a) -> void:
	var blobs = load("res://world.gd")
	for i in 5:
		var back: Vector2 = a.pos - a.look * i * a.radius * 0.8 + a.look.orthogonal() * sin(a.anim * 14.0 + i * 1.7) * 5.0
		var r: float = a.radius * (1.05 - i * 0.17)
		blobs._blob(c, back, r, Color(0.22, 0.15, 0.1, 0.9))
		blobs._blob(c, back - Vector2(2, 4), r * 0.72, Color(0.55, 0.42, 0.3))
