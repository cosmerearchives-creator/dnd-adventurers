extends RefCounted

## One colony per round. Only plain values cross the network. Targets stay on the host.
const Ground = preload("res://ground.gd")
const Critters = preload("res://critters.gd")
const Giants = preload("res://giants.gd")
const AMBER := Color("ffcd62")
const CREAM := Color("fff1be")
const RED := Color("ff765b")
const GREEN := Color("a3eb87")
const PURPLE := Color("d098ff")
const INK := Color("281820")
const EGGS := [Vector2(-204,-143), Vector2(204,143), Vector2(-204,143), Vector2(204,-143), Vector2(0,-169), Vector2(0,169)]
const PODS := [Vector2.ZERO, Vector2(-242,-151), Vector2(242,151)]
const FOOD := [Vector2(-315,-75),Vector2(315,-75)]
const NEST := Vector2(0,-148)
const COMMANDS := ["Gather", "Fortify", "Defend", "Evacuate"]
const GOODS := ["Speed", "Armor", "Health"]
const COLORS := [GREEN, AMBER, RED]
var state := {"broken": [0.0,0.0,0.0,0.0,0.0,0.0], "rep": [0,0], "guards": [],
	"goods": [], "empty": {}, "strain": [0.0,0.0,0.0], "snap": [-10.0,-10.0,-10.0],
	"mark": Vector2.INF, "pack": Vector2.ZERO, "pods": [0.0,0.0,0.0], "stock": [0.0,0.0],
	"bags": [], "escort": [], "raid": [], "stamp": [0.0,0.0]}
var viewer := 0
var targets := {}
var serial := 0
var marked = null
var expiry := 0.0
var transfer := 0.0
var next_bite := 0.0
var thieves := {}
var next_order := 0.0
var next_guard := 0.0
var gifts := [0.0,0.0]
var anger := {}


static func active(a) -> bool:
	return a != null and a.alive and a.kind != "dummy" and a.kind != "errand" and not a.under and a.hop.is_empty()


static func command(t: float) -> int:
	return floori(t / 4.0) % 4


static func cargo(t: float, i: int) -> Vector2:
	var x := fposmod(t * 123.0 + 193.0 * i, 1020.0) - 510.0
	return Vector2(x if i % 2 else -x, (i % 3 - 1) * 156 + 24 * sin(x * 0.009 + i))


static func tunnel(t: float, i: int) -> Vector2:
	var s := 1 if i == 0 else -1
	return Vector2(s * 330, s * (-178 if floori(t / 5.0) % 2 == 0 else 178))


func bridge_cycle(t: float, i: int) -> float:
	return clampf(t - state.snap[i], 0, 5)


func traffic(map, arena, dt: float) -> void:
	for f in map.features:
		if not f.has("bridge"):
			continue
		var i: int = f.bridge
		if bridge_cycle(map.time, i) < 4:
			continue
		var weight := 0.0
		for a in arena.actors:
			if active(a) and not a.flies() and f.box.has_point(a.pos):
				weight += 2.0 if a.rush_t > 0 else 1.0
		state.strain[i] = maxf(0, state.strain[i] + dt * (weight if weight > 0 else -0.32))
		if state.strain[i] >= 2.35:
			state.strain[i] = 0.0
			state.snap[i] = map.time
			arena.say(f.box.get_center(), "Breaking!", RED)


func standing(arena, a, amount: int, why: String) -> void:
	var team: int = a.team
	state.rep[team] = clampi(state.rep[team] + amount, -4, 3)
	anger[a] = maxi(0, anger.get(a, 0) - amount)
	arena.say(a.pos, why, GREEN if amount > 0 else RED)


func hunt(t: float, p: Vector2, target, restraint := false) -> void:
	if state.guards.size() >= 18:
		return
	serial += 1
	targets[serial] = target
	state.guards.append({"id": serial, "p": p, "v": Vector2.RIGHT, "end": t + 5.0, "hold": restraint})


func break_egg(map, arena, a, i: int) -> void:
	if state.broken[i] > map.time:
		return
	state.broken[i] = map.time + 8.0
	if map.id == "queenhall":
		standing(arena, a, -2, "Egg broken")
	else:
		arena.say(a.pos, "Soldiers after you!", RED)
	for j in 3:
		hunt(map.time, EGGS[i] + Vector2.from_angle(j * TAU / 3) * 27, a)


static func reaches(p: Vector2, r: float, origin: Vector2, reach: float, direction: Vector2, half: float) -> bool:
	var v := p - origin
	return v.length() <= r + reach and (direction.is_zero_approx() or absf(direction.angle_to(v)) <= half + asin(minf(1.0,r / maxf(1,v.length()))))


func hit(map, arena, source, origin: Vector2, reach: float, direction: Vector2, half: float, blast := false) -> bool:
	if source == null:
		return false
	var t: float = map.time
	var queen: bool = map.id == "queenhall"
	var touched := false
	if map.id == "harvest" or (queen and command(t) == 0):
		for i in 12:
			if queen and i % 3 == 0:
				continue
			var p := cargo(t, i)
			if state.empty.get(i, 0.0) <= t and reaches(p, 15, origin, reach, direction, half):
				state.empty[i] = t + 4.0
				state.goods.append([p, i % 3, t + 5.0])
				touched = true
	if queen or map.id == "nursery":
		for g in state.guards.duplicate():
			if reaches(g.p, 13, origin, reach, direction, half):
				state.guards.erase(g)
				targets.erase(g.id)
				touched = true
		if not queen or command(t) != 3:
			for i in (4 if queen else 6):
				if state.broken[i] <= t and reaches(EGGS[i], 23, origin, reach, direction, half):
					break_egg(map, arena, source, i)
					touched = true
	if queen:
		for invader in state.raid.duplicate():
			if reaches(invader.p, 18, origin, reach, direction, half):
				state.raid.erase(invader)
				standing(arena, source, 2, "Raider stopped")
				touched = true
		if (not blast or origin.distance_to(NEST) <= 47) and reaches(NEST, 39, origin, reach, direction, half):
			if state.stamp[source.team] <= t:
				state.stamp[source.team] = t + 0.8
				standing(arena, source, -6, "Queen attacked!")
				hunt(t, NEST, source)
			touched = true
	return touched


func gather(arena, a, t: float) -> void:
	for item in state.goods.duplicate():
		if item[2] <= t:
			state.goods.erase(item)
		elif a.pos.distance_to(item[0]) < a.radius + 15:
			state.goods.erase(item)
			match item[1]:
				0: a.haste_t = maxf(a.haste_t, 3.0)
				1:
					a.shield_hp = maxf(a.shield_hp, 18)
					a.shield_t = maxf(a.shield_t, 3.0)
				2: arena.heal(a, 18.0)
			arena.say(a.pos, GOODS[item[1]], COLORS[item[1]])


func scent(arena, t: float, dt: float) -> void:
	if not active(marked) or t >= expiry:
		marked = null
		state.mark = Vector2.INF
	for a in arena.actors:
		if not active(a):
			continue
		if marked == null:
			for i in PODS.size():
				if t >= state.pods[i] and a.pos.distance_to(PODS[i]) < 31:
					marked = a
					state.pods[i] = t + 9.0
					expiry = t + 6.0
					transfer = t + 0.65
					state.pack = PODS[i] + Vector2(0, 100)
					arena.say(a.pos, "Tagged! Touch a bug", RED)
					break
		elif a != marked and t >= transfer and a.pos.distance_to(marked.pos) <= a.radius + marked.radius + 3:
			marked = a
			transfer = t + 0.85
			arena.say(a.pos, "Scent passed!", AMBER)
	if marked != null:
		state.mark = marked.pos
		state.pack = state.pack.move_toward(marked.pos, 208.0 * dt)
		if state.pack.distance_to(marked.pos) < 32 and t >= next_bite:
			next_bite = t + 0.55
			arena.terrain(marked, 5.0, RED)


func queen_step(arena, t: float, dt: float) -> void:
	var phase := command(t)
	var threat := [null,null]
	var best := [-1,-1]
	state.bags.clear()
	state.escort.clear()
	for thief in thieves.keys():
		if not active(thief) or thieves[thief] < t:
			thieves.erase(thief)
	for a in arena.actors:
		if not active(a):
			continue
		var team: int = a.team
		if anger.get(a, 0) > best[team]:
			threat[team] = a
			best[team] = anger.get(a, 0)
		if thieves.has(a):
			if a.pos.distance_to(NEST) <= 83:
				thieves.erase(a)
				standing(arena, a, 3, "Food returned")
			else:
				state.bags.append(a.pos)
		else:
			for i in FOOD.size():
				if state.stock[i] <= t and FOOD[i].distance_to(a.pos) < 30:
					state.stock[i] = t + 9.0
					thieves[a] = t + 8.0
					standing(arena, a, -1, "Return food to queen")
					hunt(t, FOOD[i] + Vector2(0,55), a, true)
		var rep: int = state.rep[team]
		if rep != 0:
			state.escort.append([a.pos, rep])
		if rep > 0 and a.hp < a.max_hp and gifts[team] <= t:
			gifts[team] = t + 3.0
			arena.heal(a, 9)
			arena.say(a.pos, "Queen's gift", GREEN)
	if t >= next_order:
		next_order = (floori(t / 4.0) + 1) * 4.0
		if phase == 0:
			for s in [-1,1]:
				state.raid.append({"p":Vector2(s * 460, -170 * s)})
		if phase == 2 or phase == 0:
			next_guard = t
	for raider in state.raid.duplicate():
		raider.p = raider.p.move_toward(NEST, dt * 91)
		if raider.p.distance_to(NEST) <= 50:
			state.raid.erase(raider)
			for i in 4:
				if state.broken[i] <= t:
					state.broken[i] = t + 8
					break
	if t >= next_guard:
		next_guard = t + (1.1 if phase == 2 else 2.8)
		for team in 2:
			if threat[team] != null and state.rep[team] <= -2:
				for j in (3 if phase == 2 else 1):
					hunt(t, NEST + Vector2(-45 + j * 45, 50), threat[team])


func update(map, arena, dt: float) -> void:
	var t: float = map.time
	match map.id:
		"antbridges":
			traffic(map, arena, dt)
			return
		"scent":
			scent(arena, t, dt)
			return
		"queenhall":
			queen_step(arena, t, dt)
	for a in arena.actors:
		if not active(a):
			continue
		if map.id == "excavation" and a.port_t <= 0 and fposmod(t, 5.0) < 4.0:
			for i in 2:
				if a.pos.distance_to(tunnel(t, i)) < 27 and map.on_floor(tunnel(t, 1-i)):
					a.pos = tunnel(t, 1-i)
					a.last_pos = a.pos
					a.port_t = 1.4
					a.knock = Vector2.ZERO
					break
		if map.id == "harvest" or map.id == "queenhall":
			gather(arena, a, t)
		if (map.id == "nursery" or (map.id == "queenhall" and command(t) != 3)) and (a.knock.length() > 120 or a.rush_t > 0):
			for i in (6 if map.id == "nursery" else 4):
				if a.pos.distance_to(EGGS[i]) < 22 + a.radius:
					break_egg(map, arena, a, i)
	for g in state.guards.duplicate():
		var a = targets.get(g.id)
		if active(a) and t < g.end and (not g.hold or thieves.has(a)):
			g.v = g.p.direction_to(a.pos)
			g.p += g.v * dt * (238 if g.hold else 284)
			if g.p.distance_to(a.pos) > a.radius + 9:
				continue
			if g.hold:
				a.root_t = maxf(a.root_t, 0.65)
			else:
				arena.terrain(a, 6.0, RED)
		targets.erase(g.id)
		state.guards.erase(g)


static func ant(c: CanvasItem, p: Vector2, angle: float, color: Color, size := 1.0, jaws := false) -> void:
	if Critters.has():
		Critters.ant(c, p, angle, color.lightened(0.15), size * 0.24, (p.x + p.y) * 0.25, jaws)
		return
	_drawn_ant(c, p, angle, color, size, jaws)


## The plain shapes: without the sprites, and for the queen until her own models are made.
static func _drawn_ant(c: CanvasItem, p: Vector2, angle: float, color: Color, size: float, jaws: bool) -> void:
	var d := Vector2.from_angle(angle) * size
	var n := d.orthogonal()
	var limbs := PackedVector2Array()
	for s in [-1,1]:
		for j in range(-1,2):
			limbs.append(p + d * j * 3)
			limbs.append(p + n * s * 6 + d * j * 6)
		limbs.append(p + d * 5)
		limbs.append(p + d * 11 + n * s * (6 if jaws else 3))
	c.draw_multiline(limbs, INK, 1.6 * size)
	c.draw_circle(p - d * 5, 4.6 * size, INK)
	c.draw_circle(p, 3.0 * size, INK)
	c.draw_circle(p + d * 5, 3.9 * size, INK)
	c.draw_circle(p - d * 5, 2.9 * size, color.darkened(0.2))
	c.draw_circle(p + d * 5, 2.6 * size, color)
	if jaws:
		for s in [-1,1]:
			c.draw_line(p + d * 6 + n * s * 2, p + d * 11 + n * s * 6, CREAM, size * 1.5, true)


## Whether the 3D view will stand the model `key` here, `wide` map units across.
static func _model_at(c: CanvasItem, key: String, p: Vector2, wide: float) -> bool:
	var bugs = load("res://bugs.gd")
	if not bugs.world3d.has(c) or not bugs.has_model(key):
		return false
	var k := wide / 100.0
	bugs.world3d[c].append([key, Transform2D(Vector2(k, 0), Vector2(0, k), p), Color.WHITE, 0.0])
	return true


static func food(c: CanvasItem, p: Vector2, kind: int) -> void:
	if _model_at(c, ["food/leaf", "food/seed", "food/berry"][clampi(kind, 0, 2)], p, [32.0, 26.0, 22.0][clampi(kind, 0, 2)]):
		return
	if kind == 0:
		c.draw_colored_polygon(PackedVector2Array([p+Vector2(-12,9),p-Vector2(7,7),p+Vector2(13,-10),p+Vector2(8,6)]), GREEN)
		c.draw_line(p+Vector2(-12,9),p+Vector2(9,-7),Color("356837"),2,true)
	elif kind == 1:
		c.draw_line(p - Vector2(4,5), p + Vector2(4,5), AMBER, 11, true)
		c.draw_circle(p - Vector2(4,5),5,CREAM)
	else:
		c.draw_circle(p, 8, RED)
		c.draw_circle(p - Vector2(2,3), 3, CREAM)


static func soil(c: CanvasItem, center: Vector2, half: Vector2) -> void:
	c.draw_rect(Rect2(center - half, half * 2.0), Color("221622"))
	for i in 44:
		var angle := i * 2.4
		var pos := Vector2.from_angle(angle) * Vector2(619, 366)
		c.draw_circle(pos, 14 + i % 19, Color("38212a"))
		var path := PackedVector2Array([pos * 1.28, pos * 1.12 + Vector2(25,-14), pos, pos * 0.84])
		c.draw_polyline(path, Color("714439"), 5 + i % 7, true)
		c.draw_line(pos, pos.rotated(0.07) * 0.9, Color("714439"), 3, true)


static func floor_art(c: CanvasItem, map) -> void:
	var k: float = map.radius / 345.0
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * k)
	for shape in map.shapes:
		var rim: PackedVector2Array = shape.duplicate()
		rim.append(shape[0])
		c.draw_polyline(rim, INK, 54, true)
		c.draw_polyline(rim, Color("8f5841"), 42, true)
		c.draw_polyline(rim, Color("b58050"), 17, true)
		Ground.fill(c, shape, Ground.FLOORS["swarm"], Color(0.92, 0.9, 0.9))
	var grit := PackedVector2Array()
	for i in 170:
		var p := Vector2(529 * sin(i * 1.84), 293 * cos(i * 0.93))
		if map.on_floor(p * k):
			grit.append(p)
			grit.append(p + Vector2(i % 7 + 2, i % 3))
	c.draw_multiline(grit, Color("80543b"), 3)
	c.draw_set_transform(Vector2.ZERO)


static func wall(c: CanvasItem, map, f) -> void:
	var up: bool = map.standing(f)
	var warn: bool = map._cycle(f) < map.WALL_WARN
	var t: float = map.time
	c.draw_line(f.a, f.b, Color("472a2b"), 9, true)
	if up or warn:
		c.draw_line(f.a, f.b, INK if up else AMBER, 31 if up else 5, true)
		for j in 10:
			var p: Vector2 = f.a.lerp(f.b, j / 9.0)
			if map.id == "queenhall":
				ant(c, p, 0 if f.a.x > 0 else PI, RED, 1.28, true)
			elif up:
				c.draw_circle(p, 14, Color("a56945"))
				c.draw_circle(p + Vector2(-3,-4), 8, Color("c18b5a"))
	if map.id == "excavation":
		for j in 5:
			var at: Vector2 = f.a.lerp(f.b, fposmod(t * 0.31 + j * 0.2, 1.0))
			ant(c, at + Vector2(20,0), PI/2, AMBER, 0.84)


static func caption(c: CanvasItem, p: Vector2, text: String, color: Color, size := 16) -> void:
	var at := p + Vector2(-225, 0)
	c.draw_string_outline(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 450, size, 5, INK)
	c.draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 450, size, color)


func orders(c: CanvasItem, t: float) -> void:
	var phase := command(t)
	var hostile: bool = state.rep[0] <= -2 and state.rep[1] <= -2
	var hint: String = ["Stop purple raiders for favor", "Soldiers form walls", "Guards pursue hostile teams", "Leave the cracking ground"][phase]
	var order: String = COMMANDS[phase] + (" • War on both teams" if hostile else "")
	c.draw_rect(Rect2(-164,-351,328,54), Color(INK, 0.88))
	caption(c, Vector2(0,-327), order, RED if hostile else AMBER, 20)
	caption(c, Vector2(0,-306), hint, CREAM, 15)
	for i in 2:
		var rep: int = state.rep[viewer if i == 0 else 1-viewer]
		var mood := "Favored" if rep > 0 else ("Hostile" if rep <= -2 else ("Watched" if rep < 0 else "Neutral"))
		caption(c, Vector2(-235 if i == 0 else 235, 280), ("Your team • " if i == 0 else "Rivals • ") + mood, GREEN if rep > 0 else (RED if rep <= -2 else CREAM))


func draw_queen(c: CanvasItem, t: float) -> void:
	var hostile: bool = state.rep[0] <= -2 and state.rep[1] <= -2
	c.draw_set_transform(NEST, 0)
	c.draw_circle(Vector2.ZERO, 68, Color("523026"))
	c.draw_arc(Vector2.ZERO, 68, 0, TAU, 48, Color("b47443"), 3)
	if Giants.has():
		_queen(c, Transform2D(sin(t * 2) * 0.06, NEST), t, Color(1.25, 0.75, 0.75) if hostile else Color.WHITE)
	else:
		_drawn_queen(c, t, hostile)
	c.draw_set_transform(Vector2.ZERO)
	_food(c, t)

func draw(c: CanvasItem, map) -> void:
	var t: float = map.time
	var queen: bool = map.id == "queenhall"
	if queen:
		draw_queen(c, t)
	if map.id == "harvest" or (queen and command(t) == 0):
		for lane in 3:
			if queen and lane == 0:
				continue
			var trail := PackedVector2Array()
			for j in 41:
				var x := -500.0 + j * 25.0
				trail.append(Vector2(x, (lane - 1) * 156 + 17 * sin(x * 0.009 + lane)))
			c.draw_polyline(trail, Color(0.24,0.13,0.10,0.26), 42, true)
		for i in 12:
			if queen and i % 3 == 0:
				continue
			var p := cargo(t, i)
			var angle := (cargo(t+0.01,i) - p).angle()
			ant(c, p, angle, AMBER, 1.16)
			if state.empty.get(i, 0.0) <= t:
				food(c, p + Vector2(0,-10), i % 3)
			for j in 2:
				ant(c, p - Vector2.from_angle(angle) * (23 + j * 19), angle, AMBER, 0.77)
	for g in state.goods:
		c.draw_circle(g[0], 17 + sin(t * 8) * 3, Color(COLORS[g[1]], 0.32))
		food(c, g[0], g[1])
	if queen or map.id == "nursery":
		for i in (4 if queen else 6):
			var p: Vector2 = EGGS[i]
			c.draw_circle(p, 37, Color("4e302b"))
			c.draw_arc(p, 35, 0, TAU, 24, Color("ae7344"), 3)
			if state.broken[i] > t:
				c.draw_arc(p, 12, 0.4, 2.7, 12, CREAM, 3)
				continue
			if queen and command(t) == 3:
				p.x += signf(p.x) * 268 * smoothstep(0.0, 3.8, fposmod(t,4))
				ant(c, p + Vector2(0,16), 0 if p.x > 0 else PI, AMBER, 1.35)
			if _model_at(c, "food/eggs", p, 50.0):
				continue
			for j in 3:
				var egg := p + Vector2.from_angle(j * TAU / 3) * 12
				c.draw_line(egg - Vector2(2,6), egg + Vector2(2,6), CREAM, 15, true)
				c.draw_circle(egg - Vector2(2,6), 7.5, CREAM)
				c.draw_circle(egg + Vector2(2,6), 7.5, Color("e6c292"))
				c.draw_circle(egg - Vector2(3,5), 3, Color.WHITE)
	for g in state.guards:
		ant(c, g.p, g.v.angle(), AMBER if g.hold else RED, 1.36, not g.hold)
	match map.id:
		"excavation":
			for i in 2:
				var p := tunnel(t, i)
				var open := fposmod(t, 5.0) < 4.0
				c.draw_circle(p, 35, Color("b57a4a"))
				c.draw_circle(p, 28, INK if open else Color("825039"))
				for j in 4:
					ant(c, p + Vector2.from_angle(t + j * PI/2)*35, t+j*PI/2+PI/2, AMBER, 0.8)
		"antbridges":
			for f in map.features:
				if not f.has("bridge") or map.shift_live(f):
					continue
				var warn: bool = map.shift_warn(f)
				var strain: float = state.strain[f.bridge] / 2.35
				if Critters.has():
					for j in 3:
						for k in 9:
							var at := Vector2(-112 + k * 28, f.box.position.y + 19 + j * 35 + sin(t * 15 + k) * (6 if warn else strain * 3))
							ant(c, at, 0.0 if j % 2 else PI, RED if warn else AMBER.lerp(RED, strain), 1.15)
					continue
				var legs := PackedVector2Array()
				var bodies := PackedVector2Array()
				var heads := PackedVector2Array()
				for j in 4:
					var y: float = f.box.position.y + 15 + j * 25
					for k in 11:
						var p := Vector2(-115 + k * 23, y + sin(t * 15 + k) * (6 if warn else strain * 3))
						var facing := Vector2.RIGHT if j % 2 else Vector2.LEFT
						bodies.append(p - facing * 9)
						bodies.append(p + facing * 9)
						heads.append(p + facing * 3)
						heads.append(p + facing * 9)
						for s in [-1,1]:
							for leg in range(-1,2):
								legs.append(p + Vector2(leg * 3, 0))
								legs.append(p + Vector2(leg * 8, s * 8 + sin(t * 7 + k)))
				c.draw_multiline(legs, INK, 1.8)
				c.draw_multiline(bodies, INK, 8)
				c.draw_multiline(heads, RED if warn else AMBER.lerp(RED, strain), 5)
		"scent":
			for i in PODS.size():
				var p: Vector2 = PODS[i]
				c.draw_circle(p, 31, Color("462332"))
				if state.pods[i] <= t:
					for j in 6:
						c.draw_circle(p + Vector2.from_angle(j*TAU/6 + t)*16, 9, PURPLE)
					c.draw_circle(p, 12, Color("ffb5ee"))
			if state.mark != Vector2.INF:
				c.draw_arc(state.mark, 31, 0, TAU, 32, PURPLE, 4)
				for j in 21:
					var p: Vector2 = state.pack + Vector2.from_angle(t*4+j*2.4) * (8 + j*1.2)
					ant(c, p, p.direction_to(state.mark).angle(), RED, 0.85, true)

## Head up, the nest her cushion.
func _queen(c: CanvasItem, base: Transform2D, t: float, light: Color) -> void:
	for s in [-1.0, 1.0]:
		for j in 3:
			var stir := sin(t * 2.5 + j * 2.0 + s) * 3.0
			var tip := Vector2(s * (55 + stir), -28 + j * 27)
			Giants.limb(c, base, "antqueen/leg", Vector2(s * 9, -14 + j * 7), tip, Vector2(s * 32, -34 + j * 24), 0.0, light)
	Giants.part(c, base, "antqueen/abdomen", Vector2(0, 26), Vector2(0, 62), 0.0, light)
	Giants.part(c, base, "antqueen/thorax", Vector2(0, -9), Vector2(30, 34), 0.0, light)
	Giants.part(c, base, "antqueen/head", Vector2(0, -34), Vector2(48, 0), 0.0, light)
	Giants.part(c, base, "antqueen/crown", Vector2(0, -52), Vector2(24, 0))


func _drawn_queen(c: CanvasItem, t: float, hostile: bool) -> void:
	for s in [-1,1]:
		c.draw_line(Vector2(0,-6),Vector2(s*48, -29),Color("c7ad8c"),18,true)
		c.draw_line(Vector2(0,5),Vector2(s*51, 12),Color("9f8471"),12,true)
	_drawn_ant(c, Vector2.ZERO, -PI / 2 + sin(t * 2) * 0.06, Color("f39b46"), 5.4, hostile)
	c.draw_polyline(PackedVector2Array([Vector2(-15,-43),Vector2(-11,-34),Vector2(0,-46),Vector2(11,-34),Vector2(15,-43)]), AMBER, 5, true)
	for s in [-1,1]:
		c.draw_circle(Vector2(s * 8, -27), 4, INK)
		c.draw_circle(Vector2(s * 8, -28), 1.8, CREAM)
	for i in 3:
		c.draw_arc(Vector2(0, 12 + i * 7), 13, 0.4, PI - 0.4, 12, Color("985027"), 3, true)


func _food(c: CanvasItem, t: float) -> void:
	for i in 2:
		var p: Vector2 = FOOD[i]
		c.draw_circle(p, 33, Color("452829"))
		c.draw_arc(p, 32, 0, TAU, 32, Color("b88045"), 3)
		if state.stock[i] <= t:
			caption(c, p - Vector2(0,42), "Queen’s stores", CREAM, 14)
			for j in 5:
				food(c, p + Vector2.from_angle(j*2.4) * 14, j % 3)
	for p in state.bags:
		food(c, p + Vector2(0,-45), 2)
		caption(c, p + Vector2(0,51), "Return to queen", AMBER, 14)
	for item in state.escort:
		var angle: float = t * 2.5 + item[0].x * 0.002
		var pos: Vector2 = item[0] + Vector2.from_angle(angle) * 34
		var rep: int = item[1]
		ant(c, pos, angle + PI, GREEN if rep > 0 else (RED if rep <= -2 else AMBER), 1.05, rep <= -2)
		if rep > 0:
			food(c, pos + Vector2(0,-10), 0)
	for g in state.raid:
		c.draw_circle(g.p, 23, Color(PURPLE, 0.33))
		ant(c, g.p, (NEST - g.p).angle(), PURPLE, 1.85, true)
