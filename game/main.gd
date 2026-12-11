extends Node
## Menus (title, hero select, level select, upgrade shop) and level launching.

const Data = preload("res://data.gd")
const UI = preload("res://ui.gd")
const Arena = preload("res://arena.gd")
const Preview = preload("res://preview.gd")

var ui_layer: CanvasLayer
var screen: Control
var arena: Node2D
var autotest := false
var _autotest_runs: Array = []


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.06, 0.07, 0.1))
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 1
	add_child(ui_layer)
	var args := OS.get_cmdline_user_args()
	if args.has("--title-shot"):
		Game.persist = false
		Game.data.gold = 250
		Game.data.unlocked = 3
		Game.data.cleared = {"0": ["swordsman", "sorcerer"], "1": ["swordsman"]}
		if args.has("shop"):
			show_shop()
		elif args.has("levels"):
			show_levels("swordsman")
		elif args.has("levelup"):
			start_level(0, "sorcerer")
			_force_levelup.call_deferred()
		elif args.has("classes"):
			show_class_select()
		else:
			show_title()
		_shot_and_quit.call_deferred("user://shot_title.png", 40)
		return
	if args.has("--autotest"):
		_run_autotest(args)
		return
	show_title()


func _new_screen() -> VBoxContainer:
	if screen:
		screen.queue_free()
	screen = Control.new()
	screen.theme = Game.theme
	ui_layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.1)
	screen.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := MarginContainer.new()
	screen.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 32)
	m.add_theme_constant_override("margin_right", 32)
	m.add_theme_constant_override("margin_top", 56)
	m.add_theme_constant_override("margin_bottom", 40)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	m.add_child(v)
	return v


func _header(v: VBoxContainer, title: String, back: Callable) -> void:
	var h := HBoxContainer.new()
	v.add_child(h)
	var b := UI.button("Back", back, 72)
	b.custom_minimum_size.x = 140
	h.add_child(b)
	var t := UI.label(title, 36, Color.WHITE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(t)
	var g := UI.label("%d gold" % Game.gold(), 28, Color(1.0, 0.85, 0.3))
	g.autowrap_mode = TextServer.AUTOWRAP_OFF
	g.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(g)


func _preview(class_id: String, size: Vector2, figure_scale: float) -> Control:
	var c: Dictionary = Data.CLASSES[class_id]
	var p := Preview.new()
	p.weapon = c.weapon
	p.accent = c.color
	p.figure_scale = figure_scale
	p.custom_minimum_size = size
	return p


# ---------------------------------------------------------------- title

func show_title() -> void:
	var v := _new_screen()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(UI.label("STICKMAN", 76, Color.WHITE, true))
	v.add_child(UI.label("Swordsman  -  Shooter  -  Sorcerer", 30, Color(0.75, 0.8, 0.95), true))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for id in Data.CLASS_ORDER:
		row.add_child(_preview(id, Vector2(190, 250), 2.6))
	v.add_child(UI.label("%d gold" % Game.gold(), 30, Color(1.0, 0.85, 0.3), true))
	v.add_child(UI.button("Play", show_class_select, 110))
	v.add_child(UI.button("Permanent Upgrades", show_shop.bind(0)))
	var version_label := UI.label("Version %s" % ProjectSettings.get_setting("application/config/version", "?"), 22, Color(0.5, 0.53, 0.6), true)
	v.add_child(UI.button("Check for Updates", func():
		if OS.has_feature("web"):
			JavaScriptBridge.eval("if(window.DnDAndroid) window.DnDAndroid.checkForUpdates();")
		else:
			version_label.text = "Updates are available in the Android app.", 72))
	v.add_child(version_label)


# ---------------------------------------------------------------- hero select

func show_class_select() -> void:
	var v := _new_screen()
	_header(v, "Choose Hero", show_title)
	v.add_child(UI.label("Every level starts you at character level 1. Permanent upgrades carry over.", 24, Color(0.7, 0.74, 0.82)))
	for id in Data.CLASS_ORDER:
		var c: Dictionary = Data.CLASSES[id]
		var body := "%s\nHP %d  -  Armor %d  -  Speed %d\n%s" % [c.desc, int(c.hp), int(c.armor), int(c.speed), c.ability_desc]
		var card := UI.card(c.name, body, c.color, 270, show_levels.bind(id))
		var content: HBoxContainer = card.get_meta("content")
		var p := _preview(id, Vector2(130, 200), 2.2)
		content.add_child(p)
		content.move_child(p, 0)
		v.add_child(card)


# ---------------------------------------------------------------- level select

func show_levels(class_id: String) -> void:
	Game.data.last_class = class_id
	Game.save()
	var c: Dictionary = Data.CLASSES[class_id]
	var v := _new_screen()
	_header(v, c.name, show_class_select)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 14
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for i in Data.level_count():
		var L := Data.level(i)
		var locked := i >= Game.unlocked()
		var body := ""
		if locked:
			body = "Locked - clear level %d to unlock." % i
		else:
			body = "%d waves  -  difficulty %d/10  -  about %d level-ups\nReward: %d gold" % [L.waves, L.difficulty, L.levelups, L.gold]
			var who: Array = []
			for cid in Game.cleared_by(i):
				who.append(Data.CLASSES[cid].name)
			if not who.is_empty():
				body += "\nCleared as: " + ", ".join(who)
		var title := "%d. %s" % [i + 1, L.name]
		var accent: Color = c.color
		if locked:
			accent = Color(0.5, 0.52, 0.58)
		elif Game.cleared_by(i).has(class_id):
			accent = Color(0.5, 1.0, 0.6)
		var card := UI.card(title, body, accent, 130 if locked else 196, start_level.bind(i, class_id))
		card.disabled = locked
		list.add_child(card)


func start_level(level: int, class_id: String) -> void:
	if screen:
		screen.queue_free()
		screen = null
	arena = Arena.new()
	arena.setup(level, class_id)
	arena.autoplay = autotest
	arena.finished.connect(_on_arena_finished)
	add_child(arena)


func _on_arena_finished(action: String, level: int, class_id: String) -> void:
	if arena:
		arena.queue_free()
		arena = null
	if action == "quit":
		_autotest_next()
		return
	if action == "retry":
		start_level.call_deferred(level, class_id)
	else:
		show_levels(class_id)


# ---------------------------------------------------------------- shop

func show_shop(scroll_to: int = 0) -> void:
	var v := _new_screen()
	_header(v, "Upgrades", show_title)
	v.add_child(UI.label("Permanent bonuses for every hero in every level.", 24, Color(0.7, 0.74, 0.82)))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 14
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for u in Data.PERM_UPGRADES:
		var rank := Game.perm_rank(u.id)
		var maxed := rank >= int(u.max)
		var panel := PanelContainer.new()
		list.add_child(panel)
		var h := HBoxContainer.new()
		panel.add_child(h)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 4)
		h.add_child(col)
		col.add_child(UI.label("%s   %d/%d" % [u.name, rank, int(u.max)], 30, Color(0.6, 0.85, 1.0)))
		col.add_child(UI.label(u.desc, 23, Color(0.78, 0.8, 0.86)))
		var cost := Game.perm_cost(u.id)
		var id: String = u.id
		var b := UI.button("MAX" if maxed else "%d g" % cost, func():
			if Game.buy_perm(id):
				show_shop(int(scroll.scroll_vertical)), 84)
		b.custom_minimum_size.x = 170
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = maxed or Game.gold() < cost
		h.add_child(b)
	if scroll_to > 0:
		_restore_scroll(scroll, scroll_to)


func _restore_scroll(scroll: ScrollContainer, value: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(scroll):
		scroll.scroll_vertical = value


# ---------------------------------------------------------------- headless balance check
# godot --headless --fixed-fps 20 --path game -- --autotest [level number] [class ...]

func _run_autotest(args: PackedStringArray) -> void:
	autotest = true
	Game.persist = false
	Game.data = Game._defaults()
	var level := 0
	var classes: Array = []
	for a in args:
		if a.is_valid_int():
			level = int(a) - 1
		elif a.begins_with("perm="):
			for u in Data.PERM_UPGRADES:
				if u.id != "second_wind":
					Game.data.perm[u.id] = mini(int(a.substr(5)), int(u.max))
		elif Data.CLASSES.has(a):
			classes.append(a)
	if classes.is_empty():
		classes = Data.CLASS_ORDER.duplicate()
	for c in classes:
		_autotest_runs.append([level, c])
	_autotest_next()


func _autotest_next() -> void:
	if _autotest_runs.is_empty():
		get_tree().quit()
		return
	var run: Array = _autotest_runs.pop_front()
	start_level.call_deferred(run[0], run[1])


func _shot_and_quit(path: String, frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", ProjectSettings.globalize_path(path))
	get_tree().quit()


func _force_levelup() -> void:
	for i in 20:
		await get_tree().process_frame
	arena.pending_levelups = 2
	arena.char_level = 3
