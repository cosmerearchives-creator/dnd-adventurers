extends RefCounted

const Giants = preload("res://giants.gd")
const Bugs = preload("res://bugs.gd")
const Data = preload("res://data.gd")
const INK := Color("201920")
const GOLD := Color("ffca62")
const TEAL := Color("45c9b9")
const HERD_WARN := 1.25
const JAW := 55.0


static func damage_log(map, f, amount: int) -> void:
	f.wood = maxi(0, f.wood - amount)
	f.wait = 0.25
	if f.wood == 0:
		map.grid = null


static func wall_contact(map, f, a, n: Vector2) -> bool:
	var speed: float = -a.knock.dot(n)
	if f.has("wood") and (a.rush_t > 0.0 or speed > 160.0):
		damage_log(map, f, 3)
		return true
	if f.has("rail") and speed > 35.0:
		a.knock = (a.knock.bounce(n) * 1.45).limit_length(880.0)
		f.wait = 0.25
	return false


## Return the obstacle that consumes this shot. A banked shot keeps flying.
static func shot(map, p, wall):
	if wall != null:
		if wall.has("wood"):
			damage_log(map, wall, 1)
		if wall.has("rail"):
			var foot := Geometry2D.get_closest_point_to_segment(p.pos, wall.a, wall.b)
			var normal: Vector2 = (p.pos - foot).normalized()
			if normal.is_zero_approx():
				normal = (wall.b - wall.a).orthogonal().normalized()
			if p.vel.dot(normal) > 0.0:
				normal = -normal
			p.pos = foot + normal * (map.WALL_HALF + p.r + 1.0)
			p.vel = p.vel.bounce(normal)
			p.steer = false
			wall.wait = 0.25
			return null
		return wall
	for f in map.features:
		if f.t == "ball" and f.p.distance_to(p.pos) < f.r + p.r:
			f.v = p.vel.normalized() * 450.0
			f.wait = 0.18
			return f
		if f.t == "press" and jaw_distance(map, f, p.pos) < JAW + p.r:
			return f
	return null


static func runner(f, t: float, i: int) -> Vector2:
	return f.p + Vector2(f.dir * (-615.0 + (t - HERD_WARN) * 490.0 - i * 47.0), [0, -46, 46, 0, -45, 45][i])


static func gap(map, f, ahead := 0.0) -> float:
	var t := fposmod(map.time + f.phase + ahead, f.period)
	return 201.0 - 146.0 * (smoothstep(1.6, 2.4, t) - smoothstep(2.9, 4.65, t))


static func jaw_distance(map, f, p: Vector2, ahead := 0.0) -> float:
	return Vector2(p.x - f.p.x, absf(p.y) - gap(map, f, ahead)).length()


static func danger(map, p: Vector2) -> bool:
	for f in map.features:
		match f.t:
			"ball":
				if p.distance_to(f.p + f.v * 0.14) < f.r + 22.0:
					return true
			"press":
				if minf(jaw_distance(map, f, p), jaw_distance(map, f, p, 0.25)) < JAW + 15.0:
					return true
			"herd":
				var front := runner(f, map._cycle(f), 0)
				if absf(p.y - front.y) < 82.0 and absf((front.x - p.x) * f.dir - 70.0) < 245.0:
					return true
	return false


static func roll(map, f, delta: float) -> void:
	# Bounce off the nearest edge of the shrinking octagon, including its corners.
	var scale: float = map.radius / 345.0
	var shape: PackedVector2Array = map.shapes[0]
	f.p += f.v * delta
	for i in shape.size():
		var a := shape[i - 1] * scale
		var b := shape[i] * scale
		var n := (b - a).orthogonal().normalized()
		if n.dot(a) > 0.0:
			n = -n
		var depth: float = f.r - (f.p - a).dot(n)
		if depth > 0.0:
			f.p += n * depth
			if f.v.dot(n) < 0.0:
				f.v = f.v.bounce(n)
	f.v = f.v.normalized() * move_toward(f.v.length(), 210.0, 55.0 * delta)


# In sudden death even the end bridges must fit on the shrinking shell.
static func seam_scale(radius: float) -> float:
	return minf(1.0, radius / 305.0)


static func update(map, arena, delta: float) -> void:
	if map.id == "titan":
		var half := Vector2(273, 44) * seam_scale(map.radius)
		map.features[0].box = Rect2(-half, half * 2.0)
	for f in map.features:
		var t: float = map._cycle(f) if f.has("period") else 0.0
		if f.t == "ball":
			roll(map, f, delta)
		elif f.t == "herd" or f.t == "press":
			if t < delta or not f.has("hits"):
				f.hits = []
		elif map.id != "titan":
			continue
		for a in arena.actors:
			if not a.alive or a.flies() or a.under or not a.hop.is_empty():
				continue
			match f.t:
				"herd":
					if t < HERD_WARN or t > 4.4 or f.hits.has(a):
						continue
					for i in 6:
						if a.pos.distance_to(runner(f, t, i)) < a.radius + 21.0:
							f.hits.append(a)
							arena.shove(a, Vector2(f.dir * 440.0, signf(a.pos.y - f.p.y) * 235.0))
							arena.terrain(a, 12.0, GOLD)
							break
				"ball":
					var dist: float = a.pos.distance_to(f.p)
					if dist >= f.r + a.radius:
						continue
					var n: Vector2 = (a.pos - f.p).normalized() if dist > 0.01 else f.v.normalized()
					if a.rush_t > 0.0:
						f.v = a.rush_dir * 510.0
						f.wait = 0.2
					elif f.wait <= 0.0 and f.v.dot(n) > 0.0:
						arena.shove(a, f.v + n * 205.0)
						arena.terrain(a, 13.0, GOLD)
						f.wait = 0.2
				"press":
					var h := gap(map, f)
					var side := 1.0 if a.pos.y >= 0.0 else -1.0
					var center: Vector2 = f.p + Vector2(0, side * h)
					var reach: float = JAW + a.radius * 0.8
					if a.pos.distance_to(center) >= reach:
						continue
					if h < reach and absf(a.pos.y) < h:
						var out := Vector2.RIGHT if a.pos.x >= f.p.x else Vector2.LEFT
						a.pos = f.p + out * (sqrt(reach * reach - h * h) + 1.0)
						if not f.hits.has(a) and t < 2.9:
							f.hits.append(a)
							arena.terrain(a, 22.0, GOLD)
							arena.shove(a, out * 330.0)
					else:
						a.pos = center + (a.pos - center).normalized() * reach
				"shift":
					# Lean with each stride, then buck once before the seam opens.
					a.pos.y += sin(map.time * 2.6) * 52.0 * delta
					if t >= 9.0 and t - delta < 9.0:
						arena.shove(a, Vector2(0, 240.0 if a.pos.y >= 0 else -240.0))


static func draw_wall(c, f) -> void:
	var axis: Vector2 = (f.b - f.a).normalized()
	var n := axis.orthogonal()
	if f.get("wood", 1) == 0:
		for i in 9:
			var chip: Vector2 = f.a.lerp(f.b, i / 9.0) + n * sin(i * 4.3) * (13 + 60 * f.wait)
			c.draw_line(chip, chip + axis.rotated(i) * 9, Color("a47248"), 4.0)
		return
	c.draw_line(f.a, f.b, INK, 33.0, true)
	if f.has("wood"):
		c.draw_line(f.a, f.b, Color("ad592b"), 26.0)
		for i in 4:
			var start: Vector2 = f.a + n * (i * 6 - 9)
			c.draw_line(start, start + axis * f.a.distance_to(f.b), Color("e5a354"), 2.0)
		for i in 3 - int(f.wood):
			var at: Vector2 = f.a.lerp(f.b, 0.34 + i * 0.3)
			c.draw_polyline(PackedVector2Array([at - n * 14, at + axis * 9, at + n * 14]), INK, 5.0)
	else:
		c.draw_line(f.a, f.b, Color("245667"), 26.0)
		for side in [-1, 1]:
			c.draw_line(f.a + n * 9 * side, f.b + n * 9 * side, TEAL if f.wait <= 0 else Color.WHITE, 5.0, true)
	for end in [f.a, f.b]:
		c.draw_circle(end, 16, INK)
		c.draw_circle(end, 12, GOLD)
		c.draw_circle(end, 7, Color("8d492e") if f.has("wood") else INK)


## Where a herd's beetles are now: [position, walk], waiting at the edge or charging across.
static func herd(map, f) -> Array:
	var out: Array = []
	var t: float = map._cycle(f)
	if t < HERD_WARN:
		for i in 3:
			out.append([f.p + Vector2(-535 * f.dir, (i - 1) * 48), sin(t * 32)])
	elif t < 4.4:
		for i in 6:
			var p := runner(f, t, i)
			if absf(p.x) < 600:
				out.append([p, sin(t * 30 + i)])
	return out


static func draw(c, map) -> void:
	for f in map.features:
		match f.t:
			"herd":
				var t: float = map._cycle(f)
				if t < HERD_WARN:
					for i in 46:
						var pos: Vector2 = f.p + Vector2(f.dir * (fposmod(i * 83.0 + t * 190.0, 1030.0) - 515.0), sin(i * 7.7) * 57)
						c.draw_circle(pos, 3.0 + (i % 6), Color(1.0, 0.76, 0.39, 0.2 + t * 0.27))
					if not c.get_viewport().disable_3d:  # the 3D view brings its own beetles
						for b in herd(map, f):
							Bugs.draw(c, Bugs.build(Data.kit("beetle"), "beetle"), b[0], 0.0 if f.dir > 0 else PI, 0.67, GOLD, b[1])
				elif t < 4.4:
					for i in 6:
						var p := runner(f, t, i)
						if absf(p.x) < 600:
							c.draw_circle(p - Vector2(f.dir * 24, 0), 19, Color(1, 0.8, 0.5, 0.24))
							if not c.get_viewport().disable_3d:
								Bugs.draw(c, Bugs.build(Data.kit("beetle"), "beetle"), p, 0.0 if f.dir > 0 else PI, 0.69, GOLD, sin(t * 30 + i))
			"ball":
				var dir: Vector2 = f.v.normalized()
				for i in 4:
					c.draw_circle(f.p - dir * (30 + i * 13), 19 - i * 4, Color(0.95, 0.74, 0.45, 0.23))
				if not c.get_viewport().disable_3d:  # the 3D view rolls its model here
					c.draw_circle(f.p, f.r + 3, INK)
					c.draw_circle(f.p, f.r, Color("78767c"))
					c.draw_circle(f.p + Vector2(-5,-6), f.r * 0.76, Color("aca8a0"))
					for i in 3:
						var a: float = f.v.angle() + map.time * 5 + i * TAU / 3
						c.draw_arc(f.p, 25, a, a + 1.3, 10, GOLD if f.v.length() > 240 else INK, 5.0, true)
			"press":
				var h := gap(map, f)
				var t: float = map._cycle(f)
				c.draw_line(f.p - Vector2(0, 205), f.p + Vector2(0, 205), Color(0,0,0,0.24), 18.0)
				for side in [-1, 1]:
					var p: Vector2 = f.p + Vector2(0, h * side)
					if not c.get_viewport().disable_3d:  # the 3D view brings its own jaws
						c.draw_circle(p, JAW + 3, INK)
						c.draw_circle(p, JAW, Color("918375"))
						c.draw_circle(p, JAW - 10, Color("48404a"))
						c.draw_circle(p, JAW - 17, Color("756568"))
					c.draw_arc(p, JAW - 5, -side * PI / 2 - 0.9, -side * PI / 2 + 0.9, 20, Color("ff6844") if t > 0.8 and t < 2.9 else GOLD, 9, true)


## Each leg is articulated around the moving knee. The playable
## silhouette is the same ellipse as the floor, with two bridges at the ends.
static func titan(c, map) -> void:
	var scale: float = map.radius / 345.0
	var f: Dictionary = map.features[0]
	var t: float = map.time
	var cycle: float = map._cycle(f)
	var lean := sin(t * 2.6)
	var warning: bool = map.shift_warn(f)
	var split: bool = map.shift_live(f)
	var seam := seam_scale(map.radius) / scale
	var opening := 44.0 * seam if split else 0.0
	var shell := Color("216263").lightened(0.1 * (1.0 + lean))
	var models: bool = Giants.has()
	var home := Transform2D.IDENTITY.scaled(Vector2.ONE * scale)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * scale)
	for s in [-1.0, 1.0]:
		for i in 3:
			var stride := sin(t * 4.0 + i * PI) * float(s)
			var joint := Vector2((i - 1) * 238, s * 168)
			var knee := Vector2((i - 1) * 390 + stride * 27, s * (282 + 18 * stride))
			var foot := knee + Vector2(90 + 42 * stride, 61 * s)
			if models:
				Giants.limb(c, home, "titan/leg", joint, foot + Vector2(-14, s * 13), knee, 300.0)
				continue
			c.draw_polyline(PackedVector2Array([joint, knee, foot]), INK, 36.0, true)
			c.draw_line(joint, knee, Color("236163"), 24, true)
			c.draw_line(knee, foot, Color("408680"), 13, true)
			c.draw_circle(foot, 12, INK)
			c.draw_line(foot, foot + Vector2(-14, s * 13), Color("8bc2a4"), 6, true)
			c.draw_circle(knee, 19, INK)
			c.draw_circle(knee, 12, GOLD)
		var horn := Vector2(-505, 46 * s)
		if models:
			Giants.limb(c, home, "titan/horn", horn + Vector2(-40, 0), Vector2(-690, 20 * s), horn + Vector2(-100, 52 * s))
			continue
		c.draw_polyline(PackedVector2Array([horn, horn + Vector2(-63, 22 * s), Vector2(-610, 17 * s)]), INK, 29, true)
		c.draw_polyline(PackedVector2Array([horn, horn + Vector2(-63, 22 * s), Vector2(-610, 17 * s)]), Color("488b80"), 12, true)
	if models:
		Giants.part(c, home, "titan/head", Vector2(-515, 0), Vector2(200, 0), -PI / 2.0)
		c.draw_set_transform_matrix(home)
	else:
		c.draw_circle(Vector2(-450,0), 101, INK)
		c.draw_circle(Vector2(-450,0), 92, Color("19454e"))
		for s in [-1, 1]:
			var eye := Vector2(-502, 51 * s)
			c.draw_circle(eye, 19, INK)
			c.draw_circle(eye, 13, GOLD)
			c.draw_circle(eye + Vector2(-4,-4), 5, Color.WHITE)
	c.draw_colored_polygon(map.shapes[0], INK)
	for side in [-1.0, 1.0]:
		var plate := PackedVector2Array()
		for j in 49:
			var angle := PI * j / 48.0
			plate.append(Vector2(475 * cos(angle), side * 267 * sin(angle)))
		if split:
			plate.append(Vector2(-273 * seam, 0))
			plate.append(Vector2(-273 * seam, side * opening))
			plate.append(Vector2(273 * seam, side * opening))
			plate.append(Vector2(273 * seam, 0))
		else:
			plate.append(Vector2(0, side * 4.0))
		c.draw_colored_polygon(plate, shell.lightened(0.08 * (1.0 + side * lean)))
		if models:
			# The right wing case, turned so its straight edge runs along the seam.
			var tone := Color(0.58, 0.66, 0.68).lightened(0.08 * (1.0 + side * lean))
			Giants.part(c, home, "titan/plate", Vector2(0, side * 133), Vector2(266, 945 * side), side * PI / 2.0, tone)
			c.draw_set_transform_matrix(home)
			if split:
				c.draw_rect(Rect2(-273 * seam, minf(0.0, side * opening), 546 * seam, opening), INK)
		for row in (0 if models else 3):
			var line := PackedVector2Array()
			for j in 33:
				var angle := PI * j / 32.0
				line.append(Vector2(455 * cos(angle), side * ((248 - row * 65) * sin(angle) + opening * 0.5)))
			c.draw_polyline(line, Color(0.48,0.88,0.71,0.24), 4.0, true)
		for j in (0 if models else 7):
			var mark := Vector2((j - 3) * 112, side * (200 - pow(j - 3, 2) * 8 + 9 * lean))
			c.draw_circle(mark, 14, Color("184047"))
			c.draw_circle(mark, 8, Color("78c5a7"))
		var edge: float = side * (opening + 3)
		c.draw_line(Vector2(-273 * seam, edge), Vector2(273 * seam, edge), GOLD if warning or split else INK, 6.0)
		if warning:
			c.draw_line(Vector2(-273 * seam, side * 44 * seam), Vector2(273 * seam, side * 44 * seam), Color(1,0.64,0.15,0.6 + 0.38 * sin(t * 23)), 5.0)
		if cycle > 8.0 and cycle < 9.0:
			c.draw_arc(Vector2.ZERO, 208, side * PI / 2 - 0.6, side * PI / 2 + 0.6, 24, GOLD, 6.0, true)
	if split:
		for s in [-1, 1]:
			var x: float = s * 273 * seam
			c.draw_line(Vector2(x, -opening), Vector2(x, opening), GOLD, 5, true)
			for j in 3:
				var stripe: float = x + s * (24 + j * 25)
				c.draw_line(Vector2(stripe, -opening), Vector2(stripe, opening), Color(0.65,0.95,0.78,0.32), 5, true)
	c.draw_set_transform(Vector2.ZERO)
