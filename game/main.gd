extends Node
## Menus, the ability races, the arena run (nine rounds) and the adventure.

const Maps = preload("res://maps.gd")
const Data = preload("res://data.gd")
const UI = preload("res://ui.gd")
const Bugs = preload("res://bugs.gd")
const Arena = preload("res://arena.gd")
const Practice = preload("res://practice.gd")

var ui_layer: CanvasLayer
var screen: Control
var back_action := Callable()  # what B / Escape does on the current screen
var arena: Node2D
var rng := RandomNumberGenerator.new()
var round_index := 0
var run_maps: Array = []  # the arena map for each round of this run
var kits: Array = []    # seven ability ids per team member, you first
var bases: Array = ["", "", ""]  # the bug each team member started as
var bug_next := "arena"  # which race follows the pick of a bug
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
	if args.has("--monstershots"):
		_monster_shots.call_deferred()
		return
	if args.has("--maptest"):
		_map_test.call_deferred()
		return
	if args.has("--hazardtest"):
		_hazard_test.call_deferred()
		return
	if args.has("--perftest"):
		_perf_test.call_deferred()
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
	v.add_child(UI.label("Build your bug. Knock the others into the fire.", 24, Color(0.9, 0.82, 0.8), true))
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
	v.add_child(UI.label("Arena: you and two allies fight nine rounds against wild bugs and rival bugs. Attacks shove, lava burns, and the more hurt you are the further you fly. You pick a bug, then before each round you race your allies for an ability that rebuilds one part of it: Fire (burning damage), Plasma (wild damage rolls) or Grass (heals while it hurts). Picking an ability you already own levels it up.\nAdventure: explore an island with your allies, wake monster camps and beat the boss. Kills give experience, and every level you strengthen one ability. Your levels are saved.\n\nYou face the way you walk, and every attack flies that way.\nPhone: left thumb walks. Tap the big button to attack. Hold it and swipe: right is your slow attack, down melee, left utility, up ultimate. Small buttons are movement and shield.\nPC: WASD walks. Left click attack, right click slow attack, E melee, Space movement, Q utility, F ultimate, Shift shield. Hold Z or C to bend your shots.\nController: left stick walks, A attack, X slow attack, B melee, RB movement, D-pad up utility, Y ultimate, LB shield. Hold the triggers to bend your shots left or right.\nMenus: left stick or D-pad to choose, A to confirm, B to go back. Start pauses.", 21))
	back_action = show_title
	v.add_child(UI.button("Back", show_title, 56))


func start_run() -> void:
	round_index = 0
	run_maps = Maps.run_order(Data.ROUNDS.size())
	kits = [["", "", "", "", "", "", "ward"], ["", "", "", "", "", "", "ward"], ["", "", "", "", "", "", "ward"]]
	levels = [[1, 1, 1, 1, 1, 1, 1], [1, 1, 1, 1, 1, 1, 1], [1, 1, 1, 1, 1, 1, 1]]
	_start_bug_race("arena")


## First of all everyone races for a starting bug: the whole body, until abilities replace parts.
func _start_bug_race(next: String) -> void:
	bug_next = next
	if autotest:
		var order: Array = Data.ELEMENT_ORDER.duplicate()
		order.shuffle()
		bases = order
		_start_arena_race()
		return
	draft_mode = "bug"
	draft_order = [-1]
	_start_race()


## What can be picked in the race on screen: bugs (slot -1) or one slot's abilities.
func _options() -> Array:
	return Data.ELEMENT_ORDER.duplicate() if draft_slot < 0 else Data.versions(draft_slot)


func _el_of(id: String) -> String:
	return id if draft_slot < 0 else Data.ABILITIES[id].el


func _name_of(id: String) -> String:
	return "the %s" % Data.BUGS[id] if draft_slot < 0 else Data.ABILITIES[id].name


## The body the player would have after taking `id`.
func _preview_parts(id: String) -> Dictionary:
	if draft_slot < 0:
		return Bugs.build(["", "", "", "", "", "", ""], id)
	var spells: Array = ["", "", "", "", "", "", ""]
	if draft_mode == "arena":
		spells = kits[0].duplicate()
	else:
		for i in draft_picks[0].size():
			spells[draft_order[i]] = draft_picks[0][i]
	spells[draft_slot] = id
	return Bugs.build(spells, bases[0])


func _preview(parts: Dictionary) -> Control:
	var pic := Control.new()
	pic.custom_minimum_size = Vector2(0, 124)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.draw.connect(func(): Bugs.draw(pic, parts, Vector2(pic.size.x / 2.0, pic.size.y / 2.0 - 2.0), -PI / 2.0, 0.88, Data.TEAM_COLORS[0]))
	return pic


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
	var heading: String = "Pick your bug" if draft_slot < 0 else "Pick your %s" % Data.SLOT_NAMES[draft_slot]
	v.add_child(UI.label(heading, 48, Color(1.0, 0.62, 0.25), true))
	if draft_slot < 0:
		v.add_child(UI.label("It is your whole body at first. Each ability you take swaps in its own part.", 24, Color(0.9, 0.82, 0.8), true))
	elif draft_mode == "arena":
		var round_name: String = "%s on %s" % [Data.ROUNDS[round_index].name, Maps.make(_round_map()).title]
		v.add_child(UI.label("Round %d of %d, %s. Changes your %s." % [round_index + 1, Data.ROUNDS.size(), round_name, Data.PART_NAMES[draft_slot]], 24, Color(0.9, 0.82, 0.8), true))
	else:
		v.add_child(UI.label("Ability %d of %d. Changes your %s." % [draft_i + 1, draft_order.size(), Data.PART_NAMES[draft_slot]], 24, Color(0.9, 0.82, 0.8), true))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for id in _options():
		var title: String
		var body: String
		if draft_slot < 0:
			title = Data.BUGS[id]
			body = "%s. %s" % [Data.ELEMENTS[id].name, Data.ELEMENTS[id].tag]
		else:
			var ab: Dictionary = Data.ABILITIES[id]
			var note := ""
			if draft_mode == "arena" and kits[0][draft_slot] == id:
				var next_level: int = mini(int(levels[0][draft_slot]) + 1, Data.MAX_LEVEL_ARENA)
				note = "You have this: it becomes level %d.\n" % next_level if next_level > int(levels[0][draft_slot]) else "You have this at the top level.\n"
			title = ab.name
			body = "%s%s\n%s" % [note, ab.desc, Practice.stats(id)]
		var card := UI.card(title, body, Data.element_color(_el_of(id)), 410, _grab.bind(id))
		card.custom_minimum_size.x = 350
		row.add_child(card)
		var column: VBoxContainer = card.get_meta("content").get_child(0)
		var pic := _preview(_preview_parts(id))
		column.add_child(pic)
		column.move_child(pic, 1)
		draft_cards[id] = card
	draft_log = UI.label("", 24, Color(0.85, 0.8, 0.8), true)
	v.add_child(draft_log)
	var have: Array = []
	if draft_slot < 0:
		return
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
		for id2 in _options():
			if not draft_claims.has(id2):
				for m in 3:
					if not _has_pick(m):
						_claim(m, id2)
				return
	if draft_claims.size() == 3:
		draft_next_t = 1.2


func _ai_pick(member: int) -> void:
	var options: Array = []
	for id in _options():
		if not draft_claims.has(id):
			options.append(id)
	if options.is_empty():
		return
	var pick: String = options[rng.randi() % options.size()]
	for id in options:
		if _el_of(id) == ALLY_LEAN[member] and rng.randf() < 0.65:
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
		var left: Array = _options().filter(func(id): return not draft_claims.has(id))
		if not left.is_empty():
			_claim(0, left[rng.randi() % left.size()])
	if is_instance_valid(draft_log):
		draft_log.text = _who_picked()


func _who_picked() -> String:
	var lines: Array = []
	for id in draft_claims:
		if draft_claims[id] != 0:
			lines.append("%s took %s." % [Data.TEAM_NAMES[draft_claims[id]], _name_of(id)])
	return "  ".join(lines)


func _finish_draft() -> void:
	drafting = false
	if draft_mode == "bug":
		for m in 3:
			bases[m] = draft_picks[m][0]
		if bug_next == "arena":
			_start_arena_race()
		else:
			_start_adventure_race()
		return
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
	Game.data.adventure = {"kits": adv_kits, "bases": bases.duplicate(), "levels": [[1, 1, 1, 1, 1, 1, 1], [1, 1, 1, 1, 1, 1, 1], [1, 1, 1, 1, 1, 1, 1]],
		"level": 1, "xp": 0, "points": 0}
	Game.save()
	start_adventure()


func _round_map() -> String:
	if run_maps.size() < Data.ROUNDS.size():
		run_maps = Maps.run_order(Data.ROUNDS.size())
	return run_maps[round_index]


func start_round() -> void:
	drafting = false
	_clear_screen()
	arena = Arena.new()
	arena.round_index = round_index
	arena.map_id = _round_map()
	arena.kits = kits
	arena.bases = bases
	arena.levels = levels
	arena.autoplay = autotest or shots
	arena.finished.connect(_on_round_finished)
	add_child(arena)


func _on_round_finished(result: String) -> void:
	if autotest:
		print("AUTOTEST round %d %s after %.0fs %s" % [round_index + 1, result, arena.time, arena.map_id])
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
		_show_end("The Queen Is Ash", "All nine rounds cleared. The circle is yours.")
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
		_start_bug_race("adventure")
		return
	var v := _new_screen()
	v.add_child(UI.label("Adventure", 64, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label("Level %d   |   %d ability point(s) to spend" % [adv.level, adv.points], 26, Color(0.9, 0.82, 0.8), true))
	var box := _narrow_box(v)
	box.add_child(UI.button("Continue", start_adventure, 100))
	box.add_child(UI.button("New Adventure", _start_bug_race.bind("adventure"), 72))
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
	arena.bases = adv.get("bases", [])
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
		_show_end("The Scorpion Falls", "Island cleared. You gained 2 ability points; spend them from the pause menu next time.", true)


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
	bases = ["plasma", "fire", "grass"]
	_start_arena_race()
	await _shot("pick_ability")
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
	await _wait(1.6)
	_report("ability race after the bug pick")
	await _wait_for_round()
	print("PADTEST in a round: %s, my abilities %s" % [arena != null, kits[0]])
	if arena == null:
		get_tree().quit()
		return
	# Walk down, then left: the body swings round instead of snapping.
	await _wait(2.6)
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


func _wait_for_round() -> void:
	while arena == null:
		await get_tree().process_frame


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


## godot --path game -- --monstershots   a line-up of the wild bugs, calm and winding up.
func _monster_shots() -> void:
	shots = true
	Game.persist = false
	var sheet := Node2D.new()
	add_child(sheet)
	sheet.draw.connect(func():
		sheet.draw_rect(Rect2(0, 0, 1280, 720), Color(0.31, 0.29, 0.33))
		var x := 150.0
		for kind in ["imp", "spitter", "brute", "warden"]:
			var r: float = Data.FOES[kind].r * 1.25
			var a := Arena.Actor.new()
			a.kind = kind
			for row in 2:
				Bugs.draw_monster(sheet, kind, Vector2(x, 200 + row * 310), -PI / 2.0, r, Arena.Art.tint(a), 0.0, row == 1, row == 1)
			x += 300.0 if kind != "brute" else 360.0)
	await _shot("monsters")
	get_tree().quit()


## godot --path game -- --perftest [--baked]   draw calls in a round of rival bugs and in the swarm.
func _perf_test() -> void:
	shots = true
	Game.persist = false
	levels = []
	bases = ["fire", "plasma", "grass"]
	await _wait(1.0)
	for r in [6, 7]:
		round_index = r
		kits = [Data.kit("fire"), Data.kit("plasma"), Data.kit("grass")]
		if arena:
			arena.queue_free()
		start_round()
		await _wait(2.5)
		var calls := 0.0
		var process := 0.0
		for i in 90:
			await get_tree().process_frame
			calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			process += Performance.get_monitor(Performance.TIME_PROCESS)
		print("PERF round %d: %.0f draw calls, %.1f ms process, %d bugs" % [r + 1, calls / 90.0, process / 90.0 * 1000.0,
			arena.actors.filter(func(a): return a.alive).size()])
		await _shot("perf%d" % (r + 1))
	get_tree().quit()


## godot --path game -- --maptest [--baked]   every arena map: a picture, draw calls, who is left.
func _map_test() -> void:
	shots = true
	Game.persist = false
	levels = []
	bases = ["fire", "plasma", "grass"]
	await _wait(1.0)
	run_maps = Maps.ids()
	while run_maps.size() % Data.ROUNDS.size() != 0:
		run_maps.append(run_maps[0])
	var all: Array = Maps.ids()
	for i in all.size():
		round_index = [2, 3][i % 2]
		run_maps[round_index] = all[i]
		kits = [Data.kit("fire"), Data.kit("plasma"), Data.kit("grass")]
		if arena:
			arena.queue_free()
		start_round()
		await _wait(5.0)
		print("PERF map %s: %.0f draw calls, %d bugs alive" % [all[i], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			arena.actors.filter(func(a): return a.alive).size()])
		await _shot("map_%s" % all[i])
	get_tree().quit()


## godot --headless --path game -- --hazardtest   checks that each map feature does its job.
func _hazard_test() -> void:
	Game.persist = false
	start_practice()
	await _wait(0.3)
	var me = arena.me
	var fresh := func(id: String, at: Vector2):
		arena.practice_reset()
		arena._load_map(id)
		me.pos = at
		me.last_pos = at
		me.hp = me.max_hp
		me.stun_t = 0.0
		me.stun_guard = 0.0
		me.reveal_t = 0.0
		me.haste_t = 0.0
		me.slow_t = 0.0
		me.port_t = 0.0
	var report := func(what: String, ok: bool): print("HAZARD %s %s" % ["ok  " if ok else "FAIL", what])
	# practice heals you, so watch the damage from the other side
	fresh.call("crucible", Vector2.ZERO)
	arena.practice = false  # the range would heal you every frame
	await _wait(1.0)
	report.call("lava burns (hp %d)" % me.hp, me.hp < me.max_hp - 10.0)
	arena.practice = true
	fresh.call("static", Vector2(0, 0))
	await _wait(0.2)
	report.call("plate paralyzes", me.stun_t > 0.0)
	fresh.call("gates", Vector2(-240, -220))
	await _wait(0.2)
	report.call("gate carries you over", me.pos.distance_to(Vector2(240, 220)) < 30.0)
	fresh.call("blooms", Vector2(0, -40))
	await _wait(0.1)
	me.pos = Vector2(-150, 0)
	me.last_pos = me.pos
	me.rush_dir = Vector2.RIGHT
	me.rush_t = 0.2
	await _wait(0.4)
	report.call("log stops a dash (x %d)" % me.pos.x, me.pos.x < -100.0)
	fresh.call("litter", Vector2(0, 0))
	await _wait(0.2)
	report.call("leaves hide you", me.hidden)
	fresh.call("oldtree", Vector2(-120, 0))
	arena._shoot(me, "fireball", Data.ABILITIES.fireball, Vector2.RIGHT)
	arena.cast_pow = 1.0
	await _wait(0.8)
	report.call("hitting the tree drops fruit (%d)" % arena.map.fruits.size(), arena.map.fruits.size() == 1)
	if arena.map.fruits.size() == 1:
		arena.practice = false
		me.hp = 50.0
		me.pos = arena.map.fruits[0].pos
		me.last_pos = me.pos
		await _wait(0.2)
		report.call("fruit heals (hp %d)" % me.hp, me.hp > 60.0 and me.hp < 80.0)
		arena.practice = true
	# a fireball into a teammate, with a foe standing just beyond them
	fresh.call("", Vector2(-100, 0))
	var pal = Arena.Actor.new()
	pal.team = 0
	pal.pos = Vector2(60, 0)
	pal.hp = 80.0
	arena.set_kit(pal, Data.kit("grass"))
	pal.control = "none"
	arena.actors.append(pal)
	var foe = arena.actors.filter(func(a): return a.kind == "dummy")[0]
	foe.pos = Vector2(100, 40)
	foe.hp = foe.max_hp
	arena._shoot(me, "fireball", Data.ABILITIES.fireball, Vector2.RIGHT)
	await _wait(0.5)
	report.call("fireball shoves a teammate (moved %d)" % int(pal.pos.x - 60.0), pal.pos.x > 75.0)
	report.call("and does them no harm (hp %d, burn %.1f)" % [pal.hp, pal.burn_t], pal.hp == 80.0 and pal.burn_t <= 0.0)
	report.call("but the blast still hurts the foe (hp %d of %d)" % [foe.hp, foe.max_hp], foe.hp < foe.max_hp)
	arena.actors.erase(pal)
	fresh.call("static", Vector2(-300, 0))
	var up := 0
	var down := 0
	for i in 70:
		await _wait(0.1)
		if arena.map.solid_at(Vector2(0, -85), 1.0) != null:
			up += 1
		else:
			down += 1
	report.call("wall rises and sinks (%d up, %d down)" % [up, down], up > 10 and down > 10)
	get_tree().quit()
