extends Control
## Molting: your bug curls up, three parts of it swell and glow, you choose which one grows,
## and it bursts out of the old shell. Fills the screen while the game is paused.

const Data = preload("res://data.gd")
const Bugs = preload("res://bugs.gd")
const UI = preload("res://ui.gd")
const Run = preload("res://run.gd")
const Growth = preload("res://growth.gd")

const CURL := 0.7
const BURST := 1.1
const SIZE := 3.3
const TEXT := 20  # the size of the words on the three cards
## Where each part sits on a bug drawn facing up.
const CENTERS := {"gun": Vector2(30, -38), "melee": Vector2(-33, -42), "can": Vector2(19, 0), "head": Vector2(0, -26),
	"leg": Vector2(-40, 18), "pack": Vector2(0, 38), "shell": Vector2(0, 6)}

var arena
var parts: Array = []      # the three on offer, from left to right
var buttons: Array = []
var jelly: Button = null  # royal jelly: three other parts
var offer: Control = null
var chosen := ""
var t := 0.0
var old_build := {}
var old_growth := {}


func _ready() -> void:
	theme = Game.theme
	old_build = Bugs.build(arena.me.spells, arena.me.base)
	old_growth = arena.me.growth.duplicate()
	_offer()


func _offer() -> void:
	if offer != null:
		remove_child(offer)
		offer.queue_free()
	buttons = []
	jelly = null
	offer = Control.new()
	offer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(offer)
	offer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parts = Run.molt_parts(arena.adv).duplicate()
	parts.sort_custom(func(a, b): return CENTERS[a].x < CENTERS[b].x)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	offer.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	var some: bool = int(arena.adv.jelly) > 0
	row.offset_top = -210 if some else -158
	row.offset_bottom = -74 if some else -22
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part in parts:
		var b := UI.button("%s\n%s" % [Run.part_title(arena.adv, part), Growth.gain(part, int(arena.adv.body[part]))], _choose.bind(part), 132)
		b.custom_minimum_size.x = 370
		b.add_theme_font_size_override("font_size", TEXT)
		b.add_theme_color_override("font_color", _color(part).lightened(0.3))
		b.modulate.a = 0.0
		row.add_child(b)
		buttons.append(b)
	if some:
		jelly = UI.button("Use royal jelly for three other parts (%d left)" % int(arena.adv.jelly), _reroll, 50)
		jelly.add_theme_font_size_override("font_size", 21)
		jelly.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
		jelly.modulate.a = 0.0
		offer.add_child(jelly)
		jelly.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		jelly.offset_left = -290
		jelly.offset_right = 290
		jelly.offset_top = -66
		jelly.offset_bottom = -14


func _reroll() -> void:
	if chosen != "" or t < CURL:
		return
	Run.reroll(arena)
	t = CURL * 0.4  # a held button must not choose for you
	Game.sfx("cast")
	_offer()
	UI.focus_first(self)


func _color(part: String) -> Color:
	return Color(1.0, 0.88, 0.55) if part == "shell" else Data.element_color(old_build[part])


## Nothing can be chosen while curling up, so a held attack button never picks for you.
func _choose(part: String) -> void:
	if chosen != "" or t < CURL:
		return
	chosen = part
	t = 0.0
	Run.grow(arena, part)
	Game.sfx("boom")
	for b in buttons + ([jelly] if jelly != null else []):
		b.disabled = true


func _process(delta: float) -> void:
	t += delta
	var k: float = clampf(t / CURL, 0.0, 1.0) if chosen == "" else 1.0 - clampf((t - BURST * 0.6) / (BURST * 0.4), 0.0, 1.0)
	arena.cam.zoom = Vector2.ONE * lerpf(1.0, 2.4, smoothstep(0.0, 1.0, k))
	arena.cam.position = arena._camera_spot().lerp(arena.me.pos, k)
	for b in buttons + ([jelly] if jelly != null else []):
		b.modulate.a = k if chosen == "" else maxf(0.0, 1.0 - t * 4.0)
	queue_redraw()
	if chosen != "" and t >= BURST:
		set_process(false)
		arena.toggle_pause()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var best := ""
		var near := 80.0
		for part in parts:
			var d: float = event.position.distance_to(_spot(part))
			if d < near:
				near = d
				best = part
		if best != "":
			_choose(best)


func _middle() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.42)


func _spot(part: String) -> Vector2:
	return _middle() + CENTERS[part] * SIZE


func _draw() -> void:
	var fade: float = clampf(t / CURL, 0.0, 1.0) if chosen == "" else 1.0 - clampf((t - BURST * 0.6) / (BURST * 0.4), 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.02, 0.03, 0.8 * fade))
	var c := _middle()
	var up := -PI / 2.0
	var font := ThemeDB.fallback_font
	if chosen != "":
		# The new body, with the old shell falling away from it.
		var out: float = clampf(t / 0.35, 0.0, 1.0)
		Bugs.draw(self, old_build, c, up, SIZE * lerpf(0.8, 1.0, out), arena.me.color, 0.0, -1, t < 0.12, arena.me.growth, arena.me.base)
		Bugs.draw_husk(self, old_build, c, up, SIZE * (1.0 + out * 0.5), 0.7 * (1.0 - out))
		draw_arc(c, 60.0 + 360.0 * out, 0, TAU, 64, Color(1.0, 0.92, 0.7, 1.0 - out), 8.0, true)
		draw_circle(_spot(chosen), 46.0, Color(_color(chosen), 0.35 * fade))
		return
	var grown: float = smoothstep(0.0, 1.0, fade)
	var shiver := Vector2(sin(t * 47.0), cos(t * 39.0)) * 2.5
	for i in parts.size():
		var part: String = parts[i]
		var picked: bool = buttons[i].has_focus() or buttons[i].is_hovered()
		var pulse := 0.5 + 0.5 * sin(t * 4.0 + i * 2.0)
		var col := _color(part)
		draw_circle(_spot(part), (44.0 if picked else 32.0) + 8.0 * pulse, Color(col, (0.5 if picked else 0.26) * grown))
	Bugs.draw(self, old_build, c + shiver, up, SIZE * lerpf(0.7, 1.0, grown), arena.me.color, 0.0, -1, false, old_growth, arena.me.base)
	cracks(self, c + shiver, SIZE * 1.05, t)
	for i in parts.size():
		var part: String = parts[i]
		var picked: bool = buttons[i].has_focus() or buttons[i].is_hovered()
		var col := _color(part).lightened(0.25)
		var from := _spot(part)
		var to: Vector2 = buttons[i].global_position + Vector2(buttons[i].size.x * 0.5, -4)
		draw_arc(from, 30.0, 0, TAU, 32, Color(col, (1.0 if picked else 0.55) * grown), 5.0 if picked else 3.0, true)
		draw_line(from + (to - from).normalized() * 30.0, to, Color(col, (0.9 if picked else 0.35) * grown), 4.0 if picked else 2.0, true)
	draw_string_outline(font, Vector2(0, 44), "Your shell splits. What grows?", HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, 8, Color(0, 0, 0, 0.9 * grown))
	draw_string(font, Vector2(0, 44), "Your shell splits. What grows?", HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, Color(1.0, 0.88, 0.55, grown))


## Glowing splits across a bug's back.
static func cracks(c: CanvasItem, at: Vector2, s: float, time: float, angle: float = 0.0) -> void:
	var glow := 0.65 + 0.35 * sin(time * 5.0)
	for line in [[Vector2(-3, -20), Vector2(4, -10), Vector2(-4, 0), Vector2(3, 12), Vector2(-2, 24)],
			[Vector2(-4, 0), Vector2(-11, 5), Vector2(-15, 3)], [Vector2(3, 12), Vector2(10, 9), Vector2(15, 14)]]:
		var pts := PackedVector2Array()
		for p in line:
			pts.append(at + p.rotated(angle) * s)
		c.draw_polyline(pts, Color(1.0, 0.55, 0.15, 0.5 * glow), maxf(3.0, 2.6 * s), true)
		c.draw_polyline(pts, Color(1.0, 0.95, 0.7, glow), maxf(1.2, 1.0 * s), true)
