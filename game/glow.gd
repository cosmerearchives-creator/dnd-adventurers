extends RefCounted

const Ground = preload("res://ground.gd")
const MINT := Color("70ffd0")
const ROSE := Color("ff759f")
const SUN := Color("fff39b")
const BLUE := Color("71cfff")
const INK := Color("09192f")
const CAPS := [Vector2(-225,-135), Vector2(225,135), Vector2.ZERO, Vector2(-225,135), Vector2(225,-135)]
const FLOWERS := [Vector2(-215,0), Vector2(0,-152), Vector2(215,0), Vector2(0,152)]
const NAMES := ["Crown", "Web", "Spiral", "Eclipse"]
const PERIOD := 7.0
const FLASH := 5.5
const TRAIL_LIFE := 1.65
var fuel := [30.0,30.0,30.0,30.0,30.0]
var disabled := [0.0,0.0,0.0,0.0,0.0,0.0,0.0]
var offsets := PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
var traces: Array = []
var viewer := 0
var last := {}
var cooldown := {}


func snapshot() -> Dictionary:
	return {"fuel": fuel, "disabled": disabled, "offsets": offsets, "traces": traces}


func restore(s: Dictionary) -> void:
	fuel = s.fuel
	disabled = s.disabled
	offsets = s.offsets
	traces = s.traces


static func swarm(t: float) -> Vector2:
	return Vector2(335.0 * sin(t * 0.52), 137.0 * sin(t * 1.04))


static func flower_time(t: float, i: int) -> float:
	return fposmod(t + i * 2.0, 8.0)


static func mode(t: float) -> int:
	return floori(t / PERIOD) % 4


static func node_pos(t: float, i: int) -> Vector2:
	var u := fposmod(t, PERIOD)
	var angle := TAU * i / 7.0 - PI / 2
	match mode(t):
		0: return Vector2.from_angle(angle + 0.09 * sin(t)) * Vector2(213, 157)
		1: return Vector2.from_angle(angle + 0.12 * u) * Vector2(300, 193)
		2: return Vector2.from_angle(i * 0.89 + u * 0.94) * (34.0 + i * 33.0)
		_: return Vector2.from_angle(angle + u * 0.55) * lerpf(224.0, 28.0, smoothstep(0.0, FLASH, u))


static func neighbor(pattern: int, i: int) -> int:
	if pattern == 2 and i == 6:
		return -1
	return (i + (3 if pattern == 1 else 1)) % 7


func linked(t: float, i: int, j: int) -> bool:
	return j >= 0 and disabled[i] <= t and disabled[j] <= t


func strike(map, origin: Vector2, reach: float, dir: Vector2, half: float) -> void:
	var t: float = map.time
	for i in 7:
		var v := node_pos(t, i) - origin
		if disabled[i] > t or v.length() > reach + 17.0:
			continue
		if dir == Vector2.ZERO or absf(dir.angle_to(v)) <= half + asin(minf(1.0, 17.0 / maxf(1.0,v.length()))):
			disabled[i] = t + 2.35
			offsets[i] = (dir if dir != Vector2.ZERO else v.normalized()) * 88.0


func beam_at(t: float, pos: Vector2, margin: float) -> bool:
	var pattern := mode(t)
	if pattern != 1 and pattern != 2:
		return false
	for i in 7:
		var j := neighbor(pattern, i)
		if linked(t, i, j) and Geometry2D.get_closest_point_to_segment(pos, node_pos(t, i), node_pos(t, j)).distance_to(pos) < margin:
			return true
	return false


func danger(map, p: Vector2) -> bool:
	var t: float = map.time
	if map.id == "moonflower":
		for i in FLOWERS.size():
			var u := flower_time(t, i)
			if u >= 3.7 and u < 6.7 and p.distance_to(FLOWERS[i]) < 76:
				return true
	if map.id == "constellation":
		if mode(t) == 3:
			return fposmod(t, PERIOD) < FLASH and p.length() < 165
		return beam_at(t, p, 18)
	return false


func trail_step(arena, a, t: float) -> void:
	var key: int = a.get_instance_id()
	var old: Vector2 = last.get(key, a.pos)
	if not last.has(key) or old.distance_to(a.pos) > 110:
		last[key] = a.pos
	elif old.distance_to(a.pos) >= 24:
		traces.append([old, a.pos, a.team, t])
		last[key] = a.pos
	if cooldown.get(key, 0.0) > t:
		return
	for line in traces:
		if line[2] != a.team and Geometry2D.get_closest_point_to_segment(a.pos, line[0], line[1]).distance_to(a.pos) < a.radius * 0.65 + 6:
			arena.terrain(a, 6.0, ROSE)
			cooldown[key] = t + 0.65
			break


func constellation(map, arena, a, dt: float) -> void:
	var t: float = map.time
	var u := fposmod(t, PERIOD)
	var pattern := mode(t)
	var key: int = a.get_instance_id()
	if pattern == 0:
		var crown := PackedVector2Array()
		for i in 7:
			if disabled[i] > t:
				return
			crown.append(node_pos(t, i))
		if Geometry2D.is_point_in_polygon(a.pos, crown):
			arena.heal(a, dt * 6.0)
	elif pattern == 3:
		if u >= FLASH and u - dt < FLASH and a.pos.length() < 153.0:
			var power := 0.0
			for until in disabled:
				if until <= t:
					power += 1.0 / 7.0
			if power > 0.0:
				map.stun(a, 0.85 * power, arena)
				arena.shove(a, a.pos.normalized() * 325.0 * power)
	elif u > 0.85 and cooldown.get(key, 0.0) <= t and beam_at(t, a.pos, a.radius * 0.65 + 4.0):
		arena.terrain(a, 7.0, ROSE)
		cooldown[key] = t + 0.7


func update(map, arena, dt: float) -> void:
	var t: float = map.time
	var used := [false,false,false,false,false]
	if map.id == "afterglow":
		while not traces.is_empty() and t - traces[0][3] >= TRAIL_LIFE:
			traces.pop_front()
	for a in arena.actors:
		if not a.alive or a.under or a.kind == "dummy":
			continue
		match map.id:
			"lantern":
				for i in CAPS.size():
					if a.pos.distance_to(CAPS[i]) < 79.0 and a.hp < a.max_hp:
						var amount := minf(fuel[i], minf(a.max_hp - a.hp, dt * 9.0))
						arena.heal(a, amount)
						fuel[i] -= amount
						used[i] = true
			"lightsout":
				if a.move.length() > 0.05 or a.knock.length() > 25 or a.rush_t > 0 or a.act_t > 0:
					a.reveal_t = maxf(a.reveal_t, 0.55)
				a.hidden = fposmod(t, 9.0) >= 4.0 and a.reveal_t <= 0
			"chasing":
				if a.pos.distance_to(swarm(t)) < 89.0:
					arena.heal(a, 10.0 * dt)
			"afterglow":
				trail_step(arena, a, t)
			"moonflower":
				for i in FLOWERS.size():
					if a.pos.distance_to(FLOWERS[i]) > 72:
						continue
					var u := flower_time(t, i)
					if u < 5.0:
						arena.heal(a, 8.0 * dt)
					elif u < 6.6 and not a.flies() and a.shield_hp <= 0:
						a.root_t = maxf(a.root_t, 6.6 - u)
			"constellation":
				constellation(map, arena, a, dt)
	if map.id == "lantern":
		for i in fuel.size():
			if not used[i]:
				fuel[i] = minf(30.0, fuel[i] + 3.0 * dt)


static var glow_texture: GradientTexture2D


static func halo(c: CanvasItem, p: Vector2, r: float, color: Color, strength := 1.0) -> void:
	if glow_texture == null:
		var gradient := Gradient.new()
		gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0)])
		glow_texture = GradientTexture2D.new()
		glow_texture.gradient = gradient
		glow_texture.fill = GradientTexture2D.FILL_RADIAL
		glow_texture.fill_from = Vector2(0.5,0.5)
		glow_texture.fill_to = Vector2(1,0.5)
	c.draw_texture_rect(glow_texture, Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2), false, Color(color, 0.65 * strength))


static func fly(c: CanvasItem, p: Vector2, t: float, color: Color, size: float) -> void:
	var d := Vector2.from_angle(0.45 * sin(t))
	halo(c, p, 34 * size, color)
	for side in [-1, 1]:
		var w := d.rotated(side * (0.86 + 0.32 * sin(24 * t)))
		c.draw_line(p, p + w * 16 * size, Color("b4ecec"), 6 * size, true)
	c.draw_circle(p - d * 5 * size, 6 * size, INK)
	c.draw_circle(p + d * 4 * size, 8 * size, color)
	c.draw_circle(p + d * 5 * size, 4 * size, Color.WHITE)


static func pond(c: CanvasItem, t: float, center: Vector2, half: Vector2) -> void:
	c.draw_rect(Rect2(center - half, half * 2.0), Color("08142c"))
	var ripples := PackedVector2Array()
	for i in 104:
		var p := Vector2(fposmod(191.3 * i, 1580.0) - 790, fposmod(i * i * 13.6 + 67 * i, 860.0) - 430)
		var d := Vector2(8 + 6 * sin(i + t), 0)
		ripples.append(p - d)
		ripples.append(p + d)
		if i % 3 == 0:
			c.draw_circle(p, 1.9, Color(SUN, 0.55 + 0.4 * sin(i + 1.7 * t)))
	c.draw_multiline(ripples, Color("193255"), 2.0)
	for i in 13:
		var p := Vector2.from_angle(i * 2.4 + 0.1) * Vector2(597, 350)
		for j in 3:
			var at := p + Vector2.from_angle(i + j * 2.1) * 33.0
			var r := 34.0 - j * 7.0
			c.draw_arc(at, r * 0.5, i + j, i + j + 5.9, 28, Color("164343"), r, true)
			c.draw_arc(at, r, i + j, i + j + 5.9, 28, Color("29625e"), 2, true)
		fly(c, p + Vector2(sin(i+t), cos(i+t)) * 27, t+i, SUN, 0.52)


static func platform(c: CanvasItem, map) -> void:
	var k: float = map.radius / 345.0
	var lily: bool = map.id == "constellation"
	var fill := Color("16504f") if lily else Color("203c53")
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * k)
	for shape in map.shapes:
		var rim: PackedVector2Array = shape.duplicate()
		rim.append(shape[0])
		c.draw_polyline(rim, Color("175566"), 18, true)
		c.draw_polyline(rim, Color("60d7be"), 8, true)
	for shape in map.shapes:
		Ground.fill(c, shape, Ground.FLOORS["glow"], Color(0.6, 1.15, 0.9) if lily else Color.WHITE)
	if lily:
		for j in 16:
			var d := Vector2.from_angle(TAU * (j + 0.5) / 16) * Vector2(492,290)
			c.draw_line(Vector2.ZERO, d, Color("24605b"), 3.0, true)
			for s in [-1, 1]:
				c.draw_line(d * 0.55, d.rotated(0.17 * s) * 0.84, Color("24605b"), 2.0, true)
	var moss := PackedVector2Array()
	for i in 112:
		var p := Vector2(500 * sin(i * 3.4), 297 * cos(i * 7.2))
		if map.on_floor(p * k):
			moss.append(p)
			moss.append(p + Vector2(2 + i % 3, 1))
	c.draw_multiline(moss, Color(MINT, 0.18), 2.8)
	c.draw_set_transform(Vector2.ZERO)


func flowers(c: CanvasItem, t: float) -> void:
	for i in FLOWERS.size():
		var p: Vector2 = FLOWERS[i]
		var u := flower_time(t, i)
		var spread := 1.0 - smoothstep(4.0, 5.0, u) + smoothstep(6.6, 8.0, u)
		var color := MINT.lerp(ROSE, smoothstep(3.7, 4.4, u) * (1.0 - smoothstep(6.6, 8.0, u)))
		halo(c, p, 85.0, color)
		for j in 10:
			var d := Vector2.from_angle(TAU * j / 10 + t * 0.13)
			var w := d.orthogonal() * (10.0 + 8.0 * spread)
			var petal := PackedVector2Array([p, p + d * 36 - w, p + d * (38 + 34 * spread), p + d * 36 + w])
			c.draw_colored_polygon(petal, Color(color, 0.31))
			c.draw_polyline(petal, Color(color, 0.85), 1.6, true)
		c.draw_circle(p, 12, SUN)
		if u >= 3.7 and u < 6.6:
			c.draw_arc(p, 72, 0, TAU, 48, ROSE, 2.5, true)


func stars(c: CanvasItem, t: float) -> void:
	var pattern := mode(t)
	var u := fposmod(t, PERIOD)
	var color := MINT if pattern == 0 else (SUN if pattern == 3 else ROSE)
	if pattern == 3:
		c.draw_rect(Rect2(-1500,-900,3000,1800), Color(INK, 0.72 * smoothstep(0, 1, u) * (1.0 - smoothstep(FLASH, PERIOD, u))))
		if u < FLASH:
			c.draw_arc(Vector2.ZERO, 153, 0, TAU, 64, Color(SUN, 0.45), 2.5)
			c.draw_arc(Vector2.ZERO, 153, -PI/2, -PI/2 + TAU * u / FLASH, 64, SUN, 5.0)
		else:
			halo(c, Vector2.ZERO, 163, SUN, 1.0 - smoothstep(FLASH, FLASH + 0.65, u))
	var font := ThemeDB.fallback_font
	var label: String = NAMES[pattern]
	c.draw_string_outline(font, Vector2(-85, -234), label, HORIZONTAL_ALIGNMENT_CENTER, 170, 19, 5, INK)
	c.draw_string(font, Vector2(-85, -234), label, HORIZONTAL_ALIGNMENT_CENTER, 170, 19, color)
	var intact := true
	var crown := PackedVector2Array()
	for i in 7:
		var j := neighbor(pattern, i)
		var p := node_pos(t, i)
		crown.append(p)
		if linked(t, i, j):
			var q := node_pos(t, j)
			c.draw_line(p, q, Color(color, 0.18), 11.0, true)
			c.draw_line(p, q, Color(color, 0.4 if u < 0.85 else 0.93), 2.7, true)
		else:
			intact = false
	if pattern == 0 and intact:
		c.draw_colored_polygon(crown, Color(MINT, 0.12))
	for i in 7:
		var off := clampf((disabled[i] - t) / 2.35, 0.0, 1.0)
		var p := node_pos(t, i) + offsets[i] * smoothstep(0, 0.65, off)
		fly(c, p, t + i, color if off == 0 else Color("79829a"), 1.2)


func draw(c: CanvasItem, map) -> void:
	var t: float = map.time
	match map.id:
		"lantern":
			for i in CAPS.size():
				var p: Vector2 = CAPS[i]
				var k: float = fuel[i] / 30.0
				var color := Color("576480").lerp(MINT, k)
				halo(c, p, 79.0, MINT, k)
				if k > 0.01:
					c.draw_arc(p, 78, -PI/2, -PI/2 + TAU * k, 48, Color(color, 0.55), 1.8, true)
				if c.get_viewport().disable_3d:
					continue  # the 3D view grows its mushrooms here
				for j in 3:
					var at := p + Vector2((j - 1) * 20, 11 if j != 1 else -7)
					var r := 19.0 if j == 1 else 12.0
					c.draw_line(at, at + Vector2(0, r), Color("accbcc"), 8, true)
					c.draw_arc(at, r/2, PI, TAU, 16, color, r, true)
					c.draw_line(at - Vector2(r,0), at + Vector2(r,0), INK, 3)
					c.draw_circle(at - Vector2(3, r * 0.55), 2.6, Color.WHITE)
		"lightsout":
			var u := fposmod(t, 9.0)
			var dark := smoothstep(3, 4, u) * (1.0 - smoothstep(8.5, 9, u))
			c.draw_rect(Rect2(-1500,-900,3000,1800), Color(INK, dark * 0.74))
			for i in 16:
				var pos: Vector2 = Vector2.from_angle(i * TAU / 16) * Vector2(506, 285) * (map.radius / 345.0)
				halo(c, pos, 44, SUN, 1.0 - dark)
				if not c.get_viewport().disable_3d:
					c.draw_circle(pos, 4, SUN.lerp(BLUE, dark))
		"chasing":
			var p := swarm(t)
			halo(c, p, 89, MINT)
			for i in 24:
				var d := Vector2.from_angle(t * (0.8 + 0.2 * sin(i)) + i * 2.4)
				fly(c, p + d * (53 + 27 * sin(i * 2.8 + t)), t + i, SUN if i % 3 else MINT, 0.43 + 0.13 * sin(i))
		"afterglow":
			var points := PackedVector2Array()
			var edges := PackedColorArray()
			var cores := PackedColorArray()
			for line in traces:
				var color := BLUE if line[2] == viewer else ROSE
				var opacity := clampf(1.0 - (t - line[3]) / TRAIL_LIFE, 0.0, 1.0)
				points.append(line[0])
				points.append(line[1])
				edges.append(Color(color, opacity * 0.28))
				cores.append(Color(color, opacity))
			if not points.is_empty():
				c.draw_multiline_colors(points, edges, 16)
				c.draw_multiline_colors(points, cores, 5)
		"moonflower":
			flowers(c, t)
		"constellation":
			stars(c, t)
