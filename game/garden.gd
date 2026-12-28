extends RefCounted
## The plants of the flower garden, as map features (see maps.gd). They eat anyone, you included.
##   flytrap  p, r   snaps shut a moment after a bug steps on it, bites and holds it
##   sundew   p, r   slows whoever is in it and catches shots that fly into it
##   pitcher  p, r   a cup with a slippery rim: foes that fall in are gone, you are spat out hurt
## Wild bugs walk over flytraps and sundews without a thought, so you can lead them there;
## nobody walks into a pitcher by choice, so that takes a shove.

const SNAP_AFTER := 0.68     # from your first step to the snap: a steady walk just gets across, whoever follows does not
const SNAP_FOE := 0.32       # when a foe sets it off: too quick for a running tick
const TRIGGER := 0.7         # how far in you must be to set it off, as a share of its size
const HOLD := 1.7            # how long it holds a foe
const HOLD_YOU := 1.0
const REST := 3.0            # before it opens again
const BITE := 24.0           # enough for a Cinder Tick
const BITE_YOU := 0.14       # of your full health
const SWALLOW_YOU := 0.15
const RIM := 34.0            # how wide the slippery rim of a pitcher is
const RIM_PULL := 75.0
const BURP := 1.5


static func is_plant(f: Dictionary) -> bool:
	return f.t == "flytrap" or f.t == "sundew" or f.t == "pitcher"


## Can a plant have this bug at all?
static func _edible(a) -> bool:
	return a.alive and not a.kind in ["errand", "egg", "mound", "dummy", "orchid", "falseflower", "emoth", "lacewing", "antlion", "emperor", "cicada"] and a.dodge_t <= 0.0 and a.reborn_t <= 0.0 and a.burrow_t <= 0.0


## Is a plant holding this bug right now?
static func holding(map, a) -> bool:
	for f in map.here(a.pos):
		if f.get("held", []).has(a):
			return true
	return false


static func update(map, delta: float, arena) -> void:
	for f in map.features:
		match f.t:
			"flytrap":
				_flytrap(map, f, arena)
			"pitcher":
				_pitcher(map, f, delta, arena)
			"sundew":
				for a in arena.actors:
					if _edible(a) and not a.boss() and a.pos.distance_to(f.p) < f.r and absf(a.level - map.height(f.p)) <= 0.5:
						a.slow_t = maxf(a.slow_t, 0.15)


## `snap` is when it will close, `open` when it lets go; `wait` (counted down by the map) is its rest.
static func _flytrap(map, f: Dictionary, arena) -> void:
	if f.get("bud", false):
		return
	if f.has("open"):
		for a in f.held:
			if a.alive:
				a.pos = a.pos.lerp(f.p, 0.2)
				a.knock = Vector2.ZERO
				a.rush_t = 0.0
		f.held = f.held.filter(func(a): return a.alive and not (a.team == 0 and map.time > f.let_go))
		if map.time >= f.open:
			f.erase("open")
			f.held = []
			f.wait = f.get("rest", REST)
			f.erase("rest")
		return
	if f.wait > 0.0:
		return
	var near: Array = arena.actors.filter(func(a): return _edible(a) and a.pos.distance_to(f.p) < f.r and absf(a.level - map.height(f.p)) <= 0.5)
	if not f.has("snap"):
		for a in near:
			if (a.team == 0 or a.awake) and a.pos.distance_to(f.p) < f.r * TRIGGER:
				f.snap = map.time + (SNAP_AFTER if a.team == 0 else SNAP_FOE)
				break
		return
	if map.time < f.snap:
		return
	f.erase("snap")
	f.open = map.time + (HOLD if not near.is_empty() else 0.5)
	f.let_go = map.time + HOLD_YOU
	f.held = near
	arena._ring(f.p, f.r, Color(0.95, 0.35, 0.4))
	Game.sfx("hit", f.p)
	for a in near.duplicate():
		a.rush_t = 0.0
		if a.team == 0:
			a.root_t = maxf(a.root_t, HOLD_YOU)
			arena.hit(a, a.max_hp * BITE_YOU * arena.ground(a), Vector2.ZERO, null)
		else:
			# A foe in the jaws can do nothing until it is let go.
			a.stun_t = maxf(a.stun_t, HOLD)
			arena.hit(a, BITE * arena.ground(a), Vector2.ZERO, null)


## Open, rested and waiting for someone?
static func ready(f: Dictionary) -> bool:
	return not f.get("bud", false) and not f.has("open") and f.wait <= 0.0


## Shuts on a boss that ran into it, for longer than it would hold anyone else.
static func hold_boss(map, f: Dictionary, a, seconds: float, rest: float, arena) -> void:
	f.erase("snap")
	f.open = map.time + seconds
	f.let_go = 0.0
	f.rest = rest
	f.held = [a]
	arena._ring(f.p, f.r + 20.0, Color(0.95, 0.35, 0.4))
	Game.sfx("boom", f.p)


static func _pitcher(map, f: Dictionary, delta: float, arena) -> void:
	for a in arena.actors:
		if not _edible(a) or a.rush_t > 0.0 or absf(a.level - map.height(f.p)) > 0.5:
			continue
		var gap: float = a.pos.distance_to(f.p)
		if gap > f.r + RIM:
			continue
		if not a.boss():
			a.pos = a.pos.move_toward(f.p, RIM_PULL * delta * (1.0 - a.resist * 0.5))
		if gap > f.r * 0.8 or f.wait > 0.0:
			continue
		f.wait = BURP
		arena._ring(f.p, f.r + 10.0, Color(0.7, 0.9, 0.35))
		if a.team == 1 and not a.boss():
			f.held = [a]
			arena.say(f.p, "SWALLOWED", Color(0.8, 1.0, 0.5))
			arena.dot(a, 100000.0, Color(0.7, 0.9, 0.35))
			f.held = []
		else:
			var out: Vector2 = (a.pos - f.p).normalized() if a.pos != f.p else Vector2.DOWN
			a.pos = map.safe_spot(f.p + out * (f.r + RIM + 45.0))
			a.placed = false
			a.knock = Vector2.ZERO
			arena.say(a.pos, "SPAT OUT", Color(0.8, 1.0, 0.5))
			arena.terrain(a, a.max_hp * SWALLOW_YOU, Color(0.7, 0.9, 0.35))


## Somewhere a computer player should not walk. Wild bugs only fear the pitcher.
static func danger(f: Dictionary, p: Vector2, clever: bool) -> bool:
	if f.t == "pitcher":
		return p.distance_to(f.p) < f.r + RIM
	if not clever:
		return false
	if f.t == "flytrap":
		return not f.get("bud", false) and (f.get("wait", 0.0) <= 0.0 or f.has("open")) and p.distance_to(f.p) < f.r + 8.0
	return f.t == "sundew" and p.distance_to(f.p) < f.r


# ---------------------------------------------------------------- drawing

static func _oval(c: CanvasItem, blobs, at: Vector2, size: Vector2, angle: float, color: Color) -> void:
	c.draw_set_transform_matrix(Transform2D(angle, size, 0.0, at))  # draw_set_transform would stretch it unturned
	blobs._blob(c, Vector2.ZERO, 1.0, color)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw(c: CanvasItem, f: Dictionary, t: float) -> void:
	var blobs = load("res://world.gd")
	match f.t:
		"flytrap":
			_draw_flytrap(c, blobs, f, t, false)
		"sundew":
			_draw_sundew(c, blobs, f, t)
		"pitcher":
			_draw_pitcher(c, blobs, f, t)


## The jaws, seen from above: two lobes that swing together. Shut ones are drawn over the bug inside.
static func _draw_flytrap(c: CanvasItem, blobs, f: Dictionary, t: float, over: bool) -> void:
	var p: Vector2 = f.p
	var r: float = f.r
	var shut: bool = f.has("open")
	if over and not shut:
		return
	var turn: float = p.x * 0.013 + p.y * 0.007
	var props = load("res://props.gd")
	if not over and props.has():
		# The five leaves are one picture; its middle sits a little above the plant's.
		var round_: float = turn + PI / 2.0
		props.put(c, "flytrap_leaves", p + Vector2(0, -r * 0.14).rotated(round_), Vector2(r * 2.85, 0), round_)
		if shut:
			return
	elif not over:
		for i in 5:
			var way := Vector2.from_angle(turn + TAU * i / 5.0)
			_oval(c, blobs, p + way * r * 0.95, Vector2(r * 0.55, r * 0.2), way.angle(), Color(0.13, 0.24, 0.1))
			_oval(c, blobs, p + way * r * 0.95, Vector2(r * 0.47, r * 0.13), way.angle(), Color(0.3, 0.5, 0.2))
		if shut:
			return
	# 0 wide open, 1 shut.
	var k := 0.0
	if shut:
		k = 1.0
	elif f.has("snap"):
		k = 0.12 + 0.06 * sin(t * 45.0)
	elif f.get("wait", 0.0) > 0.0:
		k = clampf(f.wait / REST, 0.0, 1.0) * 0.8
	if f.get("bud", false):
		k = 0.85
	var asleep: bool = not shut and (f.get("wait", 0.0) > 0.0 or f.get("bud", false))
	var alpha := 0.86 if over else 1.0
	if props.has():
		var light := Color(0.65, 0.6, 0.6, alpha) if asleep else Color(1, 1, 1, alpha)
		for side in [-1.0, 1.0]:
			var out: Vector2 = Vector2.from_angle(turn) * side
			var lobe: float = r * lerpf(1.12, 0.68, k)
			# Shut, each lobe turns its teeth in across the other.
			var teeth_way: float = -1.0 if shut else 1.0
			var at: Vector2 = p + out * (r * lerpf(0.46, 0.24, k) + teeth_way * lobe * 0.15)
			props.put(c, "flytrap_jaw", at, Vector2(side * teeth_way * lobe * 1.3, r * 1.9), turn, light)
		if f.has("snap"):
			c.draw_arc(p, r + 8.0, 0, TAU, 36, Color(1.0, 0.45, 0.35, 0.9), 4.0, true)
		return
	var teeth := PackedVector2Array()
	for side in [-1.0, 1.0]:
		var out: Vector2 = Vector2.from_angle(turn) * side
		var mid: Vector2 = p + out * r * lerpf(0.46, 0.24, k)
		var size := Vector2(r * lerpf(0.56, 0.34, k), r * 0.92)
		_oval(c, blobs, mid, size + Vector2(4, 4), turn, Color(0.1, 0.17, 0.07, alpha))
		_oval(c, blobs, mid, size, turn, Color(0.42, 0.66, 0.26, alpha))
		if k < 0.9:
			_oval(c, blobs, mid - out * r * 0.04, size * Vector2(0.78, 0.84), turn, Color(0.5, 0.3, 0.3) if asleep else Color(0.86, 0.24, 0.32))
			_oval(c, blobs, mid - out * r * 0.12, size * Vector2(0.45, 0.6), turn, Color(0.58, 0.38, 0.36) if asleep else Color(1.0, 0.48, 0.5))
		for i in 7:
			var along := Vector2.from_angle(turn + PI / 2.0) * r * (i - 3) * 0.25
			var bow: float = sqrt(maxf(0.0, 1.0 - pow((i - 3) * 0.27, 2.0)))
			var root: Vector2 = mid + along + out * size.x * bow * (1.0 if not shut else -0.5)
			teeth.append(root)
			teeth.append(root + out * r * (0.24 if not shut else -0.34))
	c.draw_multiline(teeth, Color(0.93, 0.95, 0.7, alpha), 3.0)
	if f.has("snap"):
		c.draw_arc(p, r + 8.0, 0, TAU, 36, Color(1.0, 0.45, 0.35, 0.9), 4.0, true)


static func _draw_sundew(c: CanvasItem, blobs, f: Dictionary, t: float) -> void:
	var p: Vector2 = f.p
	var r: float = f.r
	blobs._blob(c, p, r, Color(0.5, 0.2, 0.28, 0.4))
	var props = load("res://props.gd")
	if props.has():
		for i in 22:
			var long: float = r * (0.5 + 0.48 * fposmod(i * 0.618, 1.0))
			var way := Vector2.from_angle(TAU * i / 22.0 + 0.06 * sin(t * 1.6 + i))
			props.put(c, "sundew_stalk", p + way * (r * 0.15 + long) * 0.5, Vector2(0, long - r * 0.15 + 7.0), way.angle() + PI / 2.0)
		props.put(c, "sundew_pad", p, Vector2(r * 0.66, 0))
		return
	var stalks := PackedVector2Array()
	var drops: Array = []
	for i in 22:
		var reach: float = r * (0.5 + 0.48 * fposmod(i * 0.618, 1.0))
		var way := Vector2.from_angle(TAU * i / 22.0 + 0.06 * sin(t * 1.6 + i))
		stalks.append(p + way * r * 0.15)
		stalks.append(p + way * reach)
		drops.append(p + way * reach)
	c.draw_multiline(stalks, Color(0.78, 0.26, 0.34), 4.0)
	blobs._blob(c, p, r * 0.3, Color(0.2, 0.26, 0.1))
	blobs._blob(c, p, r * 0.26, Color(0.6, 0.68, 0.28))
	for i in drops.size():
		blobs._blob(c, drops[i], 6.5, Color(1.0, 0.62, 0.5, 0.75))
		blobs._blob(c, drops[i] + Vector2(-1.5, -1.5), 2.6, Color(1, 1, 0.95, 0.6 + 0.35 * sin(t * 3.0 + i)))


static func _draw_pitcher(c: CanvasItem, blobs, f: Dictionary, t: float) -> void:
	var p: Vector2 = f.p
	var r: float = f.r
	blobs._blob(c, p, r + RIM, Color(0.75, 0.95, 0.4, 0.16))
	c.draw_arc(p, r + RIM, 0, TAU, 40, Color(0.8, 1.0, 0.45, 0.35), 2.0, true)
	var props = load("res://props.gd")
	if props.has():
		props.put(c, "pitcher_lid", p + Vector2(0, -r * 1.02), Vector2(r * 1.44, r * 0.95))
		props.put(c, "pitcher_cup", p, Vector2((r + 5.0) * 2.0, 0))
		_bubbles(c, blobs, f, t)
		return
	# The lid leans back behind the mouth.
	_oval(c, blobs, p + Vector2(0, -r * 1.02), Vector2(r * 0.72, r * 0.46), 0.0, Color(0.16, 0.1, 0.1))
	_oval(c, blobs, p + Vector2(0, -r * 1.02), Vector2(r * 0.65, r * 0.39), 0.0, Color(0.5, 0.62, 0.26))
	blobs._blob(c, p, r + 5.0, Color(0.16, 0.07, 0.1))
	blobs._blob(c, p, r + 1.0, Color(0.66, 0.22, 0.34))
	var ribs := PackedVector2Array()
	for i in 18:
		var way := Vector2.from_angle(TAU * i / 18.0)
		ribs.append(p + way * r * 0.74)
		ribs.append(p + way * (r - 1.0))
	c.draw_multiline(ribs, Color(0.92, 0.5, 0.5), 3.0)
	blobs._blob(c, p, r * 0.74, Color(0.07, 0.04, 0.05))
	blobs._blob(c, p + Vector2(0, 4), r * 0.6, Color(0.42, 0.55, 0.14))
	_bubbles(c, blobs, f, t)


static func _bubbles(c: CanvasItem, blobs, f: Dictionary, t: float) -> void:
	var p: Vector2 = f.p
	var r: float = f.r
	var gulp: float = clampf(f.get("wait", 0.0) / BURP, 0.0, 1.0)
	for i in 3:
		var way := Vector2.from_angle(i * 2.1 + t * 0.7)
		blobs._blob(c, p + Vector2(0, 4) + way * r * 0.3, 4.0 + 7.0 * gulp + 1.5 * sin(t * 3.0 + i), Color(0.75, 0.88, 0.35, 0.8))


## Shut jaws go over the bugs in them.
static func draw_over(c: CanvasItem, f: Dictionary, t: float) -> void:
	if f.t == "flytrap" and f.has("open"):
		_draw_flytrap(c, load("res://world.gd"), f, t, true)


## The great flower in the middle: a hungry mouth that opens a little more with every meal.
static func draw_flower(c: CanvasItem, p: Vector2, used: bool, fed: int, need: int, t: float) -> void:
	var blobs = load("res://world.gd")
	var full: float = 1.0 if used else float(fed) / need
	var breath := 1.0 + 0.03 * sin(t * 1.8)
	blobs._blob(c, p + Vector2(0, 12), 96.0, Color(0, 0, 0, 0.25))
	var props = load("res://props.gd")
	for ring in 2:
		var count: int = 9 - ring * 2
		for i in count:
			var way := Vector2.from_angle(TAU * i / count + ring * 0.35 + 0.03 * sin(t + i))
			var reach: float = (64.0 - ring * 22.0) * lerpf(0.72, 1.12, full) * breath
			var size := Vector2(46.0 - ring * 8.0, 25.0 - ring * 3.0)
			if props.has():
				var dim := Color.WHITE.darkened(0.28 * (1.0 - full))
				props.put(c, "great_flower_outer_petal" if ring == 0 else "great_flower_inner_petal", p + way * reach, Vector2(size.y * 2.3, size.x * 2.2), way.angle() + PI / 2.0, dim)
				continue
			_oval(c, blobs, p + way * reach, size + Vector2(4, 4), way.angle(), Color(0.2, 0.05, 0.12))
			_oval(c, blobs, p + way * reach, size, way.angle(), (Color(0.95, 0.5, 0.68) if ring == 0 else Color(1.0, 0.7, 0.8)).darkened(0.28 * (1.0 - full)))
	if used and props.has():
		props.put(c, "false_flower_centre", p, Vector2(70, 0))
		return
	if used:
		blobs._blob(c, p, 34.0, Color(0.75, 0.45, 0.1))
		blobs._blob(c, p, 29.0, Color(1.0, 0.82, 0.35))
		return
	var gape: float = 27.0 + 5.0 * sin(t * 2.2)
	if props.has():
		props.put(c, "great_flower_mouth", p, Vector2((gape + 8.0) * 2.0, 0))
	else:
		blobs._blob(c, p, gape + 7.0, Color(0.55, 0.1, 0.2))
		blobs._blob(c, p, gape, Color(0.08, 0.02, 0.05))
	var teeth := PackedVector2Array()
	for i in 14:
		var way := Vector2.from_angle(TAU * i / 14.0)
		teeth.append(p + way * (gape + 3.0))
		teeth.append(p + way * (gape - 10.0))
	if not props.has():
		c.draw_multiline(teeth, Color(1.0, 0.96, 0.8), 4.0)
	# One bud for every meal it wants.
	for i in need:
		var at: Vector2 = p + Vector2((i - (need - 1) / 2.0) * 34.0, 118.0)
		blobs._blob(c, at, 13.0, Color(0.1, 0.05, 0.08))
		blobs._blob(c, at, 9.5, Color(1.0, 0.55, 0.75) if i < fed else Color(0.35, 0.3, 0.32))
