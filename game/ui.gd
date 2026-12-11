extends RefCounted
## Small helpers for building touch-friendly UI in code.


static func label(text: String, size: int = 28, color: Color = Color(0.93, 0.94, 0.98), center: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func button(text: String, callback: Callable, height: float = 92.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", 32)
	b.pressed.connect(callback)
	return b


## A tall button holding a title and wrapped description. Extra controls can go in the returned button's
## "content" HBox (meta) before the text column.
static func card(title: String, body: String, accent: Color, height: float, callback: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, height)
	b.pressed.connect(callback)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 18)
	b.add_child(m)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(h)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	h.add_child(v)
	v.add_child(label(title, 32, accent))
	if body != "":
		v.add_child(label(body, 23, Color(0.78, 0.8, 0.86)))
	b.set_meta("content", h)
	return b
