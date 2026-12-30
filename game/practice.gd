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
	var cast := Data.cast_time(Data.ABILITIES.find_key(ab))
	bits.append("Cast %.2fs" % cast if cast > 0.0 else "Instant")
	var wait: float = Data.paced_cd(ab)
	bits.append("Recharge %.0fs" % wait if wait >= 10.0 else "Recharge %.1fs" % wait)
	return "   ".join(bits)


static func fill(arena, v: VBoxContainer) -> void:
	v.custom_minimum_size.x = 1180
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

	var hills := _small("Test hills: %s" % ("On" if arena.map.hills else "Off"), _hills.bind(arena), 40.0, Color(0.75, 1.0, 0.6))
	hills.custom_minimum_size.x = 200
	maps.add_child(hills)

	back.focus_neighbor_right = back.get_path_to(forward)
	forward.focus_neighbor_left = forward.get_path_to(back)

	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 4)
	v.add_child(row)
	var kit_label := UI.label("Kit:", 18, Color(0.8, 0.72, 0.7))
	kit_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(kit_label)
	for el in Data.ELEMENT_ORDER:
		var b := _small(Data.ELEMENTS[el].name, _pick.bind(arena, el), 40.0, Data.element_color(el))
		b.custom_minimum_size.x = 58
		b.add_theme_font_size_override("font_size", 17)
		row.add_child(b)
		if el == Data.ELEMENT_ORDER[0]:
			b.set_meta("default_focus", true)
	var lv_label := UI.label("  Level:", 20, Color(0.8, 0.72, 0.7))
	lv_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(lv_label)
	for lv in range(1, Data.MAX_LEVEL_ADVENTURE + 1):
		var chosen: bool = arena.practice_level == lv
		var lb := _small(("[%d]" if chosen else "%d") % lv, _level.bind(arena, lv), 40.0, Color(1.0, 0.85, 0.4) if chosen else Color(0.85, 0.8, 0.8))
		lb.custom_minimum_size.x = 38
		row.add_child(lb)

	# The kit as it sits on the in-game bar: pick a spot, then choose what goes in it.
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 8)
	v.add_child(bar)
	var slot_buttons: Array = []
	for slot in Data.SLOTS:
		var held: String = arena.me.spells[slot]
		var ab_name: String = Data.ABILITIES[held].name if held != "" else "(empty)"
		var chosen: bool = slot == open_slot
		var color: Color = Data.element_color(Data.ABILITIES[held].el) if held != "" and Data.ABILITIES[held].el != "" else Color(0.85, 0.8, 0.8)
		var sb_btn := _small("%s\n%s" % [Data.SLOT_NAMES[slot], ab_name], _open.bind(arena, slot), 64.0, color)
		sb_btn.add_theme_font_size_override("font_size", 19)
		sb_btn.custom_minimum_size.x = 150
		if chosen:
			for state in ["normal", "hover", "pressed", "focus"]:
				var sbx: StyleBox = sb_btn.get_theme_stylebox(state)
				if sbx is StyleBoxFlat:
					sbx = sbx.duplicate()
					sbx.border_color = Color(1.0, 0.9, 0.4)
					sbx.set_border_width_all(4)
					sb_btn.add_theme_stylebox_override(state, sbx)
			sb_btn.set_meta("default_focus", true)
		bar.add_child(sb_btn)
		slot_buttons.append(sb_btn)
	for i in slot_buttons.size():
		var here: Button = slot_buttons[i]
		here.focus_neighbor_left = here.get_path_to(slot_buttons[maxi(i - 1, 0)])
		here.focus_neighbor_right = here.get_path_to(slot_buttons[mini(i + 1, slot_buttons.size() - 1)])

	v.add_child(UI.label("Choose your %s" % Data.SLOT_NAMES[open_slot], 24, Color(1.0, 0.85, 0.5), true))

	# What this spot can hold: one version from each element.
	var options := HFlowContainer.new()
	options.alignment = FlowContainer.ALIGNMENT_CENTER
	options.add_theme_constant_override("h_separation", 6)
	options.add_theme_constant_override("v_separation", 4)
	v.add_child(options)
	var detail := HBoxContainer.new()
	detail.alignment = BoxContainer.ALIGNMENT_CENTER
	detail.add_theme_constant_override("separation", 20)
	v.add_child(detail)
	var demo := Control.new()
	demo.set_script(preload("res://abilitydemo.gd"))
	demo.custom_minimum_size = Vector2(380, 138)
	var words := VBoxContainer.new()
	words.custom_minimum_size.x = 640
	var d_name := UI.label("", 26, Color.WHITE)
	d_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	var d_desc := UI.label("", 21, Color(0.9, 0.85, 0.85))
	d_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var d_stats := UI.label("", 20, Color(1.0, 0.9, 0.55))
	d_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(d_name)
	words.add_child(d_desc)
	words.add_child(d_stats)
	detail.add_child(demo)
	detail.add_child(words)
	var info: Control = preload("res://statbars.gd").new()
	info.across = true
	info.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var show := func(id: String) -> void:
		var ab: Dictionary = Data.ABILITIES[id]
		d_name.text = ab.name
		d_name.add_theme_color_override("font_color", Data.element_color(ab.el) if ab.el != "" else Color.WHITE)
		d_desc.text = ab.desc
		d_stats.text = stats(id)
		var spells: Array = arena.me.spells.duplicate()
		spells[open_slot] = id
		demo.setup(id, arena.Bugs.build(spells, arena.me.base))
		info.setup(spells, arena.me.base, arena.me.spells)
		demo.custom_minimum_size = Vector2(380, 138)
		demo.time = 0.0
	var option_buttons: Array = []
	var start_id: String = arena.me.spells[open_slot]
	for id in Data.versions(open_slot):
		if id == "":
			continue
		var oab: Dictionary = Data.ABILITIES[id]
		var equipped: bool = arena.me.spells[open_slot] == id
		var ob := _small(("> " if equipped else "") + oab.name, _equip.bind(arena, open_slot, id), 44.0, Data.element_color(oab.el) if oab.el != "" else Color(0.8, 0.95, 1.0))
		ob.add_theme_font_size_override("font_size", 17)
		ob.custom_minimum_size.x = 96
		ob.focus_entered.connect(show.bind(id))
		ob.mouse_entered.connect(show.bind(id))
		options.add_child(ob)
		option_buttons.append(ob)
		if start_id == "":
			start_id = id
	for i in option_buttons.size():
		var here: Button = option_buttons[i]
		here.focus_neighbor_left = here.get_path_to(option_buttons[maxi(i - 1, 0)])
		here.focus_neighbor_right = here.get_path_to(option_buttons[mini(i + 1, option_buttons.size() - 1)])
		here.focus_neighbor_top = here.get_path_to(slot_buttons[open_slot])
	slot_buttons[open_slot].focus_neighbor_bottom = slot_buttons[open_slot].get_path_to(option_buttons[0])
	show.call(start_id)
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


## Which spot of the bar is open for choosing (kept while the menu is rebuilt).
static var open_slot := 0


static func _open(arena, slot: int) -> void:
	open_slot = slot
	arena.open_menu()


static func _equip(arena, slot: int, id: String) -> void:
	arena.practice_equip(slot, id)
	arena.practice_focus = id
	arena.open_menu()


static func _hills(arena) -> void:
	arena.practice_hills(not arena.map.hills)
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
