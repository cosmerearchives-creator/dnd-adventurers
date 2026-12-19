extends Control
## The title logo, drawn in code: KICKIN' over CHITIN, where the C is hand-drawn and a
## millipede is crawling out of it, with the five bugs standing round.

const Data = preload("res://data.gd")
const Bugs = preload("res://bugs.gd")

const GOLD := Color(1.0, 0.7, 0.22)
const GOLD_LIGHT := Color(1.0, 0.9, 0.55)
const INK := Color(0.1, 0.05, 0.04)

var time := 0.0
var icon_mode := false   # draw just the C and the millipede, for the app icon
var font: Font = null
var kits := {}


func _init() -> void:
	custom_minimum_size = Vector2(1100, 204)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.9
	font = bold
	for el in Data.ELEMENT_ORDER:
		kits[el] = Data.kit(el)


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _text(at: Vector2, text: String, size: int, fill: Color) -> void:
	draw_string_outline(font, at + Vector2(0, 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 18, Color(0, 0, 0, 0.35))
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 14, INK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, fill)
	draw_string(font, at + Vector2(0, -3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, fill.lerp(GOLD_LIGHT, 0.35))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, fill)


func _draw() -> void:
	if icon_mode:
		_draw_icon()
		return
	var middle := size.x / 2.0
	var big := 80
	var first := "KICKIN'"
	var w1: float = font.get_string_size(first, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var base1 := 74.0
	_text(Vector2(middle - w1 / 2.0, base1), first, big, GOLD)

	# CHITIN: the C is drawn by hand so something can climb out of it.
	var rest := "HITIN"
	var cap: float = big * 0.92
	var ring := 18.0
	var c_w: float = cap * 0.95
	var w2: float = font.get_string_size(rest, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var left: float = middle - (c_w + 100.0 + w2) / 2.0
	var base2 := base1 + cap + 6.0
	var centre := Vector2(left + c_w / 2.0, base2 - cap / 2.0)
	var radius: float = cap / 2.0 - ring / 2.0 + 2.0
	_draw_c(centre, radius, ring)
	_text(Vector2(left + c_w + 100.0, base2), rest, big, GOLD)
	_millipede(centre, radius, base2)

	# The five bugs, standing round the title.
	var sides := [["beetle", 150.0, 52.0, -0.5], ["spider", 285.0, 118.0, -0.2], ["grass", 950.0, 52.0, -PI + 0.5],
		["air", 815.0, 118.0, -PI + 0.2]]
	for entry in sides:
		var el: String = entry[0]
		var hop: float = absf(sin(time * 3.0 + entry[1] * 0.02)) * 6.0
		var at := Vector2(entry[1], entry[2] - hop)
		draw_circle(Vector2(entry[1], entry[2] + 20.0), 22.0, Color(0, 0, 0, 0.22))
		Bugs.draw(self, Bugs.build(kits[el], el), at, entry[3], 0.95, Data.element_color(el), time * 4.0)


## A millipede with its head out of the C's mouth and the rest of it still inside, swaying.
func _millipede(centre: Vector2, radius: float, baseline: float) -> void:
	# From the C's lower tip: out to the right, up and over, then back down and left under the
	# C, so the C and the millipede together make an S.
	var cap: float = radius * 2.0 + 20.0
	var mouth := centre + Vector2.from_angle(0.62) * radius
	var p0 := mouth + Vector2(-8.0, -6.0)
	var p1 := centre + Vector2(cap * 1.55, -cap * 0.1)
	var p2 := centre + Vector2(cap * 1.45, cap * 1.0)
	var p3 := centre + Vector2(cap * 0.05, cap * 0.8)
	var count := 21
	var pts: Array = []
	for i in count:
		var t: float = float(i) / (count - 1)
		var u := 1.0 - t
		var p: Vector2 = u * u * u * p0 + 3.0 * u * u * t * p1 + 3.0 * u * t * t * p2 + t * t * t * p3
		var ahead: Vector2 = (3.0 * u * u * (p1 - p0) + 6.0 * u * t * (p2 - p1) + 3.0 * t * t * (p3 - p2)).normalized()
		pts.append([p + ahead.orthogonal() * sin(time * 5.0 - i * 0.7) * 3.0, ahead, t])
	for i in count:
		var seg: Array = pts[i]
		var at: Vector2 = seg[0]
		var side: Vector2 = (seg[1] as Vector2).orthogonal()
		var r: float = 8.5 + 3.0 * seg[2]
		var shade := Color(0.86, 0.36, 0.2) if i % 2 == 0 else Color(0.66, 0.24, 0.15)
		for sign_ in [-1.0, 1.0]:
			var swing: float = sin(time * 9.0 + i * 0.9 + (0.0 if sign_ > 0.0 else PI)) * 3.0
			var tip: Vector2 = at + side * sign_ * (r + 9.0) + (seg[1] as Vector2) * swing
			draw_line(at + side * sign_ * r * 0.6, tip, INK, 4.0, true)
		draw_circle(at, r + 2.5, INK)
		draw_circle(at, r, shade)
		draw_circle(at + Vector2(-3, -4), r * 0.45, shade.lightened(0.3))
	# the head
	var head: Array = pts[count - 1]
	var h: Vector2 = head[0] + (head[1] as Vector2) * 14.0
	var dir: Vector2 = head[1]
	var across := dir.orthogonal()
	draw_circle(h, 19.0, INK)
	draw_circle(h, 16.5, Color(0.95, 0.5, 0.25))
	for sign_ in [-1.0, 1.0]:
		var eye: Vector2 = h + dir * 4.0 + across * sign_ * 7.0
		draw_circle(eye, 5.5, Color.WHITE)
		draw_circle(eye + dir * 1.5, 2.5, INK)
		var feeler: Vector2 = h + dir * 14.0 + across * sign_ * 5.0
		draw_line(feeler, feeler + dir * 18.0 + across * sign_ * (10.0 + sin(time * 6.0) * 4.0), INK, 3.0, true)


## The hand-drawn C: an outlined gold ring open on the right.
func _draw_c(centre: Vector2, radius: float, ring: float) -> void:
	var open := 0.62
	for pass_ in [[ring + 14.0, INK], [ring, GOLD], [ring * 0.4, GOLD_LIGHT]]:
		var shift := Vector2(0, -3) if pass_[0] == ring * 0.4 else Vector2.ZERO
		draw_arc(centre + shift, radius, open, TAU - open, 40, pass_[1], pass_[0], true)


## The app icon: the C with the millipede coming out of it, on a furnace-glow square.
func _draw_icon() -> void:
	var s: float = minf(size.x, size.y)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.09, 0.04, 0.07))
	for i in 9:
		draw_circle(Vector2(s * 0.5, s * 1.02), s * (0.95 - i * 0.09), Color(1.0, 0.3 + i * 0.05, 0.07, 0.06 + 0.02 * i))
	var k: float = s * 0.8 / 144.0
	draw_set_transform(Vector2(s, s) / 2.0 - Vector2(33.0, 18.0) * k, 0.0, Vector2(k, k))
	_draw_c(Vector2.ZERO, 30.0, 18.0)
	_millipede(Vector2.ZERO, 30.0, 0.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)
