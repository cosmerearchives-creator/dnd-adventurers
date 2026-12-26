extends RefCounted
## Small helpers for building touch-friendly UI in code.


static func _buttons(root: Node, out: Array) -> Array:
	for child in root.get_children():
		if child is Button and not child.is_queued_for_deletion():
			out.append(child)
		_buttons(child, out)
	return out


## Which button (counting from the top) has the focus, or -1.
static func focus_index(root: Node) -> int:
	var all := _buttons(root, [])
	for i in all.size():
		if all[i].has_focus():
			return i
	return -1


## Gives a screen's buttons the focus so a controller or the keyboard can work it:
## the one at `keep`, else the one marked "default_focus", else the first.
static func focus_first(root: Node, keep: int = -1) -> void:
	if not is_instance_valid(root) or not root.is_inside_tree():
		return
	var all := _buttons(root, [])
	if keep >= 0 and keep < all.size() and not all[keep].disabled:
		all[keep].grab_focus()
		return
	for b in all:
		if b.has_meta("default_focus") and not b.disabled:
			b.grab_focus()
			return
	for b in all:
		if not b.disabled:
			b.grab_focus()
			return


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
	# A long description makes the card taller instead of running off its edge.
	m.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(height, m.get_combined_minimum_size().y))
	b.set_meta("content", h)
	return b
