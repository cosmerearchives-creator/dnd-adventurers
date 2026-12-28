extends Control
## Shared picker for boss cocoons and single rewards. Only boss picks advance the world.

const Data = preload("res://data.gd")
const Bugs = preload("res://bugs.gd")
const UI = preload("res://ui.gd")
const Run = preload("res://run.gd")
const Twist = preload("res://twist.gd")
const Molt = preload("res://molt.gd")

const WRAP := 1.1    # seconds of being wound in; nothing can be chosen before that
const OUT := 1.4

var arena
var offers: Array = []
var buttons: Array = []
var chosen := -1
var boss := false
var heading := ""
var t := 0.0
var build := {}
var old_growth := {}


func _ready() -> void:
	theme = Game.theme
	build = Bugs.build(arena.me.spells, arena.me.base)
	old_growth = arena.me.growth.duplicate()
	boss = arena.overlay=="cocoon"
	heading = "Boss twist %d of 2" % (3-Run.remaining(arena.adv)) if boss else str(arena.adv.prizes[0])
	offers = Twist.offers(arena.adv,boss).duplicate()
	Run.save(arena)
	offers.sort_custom(func(a, b): return _center(a).x < _center(b).x)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -178
	row.offset_bottom = -22
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in offers.size():
		var twist: Dictionary = Twist.ALL[offers[i][1]]
		var tier := Twist.rank(offers[i][1])
		var b := UI.button("%s • %s\n%s\n%s" % [Twist.LABELS[tier],twist.name,Data.ABILITIES[arena.me.spells[int(offers[i][0])]].name,twist.desc], _choose.bind(i), 152)
		b.custom_minimum_size.x = 390
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 21)
		b.add_theme_color_override("font_color", Twist.TINT[tier])
		b.modulate.a = 0.0
		row.add_child(b)
		buttons.append(b)
	if offers.is_empty():
		row.add_child(UI.button("Store remaining twists and continue",_choose.bind(0),90))
	elif Twist.can_reroll(arena.adv):
		var reroll := UI.button("Reroll • 1 Jelly (%d left)" % arena.adv.jelly,_reroll,54)
		add_child(reroll)
		reroll.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		reroll.offset_left = -215
		reroll.offset_right = 215
		reroll.offset_top = -258
		reroll.offset_bottom = -190


func _reroll() -> void:
	if not is_queued_for_deletion() and chosen<0 and t>=WRAP and Twist.reroll(arena.adv):
		Run.save(arena)
		arena.open_menu()


static func part_of(slot: int) -> String:
	for part in Bugs.SLOT:
		if Bugs.SLOT[part] == slot:
			return part
	return "shell"  # the defensive has no part of its own


func _center(offer: Array) -> Vector2:
	return Molt.CENTERS[part_of(int(offer[0]))]


func _choose(i: int) -> void:
	if chosen >= 0 or t < WRAP or (boss and arena.cocoon_pending()):
		return  # friends choose too: nobody is left behind
	chosen = i
	t = 0.0
	Game.sfx("boom")
	for b in buttons:
		b.disabled = true
	# Settled and saved at once, so leaving the game now cannot give a second one.
	if not Run.choose(arena,[] if offers.is_empty() else offers[i],boss):
		arena.open_menu()


func _process(delta: float) -> void:
	t += delta
	var k: float = clampf(t / WRAP, 0.0, 1.0) if chosen < 0 else 1.0
	arena.cam.zoom = Vector2.ONE * lerpf(1.0, 2.4, smoothstep(0.0, 1.0, k))
	arena.cam.position = arena._camera_spot().lerp(arena.me.pos, k)
	for b in buttons:
		b.modulate.a = k if chosen < 0 else maxf(0.0, 1.0 - t * 4.0)
	queue_redraw()
	if chosen >= 0 and t >= OUT:
		set_process(false)
		arena.toggle_pause()


func _middle() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.4)


func _draw() -> void:
	var k: float = clampf(t / WRAP, 0.0, 1.0) if chosen < 0 else 1.0
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.05, 0.85 * k))
	var c := _middle()
	var up := -PI / 2.0
	if chosen >= 0:
		# The silk tears in two and the changed bug comes out.
		var out: float = smoothstep(0.0, 1.0, clampf(t / 0.6, 0.0, 1.0))
		Bugs.draw(self, build, c, up, Molt.SIZE * lerpf(0.85, 1.0, out), arena.me.color, 0.0, -1, t < 0.12, arena.me.growth, arena.me.base)
		for side in [-1.0, 1.0]:
			_silk(c + Vector2(side * 330.0 * out, -40.0 * out), side * out * 0.8, 1.0 - out, int(side))
		draw_arc(c, 60.0 + 380.0 * out, 0, TAU, 64, Color(0.95, 0.93, 1.0, 1.0 - out), 8.0, true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.02, 0.03, smoothstep(OUT * 0.65, OUT, t)))
		return
	Bugs.draw(self, build, c, up, Molt.SIZE * lerpf(0.8, 0.9, k), arena.me.color, 0.0, -1, false, old_growth, arena.me.base)
	_silk(c, 0.0, k, 0)
	for i in offers.size():
		var tint: Color = Twist.TINT[Twist.rank(offers[i][1])]
		var picked: bool = buttons[i].has_focus() or buttons[i].is_hovered()
		# Offers for the same part sit side by side on it.
		var from: Vector2 = c + _center(offers[i]) * Molt.SIZE * 0.9 + Vector2((i - 1) * 16.0, 0)
		var pulse := 0.5 + 0.5 * sin(t * 4.0 + i * 2.0)
		draw_circle(from, (36.0 if picked else 25.0) + 6.0 * pulse, Color(tint, (0.75 if picked else 0.42) * k))
		draw_arc(from, 30.0, 0, TAU, 32, Color(tint.lightened(0.3), (1.0 if picked else 0.6) * k), 5.0 if picked else 3.0, true)
		var to: Vector2 = buttons[i].global_position + Vector2(buttons[i].size.x * 0.5, -4)
		draw_line(from + (to - from).normalized() * 30.0, to, Color(tint.lightened(0.2), (0.95 if picked else 0.4) * k), 4.0 if picked else 2.0, true)
	var font := ThemeDB.fallback_font
	if not boss or not arena.cocoon_pending():
		draw_string(font,Vector2(0,82),"Permanent this run • Twisted abilities cannot be swapped",1,size.x,22,Color("fff3ce"))
	else:
		draw_string(font, Vector2(0, 84), "Waiting for your friends to choose...", HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Color(1.0, 0.9, 0.6, k))
	draw_string_outline(font, Vector2(0, 44), heading, HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, 8, Color(0, 0, 0, 0.9 * k))
	draw_string(font, Vector2(0, 44), heading, HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, Color(0.93, 0.9, 1.0, k))


## Threads wound round the bug: `half` is -1 or 1 for one torn side, 0 for all of it.
func _silk(c: Vector2, turn: float, shown: float, half: int) -> void:
	draw_set_transform(c, turn, Vector2.ONE)
	for i in int(26 * (shown if half == 0 else 1.0)):
		var y: float = lerpf(-205.0, 205.0, fposmod(i * 0.618, 1.0))
		var w: float = 165.0 * sqrt(maxf(0.0, 1.0 - pow(y / 215.0, 2.0)))
		var line := PackedVector2Array()
		for s in 13:
			var x: float = lerpf(-1.0, 1.0, s / 12.0)
			if half != 0 and x * half < 0.0:
				continue
			line.append(Vector2(x * w, y + sin(i * 2.4) * 34.0 * x + (1.0 - x * x) * 16.0))
		draw_polyline(line, Color(0.93, 0.91, 1.0, 0.42 * (shown if half != 0 else 1.0)), 5.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The cocoon standing in the boss's den, open and waiting.
static func draw_waiting(c: CanvasItem, p: Vector2, t: float) -> void:
	var blobs = load("res://world.gd")
	blobs._blob(c, p + Vector2(0, 26), 62.0, Color(0, 0, 0, 0.3))
	var props = load("res://props.gd")
	var pictured: bool = props.has()
	if pictured:
		props.put(c, "cocoon", p + Vector2(0, -2), Vector2(0, 134))
	for pass_ in (0 if pictured else 2):
		for i in 6:
			var y := -44.0 + i * 17.0
			var r: float = 44.0 * sqrt(1.0 - pow(y / 78.0, 2.0)) + 4.0 * (1 - pass_)
			blobs._blob(c, p + Vector2(0, y), r, Color(0.3, 0.26, 0.36) if pass_ == 0 else Color(0.9, 0.88, 0.97))
	for i in (0 if pictured else 5):
		var y := -44.0 + i * 20.0
		c.draw_arc(p + Vector2(0, y - 30.0), 46.0, 0.75, PI - 0.75, 12, Color(0.65, 0.6, 0.75), 2.5, true)
	for i in (0 if pictured else 5):
		blobs._blob(c, p + Vector2(0, -22 + i * 10), 13.0 - absf(i - 2.0) * 3.0, Color(0.2, 0.12, 0.28))
	for i in 3:
		var way := Vector2.from_angle(t * 1.2 + TAU * i / 3.0)
		blobs._blob(c, p + way * Vector2(62, 40), 5.0, [Color(1.0, 0.75, 0.3), Color(0.5, 0.95, 1.0), Color(0.75, 0.6, 1.0)][i])
	c.draw_arc(p, 78.0 + 3.0 * sin(t * 3.0), 0, TAU, 48, Color(0.93, 0.9, 1.0, 0.6), 3.0, true)
