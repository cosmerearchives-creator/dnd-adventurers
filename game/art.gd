extends RefCounted
## All artwork, drawn in code.

const Wildlife = preload("res://wildlife.gd")
const Orchid = preload("res://orchid.gd")
const Bosses = preload("res://bosses.gd")
const Data = preload("res://data.gd")
const Bugs = preload("res://bugs.gd")
const Silk = preload("res://silk.gd")

const BUG_SIZE := 0.64  # drawing units to world units


## A monster's colour, without needing a monster.
static func tint_of(kind: String) -> Color:
	if Wildlife.species.has(kind):
		return Wildlife.COLORS[Wildlife.species[kind].theme]
	return Bugs.MONSTER_COLORS[kind]


static func tint(a) -> Color:
	if Wildlife.species.has(a.kind):
		return tint_of(a.kind)
	match a.kind:
		"imp": return Bugs.MONSTER_COLORS["imp"]
		"spitter": return Bugs.MONSTER_COLORS["spitter"]
		"brute": return Bugs.MONSTER_COLORS["brute"]
		"warden": return Bugs.MONSTER_COLORS["warden"]
		"emoth", "cricket", "lacewing", "clicker": return Bugs.MONSTER_COLORS[a.kind]
		"antlion": return Color(0.8, 0.6, 0.36)
		"tumbler": return Color("ffab59")
		"ironhorn": return Color("ffab59")
		"marshal": return Color("ffd952")
		"regent": return Color("ffd952")
		"needlewing": return Color("da92ff")
		"widowqueen": return Color("da92ff")
		"lure","falsemoon": return Color("88fff3")
		"fiddler","hermit","islander": return Color("ff7149")
		"seamstress","trapdoor": return Color("c399fe")
		"thousandfoot": return Color("b06aa8")
		"emperor": return Color(0.3, 0.75, 0.9)
		"cicada": return Color(1.0, 0.9, 0.35)
		"dummy": return Color(0.75, 0.6, 0.38)
		"mound": return Color(0.5, 0.36, 0.24)
		"orchid", "falseflower": return Color(1.0, 0.6, 0.78)
		"egg": return Color(0.95, 0.9, 0.7)
	return a.color


## On a big map only the part around `center` (half the screen plus a margin) is painted.
## Unassigned arenas and Practice get a cool, quiet ground. Lava is selected explicitly by individual layouts.
static func surroundings(c: CanvasItem, theme: String, t: float, center: Vector2, half: Vector2) -> void:
	var base: Color = {"charge": Color("182d2b"), "earth": Color("211e2c"), "lava": Color("27232e"), "trap": Color("101c39"), "grove": Color("122b26")}.get(theme, Color("182033"))
	c.draw_rect(Rect2(center - half, half * 2.0), base)
	for i in 128:
		var p := Vector2(fposmod(i * 317.7, 1680.0) - 840.0, fposmod(i * 103.6 + i * i * 0.71, 980.0) - 490.0)
		if absf(p.x) < 220 and absf(p.y) < 125:
			continue
		var r := 14.0 + fposmod(i * 17.0, 32.0)
		match theme:
			"trap":
				var turn := p + Vector2(r * 1.8, 0)
				c.draw_polyline(PackedVector2Array([p, turn, turn + Vector2(r,r)]), Color("20375a"), 3, true)
				c.draw_circle(p, 4, Color(0.32,0.79,1.0,0.42 + 0.27 * sin(i + t * 2.2)))
			"grove":
				var stem := Vector2.from_angle(i * 2.4 + sin(t + i) * 0.1) * r
				var side := stem.orthogonal() * 0.52
				c.draw_colored_polygon(PackedVector2Array([p - stem, p + side, p + stem, p - side]), Color("275542") if i % 2 else Color("1a4338"))
				c.draw_line(p - stem, p + stem * 0.6, Color("396850"), 2.0)
			"earth", "charge", "lava":
				var rock := PackedVector2Array()
				for j in 6:
					rock.append(p + Vector2.from_angle(j * TAU / 6 + i) * r * (0.85 + 0.15 * sin(i + j)))
				c.draw_colored_polygon(rock, base.lightened(0.045 + 0.022 * (i % 3)))
				c.draw_line(rock[4], rock[5], base.lightened(0.16), 2.0)
				if theme == "charge" and i % 3 == 0:
					for j in 3:
						c.draw_line(p, p + Vector2(j * 10 - 10, -24 + 4 * j), Color("52735b"), 3.0, true)
			_:
				c.draw_circle(p, r * 0.65, base.lightened(0.035))


static func lava(c: CanvasItem, t: float, k: float = 1.0, center: Vector2 = Vector2.ZERO, half: Vector2 = Vector2(1400, 800)) -> void:
	if k <= 1.0:
		c.draw_rect(Rect2(-1400, -800, 2800, 1600), Color(0.55, 0.13, 0.06))
	else:
		c.draw_rect(Rect2(center - half, half * 2.0), Color(0.55, 0.13, 0.06))
	for i in int(44 * k * k):
		var p := Vector2(fposmod(i * 397.0, 1800.0 * k) - 900.0 * k, fposmod(i * 241.0, 860.0 * k) - 430.0 * k)
		if k > 1.0 and (absf(p.x - center.x) > half.x + 60.0 or absf(p.y - center.y) > half.y + 60.0):
			continue
		p += Vector2(sin(t * 0.5 + i), cos(t * 0.4 + i * 2.0)) * 14.0
		var r := 16.0 + fposmod(i * 53.0, 40.0)
		var hot := i % 3 == 0
		c.draw_circle(p, r * (1.0 + 0.12 * sin(t * 1.5 + i)), Color(1.0, 0.55, 0.1, 0.35) if hot else Color(0.35, 0.05, 0.03, 0.4))


## Open air under a sky map: dark depth with thin cloud drifting far below.
static func sky(c: CanvasItem, t: float, _k: float = 1.0, center: Vector2 = Vector2.ZERO, half: Vector2 = Vector2(1400, 800)) -> void:
	c.draw_rect(Rect2(center - half, half * 2.0), Color(0.06, 0.08, 0.15))
	for i in 26:
		var p := Vector2(fposmod(i * 397.0 + t * (7.0 + i % 4 * 4.0), 1800.0) - 900.0, fposmod(i * 241.0, 860.0) - 430.0)
		var r := 22.0 + fposmod(i * 53.0, 44.0)
		for k in 3:
			c.draw_circle(p + Vector2((k - 1) * r * 0.9, absf(k - 1) * r * 0.22), r * (1.0 - absf(k - 1) * 0.3), Color(0.55, 0.65, 0.85, 0.07))


static func platform(c: CanvasItem, r: float, full: float, t: float, floor_color: Color, line_color: Color) -> void:
	if r < full - 1.0:
		c.draw_arc(Vector2.ZERO, full, 0, TAU, 96, Color(0, 0, 0, 0.25), 2.0, true)
	if OS.has_feature("mobile") or OS.has_feature("web"):
		# Phone build only: rims as rings, so just the platform itself fills the screen.
		c.draw_arc(Vector2(0, 14), r + 1.0, 0, TAU, 96, Color(0.13, 0.09, 0.1), 10.0, true)
		c.draw_arc(Vector2.ZERO, r + 3.5, 0, TAU, 96, Color(0.55, 0.77 + 0.06 * sin(t * 2.0), 0.92, 0.8), 8.0, true)
	else:
		c.draw_circle(Vector2(0, 14), r + 4.0, Color(0.13, 0.09, 0.1))
		c.draw_circle(Vector2.ZERO, r + 7.0, Color(0.55, 0.77 + 0.06 * sin(t * 2.0), 0.92, 0.8))
	c.draw_circle(Vector2.ZERO, r, floor_color)
	for ring in [0.72, 0.42]:
		c.draw_arc(Vector2.ZERO, r * ring, 0, TAU, 72, line_color, 3.0, true)
	for i in 12:
		var d := Vector2.from_angle(TAU * i / 12.0)
		c.draw_line(d * r * 0.42, d * r, line_color, 3.0, true)
	c.draw_arc(Vector2.ZERO, r * 0.2, 0, TAU, 48, Color(0.55, 0.77, 0.92, 0.35), 5.0, true)


static func zone(c: CanvasItem, z: Dictionary) -> void:
	if z.kind == "puddle":
		var held: float = clampf(minf(z.delay / 5.0, (z.max - z.delay) / 1.5), 0.0, 1.0)
		c.draw_circle(z.pos, z.r * (0.55 + 0.45 * held), Color(0.3, 0.52, 0.75, 0.38 * held))
		# Rain: many small rings, each with its own place and time.
		for i in 14:
			var turn := fposmod(-z.delay * 1.3 + i * 0.618, 1.0)
			var lap := floori(-z.delay * 1.3 + i * 0.618)
			var spot: Vector2 = z.pos + Vector2.from_angle(i * 2.4 + lap * 1.7) * z.r * 0.8 * sqrt(fposmod(i * 0.377 + lap * 0.529, 1.0))
			c.draw_arc(spot, 1.0 + turn * 8.0, 0, TAU, 12, Color(0.85, 0.95, 1.0, 0.55 * (1.0 - turn) * held), 1.2)
		return
	if z.kind == "raindrop":
		var close: float = clampf(1.0 - z.delay / z.max, 0.0, 1.0)
		c.draw_circle(z.pos, z.r * close, Color(0.45, 0.7, 1.0, 0.35))
		c.draw_arc(z.pos, z.r, 0, TAU, 40, Color(0.9, 0.97, 1.0, 0.9), 4.0)
		return
	if z.kind == "dew":
		var shine := 0.7 + 0.3 * sin(z.delay * 4.0 + z.pos.x)
		c.draw_circle(z.pos, z.r, Color(0.65, 0.88, 1.0, 0.45))
		c.draw_circle(z.pos, z.r * 0.55, Color(0.9, 0.98, 1.0, 0.85 * shine))
		c.draw_circle(z.pos + Vector2(-5, -5), 3.0, Color.WHITE)
		return
	if z.kind == "briar":
		c.draw_circle(z.pos, z.r, Color(0.2, 0.5, 0.18, 0.4))
		for i in 18:
			var d := Vector2.from_angle(i * 2.4)
			var p: Vector2 = z.pos + d * z.r * fposmod(i * 0.37, 0.9)
			c.draw_line(p, p + Vector2(0, -12).rotated(sin(i) * 0.8), Color(0.45, 0.8, 0.3), 3.0, true)
		c.draw_arc(z.pos, z.r, 0, TAU, 48, Color(z.color, 0.8), 2.0, true)
	elif z.kind == "fire":
		var life: float = clampf(z.delay / z.max, 0.0, 1.0)
		c.draw_circle(z.pos, z.r, Color(1.0, 0.4, 0.1, 0.3 * life))
		c.draw_circle(z.pos + Vector2(sin(z.delay * 9.0 + z.pos.x) * 5.0, -6.0), z.r * 0.5, Color(1.0, 0.75, 0.2, 0.6 * life))
	elif z.kind == "stone":
		load("res://works.gd").draw_stone(c, z)
	elif z.kind == "dust":
		# It drifts down as sparks, then lies there burning.
		var age: float = z.max - z.delay
		var fade: float = clampf(z.delay / 0.5, 0.0, 1.0)
		if age < 0.55:
			c.draw_arc(z.pos, z.r, 0, TAU, 28, Color(1.0, 0.6, 0.2, 0.55), 2.0)
			for i in 4:
				c.draw_circle(z.pos + Vector2.from_angle(i * 1.7 + z.pos.x) * z.r * 0.55 - Vector2(0, 26.0 * (1.0 - age / 0.55)), 3.0, Color(1.0, 0.8, 0.35, 0.9))
		else:
			c.draw_circle(z.pos, z.r, Color(1.0, 0.36, 0.08, 0.34 * fade))
			for i in 3:
				var lick := fposmod(age * 2.2 + i * 0.37, 1.0)
				c.draw_circle(z.pos + Vector2.from_angle(i * 2.1 + z.pos.y) * z.r * 0.45 - Vector2(0, lick * 12.0), 9.0 * (1.0 - lick * 0.7), Color(1.0, 0.55 + 0.3 * lick, 0.15, 0.8 * fade))
	elif z.kind == "web":
		var fade: float = clampf(z.delay / z.max, 0.0, 1.0)
		var wcol := Color(0.9, 0.93, 1.0, 0.75 * minf(1.0, fade * 4.0))
		c.draw_circle(z.pos, z.r, Color(0.85, 0.9, 1.0, 0.1))
		for k in 8:
			var ang: float = k * TAU / 8.0
			c.draw_line(z.pos, z.pos + Vector2(cos(ang), sin(ang)) * z.r, wcol, 1.6, true)
		for ring in [0.35, 0.65, 1.0]:
			c.draw_arc(z.pos, z.r * ring, 0, TAU, 32, wcol, 1.6, true)
	elif z.kind == "toxic":
		var life2: float = clampf(z.delay / z.max, 0.0, 1.0)
		c.draw_circle(z.pos, z.r, Color(0.4, 0.75, 0.15, 0.22 * minf(1.0, life2 * 4.0)))
		for i in 7:
			var drift: float = Time.get_ticks_msec() * 0.0004 + i * 0.9
			c.draw_circle(z.pos + Vector2(cos(drift * 1.3 + i) * z.r * 0.6, sin(drift + i * 2.0) * z.r * 0.6), z.r * 0.3, Color(0.55, 0.85, 0.2, 0.2))
		c.draw_arc(z.pos, z.r, 0, TAU, 40, Color(0.6, 0.9, 0.25, 0.7), 2.5, true)
	elif z.kind == "tide":
		var life: float = clampf(z.delay / z.max, 0.0, 1.0)
		c.draw_circle(z.pos, z.r, Color(0.2, 0.45, 0.85, 0.28 * minf(1.0, life * 4.0)))
		for i in 3:
			var ripple: float = fposmod(Time.get_ticks_msec() * 0.0007 + i / 3.0, 1.0)
			c.draw_arc(z.pos, z.r * (0.3 + 0.7 * ripple), 0, TAU, 40, Color(0.7, 0.9, 1.0, 0.55 * (1.0 - ripple)), 2.5, true)
		c.draw_arc(z.pos, z.r, 0, TAU, 48, Color(0.5, 0.8, 1.0, 0.8), 3.0, true)
	elif z.kind == "twister":
		var spin: float = -z.delay * 9.0
		c.draw_circle(z.pos, z.r, Color(z.color, 0.12))
		for i in 4:
			var reach: float = z.r * (1.0 - i * 0.22)
			var at: Vector2 = z.pos + Vector2(sin(spin * 0.7 + i) * 6.0, -i * 9.0)
			for half in 2:
				var from: float = spin * (1.0 + i * 0.25) + PI * half
				c.draw_arc(at, reach, from, from + 2.2, 24, Color(0.88, 0.99, 1.0, 0.85 - i * 0.13), 5.0, true)
	else:
		var k: float = 1.0 - z.delay / z.max
		c.draw_circle(z.pos, z.r, Color(z.color, 0.16))
		c.draw_circle(z.pos, z.r * k, Color(z.color, 0.28))
		c.draw_arc(z.pos, z.r, 0, TAU, 56, Color(z.color, 0.9), 3.0, true)
		if Game.choice("warnings") == 1:
			c.draw_arc(z.pos, z.r, 0, TAU, 56, Color(0.02, 0.0, 0.0, 0.95), 9.0, true)
			c.draw_arc(z.pos, z.r, 0, TAU, 56, Color.WHITE, 3.5, true)
			c.draw_arc(z.pos, z.r * k, 0, TAU, 48, Color.WHITE, 2.0, true)


## A small ant, drawn facing along `dir`: body, head and a wiggle of legs.
static func ant_glyph(c: CanvasItem, at: Vector2, dir: Vector2, size: float, phase: float) -> void:
	var critters = load("res://critters.gd")
	if critters.has():
		critters.ant(c, at, dir.angle(), Color(1.0, 0.42, 0.3), size * 0.031, phase * 14.0)
		return
	var side: Vector2 = dir.orthogonal()
	var dark := Color(0.35, 0.1, 0.07)
	var red := Color(0.8, 0.28, 0.2)
	for i in 3:
		var along: float = (i - 1) * size * 0.6
		var wig: float = sin(phase * 14.0 + i * 2.0) * size * 0.35
		c.draw_line(at + dir * along, at + dir * (along + wig) + side * size * 1.3, dark, 1.6)
		c.draw_line(at + dir * along, at + dir * (along - wig) - side * size * 1.3, dark, 1.6)
	c.draw_circle(at - dir * size * 0.9, size * 0.8, dark)
	c.draw_circle(at - dir * size * 0.9, size * 0.62, red)
	c.draw_circle(at, size * 0.55, dark)
	c.draw_circle(at + dir * size * 0.9, size * 0.6, dark)
	c.draw_circle(at + dir * size * 0.9, size * 0.45, red)


static func shot(c: CanvasItem, p: Dictionary) -> void:
	if p.get("wave", false):
		var face: float = p.vel.angle()
		# Tinted by the shot's own colour: blue water for the crab, green blades for the mantis.
		var wc: Color = Color(p.color).lerp(Color.WHITE, 0.55)
		for i in 3:
			c.draw_arc(p.pos - p.vel.normalized() * i * 14.0, p.r * (1.0 - i * 0.12), face - 1.1, face + 1.1, 20, Color(wc, 0.85 - i * 0.25), 8.0 - i * 2.0, true)
		c.draw_circle(p.pos, p.r * 0.8, Color(p.color, 0.18))
		return
	if p.get("ant", false):
		ant_glyph(c, p.pos, p.vel.normalized(), 7.5, p.pos.x * 0.05 + p.pos.y * 0.03)
		return
	var back: Vector2 = -p.vel.normalized()
	if p.blast > 0.0:
		c.draw_circle(p.pos, p.r * 1.7, Color(p.color, 0.25))
	for i in 3:
		c.draw_circle(p.pos + back * (i + 1) * p.r * 0.9, p.r * (0.8 - i * 0.2), Color(p.color, 0.45 - i * 0.12))
	c.draw_circle(p.pos, p.r, p.color)
	c.draw_circle(p.pos, p.r * 0.45, Color(1, 1, 1, 0.85))


static func _oval(c: CanvasItem, p: Vector2, rx: float, ry: float, color: Color) -> void:
	c.draw_set_transform(p, 0.0, Vector2(1.0, ry / rx))
	c.draw_circle(Vector2.ZERO, rx, color)
	c.draw_set_transform(Vector2.ZERO)


## A heap of earth full of holes, with ticks stirring in them.
static func mound(c: CanvasItem, p: Vector2, r: float, flash: bool, t: float) -> void:
	var props = load("res://props.gd")
	if props.has():
		props.put(c, "mound", p + Vector2(0, -2), Vector2(r * 2.6, 0), 0.0, Color(1.8, 1.6, 1.4) if flash else Color.WHITE)
		return
	var earth := Color(0.75, 0.6, 0.45) if flash else Color(0.5, 0.36, 0.24)
	c.draw_circle(p, r * 1.25 + 4.0, Color(0.12, 0.08, 0.05))
	c.draw_circle(p, r * 1.25, earth.darkened(0.25))
	c.draw_circle(p + Vector2(-3, -6), r, earth)
	c.draw_circle(p + Vector2(-6, -12), r * 0.6, earth.lightened(0.12))
	for i in 5:
		var at := p + Vector2.from_angle(i * 1.3 + 0.4) * r * 0.75
		c.draw_circle(at, r * 0.2, Color(0.05, 0.03, 0.03))
		if sin(t * 2.0 + i * 1.9) > 0.2:
			c.draw_circle(at, r * 0.1, Color(0.85, 0.25, 0.2))


static var modelled := false  # the 3D view draws the bugs themselves; only what floats over them is drawn here


static func actor(c: CanvasItem, a, is_me: bool, in_lava: bool) -> void:
	# In hiding she looks just like the false flowers: no shadow, no health bar.
	if Wildlife.species.has(a.kind) and not a.under:
		Wildlife.draw(c,a)
		return
	if a.kind == "thousandfoot":
		preload("res://thousandfoot.gd").draw(c,a)
		return
	if a.kind=="lure":
		preload("res://fen.gd").draw_lure(c,a)
		return
	if a.kind in preload("res://frontier.gd").KINDS:
		preload("res://frontier.gd").draw(c,a)
		return
	if a.kind=="falsemoon":
		preload("res://falsemoon.gd").draw(c,a)
		return
	if a.kind in ["fiddler","hermit","islander"]:
		preload("res://islander.gd").draw(c,a)
		return
	if a.kind == "trapdoor":
		preload("res://depths.gd").draw_trap(c,a)
		return
	if a.kind == "falseflower" or Orchid.hiding(a):
		Orchid.draw_flower(c, a.pos, a.anim, a.kind == "orchid", a.kind == "falseflower" and a.attack_t > 1.4)
		return
	if a.under:
		load("res://works.gd").draw_under(c, a)
		return
	if a.crippled:
		c.draw_arc(a.pos, a.radius + 9.0, a.anim * 2.0, a.anim * 2.0 + TAU * 0.8, 28, Color(0.75, 0.55, 1.0, 0.9), 4.0, true)
	if a.buried:
		load("res://cinders.gd").draw_buried(c, a)
		return
	var p: Vector2 = a.pos - Vector2(0, a.lift)
	if a.flies() and not a.boss():
		# It hovers above its shadow, and dips when it swoops.
		p.y -= (12.0 if a.mind.get("swoop", 0.0) > 0.0 else 22.0) + 3.0 * sin(a.anim * 4.0)
	var r: float = a.radius
	var bob: float = sin(a.anim * 9.0) * 2.0 if a.move != Vector2.ZERO else 0.0
	if not modelled:
		_oval(c, a.pos + Vector2(0, r * 0.7), r * 1.05, r * 0.45, Color(0, 0, 0, 0.35))
	if is_me:
		c.draw_arc(p, r + (21.0 if a.kind == "wizard" else 8.0), 0, TAU, 40, Color(1, 1, 1, 0.55), 2.5, true)
	if a.aura_t > 0.0:
		c.draw_circle(p, a.aura_r, Color(1.0, 0.45, 0.1, 0.16))
		c.draw_arc(p, a.aura_r, 0, TAU, 40, Color(1.0, 0.6, 0.2, 0.8), 3.0, true)
	if a.field_t > 0.0:
		c.draw_circle(p, a.field_r, Color(0.4, 0.85, 0.35, 0.1))
		c.draw_arc(p, a.field_r, 0, TAU, 56, Color(0.5, 0.95, 0.4, 0.6), 3.0, true)
	var body: Color = tint(a)
	if a.kind == "dummy" and a.hurt_t > 0.0:
		body = Color.WHITE
	var o := p + Vector2(0, bob)
	var shown: String = a.kind
	if modelled and a.kind in ["errand", "imp", "spitter", "brute", "warden"]:
		shown = ""
	match shown:
		"wizard":
			var parts: Dictionary = Bugs.build(a.spells, a.base if a.base != "" else a.element)
			var walk: float = sin(a.anim * 16.0) if a.move != Vector2.ZERO else 0.0
			# The models carry their family's colours, so a ring underneath says whose side it is on.
			c.draw_arc(p, a.radius * 1.35, 0.0, TAU, 32, Color(a.color, 0.95), 3.5, true)
			if not modelled:
				Bugs.draw(c, parts, p, a.look.angle(), BUG_SIZE, a.color, walk, a.act_slot if a.act_t > 0.0 else -1, a.hurt_t > 0.0, a.growth, a.base)
		"errand":
			var walk: float = sin(a.anim * 20.0) if a.move != Vector2.ZERO else 0.0
			var grow: float = 1.0 if a.burrow_t <= 0.0 else clampf(a.burrow_t / 0.5, 0.0, 1.0)
			Bugs.draw(c, Bugs.errand_parts(a.spells[Data.MELEE]), p + Vector2(0, (1.0 - grow) * 8.0), a.look.angle(), BUG_SIZE * 0.5 * (0.4 + 0.6 * grow), a.color, walk, a.act_slot if a.act_t > 0.0 else -1, a.hurt_t > 0.0, {}, "ant")
			if a.burrow_t > 0.0:
				c.draw_circle(p + Vector2(0, 6), 10.0 + (1.0 - grow) * 6.0, Color(0.45, 0.33, 0.22, 0.6 * grow))
			return
		"lacewing":
			if a.windup > 0.0:
				# Where its gust will blow.
				var mid: float = a.mind.dir.angle()
				var cone := PackedVector2Array([p])
				for i in 13:
					cone.append(p + Vector2.from_angle(mid - 0.55 + 1.1 * i / 12.0) * 250.0)
				c.draw_colored_polygon(cone, Color(0.75, 1.0, 0.95, 0.2))
				c.draw_arc(p, 250.0, mid - 0.55, mid + 0.55, 16, Color(0.8, 1.0, 0.95, 0.8), 3.0, true)
			Bugs.draw_monster(c, a.kind, p, a.look.angle(), r, body, sin(a.anim * (70.0 if a.windup > 0.0 else 30.0)), a.windup > 0.0, false, a.hurt_t > 0.0)
		"emoth":
			Bugs.draw_monster(c, a.kind, p, a.look.angle(), r, body, sin(a.anim * 24.0), a.windup > 0.0 or a.mind.get("swoop", 0.0) > 0.0, false, a.hurt_t > 0.0)
		"antlion", "emperor", "cicada", "seamstress":
			Bosses.of(a).draw(c, a)
		"matriarch":
			load("res://matriarch.gd").draw(c, a)
		"sappod":
			load("res://matriarch.gd").draw_pod(c, a)
		"imp", "spitter", "brute", "warden", "cricket", "clicker":
			var walk: float = sin(a.anim * 15.0) if a.move != Vector2.ZERO else 0.0
			Bugs.draw_monster(c, a.kind, p, a.look.angle(), r, body,
				walk, a.windup > 0.0, a.attack_t < 0.3, a.hurt_t > 0.0)
			if a.kind == "warden" and Bosses.of(a) != null:
				Bosses.of(a).draw(c, a)
		"orchid":
			Orchid.draw(c, a)
		"mound":
			mound(c, p, r, a.hurt_t > 0.0, a.anim)
		"dummy" when load("res://props.gd").has():
			load("res://props.gd").put(c, "practice_dummy", o + Vector2(0, -r * 0.1), Vector2(0, r * 2.4), 0.0, Color(2, 2, 2) if a.hurt_t > 0.0 else Color.WHITE)
		"dummy":
			c.draw_rect(Rect2(o + Vector2(-4, -r * 0.2), Vector2(8, r * 1.2)), body.darkened(0.35))
			c.draw_rect(Rect2(o + Vector2(-r, -r * 0.1), Vector2(r * 2.0, 7)), body.darkened(0.2))
			c.draw_circle(o + Vector2(0, -r * 0.55), r * 0.62, body)
			c.draw_arc(o + Vector2(0, -r * 0.55), r * 0.42, 0, TAU, 20, Color(0.8, 0.2, 0.2), 3.0, true)
			c.draw_circle(o + Vector2(0, -r * 0.55), r * 0.12, Color(0.8, 0.2, 0.2))
	if a.wrap_t > 0.0:
		Silk.draw_wrap(c, p, r, a.wrap_t)
	if a.stun_t > 0.0 and a.wrap_t <= 0.0:
		for i in 3:
			var at: Vector2 = p + Vector2.from_angle(a.anim * 7.0 + TAU * i / 3.0) * (r + 7.0)
			c.draw_polyline(PackedVector2Array([at + Vector2(3, -9), at + Vector2(-3, -1), at + Vector2(3, 1), at + Vector2(-3, 9)]), Color(1.0, 0.95, 0.35), 3.0, true)
	if a.haste_t > 0.0:
		c.draw_arc(p, r + 6.0, a.anim * 9.0, a.anim * 9.0 + 2.0, 12, Color(1.0, 0.85, 0.3, 0.9), 3.0, true)
	if a.guard_t > 0.0:
		c.draw_arc(p, r + 9.0, 0, TAU, 28, Color(0.82, 0.68, 0.48, 0.95), 6.0, true)
		c.draw_arc(p, r + 9.0, a.anim * 2.0, a.anim * 2.0 + 1.0, 8, Color(0.95, 0.9, 0.78), 3.0, true)
	if a.shield_hp > 0.0:
		c.draw_circle(p, r + 14.0, Color(0.7, 0.9, 1.0, 0.14))
		c.draw_arc(p, r + 14.0, 0, TAU, 40, Color(0.8, 0.95, 1.0, 0.4 + 0.5 * clampf(a.shield_t / 3.0, 0.0, 1.0)), 4.0, true)
	if a.cloak_t > 0.0:
		# A leaf: only a faint outline shows.
		c.draw_arc(p, r + 4.0, 0, TAU, 28, Color(0.5, 0.9, 0.4, 0.35), 2.0, true)
		c.draw_circle(p, r, Color(0.2, 0.5, 0.2, 0.18))
	if a.venom_t > 0.0 and a.venom > 0.0:
		# A drip of green for every stack of venom.
		for i in int(ceil(a.venom)):
			var drip: float = fposmod(a.anim * 1.4 + i * 0.37, 1.0)
			c.draw_circle(p + Vector2((i - 2) * r * 0.4, -r * 0.6 + drip * r * 1.6), 3.0 * (1.0 - drip * 0.5), Color(0.55, 0.9, 0.25, 0.95 - drip * 0.6))
	if a.dodge_t > 0.0:
		for i in 3:
			c.draw_arc(p, r + 8.0 + i * 7.0, a.anim * 14.0 + i, a.anim * 14.0 + i + 1.8, 10, Color(1.0, 0.95, 0.6, 0.55 - i * 0.15), 3.0, true)
	if a.counter_wind > 0.0 or (a.counter_hold > 0.0 and not a.counter_used):
		# Claws up: gold while the perfect window is open, then blue until the hold dissipates.
		var up: float = 1.0 - clampf(a.counter_wind / 0.25, 0.0, 1.0) if a.counter_wind > 0.0 else 1.0
		var gold: bool = a.counter_window > 0.0
		var tone := Color(1.0, 0.9, 0.3, 0.95) if gold else Color(0.55, 0.85, 1.0, 0.8 * up)
		var face: float = a.look.angle()
		c.draw_arc(p, r + 14.0, face - 0.9, face + 0.9, 18, tone, 5.0 if gold else 3.5, true)
		c.draw_arc(p, r + 22.0, face - 0.6, face + 0.6, 14, Color(tone, tone.a * 0.6), 3.0, true)
	if a.ring_t > 0.0 and not a.ring.is_empty():
		# Each live ant of an ant ring circles the bug; a gap is where one has fallen.
		for i in a.ring.size():
			if a.ring[i] > 0.0:
				var ang: float = a.anim * 2.2 + TAU * i / a.ring.size()
				var spot: Vector2 = p + Vector2.from_angle(ang) * (r + 18.0)
				var ahead: Vector2 = Vector2.from_angle(ang + PI / 2.0)
				ant_glyph(c, spot, ahead, 6.0 + minf(a.ring[i], 5.0) * 0.5, a.anim)
	if a.marked_t > 0.0:
		var pulse: float = 0.6 + 0.4 * sin(a.anim * 8.0)
		c.draw_arc(p, r + 11.0, 0, TAU, 28, Color(0.95, 0.25, 0.2, pulse), 2.5, true)
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r - 22.0), p + Vector2(-6, -r - 32.0), p + Vector2(6, -r - 32.0)]), Color(0.95, 0.25, 0.2, pulse))
	if a.burn_t > 0.0:
		for i in 3:
			var ph: float = a.anim * 6.0 + i * 2.1
			var fl := o + Vector2((i - 1) * r * 0.5, -r * 0.3 - fposmod(ph, 1.0) * r * 1.2)
			c.draw_circle(fl, r * 0.22 * (1.0 - fposmod(ph, 1.0) * 0.6), Color(1.0, 0.55 + 0.3 * fposmod(ph, 1.0), 0.15, 0.85))
	if a.reborn_t > 0.0:
		c.draw_arc(p, r + 15.0, 0, TAU, 40, Color(1.0, 0.92, 0.65, 0.4 + 0.4 * sin(a.anim * 18.0)), 4.0, true)
	if a.slow_t > 0.0:
		c.draw_arc(p + Vector2(0, r * 0.6), r + 3.0, 0, TAU, 32, Color(0.55, 0.85, 1.0, 0.7), 2.0, true)
	if in_lava:
		_oval(c, p + Vector2(0, r * 0.75), r * 1.1, r * 0.4, Color(1.0, 0.5, 0.1, 0.85))
	# Health bar.
	var w := maxf(34.0, r * 2.0)
	var top := p + Vector2(-w / 2, -r * 2.4 - 8 if a.kind == "wizard" else -r * 1.5 - 12)
	c.draw_rect(Rect2(top - Vector2(1, 1), Vector2(w + 2, 7)), Color(0, 0, 0, 0.7))
	c.draw_rect(Rect2(top, Vector2(w * clampf(a.hp / a.max_hp, 0.0, 1.0), 5)), Color(0.4, 0.9, 0.45) if a.team == 0 else Color(0.95, 0.3, 0.3))
