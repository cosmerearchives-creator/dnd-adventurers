extends Control
## The three parts a beaten rival leaves: choose one for the rest of the run, or leave them lying.

const Data = preload("res://data.gd")
const Bugs = preload("res://bugs.gd")
const UI = preload("res://ui.gd")
const Run = preload("res://run.gd")

const WAIT := 0.6  # a held or hammered attack button must not choose for you

var arena
var t := 0.0
var done := false


func _ready() -> void:
	theme = Game.theme
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.03, 0.78)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 1100
	center.add_child(v)
	var d: Dictionary = arena.drop_ref
	v.add_child(UI.label("Take one part" if d.kind == "" else "The %s left these. Take one" % Data.BUGS[d.kind], 44, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label("It stays on you for the whole run.", 24, Color(0.9, 0.82, 0.8), true))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for i in d.opts.size():
		row.add_child(_card(d, i))
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 460
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(box)
	box.add_child(UI.button("Leave them here", func():
		if t >= WAIT:
			_close(), 64))


func _card(d: Dictionary, i: int) -> Button:
	var opt: Dictionary = d.opts[i]
	var ab: Dictionary = Data.ABILITIES[opt.id]
	var slot: int = ab.slot
	var part: String = "Defensive" if slot == Data.SHIELD else "%s (%s)" % [Data.SLOT_NAMES[slot], Data.PART_NAMES[slot]]
	var accent: Color = Data.element_color(ab.el) if ab.el != "" else Color(0.8, 0.95, 1.0)
	var card := UI.card(ab.name, "%s\n%s" % [part, ab.desc], accent, 480, _take.bind(i))
	card.custom_minimum_size.x = 355
	var spells: Array = arena.adv.kits[0].duplicate()
	spells[slot] = opt.id
	var column: VBoxContainer = card.get_meta("content").get_child(0)
	var demo := Control.new()
	demo.set_script(preload("res://abilitydemo.gd"))
	demo.setup(opt.id, Bugs.build(spells, arena.me.base))
	column.add_child(demo)
	column.move_child(demo, 1)
	var tag: String = Data.BUGS[ab.el] if ab.el != "" else "Any bug"
	if int(opt.lv) > 1:
		tag = "UPGRADED %s part, a fifth stronger" % tag
	else:
		tag += " part"
	var line := UI.label(tag, 21, Color(1.0, 0.85, 0.35) if int(opt.lv) > 1 else Color(0.75, 0.7, 0.72), true)
	column.add_child(line)
	column.move_child(line, 2)
	var bars: Control = preload("res://statbars.gd").new()
	bars.setup(spells, arena.me.base, arena.adv.kits[0])
	column.add_child(bars)
	column.move_child(bars, 3)
	return card


func _process(delta: float) -> void:
	t += delta


func _take(i: int) -> void:
	if t < WAIT or done:
		return
	Run.take(arena, arena.drop_ref, i)
	_close()


func _close() -> void:
	if not done:
		done = true
		arena.toggle_pause()


## Parts lying in the world: a little heap with a glow you can see from a distance.
static func draw_drop(c: CanvasItem, d: Dictionary, time: float) -> void:
	var at := Vector2(d.x, d.y)
	c.draw_circle(at, 38.0 + 4.0 * sin(time * 3.0), Color(0.6, 1.0, 0.6, 0.14))
	c.draw_arc(at, 30.0 + 3.0 * sin(time * 3.0), 0, TAU, 32, Color(0.65, 1.0, 0.65, 0.75), 3.0, true)
	for i in d.opts.size():
		var ab: Dictionary = Data.ABILITIES[d.opts[i].id]
		var col: Color = Data.element_color(ab.el) if ab.el != "" else Color(0.8, 0.95, 1.0)
		var p := at + Vector2.from_angle(TAU * i / 3.0 - PI / 2.0) * 11.0
		var dir := Vector2.from_angle(TAU * i / 3.0 - PI / 2.0)
		if not c.get_viewport().disable_3d:  # the 3D view lays the real parts here
			var pts := PackedVector2Array([p + dir.orthogonal() * 8.0, p + dir * 15.0, p - dir.orthogonal() * 8.0, p - dir * 5.0])
			c.draw_colored_polygon(pts, col)
			pts.append(pts[0])
			c.draw_polyline(pts, Bugs.OUTLINE, 2.0, true)
		if int(d.opts[i].lv) > 1:
			c.draw_circle(p + dir * 4.0, 3.5, Color(1.0, 0.95, 0.6))
