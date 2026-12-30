extends Control
## Graphics, comfort and accessibility choices. Opened from the title screen and from any pause menu.

const UI = preload("res://ui.gd")

var done: Callable  # what Back does
var _rows: VBoxContainer


## [key, label, choices, what each choice does (shown under the buttons), touch screens only]
static func options() -> Array:
	return [
		["quality", "Graphics", ["Low", "Medium", "High"], "Low and Medium save battery: fewer shadows, shorter sight."],
		["plants", "Plants", ["Full", "Fewer", "Few"], "Grass and flowers that are only for looks."],
		["shake", "Screen shake", ["On", "Off"], ""],
		["flashes", "Flashes", ["On", "Off"], "The red edge and white flicker when something is hit."],
		["warnings", "Attack warnings", ["Normal", "Bold"], "Bold rings every coming strike in black and white."],
		["fov", "Field of view", ["Narrow", "Normal", "Wide"], "Third and first person."],
		["headroom", "Head motion", ["Full", "Steady"], "Steady keeps first person level through hops."],
		["touch", "Touch buttons", ["Normal", "Large"], "", true],
		["ambience", "Ambience", ["On", "Off"], "Wind, crickets and rain."],
	]


func _ready() -> void:
	theme = Game.theme
	var shade := ColorRect.new()
	shade.color = Color(0.09, 0.05, 0.07, 0.96)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rows = VBoxContainer.new()
	_rows.custom_minimum_size.x = 1000
	_rows.add_theme_constant_override("separation", 6)
	center.add_child(_rows)
	_fill(0)


func _fill(keep: int) -> void:
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_rows.add_child(UI.label("Settings", 40, Color(1.0, 0.62, 0.25), true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	_rows.add_child(grid)
	var note := UI.label(" ", 20, Color(0.85, 0.8, 0.8), true)
	var n := 0
	for o in options():
		if o.size() > 4 and not DisplayServer.is_touchscreen_available():
			continue
		var at := n
		var b := UI.button("%s: %s" % [o[1], o[2][Game.choice(o[0])]], func():
			Game.choose(o[0], (Game.choice(o[0]) + 1) % o[2].size())
			_fill(at), 58)
		b.add_theme_font_size_override("font_size", 24)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for signal_name in ["focus_entered", "mouse_entered"]:
			b.connect(signal_name, func(): note.text = o[3] if o[3] != "" else " ")
		grid.add_child(b)
		n += 1
	_rows.add_child(note)
	_rows.add_child(UI.button("Back", func(): done.call(), 60))
	UI.focus_first.call_deferred(self, keep)
