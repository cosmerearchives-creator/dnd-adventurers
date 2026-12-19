extends RefCounted
## The Lava Tide, the Cinderlands' landmark: a basin (map feature `tide`: p, r, period, phase) that
## lava fills from its lowest point outwards and leaves again. Ground raised above it stays dry.
## Like every cycle in maps.gd it warns first, then is live, then rests.

const WARN := 4.0    # the ground trembles
const RISE := 3.0    # the lava spreads to the rim
const HIGH := 8.0
const DRAIN := 3.0
const DRY := 0.6     # ground at least this high is never reached
const AHEAD := 60.0  # how close the lava comes before a monster notices; the slow ones are caught
const WARNING := "The ground trembles. The lava is rising!"
const STONES := 12   # round the rim, lit one by one as the next tide nears


## How far the lava reaches from the middle, `cyc` seconds into the cycle.
static func reach(f: Dictionary, cyc: float) -> float:
	if cyc < WARN:
		return 0.0
	cyc -= WARN
	if cyc < RISE:
		return f.r * cyc / RISE
	cyc -= RISE
	if cyc < HIGH:
		return f.r
	return f.r * maxf(0.0, 1.0 - (cyc - HIGH) / DRAIN)


static func _rising(cyc: float) -> bool:
	return cyc >= WARN and cyc < WARN + RISE


static func burns(map, f: Dictionary, p: Vector2, soon: bool) -> bool:
	var d: float = p.distance_to(f.p)
	if d >= f.r:
		return false
	var cyc: float = map._cycle(f)
	return d < reach(f, cyc) + (AHEAD if soon and _rising(cyc) else 0.0) and map.height(p) < DRY


## Is this low ground that is about to flood, or flooded? Computer players leave at the first tremor.
static func threatens(map, f: Dictionary, p: Vector2) -> bool:
	var cyc: float = map._cycle(f)
	return cyc < WARN + RISE + HIGH + DRAIN and p.distance_to(f.p) < f.r + 12.0 and map.height(p) < DRY


## The way to the nearest dry ground for a computer player caught in the basin: the rim, or up a ramp.
static func escape(map, a) -> Vector2:
	for f in map.here(a.pos):
		if f.t != "tide" or not threatens(map, f, a.pos):
			continue
		if map.time >= a.route_until:
			a.route_until = map.time + 0.2
			var out: Vector2 = a.pos - f.p
			var best: Vector2 = f.p + (out.normalized() if out != Vector2.ZERO else Vector2.DOWN) * (f.r + 60.0)
			var least: float = a.pos.distance_to(best)
			for g in map.features:
				if g.t != "ramp" or g.box.get_center().distance_to(f.p) > f.r:
					continue
				var long: float = absf(g.up.x) * g.box.size.x + absf(g.up.y) * g.box.size.y
				var foot: Vector2 = g.box.get_center() - g.up * long * 0.5
				var top: Vector2 = foot + g.up * (long + 50.0)
				var far: float = a.pos.distance_to(top) if map.height(a.pos) > 0.05 else a.pos.distance_to(foot) + long * 0.6
				if far < least:
					least = far
					best = top
			a.route_way = map.path_dir(a, best)
			if a.route_way == Vector2.ZERO:
				a.route_way = (best - a.pos).normalized()
		return a.route_way
	return Vector2.ZERO


## Says so when it starts, if you are near enough to care.
static func update(map, arena) -> void:
	for f in map.features:
		if f.t != "tide":
			continue
		var cyc: float = map._cycle(f)
		if cyc >= WARN + RISE:
			f.erase("told")
		elif not f.has("told") and arena.me != null and arena.me.pos.distance_to(f.p) < f.r + 220.0:
			f.told = true
			arena.banner = WARNING
			arena.banner_t = 3.0
			Game.sfx("boom", f.p)
		if cyc < WARN and arena.me != null and arena.me.pos.distance_to(f.p) < f.r + 220.0:
			arena.shake = maxf(arena.shake, 2.5)


# ---------------------------------------------------------------- drawing

## The bowl and whatever lava is in it. Drawn before the raised ground, which stands out of it.
static func draw(c: CanvasItem, map, f: Dictionary) -> void:
	var blobs = load("res://world.gd")
	var cyc: float = map._cycle(f)
	blobs._blob(c, f.p, f.r + 34.0, Color(0.17, 0.11, 0.11))
	for i in 4:
		blobs._blob(c, f.p, f.r * (1.0 - i * 0.24), Color(0.28, 0.2, 0.2).darkened(0.13 * i))
	# Old lava glows in cracks that run down to the middle, brightest just before it rises.
	var near: float = clampf(cyc / WARN, 0.0, 1.0) if cyc < WARN else 0.0
	var glow: float = 0.22 + near * (0.45 + 0.3 * sin(map.time * 14.0))
	for i in 9:
		var way := Vector2.from_angle(TAU * i / 9.0 + 0.35)
		var line := PackedVector2Array()
		for k in 6:
			line.append(f.p + way.rotated(0.16 * sin(k * 2.1 + i)) * f.r * (0.1 + 0.16 * k))
		c.draw_polyline(line, Color(1.0, 0.42, 0.1, glow), 3.0 + 3.0 * near)
	var wide: float = reach(f, cyc)
	if cyc < WARN:
		# It wells up where it is lowest, and the rim shows how far it will come.
		blobs._blob(c, f.p, 26.0 + 34.0 * near, Color(0.95, 0.4, 0.08, 0.35 + 0.5 * near))
		c.draw_arc(f.p, f.r, 0, TAU, 72, Color(1.0, 0.6, 0.2, 0.35 + 0.45 * near), 5.0, true)
	elif wide > 4.0:
		blobs._blob(c, f.p, wide + 6.0, Color(0.16, 0.09, 0.08))
		blobs._blob(c, f.p, wide + 2.0, Color(1.0, 0.72, 0.2))
		blobs._blob(c, f.p, wide - 3.0, Color(0.78, 0.22, 0.05))
		for i in 22:
			var at: Vector2 = Vector2.from_angle(i * 2.4 + map.time * 0.06) * wide * sqrt((i + 0.5) / 22.0) * 0.9
			var k := 0.5 + 0.5 * sin(map.time * 1.6 + i * 2.1)
			blobs._blob(c, f.p + at, (20.0 + 22.0 * k) * minf(1.0, wide / 200.0), Color(1.0, 0.52, 0.1, 0.7))
	# The rim stones: a clock you can read from anywhere in the basin.
	var rest: float = WARN + RISE + HIGH + DRAIN
	var lit: int = STONES if cyc < rest else int((cyc - rest) / (f.period - rest) * STONES)
	for i in STONES:
		var at: Vector2 = f.p + Vector2.from_angle(TAU * i / STONES - PI / 2.0) * (f.r + 20.0)
		blobs._blob(c, at + Vector2(0, 5), 16.0, Color(0, 0, 0, 0.35))
		blobs._blob(c, at, 15.0, Color(0.12, 0.09, 0.1))
		blobs._blob(c, at, 12.0, Color(1.0, 0.6, 0.18) if i < lit else Color(0.36, 0.31, 0.32))
		if i < lit:
			blobs._blob(c, at, 5.0, Color(1.0, 0.92, 0.6))


## Lava laps over the lower part of the ramps, just as far as it burns.
static func draw_over(c: CanvasItem, map, f: Dictionary) -> void:
	var wide: float = reach(f, map._cycle(f))
	if wide < 20.0:
		return
	for g in map.features:
		if g.t != "ramp" or g.box.get_center().distance_to(f.p) > f.r:
			continue
		var across := Vector2(absf(g.up.y) * g.box.size.x, absf(g.up.x) * g.box.size.y)
		var long: float = absf(g.up.x) * g.box.size.x + absf(g.up.y) * g.box.size.y
		var foot: Vector2 = g.box.get_center() - g.up * long * 0.5
		if foot.distance_to(f.p) > wide:
			continue
		var along: Vector2 = g.up * long * DRY
		c.draw_colored_polygon(PackedVector2Array([foot - across * 0.5, foot + across * 0.5, foot + across * 0.5 + along, foot - across * 0.5 + along]), Color(0.82, 0.26, 0.05, 0.9))
		c.draw_line(foot - across * 0.5 + along, foot + across * 0.5 + along, Color(1.0, 0.72, 0.2), 4.0)
