extends RefCounted
## Old Thousandfoot, the Ancient Woodland's boss: a great millipede. It charges, rolls the ground up in a
## ring about itself, and burrows to burst up under you. When it surfaces it is winded: that is the
## time. Dead wood shakes loose as it weakens. Its body is only where it has been (`mind.trail`).

const Kit = preload("res://bosskit.gd")
const SEGMENTS := 9
const GAP := 30.0


static func begin(a, arena) -> void:
	a.mind = Kit.fresh("sleep", 0)
	a.mind.merge({"trail": [], "count": 0, "hit": false})


static func struck(a, _arena) -> float:
	match a.mind.state:
		"sleep": return 1.0
		"rest": return Kit.OPEN
		"charge", "windup": return 0.6
	return 0.8


static func finish(a, arena) -> void:
	a.under = false
	Kit.quiet(a, arena)


static func think(a, arena, dt: float, target) -> void:
	if target == null:
		return
	var m: Dictionary = a.mind
	m.t -= dt
	a.move = Vector2.ZERO
	a.knock = Vector2.ZERO
	var dir: Vector2 = a.pos.direction_to(target.pos)
	if m.state == "sleep":
		if a.pos.distance_to(target.pos) < 330.0 or a.hp < a.max_hp:
			Kit.go(a, "hunt", 2.0)
			Kit.tell(arena, "The roots uncoil. Old Thousandfoot wakes!", 2.6)
			arena.shake = 12.0
			Game.sfx("boom", a.pos)
		return
	_remember(a)
	var stage := Kit.new_stage(a, arena, target)
	if stage > 0:
		a.under = false
		arena._ambush({"bark_skitter": 1 + stage / 2, "spore_mite": stage - 2}, a.pos, 170.0)
		Kit.tell(arena, "Dead wood rains from the roof!" if stage == 3 else "It shakes the whole stair!", 2.4)
		Kit.go(a, "hunt", 1.6)
	var pace: float = 1.0 + 0.14 * (m.stage - 1)
	match m.state:
		"hunt":
			a.facing = dir.rotated(0.5 * sin(a.anim * 3.0))
			a.move = a.facing * pace
			if m.t <= 0:
				m.count += 1
				m.dir = dir
				match int(m.count) % 3:
					0:
						a.under = true
						m.mark = target.pos
						Kit.go(a, "burrow", 1.7 / pace)
						arena.slam(a, target.pos, 120.0, 1.7 / pace, 16.0, 520.0)
					1:
						Kit.go(a, "windup", 0.9 / pace)
					2:
						Kit.go(a, "coil", 1.3 / pace)
						for i in 8:
							arena.slam(a, a.pos + Vector2.from_angle(TAU * i / 8.0) * 165.0, 62.0, 1.15 / pace, 11.0, 430.0)
				if int(m.stage) == 3:
					for i in 4:
						arena.slam(a, target.pos + Vector2.from_angle(TAU * i / 4.0 + a.anim) * 170.0, 70.0, 1.5 + 0.2 * i, 10.0, 300.0)
		"windup":
			a.facing = m.dir
			if m.t <= 0:
				m.hit = false
				Kit.go(a, "charge", 0.85)
		"charge":
			a.facing = m.dir
			a.pos = (a.pos + m.dir * dt * 620.0 * pace).clamp(Vector2(-790, -480), Vector2(790, 480))
			for o in arena.party():
				if o.alive and not m.hit and o.pos.distance_to(a.pos) < a.radius + o.radius + 14.0 and o.dodge_t <= 0:
					arena.hit(o, 18.0, m.dir * 560.0, a)
					m.hit = true
			if m.t <= 0:
				Kit.go(a, "rest", 1.7)
		"coil":
			a.facing = a.facing.rotated(dt * 7.0)
			if m.t <= 0:
				Kit.go(a, "rest", 1.3)
		"burrow":
			if m.t <= 0:
				a.under = false
				a.pos = m.mark
				a.placed = false
				m.trail = []
				arena.shake = 9.0
				Kit.go(a, "rest", 2.4)
				Kit.tell(arena, "It is winded. Strike now!", 1.6)
		"rest":
			if m.t <= 0:
				Kit.go(a, "hunt", 2.1 / pace)


## Lays down where the head has been, for the body to follow.
static func _remember(a) -> void:
	var trail: Array = a.mind.trail
	if trail.is_empty() or a.pos.distance_to(trail[0]) >= 10.0:
		trail.push_front(a.pos)
		if trail.size() > 40:
			trail.pop_back()


static func dodge(me, a, _arena) -> Vector2:
	if a.mind.state == "windup" or a.mind.state == "charge":
		return Kit.sidestep(me, a, a.mind.dir, 110.0)
	return Vector2.ZERO


static func draw_warning(c: CanvasItem, a) -> void:
	match a.mind.state:
		"windup":
			Kit.draw_path(c, a.pos, a.mind.dir, 560.0, 52.0)
		"burrow":
			load("res://world.gd")._blob(c, a.mind.mark, 46.0, Color(0.12, 0.07, 0.05, 0.8))


## Where each segment lies: along the trail, or straight back where there is none yet.
static func _spine(a) -> Array:
	var out: Array = []
	var last: Vector2 = a.pos
	var trail: Array = a.mind.get("trail", [])
	var k := 0
	var back: Vector2 = -a.facing
	for n in SEGMENTS:
		var need := GAP
		while k < trail.size() and last.distance_to(trail[k]) < need:
			need -= last.distance_to(trail[k])
			last = trail[k]
			k += 1
		if k < trail.size():
			back = last.direction_to(trail[k])
		last += back * need
		out.append(last)
	return out


static func draw(c: CanvasItem, a) -> void:
	if a.under:
		load("res://world.gd")._blob(c, a.pos, 40.0, Color(0.2, 0.12, 0.07))
		return
	var bugs = load("res://bugs.gd")
	var light := 1.8 if a.hurt_t > 0.0 else 1.0
	var lit := Color(light, light, light)
	var spine := _spine(a)
	var mirror := Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO)
	var piece := func(key: String, xf: Transform2D, tone: Color, both: bool):
		if bugs.atlas != null:
			bugs._stamp(c, key, xf, tone * lit)
			if both:
				bugs._stamp(c, key, xf * mirror, tone * lit)
		else:  # baking failed: blobs will do
			c.draw_circle(xf.origin, 14.0 * xf.get_scale().x, tone * lit)
	for i in range(spine.size() - 1, -1, -1):
		var at: Vector2 = spine[i]
		var ahead: Vector2 = a.pos if i == 0 else spine[i - 1]
		var size := 1.45 - 0.07 * i
		var xf := Transform2D(at.angle_to_point(ahead) + PI / 2.0, Vector2(size, size), 0.0, at)
		var step := sin(a.anim * 11.0 + i * 1.4) * 5.0
		for y in [-7, 9]:
			piece.call("boss_thousandfoot/leg", xf.translated_local(Vector2(0, y + step)), Color.WHITE, true)
		if i == spine.size() - 1:
			piece.call("boss_thousandfoot/tail", xf, Color.WHITE, false)
		else:
			piece.call("boss_thousandfoot/" + ("mossy" if i % 3 == 2 else "segment"), xf, Color.WHITE, false)
	var head := Transform2D(a.facing.angle() + PI / 2.0, Vector2(1.6, 1.6), 0.0, a.pos)
	piece.call("boss_thousandfoot/antenna", head, Color.WHITE, true)
	piece.call("boss_thousandfoot/head", head, Color.WHITE, false)
	piece.call("boss_thousandfoot/fang", head, Color.WHITE, true)
	if a.mind.state == "rest":
		Kit.stars(c, a)
