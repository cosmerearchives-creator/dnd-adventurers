extends Control
## The title screen's backdrop, drawn in code. Two layers: the still scenery (caves, lava glow,
## glowing mushrooms, crystals, rocks; painted once) and the living one (rising embers, drifting
## wind, fireflies and a parade of bugs along the ground).
##
## Besides the five playable bugs and the wild ones, the parade has an ant, a wasp and a crab:
## creatures we may add later. They are drawn here, not in bugs.gd, until they are real.

const Data = preload("res://data.gd")
const Bugs = preload("res://bugs.gd")

const INK := Color(0.08, 0.04, 0.05)

var live := false
var time := 0.0
var kits := {}
var walkers: Array = []   # [kind, lane, speed, direction, offset]
var fliers: Array = []    # [kind, height, speed, direction, offset]


func _init(is_live: bool = false) -> void:
	live = is_live
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if live:
		for el in Data.ELEMENT_ORDER:
			kits[el] = Data.kit(el)
		# Bugs are drawn from above, so they all walk the same way; the side-on ones may go back.
		walkers = [["beetle", 0, 46.0, 1, 0.0], ["ant", 1, 38.0, -1, 300.0], ["spider", 0, 40.0, 1, 620.0],
			["imp", 1, 55.0, 1, 900.0], ["earth", 0, 34.0, 1, 1250.0], ["crab", 1, 30.0, -1, 120.0],
			["grass", 0, 44.0, 1, 1700.0], ["warden", 0, 26.0, 1, 1000.0], ["brute", 1, 36.0, 1, 520.0],
			["spitter", 1, 42.0, 1, 760.0], ["air", 0, 48.0, 1, 1400.0], ["ant", 0, 50.0, -1, 1900.0]]
		fliers = [["wasp", 150.0, 70.0, 1, 0.0], ["wasp", 300.0, 55.0, -1, 500.0], ["firefly", 380.0, 60.0, 1, 700.0], ["fire", 260.0, 48.0, -1, 1200.0], ["plasma", 340.0, 62.0, 1, 1500.0], ["air", 230.0, 40.0, 1, 900.0]]
	else:
		resized.connect(queue_redraw)


func _process(delta: float) -> void:
	if live:
		time += delta
		queue_redraw()


func _draw() -> void:
	if live:
		_draw_life()
	else:
		_draw_scenery()


# ---------------------------------------------------------------- still scenery

func _poly(points: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(points, color)


func _ell(c: Vector2, rx: float, ry: float, color: Color, count: int = 16) -> void:
	var pts := PackedVector2Array()
	for i in count:
		pts.append(c + Vector2(cos(TAU * i / count) * rx, sin(TAU * i / count) * ry))
	draw_colored_polygon(pts, color)


func _draw_scenery() -> void:
	var w := size.x
	var h := size.y
	# Sky: black-violet above, a furnace glow below.
	var sky := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
	draw_polygon(sky, PackedColorArray([Color(0.05, 0.03, 0.09), Color(0.05, 0.03, 0.09), Color(0.36, 0.11, 0.07), Color(0.36, 0.11, 0.07)]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Far and near ranges of rock, each a darker, closer layer.
	for layer in 3:
		var base: float = h * (0.64 + 0.07 * layer)
		var shade := Color(0.16, 0.08, 0.16).lerp(Color(0.05, 0.03, 0.06), layer / 2.0)
		var pts := PackedVector2Array([Vector2(0, h), Vector2(0, base)])
		var x := 0.0
		while x < w + 80.0:
			x += rng.randf_range(50.0, 110.0)
			pts.append(Vector2(x, base - rng.randf_range(20.0, 120.0 - layer * 25.0)))
			x += rng.randf_range(30.0, 80.0)
			pts.append(Vector2(x, base + rng.randf_range(-10.0, 18.0)))
		pts.append(Vector2(w + 90.0, h))
		_poly(pts, shade)
	# The lava lake and its glow at the foot of the screen.
	for i in 7:
		_ell(Vector2(w / 2.0, h + 10.0), w * (0.62 - i * 0.07), 90.0 - i * 10.0, Color(1.0, 0.35 + i * 0.07, 0.08, 0.1 + i * 0.03), 40)
	# Stalactites across the top, longer at the sides.
	for i in 26:
		var sx: float = w * (i + rng.randf_range(0.0, 0.8)) / 26.0
		var len: float = rng.randf_range(34.0, 110.0) * (1.0 + 0.7 * absf(sx / w - 0.5))
		var half: float = rng.randf_range(12.0, 30.0)
		_poly(PackedVector2Array([Vector2(sx - half, -4), Vector2(sx + half, -4), Vector2(sx + half * 0.15, len)]), Color(0.1, 0.06, 0.1))
		_poly(PackedVector2Array([Vector2(sx - half * 0.2, -4), Vector2(sx + half, -4), Vector2(sx + half * 0.15, len)]), Color(0.16, 0.09, 0.14))
	# Hanging vines at the corners (Bloom).
	for side in [0.0, 1.0]:
		for i in 6:
			var vx: float = w * side + (-1.0 if side > 0.5 else 1.0) * (20.0 + i * 26.0)
			var vlen: float = 90.0 + rng.randf_range(0.0, 110.0)
			for k in 12:
				var f: float = float(k) / 12.0
				draw_circle(Vector2(vx + sin(f * 5.0 + i) * 8.0, f * vlen), 4.0 - f * 2.0, Color(0.2, 0.5, 0.2).darkened(0.35 * (1.0 - f)))
			draw_circle(Vector2(vx, vlen), 6.0, Color(0.75, 0.9, 0.35, 0.9))
	# The ground, with rocks (Burrow), tufts (Bloom), crystals (Static) and glowing mushrooms.
	var ground: float = h - 90.0
	_poly(PackedVector2Array([Vector2(0, h), Vector2(0, ground), Vector2(w, ground - 6.0), Vector2(w, h)]), Color(0.12, 0.07, 0.07))
	draw_line(Vector2(0, ground), Vector2(w, ground - 6.0), Color(0.45, 0.25, 0.12), 4.0)
	for i in 22:
		var rx: float = rng.randf_range(0.0, w)
		var rr: float = rng.randf_range(8.0, 26.0)
		var ry: float = ground + rng.randf_range(4.0, 40.0)
		_ell(Vector2(rx, ry + 3.0), rr, rr * 0.7, Color(0, 0, 0, 0.3))
		_ell(Vector2(rx, ry), rr, rr * 0.7, Color(0.34, 0.27, 0.22))
		_ell(Vector2(rx - rr * 0.25, ry - rr * 0.2), rr * 0.5, rr * 0.35, Color(0.5, 0.42, 0.34))
	for i in 40:
		var gx: float = rng.randf_range(0.0, w)
		var gy: float = ground + rng.randf_range(6.0, 44.0)
		for k in 3:
			draw_line(Vector2(gx + k * 4, gy), Vector2(gx + k * 4 + (k - 1) * 5, gy - rng.randf_range(10.0, 22.0)), Color(0.25, 0.55, 0.22), 2.5, true)
	for side in [0.0, 1.0]:
		# crystals
		var cx: float = w * side + (-1.0 if side > 0.5 else 1.0) * 120.0
		for k in 5:
			var ang: float = -PI / 2.0 + (k - 2) * 0.28
			var len: float = 42.0 + (3 - absi(k - 2)) * 22.0
			var base_pt := Vector2(cx + (k - 2) * 15.0, ground + 28.0)
			var tip: Vector2 = base_pt + Vector2.from_angle(ang) * len
			var side_v: Vector2 = Vector2.from_angle(ang).orthogonal() * 9.0
			_poly(PackedVector2Array([base_pt - side_v, base_pt + side_v, tip]), Color(0.35, 0.5, 0.95))
			_poly(PackedVector2Array([base_pt, base_pt + side_v, tip]), Color(0.6, 0.78, 1.0))
		# glowing mushrooms
		var mx: float = w * side + (-1.0 if side > 0.5 else 1.0) * 260.0
		for k in 3:
			var at := Vector2(mx + k * 34.0 * (-1.0 if side > 0.5 else 1.0), ground + 34.0 - k * 5.0)
			var cap: float = 16.0 + k * 4.0
			draw_circle(at, cap * 2.2, Color(0.5, 1.0, 0.7, 0.07))
			draw_line(at, at + Vector2(0, 16), Color(0.85, 0.85, 0.7), 5.0)
			_ell(at, cap, cap * 0.6, Color(0.3, 0.85, 0.65))
			for dot in 3:
				draw_circle(at + Vector2((dot - 1) * cap * 0.5, -cap * 0.15), 2.5, Color(0.9, 1.0, 0.9))


# ---------------------------------------------------------------- living layer

func _draw_life() -> void:
	var w := size.x
	var h := size.y
	# Wind (Gale): slow arcs sliding across the middle of the screen.
	for i in 6:
		var y: float = h * (0.3 + 0.07 * i)
		var x: float = fposmod(time * (30.0 + i * 9.0) + i * 211.0, w + 300.0) - 150.0
		draw_arc(Vector2(x, y), 60.0 + i * 8.0, -0.9, 0.9, 12, Color(0.75, 0.95, 1.0, 0.08), 3.0, true)
		draw_line(Vector2(x - 60.0, y), Vector2(x + 90.0, y), Color(0.75, 0.95, 1.0, 0.07), 2.0, true)
	# Embers rising off the lava (Ember).
	for i in 48:
		var seed_x: float = fposmod(i * 197.3, w)
		var rise: float = fposmod(time * (14.0 + (i % 7) * 6.0) + i * 53.0, h)
		var p := Vector2(seed_x + sin(time * 0.8 + i) * 18.0, h - rise)
		var life: float = 1.0 - rise / h
		draw_circle(p, 1.5 + (i % 3), Color(1.0, 0.55 + 0.3 * life, 0.15, 0.2 + 0.55 * life))
	# Fireflies and spores (Bloom).
	for i in 18:
		var p := Vector2(fposmod(i * 311.7 + sin(time * 0.4 + i) * 40.0, w), h * 0.45 + sin(time * 0.7 + i * 1.7) * h * 0.2 + (i % 5) * 20.0)
		var glow: float = 0.5 + 0.5 * sin(time * 2.0 + i)
		draw_circle(p, 6.0, Color(0.85, 1.0, 0.4, 0.1 * glow))
		draw_circle(p, 2.0, Color(0.95, 1.0, 0.6, 0.4 + 0.5 * glow))
	# Static: a bolt now and then between the crystals.
	var flash: float = fposmod(time, 3.4)
	if flash < 0.18:
		for side in [0.0, 1.0]:
			var cx: float = w * side + (-1.0 if side > 0.5 else 1.0) * 120.0
			var from := Vector2(cx, h - 150.0)
			var pts := PackedVector2Array([from])
			for k in 5:
				pts.append(from + Vector2((k + 1) * (28.0 if side < 0.5 else -28.0) + sin(k * 7.0 + time * 50.0) * 10.0, -k * 18.0 + cos(k * 5.0) * 12.0))
			draw_polyline(pts, Color(0.8, 0.9, 1.0, 0.9), 3.0, true)
	# Things that fly.
	for f in fliers:
		var x: float = _across(f[2], f[3], f[4], w)
		var y: float = f[1] + sin(time * 1.6 + f[4]) * 28.0
		var face: float = 0.0 if f[3] > 0 else PI
		_creature(f[0], Vector2(x, y), face, 0.9)
	# Things that walk, back lane first.
	var ground: float = h - 90.0
	for lane in [1, 0]:
		for walker in walkers:
			if walker[1] != lane:
				continue
			var x: float = _across(walker[2], walker[3], walker[4], w)
			var y: float = ground + (18.0 if lane == 1 else 46.0) + sin(time * 6.0 + walker[4]) * 1.2
			var face: float = 0.0 if walker[3] > 0 else PI
			draw_circle(Vector2(x, y + 14.0), 16.0, Color(0, 0, 0, 0.25))
			_creature(walker[0], Vector2(x, y), face, 0.72 if lane == 1 else 0.95)


func _across(speed: float, direction: int, offset: float, w: float) -> float:
	var run: float = fposmod(offset + time * speed, w + 240.0)
	return run - 120.0 if direction > 0 else w + 120.0 - run


func _creature(kind: String, at: Vector2, face: float, scale_: float) -> void:
	if Data.ELEMENT_ORDER.has(kind):
		Bugs.draw(self, Bugs.build(kits[kind], kind), at, face, scale_ * 0.85, Data.element_color(kind), time * 8.0)
	elif Bugs.MONSTER_COLORS.has(kind):
		Bugs.draw_monster(self, kind, at, face, 19.0 * scale_ * (1.4 if kind == "warden" else 1.0), Bugs.MONSTER_COLORS[kind], time * 8.0, false, false)
	else:
		var dir: float = 1.0 if cos(face) > 0.0 else -1.0
		draw_set_transform(at, 0.0, Vector2(dir * scale_, scale_))
		match kind:
			"ant":
				_ant()
			"wasp":
				_wasp()
			"crab":
				_crab()
		draw_set_transform_matrix(Transform2D.IDENTITY)


## Soft-edged shape: a dark outline, then the colour.
func _part(c: Vector2, rx: float, ry: float, color: Color) -> void:
	_ell(c, rx + 2.2, ry + 2.2, INK, 12)
	_ell(c, rx, ry, color, 12)
	_ell(c + Vector2(-rx * 0.2, -ry * 0.3), rx * 0.45, ry * 0.35, color.lightened(0.25), 8)


func _ant() -> void:
	var body := Color(0.6, 0.16, 0.1)
	for i in 3:
		var swing: float = sin(time * 11.0 + i * 2.1) * 5.0
		for s in [-1.0, 1.0]:
			draw_line(Vector2(-2.0 + i * 6.0, 0), Vector2(-2.0 + i * 6.0 + swing * s, 11.0 * s), INK, 3.2, true)
	_part(Vector2(-17, 0), 11.0, 8.0, body)
	_part(Vector2(-1, 0), 7.0, 5.5, body.lightened(0.1))
	_part(Vector2(12, 0), 6.5, 6.0, body.lightened(0.05))
	for s in [-1.0, 1.0]:
		draw_line(Vector2(16, 2.0 * s), Vector2(24, 8.0 * s + sin(time * 6.0) * 2.0), INK, 2.4, true)
		draw_circle(Vector2(14, 3.5 * s), 1.6, Color.WHITE)


func _wasp() -> void:
	var flap: float = absf(sin(time * 34.0))
	for s in [-1.0, 1.0]:
		_ell(Vector2(-2, 8.0 * s), 12.0, 3.0 + 7.0 * flap, Color(0.85, 0.95, 1.0, 0.45), 12)
	_part(Vector2(-14, 0), 11.0, 6.0, Color(0.95, 0.75, 0.15))
	for k in 2:
		draw_rect(Rect2(-20 + k * 8, -6, 3.5, 12), INK)
	draw_line(Vector2(-25, 0), Vector2(-32, 3), INK, 3.0, true)
	_part(Vector2(0, 0), 7.0, 5.5, Color(0.18, 0.12, 0.1))
	_part(Vector2(10, 0), 6.0, 5.5, Color(0.95, 0.55, 0.15))
	draw_circle(Vector2(12, -3), 2.0, Color.WHITE)
	draw_circle(Vector2(12, 3), 2.0, Color.WHITE)
	for s in [-1.0, 1.0]:
		draw_line(Vector2(14, 2.0 * s), Vector2(22, 7.0 * s), INK, 2.2, true)


func _crab() -> void:
	var shell := Color(0.85, 0.28, 0.2)
	for i in 3:
		var swing: float = sin(time * 9.0 + i * 1.9) * 4.0
		for s in [-1.0, 1.0]:
			draw_line(Vector2(-6.0 + i * 8.0, 7.0 * s), Vector2(-9.0 + i * 8.0 + swing, 17.0 * s), INK, 3.0, true)
	for s in [-1.0, 1.0]:
		var snap: float = 0.3 + 0.25 * sin(time * 3.0 + s)
		draw_line(Vector2(10, 7.0 * s), Vector2(20, 12.0 * s), INK, 4.0, true)
		_part(Vector2(24, 14.0 * s), 8.0, 6.0, shell)
		draw_line(Vector2(30, 14.0 * s), Vector2(38, (14.0 + snap * 6.0) * s), INK, 3.0, true)
		draw_line(Vector2(30, 14.0 * s), Vector2(38, (14.0 - snap * 6.0) * s), INK, 3.0, true)
	_part(Vector2(0, 0), 17.0, 12.0, shell)
	for s in [-1.0, 1.0]:
		draw_line(Vector2(12, 4.0 * s), Vector2(14, 8.0 * s), INK, 2.0, true)
		draw_circle(Vector2(14, 9.0 * s), 3.2, Color.WHITE)
		draw_circle(Vector2(15, 9.0 * s), 1.5, INK)
