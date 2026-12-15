extends RefCounted
## The practice range's menu: pick an element, read what each ability does, spawn targets.

const Data = preload("res://data.gd")
const UI = preload("res://ui.gd")


static func _small(text: String, callback: Callable, height: float = 48.0, color: Color = Color(1, 0.95, 0.9)) -> Button:
	var b := UI.button(text, callback, height)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", color)
	return b


## One line of numbers for an ability.
static func stats(id: String) -> String:
	var ab: Dictionary = Data.ABILITIES[id]
	var bits: Array = []
	if ab.has("lo"):
		bits.append("Damage %.0f" % ab.lo if ab.lo == ab.hi else "Damage %.0f to %.0f" % [ab.lo, ab.hi])
	if ab.has("burn"):
		bits.append("Burn %.0f/s for %.0fs" % [ab.burn[0], ab.burn[1]])
	if ab.has("heal_self"):
		bits.append("Heals you %.0f" % ab.heal_self)
	if ab.has("heal"):
		bits.append("Heals %.0f" % ab.heal)
	if ab.has("blast"):
		bits.append("Blast %.0f" % ab.blast)
	if ab.has("range"):
		bits.append("Reach %.0f" % ab.range)
	elif ab.has("dist"):
		bits.append("Distance %.0f" % ab.dist)
	bits.append("Recharge %.0fs" % ab.cd if ab.cd >= 10.0 else "Recharge %.1fs" % ab.cd)
	return "   ".join(bits)


static func fill(arena, v: VBoxContainer) -> void:
	v.custom_minimum_size.x = 1100
	v.add_theme_constant_override("separation", 8)
	v.add_child(UI.label("Practice Range", 40, Color(1.0, 0.62, 0.25), true))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	for el in Data.ELEMENT_ORDER:
		var chosen: bool = arena.me.element == el
		var b := _small(("> " if chosen else "") + Data.ELEMENTS[el].name, _pick.bind(arena, el), 52.0, Data.element_color(el) if chosen else Color(0.85, 0.8, 0.8))
		b.custom_minimum_size.x = 220
		row.add_child(b)
	v.add_child(UI.label(Data.ELEMENTS[arena.me.element].tag, 21, Color(0.9, 0.85, 0.82), true))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	for slot in Data.SLOTS:
		var id: String = arena.me.spells[slot]
		var ab: Dictionary = Data.ABILITIES[id]
		var title := UI.label("%s: %s" % [Data.SLOT_NAMES[slot], ab.name], 22, Data.element_color(arena.me.element) if ab.el != "" else Color(0.8, 0.95, 1.0))
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.custom_minimum_size.x = 330
		grid.add_child(title)
		var body := UI.label("%s  %s" % [ab.desc, stats(id)], 17, Color(0.92, 0.88, 0.86))
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(body)

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 10)
	v.add_child(tools)
	var cd := _small("No recharge: %s" % ("on" if arena.no_cooldowns else "off"), func():
		arena.no_cooldowns = not arena.no_cooldowns
		arena.open_menu())
	cd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_child(cd)
	for t in [["Spawn 3 imps", "imps"], ["Spawn a rival wizard", "rival"]]:
		var b := _small(t[0], func():
			arena.practice_spawn(t[1])
			arena.toggle_pause())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tools.add_child(b)
	var reset := _small("Reset range", func():
		arena.practice_reset()
		arena.toggle_pause())
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_child(reset)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	v.add_child(bottom)
	var go := UI.button("Back to the Range", arena.toggle_pause, 60)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(go)
	var leave := UI.button("Leave", func(): arena.finished.emit("quit"), 60)
	leave.custom_minimum_size.x = 220
	bottom.add_child(leave)


static func _pick(arena, element: String) -> void:
	arena.practice_element(element)
	arena.open_menu()
