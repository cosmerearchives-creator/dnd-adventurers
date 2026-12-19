extends RefCounted
## What the Cinderlands' own sites are made of, as map features:
## `lake` (box) lava too wide to walk through, crossed on `isle` (p, r), dry ground in it, and
## `slab` (box), a piece of bridge that cracks when stepped on, sinks, and comes back up;
## `flood` (box) lava that closes in on the Scorpion's den;
## `drift` (p, r) deep ash: slow to wade through, and Ticks sleep buried in it.

const CRACK := 0.9   # from the first step on a slab until it sinks
const SUNK := 4.0
const WADE := 0.72   # how fast you walk in ash
const NEAR := 125.0  # how close you come before a buried Tick bursts out


## Is this slab above the lava?
static func up(map, f: Dictionary) -> bool:
	return not f.has("step") or map.time - f.step < CRACK


## Does the lake `f` burn at `p`? `whole` counts every slab as standing, for planning a route.
static func burns(map, f: Dictionary, p: Vector2, whole: bool) -> bool:
	if not f.box.grow(-4.0).has_point(p):
		return false
	for g in map.here(p):
		if g.t == "isle" and p.distance_to(g.p) < g.r:
			return false
		if g.t == "slab" and g.box.has_point(p) and (whole or up(map, g)):
			return false
	return true


## The Scorpion's den drains or floods to `dry` in so many seconds.
static func flood(map, dry: Rect2, seconds: float) -> void:
	for f in map.features:
		if f.t == "flood":
			f.from = dry if seconds <= 0.0 or not f.has("dry") else dry_now(map, f, false)
			f.dry = dry
			f.since = map.time
			f.long = maxf(seconds, 0.01)


## What is dry at this moment; `soon` also leaves out what is about to flood.
static func dry_now(map, f: Dictionary, soon: bool) -> Rect2:
	if not f.has("dry"):
		return f.box
	var k: float = clampf((map.time - f.since) / f.long, 0.0, 1.0)
	if soon and f.dry.get_area() < f.from.get_area():
		return f.dry
	return Rect2(f.from.position.lerp(f.dry.position, k), f.from.size.lerp(f.dry.size, k))


## Too close to a lake to be put down there?
static func bad_start(map, f: Dictionary, p: Vector2) -> bool:
	if not f.box.grow(26.0).has_point(p):
		return false
	for g in map.here(p):
		if g.t == "isle" and p.distance_to(g.p) < g.r - 24.0:
			return false
	return true


static func in_drift(map, p: Vector2) -> bool:
	for f in map.here(p):
		if f.t == "drift" and p.distance_to(f.p) < f.r:
			return true
	return false


static func update(map, arena) -> void:
	for f in map.features:
		if f.t == "slab" and f.has("step") and map.time - f.step >= CRACK:
			if not f.has("gone"):
				f.gone = true
				Game.sfx("die", f.box.get_center())
			if map.time - f.step >= CRACK + SUNK:
				f.erase("step")
				f.erase("gone")
	for a in arena.actors:
		if not a.alive:
			continue
		a.wade = 1.0
		var ash := false
		if not a.flies():
			for f in map.here(a.pos):
				if f.t == "slab" and not f.has("step") and f.box.has_point(a.pos):
					f.step = map.time
					Game.sfx("hit", f.box.get_center())
				elif f.t == "drift" and a.pos.distance_to(f.p) < f.r:
					ash = true
		# Ticks are at home in it, and a dash goes over it.
		if ash and a.kind != "imp" and a.rush_t <= 0.0:
			a.wade = WADE
		var under: bool = ash and a.kind == "imp" and a.team == 1 and not a.awake and not a.going_home
		if a.buried and not under:
			# Out it bursts. You get a moment before it bites.
			a.attack_t = maxf(a.attack_t, 0.5)
			arena._ring(a.pos, 46.0, Color(0.75, 0.7, 0.7))
			Game.sfx("hit", a.pos)
		a.buried = under


# ---------------------------------------------------------------- drawing

static func draw(c: CanvasItem, map, view: Rect2) -> void:
	var blobs = load("res://world.gd")
	for f in map.features:
		if f.t == "flood":
			var dry := dry_now(map, f, false)
			var all: Rect2 = f.box
			for side in [Rect2(all.position, Vector2(all.size.x, dry.position.y - all.position.y)), Rect2(all.position.x, dry.end.y, all.size.x, all.end.y - dry.end.y),
					Rect2(all.position.x, dry.position.y, dry.position.x - all.position.x, dry.size.y), Rect2(dry.end.x, dry.position.y, all.end.x - dry.end.x, dry.size.y)]:
				if side.size.x > 1.0 and side.size.y > 1.0:
					c.draw_rect(side, Color(0.78, 0.22, 0.05))
					for i in int(side.get_area() / 9000.0):
						var at: Vector2 = side.position + Vector2(fposmod(i * 197.0 + map.time * 14.0, side.size.x), fposmod(i * 83.0, side.size.y))
						blobs._blob(c, at, (14.0 + 8.0 * (i % 3)) * (0.75 + 0.25 * sin(map.time * 1.7 + i)), Color(1.0, 0.52, 0.1, 0.65))
			if dry != all:
				c.draw_rect(dry.grow(6.0), Color(0.16, 0.09, 0.08), false, 12.0)
				c.draw_rect(dry.grow(13.0), Color(1.0, 0.72, 0.2), false, 4.0)
	for layer in ["lake", "isle", "slab", "drift"]:
		for f in map.features:
			if f.t == layer and map._seen(f, view):
				match layer:
					"lake": _draw_lake(c, blobs, map, f)
					"isle": _draw_isle(c, blobs, f)
					"slab": _draw_slab(c, map, f)
					"drift": _draw_drift(c, blobs, map, f)


## A river of lava running left to right, with a ragged bank.
static func _draw_lake(c: CanvasItem, blobs, map, f: Dictionary) -> void:
	var box: Rect2 = f.box
	for layer in [[16.0, Color(0.16, 0.09, 0.08)], [4.0, Color(1.0, 0.72, 0.2)], [0.0, Color(0.78, 0.22, 0.05)]]:
		c.draw_rect(box.grow(layer[0] - 4.0), layer[1])
		var count := int(box.size.x / 70.0)
		for i in count + 1:
			for y in [box.position.y + 14.0, box.end.y - 14.0]:
				blobs._blob(c, Vector2(box.position.x + box.size.x * i / count, y), 15.0 + 5.0 * sin(i * 2.7 + y) + layer[0], layer[1])
	for i in 34:
		var lane := box.position.y + 34.0 + fposmod(i * 97.0, box.size.y - 68.0)
		var along := fposmod(i * 211.0 + map.time * (26.0 + 9.0 * (i % 4)), box.size.x - 80.0)
		var edge: float = minf(1.0, minf(along, box.size.x - 80.0 - along) / 60.0)
		blobs._blob(c, Vector2(box.position.x + 40.0 + along, lane), (16.0 + 8.0 * (i % 3)) * edge, Color(1.0, 0.52, 0.1, 0.7))


static func _draw_isle(c: CanvasItem, blobs, f: Dictionary) -> void:
	blobs._blob(c, f.p + Vector2(0, 6), f.r + 12.0, Color(1.0, 0.72, 0.2))
	blobs._blob(c, f.p + Vector2(0, 4), f.r + 9.0, Color(0.16, 0.09, 0.08))
	blobs._blob(c, f.p, f.r + 2.0, Color(0.36, 0.28, 0.28))
	blobs._blob(c, f.p - Vector2(0, 5), f.r - 10.0, Color(0.4, 0.32, 0.32))


static func _draw_slab(c: CanvasItem, map, f: Dictionary) -> void:
	var box: Rect2 = f.box.grow(-2.0)
	var stone := Color(0.46, 0.41, 0.42)
	var age: float = map.time - f.step if f.has("step") else -1.0
	if age >= CRACK:
		# Gone under: only a dark shape, which brightens as it comes back up.
		var back: float = clampf((age - CRACK - SUNK + 1.0), 0.0, 1.0)
		c.draw_rect(box.grow(-6.0 + 4.0 * back), Color(stone.darkened(0.5), 0.15 + 0.6 * back))
		return
	if age >= 0.0:
		box.position += Vector2(sin(map.time * 60.0), cos(map.time * 51.0)) * (1.0 + 2.5 * age / CRACK)
	c.draw_rect(Rect2(box.position + Vector2(0, 5), box.size), Color(0.16, 0.1, 0.1))
	c.draw_rect(box, stone if age < 0.0 else stone.lerp(Color(0.85, 0.4, 0.2), age / CRACK))
	c.draw_rect(box, stone.darkened(0.6), false, 3.0)
	var mid := box.get_center()
	var hot := Color(0.2, 0.14, 0.14) if age < 0.0 else Color(1.0, 0.75, 0.25)
	c.draw_polyline(PackedVector2Array([Vector2(box.position.x + 8.0, mid.y - 14.0), mid + Vector2(-8, 4), mid + Vector2(10, -6), Vector2(box.end.x - 8.0, mid.y + 12.0)]), hot, 2.5 if age < 0.0 else 4.0)


## A heap of soft grey ash, its surface always trickling a little.
static func _draw_drift(c: CanvasItem, blobs, map, f: Dictionary) -> void:
	var ash := Color(0.5, 0.47, 0.48)
	for i in 9:
		var way := Vector2.from_angle(TAU * i / 9.0 + f.p.x)
		blobs._blob(c, f.p + way * f.r * 0.62, f.r * (0.4 + 0.06 * sin(i * 2.3 + f.p.y)), ash.darkened(0.28))
	blobs._blob(c, f.p, f.r * 0.92, ash.darkened(0.12))
	blobs._blob(c, f.p + Vector2(-0.1, -0.13) * f.r, f.r * 0.66, ash)
	blobs._blob(c, f.p + Vector2(-0.18, -0.24) * f.r, f.r * 0.34, ash.lightened(0.1))
	for i in 6:
		var slide := fposmod(map.time * 0.12 + i * 0.17, 1.0)
		blobs._blob(c, f.p + Vector2.from_angle(i * 2.4) * f.r * (0.3 + 0.6 * slide), 4.0 * sin(slide * PI), ash.lightened(0.25))


## All that shows of a buried Tick: now and then its feelers twitch.
static func draw_buried(c: CanvasItem, a) -> void:
	var beat := fposmod(a.anim * 0.35 + a.home.x * 0.013 + a.home.y * 0.007, 1.0)
	var out: float = clampf(sin(beat * TAU) * 3.0 - 1.0, 0.0, 1.0)
	c.draw_circle(a.pos, 7.0, Color(0.4, 0.37, 0.38))
	if out <= 0.0:
		return
	for s in [-1.0, 1.0]:
		var tip: Vector2 = a.pos + Vector2(s * (5.0 + sin(a.anim * 30.0)), -12.0 * out)
		c.draw_line(a.pos + Vector2(s * 2.0, 0), tip, Color(0.3, 0.06, 0.06), 2.5)
		c.draw_circle(tip, 2.0, Color(0.8, 0.2, 0.2))
