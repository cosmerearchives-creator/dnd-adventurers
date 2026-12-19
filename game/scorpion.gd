extends RefCounted
## The Magma Scorpion as the Cinderlands' boss (the Arena's is simpler, in brain.gd).
## Her tail stabs a marked spot. If it misses, it sticks in the ground and she is open.
## Her den floods in stages (the map feature `flood`, cinders.gd): the dry ground shrinks at 65% and 30%.

const Data = preload("res://data.gd")
const Kit = preload("res://bosskit.gd")

const SECOND := 0.65
const THIRD := 0.3
const REACH := 360.0   # how far the tail goes
const STAB := 62.0     # how wide it strikes
const STUCK := 2.8
const DRY := [Rect2(-900, -600, 1800, 1200), Rect2(-640, -410, 1280, 830), Rect2(-480, -330, 960, 670)]
const GLOW := Color(1.0, 0.55, 0.12)


static func begin(a, arena) -> void:
	a.mind = Kit.fresh("hunt", 1.0)
	arena.map.Cinders.flood(arena.map, DRY[0], 0.0)


static func struck(a, _arena) -> float:
	return Kit.OPEN if a.mind.state == "stuck" else 1.0


static func finish(a, arena) -> void:
	Kit.quiet(a, arena)
	arena.map.Cinders.flood(arena.map, DRY[0], 2.0)


static func think(a, arena, delta: float, t) -> void:
	var m: Dictionary = a.mind
	a.move = Vector2.ZERO
	a.windup = 0.0
	m.t -= delta
	if m.state != "stuck":
		var stage := Kit.new_stage(a, arena, t, SECOND, THIRD)
		if stage > 0:
			arena.map.Cinders.flood(arena.map, DRY[stage - 1], 3.0)
			Kit.tell(arena, "The den is flooding! Get to the middle!")
			for k in 2:
				var tick = arena._make_foe("imp")
				arena._place_sleeper(tick, a.pos + Vector2.from_angle(PI * k) * 80.0, 900.0)
				tick.awake = true
			Kit.go(a, "hunt", 1.6)
			return
	# The lava is no trouble to her, but the fight is on dry ground.
	var dry: Rect2 = DRY[int(m.stage) - 1].grow(-a.radius)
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
			a.move = dir if dist > 150.0 else Vector2.ZERO
			if not dry.has_point(a.pos):
				a.move = (dry.get_center() - a.pos).normalized()
			if m.t <= 0.0:
				_next(a, arena, t, dir, dist)
		"sting":
			a.windup = 0.3
			a.knock = Vector2.ZERO
			if m.t <= 0.0:
				var missed: bool = t == null or t.pos.distance_to(m.mark) > STAB + t.radius
				arena.shake = maxf(arena.shake, 6.0)
				if not missed:
					Kit.go(a, "hunt", 0.9)
				elif int(m.left) > 0 and t != null:
					m.left = int(m.left) - 1
					_stab(a, arena, t, 0.8)
				else:
					Kit.go(a, "stuck", STUCK)
					arena.say(a.pos, "STUCK", Color(1.0, 0.9, 0.5))
		"stuck":
			a.knock = Vector2.ZERO
			if m.t <= 0.0:
				arena._ring(m.mark, 50.0, GLOW)
				Kit.go(a, "hunt", 0.7)
		"spray":
			a.windup = 0.3
			if m.t <= 0.0:
				var count := 10 if int(m.stage) < 3 else 14
				for i in count:
					arena.spit(a, Vector2.from_angle(TAU * i / count + a.anim), 215.0, 8.0, 330.0)
					arena.shots[-1].color = GLOW
				Kit.go(a, "hunt", 1.0)
		"claws", "crack":
			a.windup = 0.3
			if m.t <= 0.0:
				Kit.go(a, "hunt", 0.9)


static func _stab(a, arena, t, wait: float) -> void:
	a.mind.mark = a.pos + (t.pos - a.pos).limit_length(REACH)
	a.facing = (t.pos - a.pos).normalized()
	arena.slam(a, a.mind.mark, STAB, wait, 14.0, 520.0)
	Kit.go(a, "sting", wait)


static func _next(a, arena, t, dir: Vector2, dist: float) -> void:
	var m: Dictionary = a.mind
	var stage := int(m.stage)
	if dist < 125.0 and not m.near:
		m.near = true
		arena.slam(a, a.pos, 140.0, 1.0, 14.0, 660.0)
		Kit.go(a, "claws", 0.95)
		return
	m.near = false
	if m.plan.is_empty():
		m.plan = [["sting", "spray", "sting"], ["sting", "crack", "sting", "spray"], ["sting", "crack", "sting", "spray", "crack"]][stage - 1].duplicate()
	var act: String = m.plan.pop_front()
	match act:
		"sting":
			if dist > REACH + 40.0:
				# Too far for the tail: she comes closer first.
				m.plan.push_front(act)
				m.t = 0.25
				return
			# Later she stabs again and again; only the last one can stick.
			m.left = stage - 1
			_stab(a, arena, t, [1.0, 0.95, 0.9][stage - 1])
		"crack":
			# The ground splits from her claws towards you.
			for i in 6:
				arena.slam(a, a.pos + dir * (110.0 + i * 95.0), 62.0, 0.75 + i * 0.13, 12.0, 380.0)
			Kit.go(a, "crack", 0.9)
		"spray":
			Kit.go(a, "spray", 0.7)


## Her marks are zones, which the computer keeps out of anyway; this keeps it off what floods.
static func dodge(me, boss, _arena) -> Vector2:
	var dry: Rect2 = DRY[int(boss.mind.stage) - 1].grow(-75.0)
	return (me.pos.clamp(dry.position, dry.end) - me.pos).limit_length(60.0) / 15.0


static func draw_warning(_c: CanvasItem, _a) -> void:
	pass


## Her body is the Arena scorpion's (bugs.gd). The stuck tail is drawn over it, reaching to its mark.
static func draw(c: CanvasItem, a) -> void:
	if a.mind.state != "stuck":
		return
	var blobs = load("res://world.gd")
	var root: Vector2 = a.pos - a.look * a.radius * 0.7
	var to: Vector2 = a.mind.mark
	var pull: float = sin(a.anim * 26.0) * 3.0
	for k in 2:
		for i in 11:
			var f := i / 10.0
			var at: Vector2 = root.lerp(to, f) - Vector2(0, sin(f * PI) * 70.0) + (to - root).normalized().orthogonal() * pull * sin(f * PI)
			blobs._blob(c, at, (15.0 - 7.0 * f) + 3.0 * (1 - k), Color(0.12, 0.05, 0.05) if k == 0 else Color(0.5, 0.2, 0.17).lightened(0.15 * f))
	blobs._blob(c, to, 16.0, Color(0.12, 0.05, 0.05))
	blobs._blob(c, to, 9.0, GLOW)
	Kit.stars(c, a)
