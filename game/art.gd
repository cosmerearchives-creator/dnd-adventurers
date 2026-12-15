extends RefCounted
## All artwork, drawn in code.

const Data = preload("res://data.gd")


static func tint(a) -> Color:
	match a.kind:
		"imp": return Color(0.9, 0.3, 0.25)
		"spitter": return Color(0.6, 0.35, 0.75)
		"brute": return Color(0.45, 0.35, 0.32)
		"warden": return Color(0.35, 0.22, 0.22)
		"dummy": return Color(0.75, 0.6, 0.38)
	return a.color


## On a big map only the part around `center` (half the screen plus a margin) is painted.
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


static func platform(c: CanvasItem, r: float, full: float, t: float) -> void:
	if r < full - 1.0:
		c.draw_arc(Vector2.ZERO, full, 0, TAU, 96, Color(0, 0, 0, 0.25), 2.0, true)
	if OS.has_feature("web"):
		# Phone build only: rims as rings, so just the platform itself fills the screen.
		c.draw_arc(Vector2(0, 14), r + 1.0, 0, TAU, 96, Color(0.13, 0.09, 0.1), 10.0, true)
		c.draw_arc(Vector2.ZERO, r + 3.5, 0, TAU, 96, Color(1.0, 0.55 + 0.1 * sin(t * 4.0), 0.15, 0.8), 8.0, true)
	else:
		c.draw_circle(Vector2(0, 14), r + 4.0, Color(0.13, 0.09, 0.1))
		c.draw_circle(Vector2.ZERO, r + 7.0, Color(1.0, 0.55 + 0.1 * sin(t * 4.0), 0.15, 0.8))
	c.draw_circle(Vector2.ZERO, r, Color(0.31, 0.29, 0.33))
	for ring in [0.72, 0.42]:
		c.draw_arc(Vector2.ZERO, r * ring, 0, TAU, 72, Color(0.24, 0.22, 0.27), 3.0, true)
	for i in 12:
		var d := Vector2.from_angle(TAU * i / 12.0)
		c.draw_line(d * r * 0.42, d * r, Color(0.24, 0.22, 0.27), 3.0, true)
	c.draw_arc(Vector2.ZERO, r * 0.2, 0, TAU, 48, Color(0.9, 0.55, 0.25, 0.35), 5.0, true)


static func zone(c: CanvasItem, z: Dictionary) -> void:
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
	else:
		var k: float = 1.0 - z.delay / z.max
		c.draw_circle(z.pos, z.r, Color(z.color, 0.16))
		c.draw_circle(z.pos, z.r * k, Color(z.color, 0.28))
		c.draw_arc(z.pos, z.r, 0, TAU, 56, Color(z.color, 0.9), 3.0, true)


static func shot(c: CanvasItem, p: Dictionary) -> void:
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


static func _eyes(c: CanvasItem, p: Vector2, facing: Vector2, gap: float, color: Color) -> void:
	var f := facing * gap * 0.7
	c.draw_circle(p + f + Vector2(-gap * 0.6, 0), 2.6, color)
	c.draw_circle(p + f + Vector2(gap * 0.6, 0), 2.6, color)


## The element colours in a wizard's kit, the most used first: [[colour, how many], ...].
static func element_mix(a) -> Array:
	var count := {}
	for id in a.spells:
		if id == "":
			continue
		var el: String = Data.ABILITIES[id].el
		if el != "":
			count[el] = int(count.get(el, 0)) + 1
	var mix: Array = []
	for el in Data.ELEMENT_ORDER:
		if count.has(el):
			mix.append([Data.element_color(el), count[el]])
	mix.sort_custom(func(x, y): return x[1] > y[1])
	return mix


## A wizard's robe and hat. One element is a single colour; more elements flow into each
## other, with the most used one on the hat. The hat band keeps the wizard's own colour.
static func _wizard(c: CanvasItem, a, o: Vector2, r: float) -> void:
	var mix := element_mix(a)
	var first: Color = mix[0][0] if not mix.is_empty() else a.color
	var second: Color = mix[1][0] if mix.size() > 1 else first
	var third: Color = mix[2][0] if mix.size() > 2 else second
	if a.hurt_t > 0.0:
		first = Color.WHITE
		second = Color.WHITE
		third = Color.WHITE
	var neck := o + Vector2(0, -r * 0.9)
	var left := o + Vector2(-r, r * 0.8)
	var right := o + Vector2(r, r * 0.8)
	var hem := o + Vector2(0, r * 1.07)
	# `front` is how much the wizard faces the viewer (1) or away (-1).
	var angle: float = a.look.angle()
	var front: float = a.look.y
	var hand_angle := angle + PI / 2.0
	var hand := o + Vector2(cos(hand_angle) * r * 0.95, sin(hand_angle) * r * 0.4 + r * 0.05)
	var staff_behind := sin(hand_angle) < 0.0
	if staff_behind:
		_staff(c, hand, r, first)
	c.draw_polygon(PackedVector2Array([left, neck, right, hem]),
		PackedColorArray([second.darkened(0.15), first.darkened(0.15), third.darkened(0.15), first.darkened(0.3)]))
	# The robe's opening swings round with the body.
	if front > -0.2:
		c.draw_line(neck + Vector2(a.look.x * r * 0.15, r * 0.5), hem + Vector2(a.look.x * r * 0.6, -r * 0.1), first.lightened(0.45), 2.5, true)
	var head := o + Vector2(0, -r * 0.55)
	c.draw_circle(head, r * 0.55, Color(0.95, 0.78, 0.62))
	if front < 0.0:
		# The back of the head: hair covers more of it the further you turn away.
		c.draw_circle(head + Vector2(-a.look.x * r * 0.1, r * 0.06), r * 0.55 * minf(1.0, -front * 1.3), Color(0.45, 0.3, 0.2))
	for side in [-0.5, 0.5]:
		var ea: float = angle + side
		if sin(ea) > -0.05:
			c.draw_circle(head + Vector2(cos(ea) * r * 0.42, 1.0 + sin(ea) * r * 0.08), 2.6, Color(0.12, 0.1, 0.14))
	if front > -0.25:
		c.draw_circle(head + Vector2(cos(angle) * r * 0.52, r * 0.18 + sin(angle) * r * 0.08), r * 0.11, Color(0.86, 0.65, 0.5))
	_oval(c, head + Vector2(0, -r * 0.3), r * 0.95, r * 0.28, first)
	var tip: Vector2 = head + Vector2(-a.look.x * r * 0.65, -r * 1.55 - a.look.y * r * 0.2)
	c.draw_polygon(PackedVector2Array([head + Vector2(-r * 0.6, -r * 0.32), tip, head + Vector2(r * 0.6, -r * 0.32)]),
		PackedColorArray([first, second, first]))
	c.draw_line(head + Vector2(-r * 0.56, -r * 0.42), head + Vector2(r * 0.56, -r * 0.42), a.color, 3.0, true)
	c.draw_circle(tip, r * 0.14, Color(1.0, 0.9, 0.45))
	if not staff_behind:
		_staff(c, hand, r, first)


static func _staff(c: CanvasItem, hand: Vector2, r: float, orb: Color) -> void:
	c.draw_line(hand + Vector2(0, r * 0.7), hand + Vector2(0, -r * 0.8), Color(0.45, 0.3, 0.18), 3.5, true)
	c.draw_circle(hand + Vector2(0, -r * 0.85), r * 0.22, orb)


static func actor(c: CanvasItem, a, is_me: bool, in_lava: bool) -> void:
	var p: Vector2 = a.pos
	var r: float = a.radius
	var bob: float = sin(a.anim * 9.0) * 2.0 if a.move != Vector2.ZERO else 0.0
	_oval(c, p + Vector2(0, r * 0.7), r * 1.05, r * 0.45, Color(0, 0, 0, 0.35))
	if is_me:
		c.draw_arc(p + Vector2(0, r * 0.4), r + 8.0, 0, TAU, 32, Color(1, 1, 1, 0.9), 3.0, true)
	if a.aura_t > 0.0:
		c.draw_circle(p, a.aura_r, Color(1.0, 0.45, 0.1, 0.16))
		c.draw_arc(p, a.aura_r, 0, TAU, 40, Color(1.0, 0.6, 0.2, 0.8), 3.0, true)
	if a.field_t > 0.0:
		c.draw_circle(p, a.field_r, Color(0.4, 0.85, 0.35, 0.1))
		c.draw_arc(p, a.field_r, 0, TAU, 56, Color(0.5, 0.95, 0.4, 0.6), 3.0, true)
	var body: Color = Color.WHITE if a.hurt_t > 0.0 else tint(a)
	var o := p + Vector2(0, bob)
	match a.kind:
		"wizard":
			_wizard(c, a, o, r)
		"imp":
			for s in [-1.0, 1.0]:
				c.draw_colored_polygon(PackedVector2Array([o + Vector2(s * r * 0.9, -r * 0.2), o + Vector2(s * r * 0.9, -r * 1.3), o + Vector2(s * r * 0.2, -r * 0.8)]), body.darkened(0.3))
			c.draw_circle(o, r, body)
			_eyes(c, o, a.look, r * 0.45, Color(1.0, 0.95, 0.4))
		"spitter":
			_oval(c, o + Vector2(0, 2), r * 1.1, r * 0.95, body)
			_eyes(c, o + Vector2(0, -r * 0.35), a.look, r * 0.4, Color(0.9, 1.0, 0.5))
			c.draw_circle(o + a.look * r * 0.55 + Vector2(0, r * 0.25), r * 0.32 * (1.4 if a.attack_t < 0.3 else 1.0), Color(0.15, 0.03, 0.2))
		"dummy":
			c.draw_rect(Rect2(o + Vector2(-4, -r * 0.2), Vector2(8, r * 1.2)), body.darkened(0.35))
			c.draw_rect(Rect2(o + Vector2(-r, -r * 0.1), Vector2(r * 2.0, 7)), body.darkened(0.2))
			c.draw_circle(o + Vector2(0, -r * 0.55), r * 0.62, body)
			c.draw_arc(o + Vector2(0, -r * 0.55), r * 0.42, 0, TAU, 20, Color(0.8, 0.2, 0.2), 3.0, true)
			c.draw_circle(o + Vector2(0, -r * 0.55), r * 0.12, Color(0.8, 0.2, 0.2))
		"brute", "warden":
			for s in [-1.0, 1.0]:
				var lift: float = -r * 0.8 if a.windup > 0.0 else 0.0
				c.draw_circle(o + Vector2(s * r * 0.95, r * 0.25 + lift), r * 0.42, body.lightened(0.08))
			c.draw_circle(o, r * 0.95, body)
			c.draw_circle(o + Vector2(0, -r * 0.6), r * 0.5, body.lightened(0.1))
			var glow := Color(1.0, 0.5, 0.1)
			c.draw_polyline(PackedVector2Array([o + Vector2(-r * 0.5, -r * 0.1), o + Vector2(-r * 0.1, r * 0.2), o + Vector2(-r * 0.3, r * 0.6)]), glow, 3.0, true)
			c.draw_polyline(PackedVector2Array([o + Vector2(r * 0.55, 0), o + Vector2(r * 0.2, r * 0.3), o + Vector2(r * 0.4, r * 0.65)]), glow, 3.0, true)
			_eyes(c, o + Vector2(0, -r * 0.6), a.look, r * 0.25, glow)
	if a.shield_hp > 0.0:
		c.draw_circle(p, r + 14.0, Color(0.7, 0.9, 1.0, 0.14))
		c.draw_arc(p, r + 14.0, 0, TAU, 40, Color(0.8, 0.95, 1.0, 0.4 + 0.5 * clampf(a.shield_t / 3.0, 0.0, 1.0)), 4.0, true)
	if a.burn_t > 0.0:
		for i in 3:
			var ph: float = a.anim * 6.0 + i * 2.1
			var fl := o + Vector2((i - 1) * r * 0.5, -r * 0.3 - fposmod(ph, 1.0) * r * 1.2)
			c.draw_circle(fl, r * 0.22 * (1.0 - fposmod(ph, 1.0) * 0.6), Color(1.0, 0.55 + 0.3 * fposmod(ph, 1.0), 0.15, 0.85))
	if a.slow_t > 0.0:
		c.draw_arc(p + Vector2(0, r * 0.6), r + 3.0, 0, TAU, 32, Color(0.55, 0.85, 1.0, 0.7), 2.0, true)
	if in_lava:
		_oval(c, p + Vector2(0, r * 0.75), r * 1.1, r * 0.4, Color(1.0, 0.5, 0.1, 0.85))
	# Health bar.
	var w := maxf(34.0, r * 2.0)
	var top := p + Vector2(-w / 2, -r * 2.5 - 8 if a.kind == "wizard" else -r - 18)
	c.draw_rect(Rect2(top - Vector2(1, 1), Vector2(w + 2, 7)), Color(0, 0, 0, 0.7))
	c.draw_rect(Rect2(top, Vector2(w * clampf(a.hp / a.max_hp, 0.0, 1.0), 5)), Color(0.4, 0.9, 0.45) if a.team == 0 else Color(0.95, 0.3, 0.3))
