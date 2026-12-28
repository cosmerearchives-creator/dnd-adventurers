extends RefCounted
## What the adventure's bosses share: moods, changes of stage, lunges, and a pen to draw them with.
## A boss's own script has begin, think, struck, finish, dodge, draw_warning and draw (see bosses.gd).

const ROOM := Vector2(900, 600)
const OPEN := 1.5  # how much harder blows land while a boss is open


static func go(a, state: String, t: float) -> void:
	a.mind.state = state
	a.mind.t = t


static func fresh(first: String, t: float) -> Dictionary:
	return {"state": first, "t": t, "stage": 1, "plan": [], "dir": Vector2.DOWN, "mark": Vector2.ZERO, "near": false}


## Has its health fallen past a mark? Shakes you off and returns the new stage, or 0.
static func new_stage(a, arena, t, second: float = 0.65, third: float = 0.3) -> int:
	var share: float = a.hp / a.max_hp
	var now := 3 if share <= third else (2 if share <= second else 1)
	if now <= int(a.mind.stage):
		return 0
	a.mind.stage = now
	a.mind.plan = []
	arena._ring(a.pos, 190.0, Color(1.0, 0.8, 0.5))
	arena.shake = 11.0
	Game.sfx("boom", a.pos)
	if t != null and a.pos.distance_to(t.pos) < 190.0:
		arena.shove(t, (t.pos - a.pos).normalized() * 620.0)
	return now


static func tell(arena, words: String, seconds: float = 3.0) -> void:
	arena.banner = words
	arena.banner_t = seconds


## Quiet once it has fallen: nothing it left in the air or on the ground still hurts.
static func quiet(a, arena) -> void:
	arena.shots = arena.shots.filter(func(p): return p.from != a)
	arena.zones = arena.zones.filter(func(z): return z.get("from") != a)


static func fan(a, arena, dir: Vector2, count: int, spread: float, speed: float, dmg: float, color: Color) -> void:
	for i in count:
		arena.spit(a, dir.rotated(spread * (i - (count - 1) / 2.0) / count), speed, dmg, 280.0)
		arena.shots[-1].color = color


## Which way to step out of a charge along `dir`, or zero.
static func sidestep(me, boss, dir: Vector2, wide: float) -> Vector2:
	var to: Vector2 = me.pos - boss.pos
	var side: Vector2 = dir.orthogonal()
	var off: float = to.dot(side)
	if to.dot(dir) < -40.0 or absf(off) > wide:
		return Vector2.ZERO
	return side * (1.0 if off >= 0.0 else -1.0) * 3.0


## The marked path of a charge.
static func draw_path(c: CanvasItem, from: Vector2, dir: Vector2, long: float, half: float) -> void:
	var side: Vector2 = dir.orthogonal() * half
	var tip: Vector2 = from + dir * long
	c.draw_colored_polygon(PackedVector2Array([from - side, tip - side, tip + side, from + side]), Color(1.0, 0.25, 0.3, 0.2))
	for s in [-1.0, 1.0]:
		c.draw_line(from + side * s, tip + side * s, Color(1.0, 0.4, 0.4, 0.9), 3.0, true)
	for i in int(long / 110.0):
		var at: Vector2 = from + dir * (110.0 + i * 100.0)
		c.draw_polyline(PackedVector2Array([at - side * 0.5 - dir * 24.0, at, at + side * 0.5 - dir * 24.0]), Color(1.0, 0.55, 0.5, 0.8), 5.0, true)


static func stars(c: CanvasItem, a) -> void:
	var blobs = load("res://world.gd")
	for i in 4:
		var at: Vector2 = a.pos + Vector2(0, -8) + Vector2.from_angle(a.anim * 4.0 + TAU * i / 4.0) * Vector2(a.radius + 16.0, a.radius * 0.8)
		blobs._blob(c, at, 6.5, Color(0.4, 0.25, 0.05))
		blobs._blob(c, at, 4.5, Color(1.0, 0.92, 0.4))


## Draws a bug out of ovals and limbs, facing up the page at a radius of 36.
class Pen:
	var c: CanvasItem
	var xf: Transform2D
	var ink: Color
	var flash: bool
	var blobs = load("res://world.gd")

	func _init(on: CanvasItem, a, line: Color) -> void:
		c = on
		ink = line
		flash = a.hurt_t > 0.0
		xf = Transform2D(a.look.angle() + PI / 2.0, Vector2.ONE * a.radius / 36.0, 0.0, a.pos - Vector2(0, a.mind.get("air", 0.0)))

	func tone(col: Color) -> Color:
		return col.lerp(Color(1, 1, 1, col.a), 0.55) if flash else col

	func part(at: Vector2, size: Vector2, angle: float, col: Color, rim: float = 3.0) -> void:
		if rim > 0.0:
			c.draw_set_transform_matrix(xf * Transform2D(angle, size + Vector2(rim, rim), 0.0, at))
			blobs._blob(c, Vector2.ZERO, 1.0, ink)
		c.draw_set_transform_matrix(xf * Transform2D(angle, size, 0.0, at))
		blobs._blob(c, Vector2.ZERO, 1.0, tone(col))

	func pair(at: Vector2, size: Vector2, angle: float, col: Color, rim: float = 3.0) -> void:
		part(at, size, angle, col, rim)
		part(at * Vector2(-1, 1), size, -angle, col, rim)

	func limbs(points: Array, width: float, col: Color) -> void:
		c.draw_set_transform_matrix(xf)
		for s in [-1.0, 1.0]:
			var line := PackedVector2Array()
			for p in points:
				line.append(p * Vector2(s, 1.0))
			c.draw_polyline(line, ink, width + 4.0)
			c.draw_polyline(line, tone(col), width)

	func done() -> void:
		c.draw_set_transform_matrix(Transform2D.IDENTITY)


## Whether the 3D sprites can be drawn (not in a headless run, or if the sheet failed).
static func has_art() -> bool:
	return load("res://bugs.gd").atlas != null


## One piece of a boss; `side` -1 draws its mirror image, the other of a pair.
static func art(c: CanvasItem, key: String, xf: Transform2D, light: Color, side: float = 1.0) -> void:
	load("res://bugs.gd")._stamp(c, key, xf * Transform2D(Vector2(side, 0), Vector2(0, 1), Vector2.ZERO), light)


## A turn about a point, for jaws, wings and claws.
static func swing(about: Vector2, angle: float) -> Transform2D:
	return Transform2D(angle, about) * Transform2D(0.0, -about)


static func lit(flash: bool) -> Color:
	return Color(1.8, 1.8, 1.8) if flash else Color.WHITE

