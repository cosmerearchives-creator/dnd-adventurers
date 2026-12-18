extends RefCounted
## The practice range's menu: pick an element, read what each ability does, spawn targets.

const Data = preload("res://data.gd")
const UI = preload("res://ui.gd")


static func _small(text: String, callback: Callable, height: float = 44.0, color: Color = Color(1, 0.95, 0.9)) -> Button:
	var b := UI.button(text, callback, height)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", color)
	# The theme's padding makes these taller than asked; trim it so the whole menu fits 720 px.
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb: StyleBox = Game.theme.get_stylebox(state, "Button")
		if sb:
			sb = sb.duplicate()
			sb.content_margin_top = 2
			sb.content_margin_bottom = 2
			b.add_theme_stylebox_override(state, sb)
	return b


## One line of numbers for an ability.
static func stats(id: String) -> String:
	var ab: Dictionary = Data.ABILITIES[id]
	var bits: Array = []
	if ab.has("lo"):
		var up: float = Data.PACE_DAMAGE.get(ab.slot, 1.0)
		bits.append("Damage %.0f" % (ab.lo * up) if ab.lo == ab.hi else "Damage %.0f to %.0f" % [ab.lo * up, ab.hi * up])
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
	var wait: float = Data.paced_cd(ab)
	bits.append("Recharge %.0fs" % wait if wait >= 10.0 else "Recharge %.1fs" % wait)
	return "   ".join(bits)


static func fill(arena, v: VBoxContainer) -> void:
	v.custom_minimum_size.x = 1100
	v.add_theme_constant_override("separation", 5)

	var maps := HBoxContainer.new()
	maps.alignment = BoxContainer.ALIGNMENT_CENTER
	maps.add_theme_constant_override("separation", 12)
	v.add_child(maps)
	var back := _small("<  Map", _map.bind(arena, -1), 40.0)
	back.custom_minimum_size.x = 130
	maps.add_child(back)
	var theme_name: String = "" if arena.map.title == "" else "%s: " % arena.Maps.THEMES[arena.map.theme].name
	var map_label := UI.label("Plain platform" if arena.map.title == "" else theme_name + arena.map.title, 22, Color(0.95, 0.9, 0.7))
	map_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	map_label.custom_minimum_size.x = 360
	map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	maps.add_child(map_label)
	var forward := _small("Map  >", _map.bind(arena, 1), 40.0)
	forward.custom_minimum_size.x = 130
	maps.add_child(forward)

	back.focus_neighbor_right = back.get_path_to(forward)
	forward.focus_neighbor_left = forward.get_path_to(back)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var kit_label := UI.label("Whole kit:", 22, Color(0.8, 0.72, 0.7))
	kit_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(kit_label)
	for el in Data.ELEMENT_ORDER:
		var b := _small(Data.ELEMENTS[el].name, _pick.bind(arena, el), 40.0, Data.element_color(el))
		b.custom_minimum_size.x = 96
		row.add_child(b)
		if el == Data.ELEMENT_ORDER[0]:
			b.set_meta("default_focus", true)
	var lv_label := UI.label("   Ability level:", 22, Color(0.8, 0.72, 0.7))
	lv_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(lv_label)
	for lv in range(1, Data.MAX_LEVEL_ADVENTURE + 1):
		var chosen: bool = arena.practice_level == lv
		var lb := _small(("[%d]" if chosen else "%d") % lv, _level.bind(arena, lv), 40.0, Color(1.0, 0.85, 0.4) if chosen else Color(0.85, 0.8, 0.8))
		lb.custom_minimum_size.x = 56
		row.add_child(lb)

	var grid := GridContainer.new()
	grid.columns = 1 + Data.ELEMENT_ORDER.size()
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 4)
	v.add_child(grid)
	for slot in Data.SLOTS:
		var title := UI.label(Data.SLOT_NAMES[slot], 21, Color(0.8, 0.72, 0.7))
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		title.custom_minimum_size.x = 130
		grid.add_child(title)
		var options: Array = Data.versions(slot)
		var row_buttons: Array = []
		for i in options.size():
			var id: String = options[i]
			# The defensive slot is the same Ward for everyone: one button, not five.
			if id == "" or (slot == Data.SHIELD and i > 0):
				grid.add_child(Control.new())
				continue
			var ab: Dictionary = Data.ABILITIES[id]
			var equipped: bool = arena.me.spells[slot] == id
			var b := _small(("> " if equipped else "") + ab.name, _equip.bind(arena, slot, id), 34.0, Data.element_color(ab.el) if ab.el != "" else Color(0.8, 0.95, 1.0))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(b)
			row_buttons.append(b)
		# Left and right stay on the same row; Godot's own guess can jump to another row.
		for i in row_buttons.size():
			var here: Button = row_buttons[i]
			here.focus_neighbor_left = here.get_path_to(row_buttons[maxi(i - 1, 0)])
			here.focus_neighbor_right = here.get_path_to(row_buttons[mini(i + 1, row_buttons.size() - 1)])

	var info := UI.label("Your bug:  %s\n%s" % [arena.Bugs.stat_line(arena.me.spells, arena.me.base), _info(arena)], 20, Color(0.95, 0.9, 0.88), true)
	info.custom_minimum_size.y = 50
	v.add_child(info)

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 10)
	v.add_child(tools)
	var cd := _small("No recharge: %s" % ("on" if arena.no_cooldowns else "off"), func():
		arena.no_cooldowns = not arena.no_cooldowns
		arena.open_menu())
	cd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_child(cd)
	for t in [["Spawn 3 ticks", "imps"], ["Spawn a rival bug", "rival"]]:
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
	var go := UI.button("Back to the Range", arena.toggle_pause, 46)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(go)
	var leave := UI.button("Leave", func(): arena.finished.emit("quit"), 46)
	leave.custom_minimum_size.x = 220
	bottom.add_child(leave)


static func _info(arena) -> String:
	var id: String = arena.practice_focus
	if id == "" or not arena.me.spells.has(id):
		return "Tap an ability to equip it, then try it on the dummies."
	var ab: Dictionary = Data.ABILITIES[id]
	return "%s: %s\n%s" % [ab.name, ab.desc, stats(id)]


static func _equip(arena, slot: int, id: String) -> void:
	arena.practice_equip(slot, id)
	arena.practice_focus = id
	arena.open_menu()


static func _map(arena, step: int) -> void:
	arena.practice_map(step)
	arena.open_menu()


static func _level(arena, level: int) -> void:
	arena.practice_set_level(level)
	arena.open_menu()


static func _pick(arena, element: String) -> void:
	arena.practice_element(element)
	arena.open_menu()
