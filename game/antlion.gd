extends RefCounted
## The Antlion, boss of the Hollows. She dives and a ripple in the sand hunts you; where it stops, she
## bursts up. Lure her up beneath a stone pillar and it falls on her: she is dazed and open.
## From 60% she also turns the floor into a funnel that drags you to her jaws, and from 25% the roof falls.

const Data = preload("res://data.gd")
const Kit = preload("res://bosskit.gd")

const SECOND := 0.6
const THIRD := 0.25
const CHASE := 235.0     # how fast she comes under the sand
const BURST := 92.0
const PILLAR := 120.0    # this close to a pillar, it falls on her
const DAZED := 3.8
const FUNNEL := 430.0
const PULL := 105.0
const SAND := Color(0.86, 0.68, 0.42)


static func begin(a, _arena) -> void:
	a.mind = Kit.fresh("hunt", 1.0)


static func struck(a, _arena) -> float:
	return Kit.OPEN if a.mind.state in ["dazed", "tired"] else 1.0


static func finish(a, arena) -> void:
	a.under = false
	Kit.quiet(a, arena)


static func think(a, arena, delta: float, t) -> void:
	var m: Dictionary = a.mind
	a.move = Vector2.ZERO
	m.t -= delta
	if m.state in ["hunt", "clods"]:
		var stage := Kit.new_stage(a, arena, t, SECOND, THIRD)
		if stage > 0:
			Kit.tell(arena, "The sand starts to run!" if stage == 2 else "The roof is coming down!")
			Kit.go(a, "hunt", 1.2)
			return
	if int(m.stage) == 3 and t != null:
		m.roof = m.get("roof", 1.0) - delta
		if m.roof <= 0.0:
			m.roof = 1.5
			arena.map.Works.drop_stone(arena, t.pos + Vector2.from_angle(randf() * TAU) * randf_range(60.0, 260.0))
	var dir: Vector2 = a.facing
	var dist := 9999.0
	if t != null:
		dist = a.pos.distance_to(t.pos)
		dir = (t.pos - a.pos).normalized()
	match m.state:
		"hunt":
			if t == null:
				return
			a.facing = dir
			a.move = dir if dist > 220.0 else dir.orthogonal() * a.strafe * 0.6
			if m.t <= 0.0:
				_next(a, arena, dir, dist)
		"clods":
			a.facing = dir
			if m.t <= 0.0:
				Kit.fan(a, arena, dir, 5 if int(m.stage) == 1 else 7, 1.2, 225.0, 7.0, SAND)
				Kit.go(a, "hunt", 1.0)
		"sweep":
			if m.t <= 0.0:
				Kit.go(a, "hunt", 0.8)
		"dive":
			a.knock = Vector2.ZERO
			if t != null and dist > 12.0:
				a.pos = (a.pos + dir * CHASE * delta).clamp(-Kit.ROOM + Vector2(60, 60), Kit.ROOM - Vector2(60, 60))
				a.facing = dir
			if m.t <= 0.0 or (dist < 30.0 and m.t < 2.0):
				m.mark = a.pos
				var wait: float = [1.05, 0.95, 0.85][int(m.stage) - 1]
				arena.slam(a, a.pos, BURST, wait, 15.0, 600.0)
				Kit.go(a, "burst", wait)
		"burst":
			a.knock = Vector2.ZERO
			a.pos = m.mark
			if m.t <= 0.0:
				_surface(a, arena)
		"dazed", "tired":
			a.knock = Vector2.ZERO
			if m.t <= 0.0:
				Kit.go(a, "hunt", 0.7)
		"funnel":
			a.knock = Vector2.ZERO
			a.facing = dir
			if t != null and dist < FUNNEL and dist > 30.0 and t.rush_t <= 0.0:
				t.pos -= dir * PULL * delta
			m.snap = m.get("snap", 0.6) - delta
			if m.snap <= 0.0:
				m.snap = 1.15
				arena.slam(a, a.pos, 128.0, 0.6, 14.0, 520.0)
			if m.t <= 0.0:
				Kit.go(a, "tired", 2.0)


static func _surface(a, arena) -> void:
	a.under = false
	a.placed = false
	arena._ring(a.pos, BURST, SAND)
	for f in arena.map.features:
		if f.t == "rock" and f.get("pillar", false) and f.p.distance_to(a.pos) < PILLAR + a.radius * 0.3:
			arena.map.features.erase(f)
			arena.map.grid = null
			arena.shake = 13.0
			Game.sfx("boom", a.pos)
			arena.say(a.pos, "DAZED", Color(1.0, 0.9, 0.5))
			a.mind.plan = []
			Kit.go(a, "dazed", DAZED)
			return
	# After a dive that caught nothing she is slow to get going again.
	Kit.go(a, "hunt", 0.35 if not a.mind.plan.is_empty() and a.mind.plan[0] == "dive" else 1.3)


static func _next(a, arena, dir: Vector2, dist: float) -> void:
	var m: Dictionary = a.mind
	if dist < 118.0 and not m.near:
		m.near = true
		arena.slam(a, a.pos + dir * 60.0, 98.0, 0.7, 15.0, 560.0)
		Kit.go(a, "sweep", 0.7)
		return
	m.near = false
	if m.plan.is_empty():
		m.plan = [["clods", "dive"], ["dive", "clods", "funnel", "dive"], ["dive", "dive", "funnel", "clods", "dive"]][int(m.stage) - 1].duplicate()
	match m.plan.pop_front():
		"clods":
			Kit.go(a, "clods", 0.6)
		"dive":
			a.under = true
			arena._ring(a.pos, 90.0, SAND)
			Game.sfx("hit", a.pos)
			if not m.has("told"):
				m.told = true
				Kit.tell(arena, "She comes up under you. Stand by a pillar!")
			Kit.go(a, "dive", 2.8)
		"funnel":
			m.snap = 0.9
			Kit.go(a, "funnel", 5.0)


static func dodge(me, boss, arena) -> Vector2:
	var m: Dictionary = boss.mind
	if m.state == "funnel" and me.pos.distance_to(boss.pos) < FUNNEL:
		return (me.pos - boss.pos).normalized() * 2.5
	if m.state == "dive":
		# Wait beside a pillar, then step away when the ground swells (that mark is a zone).
		var best := Vector2.INF
		for f in arena.map.features:
			if f.t == "rock" and f.get("pillar", false) and f.p.distance_to(me.pos) < best.distance_to(me.pos):
				best = f.p
		if best != Vector2.INF and best.distance_to(me.pos) > 85.0:
			return (best - me.pos).normalized() * 2.5
	return Vector2.ZERO


static func draw_warning(c: CanvasItem, a) -> void:
	var m: Dictionary = a.mind
	if m.state == "funnel":
		# Rings of sand sliding inwards.
		var blobs = load("res://world.gd")
		for i in 6:
			blobs._blob(c, a.pos, FUNNEL * (1.0 - i * 0.15), Color(0.2, 0.12, 0.06, 0.16))
		for i in 7:
			var k := fposmod(i / 7.0 - a.anim * 0.45, 1.0)
			c.draw_arc(a.pos, FUNNEL * k, i, i + 5.2, 40, Color(SAND, 0.5 * k), 5.0)


static func draw(c: CanvasItem, a) -> void:
	var m: Dictionary = a.mind
	var pen := Kit.Pen.new(c, a, Color(0.2, 0.11, 0.06))
	var hide := Color(0.72, 0.53, 0.32)
	var pale := Color(0.88, 0.72, 0.48)
	pen.blobs._blob(c, a.pos + Vector2(0, 14), a.radius * 1.35, Color(0, 0, 0, 0.28))
	var walk: float = sin(a.anim * 12.0) * 5.0 if a.move != Vector2.ZERO else 0.0
	if Kit.has_art():
		_models(c, a, pen, walk)
		return
	for k in 3:
		pen.limbs([Vector2(14, -6 + k * 11), Vector2(38, -14 + k * 16 + walk * (1 - 2 * (k % 2))), Vector2(50, -26 + k * 28 - walk)], 5.0, hide.darkened(0.2))
	# A fat ridged bag of a body, bristling at the sides.
	for k in 4:
		pen.pair(Vector2(25 - k * 2, 4 + k * 12), Vector2(9, 3), 0.5, hide.darkened(0.35), 0.0)
	pen.part(Vector2(0, 20), Vector2(27, 33), 0.0, hide)
	for k in 4:
		pen.part(Vector2(0, 2 + k * 12), Vector2(23 - k * 3, 3), 0.0, hide.darkened(0.28), 0.0)
	pen.pair(Vector2(10, 14), Vector2(4, 5), 0.0, pale, 0.0)
	pen.part(Vector2(0, -16), Vector2(15, 11), 0.0, hide.lightened(0.08))
	pen.part(Vector2(0, -32), Vector2(18, 14), 0.0, pale)
	# The great sickle jaws: wide open before she bites or bursts up.
	var wide: bool = m.state in ["funnel", "clods", "sweep"]
	var out := 34.0 if wide else 21.0
	pen.limbs([Vector2(10, -40), Vector2(out, -58), Vector2(out * 0.8, -76), Vector2(4 if not wide else 14, -86)], 7.0, Color(0.4, 0.2, 0.1))
	for k in 2:
		pen.pair(Vector2(out * 0.75, -60 - k * 12), Vector2(5, 2.2), -0.5, Color(0.95, 0.85, 0.65), 0.0)
	pen.pair(Vector2(13, -35), Vector2(4.5, 4.5), 0.0, Color(1.0, 0.35, 0.15) if int(m.stage) == 3 else Color(0.15, 0.08, 0.05), 2.0)
	pen.done()
	if m.state in ["dazed", "tired"]:
		Kit.stars(c, a)


static func _models(c: CanvasItem, a, pen, walk: float) -> void:
	var light: Color = Kit.lit(pen.flash)
	for side in [1.0, -1.0]:
		for k in 3:
			Kit.art(c, "boss_antlion/leg%d" % k, pen.xf.translated_local(Vector2(0, walk * (1 - 2 * (k % 2)))), light, side)
	Kit.art(c, "boss_antlion/abdomen", pen.xf, light)
	Kit.art(c, "boss_antlion/thorax", pen.xf, light)
	# The jaws swing wide before she bites or bursts up.
	var wide: float = 0.32 if a.mind.state in ["funnel", "clods", "sweep"] else 0.0
	for side in [1.0, -1.0]:
		var mirror := Transform2D(Vector2(side, 0), Vector2(0, 1), Vector2.ZERO)
		Kit.art(c, "boss_antlion/jaw", pen.xf * mirror * Kit.swing(Vector2(10, -40), wide), light)
	Kit.art(c, "boss_antlion/head", pen.xf, light * Color(1.45, 0.7, 0.6) if int(a.mind.stage) == 3 else light)
	pen.done()
	if a.mind.state in ["dazed", "tired"]:
		Kit.stars(c, a)

