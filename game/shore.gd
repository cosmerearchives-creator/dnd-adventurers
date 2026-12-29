extends RefCounted

## Each round owns its own shore. Only the host keeps references to bugs and caught shots.
const Ground = preload("res://ground.gd")
const Giants = preload("res://giants.gd")
const FOAM := Color("dbfff5")
const SEA := Color("116c83")
const DEEP := Color("104257")
const SURF := Color("41c4bd")
const SAND := Color("cfac76")
const CORAL := Color("fc6846")
const DARK := Color("432437")
const GOLD := Color("ffe299")
const DRAINS := [Vector2(-177,-72), Vector2(177,72)]
const CLAMS := [Vector2.ZERO,Vector2(-106,-174),Vector2(106,174)]
const SHELLS := [Vector2(-196,-114),Vector2(196,114),Vector2(-196,114),Vector2(196,-114)]
const WAVE := 5.0
const GRAB := 5.6
const LOCK := 1.0
const SNAP := 2.35
const THROW := 4.05
var state := {"pearls":[0.0,0.0,0.0], "shells":[0.0,0.0,0.0,0.0], "riders":[],
	"phase":"idle", "aim":Vector2.ZERO, "claw":Vector2.ZERO, "side":1}
var stored := [null,null,null]
var worn := {}
var victim = null
var last_grab := -1
var swept := {}


static func grounded(a) -> bool:
	return a.alive and a.kind != "dummy" and not a.flies() and not a.under and a.hop.is_empty()


static func front(t: float) -> float:
	return (fposmod(t, WAVE) - 0.9) * 366.0 - 570.0


static func direction(t: float) -> float:
	return 1.0 if floori(t / WAVE) % 2 == 0 else -1.0


static func shelter(map, p: Vector2, sign_x: float) -> bool:
	for rock in map.features:
		var v: Vector2 = p - rock.p
		if v.x * sign_x > 0 and absf(v.x) < 206 and absf(v.y) <= rock.r + 5:
			return true
	return false


func danger(map, p: Vector2) -> bool:
	match map.id:
		"kinggrip":
			return state.phase == "warn" and p.distance_to(state.aim) < 90
		"drains":
			return p.distance_to(DRAINS[0]) < 58 or p.distance_to(DRAINS[1]) < 58
	return false


func wave(map, arena) -> void:
	var t: float = map.time
	var s := direction(t)
	var cycle := floori(t / WAVE)
	for a in arena.actors:
		if not grounded(a) or swept.get(a, -1) == cycle:
			continue
		if absf(a.pos.x * s - front(t)) < 32:
			swept[a] = cycle
			if a.shield_hp <= 0 and not shelter(map, a.pos, s):
				arena.shove(a, Vector2(s * 510, 0))


static func whirl(arena, dt: float) -> void:
	for a in arena.actors:
		if not grounded(a) or a.port_t > 0 or a.rush_t > 0:
			continue
		for i in 2:
			var v: Vector2 = a.pos - DRAINS[i]
			if v.length() >= 145:
				continue
			if v.length() < 33:
				a.port_t = 1.4
				a.pos = DRAINS[1-i]
				a.last_pos = a.pos
				a.knock = Vector2(0, -510 if i else 510)
				arena._ring(a.pos, 48, FOAM)
				break
			var inward := -v.normalized()
			a.pos += (inward * 105 + inward.orthogonal() * (72 if i else -72)) * dt


func catch_pearl(map, p: Dictionary) -> bool:
	if p.get("pearl", false) or p.vel.length() < 1:
		return false
	for i in CLAMS.size():
		if state.pearls[i] <= map.time and p.pos.distance_to(CLAMS[i]) < 29 + p.r:
			stored[i] = p
			state.pearls[i] = map.time + 0.85
			return true
	return false


func release(map, arena) -> void:
	for i in CLAMS.size():
		if stored[i] == null or map.time < state.pearls[i]:
			continue
		var p: Dictionary = stored[i]
		stored[i] = null
		p.pos = CLAMS[i]
		var aim: Vector2 = -p.vel.normalized()
		if p.from != null and p.from.alive and p.pos.distance_to(p.from.pos) > 1:
			aim = p.pos.direction_to(p.from.pos)
		p.vel = aim * p.vel.length()
		p.steer = false
		p.home = 0.0
		p.wild = true
		p.pearl = true
		p.hit = {}
		p.life = maxf(p.life, 1.35)
		arena.shots.append(p)
		arena._ring(p.pos, 42, FOAM)


func shells(arena, t: float) -> void:
	state.riders.clear()
	for a in worn.keys():
		if not grounded(a) or worn[a] <= t:
			worn.erase(a)
	for a in arena.actors:
		if not grounded(a):
			continue
		if a.rush_t > 0 and not worn.has(a):
			for i in SHELLS.size():
				if t >= state.shells[i] and a.pos.distance_to(SHELLS[i]) < a.radius + 22:
					worn[a] = t + 4.0
					state.shells[i] = t + 6.0
					arena.say(a.pos, "Ram a rival!", GOLD)
					break
		if not worn.has(a):
			continue
		for b in arena.actors:
			if b.team == a.team or not grounded(b) or b.pos.distance_to(a.pos) > a.radius + b.radius + 12:
				continue
			var n: Vector2 = a.pos.direction_to(b.pos)
			arena.shove(b, (n if n != Vector2.ZERO else a.facing) * 635.0)
			arena._ring(b.pos, 46, GOLD)
			worn.erase(a)
			break
		if worn.has(a):
			state.riders.append(a.pos)


## Pick an occupied spot once. Moving out lets the claw miss or catch a different bug.
func king(map, arena) -> void:
	var t: float = map.time
	var turn := floori(t / GRAB)
	var u := fposmod(t, GRAB)
	if turn != last_grab:
		last_grab = turn
		state.phase = "idle"
		victim = null
	if state.phase == "idle" and u >= LOCK:
		var best := INF
		for a in arena.actors:
			if grounded(a):
				var cost: float = a.pos.length() + (0 if a.team == turn % 2 else 800)
				if cost < best:
					best = cost
					state.aim = a.pos
		if best < INF:
			state.side = -1 if state.aim.x < 0 else 1
			state.phase = "warn"
	if state.phase == "warn" and u >= SNAP:
		var nearest := 80.0
		for a in arena.actors:
			if grounded(a) and a.dodge_t <= 0 and a.rush_t <= 0 and a.shield_hp <= 0:
				var gap: float = a.pos.distance_to(state.aim)
				if gap < nearest:
					nearest = gap
					victim = a
		if victim == null:
			state.phase = "miss"
		else:
			state.phase = "hold"
			state.aim = victim.pos
			arena.say(victim.pos, "Hit the claw!", GOLD)
	if state.phase != "hold":
		return
	if victim == null or not grounded(victim):
		state.phase = "miss"
		victim = null
		return
	var pull := smoothstep(SNAP, THROW, u)
	var edge: Vector2 = Vector2(state.side * 204, -158) * (map.radius / 345.0)
	state.claw = state.aim.lerp(edge, pull)
	victim.pos = state.claw
	victim.knock = Vector2.ZERO
	victim.rush_t = 0.0
	if u >= THROW:
		arena.shove(victim, Vector2(-state.side * 250, 735))
		arena.terrain(victim, 13.0, CORAL)
		state.phase = "thrown"
		victim = null


func rescue(_map, arena, from: Vector2, reach: float, dir: Vector2, half: float) -> bool:
	if state.phase != "hold":
		return false
	var v: Vector2 = state.claw - from
	if v.length() > reach + 47 or (v.length() > 47 and not dir.is_zero_approx() and absf(dir.angle_to(v)) > half + asin(47.0 / v.length())):
		return false
	state.phase = "free"
	arena.say(state.claw, "Free!", FOAM)
	arena._ring(state.claw, 58, FOAM)
	victim = null
	return true


func update(map, arena, dt: float) -> void:
	match map.id:
		"breakers": wave(map, arena)
		"drains": whirl(arena, dt)
		"pearls": release(map, arena)
		"shellrush": shells(arena, map.time)
		"kinggrip": king(map, arena)


static func ocean(c: CanvasItem, t: float, center: Vector2, half: Vector2) -> void:
	c.draw_rect(Rect2(center - half, half * 2), DEEP)
	for layer in 3:
		var ripples := PackedVector2Array()
		for j in 66:
			var p := Vector2(fposmod(j * 237.0 + t * (9 + layer * 4), 1650) - 825, fposmod(j * 87.7 + layer * 37, 890) - 445)
			p.y += sin(j + t) * 6
			var a := Vector2(7 + j % 21, sin(t + j) * 4)
			ripples.append(p - a)
			ripples.append(p)
			ripples.append(p)
			ripples.append(p + Vector2(a.x,-a.y))
		c.draw_multiline(ripples, Color(SURF, 0.17 + layer * 0.09), 3)
	for i in 18:
		var p := Vector2.from_angle(i * 2.4) * Vector2(607,350)
		for j in 3:
			var d := Vector2.from_angle(i + j * 0.48 + 0.13 * sin(i+t))
			c.draw_line(p, p + d * (40 + j * 7), Color("167976"), 7, true)
			c.draw_line(p + d * 17, p + d.rotated(0.42) * 36, Color("167976"), 4, true)


static func beach(c: CanvasItem, map) -> void:
	var k: float = map.radius / 345.0
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * k)
	for shape in map.shapes:
		var rim: PackedVector2Array = shape.duplicate()
		rim.append(shape[0])
		c.draw_polyline(rim, SEA, 90, true)
		c.draw_polyline(rim, SURF, 48 + 6 * sin(map.time * 2), true)
		c.draw_polyline(rim, FOAM, 16, true)
	for shape in map.shapes:
		Ground.fill(c, shape, Ground.FLOORS["tide"], Color(0.96, 0.95, 0.93))
	var grit := PackedVector2Array()
	for i in 250:
		var p := Vector2(fposmod(i * 159.3, 1070)-535, fposmod(i*i*13.7 + i * 21.0,620)-310)
		if not map.on_floor(p * k):
			continue
		grit.append(p)
		grit.append(p + Vector2(3 + i % 3, 1))
		if i % 17 == 0:
			var star := PackedVector2Array()
			for j in 10:
				star.append(p + Vector2.from_angle(j*PI/5 + i) * (5 if j%2 else 13))
			c.draw_colored_polygon(star, Color("de8258"))
	c.draw_multiline(grit, Color("b68c60"), 2.5)
	c.draw_set_transform(Vector2.ZERO)


static func swirl(c: CanvasItem, p: Vector2, t: float, r: float, shell := false) -> void:
	c.draw_circle(p, r + 3, DARK if shell else Color(FOAM,0.55))
	c.draw_circle(p, r, GOLD if shell else SURF)
	c.draw_circle(p, r * 0.76, Color("e48350") if shell else SEA)
	c.draw_circle(p, r * 0.36, CORAL if shell else DEEP)
	for j in (1 if shell else 4):
		var line := PackedVector2Array()
		for i in 37:
			var u := i / 36.0
			line.append(p + Vector2.from_angle(t + j * PI/2 + u * (12 if shell else 4.4)) * r * (0.1 + 0.86 * u))
		c.draw_polyline(line, FOAM if shell else Color(FOAM,0.75), 3.0, true)


static func clam(c: CanvasItem, p: Vector2, waiting: float) -> void:
	if c.get_viewport().disable_3d:  # the 3D view stands a model on this spot; only its timer is painted
		if waiting > 0:
			c.draw_arc(p, 44, -PI/2, -PI/2 + TAU * clampf(waiting/0.85,0,1), 40, FOAM, 3, true)
		return
	var scale := 0.46 if waiting > 0 else 1.0
	c.draw_circle(p + Vector2(0,8), 35, Color(DARK,0.3))
	c.draw_circle(p, 34, Color("422d53"))
	for i in 9:
		var d := Vector2.from_angle(-PI + (i + 0.5)*PI/9)
		d.y *= scale
		var end := p + d * 34
		c.draw_line(p + Vector2(0,7), end, Color("ab72b7"), 12, true)
		c.draw_circle(end, 7, Color("d7a1db"))
		c.draw_line(p, end, Color("efc6ea"), 2, true)
	c.draw_arc(p, 30, 0, PI, 24, Color("e99db6"), 8, true)
	if waiting > 0:
		c.draw_circle(p, 27, Color(FOAM,0.36))
		c.draw_arc(p, 44, -PI/2, -PI/2 + TAU * clampf(waiting/0.85,0,1), 40, FOAM, 3, true)
	c.draw_circle(p, 17 if waiting > 0 else 9, FOAM)
	c.draw_circle(p - Vector2(3,3), 4, Color.WHITE)


static func breaker(c: CanvasItem, t: float) -> void:
	var x := front(t)
	var s := direction(t)
	if x > 780:
		return
	var crest := PackedVector2Array()
	for j in 46:
		var y := -340.0 + j * 15
		crest.append(Vector2(s * (maxf(x,-540) + sin(j * 0.43 + t*3) * 11 + cos(j*0.9)*5), y))
	for i in 5:
		var band := crest.duplicate()
		for j in band.size():
			band[j].x -= s * (12 + i * 22)
		c.draw_polyline(band, Color(SURF, 0.58 - i * 0.09), 26, true)
	c.draw_polyline(crest, FOAM, 6, true)
	for j in 44:
		c.draw_circle(crest[j] + Vector2(-s * (8 + (j*13)%32), 0), 2.5 + j%4, Color(FOAM,0.78))


static func bars(c: CanvasItem, map) -> void:
	for f in map.features:
		var b: Rect2 = f.box
		var warn: bool = map.shift_warn(f)
		var live: bool = map.shift_live(f)
		c.draw_rect(b, SEA if live else (Color("83b8a1") if warn else Color("e2c18c")))
		var lines := PackedVector2Array()
		for j in 22:
			var p: Vector2 = b.position + Vector2(14 + fposmod(j*97.0 + map.time * 27, 174), 12 + fposmod(j*36.3, 132))
			lines.append(p - Vector2(8,0))
			lines.append(p + Vector2(8,0))
		c.draw_multiline(lines, Color(FOAM,0.63) if live or warn else Color(SAND,0.68), 3)
		if warn or live:
			for side in [-1,1]:
				var edge: Vector2 = b.get_center() + Vector2(0, side * 75)
				var surge: float = map._cycle(f) * 72 if warn else 0.0
				for j in 24:
					c.draw_circle(edge + Vector2(j*8.7-100, -side * surge + 3*sin(j+map.time*7)), 5.0+j%3, FOAM)


static func pincer(c: CanvasItem, p: Vector2, angle: float, closed: bool, size: float) -> void:
	var giants = load("res://giants.gd")
	if giants.has():
		var mirror := -1.0 if cos(angle) < -0.01 else 1.0
		var wide: float = (70.0 if closed else 104.0) * size * mirror
		giants.part(c, Transform2D.IDENTITY, "kingcrab/claw", p + Vector2.from_angle(angle) * 14.0 * size, Vector2(wide, 116.0 * size), angle + PI / 2.0)
		c.draw_set_transform(Vector2.ZERO)
		return
	c.draw_set_transform(p, angle, Vector2.ONE * size)
	for s in [-1,1]:
		var tip := Vector2(54, s * (4 if closed else 32))
		var knuckle := Vector2(6, s * 41)
		var path := PackedVector2Array([Vector2(-35,0),Vector2(-20, s * 25),knuckle,Vector2(36,s * 39),tip])
		c.draw_polyline(path, DARK, 26, true)
		c.draw_polyline(path, Color("c34137"), 19, true)
		c.draw_line(knuckle - Vector2(16, s*5), knuckle + Vector2(18,0), CORAL, 12, true)
		c.draw_line(Vector2(42,s * (22 if closed else 38)), tip, FOAM, 8, true)
	c.draw_circle(Vector2(-34,0), 17, DARK)
	c.draw_circle(Vector2(-34,0), 12, CORAL)
	c.draw_set_transform(Vector2.ZERO)


func crab(c: CanvasItem, t: float) -> void:
	var base := Vector2(0,-263 + sin(t * 2)*4)
	for s in [-1,1]:
		for j in 3:
			var knee := base + Vector2(s * (133+j*15), -62 + j*32)
			var leg := PackedVector2Array([base + Vector2(68*s,0), knee, knee + Vector2(s*(54+sin(t*4+j)*14),34)])
			if Giants.has():
				Giants.limb(c, Transform2D.IDENTITY, "kingcrab/leg", leg[0], leg[2], knee)
				c.draw_set_transform(Vector2.ZERO)
			else:
				c.draw_polyline(leg, DARK, 17, true)
				c.draw_polyline(leg, CORAL, 10, true)
		var resting := base + Vector2(252*s, 43)
		var hand := resting
		var engaged: bool = state.side == s and state.phase == "hold"
		if engaged:
			hand = state.claw
		elif state.side == s and state.phase == "warn":
			var u := fposmod(t,GRAB)
			hand = resting.lerp(state.aim, smoothstep(SNAP-0.34,SNAP,u))
			c.draw_circle(state.aim,80,Color(CORAL,0.28))
			c.draw_arc(state.aim,80,0,TAU,48,DARK,5,true)
			c.draw_arc(state.aim,80,-PI/2,-PI/2+TAU*clampf((u-LOCK)/(SNAP-LOCK),0,1),48,FOAM,4,true)
		var elbow := base + Vector2(s * 175, 49)
		var arm := PackedVector2Array([base,elbow,hand])
		if Giants.has():
			Giants.limb(c, Transform2D.IDENTITY, "kingcrab/arm", base + Vector2(s * 70, 4), hand, elbow, 190.0)
			c.draw_set_transform(Vector2.ZERO)
		else:
			c.draw_polyline(arm, DARK, 29, true)
			c.draw_polyline(arm, Color("cb4533"), 20, true)
			c.draw_circle(elbow,14,GOLD)
		if not engaged:
			pincer(c,hand,elbow.direction_to(hand).angle(),false,0.87)
	if Giants.has():
		var home := Transform2D(0.0, base)
		Giants.part(c, home, "kingcrab/shell", Vector2.ZERO, Vector2(250, 0))
		for s in [-1, 1]:
			Giants.part(c, home, "kingcrab/eye", Vector2(s * 40, 26), Vector2(s * 38, 0))
		Giants.part(c, home, "antqueen/crown", Vector2(0, -52), Vector2(78, 0))
		c.draw_set_transform(base)
		c.draw_arc(Vector2(0,48),14,0.25,PI-0.25,16,DARK,4,true)
		c.draw_set_transform(Vector2.ZERO)
		return
	c.draw_set_transform(base,0,Vector2(1.0,0.55))
	c.draw_circle(Vector2.ZERO,119,DARK)
	c.draw_circle(Vector2.ZERO,111,Color("b73535"))
	c.draw_circle(Vector2(0,-10),100,CORAL)
	c.draw_set_transform(Vector2.ZERO)
	for s in [-1,1]:
		var eye := base + Vector2(s*43,22)
		c.draw_circle(eye,19,DARK)
		c.draw_circle(eye,14,FOAM)
		c.draw_circle(eye + Vector2(-s*3,4),9,DARK)
		c.draw_circle(eye + Vector2(-s*2,1),3,Color.WHITE)
		for i in 3:
			c.draw_circle(base + Vector2(s*(62+i*13), -17+i*6), 5, Color("ffaf6f"))
	var crown := PackedVector2Array([Vector2(-30,-29),Vector2(-38,-60),Vector2(-15,-45),Vector2(0,-71),Vector2(15,-45),Vector2(38,-60),Vector2(30,-29)])
	c.draw_set_transform(base)
	c.draw_colored_polygon(crown,GOLD)
	c.draw_polyline(crown,DARK,3,true)
	c.draw_circle(Vector2(0,-44),7,SURF)
	c.draw_arc(Vector2(0,27),14,0.25,PI-0.25,16,DARK,4,true)
	c.draw_set_transform(Vector2.ZERO)


func draw(c: CanvasItem, map) -> void:
	var t: float = map.time
	match map.id:
		"breakers": breaker(c,t)
		"drains":
			for i in 2:
				if c.get_viewport().disable_3d:
					continue  # the 3D view dips a real funnel here
				swirl(c,DRAINS[i],t * (2.5 if i else -2.5),145)
		"pearls":
			for i in CLAMS.size():
				clam(c, CLAMS[i], state.pearls[i]-t)
		"shellrush":
			for i in SHELLS.size():
				if t >= state.shells[i]:
					swirl(c, SHELLS[i], 0.12 * sin(t*3), 24,true)
				else:
					c.draw_arc(SHELLS[i],20,0,TAU*(state.shells[i]-t)/6,28,FOAM,3,true)
			for p in state.riders:
				c.draw_arc(p,34,t*4,t*4+5.7,40,GOLD,7,true)
		"sandbars": bars(c,map)
		"kinggrip": crab(c,t)


func over(c: CanvasItem, map) -> void:
	if map.id == "kinggrip" and state.phase == "hold":
		pincer(c,state.claw,PI/2,true,1.05)
		c.draw_arc(state.claw,66,-PI/2,-PI/2 + TAU * clampf((THROW - fposmod(map.time, GRAB))/(THROW-SNAP),0,1),48,GOLD,4,true)
