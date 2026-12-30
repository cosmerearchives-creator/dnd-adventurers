extends RefCounted
## Ground that matters: how high it lies, and how an ability travels over it (its `travel` in data.gd).
## Only maps with `hills` set use any of this; for now that is the Practice Range's test ground.
## Heights are in metres, like the 3D view's; places are in map units, like everything else.

const S := 0.02        # metres to a map unit
const BODY := 0.36     # how high a shot leaves the ground
const TALL := 0.42     # how far above or below its middle a bug can still be hit
const RADIUS := 700.0  # the test ground

# The test ground: a ridge to take cover behind, a round hill to roll off, a hollow for things to settle in.
const RIDGE_A := Vector2(-210, 0)
const RIDGE_B := Vector2(210, 0)
const HILL := Vector2(440, 60)
const HOLLOW := Vector2(-440, 90)
const START := Vector2(0, 260)
const DUMMIES := [Vector2(0, -170), Vector2(440, 60), Vector2(-440, 90), Vector2(260, 300)]


static func height(p: Vector2) -> float:
	var ridge := p.distance_to(Geometry2D.get_closest_point_to_segment(p, RIDGE_A, RIDGE_B)) / 70.0
	var hill := p.distance_to(HILL) / 160.0
	var hollow := p.distance_to(HOLLOW) / 150.0
	return 1.15 * exp(-ridge * ridge) + 1.7 * exp(-hill * hill) - 0.8 * exp(-hollow * hollow)


## The way uphill: metres of rise for each map unit walked.
static func slope(p: Vector2) -> Vector2:
	return Vector2(height(p + Vector2(8, 0)) - height(p - Vector2(8, 0)), height(p + Vector2(0, 8)) - height(p - Vector2(0, 8))) / 16.0


## Whether nothing stands between two points in the air.
static func clear(from: Vector2, z0: float, to: Vector2, z1: float) -> bool:
	for i in range(1, 16):
		var k := i / 16.0
		if height(from.lerp(to, k)) > lerpf(z0, z1, k):
			return false
	return true


## The foe a shot would naturally go for: the nearest one close to straight ahead.
static func _ahead(arena, a, dir: Vector2, reach: float, half: float, seen: bool):
	var best = null
	for o in arena.actors:
		if not o.alive or o.team == a.team:
			continue
		var to: Vector2 = o.pos - a.pos
		if to.length() > reach or absf(dir.angle_to(to)) > half:
			continue
		if seen and not clear(a.pos, height(a.pos) + BODY, o.pos, height(o.pos) + BODY):
			continue
		if best == null or to.length() < a.pos.distance_to(best.pos):
			best = o
	return best


## Sets a new shot on its way. Aiming is unchanged: only the path over the ground differs.
static func launch(arena, p: Dictionary, a, ab: Dictionary, dir: Vector2) -> void:
	p["travel"] = ab.travel
	p["z"] = height(p.pos) + BODY
	match ab.travel:
		"flat":
			# Leaves along the slope underfoot, and leans a little toward a foe in plain sight.
			var climb := clampf((height(a.pos + dir * 30.0) - height(a.pos - dir * 30.0)) / 60.0, -0.008, 0.008)
			var prey = _ahead(arena, a, dir, ab.range, 0.21, true)
			if prey != null:
				climb = clampf((height(prey.pos) + BODY - p.z) / maxf(40.0, p.pos.distance_to(prey.pos)), -0.012, 0.012)
			p["climb"] = climb
		"lob":
			var prey = _ahead(arena, a, dir, ab.range, 0.26, false)
			var far: float = ab.range if prey == null else clampf(a.pos.distance_to(prey.pos) - a.radius - ab.r, 90.0, ab.range)
			p["far"] = far
			p["flown"] = 0.0
			p["z0"] = p.z
			p["z1"] = height(p.pos + dir * far) + 0.15
			p.life = far / ab.speed + 0.3
		"roll":
			p["pace"] = float(ab.speed)
			p["base"] = {"speed": float(ab.speed), "lo": p.lo, "hi": p.hi, "kb": p.kb}
			p["way"] = dir
			p.life = 3.4
			p.z = height(p.pos) + p.r * S


## One tick of a shot's path, after it has moved. False once the ground has stopped it.
static func fly(p: Dictionary, delta: float) -> bool:
	var ground := height(p.pos)
	match p.travel:
		"flat":
			p.z += p.climb * p.vel.length() * delta
			return p.z > ground
		"lob":
			p.flown += p.vel.length() * delta
			var k := minf(p.flown / p.far, 1.0)
			p.z = lerpf(p.z0, p.z1, k) + p.far * S * 0.24 * 4.0 * k * (1.0 - k)
			if k >= 1.0:
				p["landed"] = true
				p.z = ground + BODY
			return p.z > ground
		"roll":
			# Gravity along the slope: it gathers pace downhill, and stalls and comes back uphill.
			var way: Vector2 = p.way
			p.pace = clampf(p.pace - slope(p.pos).dot(way) / S * 620.0 * delta, -560.0, 560.0)
			p.vel = way * p.pace
			var force := clampf(absf(p.pace) / p.base.speed, 0.5, 1.6)
			p.lo = p.base.lo * force
			p.hi = p.base.hi * force
			p.kb = p.base.kb * force
			p.z = ground + p.r * S
		_:
			p.z = ground + BODY
	return true


## Whether a shot passes through where a bug stands, not over or under it.
static func meets(p: Dictionary, o) -> bool:
	if not p.has("travel") or p.travel == "wave":
		return true
	return absf(p.z - (height(o.pos) + BODY)) <= TALL + p.r * S * 0.5


## Heavy vapour and water creep downhill until the ground levels out.
static func settle(z: Dictionary, delta: float) -> void:
	var up := slope(z.pos) / S
	if up.length() > 0.04:
		z.pos -= up.normalized() * minf(up.length() * 2.5, 1.0) * 150.0 * delta


## The height field for the 3D ground, one sample to every 20 map units, centred on the middle.
static func field() -> ImageTexture:
	var image := Image.create(121, 121, false, Image.FORMAT_RF)
	for y in 121:
		for x in 121:
			image.set_pixel(x, y, Color(height(Vector2(x - 60, y - 60) * 20.0), 0, 0))
	return ImageTexture.create_from_image(image)
