extends RefCounted
## The Hollow Matriarch, what has been draining the bloom: the Great Wilds' last boss. Everything she
## does is shown on the ground before it lands, so it reads the same in every camera view.
## Drawn with the ant queen's parts until she has a model of her own.

const Kit = preload("res://bosskit.gd")
const Giants = preload("res://giants.gd")
const TINT := Color(0.55, 0.5, 1.35)
const WARN := Color(0.85, 0.45, 1.0)
const POD_AT := [Vector2(-430, -120), Vector2(430, -120), Vector2(0, 300)]


static func begin(a, _arena) -> void:
	a.mind = Kit.fresh("walk", 2.0)
	a.mind.merge({"pods": [], "turn": 0, "heal": 0.0})


static func struck(a, _arena) -> float:
	if not _alive(a.mind.pods).is_empty():
		return 0.35  # fed by her pods: break them
	return Kit.OPEN if a.mind.state == "rest" else 1.0


static func finish(a, arena) -> void:
	Kit.quiet(a, arena)
	for pod in _alive(a.mind.pods):
		pod.alive = false


static func _alive(pods: Array) -> Array:
	return pods.filter(func(p): return p.alive)


static func _slam(a, arena, at: Vector2, r: float, delay: float, dmg: float) -> void:
	arena.zones.append({"kind": "slam", "pos": at, "r": r, "delay": delay, "max": delay, "team": a.team, "from": a,
		"dmg": dmg, "kb": 280.0, "color": WARN})


## Lines of roots that burst one after another towards you, a gap between each.
static func _roots(a, arena, t) -> void:
	var way: Vector2 = a.pos.direction_to(t.pos)
	for side in ([-0.45, 0.0, 0.45] if a.mind.stage > 1 else [0.0]):
		for i in 7:
			_slam(a, arena, a.pos + way.rotated(side) * (110.0 + 95.0 * i), 48.0, 0.9 + 0.13 * i, 14.0)


## The crown comes down: two rings of blows with one way out through each.
static func _ring(a, arena, t) -> void:
	var gap: float = a.pos.angle_to_point(t.pos) + 1.1
	for k in 2:
		var far := 210.0 + 170.0 * k
		var count := 14 + 8 * k
		for i in count:
			var angle := TAU * i / count
			if absf(angle_difference(angle, gap + k * 0.9)) > 0.5:
				_slam(a, arena, a.pos + Vector2.from_angle(angle) * far, 62.0, 1.3 + 0.55 * k, 18.0)


static func _brood(a, arena) -> void:
	var about: int = arena.actors.filter(func(o): return o.alive and o.bred and o.team == a.team and o.kind == "thorn_mite").size()
	for i in mini(3, 6 - about):
		var mite = arena._make_foe("thorn_mite")
		mite.bred = true
		arena._place_sleeper(mite, arena.map.safe_spot(a.pos + Vector2.from_angle(TAU * i / 3.0) * 120.0), 600.0)
		mite.awake = true


static func _pods(a, arena) -> void:
	for at in POD_AT:
		var pod = arena._make_foe("sappod")
		pod.bred = true
		arena._place_sleeper(pod, arena.map.safe_spot(at), 0.0)
		pod.awake = true
		a.mind.pods.append(pod)


static func think(a, arena, dt: float, t) -> void:
	if t == null:
		return
	var m: Dictionary = a.mind
	m.t -= dt
	a.move = Vector2.ZERO
	a.facing = a.pos.direction_to(t.pos)
	var phase := Kit.new_stage(a, arena, t)
	if phase == 2:
		_pods(a, arena)
		Kit.tell(arena, "She drinks from the sap pods. Break them!", 4.0)
		Kit.go(a, "walk", 1.5)
	elif phase == 3:
		Kit.tell(arena, "The crown is coming down. Find the gap!", 4.0)
		Kit.go(a, "walk", 1.0)
	m.heal += dt
	if m.heal >= 1.0:
		m.heal = 0.0
		var feeding := _alive(m.pods).size()
		a.hp = minf(a.max_hp * 0.65, a.hp + a.max_hp * 0.006 * feeding) if feeding > 0 else a.hp
	if m.state == "walk":
		if a.pos.distance_to(t.pos) > 250.0:
			a.move = a.facing
		if m.t > 0.0:
			return
		var plan: Array = [["roots", "brood", "roots", "volley"], ["roots", "volley", "brood", "roots"], ["ring", "roots", "volley", "ring", "brood"]][m.stage - 1]
		var next: String = plan[m.turn % plan.size()]
		m.turn += 1
		match next:
			"roots":
				_roots(a, arena, t)
				Kit.go(a, "cast", 1.9)
			"ring":
				_ring(a, arena, t)
				Kit.go(a, "cast", 2.4)
			"volley":
				Kit.fan(a, arena, a.facing, 7 + 2 * m.stage, 2.2, 250.0, 9.0, WARN)
				Kit.go(a, "cast", 0.9)
			"brood":
				_brood(a, arena)
				Kit.go(a, "cast", 1.0)
	elif m.t <= 0.0:
		if m.state == "cast":
			Kit.go(a, "rest", 1.6)
		else:
			Kit.go(a, "walk", 1.4)


## Which way a computer player should step: out from under whatever is about to land.
static func dodge(me, _boss, arena) -> Vector2:
	for z in arena.zones:
		if z.kind == "slam" and z.team != me.team and me.pos.distance_to(z.pos) < z.r + me.radius + 12.0:
			return (me.pos - z.pos).normalized() * 3.0
	return Vector2.ZERO


static func draw_warning(_c: CanvasItem, _a) -> void:
	pass  # her warnings are the zones themselves


static func draw(c: CanvasItem, a) -> void:
	var light := Kit.lit(a.hurt_t > 0.0) * TINT
	var base := Transform2D(a.look.angle() + PI / 2.0, Vector2.ONE * a.radius / 36.0, 0.0, a.pos)
	if not Giants.has():
		c.draw_circle(a.pos, a.radius, TINT)
		return
	for s in [-1.0, 1.0]:
		for j in 3:
			var stir := sin(a.anim * 6.0 + j * 2.0 + s) * 4.0
			var tip := Vector2(s * (55 + stir), -28 + j * 27)
			Giants.limb(c, base, "antqueen/leg", Vector2(s * 9, -14 + j * 7), tip, Vector2(s * 32, -34 + j * 24), 0.0, light)
	Giants.part(c, base, "antqueen/abdomen", Vector2(0, 26), Vector2(0, 62), 0.0, light)
	Giants.part(c, base, "antqueen/thorax", Vector2(0, -9), Vector2(30, 34), 0.0, light)
	Giants.part(c, base, "antqueen/head", Vector2(0, -34), Vector2(48, 0), 0.0, light)
	Giants.part(c, base, "antqueen/crown", Vector2(0, -52), Vector2(30, 0))
	c.draw_set_transform(Vector2.ZERO)


static func draw_pod(c: CanvasItem, a) -> void:
	var pulse := 1.0 + 0.08 * sin(a.anim * 5.0)
	if not Giants.has():
		c.draw_circle(a.pos, a.radius * pulse, Color(1.0, 0.7, 0.3))
		return
	var light := Kit.lit(a.hurt_t > 0.0) * Color(1.0, 0.72, 0.35)
	Giants.part(c, Transform2D(0.0, a.pos), "antqueen/abdomen", Vector2.ZERO, Vector2(0, a.radius * 2.6 * pulse), 0.0, light)
	c.draw_set_transform(Vector2.ZERO)
