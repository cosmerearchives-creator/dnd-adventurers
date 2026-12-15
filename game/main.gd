extends Node
## Menus and the run: pick an element, then fight nine rounds.

const Data = preload("res://data.gd")
const UI = preload("res://ui.gd")
const Arena = preload("res://arena.gd")

var ui_layer: CanvasLayer
var screen: Control
var arena: Node2D
var rng := RandomNumberGenerator.new()
var round_index := 0
var elements: Array = []

var autotest := false
var autotest_runs := 0
var shots := false


func _ready() -> void:
	rng.randomize()
	RenderingServer.set_default_clear_color(Color(0.09, 0.05, 0.07))
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 1
	add_child(ui_layer)
	var args := OS.get_cmdline_user_args()
	if args.has("--autotest"):
		autotest = true
		Game.persist = false
		autotest_runs = 1
		for a in args:
			if a.is_valid_int():
				autotest_runs = int(a)
		start_run()
		return
	if args.has("--shots"):
		_take_shots()
		return
	if args.has("--spelltest"):
		_spell_test.call_deferred()
		return
	show_title()


func _new_screen() -> VBoxContainer:
	_clear_screen()
	screen = Control.new()
	screen.theme = Game.theme
	ui_layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.05, 0.07)
	screen.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	screen.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 1100
	center.add_child(v)
	return v


func _clear_screen() -> void:
	if screen:
		screen.queue_free()
		screen = null


func _narrow_box(parent: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 440
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(box)
	return box


func show_title() -> void:
	var v := _new_screen()
	v.add_child(UI.label("CINDER CIRCLE", 92, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label("Pick an element. Knock them into the fire.", 28, Color(0.9, 0.82, 0.8), true))
	var box := _narrow_box(v)
	box.add_child(UI.button("New Run", start_run, 104))
	box.add_child(UI.button("Practice Range", start_practice, 72))
	box.add_child(UI.button("How to Play", show_help, 72))
	box.add_child(UI.button("Sound: On" if Game.data.sound else "Sound: Off", func():
		Game.data.sound = not Game.data.sound
		Game.save()
		show_title(), 72))
	if OS.has_feature("web"):
		box.add_child(UI.button("Check for Updates", func():
			JavaScriptBridge.eval("if(window.DnDAndroid) window.DnDAndroid.checkForUpdates();"), 72))
	else:
		box.add_child(UI.button("Quit", func(): get_tree().quit(), 72))
	var note := "Version %s" % ProjectSettings.get_setting("application/config/version", "?")
	if int(Game.data.best_round) > 0:
		note += "   |   Best: round %d/%d   |   Victories: %d" % [int(Game.data.best_round), Data.ROUNDS.size(), int(Game.data.wins)]
	v.add_child(UI.label(note, 20, Color(0.6, 0.52, 0.55), true))


func show_help() -> void:
	var v := _new_screen()
	v.add_child(UI.label("How to Play", 52, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label("You and two allies fight nine rounds against monsters and rival wizards. Attacks shove. Lava burns. The more hurt you are, the further you fly, and the circle shrinks if a fight drags on. Pick Fire (burning damage), Plasma (wild damage rolls) or Grass (heals while it hurts); your allies take the other two. Your side hits a little harder every round.\n\nEvery attack starts at you and flies the way you face.\nPhone: left thumb moves, right thumb turns you. Tap the big button to attack. Hold it and swipe: right is your slow attack, down melee, left utility, up ultimate. Small buttons are movement and shield.\nPC: WASD moves, mouse aims. Left click attack, right click slow attack, E melee, Space movement, Q utility, F ultimate, Shift shield. Hold Z or C to bend your shots.\nController: left stick moves, right stick aims, A attack, X slow attack, B melee, RB movement, D-pad up utility, Y ultimate, LB shield. Hold the triggers to bend your shots left or right.", 24))
	v.add_child(UI.button("Back", show_title, 80))


func start_run() -> void:
	round_index = 0
	show_element_pick()


func start_practice() -> void:
	_clear_screen()
	arena = Arena.new()
	arena.practice = true
	arena.elements = ["fire"]
	arena.finished.connect(_on_round_finished)
	add_child(arena)


func show_element_pick() -> void:
	if autotest:
		_choose(Data.ELEMENT_ORDER[rng.randi() % 3])
		return
	var v := _new_screen()
	v.add_child(UI.label("Choose your element", 52, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label("Your two allies take the other two.", 26, Color(0.9, 0.82, 0.8), true))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for el in Data.ELEMENT_ORDER:
		var info: Dictionary = Data.ELEMENTS[el]
		var lines: Array = [info.tag, ""]
		for slot in Data.SLOTS - 1:
			lines.append("%s: %s" % [Data.SLOT_NAMES[slot], Data.ABILITIES[info.kit[slot]].name])
		var card := UI.card(info.name, "\n".join(lines), info.color, 470, _choose.bind(el))
		card.custom_minimum_size.x = 350
		row.add_child(card)


func _choose(element: String) -> void:
	# A second tap on the same frame must not start a second round.
	if arena:
		return
	elements = [element]
	for el in Data.ELEMENT_ORDER:
		if el != element:
			elements.append(el)
	Game.sfx("pick")
	if autotest:
		start_round.call_deferred()
	else:
		start_round()


## Between rounds.
func show_next() -> void:
	if autotest:
		start_round.call_deferred()
		return
	var def: Dictionary = Data.ROUNDS[round_index]
	var v := _new_screen()
	v.add_child(UI.label("Round %d cleared" % round_index, 56, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label("Next: round %d of %d, %s" % [round_index + 1, Data.ROUNDS.size(), def.name], 28, Color(0.9, 0.82, 0.8), true))
	v.add_child(UI.label("Everyone is healed. Your side hits %d%% harder than in round 1." % int(round(100.0 * (Data.power_for_round(round_index) - 1.0))), 22, Color(0.75, 0.68, 0.7), true))
	var box := _narrow_box(v)
	box.add_child(UI.button("Fight", start_round, 100))


func start_round() -> void:
	_clear_screen()
	arena = Arena.new()
	arena.round_index = round_index
	arena.elements = elements
	arena.autoplay = autotest or shots
	arena.finished.connect(_on_round_finished)
	add_child(arena)


func _on_round_finished(result: String) -> void:
	if autotest:
		print("AUTOTEST round %d %s after %.0fs" % [round_index + 1, result, arena.time])
	arena.queue_free()
	arena = null
	if result == "won":
		Game.data.best_round = maxi(int(Game.data.best_round), round_index + 1)
		if round_index + 1 >= Data.ROUNDS.size():
			Game.data.wins = int(Game.data.wins) + 1
		Game.save()
	if autotest:
		if result == "won" and round_index + 1 < Data.ROUNDS.size():
			round_index += 1
			show_next()
		else:
			autotest_runs -= 1
			if autotest_runs > 0:
				start_run()
			else:
				get_tree().quit()
		return
	if result == "quit":
		show_title()
	elif result == "lost":
		_show_end("Your Circle Fell", "You reached round %d of %d." % [round_index + 1, Data.ROUNDS.size()])
	elif round_index + 1 >= Data.ROUNDS.size():
		_show_end("The Archmage Is Ash", "All nine rounds cleared. The circle is yours.")
	else:
		round_index += 1
		show_next()


func _show_end(title: String, body: String) -> void:
	var v := _new_screen()
	v.add_child(UI.label(title, 68, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label(body, 30, Color.WHITE, true))
	var box := _narrow_box(v)
	box.add_child(UI.button("New Run", start_run, 100))
	box.add_child(UI.button("Main Menu", show_title, 72))


# godot --path game -- --shots   saves screenshots to the user folder, then quits.
func _take_shots() -> void:
	shots = true
	Game.persist = false
	show_title()
	await _shot("title")
	start_run()
	await _shot("pick")
	for r in [2, 4, 6]:
		round_index = r
		elements = ["fire", "plasma", "grass"]
		if arena:
			arena.queue_free()
		start_round()
		await get_tree().create_timer(4.0).timeout
		await _shot("round%d" % (r + 1))
		if r == 4:
			arena.touch_mode = true
			arena.radial_id = 99
			arena.radial_t = 1.0
			arena.radial_sel = Data.SECONDARY
			arena.radial_vec = Vector2(60, 0)
			arena.me.facing = Vector2(1, -0.3).normalized()
			await _shot("touch_radial")
			arena.radial_id = -1
			await _shot("touch_idle")
	get_tree().quit()


func _shot(label: String) -> void:
	for i in 10:
		await get_tree().process_frame
	var path := "user://shot_%s.png" % label
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", ProjectSettings.globalize_path(path))


## godot --path game -- --spelltest   fires every ability at the practice dummies and prints what happened.
func _spell_test() -> void:
	Game.persist = false
	start_practice()
	await get_tree().process_frame
	await get_tree().process_frame
	for el in Data.ELEMENT_ORDER:
		for slot in Data.SLOTS - 1:
			for aim_dir in [Vector2.RIGHT, Vector2.UP]:
				arena.practice_reset()
				arena.practice_element(el)
				await get_tree().process_frame
				var me = arena.me
				me.pos = Vector2.ZERO
				me.hp = 40.0
				me.facing = aim_dir
				arena._cast(me, slot, aim_dir * 100.0)
				for i in 120:
					arena._update_actor(me, 1.0 / 60.0)
					for d in arena.actors:
						if d.kind == "dummy":
							arena._update_actor(d, 1.0 / 60.0)
					arena._update_shots(1.0 / 60.0)
					arena._update_zones(1.0 / 60.0)
				var hp := []
				for d in arena.actors:
					if d.kind == "dummy":
						hp.append(snappedf(d.hp, 0.1))
				print("SPELLTEST %s %s facing %s dummies %s me %.1f zones %d" % [el, Data.SLOT_NAMES[slot], aim_dir, hp, me.hp, arena.zones.size()])
	get_tree().quit()
