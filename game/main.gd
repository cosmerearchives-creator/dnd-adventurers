extends Node
## Menus, the spell draft and the run: nine rounds, one pick before each.

const Data = preload("res://data.gd")
const UI = preload("res://ui.gd")
const Arena = preload("res://arena.gd")

var ui_layer: CanvasLayer
var screen: Control
var arena: Node2D
var rng := RandomNumberGenerator.new()
var round_index := 0
var loadouts: Array = []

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
	v.add_child(UI.label("Draft your spells. Knock them into the fire.", 28, Color(0.9, 0.82, 0.8), true))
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
	v.add_child(UI.label("You and two allies fight nine rounds against monsters and rival wizards. Spells shove. Lava burns. The more hurt you are, the further you fly, and the circle shrinks if a fight drags on.\n\nBefore each round you pick one spell: learn a new one, make one stronger, or swap it. Win a round and everyone is healed. Lose all three wizards and the run is over.\n\nPhone: the left thumb moves. The right thumb turns you and you keep facing that way when you let go. Tap a spell to fire it where you face; hold it to keep firing. Push the right stick further to throw ground spells further.\nPC: WASD or arrows move and the mouse turns you. Left click or Q, right click or E, Space, and R cast. Esc pauses.", 27))
	v.add_child(UI.button("Back", show_title, 80))


func start_run() -> void:
	round_index = 0
	loadouts = [Data.empty_loadout(), Data.empty_loadout(), Data.empty_loadout()]
	show_draft()


func start_practice() -> void:
	_clear_screen()
	arena = Arena.new()
	arena.practice = true
	arena.loadouts = [{"spells": ["ember", "star", "blink", "mirror"], "levels": [1, 1, 1, 1]}]
	arena.finished.connect(_on_round_finished)
	add_child(arena)


func show_draft() -> void:
	# Allies pick for themselves. A friend's device will do this in co-op.
	for i in range(1, 3):
		var theirs := Data.offers(loadouts[i], rng)
		Data.take(loadouts[i], theirs[rng.randi() % theirs.size()])
	var offers := Data.offers(loadouts[0], rng)
	if autotest:
		Data.take(loadouts[0], offers[rng.randi() % offers.size()])
		start_round.call_deferred()
		return
	var v := _new_screen()
	var def: Dictionary = Data.ROUNDS[round_index]
	v.add_child(UI.label("Choose your first bolt" if round_index == 0 else "Choose a spell", 48, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label("Next: round %d of %d, %s" % [round_index + 1, Data.ROUNDS.size(), def.name], 26, Color(0.9, 0.82, 0.8), true))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for offer in offers:
		var spell: Dictionary = Data.SPELLS[offer.id]
		var tag: String = "New %s" % Data.SLOT_NAMES[offer.slot]
		if offer.kind == "up":
			tag = "Stronger %s, level %d" % [Data.SLOT_NAMES[offer.slot], offer.level]
		elif offer.kind == "swap":
			tag = "Replaces %s" % Data.SPELLS[loadouts[0].spells[offer.slot]].name
		var body: String = "%s\n\n%s\n\nRecharges in %.1fs" % [tag, spell.desc, spell.cd * (1.0 - 0.1 * (offer.level - 1))]
		var card := UI.card(spell.name, body, spell.color, 330, _pick.bind(offer))
		card.custom_minimum_size.x = 350
		row.add_child(card)
	var owned: Array = []
	for slot in 4:
		var id: String = loadouts[0].spells[slot]
		if id != "":
			owned.append("%s %s" % [Data.SPELLS[id].name, "*".repeat(loadouts[0].levels[slot])])
	v.add_child(UI.label("Your spells: " + (", ".join(owned) if not owned.is_empty() else "none yet"), 24, Color(0.75, 0.68, 0.7), true))


func _pick(offer: Dictionary) -> void:
	# A second tap on the same frame must not start a second round.
	if arena:
		return
	Data.take(loadouts[0], offer)
	Game.sfx("pick")
	start_round()


func start_round() -> void:
	_clear_screen()
	arena = Arena.new()
	arena.round_index = round_index
	arena.loadouts = loadouts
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
			show_draft()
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
		show_draft()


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
	await _shot("draft")
	for r in [2, 4, 6]:
		round_index = r
		loadouts = [
			{"spells": ["ember", "star", "blink", "mirror"], "levels": [2, 2, 1, 1]},
			{"spells": ["rime", "gale", "rush", "mend"], "levels": [2, 1, 1, 1]},
			{"spells": ["sickle", "quake", "tether", "stone"], "levels": [1, 2, 1, 1]},
		]
		if arena:
			arena.queue_free()
		start_round()
		await get_tree().create_timer(4.0).timeout
		await _shot("round%d" % (r + 1))
	get_tree().quit()


func _shot(label: String) -> void:
	for i in 10:
		await get_tree().process_frame
	var path := "user://shot_%s.png" % label
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", ProjectSettings.globalize_path(path))


## godot --path game -- --spelltest   checks that aimed spells only land where you face.
func _spell_test() -> void:
	Game.persist = false
	start_practice()
	await get_tree().process_frame
	await get_tree().process_frame
	for t in [["star", Vector2.RIGHT], ["star", Vector2.UP], ["quake", Vector2.RIGHT], ["quake", Vector2.LEFT], ["briar", Vector2.RIGHT], ["briar", Vector2.UP]]:
		arena.practice_reset()
		await get_tree().process_frame
		var me = arena.me
		me.pos = Vector2.ZERO
		me.spells[1] = t[0]
		me.levels[1] = 1
		me.cds[1] = 0.0
		arena._cast(me, 1, t[1] * 100.0)
		for i in 90:
			arena._update_shots(1.0 / 60.0)
			arena._update_zones(1.0 / 60.0)
		var hp := []
		for d in arena.actors:
			if d.kind == "dummy":
				hp.append(snappedf(d.hp, 0.1))
		print("SPELLTEST ", t[0], " facing ", t[1], " dummy hp ", hp, " zones ", arena.zones.size(), " shots ", arena.shots.size())
	get_tree().quit()
