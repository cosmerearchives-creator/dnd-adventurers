extends RefCounted
## The practice range's menu: pick any spell for any slot, see what it does, spawn targets.

const Data = preload("res://data.gd")
const UI = preload("res://ui.gd")


static func _small(text: String, callback: Callable, height: float = 48.0, color: Color = Color(1, 0.95, 0.9)) -> Button:
	var b := UI.button(text, callback, height)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", color)
	return b


static func _info(arena) -> String:
	var id: String = arena.practice_focus
	if id == "":
		id = arena.me.spells[0]
	if id == "":
		return "Tap a spell to equip it, then close this menu and try it on the dummies."
	var s: Dictionary = Data.SPELLS[id]
	var lv: int = arena.practice_level
	var text := "%s (%s). %s\n" % [s.name, Data.SLOT_NAMES[s.slot], s.desc]
	var bits: Array = []
	if s.dmg > 0.0:
		bits.append("Damage %.0f" % arena._dmg(id, lv))
	if s.kb > 0.0:
		bits.append("Knockback %.0f" % arena._kb(id, lv))
	bits.append("Recharge %.1fs" % arena.cooldown(id, lv))
	if s.range > 1.0:
		bits.append("Reach %.0f" % s.range)
	return text + "Level %d:  " % lv + "   ".join(bits)


static func fill(arena, v: VBoxContainer) -> void:
	v.custom_minimum_size.x = 1100
	v.add_theme_constant_override("separation", 8)
	v.add_child(UI.label("Practice Range", 40, Color(1.0, 0.62, 0.25), true))

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	v.add_child(columns)
	for slot in 4:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 6)
		columns.add_child(col)
		col.add_child(UI.label(Data.SLOT_NAMES[slot], 24, Color(0.8, 0.72, 0.7), true))
		for id in Data.spells_in(slot):
			var spell: Dictionary = Data.SPELLS[id]
			var equipped: bool = arena.me.spells[slot] == id
			var b := _small(("> " if equipped else "") + spell.name, _equip.bind(arena, slot, id), 48.0, spell.color if equipped else Color(0.85, 0.8, 0.8))
			col.add_child(b)

	var levels := HBoxContainer.new()
	levels.alignment = BoxContainer.ALIGNMENT_CENTER
	levels.add_theme_constant_override("separation", 10)
	v.add_child(levels)
	var level_label := UI.label("Spell level:", 24, Color(0.8, 0.72, 0.7))
	level_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	levels.add_child(level_label)
	for lv in range(1, Data.MAX_LEVEL + 1):
		var chosen: bool = arena.practice_level == lv
		var b := _small(("[%d]" if chosen else "%d") % lv, _set_level.bind(arena, lv), 44.0, Color(1.0, 0.85, 0.4) if chosen else Color(0.85, 0.8, 0.8))
		b.custom_minimum_size.x = 80
		levels.add_child(b)

	var info := UI.label(_info(arena), 21, Color(0.95, 0.9, 0.88), true)
	info.custom_minimum_size.y = 62
	v.add_child(info)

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


static func _equip(arena, slot: int, id: String) -> void:
	arena.me.spells[slot] = id
	arena.me.levels[slot] = arena.practice_level
	arena.me.cds[slot] = 0.0
	arena.practice_focus = id
	Game.sfx("pick")
	arena.open_menu()


static func _set_level(arena, lv: int) -> void:
	arena.practice_level = lv
	for slot in 4:
		if arena.me.spells[slot] != "":
			arena.me.levels[slot] = lv
	arena.open_menu()
