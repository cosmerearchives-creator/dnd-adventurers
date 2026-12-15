extends Node
## Menus, the ability races, the arena run (nine rounds) and the adventure.

const Data = preload("res://data.gd")
const UI = preload("res://ui.gd")
const Arena = preload("res://arena.gd")
const Practice = preload("res://practice.gd")

var ui_layer: CanvasLayer
var screen: Control
var back_action := Callable()  # what B / Escape does on the current screen
var arena: Node2D
var rng := RandomNumberGenerator.new()
var round_index := 0
var kits: Array = []    # seven ability ids per team member, you first
var levels: Array = []  # ability levels per team member (arena)

# The ability draft: every slot is a race for one of its three versions.
const DRAFT_LIMIT := 10.0
const ALLY_LEAN := {1: "grass", 2: "plasma"}
var drafting := false
var draft_slot := 0
var draft_order: Array = []  # the slots being raced for, in order
var draft_i := 0
var draft_mode := "arena"    # "arena" (one slot before each round) or "adventure" (all six, once)
var draft_claims := {}  # ability id -> team member
var draft_picks: Array = []
var draft_time := 0.0
var draft_ai_t := [0.0, 0.0, 0.0]
var draft_next_t := -1.0
var draft_cards := {}
var draft_log: Label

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
	if args.has("--drafttest"):
		_draft_test.call_deferred()
		return
	if args.has("--padtest"):
		_pad_test.call_deferred()
		return
	if args.has("--advshots"):
		_adv_shots.call_deferred()
		return
	if args.has("--adventuretest"):
		_adventure_test.call_deferred()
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
	back_action = Callable()
	UI.focus_first.call_deferred(screen)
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


func show_title(on_sound: bool = false) -> void:
	var v := _new_screen()
	v.add_child(UI.label("CINDER CIRCLE", 68, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label("Race for your abilities. Knock them into the fire.", 24, Color(0.9, 0.82, 0.8), true))
	var box := _narrow_box(v)
	box.add_child(UI.button("Arena", start_run, 72))
	box.add_child(UI.button("Adventure", show_adventure_menu, 72))
	box.add_child(UI.button("Practice Range", start_practice, 56))
	box.add_child(UI.button("How to Play", show_help, 56))
	var sound := UI.button("Sound: On" if Game.data.sound else "Sound: Off", func():
		Game.data.sound = not Game.data.sound
		Game.save()
		show_title(true), 56)
	if on_sound:
		sound.set_meta("default_focus", true)
	box.add_child(sound)
	if OS.has_feature("web"):
		box.add_child(UI.button("Check for Updates", func():
			JavaScriptBridge.eval("if(window.DnDAndroid) window.DnDAndroid.checkForUpdates();"), 56))
	else:
		box.add_child(UI.button("Quit", func(): get_tree().quit(), 56))
	var note := "Version %s" % ProjectSettings.get_setting("application/config/version", "?")
	if int(Game.data.best_round) > 0:
		note += "   |   Best: round %d/%d   |   Victories: %d" % [int(Game.data.best_round), Data.ROUNDS.size(), int(Game.data.wins)]
	v.add_child(UI.label(note, 20, Color(0.6, 0.52, 0.55), true))


func show_help() -> void:
	var v := _new_screen()
	v.add_child(UI.label("How to Play", 44, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label("Arena: you and two allies fight nine rounds against monsters and rival wizards. Attacks shove, lava burns, and the more hurt you are the further you fly. Before each round you race your allies for an ability: Fire (burning damage), Plasma (wild damage rolls) or Grass (heals while it hurts). Picking an ability you already own levels it up.\nAdventure: explore an island with your allies, wake monster camps and beat the boss. Kills give experience, and every level you strengthen one ability. Your levels are saved.\n\nYou face the way you walk, and every attack flies that way.\nPhone: left thumb walks. Tap the big button to attack. Hold it and swipe: right is your slow attack, down melee, left utility, up ultimate. Small buttons are movement and shield.\nPC: WASD walks. Left click attack, right click slow attack, E melee, Space movement, Q utility, F ultimate, Shift shield. Hold Z or C to bend your shots.\nController: left stick walks, A attack, X slow attack, B melee, RB movement, D-pad up utility, Y ultimate, LB shield. Hold the triggers to bend your shots left or right.\nMenus: left stick or D-pad to choose, A to confirm, B to go back. Start pauses.", 21))
	back_action = show_title
	v.add_child(UI.button("Back", show_title, 56))


func start_run() -> void:
	round_index = 0
	kits = [["", "", "", "", "", "", "ward"], ["", "", "", "", "", "", "ward"], ["", "", "", "", "", "", "ward"]]
	levels = [[1, 1, 1, 1, 1, 1, 1], [1, 1, 1, 1, 1, 1, 1], [1, 1, 1, 1, 1, 1, 1]]
	_start_arena_race()


## Before every arena round the team races for one slot.
func _start_arena_race() -> void:
	var slot: int = Data.ARENA_PICKS[round_index]
	if autotest:
		var order := Data.versions(slot)
		order.shuffle()
		_apply_picks([order[0], order[1], order[2]], slot)
		start_round.call_deferred()
		return
	draft_mode = "arena"
	draft_order = [slot]
	_start_race()


func _start_race() -> void:
	draft_picks = [[], [], []]
	draft_i = 0
	draft_slot = draft_order[0]
	drafting = true
	_begin_slot()


## Taking what you already have levels it up; taking something else replaces it at level 1.
func _apply_picks(picks: Array, slot: int) -> void:
	for m in 3:
		if kits[m][slot] == picks[m]:
			levels[m][slot] = mini(int(levels[m][slot]) + 1, Data.MAX_LEVEL_ARENA)
		else:
			kits[m][slot] = picks[m]
			levels[m][slot] = 1


func start_practice() -> void:
	_clear_screen()
	arena = Arena.new()
	arena.practice = true
	arena.kits = [Data.kit("fire")]
	arena.finished.connect(_on_round_finished)
	add_child(arena)


func _begin_slot() -> void:
	draft_claims.clear()
	draft_cards.clear()
	draft_time = 0.0
	draft_next_t = -1.0
	# The computer-controlled allies take a moment to decide, and each has a favourite element.
	draft_ai_t = [0.0, rng.randf_range(0.9, 3.2), rng.randf_range(1.4, 4.0)]
	var v := _new_screen()
	v.add_child(UI.label("Pick your %s" % Data.SLOT_NAMES[draft_slot], 52, Color(1.0, 0.62, 0.25), true))
	if draft_mode == "arena":
		var round_name: String = Data.ROUNDS[round_index].name
		v.add_child(UI.label("Round %d of %d, %s. A race: the first to grab one keeps it." % [round_index + 1, Data.ROUNDS.size(), round_name], 26, Color(0.9, 0.82, 0.8), true))
	else:
		v.add_child(UI.label("A race: the first to grab one keeps it. Ability %d of %d." % [draft_i + 1, draft_order.size()], 26, Color(0.9, 0.82, 0.8), true))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for id in Data.versions(draft_slot):
		var ab: Dictionary = Data.ABILITIES[id]
		var note := ""
		if draft_mode == "arena" and kits[0][draft_slot] == id:
			var next_level: int = mini(int(levels[0][draft_slot]) + 1, Data.MAX_LEVEL_ARENA)
			note = "You have this: it becomes level %d.\n\n" % next_level if next_level > int(levels[0][draft_slot]) else "You have this at the top level.\n\n"
		var card := UI.card(ab.name, "%s%s\n\n%s" % [note, ab.desc, Practice.stats(id)], Data.element_color(ab.el), 330, _grab.bind(id))
		card.custom_minimum_size.x = 350
		row.add_child(card)
		draft_cards[id] = card
	draft_log = UI.label("", 24, Color(0.85, 0.8, 0.8), true)
	v.add_child(draft_log)
	var have: Array = []
	if draft_mode == "arena":
		for slot in Data.SLOTS - 1:
			if kits[0][slot] != "":
				have.append("%s %s" % [Data.ABILITIES[kits[0][slot]].name, "*".repeat(int(levels[0][slot]))])
	else:
		for id in draft_picks[0]:
			have.append(Data.ABILITIES[id].name)
	v.add_child(UI.label("Your abilities: " + (", ".join(have) if not have.is_empty() else "none yet"), 22, Color(0.75, 0.68, 0.7), true))


## The player taps a card.
func _grab(id: String) -> void:
	if drafting and not draft_claims.has(id) and not _has_pick(0):
		_claim(0, id)


func _has_pick(member: int) -> bool:
	return draft_picks[member].size() > draft_i


func _claim(member: int, id: String) -> void:
	draft_claims[id] = member
	draft_picks[member].append(id)
	var card: Button = draft_cards[id]
	var had_focus := card.has_focus()
	card.disabled = true
	if had_focus:
		UI.focus_first(screen)
	var column: VBoxContainer = card.get_meta("content").get_child(0)
	column.add_child(UI.label("YOURS" if member == 0 else "Taken by %s" % Data.TEAM_NAMES[member], 26, Color(1.0, 0.85, 0.4) if member == 0 else Color(0.9, 0.5, 0.5)))
	if member != 0:
		card.modulate = Color(1, 1, 1, 0.45)
	Game.sfx("pick")
	# The last one left goes to whoever has not picked.
	if draft_claims.size() == 2:
		for id2 in Data.versions(draft_slot):
			if not draft_claims.has(id2):
				for m in 3:
					if not _has_pick(m):
						_claim(m, id2)
				return
	if draft_claims.size() == 3:
		draft_next_t = 1.2


func _ai_pick(member: int) -> void:
	var options: Array = []
	for id in Data.versions(draft_slot):
		if not draft_claims.has(id):
			options.append(id)
	if options.is_empty():
		return
	var pick: String = options[rng.randi() % options.size()]
	for id in options:
		if Data.ABILITIES[id].el == ALLY_LEAN[member] and rng.randf() < 0.65:
			pick = id
	_claim(member, pick)


func _unhandled_input(event: InputEvent) -> void:
	if screen and back_action.is_valid() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back_action.call()


func _process(delta: float) -> void:
	if not drafting:
		return
	if draft_next_t >= 0.0:
		draft_next_t -= delta
		if draft_next_t < 0.0:
			draft_i += 1
			if draft_i >= draft_order.size():
				_finish_draft()
			else:
				draft_slot = draft_order[draft_i]
				_begin_slot()
		return
	draft_time += delta
	for m in [1, 2]:
		if not _has_pick(m) and draft_time >= draft_ai_t[m]:
			_ai_pick(m)
			if draft_next_t >= 0.0:
				return
	# Someone who dithers gets whatever is left.
	if draft_time > DRAFT_LIMIT and not _has_pick(0):
		var left: Array = Data.versions(draft_slot).filter(func(id): return not draft_claims.has(id))
		if not left.is_empty():
			_claim(0, left[rng.randi() % left.size()])
	if is_instance_valid(draft_log):
		draft_log.text = _who_picked()


func _who_picked() -> String:
	var lines: Array = []
	for id in draft_claims:
		if draft_claims[id] != 0:
			lines.append("%s took %s." % [Data.TEAM_NAMES[draft_claims[id]], Data.ABILITIES[id].name])
	return "  ".join(lines)


func _finish_draft() -> void:
	drafting = false
	if draft_mode == "arena":
		var picks: Array = []
		for m in 3:
			picks.append(draft_picks[m][0])
		_apply_picks(picks, draft_slot)
		start_round()
		return
	# Adventure: the kits are kept, and abilities start at level 1.
	var adv_kits: Array = draft_picks
	for m in 3:
		adv_kits[m].append("ward")
	Game.data.adventure = {"kits": adv_kits, "levels": [[1, 1, 1, 1, 1, 1, 1], [1, 1, 1, 1, 1, 1, 1], [1, 1, 1, 1, 1, 1, 1]],
		"level": 1, "xp": 0, "points": 0}
	Game.save()
	start_adventure()


func start_round() -> void:
	drafting = false
	_clear_screen()
	arena = Arena.new()
	arena.round_index = round_index
	arena.kits = kits
	arena.levels = levels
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
			_start_arena_race()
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
		_start_arena_race()


## The adventure's saved state, with the numbers the save file turned into decimals put back.
func _adventure_save() -> Dictionary:
	var adv: Dictionary = Game.data.adventure
	if adv.is_empty():
		return adv
	adv.level = int(adv.level)
	adv.xp = int(adv.xp)
	adv.points = int(adv.points)
	for row in adv.levels:
		for i in row.size():
			row[i] = int(row[i])
	return adv


func show_adventure_menu() -> void:
	var adv := _adventure_save()
	if adv.is_empty():
		_start_adventure_race()
		return
	var v := _new_screen()
	v.add_child(UI.label("Adventure", 64, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label("Level %d   |   %d ability point(s) to spend" % [adv.level, adv.points], 26, Color(0.9, 0.82, 0.8), true))
	var box := _narrow_box(v)
	box.add_child(UI.button("Continue", start_adventure, 100))
	box.add_child(UI.button("New Adventure", _start_adventure_race, 72))
	box.add_child(UI.button("Back", show_title, 72))
	back_action = show_title


func _start_adventure_race() -> void:
	draft_mode = "adventure"
	draft_order = [0, 1, 2, 3, 4, 5]
	_start_race()


func start_adventure() -> void:
	var adv := _adventure_save()
	_clear_screen()
	arena = Arena.new()
	arena.adventure = true
	arena.adv = adv
	arena.kits = adv.kits
	arena.levels = adv.levels
	arena.autoplay = autotest
	arena.finished.connect(_on_adventure_finished)
	add_child(arena)


func _on_adventure_finished(result: String) -> void:
	var adv := _adventure_save()
	arena.queue_free()
	arena = null
	if autotest:
		print("ADVENTURETEST %s level %d xp %d" % [result, adv.level, adv.xp])
		get_tree().quit()
		return
	if result == "quit":
		show_title()
	elif result == "lost":
		_show_end("You Fell", "Your levels are kept. Heal up and try the island again.", true)
	else:
		adv.points = int(adv.points) + 2
		Game.save()
		_show_end("The Warden Falls", "Island cleared. You gained 2 ability points; spend them from the pause menu next time.", true)


func _show_end(title: String, body: String, adventure_end: bool = false) -> void:
	var v := _new_screen()
	v.add_child(UI.label(title, 68, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label(body, 30, Color.WHITE, true))
	var box := _narrow_box(v)
	if adventure_end:
		box.add_child(UI.button("Back to the Island", show_adventure_menu, 100))
	else:
		box.add_child(UI.button("New Arena Run", start_run, 100))
	box.add_child(UI.button("Main Menu", show_title, 72))


# godot --path game -- --shots   saves screenshots to the user folder, then quits.
func _take_shots() -> void:
	shots = true
	Game.persist = false
	show_title()
	await _shot("title")
	show_help()
	await _shot("help")
	start_run()
	await _shot("pick")
	for r in [2, 4, 6]:
		round_index = r
		kits = [Data.kit("fire"), Data.kit("plasma"), Data.kit("grass")]
		if arena:
			arena.queue_free()
		start_round()
		await get_tree().create_timer(4.0).timeout
		await _shot("round%d" % (r + 1))
		if r == 6:
			arena.queue_free()
			start_practice()
			await get_tree().create_timer(0.5).timeout
			arena.practice_focus = "fireball"
			arena.toggle_pause()
			await _shot("practice_menu")
			get_tree().quit()
			return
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


## godot --path game -- --drafttest   plays through the ability race, picking the middle card every time.
func _draft_test() -> void:
	Game.persist = false
	start_run()
	while drafting:
		await get_tree().create_timer(0.4 + rng.randf() * 3.0).timeout
		if drafting and not _has_pick(0):
			var opts := Data.versions(draft_slot)
			_grab(opts[rng.randi() % 3])
	await get_tree().process_frame
	for m in 3:
		var names := []
		for id in kits[m]:
			names.append(id)
		print("DRAFTTEST ", Data.TEAM_NAMES[m], " ", names)
	get_tree().quit()


## godot --path game --fixed-fps 30 -- --adventuretest   the computer plays the island for up to ten minutes of game time.
func _adventure_test() -> void:
	Game.persist = false
	autotest = true
	var up: Array = []
	for m in 3:
		up.append([1, 1, 1, 1, 1, 1, 1])
	Game.data.adventure = {"kits": [Data.kit("fire"), Data.kit("plasma"), Data.kit("grass")], "levels": up, "level": 1, "xp": 0, "points": 0}
	start_adventure()
	while arena != null and is_instance_valid(arena) and arena.time < 600.0:
		await get_tree().process_frame
	if arena != null and is_instance_valid(arena):
		var alive := 0
		for a in arena.actors:
			if a.alive and a.team == 1:
				alive += 1
		var mine := 0
		for a in arena.actors:
			if a.alive and a.team == 0:
				mine += 1
		var bh := -1.0
		if arena.boss_ref != null:
			bh = arena.boss_ref.hp
		print("ADVENTURETEST timeout level %d xp %d foes left %d allies alive %d boss hp %.0f time %.0f" % [Game.data.adventure.level, Game.data.adventure.xp, alive, mine, bh, arena.time])
		get_tree().quit()


## godot --path game -- --advshots   screenshots of the island and the level-up menu.
func _adv_shots() -> void:
	shots = true
	Game.persist = false
	var up: Array = []
	for m in 3:
		up.append([1, 2, 1, 1, 3, 1, 1])
	var mine: Array = Data.kit("fire")
	mine[1] = Data.versions(1)[1]
	mine[2] = Data.versions(2)[2]
	mine[3] = Data.versions(3)[1]
	Game.data.adventure = {"kits": [mine, Data.kit("plasma"), Data.kit("grass")], "levels": up, "level": 3, "xp": 25, "points": 2}
	start_adventure()
	await get_tree().create_timer(1.0).timeout
	arena.me.pos = Vector2(330, 60)
	arena.cam.position = arena.me.pos
	await get_tree().create_timer(2.5).timeout
	await _shot("adv_island")
	arena.toggle_pause()
	await _shot("adv_menu")
	get_tree().quit()


## godot --path game -- --padtest   drives the menus and the walking with made-up controller input.
func _pad_test() -> void:
	Game.persist = false
	Game.data.adventure = {}
	show_title()
	await _wait(0.3)
	_report("title")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_report("down x3")
	await _pad(JOY_BUTTON_A)
	_report("A (How to Play)")
	await _pad(JOY_BUTTON_B)
	_report("B")
	await _pad(JOY_BUTTON_A)
	_report("A on Arena")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_report("right")
	await _pad(JOY_BUTTON_A)
	await _wait(6.5)
	print("PADTEST in a round: %s, my abilities %s" % [arena != null, kits[0]])
	if arena == null:
		get_tree().quit()
		return
	# Walk down, then left: the body swings round instead of snapping.
	await _wait(2.0)
	_stick_to(Vector2(0, 1))
	await _wait(0.6)
	print("PADTEST walking down, facing %s" % arena.me.facing.snapped(Vector2(0.1, 0.1)))
	_stick_to(Vector2(-1, 0))
	await _wait(0.06)
	print("PADTEST just after pushing left, facing %s" % arena.me.facing.snapped(Vector2(0.1, 0.1)))
	await _wait(0.5)
	print("PADTEST half a second later, facing %s" % arena.me.facing.snapped(Vector2(0.1, 0.1)))
	_stick_to(Vector2.ZERO)
	await _pad(JOY_BUTTON_START)
	_report("Start (pause)")
	await _pad(JOY_BUTTON_B)
	print("PADTEST after B, paused: %s" % arena.paused)
	await _pad(JOY_BUTTON_START)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)
	_report("Give Up Run")
	arena = null
	start_practice()
	await _wait(0.5)
	await _pad(JOY_BUTTON_START)
	_report("practice menu")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_report("practice down")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_report("practice right")
	await _pad(JOY_BUTTON_A)
	_report("practice equip (focus should stay)")
	print("PADTEST equipped primary: %s" % arena.me.spells[0])
	# A turnaround, one picture for each way.
	await _pad(JOY_BUTTON_B)
	var i := 0
	for dir in [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)]:
		arena.me.facing = dir
		await _wait(0.5)
		await _shot("turn%d" % i)
		i += 1
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _pad(button: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.12)
	await _wait(0.15)


func _stick_to(v: Vector2) -> void:
	for pair in [[JOY_AXIS_LEFT_X, v.x], [JOY_AXIS_LEFT_Y, v.y]]:
		var e := InputEventJoypadMotion.new()
		e.axis = pair[0]
		e.axis_value = pair[1]
		Input.parse_input_event(e)


func _report(label: String) -> void:
	var f := get_viewport().gui_get_focus_owner()
	var text := "nothing"
	if f is Button:
		text = f.text if f.text != "" else "card"
		if f.text == "" and not draft_cards.is_empty():
			for id in draft_cards:
				if draft_cards[id] == f:
					text = "card " + id
	print("PADTEST %-34s focus: %s" % [label, text])
