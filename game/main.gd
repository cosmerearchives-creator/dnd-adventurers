extends Node
## Menus, the ability races, the arena run (nine rounds) and the adventure.

const Ecology = preload("res://ecology.gd")
const Maps = preload("res://maps.gd")
const Silk = preload("res://silk.gd")
const Data = preload("res://data.gd")
const UI = preload("res://ui.gd")
const Loading = preload("res://loading.gd")
const Bugs = preload("res://bugs.gd")
const Arena = preload("res://arena.gd")
const Practice = preload("res://practice.gd")
const Run = preload("res://run.gd")
const Legacy = preload("res://legacy.gd")
const Updater = preload("res://updater.gd")

var ui_layer: CanvasLayer
var screen: Control
var updater: Node  # Windows self-update, once the game has started
var update_button: Button
var online: Node  # the lobby (online.gd)
var screen_kind := ""  # "title" or "online" while those are showing, so the lobby can refresh them
var title_scenes: Array = []  # the cave behind the title menu, kept while the menu is rebuilt
var back_action := Callable()  # what B / Escape does on the current screen
var arena: Node2D
var rng := RandomNumberGenerator.new()
var round_index := 0
var run_maps: Array = []  # the arena map for each round of this run
var kits: Array = []    # seven ability ids per team member, you first
var bases: Array = ["", "", ""]  # the bug each team member started as
var pool: Array = Data.ELEMENT_ORDER.slice(0, Data.POOL_SIZE)  # this game's three elements
var levels: Array = []  # ability levels per team member (arena)

# The ability draft: every slot is a race for one of its three versions.
const DRAFT_LIMIT := 10.0
const ALLY_LEAN := {1: "grass", 2: "plasma"}
var drafting := false
var draft_slot := 0
var draft_order: Array = []  # the slots being raced for, in order
var draft_i := 0
var draft_mode := "arena"    # "bug" (before round 1), then "arena" (one slot before each round)
var draft_claims := {}  # ability id -> team member
var draft_picks: Array = []
var draft_time := 0.0
var draft_ai_t := [0.0, 0.0, 0.0]
var draft_next_t := -1.0
var draft_cards := {}
var draft_log: Label

# The duel: you against one rival, best of three, drafting two slots before each round.
const DUEL_SLOTS := [[0, 1, 6], [2, 3], [4, 5]]  # all seven are drafted, the defensive too
const DUEL_WINS := 2
var duel := {}  # empty unless a duel is on: score, round, first, kits, bases, maps, turns
var duel_test := 0  # duels still to be played by the computer (testing)

var autotest := false
var autotest_runs := 0
var shots := false


func _ready() -> void:
	rng.randomize()
	RenderingServer.set_default_clear_color(Color(0.09, 0.05, 0.07))
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 1
	add_child(ui_layer)
	online = preload("res://online.gd").new()
	online.name = "Online"
	add_child(online)
	online.changed.connect(_online_changed)
	online.round_started.connect(_net_round_started)
	online.round_ended.connect(_net_round_ended)
	online.waiting.connect(_net_wait)
	online.back_to_title.connect(_net_back)
	online.draft_in.connect(_net_draft_screen)
	online.claims_in.connect(_net_claims)
	online.picked.connect(_net_picked)
	online.prompt_in.connect(func(info): if arena != null and arena.net == "client": arena.net_prompt(info))
	online.snapshot_in.connect(func(s): if arena != null and arena.net == "client": arena.net_apply(s))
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
	if args.has("--dueltest"):
		Game.persist = false
		duel_test = 1
		for a in args:
			if a.is_valid_int():
				duel_test = int(a)
		start_duel()
		return
	if args.has("--duelshots"):
		_duel_shots.call_deferred()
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
	if args.has("--fpshots"):
		_fp_shots.call_deferred()
		return
	if args.has("--maptest"):
		_map_test.call_deferred()
		return
	if args.has("--updatetest"):
		_update_test.call_deferred()
		return
	if args.has("--costtest"):
		_cost_test.call_deferred()
		return
	if args.has("--pathtest"):
		_path_test.call_deferred()
		return
	if args.has("--worldmap"):
		_world_map.call_deferred()
		return
	if args.has("--heighttest"):
		_height_test.call_deferred()
		return
	if args.has("--hazardtest"):
		_hazard_test.call_deferred()
		return
	if args.has("--perftest"):
		_perf_test.call_deferred()
		return
	if args.has("--demoshots"):
		_demo_shots.call_deferred()
		return
	if args.has("--makeart"):
		_make_art.call_deferred()
		return
	if args.has("--logoshots"):
		_logo_shots.call_deferred()
		return
	if args.has("--advshots"):
		_adv_shots.call_deferred()
		return
	if args.has("--cindershots"):
		_cinder_shots.call_deferred()
	if args.has("--wildlifeshots"):
		_wildlife_shots.call_deferred()
		return
	if args.has("--stacktest"):
		_stack_test.call_deferred()
		return
	if args.has("--wildlifetest"):
		_wildlife_test.call_deferred()
		return
	if args.has("--frontiertest"):
		_frontier_test.call_deferred()
		return
	if args.has("--fentest") or args.has("--fenshots"):
		_fen_test.call_deferred(args.has("--fenshots"))
		return
	if args.has("--reachtest") or args.has("--reachshots"):
		_reach_test.call_deferred(args.has("--reachshots"))
		return
	if args.has("--depthstest") or args.has("--depthsshots"):
		_depths_test.call_deferred(args.has("--depthsshots"))
		return
	if args.has("--terraintest") or args.has("--terrainshots"):
		_terrain_test.call_deferred(args.has("--terrainshots"))
		return
	if args.has("--weathertest") or args.has("--weathershots"):
		_weather_test.call_deferred(args.has("--weathershots"))
		return
	if args.has("--factiontest") or args.has("--factionshots"):
		_faction_test.call_deferred(args.has("--factionshots"))
		return
	if args.has("--wildsnettest"):
		_wilds_net_test.call_deferred(args.has("client"))
		return
	if args.has("--endgametest") or args.has("--endgameshots"):
		_endgame_test.call_deferred(args.has("--endgameshots"))
		return
	if args.has("--frametest"):
		_frame_test.call_deferred()
		return
	if args.has("--soak"):
		_soak_test.call_deferred()
		return
	if args.has("--polishtest"):
		_polish_test.call_deferred()
		return
	if args.has("--camtour"):
		_cam_tour.call_deferred()
		return
	if args.has("--latershots"):
		_later_shots.call_deferred()
	if args.has("--bossshots"):
		_boss_shots.call_deferred()
		return
	if args.has("--tideshots"):
		_tide_shots.call_deferred()
		return
	if args.has("--cocoonshots"):
		_cocoon_shots.call_deferred()
		return
	if args.has("--orchidfights"):
		_orchid_fights.call_deferred()
		return
	if args.has("--orchidshots"):
		_orchid_shots.call_deferred()
		return
	if args.has("--gardenshots"):
		_garden_shots.call_deferred()
		return
	if args.has("--advpadtest"):
		_adv_pad_test.call_deferred()
		return
	if args.has("--shrineshots"):
		_shrine_shots.call_deferred()
		return
	if args.has("--firstmeadowtest"):
		_first_meadow_test.call_deferred()
		return
	if args.has("--streamtest"):
		_stream_test.call_deferred()
		return
	if args.has("--bigtest"):
		_big_test.call_deferred()
		return
	if args.has("--warrentest"):
		_warren_test.call_deferred()
		return
	if args.has("--openingtest"):
		_opening_test.call_deferred()
		return
	if args.has("--adventuretest"):
		_adventure_test.call_deferred()
		return
	if args.has("--mantistest"):
		_mantis_test.call_deferred()
		return
	if args.has("--nettest"):
		Game.persist = false
		if args.has("adventure"):
			_net_adventure_test.call_deferred(args.has("client"))
		elif args.has("worlds"):
			_net_worlds_test.call_deferred(args.has("client"))
		elif args.has("duel"):
			_net_duel_test.call_deferred(args.has("client"))
		elif args.has("draft"):
			_net_draft_test.call_deferred(args.has("client"))
		else:
			_net_test.call_deferred(args.has("client"))
		return
	if args.has("--onlinetest"):
		Game.persist = false
		_online_test.call_deferred(args.has("client"))
		return
	if args.has("--silktest"):
		_silk_test.call_deferred()
		return
	if args.has("--curvetest"):
		_curve_test.call_deferred()
		return
	if args.has("--ladder"):
		var rounds := 4
		for a in args:
			if a.is_valid_int():
				rounds = int(a)
		_ladder_test.call_deferred(rounds)
		return
	if args.has("--venomtest"):
		_venom_test.call_deferred()
		return
	if args.has("--countertest"):
		_counter_test.call_deferred()
		return
	if args.has("--errandtest"):
		_errand_test.call_deferred()
		return
	if args.has("--spelltest"):
		_spell_test.call_deferred()
		return
	if Updater.supported():
		Updater.tidy()
		updater = Updater.new()
		add_child(updater)
		updater.changed.connect(_update_changed)
		updater.check()
	if can_fullscreen() and Game.data.get("fullscreen", false):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	show_title()


func _new_screen() -> VBoxContainer:
	screen_kind = ""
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
	box.custom_minimum_size.x = 460
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(box)
	return box


func show_title(on_sound: bool = false, on_difficulty: bool = false, on_race: bool = false) -> void:
	duel = {}
	online.send_back()
	var guest: bool = online.mode == "client"
	# A setting button rebuilds this screen; the cave behind it carries on instead of starting over.
	var kept: Array = []
	for s in title_scenes:
		if is_instance_valid(s) and s.get_parent() == screen and screen != null:
			screen.remove_child(s)
			kept.append(s)
	title_scenes = kept
	var v := _new_screen()
	if title_scenes.is_empty():
		for live in [true, false]:
			title_scenes.append(preload("res://titlescene.gd").new(live))
	for scene in title_scenes:
		screen.add_child(scene)
		screen.move_child(scene, 1)
	screen_kind = "title"
	var logo := Control.new()
	logo.set_script(preload("res://logo.gd"))
	v.add_child(logo)
	var box := _narrow_box(v)
	box.add_theme_constant_override("separation", 6)
	var three: bool = bool(Game.data.get("three", true))
	var look := UI.button("Graphics: 3D" if three else "Graphics: 2D", func():
		Game.data.three = not three
		Game.save()
		show_title(), 44)
	look.custom_minimum_size.x = 200
	look.add_theme_font_size_override("font_size", 22)
	look.position = Vector2(16, 16)
	screen.add_child(look)
	for entry in [["Arena", start_run], ["Duel (1 v 1)", start_duel], ["Adventure", show_adventure_menu]]:
		var go := UI.button(entry[0] + (" (the host starts)" if guest else ""), entry[1], 50)
		go.disabled = guest
		if entry[0] == "Adventure" and not guest:
			var row := HBoxContainer.new()
			box.add_child(row)
			var wild := UI.button("Great Wilds", show_wilds, 50)
			for button in [go, wild]:
				button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(button)
		else:
			box.add_child(go)
	var learn := HBoxContainer.new()
	learn.add_theme_constant_override("separation", 6)
	box.add_child(learn)
	for entry in [["Practice Range", start_practice], ["How to Play", show_help], ["Settings", show_settings]]:
		var b := UI.button(entry[0], entry[1], 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 24)
		learn.add_child(b)
	var settings := HBoxContainer.new()
	settings.add_theme_constant_override("separation", 6)
	box.add_child(settings)
	var level: int = clampi(int(Game.data.get("ai", 1)), 0, 2)
	var tough := UI.button(Data.DIFFICULTY[level].name, func():
		Game.data.ai = (level + 1) % Data.DIFFICULTY.size()
		Game.save()
		online.push_settings()
		show_title(false, true), 46)
	tough.text = "Computers: " + Data.DIFFICULTY[level].name
	tough.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if on_difficulty:
		tough.set_meta("default_focus", true)
	settings.add_child(tough)
	var sound := UI.button("Sound: On" if Game.data.sound else "Sound: Off", func():
		Game.data.sound = not Game.data.sound
		Game.save()
		show_title(true), 46)
	if on_sound:
		sound.set_meta("default_focus", true)
	sound.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings.add_child(sound)
	var race := UI.button("Ally race: On" if Game.data.race else "Ally race: Off", func():
		Game.data.race = not Game.data.race
		Game.save()
		online.push_settings()
		show_title(false, false, true), 46)
	if on_race:
		race.set_meta("default_focus", true)
	race.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings.add_child(race)
	var knobs: Array = [tough, sound, race]
	var settings_more := HBoxContainer.new()
	settings_more.add_theme_constant_override("separation", 6)
	if DisplayServer.is_touchscreen_available():
		var gyro := UI.button("Tilt to bend: On" if Game.data.get("gyro", false) else "Tilt to bend: Off", func():
			Game.data.gyro = not Game.data.get("gyro", false)
			Game.save()
			show_title(), 46)
		gyro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		settings_more.add_child(gyro)
		knobs.append(gyro)
	if settings_more.get_child_count() > 0:
		box.add_child(settings_more)
	for b in knobs:
		b.add_theme_font_size_override("font_size", 21)
	if Engine.has_singleton("KickinAndroid"):
		box.add_child(UI.button("Check for Updates", func():
			Engine.get_singleton("KickinAndroid").checkForUpdates(), 46))
	else:
		update_button = UI.button("", func():
			if updater != null:
				updater.install(), 46)
		update_button.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
		update_button.visible = false
		box.add_child(update_button)
		_update_changed()
		var quit := UI.button("Quit", func(): get_tree().quit(), 40)
		quit.add_theme_font_size_override("font_size", 22)
		quit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tail := HBoxContainer.new()
		tail.add_theme_constant_override("separation", 6)
		box.add_child(tail)
		var net := UI.button("Online" if not online.active() else "Online: %d" % online.players.size(), show_online, 40)
		net.add_theme_font_size_override("font_size", 22)
		net.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tail.add_child(net)
		if can_fullscreen():
			var full := UI.button("", func():
				set_fullscreen(not Game.data.get("fullscreen", false))
				show_title(), 40)
			full.text = "Full screen: On" if Game.data.get("fullscreen", false) else "Full screen: Off"
			full.add_theme_font_size_override("font_size", 19)
			full.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tail.add_child(full)
		tail.add_child(quit)
	var note := "Version %s" % ProjectSettings.get_setting("application/config/version", "?")
	if int(Game.data.best_round) > 0:
		note += "   |   Best: round %d/%d   |   Victories: %d" % [int(Game.data.best_round), Data.ROUNDS.size(), int(Game.data.wins)]
	v.add_child(UI.label(note, 20, Color(0.6, 0.52, 0.55), true))
	if online.active():
		var lobby: String = "Online lobby: " + online.roster()
		if guest:
			lobby += "   |   the host's settings: computers %s, ally race %s" % [Data.DIFFICULTY[clampi(int(online.settings.get("ai", 1)), 0, 2)].name, "on" if online.settings.get("race", true) else "off"]
		v.add_child(UI.label(lobby, 20, Color(1.0, 0.85, 0.45), true))


## A friend's side of a round: the host starts it, and this screen shows it.
func _net_round_started(info: Dictionary) -> void:
	if arena != null:
		arena.queue_free()
		arena = null
	_clear_screen()
	screen_kind = "round"
	arena = Arena.new()
	arena.net = "client"
	arena.online = online
	if info.get("duel", false):
		arena.duel = true
		arena.map_id = info.map
	elif info.get("adventure", false):
		arena.adventure = true
	else:
		arena.round_index = int(info.round)
		arena.map_id = info.map
	arena.finished.connect(func(_r):   # Give Up: leave the lobby
		online.leave()
		_net_back())
	add_child(arena)


func _net_round_ended(result: String) -> void:
	if arena != null and arena.net == "client":
		arena.queue_free()
		arena = null
		var said := "The round is over (%s)." % result
		if result == "won" or result == "lost":
			said = "You %s the round." % result
		elif result.begins_with("duel_"):
			said = "You %s the duel!" % result.trim_prefix("duel_")
		_net_wait(said + " Waiting for the host...")


var net_draft := {}      # a friend's screen: what the host sent
var net_marked := {}     # ids already shown as taken
var net_chosen := false  # this friend has tapped a card for this slot


## A friend's side of the race: the cards on offer, for their own bug. Taps go to the host.
func _net_draft_screen(info: Dictionary) -> void:
	if online.mode != "client":
		return
	if arena != null and arena.net == "client":
		arena.queue_free()
		arena = null
	net_draft = info
	net_marked = {}
	net_chosen = false
	draft_cards = {}
	var slot: int = int(info.slot)
	var v := _new_screen()
	screen_kind = "draft"
	v.add_child(UI.label("Pick your bug" if slot < 0 else "Pick your %s" % Data.SLOT_NAMES[slot], 48, Color(1.0, 0.62, 0.25), true))
	if info.mode == "duel":
		v.add_child(UI.label(info.note + ("   Your pick." if info.mine else "   The host is picking..."), 24, Color(0.9, 0.82, 0.8), true))
		net_chosen = not info.mine
	elif slot < 0:
		v.add_child(UI.label("This game: %s. Each ability you take swaps in its own part." % Data.pool_names(info.pool), 24, Color(0.9, 0.82, 0.8), true))
	else:
		var round_name: String = "%s on %s" % [Data.ROUNDS[int(info.round)].name, Maps.make(info.map).title]
		v.add_child(UI.label("Round %d of %d, %s. %s." % [int(info.round) + 1, Data.ROUNDS.size(), round_name, _changes(slot)], 24, Color(0.9, 0.82, 0.8), true))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var kit: Array = info.kit
	var levs: Array = info.levels
	for id in info.options:
		var title: String
		var body: String
		var spells: Array = ["", "", "", "", "", "", ""] if slot < 0 else kit.duplicate()
		if slot >= 0:
			spells[slot] = id
		if slot < 0:
			title = Data.BUGS[id]
			body = "%s. %s" % [Data.ELEMENTS[id].name, Data.ELEMENTS[id].tag]
		else:
			var note := ""
			if kit[slot] == id:
				var next_level: int = mini(int(levs[slot]) + 1, Data.MAX_LEVEL_ARENA)
				note = "You have this: it becomes level %d.\n" % next_level if next_level > int(levs[slot]) else "You have this at the top level.\n"
			title = Data.ABILITIES[id].name
			body = "%s%s" % [note, Data.ABILITIES[id].desc]
		var card := UI.card(title, body, Data.element_color(id if slot < 0 else Data.ABILITIES[id].el), 490 if slot < 0 else 420, _net_grab.bind(id))
		card.custom_minimum_size.x = 350
		row.add_child(card)
		var column: VBoxContainer = card.get_meta("content").get_child(0)
		var parts: Dictionary = Bugs.build(spells, id if slot < 0 else info.base)
		var pic: Control = _preview(parts) if slot < 0 else _demo(id, parts)
		column.add_child(pic)
		column.move_child(pic, 1)
		if slot < 0:
			_bars(column, spells, id)
		if slot >= 0:
			_bars(column, spells, info.base, kit)
		draft_cards[id] = card
	draft_log = UI.label("", 24, Color(0.85, 0.8, 0.8), true)
	v.add_child(draft_log)
	if slot >= 0:
		var have: Array = []
		for s in Data.SLOTS:
			if kit[s] != "":
				have.append("%s %s" % [Data.ABILITIES[kit[s]].name, "*".repeat(int(levs[s]))])
		v.add_child(UI.label("Your abilities: " + (", ".join(have) if not have.is_empty() else "none yet"), 22, Color(0.75, 0.68, 0.7), true))
	_net_claims(info.claims, info.names)


func _net_grab(id: String) -> void:
	if net_chosen or net_marked.has(id):
		return
	net_chosen = true
	online.send_pick(id)


## Shows who has taken what, on a friend's screen.
func _net_claims(claims: Dictionary, names: Array) -> void:
	if screen_kind != "draft" or net_draft.is_empty():
		return
	var told: Array = []
	for id in claims:
		var member: int = int(claims[id])
		if not draft_cards.has(id) or not is_instance_valid(draft_cards[id]):
			continue
		if not net_marked.has(id):
			net_marked[id] = member
			var card: Button = draft_cards[id]
			var had_focus := card.has_focus()
			card.disabled = true
			if had_focus:
				UI.focus_first(screen)
			var mine: bool = member == int(net_draft.you)
			var column: VBoxContainer = card.get_meta("content").get_child(0)
			column.add_child(UI.label("YOURS" if mine else "Taken by %s" % names[member], 26, Color(1.0, 0.85, 0.4) if mine else Color(0.9, 0.5, 0.5)))
			if not mine:
				card.modulate = Color(1, 1, 1, 0.45)
			else:
				net_chosen = true
			Game.sfx("pick")
		if member != int(net_draft.you):
			var what: String = "the %s" % Data.BUGS[id] if int(net_draft.slot) < 0 else Data.ABILITIES[id].name
			told.append("%s took %s." % [names[member], what])
	if is_instance_valid(draft_log):
		draft_log.text = "  ".join(told)


func _net_wait(text: String) -> void:
	if online.mode != "client":
		return
	if arena != null and arena.net == "client":
		arena.queue_free()
		arena = null
	var v := _new_screen()
	screen_kind = "waiting"
	v.add_child(UI.label("Online", 44, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label(text, 28, Color(0.93, 0.94, 0.98), true))
	var box := _narrow_box(v)
	box.add_child(UI.button("Leave the lobby", func():
		online.leave()
		show_title(), 50))


func _net_back() -> void:
	if online.mode == "client" and screen_kind in ["title", "online"]:
		return
	if arena != null and arena.net == "client":
		arena.queue_free()
		arena = null
	show_title()


func _online_changed() -> void:
	if not online.active() and (screen_kind in ["waiting", "round", "draft"]):
		if arena != null and arena.net == "client":
			arena.queue_free()
			arena = null
		show_title()
		return
	if drafting and online.is_host() and duel.is_empty():
		_net_send_draft()   # someone joined or left: the race on their screen must match
	if screen_kind == "online":
		show_online()
	elif screen_kind == "title":
		show_title()


## Connect to friends: host a lobby or join one. Everyone keeps the whole menu; only the host starts a fight.
func show_online() -> void:
	var v := _new_screen()
	screen_kind = "online"
	v.add_child(UI.label("Play Online", 44, Color(1.0, 0.62, 0.25), true))
	var box := _narrow_box(v)
	box.add_theme_constant_override("separation", 8)
	if online.active():
		box.add_child(UI.label("Lobby (%d of %d)" % [online.players.size(), online.MAX_PLAYERS], 28, Color(1.0, 0.85, 0.45), true))
		for p in online.players:
			box.add_child(UI.label(p.name + ("  (you)" if p.id == online.my_id else ""), 24, Color(0.93, 0.94, 0.98), true))
		var line := UI.label(online.status, 20, Color(0.8, 0.75, 0.78), true)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = 460
		box.add_child(line)
		box.add_child(UI.button("Leave the lobby", func():
			online.leave()
			show_title(), 50))
	else:
		box.add_child(UI.button("Host a game", func(): online.host(), 50))
		var where := LineEdit.new()
		where.placeholder_text = "Host's address, e.g. 203.0.113.5"
		where.text = str(Game.data.get("online_addr", ""))
		where.custom_minimum_size.y = 46
		where.add_theme_font_size_override("font_size", 22)
		box.add_child(where)
		box.add_child(UI.button("Join", func():
			Game.data.online_addr = where.text
			Game.save()
			online.join(where.text), 50))
		if online.status != "":
			var line := UI.label(online.status, 20, Color(0.95, 0.6, 0.55), true)
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.custom_minimum_size.x = 460
			box.add_child(line)
	box.add_child(UI.button("Back", show_title, 46))
	back_action = show_title


func _update_changed() -> void:
	if updater == null or not is_instance_valid(update_button):
		return
	var s: String = updater.state
	update_button.visible = s in ["found", "downloading", "installing", "failed", "installed"]
	update_button.disabled = s in ["downloading", "installing", "installed"]
	update_button.text = updater.message if s != "found" else "Update to %s  (install now)" % updater.found_version
	if s == "failed" and updater.found_version != "":
		# The download went wrong: offer it again.
		update_button.text += "  (try again)"
		update_button.disabled = false
		updater.state = "found"
	elif s == "failed":
		update_button.visible = false


func show_settings() -> void:
	_new_screen()
	var page := preload("res://settings.gd").new()
	page.done = show_title
	screen.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back_action = show_title


func show_help() -> void:
	var v := _new_screen()
	v.add_child(UI.label("How to Play", 44, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label("Beetle: a heavy bruiser. Spider: quick, webs and drains. Moth: burns. Cicada: wild damage. Mantis: hits harder. Firefly: heals and lights the way. Dragonfly: fastest, frailest. Pill Bug: slow, tough. Ant: fast and fragile, its helpers do the work. Crab: sturdy, grabs and counters. Wasp: fast and fragile, stacks poison. Each part you take pulls your stats towards its bug.\nArena: you and two allies fight nine rounds against wild bugs and rival bugs. Attacks shove, lava burns, and the more hurt you are the further you fly. Each game draws three of Ember (burning), Static (wild damage), Charge (heavy shoves), Silk (webs), Ambush (hits hard), Glow (heals), Gale (shoves), Burrow (tough), Swarm (ants that bite), Tide (grabs and counters) and Venom (stacking poison). You pick a bug, then abilities that rebuild its parts, racing your allies unless the race is off: primary and movement before round 1, then one more before each of rounds 2 to 6 (secondary, melee, utility, defensive, ultimate).\nDuel: one on one against a rival, best of three. Before each round you take turns drafting abilities (all seven slots over the three rounds, the defensive included), and what one takes the other cannot. Whoever is behind picks first.\nHeight: ramps go up, edges drop, attacks never reach up. Sky maps: falling is death. Silk maps: the edge and the round webs on the floor stick you for half a second; on the Weaver's Web a giant spider spits at whoever touches one (any blow frees you; walk away before it lands) and two of a side carried off loses. Gales carry you and your shots, which then hurt anyone.\nAdventure: alone, as one bug with one ability. Beat rival bugs to win parts: you pick one of three and keep it for the whole run. When your shell cracks, molt (R, D-pad down or the Molt button) and choose which of three parts grows: the first molt in a part counts most, the third brings something new, and there is no limit. Royal jelly offers three others. Foes thrown against rocks and walls are hurt. A spare shell saves you once. Win three petals from the great sites to open the Orchid Bower, then beat the Orchid Mantis. Her cocoon changes one of your abilities and takes you on. Two more worlds follow, drawn from four: the Cinderlands, the Hollows, the Windshelf and the Humming Yard, each with its own ground, foe and boss. Every run starts fresh.\n\nYou face the way you walk, and every attack flies that way.\nPhone: left thumb walks. Tap the big button to attack. Hold it and swipe: right is your slow attack, down melee, left utility, up ultimate. Small buttons are movement and shield. The two round buttons bend your attacks left or right: tap one to switch it on, tap it again for straight. Tilting the phone can bend too (title screen setting).\nPC: WASD walks. Left click attack, E slow attack, right click melee, Space movement, Q utility, F ultimate, Shift shield. Hold Z (left) or C (right) as you attack to bend it, shots and dashes alike: it keeps that bend all the way, and some attacks bend more than others. Hold Ctrl with the movement keys to turn slowly without walking, for fine aim.\nController: left stick walks, A attack, X slow attack, B melee, LB movement, D-pad up utility, Y ultimate, RB shield. Hold a trigger as you attack to bend it left or right.\nComputers: Easy plays as the computer always has. Medium chooses its targets, stands where its kit works and runs to heal. Hard also bends its shots round walls and with the wind, and plays the field. It affects your allies too.\nMenus: left stick or D-pad to choose, A to confirm, B to go back. Start pauses.", 17))
	back_action = show_title
	v.add_child(UI.button("Back", show_title, 56))


func start_run() -> void:
	online.send_waiting("The host is picking a bug...")
	round_index = 0
	run_maps = Maps.run_order(Data.ROUNDS.size())
	kits = [["", "", "", "", "", "", ""], ["", "", "", "", "", "", ""], ["", "", "", "", "", "", ""]]
	levels = [[1, 1, 1, 1, 1, 1, 1], [1, 1, 1, 1, 1, 1, 1], [1, 1, 1, 1, 1, 1, 1]]
	_start_bug_race()


## First of all everyone races for a starting bug: the whole body, until abilities replace parts.
func _start_bug_race() -> void:
	pool = Data.draw_pool(rng)
	if autotest:
		var order: Array = pool.duplicate()
		order.shuffle()
		bases = order
		_start_arena_race()
		return
	draft_mode = "bug"
	draft_order = [-1]
	_start_race()


## What can be picked in the race on screen: bugs (slot -1) or one slot's abilities.
func _options() -> Array:
	var playing: Array = pool if duel.is_empty() else duel.pool
	return playing.duplicate() if draft_slot < 0 else Data.versions(draft_slot, playing)


func _el_of(id: String) -> String:
	return id if draft_slot < 0 else Data.ABILITIES[id].el


func _name_of(id: String) -> String:
	return "the %s" % Data.BUGS[id] if draft_slot < 0 else Data.ABILITIES[id].name


## The abilities the player would have after taking `id`.
func _preview_spells(id: String) -> Array:
	if draft_slot < 0:
		return ["", "", "", "", "", "", ""]
	var spells: Array = ["", "", "", "", "", "", ""]
	if draft_mode == "arena":
		spells = kits[0].duplicate()
	else:
		for i in draft_picks[0].size():
			spells[draft_order[i]] = draft_picks[0][i]
	spells[draft_slot] = id
	return spells


func _preview_parts(id: String) -> Dictionary:
	return Bugs.build(_preview_spells(id), id if draft_slot < 0 else bases[0])


## Stat bars on a card, under its picture; with `before`, they show what picking it would change.
func _bars(column: Control, spells: Array, base: String, before: Array = []) -> void:
	var bars: Control = preload("res://statbars.gd").new()
	bars.setup(spells, base, before)
	column.add_child(bars)
	column.move_child(bars, 2)


## A looping demonstration of an ability on a training dummy.
func _demo(id: String, parts: Dictionary) -> Control:
	var demo := Control.new()
	demo.set_script(preload("res://abilitydemo.gd"))
	demo.setup(id, parts)
	return demo


func _preview(parts: Dictionary) -> Control:
	var pic := Control.new()
	pic.custom_minimum_size = Vector2(0, 124)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.draw.connect(func(): Bugs.draw(pic, parts, Vector2(pic.size.x / 2.0, pic.size.y / 2.0 - 2.0), -PI / 2.0, 0.88, Data.TEAM_COLORS[0]))
	return pic


## Before every arena round the team races for one slot.
func _start_arena_race() -> void:
	var slots: Array = Data.ARENA_PICKS[round_index]
	if slots.is_empty():
		start_round.call_deferred()
		return
	if autotest:
		for slot in slots:
			var order := Data.versions(slot, pool)
			order.shuffle()
			_apply_picks([order[0], order[1], order[2]], slot)
		start_round.call_deferred()
		return
	draft_mode = "arena"
	draft_order = slots.duplicate()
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


## What taking a slot's ability does to your body: the defensive has no part of its own.
func _changes(slot: int) -> String:
	return "A shield that works with your body" if slot == 6 else "Changes your %s" % Data.PART_NAMES[slot]


## Is this team member a person (the host, or a friend in the lobby) and not the computer?
func _human(member: int) -> bool:
	return member == 0 or (duel.is_empty() and online.is_host() and member < online.players.size())


func _humans_done() -> bool:
	for m in 3:
		if _human(m) and not _has_pick(m):
			return false
	return true


func _member_name(member: int) -> String:
	if member > 0 and _human(member):
		return online.players[member].name
	return Data.TEAM_NAMES[member]


## Who is who, from the host's side, for the friends' screens.
func _net_names() -> Array:
	var out: Array = []
	for m in 3:
		out.append("Host" if m == 0 else _member_name(m))
	return out


## Sends every friend the race that is on screen, with their own abilities for the previews.
func _net_send_draft() -> void:
	if not online.is_host() or online.players.size() < 2 or not drafting:
		return
	for m in range(1, mini(3, online.players.size())):
		online.send_draft(online.players[m].id, {"slot": draft_slot, "mode": draft_mode, "round": round_index,
			"map": _round_map() if draft_mode == "arena" else "", "pool": pool, "you": m, "options": _options(),
			"claims": draft_claims.duplicate(), "names": _net_names(), "kit": kits[m] if kits.size() > m else ["", "", "", "", "", "", ""],
			"levels": levels[m] if levels.size() > m else [1, 1, 1, 1, 1, 1, 1], "base": bases[m] if draft_mode == "arena" else ""})


func _net_picked(peer: int, id: String) -> void:
	if not duel.is_empty():
		if _duel_pvp() and int(duel.pvp) == peer and drafting and not duel.turns.is_empty() and duel.turns[0][1] == 1 \
				and not draft_claims.has(id) and _options().has(id):
			_duel_take(1, id)
		return
	if not drafting or draft_next_t >= 0.0 or not duel.is_empty():
		return
	for m in range(1, mini(3, online.players.size())):
		if online.players[m].id == peer and not _has_pick(m) and not draft_claims.has(id) and _options().has(id):
			_claim(m, id)
			return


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
		v.add_child(UI.label("This game: %s. Each ability you take swaps in its own part." % Data.pool_names(pool), 24, Color(0.9, 0.82, 0.8), true))
	elif draft_mode == "arena":
		var round_name: String = "%s on %s" % [Data.ROUNDS[round_index].name, Maps.make(_round_map()).title]
		v.add_child(UI.label("Round %d of %d, %s. %s." % [round_index + 1, Data.ROUNDS.size(), round_name, _changes(draft_slot)], 24, Color(0.9, 0.82, 0.8), true))
	else:
		v.add_child(UI.label("Ability %d of %d. %s." % [draft_i + 1, draft_order.size(), _changes(draft_slot)], 24, Color(0.9, 0.82, 0.8), true))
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
			body = "%s%s" % [note, ab.desc]
		var card := UI.card(title, body, Data.element_color(_el_of(id)), 490 if draft_slot < 0 else 420, _grab.bind(id))
		card.custom_minimum_size.x = 350
		row.add_child(card)
		var column: VBoxContainer = card.get_meta("content").get_child(0)
		var pic: Control = _preview(_preview_parts(id)) if draft_slot < 0 else _demo(id, _preview_parts(id))
		column.add_child(pic)
		column.move_child(pic, 1)
		if draft_slot < 0:
			_bars(column, _preview_spells(id), id)
		else:
			var held := _preview_spells(id)
			held[draft_slot] = kits[0][draft_slot] if draft_mode == "arena" else ""
			_bars(column, _preview_spells(id), bases[0], held)
		draft_cards[id] = card
	draft_log = UI.label("", 24, Color(0.85, 0.8, 0.8), true)
	v.add_child(draft_log)
	var have: Array = []
	if draft_slot < 0:
		_net_send_draft()
		return
	if draft_mode == "arena":
		for slot in Data.SLOTS:
			if kits[0][slot] != "":
				have.append("%s %s" % [Data.ABILITIES[kits[0][slot]].name, "*".repeat(int(levels[0][slot]))])
	else:
		for id in draft_picks[0]:
			have.append(Data.ABILITIES[id].name)
	v.add_child(UI.label("Your abilities: " + (", ".join(have) if not have.is_empty() else "none yet"), 22, Color(0.75, 0.68, 0.7), true))
	_net_send_draft()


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
	column.add_child(UI.label("YOURS" if member == 0 else "Taken by %s" % _member_name(member), 26, Color(1.0, 0.85, 0.4) if member == 0 else Color(0.9, 0.5, 0.5)))
	if member != 0:
		card.modulate = Color(1, 1, 1, 0.45)
	Game.sfx("pick")
	online.send_claims(draft_claims, _net_names())
	# The last one left goes to whoever has not picked.
	# With the race off there is no hurry: once every person has chosen, the computer allies share the rest.
	if not Game.data.race and _human(member):
		if _humans_done():
			for m in 3:
				if not _human(m) and not _has_pick(m):
					_ai_pick(m)
		else:
			return
	if draft_claims.size() == 2 and (Game.data.race or _humans_done()):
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


## Full screen on a computer (the title screen button, or F11 anywhere); remembered between runs.
func can_fullscreen() -> bool:
	return not OS.has_feature("mobile") and not OS.has_feature("web")


func set_fullscreen(on: bool) -> void:
	if not can_fullscreen():
		return
	Game.data.fullscreen = on
	Game.save()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11 and can_fullscreen():
		get_viewport().set_input_as_handled()
		set_fullscreen(not Game.data.get("fullscreen", false))
		if screen and title_scenes.size() > 0 and title_scenes[0].get_parent() == screen:
			show_title()
		return
	if screen and back_action.is_valid() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back_action.call()


func _process(delta: float) -> void:
	if not duel.is_empty():
		_duel_process(delta)
		return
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
	if not Game.data.race:
		return
	draft_time += delta
	for m in [1, 2]:
		if not _human(m) and not _has_pick(m) and draft_time >= draft_ai_t[m]:
			_ai_pick(m)
			if draft_next_t >= 0.0:
				return
	# Someone who dithers gets whatever is left.
	for m in 3:
		if draft_time > DRAFT_LIMIT and _human(m) and not _has_pick(m):
			var left: Array = _options().filter(func(id): return not draft_claims.has(id))
			if not left.is_empty():
				_claim(m, left[rng.randi() % left.size()])
				if draft_next_t >= 0.0:
					return
	if is_instance_valid(draft_log):
		draft_log.text = _who_picked()


func _who_picked() -> String:
	var lines: Array = []
	for id in draft_claims:
		if draft_claims[id] != 0:
			lines.append("%s took %s." % [_member_name(draft_claims[id]), _name_of(id)])
	return "  ".join(lines)


func _finish_draft() -> void:
	drafting = false
	if draft_mode == "bug":
		for m in 3:
			bases[m] = draft_picks[m][0]
		_start_arena_race()
		return
	for i in draft_order.size():
		var picks: Array = []
		for m in 3:
			picks.append(draft_picks[m][i])
		_apply_picks(picks, draft_order[i])
	start_round()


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
	arena.pool = pool
	arena.levels = levels
	arena.autoplay = autotest or shots
	arena.finished.connect(_on_round_finished)
	if online.is_host() and online.players.size() > 1 and duel.is_empty():
		arena.net = "host"
		arena.online = online
		online.send_round({"map": arena.map_id, "round": round_index})
	add_child(arena)


func _on_round_finished(result: String) -> void:
	if arena != null and arena.net == "host":
		# In a duel the friend is the other side.
		online.send_end(("lost" if result == "won" else "won") if arena.duel and result != "quit" else result)
	if not duel.is_empty():
		_on_duel_round_finished(result)
		return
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


func show_adventure_menu() -> void:
	var adv := Run.saved()
	if adv.is_empty():
		_choose_bug()
		return
	var v := _new_screen()
	v.add_child(UI.label("Adventure", 64, Color(1.0, 0.62, 0.25), true))
	var names: Array = []
	for id in adv.kits[0]:
		if id != "":
			names.append(Data.ABILITIES[id].name)
	v.add_child(UI.label("%s, instar %d: %s" % [Data.BUGS[adv.bases[0]], Run.instar(adv), ", ".join(names)], 26, Color(0.9, 0.82, 0.8), true))
	var box := _narrow_box(v)
	box.add_child(UI.button("Continue", begin_adventure, 100))
	box.add_child(UI.button("New Run", _choose_bug, 72))
	box.add_child(UI.button("Back", show_title, 72))
	back_action = show_title


func show_wilds() -> void:
	var v := _new_screen()
	v.add_child(UI.label("The Great Wilds", 60, Color("ffd554"), true))
	v.add_child(UI.label("The First Meadow", 38, Color("acd978"), true))
	v.add_child(UI.label("Follow the east trail to Low Meadow and defeat the rival to earn a part.\nGather three petals to open the Orchid Bower in the northeast.", 24, Color.WHITE, true))
	var box := _narrow_box(v)
	var saved := Run.saved("great_wilds")
	if not saved.is_empty():
		box.add_child(UI.button("Continue as " + Data.BUGS[saved.bases[0]], begin_adventure.bind("great_wilds"), 80))
	box.add_child(UI.button("New Expedition", _choose_bug.bind("great_wilds"), 72))
	box.add_child(UI.button("Back", show_title, 64))
	v.add_child(UI.label("Bugs unlocked: %d of %d.  Abilities you can bring: %d." % [Run.unlocked().size(), Data.BUGS.size(), Legacy.bringable().size()], 22, Color("ffd98a"), true))
	v.add_child(UI.label("Your Adventure run has its own save.", 20, Color("d0c4ae"), true))
	back_action = show_title


## A new run: which bug to be. You have nothing but its primary attack.
func _choose_bug(slot := "adventure") -> void:
	var v := _new_screen()
	v.add_child(UI.label("Choose your bug", 48, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label("You start with one ability. Everything else you win on the way." +
		(" This replaces the run you have going." if not Run.saved(slot).is_empty() else ""), 24, Color(0.9, 0.82, 0.8), true))
	var many: bool = Run.unlocked().size() > 4
	var row: Container
	if many:
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size.y = 440
		scroll.follow_focus = true
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		v.add_child(scroll)
		row = GridContainer.new()
		row.columns = 4
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(row)
	else:
		row = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(row)
	for el in Run.unlocked():
		var kit := ["", "", "", "", "", "", ""]
		kit[Data.PRIMARY] = Data.ELEMENTS[el].kit[Data.PRIMARY]
		var ab: Dictionary = Data.ABILITIES[kit[Data.PRIMARY]]
		var pick: Callable = _choose_ability.bind(el, slot) if slot == "great_wilds" and not Legacy.bringable().is_empty() else _new_run.bind(el, slot)
		var card := UI.card(Data.BUGS[el], "%s: %s" % [ab.name, ab.desc], Data.element_color(el), 210 if many else 450, pick)
		card.custom_minimum_size.x = 272 if many else 350
		row.add_child(card)
		if many:
			continue
		var column: VBoxContainer = card.get_meta("content").get_child(0)
		var pic := _preview(Bugs.build(kit, el))
		column.add_child(pic)
		column.move_child(pic, 1)
		_bars(column, kit, el)
	var box := _narrow_box(v)
	back_action = show_wilds if slot == "great_wilds" else (show_title if Run.saved().is_empty() else show_adventure_menu)
	box.add_child(UI.button("Back", back_action, 64))


## A new expedition may start with one ability you have had before.
func _choose_ability(el: String, slot: String) -> void:
	var v := _new_screen()
	v.add_child(UI.label("Bring one ability", 48, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label("Your %s keeps its primary. Take one you have had before, or travel light." % Data.BUGS[el], 24, Color(0.9, 0.82, 0.8), true))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 400
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	list.add_child(UI.button("Travel light", _new_run.bind(el, slot), 64))
	for id in Legacy.bringable():
		var ab: Dictionary = Data.ABILITIES[id]
		var b := UI.button("%s  (%s, %s)\n%s" % [ab.name, Data.SLOT_NAMES[ab.slot], Data.BUGS[ab.el] if ab.el != "" else "Any bug", ab.desc], _new_run.bind(el, slot, id), 76)
		b.add_theme_font_size_override("font_size", 20)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(b)
	back_action = _choose_bug.bind(slot)
	_narrow_box(v).add_child(UI.button("Back", back_action, 64))


func _new_run(el: String, slot := "adventure", brought := "") -> void:
	Game.data[slot] = Run.fresh(el, rng.randi(), slot == "great_wilds")
	if brought != "":
		Game.data[slot].kits[0][Data.ABILITIES[brought].slot] = brought
	Game.save()
	begin_adventure(slot)


## What the buttons call: the same, behind a loading screen.
func begin_adventure(slot := "adventure") -> void:
	if not Loading.wanted():
		start_adventure(slot)
		return
	var adv := Run.saved(slot)
	_clear_screen()  # nothing left to press twice
	var name := "The Great Wilds" if slot == "great_wilds" else "Adventure"
	Loading.cover(get_tree(), name, start_adventure.bind(slot), adv.kits[0], adv.bases[0])


func start_adventure(slot := "adventure") -> void:
	var adv := Run.saved(slot)
	_clear_screen()
	# The map layouts are shared: a run left running would read the new run's camps as its own.
	if is_instance_valid(arena):
		arena.process_mode = Node.PROCESS_MODE_DISABLED
		arena.queue_free()
	arena = Arena.new()
	arena.adventure = true
	arena.adv = adv
	arena.kits = adv.kits
	arena.bases = adv.bases
	arena.pool = Run.unlocked()
	arena.levels = adv.levels
	arena.autoplay = autotest
	arena.finished.connect(_on_adventure_finished)
	if online.is_host():
		arena.net = "host"
		arena.online = online
	add_child(arena)


## Won or lost, the run is over and the next one starts from nothing.
func _on_adventure_finished(result: String) -> void:
	if arena.net == "host":
		online.send_end(result)
	var adv: Dictionary = arena.adv
	arena.queue_free()
	arena = null
	if result == "quit":
		show_title()
		return
	var wild: bool = adv.worlds.has("first_meadow")
	Game.data["great_wilds" if wild else "adventure"] = {}
	Game.save()
	var won := result == "won"
	_show_end(("The Meadow Blooms" if wild else "The Scorpion Falls") if won else "The Run Is Over", "Your %s reached instar %d with %d of %d abilities." % [Data.BUGS[adv.bases[0]],
		Run.instar(adv), Run.owned(adv), Data.SLOTS], true, wild)


func _show_end(title: String, body: String, adventure_end: bool = false, wild := false) -> void:
	var v := _new_screen()
	v.add_child(UI.label(title, 68, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label(body, 30, Color.WHITE, true))
	var box := _narrow_box(v)
	if adventure_end:
		box.add_child(UI.button("New Run", show_wilds if wild else show_adventure_menu, 100))
	else:
		box.add_child(UI.button("New Arena Run", start_run, 100))
	box.add_child(UI.button("Main Menu", show_title, 72))


# godot --path game -- --shots   saves screenshots to the user folder, then quits.
func _take_shots() -> void:
	shots = true
	Game.persist = false
	show_title()
	await _shot("title")
	show_online()
	await _wait(0.3)
	await _shot("online")
	show_title()
	await _wait(0.3)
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


## godot --path game -- --demoshots   every ability's demonstration, frozen at two moments.
func _demo_shots() -> void:
	shots = true
	Game.persist = false
	var sheets := [["ember_dart", "fireball", "cinder_lash", "flame_dash", "smolder_aura", "pyre_nova"],
		["overgrowth", "phase_step", "plasma_lance", "tornado", "roll", "harden"],
		["quake", "bloom", "wing_storm", "boulder_toss", "static_slash", "slipstream"],
		["scorch_shell", "spore_cloak", "static_veil", "gust_veil", "curl_up", "errand_ant"],
		["scout_ants", "marching_column", "pincer_snap", "scatter", "the_swarm", "ant_ring"],
		["brine_spray", "clamp_throw", "crushing_pinch", "sidestep", "tide_pool", "tidal_surge"],
		["raised_claws"],
		["scythe_flick", "crescent_cut", "raptor_strike", "pounce", "leaf_mimic", "death_spin", "raised_scythes"],
		["dung_pellet", "dung_roller", "horn_toss", "rhino_charge", "wing_flare", "titan_slam", "hard_elytra"],
		["silk_shot", "web_snare", "fang_bite", "web_swing", "web_trap", "silk_cocoon", "sticky_silk"],
		["stinger_dart", "venom_barb", "sting", "dive_strike", "toxic_cloud", "lethal_dose"],
		["wing_blur"]]
	var moments := [0.55, 0.75, 0.95, 1.15, 1.4, 1.8]
	for n in sheets.size():
		var v := _new_screen()
		v.custom_minimum_size.x = 1500
		var grid := GridContainer.new()
		grid.columns = moments.size()
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 0)
		grid.scale = Vector2(0.84, 0.84)
		grid.pivot_offset = Vector2(750, 0)
		v.add_child(grid)
		for id in sheets[n]:
			var ab: Dictionary = Data.ABILITIES[id]
			var el: String = ab.el if ab.el != "" else "fire"
			for moment in moments:
				var demo := _demo(id, Bugs.build(Data.kit("grass" if el == "ant" else el), "grass" if el == "ant" else el))
				demo.custom_minimum_size = Vector2(245, 128)
				demo.frozen = true
				demo.time = moment
				grid.add_child(demo)
		await get_tree().create_timer(0.4).timeout
		await _shot("demos_%d" % n)
	get_tree().quit()


## godot --path game -- --makeart   paints the app icon and the boot splash into the user folder.
func _make_art() -> void:
	shots = true
	Game.persist = false
	# the splash: the title scene and logo, without the menu
	var v := _new_screen()
	for live in [true, false]:
		var scene: Control = preload("res://titlescene.gd").new(live)
		if live:
			scene.time = 7.0
		screen.add_child(scene)
		screen.move_child(scene, 1)
	var logo := Control.new()
	logo.set_script(preload("res://logo.gd"))
	logo.time = 1.0
	v.add_child(logo)
	v.add_theme_constant_override("separation", 330)
	await get_tree().create_timer(0.5).timeout
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("user://splash.png")
	# the icon
	_clear_screen()
	screen = Control.new()
	ui_layer.add_child(screen)
	var icon := Control.new()
	icon.set_script(preload("res://logo.gd"))
	icon.icon_mode = true
	icon.time = 1.0
	icon.custom_minimum_size = Vector2(720, 720)
	icon.size = Vector2(720, 720)
	screen.add_child(icon)
	await get_tree().create_timer(0.3).timeout
	await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image().get_region(Rect2i(0, 0, 720, 720))
	img.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	img.save_png("user://icon.png")
	print("ART ", ProjectSettings.globalize_path("user://"))
	get_tree().quit()


## godot --path game -- --logoshots   the title logo in each millipede variant.
func _logo_shots() -> void:
	shots = true
	Game.persist = false
	for variant in 1:
		var v := _new_screen()
		for live in [true, false]:
			var scene: Control = preload("res://titlescene.gd").new(live)
			screen.add_child(scene)
			screen.move_child(scene, 1)
		var logo := Control.new()
		logo.set_script(preload("res://logo.gd"))
		v.add_child(logo)
		await get_tree().create_timer(0.6).timeout
		await _shot("logo_%d" % variant)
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
		for slot in Data.SLOTS:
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


## godot --path game -- --mantistest   the mantis's finishing bonus and leaf mimic, and that the firefly now heals.
func _mantis_test() -> void:
	Game.persist = false
	start_practice()
	await get_tree().process_frame
	await get_tree().process_frame
	arena.practice_reset()
	arena.practice = false
	arena.practice_element("grass")
	var me = arena.me
	me.pos = Vector2.ZERO
	me.facing = Vector2.RIGHT
	var foe = arena._make_foe("brute")
	foe.team = 1
	foe.pos = Vector2(50, 0)
	foe.max_hp = 500.0
	foe.hp = 500.0
	foe.resist = 1.0
	arena.actors.append(foe)
	var report := func(what: String, ok: bool): print("MANTISTEST %s: %s" % [what, "ok" if ok else "FAIL"])
	me.cds[Data.MELEE] = 0.0
	arena._cast(me, Data.MELEE, Vector2(100, 0))
	var plain: float = 500.0 - foe.hp
	foe.hp = 150.0
	me.cds[Data.MELEE] = 0.0
	arena._cast(me, Data.MELEE, Vector2(100, 0))
	var finishing: float = 150.0 - foe.hp
	report.call("Raptor Strike hits a weak foe harder (%.1f then %.1f)" % [plain, finishing], finishing > plain * 1.4)
	foe.hp = 500.0
	foe.pos = Vector2(400, 0)
	me.cds[Data.UTILITY] = 0.0
	arena._cast(me, Data.UTILITY, Vector2(100, 0))
	report.call("a leaf mimic is not seen from afar", Arena.Brain.nearest_foe(foe, arena) == null)
	foe.pos = Vector2(50, 0)
	me.cds[Data.MELEE] = 0.0
	arena._cast(me, Data.MELEE, Vector2(100, 0))
	var ambush: float = 500.0 - foe.hp
	report.call("and the next blow out of hiding hits harder (%.1f vs %.1f)" % [ambush, plain], ambush > plain * 1.4 and me.cloak_t == 0.0)
	var heals := 0
	for slot in 7:
		var ab: Dictionary = Data.ABILITIES[Data.kit("grass")[slot]]
		if ab.has("heal") or ab.has("heal_self") or ab.has("heal_start") or ab.has("hps") or ab.has("seed"):
			heals += 1
	report.call("the mantis kit no longer heals", heals == 0)
	var fheals := 0
	for slot in 7:
		var ab2: Dictionary = Data.ABILITIES[Data.kit("firefly")[slot]]
		if ab2.has("heal") or ab2.has("heal_self") or ab2.has("heal_start") or ab2.has("hps") or ab2.has("seed"):
			fheals += 1
	report.call("every firefly ability heals (%d of 7)" % fheals, fheals == 7)
	get_tree().quit()


## godot --path game -- --venomtest   venom stacks, the Sting bonus, Lethal Dose, Toxic Cloud and Wing Blur.
## godot --headless --fixed-fps 30 --path game -- --curvetest   bending: a fixed turn, the multipliers, dashes, and Hard's planning.
func _curve_test() -> void:
	Game.persist = false
	start_practice()
	await get_tree().process_frame
	await get_tree().process_frame
	arena.practice_reset()
	arena.practice = false
	arena.practice_element("fire")
	var me = arena.me
	var report := func(what: String, ok: bool): print("CURVETEST %s: %s" % [what, "ok" if ok else "FAIL"])
	report.call("multipliers", Data.curve_of("arc_bolt") == 3.0 and Data.curve_of("fireball") == 1.5 and Data.curve_of("tidal_surge") == 0.25 and Data.curve_of("fang_bite") == 0.0 and Data.curve_of("rhino_charge") == 1.0 and Data.curve_of("web_swing") == 2.0)
	me.pos = Vector2.ZERO
	me.facing = Vector2.RIGHT
	me.curve_in = 1.0
	me.cds[Data.PRIMARY] = 0.0
	arena.shots.clear()
	arena._cast(me, Data.PRIMARY, Vector2(100, 0))
	var shot: Dictionary = arena.shots[0]
	var before: float = shot.vel.angle()
	me.curve_in = -1.0   # letting go or flipping after the shot has left changes nothing
	arena._update_shots(0.1)
	var turned: float = shot.vel.angle() - before
	var want: float = Data.CURVE_BASE * Data.curve_of(shot.id) * 0.1
	report.call("a clockwise shot turns %.3f rad in 0.1 s (wanted %.3f), whatever is held afterwards" % [turned, want], absf(turned - want) < 0.01)
	me.curve_in = -1.0
	me.cds[Data.PRIMARY] = 0.0
	arena.shots.clear()
	arena._cast(me, Data.PRIMARY, Vector2(100, 0))
	var left: Dictionary = arena.shots[0]
	var start: float = left.vel.angle()
	arena._update_shots(0.1)
	report.call("a left bend turns the other way", left.vel.angle() - start < -0.01)
	me.curve_in = 0.0
	me.cds[Data.PRIMARY] = 0.0
	arena.shots.clear()
	arena._cast(me, Data.PRIMARY, Vector2(100, 0))
	var straight: Dictionary = arena.shots[0]
	var line: float = straight.vel.angle()
	arena._update_shots(0.2)
	report.call("no bend flies straight", absf(straight.vel.angle() - line) < 0.001)
	# A dash bends the same way
	me.pos = Vector2.ZERO
	me.facing = Vector2.RIGHT
	me.curve_in = 1.0
	me.cds[Data.MOVEMENT] = 0.0
	arena._cast(me, Data.MOVEMENT, Vector2(100, 0))
	var heading: float = me.rush_dir.angle()
	arena._update_actor(me, 0.05)
	arena._update_actor(me, 0.05)
	report.call("a dash bends too", me.rush_dir.angle() - heading > 0.05)
	me.rush_t = 0.0
	me.curve_in = 0.0
	# Hard plans a bend round a rock the straight line would hit
	var reach: float = Data.ABILITIES[me.spells[Data.PRIMARY]].range
	var foe = arena._make_foe("brute")
	foe.team = 1
	foe.hp = 500.0
	foe.max_hp = 500.0
	foe.move = Vector2.ZERO
	arena.actors.append(foe)
	me.pos = Vector2(-reach * 0.3, 0)
	foe.pos = Vector2(reach * 0.3, 0)
	arena.map.features.append({"t": "rock", "p": Vector2.ZERO, "r": 30.0, "wait": 0.0})
	var plan = Arena.Brain.plan_bend(me, arena, Data.PRIMARY, foe)
	report.call("Hard bends a shot round a rock (%s)" % str(plan), plan != null and plan.bend != 0.0)
	var blocked_score: float = Arena.Brain._fly(me, arena, Data.ABILITIES[me.spells[Data.PRIMARY]], foe, 0.0, 0.0, Data.ABILITIES[me.spells[Data.PRIMARY]].speed, 1.0)
	report.call("a straight shot into the rock scores badly (%.0f)" % blocked_score, blocked_score > 60.0)
	arena.map.features.pop_back()
	# And knows that a gale turns a shot, and may turn it back on the shooter
	arena.map.features.append({"t": "gale", "box": Rect2(-40, -200, 80, 400), "dir": Vector2.LEFT, "wait": 0.0})
	var windy: float = Arena.Brain._fly(me, arena, Data.ABILITIES[me.spells[Data.PRIMARY]], foe, 0.0, 0.0, Data.ABILITIES[me.spells[Data.PRIMARY]].speed, 1.2)
	report.call("a gale that turns the shot is counted (%.0f)" % windy, windy > 60.0)
	arena.map.features.pop_back()
	get_tree().quit()


## godot --headless --fixed-fps 30 --path game -- --ladder 4   Easy, Medium and Hard play each other in mirror duels.
func _ladder_test(n: int) -> void:
	Game.persist = false
	Engine.time_scale = 4.0
	var only: Array = [[0, 1], [1, 2], [0, 2]]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--off="):
			Arena.Brain.skip = PackedStringArray(a.substr(6).split(","))
		if a.begins_with("--pair="):
			var ij: PackedStringArray = a.substr(7).split(",")
			only = [[int(ij[0]), int(ij[1])]]
	var names := ["Easy", "Medium", "Hard"]
	for m in only:
		var wins := [0, 0]
		var draws := 0
		for i in n:
			var el: String = Data.ELEMENT_ORDER[(i * 3 + m[0]) % Data.ELEMENT_ORDER.size()]
			var kit: Array = Data.ELEMENTS[el].kit.duplicate()
			var swap: bool = i % 2 == 1
			arena = Arena.new()
			arena.duel = true
			arena.duel_round = 0
			arena.duel_score = [0, 0]
			arena.map_id = Maps.run_order(5)[i % 5]
			arena.kits = [kit, kit.duplicate()]
			arena.bases = [el, el]
			arena.pool = Data.ELEMENT_ORDER.slice(0, 3)
			arena.autoplay = true
			arena.tiers = [m[1], m[0]] if swap else [m[0], m[1]]
			arena.test_skill = 0.5
			var outcome := [""]
			arena.finished.connect(func(r): outcome[0] = r)
			add_child(arena)
			while outcome[0] == "" and is_instance_valid(arena) and arena.time < 150.0:
				await get_tree().process_frame
			if outcome[0] == "":
				draws += 1
			else:
				var team0_won: bool = outcome[0] == "won"
				var high_won: bool = team0_won == swap
				wins[1 if high_won else 0] += 1
			arena.queue_free()
			arena = null
			await get_tree().process_frame
		print("LADDER %s %d - %d %s (%d duels, %d unfinished, mirror kits)" % [names[m[0]], wins[0], wins[1], names[m[1]], n, draws])
	get_tree().quit()


func _venom_test() -> void:
	Game.persist = false
	start_practice()
	await get_tree().process_frame
	await get_tree().process_frame
	arena.practice_reset()
	arena.practice = false
	arena.practice_element("wasp")
	var me = arena.me
	me.pos = Vector2.ZERO
	var foe = arena._make_foe("brute")
	foe.team = 1
	foe.pos = Vector2(60, 0)
	foe.hp = 500.0
	foe.max_hp = 500.0
	foe.resist = 1.0
	arena.actors.append(foe)
	var dt := 1.0 / 60.0
	var report := func(what: String, ok: bool): print("VENOMTEST %s: %s" % [what, "ok" if ok else "FAIL"])
	arena.envenom(foe, 1.0, me)
	var one: float = foe.hp
	for i in 320:
		arena._update_status(foe, dt)
	var lost_one: float = one - foe.hp
	report.call("one stack hurts over five seconds (%.1f)" % lost_one, lost_one > 4.0 and foe.venom == 0.0)
	foe.hp = 500.0
	arena.envenom(foe, 4.0, me)
	arena.envenom(foe, 4.0, me)
	report.call("stacks stop at five", foe.venom == 5.0)
	for i in 300:
		arena._update_status(foe, dt)
	report.call("five stacks hurt about five times as much (%.1f)" % (500.0 - foe.hp), (500.0 - foe.hp) > lost_one * 4.0)
	# Sting hits harder for every stack already in the foe
	foe.hp = 500.0
	foe.venom = 0.0
	me.pos = Vector2.ZERO
	foe.pos = Vector2(50, 0)
	me.facing = Vector2.RIGHT
	me.cds[Data.MELEE] = 0.0
	arena._cast(me, Data.MELEE, Vector2(100, 0))
	var plain: float = 500.0 - foe.hp
	foe.hp = 500.0
	foe.venom = 3.0
	foe.venom_t = 5.0
	me.cds[Data.MELEE] = 0.0
	arena._cast(me, Data.MELEE, Vector2(100, 0))
	var boosted: float = 500.0 - foe.hp
	report.call("a Sting hits harder with venom in the foe (%.1f then %.1f)" % [plain, boosted], boosted > plain + 3.0)
	# Lethal Dose gives everyone nearby the full five stacks
	foe.venom = 0.0
	foe.hp = 500.0
	me.cds[Data.ULTIMATE] = 0.0
	arena._cast(me, Data.ULTIMATE, Vector2(100, 0))
	report.call("Lethal Dose gives five stacks and a burst (%.0f)" % (500.0 - foe.hp), foe.venom == 5.0 and foe.hp < 500.0)
	# Toxic Cloud keeps adding stacks
	foe.venom = 0.0
	foe.hp = 500.0
	me.cds[Data.UTILITY] = 0.0
	me.facing = Vector2.RIGHT
	arena._cast(me, Data.UTILITY, Vector2(100, 0))
	foe.pos = arena.zones[arena.zones.size() - 1].pos
	for i in 150:
		arena._update_zones(dt)
	report.call("Toxic Cloud stacks venom on foes inside it (%d)" % int(foe.venom), foe.venom >= 3.0)
	# Wing Blur: untouchable for a moment
	me.hp = me.max_hp
	me.cds[Data.SHIELD] = 0.0
	arena._cast(me, Data.SHIELD, Vector2(100, 0))
	arena.hit(me, 30.0, Vector2(200, 0), foe)
	report.call("nothing touches you during the blur", me.hp == me.max_hp)
	for i in 60:
		arena._update_actor(me, dt)
	arena.hit(me, 30.0, Vector2(0, 0), foe)
	report.call("and it ends", me.hp < me.max_hp)
	get_tree().quit()


## godot --path game -- --countertest   Raised Claws: windup, perfect window, one catch per cast, boss rules.
func _counter_test() -> void:
	Game.persist = false
	start_practice()
	await get_tree().process_frame
	await get_tree().process_frame
	arena.practice_reset()
	arena.practice = false
	arena.practice_element("crab")
	var me = arena.me
	me.pos = Vector2.ZERO
	var foe = arena._make_foe("imp")
	foe.team = 1
	foe.pos = Vector2(60, 0)
	foe.hp = 500.0
	foe.max_hp = 500.0
	arena.actors.append(foe)
	var dt := 1.0 / 60.0
	var report := func(what: String, ok: bool): print("COUNTERTEST %s: %s" % [what, "ok" if ok else "FAIL"])
	var tick := func(n: int):
		for i in n:
			arena._update_actor(me, dt)
	# 1. hit while the claws are still coming up: it lands
	arena._cast(me, Data.SHIELD, Vector2(100, 0))
	tick.call(5)
	var hp0: float = me.hp
	arena.hit(me, 20.0, Vector2(200, 0), foe)
	report.call("a hit during the windup lands", me.hp < hp0)
	# 2. a hit just inside the perfect window: caught, sent back at 1.5x, recharge back
	me.hp = me.max_hp
	me.cds[Data.SHIELD] = 99.0
	tick.call(16)
	report.call("the window is open after the windup", me.counter_window > 0.0)
	var before: float = foe.hp
	arena.hit(me, 20.0, Vector2(200, 0), foe)
	report.call("a perfect catch takes no damage", me.hp == me.max_hp)
	report.call("and returns 1.5 times the damage (%.0f)" % (before - foe.hp), absf((before - foe.hp) - 30.0) < 0.6)
	report.call("and resets the recharge", me.cds[Data.SHIELD] == 0.0)
	# 3. one catch per cast
	hp0 = me.hp
	arena.hit(me, 20.0, Vector2(200, 0), foe)
	report.call("only one catch per cast", me.hp < hp0)
	# 4. a late catch: negated, returned at 1x, no recharge
	me.hp = me.max_hp
	arena._cast(me, Data.SHIELD, Vector2(100, 0)) if me.cds[Data.SHIELD] <= 0.0 else null
	tick.call(40)
	report.call("the window has closed but the claws are still up", me.counter_window <= 0.0 and me.counter_hold > 0.0)
	me.cds[Data.SHIELD] = 99.0
	before = foe.hp
	arena.hit(me, 20.0, Vector2(200, 0), foe)
	report.call("a late catch is negated and sent back at 1x (%.0f)" % (before - foe.hp), me.hp == me.max_hp and absf((before - foe.hp) - 20.0) < 0.6)
	report.call("and gives no recharge back", me.cds[Data.SHIELD] > 90.0)
	# 5. a boss's blow: nothing sent back unless perfect, and then no more than the ultimate
	var boss = arena._make_foe("warden")
	boss.team = 1
	boss.pos = Vector2(80, 0)
	boss.hp = 1000.0
	boss.max_hp = 1000.0
	arena.actors.append(boss)
	me.cds[Data.SHIELD] = 0.0
	me.hp = me.max_hp
	arena._cast(me, Data.SHIELD, Vector2(100, 0))
	tick.call(24)
	before = boss.hp
	me.counter_window = 0.0
	arena.hit(me, 60.0, Vector2(300, 0), boss)
	report.call("a normal catch of a boss blow is negated and returns nothing", me.hp == me.max_hp and boss.hp == before)
	me.cds[Data.SHIELD] = 0.0
	arena._cast(me, Data.SHIELD, Vector2(100, 0))
	tick.call(16)
	var cap: float = arena._counter_cap(me)
	arena.hit(me, 500.0, Vector2(300, 0), boss)
	report.call("a perfect catch of a boss blow is capped at the ultimate (%.0f of %.0f)" % [before - boss.hp, cap], me.hp == me.max_hp and absf((before - boss.hp) - cap) < 0.6)
	# 6. a shot is turned round
	boss.alive = false
	foe.pos = Vector2(200, 0)
	me.cds[Data.SHIELD] = 0.0
	arena._cast(me, Data.SHIELD, Vector2(100, 0))
	tick.call(16)
	arena.shots.clear()
	var shot: Dictionary = arena._shoot(foe, "ember_dart", Data.ABILITIES.ember_dart, Vector2.LEFT)
	me.pos = Vector2.ZERO
	me.knock = Vector2.ZERO
	shot.pos = Vector2(40, 0)
	arena._update_shots(dt)
	report.call("a shot is thrown back at its shooter", arena.shots.size() == 1 and arena.shots[0].team == me.team and arena.shots[0].vel.x > 0.0)
	get_tree().quit()


## godot --path game -- --errandtest   the Errand Ant strikes with the summoner's melee, or burrows away unused.
func _errand_test() -> void:
	Game.persist = false
	start_practice()
	await get_tree().process_frame
	await get_tree().process_frame
	arena.practice_reset()
	arena.practice_element("grass")
	arena.me.spells[Data.UTILITY] = "errand_ant"
	var me = arena.me
	me.pos = Vector2.ZERO
	me.hp = 40.0
	me.facing = Vector2.RIGHT
	arena._cast(me, Data.UTILITY, Vector2(100, 0))
	var made: int = arena.actors.filter(func(e): return e.kind == "errand").size()
	var dummy_hp: float = 1000.0
	for i in 150:
		await get_tree().process_frame
		for d in arena.actors:
			if d.kind == "dummy":
				dummy_hp = minf(dummy_hp, d.hp)
	var left: int = arena.actors.filter(func(e): return e.kind == "errand").size()
	print("ERRANDTEST made %d, a dummy now at %.0f of 300 (%s), you at %.0f of 40 (%s), errands left %d (%s)" % [made, dummy_hp, "ok" if dummy_hp < 300.0 else "FAIL", me.hp, "ok" if me.hp > 40.0 else "FAIL", left, "ok" if left == 0 else "FAIL"])
	# With no melee part the ant bites with its own pincers instead of doing nothing.
	arena.practice_reset()
	me.spells[Data.MELEE] = ""
	me.cds[Data.UTILITY] = 0.0
	arena._cast(me, Data.UTILITY, Vector2(100, 0))
	var bare = null
	for e in arena.actors:
		if e.kind == "errand":
			bare = e
	print("ERRANDTEST with no melee part the ant gets its own pincers: %s" % ("ok" if bare != null and bare.spells[Data.MELEE] == "pincer_snap" else "FAIL"))

	# With nobody to reach it leaves when its time is up.
	arena.practice_reset()
	for d in arena.actors:
		if d.kind == "dummy":
			d.alive = false
	me.cds[Data.UTILITY] = 0.0
	arena._cast(me, Data.UTILITY, Vector2(100, 0))
	for i in 270:
		await get_tree().process_frame
	left = arena.actors.filter(func(e): return e.kind == "errand").size()
	print("ERRANDTEST unused ant gone after its time: %s" % ("ok" if left == 0 else "FAIL"))
	get_tree().quit()


## godot --path game -- --drafttest   plays through the ability race, picking the middle card every time.
func _draft_test() -> void:
	Game.persist = false
	Game.data.race = not OS.get_cmdline_user_args().has("--norace")
	start_run()
	print("DRAFTTEST race %s, elements %s" % [Game.data.race, pool])
	while drafting:
		await get_tree().create_timer(0.4 + rng.randf() * 3.0).timeout
		if drafting and not _has_pick(0):
			var opts := _options()
			_grab(opts[rng.randi() % opts.size()])
	await get_tree().process_frame
	for m in 3:
		var names := []
		for id in kits[m]:
			names.append(id)
		print("DRAFTTEST ", Data.TEAM_NAMES[m], " ", names)
	get_tree().quit()


## godot --path game --fixed-fps 30 -- --adventuretest   the computer plays the island for up to ten minutes of game time.
func _adventure_test() -> void:
	# Checks the world: every exit and chest can be walked to, then keys, the seal and the boss.
	Game.persist = false
	# "rules", "growth", "sites", "garden", "orchid", "twist", "tide", "cinders", "later", "bosses", "walks" or "world" runs only that part, so they can go side by side.
	var only := OS.get_cmdline_user_args()
	var part := func(name: String) -> bool: return only.has(name) or not (only.has("rules") or only.has("growth") or only.has("walks") or only.has("world") or only.has("sites") or only.has("garden") or only.has("orchid") or only.has("twist") or only.has("tide") or only.has("cinders") or only.has("later") or only.has("bosses"))
	if part.call("rules"):
		await _run_test()
	if part.call("growth"):
		await _growth_test()
	if part.call("sites"):
		await _sites_test()
	if part.call("garden"):
		await _garden_test()
	if part.call("orchid"):
		await _orchid_test()
	if part.call("twist"):
		await _twist_test()
	if part.call("tide"):
		await _tide_test()
	if part.call("cinders"):
		await _cinders_test()
	if part.call("later"):
		await _later_test()
	if part.call("bosses"):
		await _bosses_test()
	if not part.call("walks") and not part.call("world"):
		get_tree().quit()
		return
	Game.data.adventure = Run.fresh("beetle", 7)
	Game.data.adventure.worlds = ["bloom", "ember", "hollows"]
	Game.data.adventure.kits = [Data.kit("fire")]
	start_adventure()
	await _wait(0.3)
	var won := [false]
	arena.finished.disconnect(_on_adventure_finished)
	arena.finished.connect(func(r): won[0] = r == "won")
	arena.set_process(false)
	var bad := 0
	var total := 0
	var World = Arena.World
	var walk := func(from: Vector2, to: Vector2, map, seconds: float) -> Array:
		arena.map = map
		map.follow(from)
		var a = Arena.Actor.new()
		a.radius = 20.0
		a.pos = map.safe_spot(from)
		a.last_pos = a.pos
		var goal = {"pos": to}
		var team: Array = arena.actors
		arena.actors = [a]
		var steps := 0
		while steps < seconds * 30.0 and a.pos.distance_to(to) >= 46.0:
			steps += 1
			map.follow(a.pos)
			var move: Vector2 = map.steer(a, (to - a.pos).normalized(), goal)
			a.pos += move * 157.0 / 30.0
			a.hp = a.max_hp
			a.stun_t = 0.0
			map.update(1.0 / 30.0, arena)
			arena._settle(a)
			if map.height(a.pos) < 0.0:
				a.pos = a.safe
		arena.actors = team
		return [a.pos.distance_to(to) < 46.0, a.pos, steps / 30.0]
	# Every site and chest of the large world, one after the other, whatever the scenery this run.
	var land := "bloom"
	for word in only:
		if word in Run.WORLDS or word in ["first_meadow", "woodland", "marsh"]:
			land = word
	var tour := 0.0
	var first := 7  # a number picks other layouts, to try many side by side
	for word in only:
		if word.is_valid_int():
			first = int(word)
	for run_seed in ([first, first + 1, first + 2] if part.call("walks") else []):
		World.prepare(run_seed, land in ["first_meadow", "woodland", "marsh"])
		var map = World.make_map(land)
		var at: Vector2 = World.AREAS[land].start
		tour = 0.0
		# A route over the whole world shows what can be reached; the walker then follows it in stretches.
		map.follow(at)
		map._scout()
		var whole := AStarGrid2D.new()
		var reach := Vector2i((World.half(land) / map.cell).floor())
		whole.region = Rect2i(-reach, reach * 2 + Vector2i.ONE)
		whole.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		whole.update()
		for x in range(-reach.x, reach.x + 1):
			for y in range(-reach.y, reach.y + 1):
				whole.set_point_solid(Vector2i(x, y), map._look(Vector2i(x, y)))
		var open_by := func(p: Vector2) -> Vector2i:
			var mid := Vector2i((p / map.cell).round())
			for far in 5:
				for x in range(-far, far + 1):
					for y in range(-far, far + 1):
						var c := mid + Vector2i(x, y)
						if whole.region.has_point(c) and not whole.is_point_solid(c):
							return c
			return mid
		for site in World.AREAS[land].sites:
			var goal: Vector2 = site.at
			for chest in World.chests(land):
				if chest.id == site.id:
					goal = chest.at
			if site.has("to"):
				goal += Vector2(0, 90)
			elif site.id.begins_with("heave") or site.id.begins_with("ledges"):
				goal = site.at + Vector2(0, 330)  # what lifts you up there is checked by itself ("later")
			elif site.id.begins_with("glade"):
				pass  # its chest is up on the terrace
			elif goal == site.at:
				goal = map.safe_spot(goal) if site.id.begins_with("cross") or site.id.begins_with("gate") or not World.chests(land).any(func(c): return c.id == site.id) else goal
			var route: Array = whole.get_id_path(open_by.call(at), open_by.call(goal))
			var got: Array = [not route.is_empty(), at, 0.0]
			for k in range(12, route.size() + 12, 12):
				# Missing one of the waypoints (a wind took you past it) is no matter; missing the site is.
				if not route.is_empty():
					var leg: Array = walk.call(got[1], Vector2(route[k]) * map.cell if k < route.size() - 6 else goal, map, 10.0 if k < route.size() - 6 else (80.0 if site.get("major", false) else 30.0))
					got = [leg[0], leg[1], got[2] + leg[2]]
					if k >= route.size() - 6:
						break
			total += 1
			tour += got[2]
			if not got[0]:
				print("WORLD %s on the way to %s (%s), stopped at %s, seed %d" % ["no route" if route.is_empty() else "stuck", site.id, goal, got[1].round(), run_seed])
				bad += 1
			at = goal
	for pair in [["den", Vector2(0, 480), Vector2(0, -100)], ["warren", World.AREAS.warren.start, Vector2(0, 0)], ["den", Vector2(0, -100), Vector2(0, 560)], ["scorpion", Vector2(0, 480), Vector2(0, -100)], ["pit", Vector2(0, 480), Vector2(0, -100)], ["eyrie", Vector2(0, 480), Vector2(0, -160)], ["chamber", Vector2(0, 480), Vector2(0, -100)]]:
		total += 1
		var got: Array = walk.call(pair[1], pair[2], World.make_map(pair[0]), 40.0)
		if not got[0]:
			print("WORLD stuck in %s going to %s, stopped at %s" % [pair[0], pair[2], got[1].round()])
			bad += 1
	print("WORLD walks: %d of %d arrive; round every site of %s without a fight: %.0f s" % [total - bad, total, World.AREAS[land].name, tour])
	if not part.call("world"):
		get_tree().quit()
		return
	World.prepare(7)
	arena.load_area("bloom", "")
	arena.set_process(true)
	await _wait(0.4)
	# Only what is near you is on the map, and camps rest when you leave them.
	var camps: int = World.AREAS.bloom.camps.size()
	var near: int = arena.actors.size()
	arena.me.pos = Vector2(-640, 1780) + Vector2(0, -300)
	await _wait(0.5)
	var woken = arena.actors.filter(func(a): return a.team == 1)[0]
	woken.hp = 1.0
	arena.me.pos = Vector2(2550, 900)
	arena.me.placed = false
	await _wait(0.5)
	print("WORLD camps left behind are put away (%d camps, %d bugs near the start): %s" % [camps, near, "ok" if not woken in arena.actors and arena.actors.size() < 16 else "FAIL"])
	arena.me.pos = Vector2(-640, 1480)
	arena.me.placed = false
	await _wait(0.5)
	# Streamed actors have a stable camp and slot, not a stable object identity.
	var returned: Array = arena.actors.filter(func(a): return a.camp == woken.camp and a.camp_slot == woken.camp_slot)
	if returned.size() == 1:
		woken = returned[0]
	print("WORLD and are there, rested, when you come back: %s" % ["ok" if returned.size() == 1 and woken.hp == woken.max_hp else "FAIL"])
	# Foes do not follow you across the world.
	woken.home = arena.me.pos + Vector2(-1000, 0)
	arena.wake(woken)
	woken.pos = arena.me.pos + Vector2(-60, 0)
	await _wait(0.5)
	var gave_up: bool = woken.going_home
	var gap: float = woken.pos.distance_to(woken.home)
	arena.me.reborn_t = 9.0
	await _wait(2.0)
	print("WORLD a foe far from home gives up and walks back (%d to %d away): %s" % [gap, woken.pos.distance_to(woken.home), "ok" if gave_up and woken.pos.distance_to(woken.home) < gap - 40.0 else "FAIL"])
	# The den stays shut until three major chests are opened, and those until their guards are beaten.
	var lair: Dictionary = World.AREAS.bloom.links.filter(func(l): return l.to == "den")[0]
	arena.me.pos = lair.box.get_center()
	arena.me.placed = false
	await _wait(0.2)
	print("WORLD the den is shut without petals: %s" % ["ok" if arena.area == "bloom" else "FAIL"])
	for chest in World.chests("bloom").filter(func(c): return c.major).slice(0, 3):
		for i in 2:
			arena.me.pos = chest.at
			arena.me.placed = false
			arena.me.hp = arena.me.max_hp
			await _wait(0.2)
			# Now and then a chest holds a rare prize, whose screen pauses the game once all is calm.
			arena.adv.prizes = []
			if arena.paused:
				arena.toggle_pause()
				await _wait(0.2)
			if i == 0:
				if arena.world_state().chests.has(chest.id):
					print("WORLD the chest at %s opened with its guards alive: FAIL" % chest.id)
				arena.world_state().cleared.append_array(World.guards("bloom", chest))
				arena.actors = arena.actors.filter(func(a): return a.team == 0)
	if arena.paused:
		arena.toggle_pause()
	print("WORLD three major chests give %d petals: %s" % [arena.world_state().petals, "ok" if arena.world_state().petals == 3 else "FAIL"])
	arena.me.pos = lair.box.get_center()
	arena.me.placed = false
	await _wait(0.2)
	print("WORLD the den opens with petals: %s" % ["ok" if arena.area == "den" else "FAIL"])
	arena.boss_ref.awake = false  # with her awake you must really walk, which this does not
	arena.boss_ref.attack_t = 99.0
	arena.me.pos = Vector2(0, 595)
	await _wait(0.2)
	print("WORLD and you can walk back out (%s): %s" % [arena.me.pos.round(), "ok" if arena.area == "bloom" and arena.me.pos.distance_to(lair.box.get_center()) < 400.0 else "FAIL"])
	# A hole in the warren drops you underground, hurt; the stairs there lead back up.
	arena.load_area("warren", "n")
	var hp_before: float = arena.me.hp
	arena.me.pos = World.AREAS.warren.links[0].box.get_center()
	await _wait(0.3)
	print("WORLD a hole drops you under the warren (%s, hp %d to %d): %s" % [arena.area, hp_before, arena.me.hp, "ok" if arena.area == "under" and arena.me.hp < hp_before else "FAIL"])
	arena.me.pos = World.AREAS.under.links[0].box.get_center()
	# Looked at straight away: the winds up there soon carry you off.
	await _wait(0.1)
	print("WORLD the stairs lead back up (%s, at %s): %s" % [arena.area, arena.me.pos.round(), "ok" if arena.area == "warren" and arena.me.pos.distance_to(World.AREAS.warren.start) < 80.0 else "FAIL"])
	# However you come back to the warren's entrance, you can walk out of it.
	var burrow: Dictionary = World.AREAS.bloom.links.filter(func(l): return l.to == "warren")[0]
	for way in [["from the world above", "bloom", burrow.box.get_center()], ["up from underground", "under", World.AREAS.under.links[0].box.get_center()], ["from the middle", "warren", World.AREAS.warren.links[2].box.get_center()]]:
		arena.load_area(way[1], "")
		arena.actors = arena.actors.filter(func(a): return a.team == 0)
		arena.me.pos = way[2]
		arena.me.placed = false
		await _wait(0.4)
		var came: String = arena.area
		arena.stick_vec = Vector2(0, -1)
		for i in 20:
			await _wait(0.1)
			if arena.area != "warren":
				break
		arena.stick_vec = Vector2.ZERO
		await _wait(0.2)
		print("WORLD the warren can be left, %s: %s" % [way[0], "ok" if came == "warren" and arena.area == "bloom" else "FAIL"])
	arena.load_area("den", "", Vector2(0, 480))
	await _wait(0.2)
	if arena.boss_ref != null:
		arena.dot(arena.boss_ref, 100000.0, Color.WHITE)
	for i in 8:
		if arena.paused:
			arena.toggle_pause()
		await _wait(0.4)
	print("WORLD killing the first boss does not end the run: %s" % ["ok" if not won[0] and arena.area == "den" else "FAIL"])
	# The cocoon leads on.
	arena.autoplay = false
	arena.me.pos = World.AREAS.den.cocoon
	arena.me.placed = false
	await _wait(0.2)
	print("WORLD the cocoon opens: %s" % ["ok" if arena.overlay == "cocoon" and arena.paused else "FAIL"])
	arena.toggle_pause()
	await _wait(0.3)
	print("WORLD and can be left for later: %s" % ["ok" if not arena.paused and arena.area == "den" else "FAIL"])
	arena.me.pos = Vector2(0, 300)
	await _wait(0.2)
	arena.me.pos = World.AREAS.den.cocoon
	await _wait(0.2)
	var page = arena.pause_layer.get_child(0)
	var offers: Array = page.offers.duplicate()
	page._choose(0)
	var early: bool = page.chosen < 0
	await _wait(page.WRAP + 0.3)
	arena.me.hp = 20.0
	page._choose(0)
	await _wait(1.3)
	if arena.paused:
		arena.pause_layer.get_child(0)._choose(0)
	var stage_saved: int = Game.data.adventure.stage
	await _wait(2.0)
	var slot := int(offers[0][0])
	print("WORLD three twists, none chosen while the silk closes: %s" % ["ok" if offers.size() == 3 and early else "FAIL"])
	print("WORLD your choice takes you to the Cinderlands, healed and twisted (%s): %s" % [offers[0][1],
		"ok" if stage_saved == 2 and arena.area == "ember" and not arena.paused and offers[0][1] in Arena.Twist.stack(arena.me.twists[slot]) and arena.me.hp == arena.me.max_hp and arena.world_state().petals == 0 and not arena.world_state().boss else "FAIL"])
	var tick = arena._make_foe("imp")
	arena._place_sleeper(tick, arena.me.pos + Vector2(200, 0), 100.0)
	print("WORLD foes there are tougher (%.0f health): %s" % [tick.max_hp, "ok" if is_equal_approx(tick.max_hp, Data.FOES.imp.hp * 1.4) else "FAIL"])
	# Put away and taken out again.
	Run.save(arena)
	Game.data.adventure = JSON.parse_string(JSON.stringify(Game.data.adventure))
	arena.queue_free()
	start_adventure()
	await _wait(0.4)
	arena.finished.disconnect(_on_adventure_finished)
	arena.finished.connect(func(r): won[0] = r == "won")
	print("WORLD a saved run comes back to the Cinderlands with its twist: %s" % ["ok" if arena.area == "ember" and offers[0][1] in Arena.Twist.stack(arena.me.twists[slot]) else "FAIL"])
	var gate: Dictionary = World.AREAS.ember.links.filter(func(l): return l.to == "scorpion")[0]
	for chest in World.chests("ember").filter(func(c): return c.major).slice(0, 3):
		for id in World.guards("ember", chest):
			arena.world_state().cleared.append(id)
		arena._open(chest)
	arena.adv.prizes = []  # as above
	await _wait(0.1)
	if arena.paused:
		arena.toggle_pause()
	arena.me.pos = gate.box.get_center()
	arena.me.placed = false
	await _wait(0.3)
	print("WORLD three embers open the Scorpion's Den (%s): %s" % [arena.area, "ok" if arena.area == "scorpion" and arena.boss_ref != null and arena.boss_ref.kind == "warden" else "FAIL"])
	if arena.boss_ref != null:
		arena.boss_ref.awake = false  # awake, you must really walk out, which this does not
		arena.boss_ref.attack_t = 99.0
	arena.me.pos = Vector2(0, 595)
	await _wait(0.2)
	print("WORLD which you can walk out of: %s" % ["ok" if arena.area == "ember" else "FAIL"])
	arena.load_area("scorpion", "", Vector2(0, 480))
	await _wait(0.2)
	arena.dot(arena.boss_ref, 100000.0, Color.WHITE)
	for i in 8:
		if arena.paused:
			arena.toggle_pause()
		await _wait(0.4)
	print("WORLD the Scorpion leaves a cocoon too, not the end: %s" % ["ok" if not won[0] and arena._cocoon_at() != Vector2.INF else "FAIL"])
	var more: Array = Arena.Twist.offers(arena.adv)
	Run.emerge(arena, int(more[0][0]), more[0][1])
	await _wait(1.5)
	if arena.area == "scorpion":
		arena._next_world()
		await _wait(0.5)
	var last_tick = arena._make_foe("imp")
	arena._place_sleeper(last_tick, arena.me.pos + Vector2(200, 0), 100.0)
	print("WORLD it leads to the Hollows, the third world, with tougher foes yet (%s, %.0f health): %s" % [arena.area, last_tick.max_hp, "ok" if arena.area == "hollows" and is_equal_approx(last_tick.max_hp, Data.FOES.imp.hp * 1.8) else "FAIL"])
	arena.load_area("pit", "", Vector2(0, 480))
	await _wait(0.2)
	arena.dot(arena.boss_ref, 100000.0, Color.WHITE)
	for i in 8:
		if arena.paused:
			arena.toggle_pause()
		await _wait(0.4)
	print("WORLD killing the last boss wins: %s" % ["ok" if won[0] else "FAIL"])
	get_tree().quit()


func _check(what: String, ok: bool) -> void:
	print("RUN %s: %s" % [what, "ok" if ok else "FAIL"])


## Leaf Mimic in the large world: it does not wake sleepers, and foes search where they last saw you.
func _leaf_check() -> void:
	_new_run("grass")
	await _wait(0.2)
	_to_meadow()
	await _wait(0.4)
	var me = arena.me
	for kind in ["brute", "wizard"]:
		for hiding in [true, false]:
			arena.actors = [me]
			me.cloak_t = 0.0
			me.reborn_t = 99.0
			var foe = arena._make_rival(rng, true) if kind == "wizard" else arena._make_foe(kind)
			arena._place_sleeper(foe, arena.map.safe_spot(me.pos + Vector2(200, 0)), 310.0)
			foe.camp = "test"
			me.cloak_t = 4.0 if hiding else 0.0
			await _wait(0.6)
			_check("a sleeping %s %s" % [kind, "does not notice a leaf" if hiding else "wakes when you are in plain sight"], foe.awake != hiding)
			if hiding:
				continue
			# It has seen you. Hide, slip away, and see where it goes.
			var last: Vector2 = foe.seen
			me.cloak_t = 20.0
			var here: Vector2 = me.pos
			me.pos = arena.map.safe_spot(here + Vector2(-420, 0))
			foe.pos = arena.map.safe_spot(last + Vector2(260, 0))
			foe.knock = Vector2.ZERO
			await _wait(6.0)
			_check("a %s that lost you searches where it saw you (%d away)" % [kind, foe.pos.distance_to(last)], foe.awake and foe.pos.distance_to(last) < 170.0)
			me.cloak_t = 0.0
			me.pos = here
			await _wait(0.3)
			_check("and finds you again once you show yourself", foe.seen.distance_to(me.pos) < 60.0)


## scripts/run_hidden.ps1 -Test gardenshots   the garden, its plants at work and the great flower.
func _garden_shots() -> void:
	shots = true
	Game.persist = false
	_new_run("grass")
	await get_tree().create_timer(0.5).timeout
	var flower: Dictionary = Arena.World.AREAS.bloom.spots.filter(func(s): return s.kind == "flower")[0]
	arena.load_area("bloom", "", flower.at + Vector2(0, 170))
	var me = arena.me
	await get_tree().create_timer(1.0).timeout
	await _shot("garden_middle")
	me.pos = flower.at + Vector2(-330, 30)
	me.reborn_t = 0.0
	var traps: Array = arena.map.features.filter(func(f): return f.t == "flytrap")
	var trap: Dictionary = traps[0]
	var foe = arena._make_foe("brute")
	arena._place_sleeper(foe, trap.p, 0.0)
	foe.awake = true
	await get_tree().create_timer(0.15).timeout
	await _shot("garden_warning")
	await get_tree().create_timer(0.35).timeout
	await _shot("garden_shut")
	arena.world_state().fed = 2
	await get_tree().create_timer(1.6).timeout
	me.pos = flower.at + Vector2(330, 0)
	await get_tree().create_timer(0.8).timeout
	await _shot("garden_right")
	me.pos = flower.at + Vector2(0, 30)
	arena.use_spot(flower)
	await get_tree().create_timer(0.8).timeout
	await _shot("garden_open")
	get_tree().quit()


## The Orchid Mantis: hiding, being found, the lunge into a trap, and the changes of stage.
func _orchid_test() -> void:
	_new_run("earth")
	await _wait(0.2)
	arena.load_area("den", "", Vector2(0, 480))
	await _wait(0.1)
	var me = arena.me
	var boss = arena.boss_ref
	var m: Dictionary = boss.mind
	var fakes := func() -> Array: return arena.actors.filter(func(a): return a.alive and a.kind == "falseflower")
	var put := func(at: Vector2):
		me.pos = at
		me.last_pos = at
		me.placed = false
		me.knock = Vector2.ZERO
		me.hp = me.max_hp
	_check("she starts as one flower among five", boss.kind == "orchid" and m.state == "hide" and fakes.call().size() == 4)
	_check("the traps are shut buds at first", arena.map.features.filter(func(f): return f.t == "flytrap").all(func(f): return not Arena.Maps.Garden.ready(f)))
	arena.wake(boss)
	put.call(boss.pos + Vector2(0, 250))
	arena.hit(fakes.call()[0], 5.0, Vector2.ZERO, me)
	await _wait(0.8)
	_check("strike a false flower and she answers with petals", fakes.call().size() == 3 and m.state == "hide" and arena.shots.size() > 0)
	arena.shots.clear()
	put.call(boss.pos + Vector2(0, 250))
	var full: float = boss.hp
	arena.hit(boss, 10.0, Vector2.ZERO, me)
	_check("strike hers and she reels, hurt harder (%.0f for 10)" % (full - boss.hp), m.state == "open" and full - boss.hp > 14.0 and fakes.call().is_empty())
	# Left to herself she fights a little, then hides again.
	var hid := false
	for i in 120:
		await _wait(0.1)
		me.hp = me.max_hp
		if m.state == "hide":
			hid = true
			break
	_check("after two attacks she hides again", hid and fakes.call().size() == 4)
	put.call(boss.pos + Vector2(0, 80))
	await _wait(1.0)
	_check("walk up to her and she strikes", me.hp < me.max_hp and m.state != "hide")
	# The door.
	boss.mind.state = "hunt"
	boss.mind.t = 3.0
	boss.mind.acts = 0
	put.call(Vector2(0, 540))
	await _wait(0.1)
	me.knock = Vector2(0, 900)
	await _wait(0.6)
	_check("her blows cannot throw you out of the door", arena.area == "den")
	# Stage two.
	put.call(Vector2(0, 300))
	arena.hit(boss, boss.hp - boss.max_hp * 0.6, Vector2.ZERO, me)
	for i in 40:
		await _wait(0.1)
		me.hp = me.max_hp
		if int(m.stage) == 2:
			break
	await _wait(1.0)
	var trap: Dictionary = arena.map.features.filter(func(f): return f.t == "flytrap")[2]
	_check("at 65% health the traps open", int(m.stage) == 2 and Arena.Maps.Garden.ready(trap))
	var aim := func(from: Vector2, way: Vector2):
		boss.pos = from
		boss.knock = Vector2.ZERO
		m.dir = way
		m.state = "aim"
		m.t = 0.05
	put.call(Vector2(0, 230))
	me.move = Vector2.ZERO
	aim.call(Vector2(-260, 230), Vector2.RIGHT)
	await _wait(0.6)
	_check("a lunge hits whoever stands in its way (%d of %d)" % [me.hp, me.max_hp], me.hp < me.max_hp - 10.0)
	put.call(Vector2(0, 480))
	aim.call(trap.p + Vector2(-260, 0), Vector2.RIGHT)
	await _wait(0.6)
	_check("a lunge over a flytrap is caught", m.state == "held" and boss.pos.distance_to(trap.p) < 30.0)
	full = boss.hp
	arena.hit(boss, 10.0, Vector2.ZERO, me)
	_check("and she is hurt harder while it holds her", full - boss.hp > 14.0)
	await _wait(3.4)
	_check("then that trap needs a long rest", m.state != "held" and not Arena.Maps.Garden.ready(trap) and trap.wait > 5.0)
	# Stage three.
	boss.hp = boss.max_hp * 0.2
	m.state = "hunt"
	await _wait(0.2)
	_check("at 25% the flowers sprout again", int(m.stage) == 3 and fakes.call().size() == 5)
	put.call(fakes.call()[0].pos + Vector2(0, 75))
	m.state = "rage"
	m.t = 5.0
	arena.shots.clear()
	await _wait(1.6)
	_check("and bite", me.hp < me.max_hp)
	arena.hit(boss, 1000.0, Vector2.ZERO, me)
	_check("beating her leaves a cocoon and no flowers", arena.world_state().boss and not boss.alive and fakes.call().is_empty() and arena._cocoon_at() != Vector2.INF)


## Starts a run in the Cinderlands and stands you at its landmark. Returns where that is.
func _to_tide(el: String) -> Vector2:
	return _to_cinders(el, "tide")


func _to_cinders(el: String, name: String, off: Vector2 = Vector2(0, 700)) -> Vector2:
	return _to_world("ember", el, name, off)


## Starts a run in any later world and stands you near one of its sites. Returns where that is.
func _to_world(key: String, el: String, name: String, off: Vector2 = Vector2(0, 700)) -> Vector2:
	if arena != null:
		arena.queue_free()
	_new_run(el)
	arena.adv.worlds = ["bloom", key, "ember" if key != "ember" else "hollows"]
	arena.adv.stage = 2
	arena.adv.world = {}
	arena.load_area(key, "")
	var at: Vector2 = Arena.World.AREAS[key].sites.filter(func(s): return s.id.begins_with(name))[0].at
	arena.load_area(key, "", at + off)
	return at


func _put(a, p: Vector2) -> void:
	a.pos = p
	a.last_pos = p
	a.placed = false
	a.knock = Vector2.ZERO
	a.move = Vector2.ZERO
	a.burn_t = 0.0
	a.env_acc = 0.0
	a.stun_t = 0.0
	a.port_t = 0.0
	a.route_until = 0.0
	a.hp = a.max_hp


## The order of worlds, and what is new in the Hollows, the Windshelf and the Humming Yard.
func _later_test() -> void:
	var World = Arena.World
	var Works = Arena.Maps.Works
	var seen := {}
	var sound := true
	for i in 60:
		var order: Array = Run.draw_worlds(i)
		sound = sound and order.size() == 3 and order[0] == "bloom" and order[1] != order[2] and order == Run.draw_worlds(i)
		seen[order[1]] = true
		seen[order[2]] = true
	_check("a run is the Bloom and two distinct later worlds, set by its seed", sound and seen.size() == Run.WORLDS.size())
	var full := true
	for i in 30:
		World.prepare(i)
		for key in World.LATER:
			var def: Dictionary = World.LATER[key]
			for own in def.own + [def.gate, def.tide, def.caldera]:
				full = full and World.AREAS[key].sites.filter(func(s): return s.id.begins_with(own)).size() == 1
			full = full and World.AREAS[key].camps.any(func(c): return c[2].has(World.NATIVE[def.theme]))
	_check("each world always has its own sites and its own foe", full)

	# ---------------------------------------- the Hollows
	var mid := _to_world("hollows", "beetle", "heave")
	var me = arena.me
	var map = arena.map
	arena.actors = [me]
	arena.world_state().cleared.append_array(range(World.AREAS.hollows.camps.size()).map(func(n): return World.camp_id("hollows", n)))
	var lift: Dictionary = map.features.filter(func(f): return f.t == "shift" and f.d > 0 and f.box.has_point(mid + Vector2(0, 190)))[0]
	map.time = 400.0 - lift.phase
	_put(me, mid + Vector2(0, 190))
	await _wait(1.8)
	_check("a stone of the Breathing Hall lifts you (level %.1f)" % me.level, me.level > 0.9)
	me.pos = mid + Vector2(0, 110)
	await _wait(0.2)
	_check("and from it you step onto the middle and its chest", me.level > 0.9 and map.height(me.pos) > 0.9 and arena.world_state().petals == 0)
	me.pos = mid
	await _wait(0.2)
	_check("which gives a geode", arena.world_state().petals == 1)
	mid = _to_world("hollows", "beetle", "boulders", Vector2(0, 600))
	me = arena.me
	map = arena.map
	arena.actors = [me]
	var ball: Dictionary = map.features.filter(func(f): return f.t == "roller")[0]
	map.time = 400.0 + ball.period - fposmod(400.0, ball.period) - ball.phase + 1.0
	_put(me, Works.roller_at(map, ball, 0.35))
	await _wait(0.8)
	_check("a boulder knocks you aside and hurts (%d of %d)" % [me.hp, me.max_hp], me.hp < me.max_hp - 8.0)
	me.control = "ai"
	mid = _to_world("hollows", "beetle", "cavein", Vector2(0, 100))
	me = arena.me
	arena.actors = [me]
	var fell := 0
	for i in 30:
		await _wait(0.1)
		fell = maxi(fell, arena.zones.filter(func(z): return z.kind == "stone").size())
	_check("stones fall where you walk under the Falling Roof (%d at once)" % fell, fell >= 1)
	arena.zones.clear()
	var brute = arena._make_foe("brute")
	arena._place_sleeper(brute, mid + Vector2(120, 100), 400.0)
	arena.wake(brute)
	Works.land(arena, {"pos": brute.pos, "r": Works.STONE, "color": Color.WHITE})
	_check("and hurt your foes as well (%d of %d)" % [brute.hp, brute.max_hp], brute.hp < brute.max_hp - 15.0)
	arena.actors = [me]
	arena.zones.clear()
	var dug = await _with_foe("cricket", "hollows", "rootdoor", 250.0, func(a): return a.under)
	_check("the Mole Cricket digs", dug.under)
	var before: float = dug.hp
	arena.hit(dug, 20.0, Vector2.ZERO, arena.me)
	_check("where nothing can hurt it", dug.hp == before)
	var burst := false
	for i in 50:
		await _wait(0.1)
		burst = burst or arena.zones.any(func(z): return z.from == dug)
		if burst and not dug.under:
			break
	_check("and bursts up under a mark, in reach again", burst and not dug.under)

	# ---------------------------------------- the Windshelf
	mid = _to_world("windshelf", "beetle", "spans", Vector2(-640, 0))
	me = arena.me
	map = arena.map
	arena.actors = [me]
	arena.world_state().cleared.append_array(range(World.AREAS.windshelf.camps.size()).map(func(n): return World.camp_id("windshelf", n)))
	var span: Dictionary = map.features.filter(func(f): return f.t == "span" and f.dir == Vector2(1, 0))[0]
	map.time = 400.0 + span.period - fposmod(400.0, span.period) - span.phase + 0.2
	_put(me, mid + Vector2(-470, 0))
	await _wait(2.6)
	_check("a wind bridge carries you over the drop (%s)" % (me.pos - mid).round(), (me.pos - mid).x > -160.0 and me.hp > me.max_hp - 1.0)
	map.time += span.up - map._cycle(span) - 0.15
	_put(me, mid + Vector2(-340, 0))
	await _wait(0.8)
	_check("and drops you when it stops", me.hp < me.max_hp - 10.0)
	mid = _to_world("windshelf", "beetle", "ledges", Vector2(0, 300))
	me = arena.me
	map = arena.map
	arena.actors = [me]
	arena.world_state().cleared.append_array(range(World.AREAS.windshelf.camps.size()).map(func(n): return World.camp_id("windshelf", n)))
	_put(me, mid + Vector2(-300, 250))
	await _wait(1.3)
	_check("an updraft throws you onto the first ledge (level %.1f)" % me.level, me.level > 0.9 and me.hp == me.max_hp)
	_put(me, mid + Vector2(-215, -85))
	await _wait(1.2)
	_check("and the next one over the drop to the second", me.level > 0.9 and (me.pos - mid).x > 70.0)
	mid = _to_world("windshelf", "beetle", "court", Vector2(0, 560))
	me = arena.me
	map = arena.map
	arena.actors = [me]
	var storm: Dictionary = map.features.filter(func(f): return f.t == "whirl")[0]
	_put(me, Works.whirl_at(map, storm, 0.15))
	await _wait(0.4)
	_check("a whirlwind throws you clear", me.hp < me.max_hp and Works.whirl_at(map, storm).distance_to(me.pos) > 60.0)
	var wing = await _with_foe("lacewing", "windshelf", "landing", 170.0, func(a): return a.windup > 0.0)
	me = arena.me
	var stood: Vector2 = me.pos
	await _wait(1.6)
	_check("the Gale Lacewing's gust throws you far and hurts little (%.0f away, %d of %d)" % [stood.distance_to(me.pos), me.hp, me.max_hp], wing.flies() and stood.distance_to(me.pos) > 90.0 and me.hp > me.max_hp * 0.7 and me.hp < me.max_hp)

	# ---------------------------------------- the Humming Yard
	mid = _to_world("yard", "beetle", "pylons", Vector2(0, 60))
	me = arena.me
	map = arena.map
	arena.actors = [me]
	arena.world_state().cleared.append_array(range(World.AREAS.yard.camps.size()).map(func(n): return World.camp_id("yard", n)))
	await _wait(0.2)
	var want: Array = Works.order(arena)
	var post := func(i: int) -> Dictionary: return map.features.filter(func(f): return f.t == "pylon" and f.get("site", -1) == i)[0]
	var flashed: Array = []
	for i in 130:
		await _wait(0.05)
		for k in 4:
			if post.call(k).get("flash", false) and not k in flashed:
				flashed.append(k)
	var turned := 0
	for k in 4:
		if flashed.size() == 4 and range(4).all(func(i): return flashed[(i + k) % 4] == want[i]):
			turned += 1
	_check("the pylons flash one after the other, in the order they want", turned == 1)
	_put(me, post.call(want[0]).p + Vector2(0, 52))
	await _wait(0.2)
	_check("touch the first and it stays lit", post.call(want[0]).lit)
	_put(me, post.call(want[2]).p + Vector2(0, 52))
	await _wait(0.2)
	_check("touch a wrong one and it stings, and you start over", not post.call(want[0]).lit and me.hp < me.max_hp)
	for i in 4:
		_put(me, post.call(want[i]).p + Vector2(0, 52))
		await _wait(0.2)
	_check("all four in order win a spark", arena.world_state().petals == 1)
	var jumper = await _with_foe("clicker", "yard", "switch", 220.0, func(a): return a.mind.get("fly", 0.0) > 0.0)
	me = arena.me
	_check("the Click Beetle leaps", jumper.mind.get("fly", 0.0) > 0.0)
	var stunned := false
	for i in 30:
		await _wait(0.05)
		stunned = stunned or me.stun_t > 0.0
	_check("and stuns whoever it lands on", stunned and me.hp < me.max_hp)


## One foe awake near you, waited on until `until` holds (or eight seconds pass).
func _with_foe(kind: String, key: String, site: String, gap: float, until: Callable):
	var mid := _to_world(key, "beetle", site, Vector2(0, 60))
	arena.world_state().cleared.append_array(range(Arena.World.AREAS[key].camps.size()).map(func(n): return Arena.World.camp_id(key, n)))
	arena.actors = [arena.me]
	arena.map.features = arena.map.features.filter(func(f): return not f.t in ["shift", "gale", "stun", "node", "arc", "bumper"])
	_put(arena.me, mid + Vector2(0, 60))
	var foe = arena._make_foe(kind)
	arena._place_sleeper(foe, arena.map.safe_spot(mid + Vector2(gap, 60)), 500.0)
	arena.wake(foe)
	foe.attack_t = 0.0
	for i in 160:
		await _wait(0.05)
		if until.call(foe):
			break
	return foe


func _in_den(den: String):
	var home: String = Arena.World.AREAS[den].out[0]
	if arena != null:
		arena.queue_free()
	_new_run("earth")
	arena.adv.worlds = ["bloom", home, "ember" if home != "ember" else "yard"]
	arena.adv.stage = 2
	arena.adv.world = {}
	arena.load_area(home, "")
	arena.load_area(den, "", Vector2(0, 480))
	await _wait(0.1)
	arena.wake(arena.boss_ref)
	return arena.boss_ref


func _until(test: Callable, seconds: float, each: Callable = Callable()) -> bool:
	for i in int(seconds * 20.0):
		if test.call():
			return true
		if each.is_valid():
			each.call()
		await _wait(0.05)
	return test.call()


## What opens each boss, how their stages change the fight, and what they leave behind.
func _bosses_test() -> void:
	var keep := func(): arena.me.hp = arena.me.max_hp
	# The Magma Scorpion.
	var boss = await _in_den("scorpion")
	var me = arena.me
	var m: Dictionary = boss.mind
	_put(me, Vector2(0, 100))
	m.plan = ["sting"]
	m.t = 0.0
	var stung: bool = await _until(func(): return m.state == "sting", 5.0, keep)
	_put(me, boss.pos + Vector2(0, 520))
	_check("the Scorpion's tail sticks where it misses", stung and await _until(func(): return m.state == "stuck", 2.0, keep))
	var full: float = boss.hp
	arena.hit(boss, 10.0, Vector2.ZERO, me)
	_check("and she is hurt harder while it does", full - boss.hp > 14.0)
	_put(me, Vector2(-820, 480))
	_check("her den is dry at first", not arena.map.burning(Vector2(-820, 480)))
	arena.hit(boss, boss.hp - boss.max_hp * 0.6, Vector2.ZERO, me)
	await _until(func(): return int(m.stage) == 2, 5.0, keep)
	_check("at 65% it floods, and says so first", int(m.stage) == 2 and arena.banner.contains("flooding") and not arena.map.burning(Vector2(-660, 0)))
	_put(me, Vector2(0, 0))
	await _wait(3.4)
	_check("from the edges inwards", arena.map.burning(Vector2(-820, 480)) and arena.map.burning(Vector2(-660, 0)) and not arena.map.burning(Vector2(-400, 100)))
	_put(me, Vector2(-780, 300))
	await _wait(1.0)
	_check("and burns whoever stays (%d of %d)" % [me.hp, me.max_hp], me.hp < me.max_hp - 8.0)
	_put(me, Vector2(0, 200))
	_put(boss, Vector2(0, -100))
	boss.hp = boss.max_hp * 0.5
	boss.hp = boss.max_hp * 0.2
	m.state = "hunt"
	await _until(func(): return int(m.stage) == 3, 3.0, keep)
	_put(me, Vector2(0, 100))
	await _wait(3.3)
	_check("again at 30%", arena.map.burning(Vector2(-560, 0)) and not arena.map.burning(Vector2(-300, 0)))
	await _fell("scorpion", boss)
	_check("the lava drains when she falls", await _until(func(): return not arena.map.burning(Vector2(-820, 480)), 4.0))

	# The Antlion.
	boss = await _in_den("pit")
	me = arena.me
	m = boss.mind
	var pillar: Dictionary = arena.map.features.filter(func(f): return f.get("pillar", false))[0]
	_put(me, pillar.p + Vector2(0, 90))
	m.plan = ["dive"]
	m.t = 0.0
	await _until(func(): return boss.under, 4.0, keep)
	full = boss.hp
	arena.hit(boss, 30.0, Vector2.ZERO, me)
	_check("nothing reaches the Antlion under the sand", boss.under and boss.hp == full)
	var count: int = arena.map.features.size()
	_check("burst up beneath a pillar and it falls on her", await _until(func(): return m.state == "dazed", 8.0, func(): _put(me, pillar.p + Vector2(0, 90))) and arena.map.features.size() == count - 1)
	full = boss.hp
	arena.hit(boss, 10.0, Vector2.ZERO, me)
	_check("which dazes her, hurt harder", full - boss.hp > 14.0 and not boss.under)
	boss.hp = boss.max_hp * 0.5
	m.state = "hunt"
	await _until(func(): return int(m.stage) == 2, 2.0, keep)
	m.plan = ["funnel"]
	m.t = 0.0
	_put(me, boss.pos + Vector2(0, 260))
	await _until(func(): return m.state == "funnel", 3.0, keep)
	_put(me, (boss.pos + Vector2(0, 330)).limit_length(500.0))
	var gap: float = me.pos.distance_to(boss.pos)
	await _wait(0.9)
	_check("her funnel drags you in (%.0f to %.0f)" % [gap, me.pos.distance_to(boss.pos)], me.pos.distance_to(boss.pos) < gap - 60.0)
	boss.hp = boss.max_hp * 0.2
	m.state = "hunt"
	_check("and at 25% the roof falls", await _until(func(): return arena.zones.any(func(z): return z.kind == "stone"), 5.0, keep))
	await _fell("pit", boss)

	# The Emperor Dragonfly.
	boss = await _in_den("eyrie")
	me = arena.me
	m = boss.mind
	_put(me, Vector2(-100, -300))
	_put(boss, Vector2(-500, -300))
	m.dir = Vector2.RIGHT
	m.state = "aim"
	m.t = 0.1
	_check("the Emperor's dash hits whoever stands in its way", await _until(func(): return me.hp < me.max_hp - 10.0, 1.5))
	await _wait(0.8)
	_put(boss, Vector2(0, -350))
	m.dir = Vector2.DOWN
	m.state = "blow"
	m.t = 1.0
	_put(me, Vector2(150, 0))
	await _wait(0.8)
	_check("its wind carries you (%.0f)" % me.pos.y, me.pos.y > 100.0)
	_put(me, Vector2(0, 110))
	m.state = "blow"
	m.t = 1.0
	await _wait(0.8)
	_check("but not behind a stone (%.0f)" % me.pos.y, absf(me.pos.y - 110.0) < 25.0)
	m.state = "hunt"
	m.plan = ["rest"]
	m.t = 0.0
	await _until(func(): return m.state == "rest", 2.0, keep)
	full = boss.hp
	arena.hit(boss, 10.0, Vector2.ZERO, me)
	_check("worn out, it lands and is hurt harder", full - boss.hp > 14.0)
	await _fell("eyrie", boss)

	# The Thunder Cicada.
	boss = await _in_den("chamber")
	me = arena.me
	m = boss.mind
	var lit := func() -> Array: return arena.map.features.filter(func(f): return f.t == "pylon" and f.get("lit", false))
	full = boss.hp
	arena.hit(boss, 20.0, Vector2.ZERO, me)
	_check("two pylons feed the Cicada, and blows hardly hurt it (%.0f of 20)" % (full - boss.hp), lit.call().size() == 2 and full - boss.hp < 8.0)
	m.state = "hunt"
	m.plan = ["song"]
	m.t = 0.0
	_put(me, Vector2(0, 380))
	await _until(func(): return m.state == "song", 2.0, keep)
	await _until(func(): return arena.shots.size() > 10, 2.0, keep)
	var ways: Array = arena.shots.map(func(p): return p.vel.angle())
	ways.sort()
	var widest: float = TAU - (ways[-1] - ways[0])
	for i in range(1, ways.size()):
		widest = maxf(widest, ways[i] - ways[i - 1])
	_check("its song is a ring with one gap", ways.size() > 15 and widest > 0.8)
	arena.shots.clear()
	for f in lit.call():
		_put(me, f.p + Vector2(0, 45))
		await _wait(0.15)
	_check("ground every lit pylon and it falls silent", m.state == "silent" and lit.call().is_empty())
	full = boss.hp
	arena.hit(boss, 10.0, Vector2.ZERO, me)
	_check("hurt harder", full - boss.hp > 14.0)
	_put(me, Vector2(0, 450))
	boss.hp = boss.max_hp * 0.2
	_check("then the pylons wake, all four and joined by lightning at 30%", await _until(func(): return lit.call().size() == 4 and arena.map.features.any(func(f): return f.t == "arc"), 12.0, keep))
	await _fell("chamber", boss)


func _fell(den: String, boss) -> void:
	_put(arena.me, Vector2(0, 450))
	boss.under = false
	if boss.kind == "cicada":
		arena.dot(boss, boss.hp * 5.0, Color.WHITE)
	arena.dot(boss, 100000.0, Color.WHITE)
	_check("beating the boss of %s leaves a cocoon" % Arena.World.AREAS[den].name, not boss.alive and arena.world_state().boss and arena.shots.filter(func(p): return p.from == boss).is_empty() and arena._cocoon_at() != Vector2.INF)


func _wildlife_shots() -> void:
	shots = true
	Game.persist = false
	var sheet := Node2D.new()
	add_child(sheet)
	await _wait(1.0)  # the atlas is painted a few frames in
	var wildlife = Arena.Wildlife
	var names := ["The Bloom","Cinderlands","The Hollows","Windshelf","Humming Yard","Silken Depths",
		"Saltwater Reach","Midnight Fen","Thunder Plains","Amber Colony","Thorn Canopy"]
	for page in 2:
		var paint := func():
			var font := ThemeDB.fallback_font
			sheet.draw_rect(Rect2(0,0,1280,720),Color("111222"))
			sheet.draw_string(font,Vector2(32,39),"KICKIN' CHITIN    /    ADVENTURE FIELD GUIDE",0,-1,22,Color("fff3ce"))
			sheet.draw_string(font,Vector2(1180,39),"%02d / 02" % (page+1),0,-1,18,Color("9fabc5"))
			for i in 4:
				sheet.draw_string(font,Vector2(238+256*i,77),["HUNTER","RANGED","SUPPORT","HEAVY"][i],1,256,16,Color("abbad6"))
			var rows := 6 if page==0 else 5
			for row in rows:
				var n := row+page*6
				var theme: String = wildlife.ROSTERS.keys()[n]
				var col: Color = wildlife.COLORS[theme]
				var h := 612.0/rows
				var y := 92+row*h
				sheet.draw_rect(Rect2(22,y,1236,h-5),Color("1d1d31").lerp(col,0.055))
				sheet.draw_rect(Rect2(22,y,5,h-5),col)
				sheet.draw_string(font,Vector2(44,y+h/2+5),names[n],0,-1,22,col)
				for i in 4:
					var kind: String = wildlife.ROSTERS[theme][i] if i<wildlife.ROSTERS[theme].size() else "fiddler"
					var a := Arena.Actor.new()
					a.kind = kind
					a.look = Vector2.UP
					a.facing = Vector2.UP
					a.radius = [23,24,24,27][i]
					a.pos = Vector2(366+256*i,y+h*0.39)
					if kind == "fiddler":
						preload("res://islander.gd").draw(sheet,a,0.54)
					else:
						Arena.Art.actor(sheet,a,false,false)
					sheet.draw_string(font,Vector2(a.pos.x-128,y+h-14),Data.FOES[kind].name,1,256,17,Color("f4f4fa"))
		sheet.draw.connect(paint)
		sheet.queue_redraw()
		await _shot("wildlife%d" % (page+1))
		sheet.draw.disconnect(paint)
	get_tree().quit()


func _wildlife_test() -> void:
	Game.persist = false
	var wildlife = Arena.Wildlife
	var full := true
	var guards := true
	for seed_value in 20:
		Arena.World.prepare(seed_value)
		for key in ["bloom"] + Run.WORLDS:
			var def: Dictionary = Arena.World.AREAS[key]
			var seen := {}
			for camp in def.camps:
				for kind in camp[2]:
					seen[kind] = true
			for kind in wildlife.ROSTERS[def.theme]:
				if not seen.has(kind):
					print("FAIL missing ",key," ",kind," ",seed_value)
					full = false
			for chest in def.chests:
				if chest.guarded:
					guards = guards and not Arena.World.guards(key,chest).is_empty()
	_check("all 11 local rosters over 20 seeds",full)
	_check("guarded sites keep their camps",guards)
	_new_run("beetle")
	arena.set_process(false)
	var me = arena.me
	me.reborn_t = 0
	me.control = "test"
	for kind in wildlife.species:
		var info: Dictionary = wildlife.species[kind]
		arena.actors = [me]
		arena.shots.clear()
		arena.zones.clear()
		_put(me,Vector2(48,0))
		me.hp = me.max_hp
		var a = arena._make_foe(kind)
		arena._place_sleeper(a,Vector2.ZERO,300)
		a.awake = true
		a.attack_t = 0
		var buddy = arena._make_foe("imp")
		arena._place_sleeper(buddy,Vector2(-50,0),300)
		buddy.hp *= 0.5
		buddy.awake = true
		for frame in 30:
			Arena.Brain.think(a,arena,1.0/30)
		var ok := false
		match info.role:
			wildlife.HUNTER: ok = me.hp < me.max_hp or a.rush_t > 0
			wildlife.SHOOTER: ok = not arena.shots.is_empty()
			wildlife.HELPER: ok = not arena.shots.is_empty() and a.mind.has("patient")
			wildlife.HEAVY: ok = not arena.zones.is_empty()
		if info.role in [wildlife.SHOOTER,wildlife.HELPER]:
			for step in 8:
				arena._update_shots(1.0/60)
			ok = ok and me.hp < me.max_hp
		if info.role == wildlife.HEAVY:
			arena._update_zones(2.0)
			ok = ok and me.hp < me.max_hp
		_check(kind,ok and Data.XP[kind]>0)
		arena.queue_redraw()
		await get_tree().process_frame

	# Move into range of real camps and let the ordinary wake and AI loops run.
	arena.set_process(true)
	for key in ["bloom"] + Run.WORLDS:
		arena.adv.stage = 1 if key == "bloom" else 2
		arena.adv.worlds = ["bloom",key,"ember" if key!="ember" else "yard"]
		arena.adv.world = {}
		var def: Dictionary = Arena.World.AREAS[key]
		var present := true
		for kind in wildlife.ROSTERS[def.theme]:
			var camp: Array = def.camps.filter(func(item): return item[2].has(kind))[0]
			me.reborn_t = 60
			arena.load_area(key,"",Vector2(camp[0],camp[1])+Vector2(82,0))
			me.control = "test"
			present = present and arena.actors.any(func(o): return o.kind==kind and o.alive and o.team==1)
			await _wait(1.85)
		_check(key+" live camps",present)
	get_tree().quit()


## --frontiertest exercises both world slots and their boss gates.
func _frontier_test() -> void:
	Game.persist=false
	var Foe=preload("res://frontier.gd")
	for key in Arena.Maps.Trails.THEMES:
		_to_world(key,"beetle",key+"0")
		var trail=arena.map.trails
		var me=arena.me
		_check(key+" four sites",trail.sites.size()==4)
		me.reborn_t=0
		for site in trail.sites:
			trail.clock+=2.0
			var h=trail.hazards(site.pattern).filter(func(x):return x.active)[0]
			_put(me,site.at+h.p)
			trail.tick(arena,0.001)
			_check(key+" hazard "+str(site.pattern),trail.cooldown.get(me.get_instance_id(),0)>trail.clock)
			if key=="thorn":
				_check("venom bloom",me.venom>0)
				_put(me,site.at+Vector2(0,280))
				trail.tick(arena,0.01)
				_check("antidote",me.venom==0)
		me.reborn_t=90
		_put(me,trail.sites[0].at)
		await _wait(3.5)
		for stage in [2,3]:
			arena.adv.worlds=["bloom",key,"ember"] if stage==2 else ["bloom","ember",key]
			arena.adv.stage=stage
			arena.adv.world={}
			arena.load_area(key,"")
			var gate:Dictionary=Arena.World.AREAS[key].links.filter(func(l): return l.to==key+"den")[0]
			_put(arena.me,gate.box.get_center())
			arena.world_state().petals=2
			arena._keep_in_area(arena.me)
			_check(key+" locked",arena.link_to.is_empty())
			arena.world_state().petals=3
			arena._keep_in_area(arena.me)
			_check(key+" open",arena.link_to==gate)
			arena.link_to={}
			arena.load_area(gate.to,"",gate.at)
			var boss=arena.boss_ref
			me=arena.me
			me.reborn_t=90
			_put(me,Vector2(0,140))
			arena.wake(boss)
			await _wait(4.0)
			_check(key+" live boss attack",boss.mind.round>0)
			for phase in [1,2,3]:
				boss.hp=boss.max_hp*[1.0,0.55,0.2][phase-1]
				for frame in 320:
					Foe.think(boss,arena,0.033,me)
					boss.rush_t=maxf(0,boss.rush_t-0.033)
				_check(key+" phase "+str(phase),boss.mind.stage==phase and boss.mind.round>0)
			arena.dot(boss,99999,Color.WHITE)
			_check(key+" clear "+str(stage),arena.world_state().boss and (arena._cocoon_at()==Vector2.INF)==(stage==3))
	get_tree().quit()


func _fen_test(capture:bool) -> void:
	Game.persist=false
	shots=capture
	var Moon=Arena.Maps.Fen.Moon
	var slots:={}
	for i in 80:
		slots[Run.draw_worlds(i).find("fen")]=true
	_check("fen can be skipped or drawn in either slot",slots.has(1) and slots.has(2) and slots.has(-1))
	for key in ["lanterns","cathedral","mirrorpool","festival"]:
		var mid:=_to_world("fen","beetle",key,Vector2(-84,30))
		var f=arena.map.fen
		var me=arena.me
		me.reborn_t=99
		f.tick(arena,0.01)
		if capture:
			await _wait(0.75)
			arena.set_process(false)
			arena.cam.position=mid
			arena.cam.reset_smoothing()
			arena.banner_t=0
			if key=="cathedral":
				for i in [0,3]:
					f.hit(arena,me,f.state.caps[i].p,22,Vector2.ZERO,PI)
					f.state.caps[i].age=1.1
			if key=="mirrorpool":
				f.state.ghosts=[{"p":mid+Vector2(85,-90),"dir":Vector2.LEFT,"r":25},{"p":mid+Vector2(58,127),"dir":Vector2.UP,"r":20}]
			arena.queue_redraw()
			await _shot("fen_"+key)
			continue
		match key:
			"lanterns":
				f.attack(arena,me,Vector2.RIGHT,0)
				_check("guides scatter",f.state.scatter>0)
				me.pos=f.state.stars[0].p
				f.tick(arena,3)
				_check("lights return and yield XP",f.state.stars[0].used)
				var foe=arena._make_foe("lure")
				arena._place_sleeper(foe,me.pos+Vector2(117,0),260)
				Arena.Maps.Fen.hunt(foe,arena,0.03,me)
				_check("lure telegraphs",foe.mind.mode=="open")
			"cathedral":
				me.pos=f.state.caps[0].p
				me.hp-=20
				var old:float=me.hp
				arena.map.strike_area(me.pos,42,Vector2.ZERO,PI,arena,me)
				f.tick(arena,0.75)
				_check("mint heals",me.hp>old)
				me.pos=f.state.caps[1].p
				me.reborn_t=0
				old=me.hp
				f.hit(arena,me,me.pos,22,Vector2.ZERO,PI)
				f.tick(arena,0.8)
				_check("pink burns",me.hp<old)
			"mirrorpool":
				f.attack(arena,me,Vector2.RIGHT,0)
				var old:Vector2=me.pos
				me.pos+=Vector2(100,0)
				arena.map.time+=1.7
				f.tick(arena,0.05)
				_check("delayed reflection",f.state.ghosts.any(func(g):return g.p==old))
				_check("echo fires",arena.shots.any(func(p):return p.get("wild",false)))
			"festival":
				f.attack(arena,me,Vector2.RIGHT,0)
				_check("disturbance attracts predators",f.state.rest>0)
				f.state.rest=0
				for i in f.order:
					me.pos=f.pad(mid,i)
					f.festival(arena,me)
				_check("light pattern",f.state.done)
				var w=arena.world_state()
				for chest in Arena.World.chests("fen"):
					if chest.major and w.petals<3:
						w.cleared.append_array(Arena.World.guards("fen",chest))
						arena._open(chest)
				_check("three moon drops",w.petals==3 and Arena.World.AREAS.fen.links.any(func(link):return link.to=="moonlake" and link.petals==3))
	var boss=await _in_den("moonlake")
	arena.set_process(false)
	arena.fade=0
	arena.cam.position=Vector2.ZERO
	arena.cam.reset_smoothing()
	var me=arena.me
	me.reborn_t=99
	_put(me,Vector2(52,222))
	_put(boss,Vector2(0,-90))
	boss.look=Vector2.DOWN
	var m:Dictionary=boss.mind
	for stage in ["still","beam","eclipse","shards","flash"]:
		match stage:
			"beam":
				Moon.think(boss,arena,0.05,me)
				Moon.think(boss,arena,1.3,me)
				Moon.think(boss,arena,1.1,me)
				for i in 7:
					Moon.think(boss,arena,0.25,me)
				_check("sweeping light leaves fire",m.fires.size()>3)
			"eclipse":
				boss.hp=boss.max_hp*0.6
				Moon.think(boss,arena,0.01,me)
				_check("eclipse",m.state=="eclipse")
				Moon.think(boss,arena,1.7,me)
				_check("swarm reveals moth",m.lit)
			"shards":
				boss.hp=boss.max_hp*0.25
				Moon.think(boss,arena,0.02,me)
				_check("six moons",m.moons.size()==6)
				_check("moons clear of cover",m.moons.all(func(orb):return arena.map.solid_at(orb.p,42)==null))
			"flash":
				var armor:float=Moon.struck(boss,arena)
				arena.map.strike_area(m.moons[0].p,22,Vector2.ZERO,PI,arena,me)
				_check("shattering weakens armor",m.moons.size()==5 and Moon.struck(boss,arena)>armor)
				Moon.think(boss,arena,8.1,me)
				Moon.think(boss,arena,1.25,me)
				_put(me,Vector2(374,245))
		if capture:
			arena.banner_t=0
			arena.fx.clear()
			arena.queue_redraw()
			await _shot("fen_"+stage)
	if not capture:
		_check("cover blocks flash",Moon.sheltered(arena.map,me.pos,boss.pos) and not Moon.sheltered(arena.map,Vector2(0,310),boss.pos))
		me.reborn_t=0
		var health:float=me.hp
		Moon.think(boss,arena,3,me)
		_check("flash survived",m.state=="rest" and me.hp==health)
		arena.dot(boss,99999,Color.WHITE)
		_check("second world cocoon",arena.world_state().boss and arena._cocoon_at()!=Vector2.INF)
		arena.adv.worlds=["bloom","reach","fen"]
		arena.adv.stage=3
		arena.adv.world={}
		arena.load_area("fen","")
		arena.load_area("moonlake","",Vector2(0,480))
		boss=arena.boss_ref
		boss.hp=boss.max_hp*0.23
		Moon.think(boss,arena,0.03,me)
		_check("eight final moons",boss.mind.moons.size()==8)
		_check("final moons clear of cover",boss.mind.moons.all(func(orb):return arena.map.solid_at(orb.p,42)==null))
		arena.dot(boss,99999,Color.WHITE)
		_check("final boss victory",arena.world_state().boss and arena._cocoon_at()==Vector2.INF)
	get_tree().quit()


func _reach_test(capture:bool) -> void:
	Game.persist=false
	shots=capture
	var island=Arena.Maps.Reach.Island
	var seen:={}
	for i in 80:
		seen[Run.draw_worlds(i).find("reach")]=true
	_check("reach shuffled",seen.has(1) and seen.has(2) and seen.has(-1))
	for key in ["vanishing","mangrove","shellbed","pearlbeds"]:
		var mid:=_to_world("reach","beetle",key,Vector2(-214,17) if key=="vanishing" else Vector2(-64,30))
		var sea=arena.map.coast
		var me=arena.me
		sea.tick(arena,0.01)
		me.reborn_t=90
		if capture:
			await _wait(0.65)
			arena.set_process(false)
			arena.cam.position=mid
			arena.cam.reset_smoothing()
			sea.visited[key]=true
			arena.banner_t=0
			for phase in ([0.03,0.48] if key=="vanishing" else [0.32]):
				sea.state.phase=phase
				sea.tick(arena,0.01)
				arena.queue_redraw()
				await _shot("reach_"+key+("_high" if phase>0.4 else ""))
			continue
		match key:
			"vanishing":
				sea.state.phase=0.5
				sea.tick(arena,0.01)
				_check("flooded bar",sea.unsafe(mid))
				sea.state.phase=0
				me.pos=mid
				var old:int=arena.adv.jelly
				sea.tick(arena,0.01)
				sea.tick(arena,0.01)
				_check("one low tide treasure",not sea.unsafe(mid) and arena.adv.jelly==old+1)
				var foe=arena._make_foe("fiddler")
				arena._place_sleeper(foe,mid+Vector2(100,0),250)
				_check("claw blocks front",sea.blocks(foe,me))
				foe.facing=Vector2.RIGHT
				_check("flanking",not sea.blocks(foe,me))
				foe.facing=Vector2.LEFT
				for j in 60:
					Arena.Maps.Reach.crab(foe,arena,0.03,me)
				_check("grab and throw",me.knock.length()>50 and foe.mind.mode=="exposed")
			"mangrove":
				var v:Vector2=sea.current(mid)
				sea.state.phase=0.78
				sea.tick(arena,0.01)
				_check("roots reverse",v.dot(sea.current(mid))<0)
			"shellbed":
				me.pos=sea.state.shells[0].p
				_check("shelter",sea.blocks(me,{"pos":mid}))
				me.pos=sea.state.shells[1].p
				sea.tick(arena,0.01)
				_check("shell wakes",arena.actors.any(func(a):return a.kind=="hermit"))
			"pearlbeds":
				var p=arena._shoot(me,"dung_pellet",Data.ABILITIES.dung_pellet,Vector2.RIGHT)
				p.pos=sea.state.clams[0].p
				arena._update_shots(0.01)
				_check("clam catches",sea.held.has(0))
				sea.tick(arena,1.0)
				_check("clam returns",p.get("wild",false) and p.vel.x<0 and not sea.catch_shot(p))
				me.hp-=30
				var before:float=me.hp
				me.pos=sea.state.clams[1].p
				sea.tick(arena,0.01)
				_check("pearl restores",me.hp>before)
				var w=arena.world_state()
				for chest in Arena.World.chests("reach"):
					if chest.major and w.petals<3:
						w.cleared.append_array(Arena.World.guards("reach",chest))
						arena._open(chest)
				_check("three pearls",w.petals==3 and Arena.World.AREAS.reach.links.any(func(link):return link.to=="cay" and link.petals==3))
	var boss=await _in_den("cay")
	arena.set_process(false)
	arena.fade=0
	arena.cam.position=Vector2.ZERO
	arena.cam.reset_smoothing()
	var sea=arena.map.coast
	var me=arena.me
	var m:Dictionary=boss.mind
	me.reborn_t=99
	_put(boss,Vector2(0,-35))
	_put(me,Vector2(30,256))
	boss.facing=Vector2.DOWN
	_check("island waits",m.state=="sleep")
	for phase in ["sleep","walk","surge","rush"]:
		if phase=="walk":
			me.pos=Vector2(0,190)
			island.think(boss,arena,0.01,me)
			_check("treasure wakes island",m.state=="rise")
			island.think(boss,arena,1.7,me)
		if phase in ["surge","rush"]:
			sea.state.phase=0.49 if phase=="surge" else 0.03
			sea.tick(arena,0.01)
			island.think(boss,arena,1.55,me)
			_check("tide chooses "+phase,m.state==("surge" if phase=="surge" else "windup"))
			island.think(boss,arena,1.4,me)
			if phase=="surge":
				island.think(boss,arena,0.4,me)
		if capture:
			arena.banner_t=0
			arena.fx.clear()
			if phase=="surge":
				for shot in arena.shots:
					shot.pos+=shot.vel*0.53
			arena.queue_redraw()
			await _shot("reach_"+phase)
		if phase=="surge":
			island.think(boss,arena,1.6,me)
			island.think(boss,arena,3.1,me)
	if not capture:
		arena.dot(boss,99999,Color.WHITE)
		_check("cay cocoon",arena.world_state().boss and arena._cocoon_at()!=Vector2.INF)
		arena.adv.worlds=["bloom","depths","reach"]
		arena.adv.stage=3
		arena.adv.world={}
		arena.load_area("reach","")
		arena.map.coast.tick(arena,1.0)
		_check("faster final tide",arena.map.coast.state.phase>1.0/25)
		arena.load_area("cay","",Vector2(0,480))
		boss=arena.boss_ref
		me.pos=boss.pos+Vector2(0,210)
		island.think(boss,arena,0.01,me)
		island.think(boss,arena,1.7,me)
		arena.dot(boss,99999,Color.WHITE)
		_check("last cay wins",arena.world_state().boss and arena._cocoon_at()==Vector2.INF)
	get_tree().quit()


func _depths_test(capture:bool) -> void:
	Game.persist = false
	shots = capture
	var court = Arena.Maps.Depths.Court
	var slots := {}
	for seed_value in 60:
		slots[Run.draw_worlds(seed_value).find("depths")] = true
	_check("depths in either later slot",slots.has(1) and slots.has(2) and slots.has(-1))
	for key in ["whisper","bundles","crossing","brood"]:
		var mid := _to_world("depths","beetle",key,Vector2(-255,50) if key=="crossing" else Vector2(0,85))
		arena.me.reborn_t = 90
		var w = arena.map.weave
		w.restore(arena)
		if capture:
			await _wait(0.7)
			arena.banner_t=0
			if key=="whisper":
				w.cooldown=0
				w.sound(mid+Vector2(-140,-90),true)
			if key=="brood":
				w.sound(mid,true)
				w.state.pods[-4].warm=0.79
			if key=="crossing":
				w.state.bridges[0].repair=2.2
				arena.cam.position=mid
				arena.cam.reset_smoothing()
			await _wait(0.18)
			await _shot("depths_"+key)
		else:
			match key:
				"whisper":
					w.sound(mid,true)
					_check("whisper warns before strike",w.state.jaw>0)
					var spider=arena._make_foe("trapdoor")
					arena._place_sleeper(spider,arena.me.pos+Vector2(120,0),330)
					arena.wake(spider)
					Arena.Maps.Depths.ambush(spider,arena,0.1,arena.me)
					_check("trapdoor tells",spider.mind.mode=="warn")
				"bundles":
					var pod=w.state.pods[0]
					arena.map.strike_area(pod.p,40,Vector2.ZERO,PI,arena,arena.me)
					_check("cocoon rescue",w.state.pals.size()==1 and arena.world_state().used.has(pod.id))
					arena.load_area("depths","",mid)
					arena.map.weave.restore(arena)
					_check("opened bundles stay open",arena.map.weave.state.pods.size()==11)
				"crossing":
					w.hit(arena,arena.me,mid+Vector2(203,-51),10,Vector2.ZERO,PI)
					_check("severed crossing",w.unsafe(mid))
					arena.me.pos=mid
					w.tick(arena,0.02)
					_check("land on safe bank",not w.unsafe(arena.me.pos))
					w.tick(arena,5.1)
					_check("bridge rebuilt",not w.unsafe(mid))
				"brood":
					w.sound(mid,true)
					w.tick(arena,0.5)
					_check("single clutch incubates",w.state.pods.filter(func(p):return p.warm>0).size()==1)
					arena.adv.stage=3
					arena.adv.worlds=["bloom","ember","depths"]
					arena.load_area("depths","",mid)
					w=arena.map.weave
					w.sound(mid,true)
					w.tick(arena,0.5)
					_check("multiple clutches in final world",w.state.pods.filter(func(p):return p.warm>0).size()==4)
					var ws=arena.world_state()
					for chest in Arena.World.chests("depths"):
						if chest.major and ws.petals<3:
							ws.cleared.append_array(Arena.World.guards("depths",chest))
							arena._open(chest)
					_check("three silk spools open court",ws.petals==3 and Arena.World.AREAS.depths.links.any(func(link):return link.to=="court_den" and link.petals==ws.petals))
	var boss=await _in_den("court_den")
	arena.me.reborn_t=90
	arena.set_process(false)
	arena.fade=0
	arena.cam.position=Vector2.ZERO
	arena.cam.reset_smoothing()
	_put(arena.me,Vector2(30,186))
	_put(boss,Vector2(0,-65))
	boss.look=Vector2.DOWN
	var m:Dictionary=boss.mind
	for i in 4:
		m.lines.append({"a":court.NODES[i],"b":court.NODES[(i+1)%4]})
	if capture:
		for phase in ["weaver","puppets","pull"]:
			if phase=="puppets":
				boss.hp=boss.max_hp*0.62
				court.think(boss,arena,0.02,arena.me)
				m.air=65
			if phase=="pull":
				boss.hp=boss.max_hp*0.28
				court.think(boss,arena,0.02,arena.me)
			arena.banner_t=0
			arena.fx.clear()
			arena.queue_redraw()
			await _shot("depths_"+phase)
	else:
		_put(arena.me,m.lines[0].a+Vector2(0,110))
		arena._shoot(arena.me,"pebble_flick",Data.ABILITIES.pebble_flick,Vector2.UP)
		for step in 10:
			arena._update_shots(1.0/30)
		_check("starter pebble cuts a strand",m.lines.size()==3)
		boss.hp=boss.max_hp*0.63
		court.think(boss,arena,0.02,arena.me)
		_check("puppets",m.dolls.size()==2)
		for doll in m.dolls.duplicate():
			court.cut(arena,doll.p,15,Vector2.ZERO,PI)
		_check("rescue and crash",m.state=="rest" and m.ally>0)
		boss.hp=boss.max_hp*0.27
		court.think(boss,arena,0.02,arena.me)
		_check("surviving threads tighten",m.lines.size()==5 and m.state=="pull")
		for line in m.lines.duplicate():
			court.cut(arena,line.a,5,Vector2.ZERO,PI)
		_check("last anchor exposes boss",m.lines.is_empty() and court.struck(boss,arena)>1)
		arena.dot(boss,99999,Color.WHITE)
		_check("cocoon after court",arena.world_state().boss and arena._cocoon_at()!=Vector2.INF)
		arena.adv.worlds=["bloom","ember","depths"]
		arena.adv.stage=3
		arena.adv.world={}
		arena.load_area("depths","")
		arena.load_area("court_den","",Vector2(0,480))
		boss=arena.boss_ref
		boss.hp=boss.max_hp*0.55
		court.think(boss,arena,0.01,arena.me)
		_check("final world adds a puppet",boss.mind.dolls.size()==3)
		arena.dot(boss,99999,Color.WHITE)
		_check("final boss leaves no cocoon",arena.world_state().boss and arena._cocoon_at()==Vector2.INF)
	get_tree().quit()


## Every map and area in all three views, one picture each, to look them over. `--camtour`, or
## `--camtour maps` / `areas` / `dens` / `modes` for part of it.
## Abilities over hills: `--terraintest`, or `--terrainshots` for pictures of the Practice Range's test ground.
func _terrain_test(render: bool) -> void:
	shots = true
	Game.persist = false
	await _wait(0.5)
	var Terrain = Arena.Terrain
	var failed := []
	var check := func(ok: bool, what: String):
		print("TERRAIN ", what, ": ", "ok" if ok else "FAIL")
		if not ok:
			failed.append(what)
	start_practice()
	await _wait(0.4)
	arena.practice_hills(true)
	arena.set_process(false)
	var me = arena.me
	var dummy := func(at: Vector2):
		return arena.actors.filter(func(a): return a.kind == "dummy" and a.home.distance_to(at) < 1.0)[0]
	var run := func(seconds: float):
		for i in int(seconds * 60):
			arena._update_shots(1.0 / 60.0)
			arena._update_zones(1.0 / 60.0)
	var fire := func(slot: int, id: String, from: Vector2, at: Vector2):
		arena.practice_reset()
		arena.practice_equip(slot, id)
		me.pos = from
		me.level = 0.0
		me.facing = from.direction_to(at)
		arena._cast(me, slot, at)

	var behind = dummy.call(Terrain.DUMMIES[0])
	fire.call(0, "stinger_dart", Terrain.START, behind.pos)
	run.call(1.5)
	check.call(behind.hp == behind.max_hp, "a straight shot stops at the ridge")
	fire.call(0, "dung_pellet", Terrain.START, behind.pos)
	run.call(2.0)
	check.call(behind.hp < behind.max_hp, "a lobbed shot clears it")
	var open = dummy.call(Terrain.DUMMIES[3])
	fire.call(0, "stinger_dart", Vector2(-40, 300), open.pos)
	run.call(1.5)
	check.call(open.hp < open.max_hp, "a straight shot still hits across level ground")
	var high = dummy.call(Terrain.DUMMIES[1])
	fire.call(0, "stinger_dart", Vector2(440, 380), high.pos)
	run.call(1.5)
	check.call(high.hp < high.max_hp, "and tilts up to a foe it can see on a hill")

	# The ball: the same throw down the hill and up it.
	var travelled := func(from: Vector2, toward: Vector2) -> Array:
		fire.call(1, "dung_roller", from, toward)
		arena.actors = arena.actors.filter(func(a): return a.team == 0)
		var ball: Dictionary = arena.shots[0]
		var start: Vector2 = ball.pos
		for i in 60:
			arena._update_shots(1.0 / 60.0)
		var out := [ball.pos.distance_to(start), ball.pace]
		arena.shots.clear()
		return out
	var down: Array = travelled.call(Terrain.HILL + Vector2(-20, 0), Terrain.HILL + Vector2(-400, 0))
	var up: Array = travelled.call(Terrain.HILL + Vector2(-260, 0), Terrain.HILL)
	check.call(down[0] > up[0] + 100.0, "a ball rolls further down a hill (%.0f) than up it (%.0f)" % [down[0], up[0]])
	check.call(up[1] < 100.0, "and loses its pace on the climb (%.0f)" % up[1])
	arena._spawn_dummies(Terrain.DUMMIES)

	fire.call(4, "toxic_cloud", Terrain.HOLLOW + Vector2(200, 0), Terrain.HOLLOW)
	var cloud: Dictionary = arena.zones[0]
	var placed: float = cloud.pos.distance_to(Terrain.HOLLOW)
	run.call(1.5)
	check.call(cloud.pos.distance_to(Terrain.HOLLOW) < placed - 30.0, "a cloud creeps into the hollow (%.0f to %.0f)" % [placed, cloud.pos.distance_to(Terrain.HOLLOW)])

	fire.call(3, "pounce", Terrain.START, Terrain.START + Vector2.UP * 100.0)
	var highest := 0.0
	for i in 30:
		arena._update_actor(me, 1.0 / 60.0)
		highest = maxf(highest, me.lift)
	check.call(highest > 50.0, "a pounce leaps in an arc (%.0f up)" % highest)

	arena.practice_hills(false)
	fire.call(0, "stinger_dart", Vector2(-150, 0), Vector2(130, 0))
	check.call(not arena.map.hills and not arena.shots[0].has("travel") and arena.radius == 345.0, "on any other ground nothing has changed")

	if render:
		arena.practice_hills(true)
		for mode in 3:
			arena.bloom_camera = mode
			for one in [["ridge", "dung_pellet", Terrain.START, Terrain.DUMMIES[0], 0.45], ["hill", "dung_roller", Terrain.HILL + Vector2(-300, 120), Terrain.HILL, 0.6]]:
				arena.set_process(false)
				fire.call(0 if one[1] == "dung_pellet" else 1, one[1], one[2], one[3])
				arena.cam.position = one[2]
				arena.set_process(true)
				await _wait(one[4])
				arena.set_process(false)
				await _wait(0.2)
				await _shot("terrain_%s_%d" % [one[0], mode])
	print("TERRAIN done, %d failed" % failed.size())
	get_tree().quit(0 if failed.is_empty() else 1)


## The Great Wilds' clock and weather: `--weathertest`, or `--weathershots` for pictures of it.
func _weather_test(render: bool) -> void:
	shots = true
	Game.persist = false
	await _wait(0.5)
	var Sky = preload("res://weather.gd")
	var failed := []
	var check := func(ok: bool, what: String):
		print("WEATHER ", what, ": ", "ok" if ok else "FAIL")
		if not ok:
			failed.append(what)
	check.call(Sky.phase(10) == "dawn" and Sky.phase(200) == "day" and Sky.phase(460) == "dusk" and Sky.phase(600) == "night", "the four parts of a day")
	check.call(Sky.darkness(200) == 0.0 and Sky.darkness(600) == 1.0 and Sky.day_number(Sky.DAY + 1.0) == 2, "light and days")
	var seen := {}
	var misty := {}
	for region in Sky.ODDS:
		for slot in 200:
			var w: String = Sky.weather_of(slot, region, 5)
			seen[w] = true
			if w == "mist":
				misty[region] = int(misty.get(region, 0)) + 1
	check.call(seen.size() == 4 and Sky.weather_of(0, "marsh", 5) == "clear", "all four kinds, a clear start")
	check.call(Sky.weather_of(7, "woodland", 5) == Sky.weather_of(7, "woodland", 5) and misty.marsh > misty.first_meadow * 3, "steady, and the fen is the misty one")

	Game.data.great_wilds = Run.fresh("beetle", 7, true)
	start_adventure("great_wilds")
	await _wait(0.3)
	arena.set_process(false)
	var sky = arena.sky
	check.call(sky != null and sky.clock(arena) < Sky.NEW_DAY + 2.0, "an expedition starts mid-morning")
	var land: Dictionary = Arena.World.AREAS.first_meadow
	var open: Vector2 = land.start
	for site in land.sites:
		if not site.has("to"):
			open = site.at + Vector2(0, site.reach.y + 260.0)
			if arena.map.on_floor(open) and arena.map.solid_at(open, 120.0) == null:
				break
	var still := func():
		arena.actors = arena.actors.filter(func(a): return a.team == 0)
		arena.zones.clear()
		arena.shots.clear()
		arena.me.alive = true
		arena.me.hp = arena.me.max_hp
		arena.me.pos = open
		arena.me.knock = Vector2.ZERO
		arena.me.slow_t = 0.0
	var run := func(seconds: float):
		for i in int(seconds * 10.0):
			arena.sky.step(arena, 0.1)
			arena._update_zones(0.1)
	var at := func(when: float, weather: String):
		still.call()
		var up: RefCounted = arena.sky  # a reload brings a new one
		up.forced = weather
		arena.adv["clock"] = when
		up.drop_t = 0.5
		up.night_t = 0.5
		up.rare_t = 0.5
		up.puddle_t = 0.0
		up.rng.seed = 3
		up.step(arena, 0.1)

	at.call(200.0, "rain")
	arena.me.burn_t = 4.0
	run.call(0.5)
	check.call(arena.me.burn_t < 3.6, "rain damps flames")
	check.call(arena.zones.any(func(z): return z.kind == "puddle"), "rain leaves puddles")
	var pool: Dictionary = arena.zones.filter(func(z): return z.kind == "puddle")[0]
	arena.me.pos = pool.pos
	arena.me.slow_t = 0.0
	arena._update_zones(0.05)
	check.call(arena.me.slow_t > 0.0, "a puddle slows you")
	at.call(200.0, "rain")
	var fell := false
	var hurt := false
	for i in 80:
		run.call(0.1)
		for z in arena.zones:
			if z.kind == "raindrop" and z.delay > 0.0:
				fell = true
				arena.me.pos = z.pos
		hurt = hurt or arena.me.hp < arena.me.max_hp
	check.call(fell and hurt, "a great drop warns, then hurts whoever stays under it")

	at.call(200.0, "wind")
	var way: Vector2 = Sky.wind_way(200.0, 7)
	arena.shots.append({"vel": way.orthogonal() * 400.0})
	run.call(1.0)
	check.call(arena.shots[0].vel.dot(way) > 40.0, "wind bends a shot")
	arena.shots.clear()

	var dozing = arena._make_foe("wick_skipper")
	at.call(200.0, "clear")
	var noon: float = sky.sight(arena, dozing)
	at.call(200.0, "mist")
	var fog: float = sky.sight(arena, dozing)
	at.call(600.0, "clear")
	var late: float = sky.sight(arena, dozing)
	dozing.set_meta("nocturnal", true)
	check.call(noon == 1.0 and fog < 0.65 and late < 0.75 and sky.sight(arena, dozing) > 1.2, "mist and night blind the day's creatures, not the night's")

	at.call(600.0, "clear")
	run.call(12.0)
	var hunters: Array = arena.actors.filter(func(a): return a.alive and a.has_meta("nocturnal"))
	check.call(hunters.size() == 2 and hunters.all(func(a): return a.roams and a.pos.distance_to(open) > 350.0), "night brings its own hunters, out of reach")
	arena.adv["clock"] = 30.0
	for i in 12:
		sky.step(arena, 0.1)
		for h in hunters:
			arena._update_actor(h, 0.1)
	check.call(hunters.all(func(a): return not a.alive), "they dig in at dawn")
	at.call(30.0, "clear")
	run.call(1.0)
	check.call(arena.zones.any(func(z): return z.kind == "dew"), "dew at dawn")
	var drop: Dictionary = arena.zones.filter(func(z): return z.kind == "dew")[0]
	arena.me.hp = arena.me.max_hp * 0.5
	arena.me.pos = drop.pos
	arena._update_zones(0.05)
	check.call(arena.me.hp > arena.me.max_hp * 0.55 and drop.delay <= 0.0, "dew mends, once")
	at.call(200.0, "clear")
	run.call(1.0)
	check.call(not arena.zones.any(func(z): return z.kind == "dew"), "the sun dries it")

	at.call(600.0, "mist")
	run.call(1.0)
	var rare: Array = arena.actors.filter(func(a): return a.has_meta("sky_rare"))
	check.call(rare.size() == 1 and rare[0].title == "The Moonwing" and rare[0].elite, "the Moonwing on a misty night")
	sky.rare_t = 0.0
	run.call(1.0)
	check.call(arena.actors.filter(func(a): return a.has_meta("sky_rare")).size() == 1, "only once a day")
	var jelly := int(arena.adv.jelly)
	if not rare.is_empty():
		arena._die(rare[0])
	check.call(int(arena.adv.jelly) == jelly + 1, "bringing it down pays")
	arena.adv["sky_met"] = {}  # it had its visit during the first shower
	at.call(200.0, "rain")
	run.call(12.0)
	check.call(arena.actors.any(func(a): return a.title == "The Stormcaller"), "the Stormcaller in heavy rain")

	at.call(200.0, "rain")
	arena.load_area("warren", "", Vector2(0, -480))
	arena.zones.clear()
	var before: float = sky.clock(arena)
	run.call(3.0)
	check.call(sky.clock(arena) > before + 2.9 and not sky.surface and arena.zones.is_empty() and sky.sight(arena, dozing) == 1.0, "under ground, time passes and no more")
	arena.load_area("first_meadow", "", open)
	sky.forced = ""
	arena.adv["clock"] = 1234.0
	Run.save(arena)
	Game.data.great_wilds = JSON.parse_string(JSON.stringify(Game.data.great_wilds))
	start_adventure("great_wilds")
	arena.set_process(false)
	sky = arena.sky
	check.call(absf(sky.clock(arena) - 1234.0) < 2.0, "the clock is saved")
	sky.step(arena, 0.1)
	check.call(sky.kind == Sky.weather_of(int(1234.1 / Sky.SLOT), "first_meadow", 7), "and the weather with it")

	arena.autoplay = true  # or a window losing focus pauses the game under the test
	if arena.paused:
		arena.toggle_pause()
	arena.set_process(true)
	sky.forced = "rain"
	arena.adv["clock"] = 600.0
	await _wait(2.0)
	check.call(arena.adv.clock > 600.3, "it runs in play")
	arena.set_process(false)

	if render:
		var looks := [["noon", 260.0, "clear"], ["dawn", 40.0, "clear"], ["dusk", 465.0, "clear"], ["night", 600.0, "clear"],
			["rain", 260.0, "rain"], ["wind", 260.0, "wind"], ["mist", 260.0, "mist"]]
		for one in looks:
			for mode in 3:
				arena.set_process(false)
				arena.bloom_camera = mode
				at.call(one[1], one[2])
				run.call(2.0)
				arena.actors = arena.actors.filter(func(a): return a.team == 0)
				arena.me.pos = open
				arena.me.hp = arena.me.max_hp
				arena.me.facing = Vector2.UP
				if one[2] == "rain":
					arena.sky._zone(arena, "raindrop", open + Vector2(0, -150), 55.0, 0.7, Color(0.6, 0.82, 1.0))
					arena.sky._zone(arena, "puddle", open + Vector2(70, -90), 80.0, 20.0, Color(0.55, 0.75, 0.95))
				if one[0] == "dawn":
					arena.sky._zone(arena, "dew", open + Vector2(0, -110), 17.0, 30.0, Color(0.75, 0.95, 1.0))
				arena.banner_t = 0.0
				arena.fade = 0.0
				arena.intro_t = 0.0
				arena.cam.position = open
				arena.set_process(true)
				await _wait(0.35)
				arena.set_process(false)
				await _wait(0.2)
				await _shot("sky_%s_%d" % [one[0], mode])

	arena.sky.forced = ""
	# No other run has a sky.
	Game.data.great_wilds = {}
	_new_run("beetle")
	await _wait(0.3)
	check.call(arena.sky == null, "Standard Adventure has no weather")
	print("WEATHER done, %d failed" % failed.size())
	get_tree().quit(0 if failed.is_empty() else 1)


## The Great Wilds' factions and world events: `--factiontest`, or `--factionshots` for pictures.
func _faction_test(render: bool) -> void:
	shots = true
	Game.persist = false
	await _wait(0.5)
	var F = preload("res://factions.gd")
	var Town = preload("res://town.gd")
	var Brain = preload("res://brain.gd")
	var failed := []
	var check := func(ok: bool, what: String):
		print("FACTION ", what, ": ", "ok" if ok else "FAIL")
		if not ok:
			failed.append(what)
	Game.data.great_wilds = Run.fresh("beetle", 7, true)
	start_adventure("great_wilds")
	await _wait(0.3)
	arena.set_process(false)
	var fac = arena.factions
	fac.forced = true
	fac.rng.seed = 9
	var w: Dictionary = arena.world_state()
	check.call(F.holder(w, 2) == "column" and F.holder(w, 3) == "swarm" and F.holder(w, 0) == "" and F.rep(w, "swarm") == 0, "two colonies hold ground")
	var land: Dictionary = Arena.World.AREAS.first_meadow
	var open: Vector2 = land.start
	for site in land.sites:
		var p: Vector2 = site.at + Vector2(0, site.reach.y + 320.0)
		if arena.map.on_floor(p) and arena.map.solid_at(p, 220.0) == null and land.towns.all(func(t): return t.at.distance_to(p) > 1500.0):
			open = p
			break
	var clear := func():
		arena.actors = arena.actors.filter(func(a): return a == arena.me)
		arena.zones.clear()
		arena.shots.clear()
		arena.fac_reset()
		arena.me.alive = true
		arena.me.hp = arena.me.max_hp
		arena.me.pos = open
		arena.me.knock = Vector2.ZERO
		arena.map.follow(open)
		arena.stir_t = 999.0
		arena.paused = false
		arena.intro_t = 0.0
		w.spot = [open.x, open.y]
	var run := func(seconds: float):
		for i in int(seconds * 20.0):
			arena.me.hp = arena.me.max_hp
			arena.stir_t = 999.0
			arena._process(0.05)

	clear.call()
	var band: Array = fac.patrol(arena, "column", open + Vector2(200, 0), open + Vector2(900, 0))
	run.call(3.0)
	check.call(band.size() >= 3 and band.all(func(a): return a.team == 1 and not a.awake), "a patrol that does not know you leaves you be")
	arena.dot(band[0], 9999.0, Color.WHITE)
	check.call(F.rep(w, "column") == -6 and F.rep(w, "swarm") == 4, "felling one is noticed by both sides")
	clear.call()
	F.change(w, "column", -20)
	band = fac.patrol(arena, "column", open + Vector2(230, 0), open + Vector2(900, 0))
	run.call(1.5)
	check.call(band.any(func(a): return a.awake), "crossed, they attack on sight")
	clear.call()
	F.change(w, "column", 100)
	F.change(w, "swarm", -100)
	band = fac.patrol(arena, "column", open + Vector2(100, 0), open + Vector2(900, 0))
	var sleeper = fac._put(arena, "thorn_mite", open + Vector2(460, 0), "swarm", 1)
	sleeper.aggro = 0.0
	sleeper.roams = false
	check.call(band.all(func(a): return a.team == 0) and arena.party_view().size() == 1, "friends march with you, and are not your party")
	check.call(Brain.nearest_foe(band[0], arena) == null, "they leave the sleeping be")
	sleeper.awake = true
	check.call(Brain.nearest_foe(band[0], arena) == sleeper, "and fight what is fighting")
	var from: float = sleeper.hp
	run.call(6.0)
	check.call(not sleeper.alive or sleeper.hp < from, "their blows land")

	clear.call()
	w.factions.rep = {"hearth": 0, "column": 0, "swarm": 0}
	fac.start_skirmish(arena, open + Vector2(0, -420))
	run.call(1.0)
	var sides: Dictionary = fac.skirmish.groups
	check.call(sides.column.all(func(a): return a.alive and not a.awake) and sides.swarm.all(func(a): return a.alive and not a.awake), "a stand-off waits for you")
	arena.dot(sides.swarm[0], 1.0, Color.WHITE)
	run.call(0.3)
	check.call(fac.skirmish.side == "swarm" and sides.column.all(func(a): return a.team == 0), "strike one and the other joins you")
	var district: int = fac.skirmish.district
	for a in sides.swarm:
		if a.alive:
			arena.dot(a, 9999.0, Color.WHITE)
	run.call(0.3)
	check.call(fac.skirmish.is_empty() and F.holder(w, district) == "column" and F.rep(w, "column") > 8, "the winner takes the ground")

	var village: Dictionary = land.towns[0]
	clear.call()
	fac.start_raid(arena, village, "swarm")
	check.call("under attack" in fac.label(arena), "a raid is called out")
	arena.me.pos = village.at + Vector2(0, 220)
	arena.map.follow(arena.me.pos)
	run.call(0.5)
	var first: Array = fac.raiders.duplicate()
	check.call(first.size() >= 3 and fac.guards.size() == 2, "raiders come, and the guards stand")
	run.call(4.0)
	check.call(first.any(func(a): return a.awake or not a.alive), "the village's peace does not stop them")
	for i in 6:
		for a in fac.raiders:
			if a.alive:
				arena.dot(a, 9999.0, Color.WHITE)
		run.call(0.3)
	check.call(w.factions.raid.is_empty() and F.rep(w, "hearth") >= 20 and not F.damaged(w, village.i), "driving off both waves saves the village")

	clear.call()
	fac.start_raid(arena, village, "column")
	arena.me.pos = village.at + Vector2(0, 220)
	arena.map.follow(arena.me.pos)
	run.call(0.5)
	var met: int = fac.raiders.size()
	arena.me.pos = open
	arena.map.follow(open)
	for i in 8:
		arena.stir_t = 0.0
		arena._process(0.05)
	arena.me.pos = village.at + Vector2(0, 220)
	arena.map.follow(arena.me.pos)
	run.call(0.6)
	check.call(met >= 3 and not w.factions.raid.is_empty() and fac.raiders.size() >= 3 and fac.raiders.all(func(a): return a in arena.actors), "walk off and back, and the raid is still on")
	w.factions.raid = {}
	clear.call()
	var price: int = Town.price(village.i, w, "jelly")
	fac.start_raid(arena, village, "swarm")
	arena.adv["clock"] = float(w.factions.raid.ends) + 1.0
	run.call(0.2)
	check.call(F.damaged(w, village.i) and F.holder(w, village.i) == "swarm" and Town.price(village.i, w, "jelly") > price, "left alone, it falls and stays fallen")
	w.amber = 10
	check.call(not F.repair(w, village.i), "rebuilding costs amber")
	w.amber = 60
	check.call(F.repair(w, village.i) and not F.damaged(w, village.i) and int(w.amber) == 20, "and can be paid for")
	clear.call()
	fac.start_raid(arena, village, "column")
	arena.load_area("warren", "", Vector2(0, -480))
	arena.adv["clock"] = float(w.factions.raid.ends) + 1.0
	fac.step(arena, 0.1)
	check.call(w.factions.raid.is_empty() and F.damaged(w, village.i), "it is settled even while you are under ground")
	arena.load_area("first_meadow", "", open)
	w = arena.world_state()

	var a0: Vector2 = F.caravan_at(land.towns, 0.0)
	var a1: Vector2 = F.caravan_at(land.towns, 10.0)
	check.call(absf(a0.distance_to(a1) - 450.0) < 30.0, "the caravan walks its round")
	clear.call()
	arena.me.pos = F.caravan_at(land.towns, arena.sky.clock(arena))
	fac._caravan(arena)
	check.call(arena.overlay == "talk" and arena.talk_ref.role == "trader", "and trades when you meet it")
	arena.toggle_pause()

	clear.call()
	arena.adv["clock"] = 200.0
	fac.herd_t = 0.0
	w.factions.herd_day = 0
	var day_district: int = absi(hash("herd 1 7")) % 4
	var spot: Vector2 = open
	for site in land.sites:
		if preload("res://regions.gd").district("first_meadow", site.at + Vector2(0, site.reach.y + 250.0)) == day_district:
			spot = site.at + Vector2(0, site.reach.y + 250.0)
			break
	arena.me.pos = spot
	arena.map.follow(spot)
	for i in 6:
		fac.herd_t = 0.0
		fac._herds(arena, 0.1)
	var herd: Array = arena.actors.filter(func(a): return a.get_meta("faction", "") == "herd")
	check.call(herd.size() == 5 and herd.all(func(a): return a.aggro == 0.0), "one herd a day, and harmless")

	clear.call()
	arena.adv["clock"] = 900.0
	var lair: Vector2 = Vector2.INF
	for site in land.sites:
		var p: Vector2 = site.at + Vector2(0, site.reach.y + 250.0)
		if preload("res://regions.gd").district("first_meadow", p) == 1 and arena.map.on_floor(p):
			lair = p
			break
	arena.me.pos = lair
	arena.map.follow(lair)
	for i in 4:
		fac._champions(arena, 0.1)
	check.call(fac.champion != null and fac.champion.title == "The Rustback" and fac.champion.elite, "a world boss from the second day")
	fac.champion.awake = true
	fac.champion.mind.quake = 0.0
	fac._champions(arena, 0.1)
	check.call(arena.zones.filter(func(z): return z.kind == "slam").size() == 5, "it shakes the ground, with warning")
	var jelly := int(arena.adv.jelly)
	arena.dot(fac.champion, 99999.0, Color.WHITE)
	check.call("first_meadow" in w.factions.slain and int(arena.adv.jelly) == jelly + 2, "slain once and for all")
	fac._champions(arena, 0.1)
	check.call(fac.champion == null, "it does not return")

	fac.forced = false
	var before: Dictionary = w.factions.holds.duplicate()
	for i in 12:
		w.factions.next_tick = 0.0
		fac._borders(arena)
	check.call(w.factions.holds != before and w.factions.news.size() <= 6, "far-off borders move")
	fac.forced = true

	Run.save(arena)
	var held: Dictionary = w.factions.holds.duplicate()
	Game.data.great_wilds = JSON.parse_string(JSON.stringify(Game.data.great_wilds))
	start_adventure("great_wilds")
	arena.set_process(false)
	w = arena.world_state()
	check.call(w.factions.holds == held and F.damaged(w, village.i) and "first_meadow" in w.factions.slain, "it all saves")

	if render:
		fac = arena.factions
		fac.forced = true
		arena.autoplay = true
		for scene in ["patrol", "raid"]:
			for mode in 3:
				arena.set_process(false)
				arena.actors = arena.actors.filter(func(a): return a == arena.me or a.team == 0 and not a.has_meta("faction"))
				arena.fac_reset()
				w.factions.raid = {}
				arena.bloom_camera = mode
				var at: Vector2 = open if scene == "patrol" else land.towns[0].at + Vector2(0, 260)
				arena.me.pos = at
				arena.me.facing = Vector2.UP
				arena.map.follow(at)
				if scene == "patrol":
					F.change(w, "column", -100)
					fac.patrol(arena, "column", at + Vector2(-60, -230), at)
					fac.patrol(arena, "swarm", at + Vector2(130, -200), at)
				else:
					fac.start_raid(arena, land.towns[0], "swarm")
					run.call(1.2)
					arena.me.pos = at
				arena.banner_t = 0.0
				arena.fade = 0.0
				arena.intro_t = 0.0
				arena.cam.position = at
				arena.paused = false
				arena.set_process(true)
				await _wait(0.4)
				arena.set_process(false)
				await _wait(0.2)
				await _shot("fac_%s_%d" % [scene, mode])
		arena.bloom_camera = 0
		for screen in ["journal", "map"]:
			arena.paused = false
			arena.overlay = ""
			arena.set_process(true)
			if screen == "journal":
				arena.open_journal()
			else:
				arena.open_world_map()
			await _wait(0.6)
			await _shot("fac_%s_0" % screen)
			arena.toggle_pause()

	Game.data.great_wilds = {}
	_new_run("beetle")
	await _wait(0.3)
	check.call(arena.factions == null, "Standard Adventure has none of it")
	print("FACTION done, %d failed" % failed.size())
	get_tree().quit(0 if failed.is_empty() else 1)


## Great Wilds co-op between two real copies of the game: `--wildsnettest`. The friend's copy does
## what it is told through one file and says what it sees through another.
func _wilds_net_test(as_client: bool) -> void:
	shots = true
	Game.persist = false
	var F = preload("res://factions.gd")
	var Town = preload("res://town.gd")
	var seen_file := "user://wild_seen.txt"
	var told_file := "user://wild_told.txt"
	if as_client:
		Game.data.abilities = []
		online.join("127.0.0.1")
		var done := 0
		var waited := 0.0
		while waited < 90.0:
			await _wait(0.2)
			waited += 0.2
			var told = JSON.parse_string(FileAccess.get_file_as_string(told_file)) if FileAccess.file_exists(told_file) else null
			if told is Dictionary and int(told.n) > done:
				done = int(told.n)
				if told.do == "quit":
					break
				if told.do == "shot":
					var name := "coop_%d" % int(told.arg)
					if int(told.arg) < 3:
						arena.bloom_camera = int(told.arg)
					await _wait(0.6)
					await _shot(name)
				else:
					online.send_reply(int(told.arg))
					if arena != null:
						arena.net_prompt_close()
			var out := {"done": done, "arena": arena != null and arena.net == "client" and arena.net_area != ""}
			if arena != null and arena.net == "client":
				var info: Dictionary = arena.net_prompt_info if arena.net_prompt_layer != null else {}
				out.merge({"prompt": info.get("kind", ""), "list": info.get("list", []), "abilities": Game.data.get("abilities", [])})
				if arena.sky != null and arena.net_area != "":
					var w: Dictionary = arena.world_state()
					out.merge({"sky": arena.sky.label(arena), "clock": arena.sky.clock(arena), "rep": w.get("factions", {}).get("rep", {}).get("column", 0),
						"ground": arena.factions.label(arena), "alive": arena.me.alive, "jelly": int(arena.adv.jelly), "at": [arena.me.pos.x, arena.me.pos.y]})
			var file := FileAccess.open(seen_file, FileAccess.WRITE)
			file.store_string(JSON.stringify(out))
			file.close()
		online.leave()
		get_tree().quit()
		return

	for f in [seen_file, told_file]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var failed := []
	var check := func(ok: bool, what: String):
		print("WILDSNET ", what, ": ", "ok" if ok else "FAIL")
		if not ok:
			failed.append(what)
	var seen := func() -> Dictionary:
		var said = JSON.parse_string(FileAccess.get_file_as_string(seen_file)) if FileAccess.file_exists(seen_file) else null
		return said if said is Dictionary else {}
	var until := func(test: Callable, seconds: float) -> bool:
		var waited := 0.0
		while waited < seconds:
			if test.call():
				return true
			await _wait(0.1)
			waited += 0.1
		return false
	var order := [0]
	var tell := func(what: String, arg: int):
		order[0] += 1
		var file := FileAccess.open(told_file, FileAccess.WRITE)
		file.store_string(JSON.stringify({"n": order[0], "do": what, "arg": arg}))
		file.close()

	Game.data.abilities = []
	online.host()
	var render := OS.get_cmdline_user_args().has("--render")
	var friend_args: Array = ["--path", ProjectSettings.globalize_path("res://"), "--resolution", "1280x720", "--", "--wildsnettest", "client"]
	if not render:
		friend_args.push_front("--headless")
	OS.create_process(OS.get_executable_path(), friend_args)
	check.call(await until.call(func(): return online.players.size() == 2, 25.0), "a friend joins")
	Game.data.great_wilds = Run.fresh("beetle", 7, true)
	start_adventure("great_wilds")
	await _wait(0.5)
	arena.factions.forced = true
	arena.sky.forced = "rain"
	var w: Dictionary = arena.world_state()
	check.call(await until.call(func(): return seen.call().get("prompt", "") == "starter", 15.0), "the friend is asked for a bug")
	tell.call("reply", 0)
	check.call(await until.call(func(): return arena.friends.size() == 1 and seen.call().get("arena", false), 15.0), "and joins the expedition")
	var friend = arena.friends.values()[0]
	var id: int = friend.net_peer

	arena.adv["clock"] = 530.0
	F.change(w, "column", 40)
	check.call(await until.call(func(): return "Night" in seen.call().get("sky", "") and "Rain" in seen.call().get("sky", ""), 8.0), "friend has the same sky (%s)" % seen.call().get("sky", ""))
	check.call(absf(float(seen.call().get("clock", 0.0)) - arena.sky.clock(arena)) < 3.0, "and the same clock")
	check.call(await until.call(func(): return int(seen.call().get("rep", 0)) == 40, 5.0), "and the same standing with the colonies")

	var village: Dictionary = arena.area_def().towns[0]
	var who := {}
	for one in Town.people(village, w):
		who[one.role] = one.at
	var put := func(a, at: Vector2):
		a.pos = at
		a.last_pos = at
		a.placed = false
		a.knock = Vector2.ZERO
	put.call(arena.me, village.at + Vector2(0, 250))
	w.amber = 200
	var jelly := int(friend.run.jelly)
	put.call(friend, who.merchant)
	check.call(await until.call(func(): return seen.call().get("prompt", "") == "talk", 8.0), "a villager speaks to the friend")
	check.call(arena.overlay == "" and not arena.paused, "without stopping the host")
	var list: Array = seen.call().get("list", [])
	check.call(not list.is_empty() and "royal jelly" in str(list[0][0]) and list[0][1], "with goods on offer")
	tell.call("reply", 0)
	check.call(await until.call(func(): return int(friend.run.jelly) == jelly + 1, 6.0) and int(w.amber) < 200, "the friend buys")
	check.call(await until.call(func(): return seen.call().get("done", 0) == order[0] and seen.call().get("prompt", "") == "talk", 5.0), "and the conversation goes on")
	tell.call("reply", -1)
	check.call(await until.call(func(): return not arena.prompts.has(id) and seen.call().get("prompt", "") == "", 6.0), "until goodbye")

	put.call(friend, village.at + Vector2(0, 300))
	put.call(arena.me, village.at + Vector2(-250, 300))
	friend.run.shells = 0
	friend.reborn_t = 0.0
	arena.dot(friend, 99999.0, Color.WHITE)
	check.call(not friend.alive and arena.end_t < 0.0, "a fallen friend does not end the expedition")
	check.call(await until.call(func(): return seen.call().get("alive", true) == false, 5.0), "and knows they are down")
	await _wait(3.5)
	check.call(not friend.alive, "nobody gets up alone")
	put.call(arena.me, friend.pos + Vector2(40, 0))
	check.call(await until.call(func(): return friend.alive, 8.0), "a teammate helps them up")
	check.call(is_equal_approx(friend.hp, friend.max_hp * 0.4), "at part health")
	check.call(await until.call(func(): return seen.call().get("alive", false), 5.0), "and their screen agrees")
	arena.me.reborn_t = 0.0
	arena.adv.shells = 0
	arena.dot(arena.me, 99999.0, Color.WHITE)
	put.call(friend, arena.me.pos + Vector2(30, 0))
	check.call(not arena.me.alive and await until.call(func(): return arena.me.alive, 8.0), "the friend can do the same for the host")

	if render:
		put.call(friend, who.merchant)
		put.call(arena.me, village.at + Vector2(0, 250))
		await until.call(func(): return seen.call().get("prompt", "") == "talk", 8.0)
		tell.call("shot", 3)
		await until.call(func(): return seen.call().get("done", 0) == order[0], 10.0)
		tell.call("reply", -1)
		await until.call(func(): return not arena.prompts.has(id), 6.0)
		put.call(friend, village.at + Vector2(0, 330))
		put.call(arena.me, village.at + Vector2(-90, 190))
		arena.me.reborn_t = 0.0
		arena.adv.shells = 0
		arena.dot(arena.me, 99999.0, Color.WHITE)
		friend.facing = friend.pos.direction_to(arena.me.pos)
		for mode in 3:
			await _wait(0.5)
			tell.call("shot", mode)
			await until.call(func(): return seen.call().get("done", 0) == order[0], 10.0)
		put.call(friend, arena.me.pos + Vector2(30, 0))
		await until.call(func(): return arena.me.alive, 8.0)

	var found := ""
	for ab in Data.ABILITIES:
		if Data.ABILITIES[ab].slot == Data.MELEE and Data.ABILITIES[ab].el == "grass":
			found = ab
	friend.run.kits[0][Data.MELEE] = found
	friend.spells = friend.run.kits[0].duplicate()
	check.call(await until.call(func(): return found in seen.call().get("abilities", []), 8.0), "what the friend finds is written down on their device")
	check.call(not found in Game.data.get("abilities", []), "not on the host's")
	check.call(int(Game.data.great_wilds.friends.size()) == 1, "and the friend is in the expedition's save")
	tell.call("quit", 0)
	check.call(await until.call(func(): return arena.friends.is_empty(), 15.0), "the friend leaves")
	online.leave()
	print("WILDSNET done, %d failed" % failed.size())
	get_tree().quit(0 if failed.is_empty() else 1)


## The Great Wilds' endgame: `--endgametest`, or `--endgameshots` for pictures.
func _endgame_test(render: bool) -> void:
	shots = true
	Game.persist = false
	await _wait(0.5)
	var E = preload("res://endgame.gd")
	var failed := []
	var check := func(ok: bool, what: String):
		print("ENDGAME ", what, ": ", "ok" if ok else "FAIL")
		if not ok:
			failed.append(what)
	Game.data.rare = []
	Game.data.abilities = []
	Game.data.great_wilds = Run.fresh("beetle", 7, true)
	start_adventure("great_wilds")
	await _wait(0.3)
	arena.set_process(false)
	var run := func(seconds: float, god: bool = true):
		for i in int(seconds * 20.0):
			if god:
				arena.me.hp = arena.me.max_hp
			arena.paused = false
			arena.intro_t = 0.0
			arena._process(0.05)
	var go := func(at: Vector2):
		arena.me.pos = at
		arena.me.last_pos = at
		arena.me.knock = Vector2.ZERO
		arena.map.follow(at)
		run.call(0.15)
	var link := func(to: String):
		for l in arena.area_def().links:
			if l.to == to:
				return l
		return null
	var kill := func(a):
		a.reborn_t = 0.0
		a.under = false
		for i in 40:
			if a.alive:
				arena.dot(a, 99999.0, Color.WHITE)
	arena.factions.forced = true
	arena.sky.forced = "clear"
	var w: Dictionary = arena.world_state()

	arena.load_area("marsh", "")
	var up = link.call("crown")
	check.call(up != null, "a stair up stands in the fen")
	check.call(arena.map.solid_at(up.box.get_center(), 30.0) == null and arena.map.on_floor(up.box.get_center()), "on clear ground")
	w.boss = true
	w.wood_boss = true
	go.call(up.box.get_center())
	check.call(arena.area == "marsh", "shut while a region still suffers")
	w.fen_boss = true
	go.call(up.box.get_center())
	check.call(arena.area == "crown", "open after three bosses")

	var def: Dictionary = arena.area_def()
	check.call(def.chests.size() == 3 and def.camps.size() >= 9, "three sap hearts, guarded")
	arena.open_journal()
	check.call(arena.overlay == "journal", "the journal opens up here")
	arena.toggle_pause()
	var door = link.call("hollowcrown")
	go.call(door.box.get_center())
	check.call(arena.area == "crown", "the door is sealed")
	var petals := int(w.petals)
	for chest in arena.World.chests("crown"):
		go.call(chest.at)
		check.call(not chest.id in w.chests, "%s is guarded" % chest.id)
		for id in arena.World.guards("crown", chest):
			w.cleared.append(id)
		go.call(chest.at + Vector2(60, 0))
		go.call(chest.at)
	check.call(E.HEARTS.all(func(id): return id in w.chests) and int(w.petals) == petals, "hearts won, and no petals from them")
	go.call(link.call("cellar").box.get_center())
	check.call(arena.area == "cellar", "a hidden crack leads to the cellar")
	check.call(arena.actors.any(func(a): return a.title == "The Rot Warden" and a.elite), "where the Rot Warden waits")
	var hoard: Dictionary = arena.World.chests("cellar")[0]
	for id in arena.World.guards("cellar", hoard):
		w.cleared.append(id)
	go.call(hoard.at)
	check.call("rot_lance" in E.rares(arena.adv) and "rot_lance" in Game.data.rare and "rot_lance" in Game.data.abilities, "its hoard gives a rare ability, kept for good")
	go.call(link.call("crown").box.get_center())
	check.call(arena.area == "crown", "and the stairs lead back")

	go.call(door.box.get_center())
	check.call(arena.area == "hollowcrown" and arena.boss_ref != null and arena.boss_ref.kind == "matriarch", "the Matriarch waits beyond the door")
	var boss = arena.boss_ref
	go.call(Vector2(0, 200))
	boss.awake = true
	run.call(3.0)
	check.call(arena.zones.any(func(z): return z.get("from") == boss and z.delay > 0.0) or boss.mind.turn > 0, "she warns before she strikes")
	boss.hp = boss.max_hp * 0.6
	run.call(0.3)
	var pods: Array = boss.mind.pods.filter(func(p): return p.alive)
	check.call(boss.mind.stage == 2 and pods.size() == 3, "she turns to her sap pods")
	var from: float = boss.hp
	boss.reborn_t = 0.0
	arena.dot(boss, 10.0, Color.WHITE)
	var shielded: float = from - boss.hp
	from = boss.hp
	run.call(2.2)
	check.call(boss.hp > from, "and drinks")
	for pod in pods:
		kill.call(pod)
	boss.mind.state = "walk"
	from = boss.hp
	arena.dot(boss, 10.0, Color.WHITE)
	check.call(from - boss.hp > shielded * 2.0, "without them she is soft again")
	boss.hp = boss.max_hp * 0.28
	run.call(0.3)
	arena.zones.clear()
	boss.mind.state = "walk"
	boss.mind.t = 0.0
	boss.mind.turn = 0
	run.call(0.1)
	var ring: Array = arena.zones.filter(func(z): return z.get("from") == boss)
	check.call(boss.mind.stage == 3 and ring.size() > 20, "then the crown comes down")
	var inner: Array = ring.filter(func(z): return absf(z.pos.distance_to(boss.pos) - 210.0) < 5.0)
	check.call(inner.size() > 0 and inner.size() < 13, "with a way through")
	var jelly := int(arena.adv.jelly)
	kill.call(boss)
	check.call(w.get("crown_boss", false) and "crown_ward" in Game.data.rare and int(arena.adv.jelly) > jelly, "her fall is remembered and rewarded")
	check.call(arena.end_t < 0.0, "and the expedition goes on")

	arena.load_area("den", "")
	check.call(arena.boss_ref == null and arena.banner.begins_with("An echo"), "a beaten den holds an echo")
	go.call(E.STONE)
	check.call(arena.boss_ref == null, "it waits for you to step in")
	for den in E.DENS:
		var clear: bool = arena.World.AREAS[den].f.all(func(f): return not f.has("p") or f.p.distance_to(E.STONE) > float(f.get("r", 40.0)) + 40.0)
		check.call(clear, "%s: the circle is on clear ground" % den)
	go.call(E.STONE + Vector2(0, 220))
	go.call(E.STONE)
	var echo = arena.boss_ref
	check.call(echo != null and echo.kind == "orchid" and echo.title.begins_with("Echo of") and echo.power > 1.0, "the echo rises")
	var hp: float = echo.max_hp
	jelly = int(arena.adv.jelly)
	go.call(E.STONE + Vector2(0, 220))
	kill.call(echo)
	check.call(E.echoes(w, "orchid") == 1 and "mantid_dance" in Game.data.rare and int(arena.adv.jelly) >= jelly + 2, "beating it gives a rare ability")
	run.call(0.3)
	go.call(E.STONE)
	check.call(arena.boss_ref != null and arena.boss_ref.alive and arena.boss_ref.max_hp > hp, "and it comes back stronger")
	kill.call(arena.boss_ref)
	check.call(E.echoes(w, "orchid") == 2, "as often as you like")

	arena.adv.twists[Data.MELEE] = ""
	check.call(E.equip(arena, "mantid_dance") and arena.me.spells[Data.MELEE] == "mantid_dance", "a rare ability can be put on")
	arena.adv.twists[Data.SHIELD] = "x"
	check.call(not E.equip(arena, "crown_ward"), "not over a twisted place")
	arena.adv.twists[Data.SHIELD] = ""
	check.call(not E.equip(arena, "fireball"), "and only rare ones")
	arena.open_journal()
	await _wait(0.3)
	check.call(arena.overlay == "journal", "the journal opens in a den")
	arena.toggle_pause()

	Run.save(arena)
	Game.data.great_wilds = JSON.parse_string(JSON.stringify(Game.data.great_wilds))
	start_adventure("great_wilds")
	await _wait(0.3)
	arena.set_process(false)
	w = arena.world_state()
	check.call(w.get("crown_boss", false) and E.echoes(w, "orchid") == 2 and arena.me.spells[Data.MELEE] == "mantid_dance", "it all saves")

	# The computer fights her, with a full kit, as a rough measure.
	var bot := func(seed_value: int):
		Game.data.great_wilds = Run.fresh("beetle", seed_value, true)
		Game.data.great_wilds.kits[0] = Data.kit("beetle").duplicate()
		autotest = true  # the computer takes your bug from the start
		start_adventure("great_wilds")
		autotest = false
		await _wait(0.2)
		arena.set_process(false)
		arena.factions.forced = true
		for part in arena.adv.body:
			arena.adv.body[part] = 3
		Run.apply(arena)
		arena.me.hp = arena.me.max_hp
		arena.load_area("hollowcrown", "")
		var foe = arena.boss_ref
		go.call(Vector2(0, 220))
		foe.awake = true
		var shells := int(arena.adv.shells)
		var time := 0.0
		while time < 240.0 and foe.alive and arena.me.alive:
			arena.paused = false
			arena.intro_t = 0.0
			arena._process(0.05)
			time += 0.05
		print("ENDGAME bot %d: %.0f s, her health %d%%, mine %d%%, stage %d, shells used %d" % [seed_value, time, int(100.0 * maxf(foe.hp, 0.0) / foe.max_hp),
			int(100.0 * maxf(arena.me.hp, 0.0) / arena.me.max_hp), foe.mind.stage, shells - int(arena.adv.shells)])
	for s in [1, 2, 3]:
		await bot.call(s)

	if render:
		Game.data.great_wilds = Run.fresh("beetle", 7, true)
		start_adventure("great_wilds")
		await _wait(0.3)
		arena.autoplay = true
		arena.factions.forced = true
		w = arena.world_state()
		for scene in ["stair", "crown", "fight", "echo"]:
			for mode in 3:
				arena.set_process(false)
				arena.bloom_camera = mode
				var at := Vector2.ZERO
				if scene == "stair":
					arena.load_area("marsh", "")
					at = link.call("crown").box.get_center() + Vector2(0, 260)
				elif scene == "crown":
					arena.load_area("crown", "")
					at = arena.World.chests("crown")[1].at + Vector2(0, 330)
				elif scene == "fight":
					w.crown_boss = false
					arena.load_area("hollowcrown", "")
					at = Vector2(0, 230)
				else:
					w.boss = true
					arena.load_area("den", "")
					at = E.STONE + Vector2(0, 230)
				arena.me.pos = at
				arena.me.last_pos = at
				arena.me.facing = Vector2.UP
				arena.me.look = Vector2.UP
				arena.map.follow(at)
				if scene == "fight":
					arena.boss_ref.awake = true
					arena.boss_ref.hp = arena.boss_ref.max_hp * 0.6
					arena.boss_ref.mind.turn = 0
					arena.boss_ref.mind.stage = 2
					arena.boss_ref.mind.state = "walk"
					arena.boss_ref.mind.t = 0.0
					arena.zones.clear()
					for i in 8:
						arena.me.hp = arena.me.max_hp
						arena.me.pos = at
						arena.paused = false
						arena.intro_t = 0.0
						arena._process(0.05)
				arena.banner_t = 0.0
				arena.fade = 0.0
				arena.intro_t = 0.0
				arena.cam.position = at
				arena.paused = false
				arena.autoplay = true
				arena.set_process(true)
				await _wait(0.35)
				arena.set_process(false)
				await _wait(0.15)
				await _shot("end_%s_%d" % [scene, mode])
		arena.bloom_camera = 0
		arena.set_process(true)
		arena.adv.rare = ["rot_lance", "mantid_dance"]
		arena.open_journal()
		await _wait(0.6)
		await _shot("end_journal")

	Game.data.great_wilds = {}
	_new_run("beetle")
	await _wait(0.3)
	arena.load_area("den", "")
	check.call(not E.stone(arena) and not arena.World.AREAS.has("nothing"), "Standard Adventure has no echoes")
	print("ENDGAME done, %d failed" % failed.size())
	get_tree().quit(0 if failed.is_empty() else 1)


## `--frametest`: what a frame and a loading screen cost in the Great Wilds. `--soak`: a long walk through every area.
func _frame_test() -> void:
	shots = true
	Game.persist = false
	Game.data.three = true
	Game.data.great_wilds = Run.fresh("beetle", 7, true)
	var from := Time.get_ticks_msec()
	start_adventure("great_wilds")
	await _wait(0.5)
	print("PERF first load %d ms" % (Time.get_ticks_msec() - from - 500))
	arena.autoplay = false
	arena.factions.forced = true
	arena.sky.forced = "clear"
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var measure := func(label: String):
		for i in 20:
			await get_tree().process_frame
		var start := Time.get_ticks_usec()
		var calls := 0.0
		var tris := 0.0
		var script := 0.0
		var gpu := 0.0
		for i in 60:
			arena.me.hp = arena.me.max_hp
			arena.paused = false
			await get_tree().process_frame
			calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			tris += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			script += Performance.get_monitor(Performance.TIME_PROCESS)
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		print("PERF %s: %.1f ms a frame (script %.1f, gpu %.1f), %.0f calls, %.0fk tris, %.0f MB video" % [label, (Time.get_ticks_usec() - start) / 60000.0,
			script / 60.0 * 1000.0, gpu / 60.0, calls / 60.0, tris / 60000.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	for place in ["first_meadow", "woodland", "marsh", "crown"]:
		from = Time.get_ticks_msec()
		arena.load_area(place, "")
		await get_tree().process_frame
		await get_tree().process_frame
		print("PERF %s loads in %d ms" % [place, Time.get_ticks_msec() - from])
		for mode in 3:
			arena.bloom_camera = mode
			await measure.call("%s view %d" % [place, mode])
	arena.load_area("first_meadow", "")
	for level in Game.QUALITY.size():
		Game.data.quality = level
		for mode in 3:
			arena.bloom_camera = mode
			await measure.call("quality %s view %d" % [Game.QUALITY[level].name, mode])
			await _shot("quality_%d_%d" % [level, mode])
	get_tree().quit()


func _soak_test() -> void:
	shots = true
	Game.persist = false
	Game.data.great_wilds = Run.fresh("beetle", 7, true)
	start_adventure("great_wilds")
	await _wait(0.3)
	arena.set_process(false)
	arena.factions.forced = true
	var areas := ["first_meadow", "woodland", "marsh", "crown", "cellar", "den", "rotheart", "drownedmoon", "hollowcrown", "warren", "under"]
	var count := func() -> Array:
		return [int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for lap in 6:
		for area in areas:
			if not Arena.World.AREAS.has(area):
				continue
			arena.load_area(area, "")
			var half: Vector2 = Arena.World.half(area)
			for hop in 12:
				var at := Vector2(rng.randf_range(-0.9, 0.9) * half.x, rng.randf_range(-0.9, 0.9) * half.y)
				arena.me.pos = at
				arena.me.last_pos = at
				arena.map.follow(at)
				for i in 8:
					arena.me.hp = arena.me.max_hp
					arena.paused = false
					arena.intro_t = 0.0
					arena._process(0.05)
				await get_tree().process_frame
		arena.load_area("first_meadow", "")
		await _wait(0.3)
		var c: Array = count.call()
		print("SOAK lap %d: %d objects, %d nodes, %d orphans, %d MB, %d actors" % [lap, c[0], c[1], c[2], c[3], arena.actors.size()])
	get_tree().quit()


## `--polishtest`: settings, the pause menu's way into them, the backup save and the sounds of a place.
func _polish_test() -> void:
	Game.persist = false
	await _wait(0.3)
	var failed := []
	var check := func(ok: bool, what: String):
		print("POLISH ", what, ": ", "ok" if ok else "FAIL")
		if not ok:
			failed.append(what)
	var render := OS.get_cmdline_user_args().has("--render")
	var was: Dictionary = Game.data.duplicate(true)
	for key in ["quality", "plants", "shake", "flashes", "warnings", "fov", "headroom", "touch", "ambience"]:
		Game.data.erase(key)
	check.call(Game.choice("quality") == 2 and Game.graphics().msaa and Game.choice("fov") == 1, "a computer starts at High")
	Game.data.quality = 9.0
	check.call(Game.choice("quality") == 2, "a nonsense value is held in range")
	Game.data.erase("quality")

	show_title()
	show_settings()
	await _wait(0.2)
	var page: Node = screen.get_child(screen.get_child_count() - 1)
	var held := get_viewport().gui_get_focus_owner()
	check.call(held != null and page.is_ancestor_of(held), "settings can be worked by controller")
	var rev := Game.look_rev
	held.pressed.emit()
	await _wait(0.2)
	check.call(Game.choice("quality") == 0 and Game.look_rev > rev, "a press moves to the next choice")
	check.call(get_viewport().gui_get_focus_owner() != null and get_viewport().gui_get_focus_owner().text.begins_with("Graphics"), "and keeps its place")
	if render:
		await _shot("polish_settings")
	Game.data.erase("quality")

	# A damaged save falls back on the one before it.
	var path := "user://polish_test.json"
	Game.persist = true
	Game._store(path, {"wins": 3})
	Game._store(path, {"wins": 4})
	Game.persist = false
	check.call(Game.read_save(path + ".bak") == {"wins": 3.0} and Game.read_save(path) == {"wins": 4.0}, "the save before is kept")
	FileAccess.open(path, FileAccess.WRITE).store_string("{\"wins\": 4")
	check.call(Game.read_save(path) == null and Game.read_save(path + ".bak").wins == 3.0, "a cut-off save is noticed")
	Game._store(path, {"wins": 5})
	check.call(Game.read_save(path + ".bak").wins == 3.0, "and never replaces the good backup")
	for tail in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + tail))

	for k in ["wind", "cricket", "rain", "drip"]:
		var bed: AudioStreamWAV = Game._bed(k)
		var loud := 0
		for i in range(0, bed.data.size(), 2):
			loud = maxi(loud, absi(bed.data.decode_s16(i)))
		check.call(bed.loop_mode == AudioStreamWAV.LOOP_FORWARD and loud > 500 and loud < 30000, "%s is a quiet loop" % k)

	Game.data.great_wilds = Run.fresh("beetle", 7, true)
	start_adventure("great_wilds")
	await _wait(0.4)
	arena.factions.forced = true
	arena.intro_t = 0.0
	arena.sky.forced = "rain"
	await _wait(0.3)
	check.call(Game.mix.wind > 0.0, "the meadow has wind")
	arena.toggle_pause()
	await _wait(0.2)
	var gear: Button = null
	for b in arena.pause_layer.find_children("*", "Button", true, false):
		if b.text == "Settings":
			gear = b
	check.call(gear != null, "the pause menu leads to settings")
	if render:
		await _shot("polish_pause")
	gear.pressed.emit()
	await _wait(0.3)
	check.call(arena.overlay == "settings" and arena.paused, "which open over the game")
	Game.choose("plants", 2)
	Game.choose("quality", 0)
	await _wait(0.3)
	for b in arena.pause_layer.find_children("*", "Button", true, false):
		if b.text == "Back":
			b.pressed.emit()
	await _wait(0.3)
	check.call(arena.overlay == "" and arena.paused, "and Back returns to the menu")
	arena.toggle_pause()
	for mode in 3:
		arena.bloom_camera = mode
		await _wait(0.3)
	check.call(arena.paused == false, "playing on at Low with few plants")

	if render:
		var v = arena.view3d
		check.call(not v.sun.shadow_enabled and get_viewport().msaa_3d == Viewport.MSAA_DISABLED, "Low drops shadows and smoothing")
		for level in 3:
			Game.choose("quality", level)
			Game.choose("plants", 2 if level == 0 else 0)
			Game.choose("touch", 1 if level == 0 else 0)
			arena.sky.forced = "clear"
			arena.bloom_camera = 1
			await _wait(1.2)
			await _shot("polish_q%d" % level)
		Game.choose("warnings", 1)
		arena.zones.append({"kind": "slam", "pos": arena.me.pos + arena.me.facing * 150.0, "r": 80.0, "delay": 30.0, "max": 40.0, "team": 1, "from": arena.me, "color": Color(1.0, 0.25, 0.2), "dmg": 0.0, "kb": 0.0})
		for mode in 3:
			arena.bloom_camera = mode
			await _wait(0.4)
			await _shot("polish_warn%d" % mode)

	# The loading screen: up first, the work behind it, then gone.
	if is_instance_valid(arena):
		arena.queue_free()
		arena = null
	Loading.forced = true
	Game.data.great_wilds = Run.fresh("beetle", 7, true)
	begin_adventure("great_wilds")
	check.call(Loading.up and not is_instance_valid(arena), "the loading screen goes up before the world is built")
	if render:
		# A second one that does not lift, to be looked at.
		var still := Loading.new()
		still.title = "The Great Wilds"
		still.spells = Data.kit("beetle")
		still.layer = 70
		get_tree().root.add_child(still)
		await _shot("polish_loading")
		still.queue_free()
		await get_tree().process_frame
		Loading.up = true
	for i in 600:
		if not Loading.up:
			break
		await get_tree().process_frame
	check.call(not Loading.up and is_instance_valid(arena) and arena.area == "first_meadow", "and lifts on the world")
	arena.autoplay = false
	arena.intro_t = 0.0
	var went := [false]
	arena.travel("woodland", func():
		went[0] = true
		arena.load_area("woodland", ""))
	var clock: float = arena.time
	check.call(arena.loading and not went[0], "moving area waits for the screen")
	await get_tree().process_frame
	check.call(arena.time == clock, "and the world holds still")
	for i in 600:
		if not Loading.up:
			break
		await get_tree().process_frame
	check.call(went[0] and not arena.loading and arena.area == "woodland", "then you are there")
	await _wait(0.3)
	check.call(arena.time > clock, "and it goes on")
	Loading.forced = false

	Game.data = was
	print("POLISH done, %d failed" % failed.size())
	get_tree().quit(0 if failed.is_empty() else 1)


func _cam_tour() -> void:
	shots = true
	Game.persist = false
	var only: Array = Array(OS.get_cmdline_user_args()).filter(func(a): return a in ["maps", "areas", "dens", "modes"])
	var want := func(part: String): return only.is_empty() or part in only
	await _wait(1.0)
	var look := func(label: String):
		for mode in 3:
			arena.bloom_camera = mode
			arena.banner_t = 0.0
			arena.fade = 0.0
			arena.intro_t = 0.0
			arena.me.alive = true
			arena.me.hp = arena.me.max_hp
			arena.me.reborn_t = 99.0
			await _wait(0.7)
			await _shot("cam_%s_%d" % [label, mode])
		print("CAM ", label, " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if want.call("maps"):
		levels = []
		bases = ["fire", "plasma", "grass"]
		run_maps = Maps.ids()
		while run_maps.size() % Data.ROUNDS.size() != 0:
			run_maps.append(run_maps[0])
		var all: Array = Maps.ids()
		for i in all.size():
			round_index = 2
			run_maps[round_index] = all[i]
			kits = [Data.kit("fire"), Data.kit("plasma"), Data.kit("grass")]
			if arena:
				arena.queue_free()
			start_round()
			arena.finished.disconnect(_on_round_finished)
			await _wait(0.6)
			await look.call("map_" + all[i])
	if want.call("areas"):
		for key in Arena.World.LATER:
			var def: Dictionary = Arena.World.LATER[key]
			_to_world(key, "beetle", def.tide, Vector2(0, 330))
			await _wait(1.0)
			await look.call("area_" + key)
		for pair in [["ember", Vector2(0, 200)], ["bloom", Vector2(0, 200)]]:
			if arena != null:
				arena.queue_free()
			_new_run("beetle")
			arena.adv.worlds = [pair[0], "hollows", "yard"]
			arena.adv.stage = 1
			arena.adv.world = {}
			arena.load_area(pair[0], "")
			arena.load_area(pair[0], "", Arena.World.AREAS[pair[0]].sites[8].at + pair[1])
			await _wait(1.0)
			await look.call("area_" + pair[0])
		for key in ["warren", "under"]:
			arena.load_area(key, "", Arena.World.AREAS[key].start)
			await _wait(1.0)
			await look.call("area_" + key)
	if want.call("dens"):
		for key in Arena.World.AREAS:
			if not Arena.World.AREAS[key].has("boss_kind") or key in ["rotheart", "drownedmoon"]:
				continue
			await _in_den(key)
			await _wait(0.8)
			await look.call("den_" + key)
	if want.call("modes"):
		if arena != null:
			arena.queue_free()
		start_practice()
		await _wait(1.0)
		if arena.paused:
			arena.toggle_pause()
		arena.overlay = ""
		await look.call("practice")
	get_tree().quit()


func _later_shots() -> void:
	shots = true
	Game.persist = false
	for view in [["hollows", "heave", Vector2(0, 330)], ["hollows", "boulders", Vector2(0, 250)], ["hollows", "quake", Vector2(0, 300)], ["hollows", "cavein", Vector2(0, 200)],
			["windshelf", "spans", Vector2(-430, 40)], ["windshelf", "ledges", Vector2(-120, 290)], ["windshelf", "court", Vector2(0, 250)], ["windshelf", "stones", Vector2(0, 200)],
			["yard", "pylons", Vector2(0, 90)], ["yard", "yardflats", Vector2(0, 250)], ["yard", "yardcircuit", Vector2(0, 60)], ["yard", "coils", Vector2(0, 230)]]:
		var mid := _to_world(view[0], "beetle", view[1], view[2])
		arena.me.reborn_t = 99.0
		var kind: String = Arena.World.NATIVE[Arena.World.AREAS[view[0]].theme]
		var foe = arena._make_foe(kind)
		arena._place_sleeper(foe, arena.map.safe_spot(mid + view[2] + Vector2(130, 20)), 10.0)
		await get_tree().create_timer(2.6).timeout
		await _shot("later_" + view[1])
	get_tree().quit()


func _boss_shots() -> void:
	shots = true
	Game.persist = false
	for view in [["scorpion", "stuck"], ["scorpion", "crack"], ["pit", "dive"], ["pit", "dazed"], ["pit", "funnel"], ["eyrie", "aim"], ["eyrie", "blow"], ["eyrie", "rest"], ["chamber", "song"], ["chamber", "silent"]]:
		var boss = await _in_den(view[0])
		var m: Dictionary = boss.mind
		arena.me.reborn_t = 99.0
		arena.banner_t = 0.0
		_put(arena.me, Vector2(60, 230))
		_put(boss, Vector2(0, -20) if view[1] != "aim" else Vector2(-300, 60))
		boss.facing = Vector2.DOWN
		boss.look = Vector2.DOWN
		match view[1]:
			"stuck":
				m.mark = Vector2(0, 170)
			"crack":
				m.stage = 3
				arena.map.Cinders.flood(arena.map, Arena.Bosses.SCRIPTS.warden.DRY[2], 0.0)
				m.plan = ["crack"]
				m.t = 0.0
			"aim", "blow":
				m.dir = Vector2.RIGHT if view[1] == "aim" else Vector2.DOWN
			"dive":
				boss.under = true
			"song":
				m.dir = Vector2(0.5, 1).normalized()
				m.left = 1
				m.stage = 2
			"silent":
				for f in arena.map.features:
					if f.t == "pylon":
						f.lit = false
		if view[1] != "crack":
			m.state = view[1]
			m.t = 3.0
		await get_tree().create_timer(0.7 if view[1] != "dive" else 0.4).timeout
		await _shot("boss_%s_%s" % view)
	get_tree().quit()


## The Cinderlands' own sites: the Vent Field, the Broken Bridge and the Ash Drift.
func _cinders_test() -> void:
	var World = Arena.World
	var Cinders = Arena.Maps.Cinders
	var full := true
	for i in 40:
		World.prepare(i)
		for own in World.EMBER_OWN:
			full = full and World.AREAS.ember.sites.filter(func(s): return s.id.begins_with(own)).size() == 1
	_check("every run has all of the Cinderlands' own sites", full)
	var put := func(a, p: Vector2):
		a.pos = p
		a.last_pos = p
		a.placed = false
		a.knock = Vector2.ZERO
		a.burn_t = 0.0
		a.env_acc = 0.0
		a.route_until = 0.0
		a.hp = a.max_hp
	# The Vent Field.
	var mid := _to_cinders("beetle", "vents")
	await _wait(0.3)
	var map = arena.map
	var me = arena.me
	arena.actors = [me]
	arena.world_state().cleared.append_array(range(_ember_camps()).map(func(n): return World.camp_id("ember", n)))
	var safe := true
	var wave: Array = []
	for step in 70:
		map.time = 700.0 + step * 0.1
		safe = safe and not map.burning(mid) and not map.burning(mid + Vector2(170, 170))
		for x in 6:
			if map.burning(mid + Vector2(-425 + x * 170, -85)) and not wave.has(x):
				wave.append(x)
	var first: int = wave.find(0)
	_check("the vents go off column by column, west to east %s" % str(wave), wave.size() == 6 and range(6).all(func(k): return wave[(first + k) % 6] == k))
	_check("the ground between four vents never burns, so the chest is safe", safe)
	# Walk behind the wave, starting as the first column has gone out.
	put.call(me, mid + Vector2(-560, 0))
	me.pos.y = mid.y - 85.0
	map.time = 700.0 + Arena.Maps.VENT_WARN + Arena.Maps.VENT_LIVE
	me.control = "test"
	for i in 400:
		me.move = Vector2.RIGHT * 0.95
		await get_tree().process_frame
		if me.pos.x > mid.x + 540.0:
			break
	_check("walking behind the wave gets you across unburnt (%d of %d)" % [me.hp, me.max_hp], me.pos.x > mid.x + 540.0 and me.hp >= me.max_hp - 0.5)

	# The Broken Bridge.
	mid = _to_cinders("beetle", "bridge")
	await _wait(0.3)
	map = arena.map
	me = arena.me
	me.control = "test"
	var on_isle: Array = arena.actors.filter(func(a): return a.kind == "spitter" and a.pos.distance_to(mid) < 120.0)
	_check("two Bile Bugs hold the island", on_isle.size() == 2)
	arena.actors = [me]
	arena.world_state().cleared.append_array(range(_ember_camps()).map(func(n): return World.camp_id("ember", n)))
	var box: String = World.chests("ember").filter(func(c): return c.id.begins_with("bridge"))[0].id
	arena.world_state().chests.append(box)  # left for last: choosing a part pauses the game
	_check("the river burns, the island and the bridge do not", map.burning(mid + Vector2(300, 0)) and map.burning(mid + Vector2(0, -208)) and not map.burning(mid) and not map.burning(mid + Vector2(0, 208)))
	put.call(me, mid + Vector2(0, 330))
	for i in 200:
		me.move = Vector2.UP
		await get_tree().process_frame
		if me.pos.y < mid.y + 60.0:
			break
	_check("keep walking and the south bridge holds (%d of %d)" % [me.hp, me.max_hp], me.pos.distance_to(mid) < 70.0 and me.hp >= me.max_hp - 0.5)
	me.move = Vector2.ZERO
	await _wait(1.0)
	_check("the slabs have sunk behind you", map.burning(mid + Vector2(0, 208)) and me.hp >= me.max_hp - 0.5)
	await _wait(Cinders.SUNK + 0.6)
	_check("and come back", not map.burning(mid + Vector2(0, 208)))
	put.call(me, mid + Vector2(0, 208))
	await _wait(2.6)
	_check("stand still on one and you burn (%d of %d)" % [me.hp, me.max_hp], me.hp < me.max_hp - 10.0)
	await _wait(Cinders.SUNK)
	put.call(me, mid)
	me.max_hp = 400.0
	me.hp = 400.0
	for i in 200:
		me.move = Vector2.UP
		await get_tree().process_frame
		if me.pos.y < mid.y - 330.0:
			break
	_check("the gap in the north bridge can be run at a price (%d of 400)" % me.hp, me.pos.y < mid.y - 330.0 and me.hp < 399.0 and me.hp > 360.0)
	arena.world_state().chests.erase(box)
	put.call(me, mid + Vector2(0, 20))
	me.move = Vector2.ZERO
	await _wait(0.3)
	_check("its chest gives an ember", arena.world_state().petals == 1)

	# The Ash Drift.
	mid = _to_cinders("beetle", "ash", Vector2(-640, 60))
	await _wait(0.4)
	map = arena.map
	me = arena.me
	me.control = "test"
	var ticks: Array = arena.actors.filter(func(a): return a.kind == "imp" and Cinders.in_drift(map, a.pos))
	_check("twelve Ticks lie buried in the ash (%d, %d buried)" % [ticks.size(), ticks.filter(func(a): return a.buried).size()], ticks.size() == 12 and ticks.all(func(a): return a.buried and not a.awake))
	var lies := {}
	for i in 12:
		World.prepare(i)
		var at: Vector2 = World.AREAS.ember.sites.filter(func(s): return s.id.begins_with("ash"))[0].at
		var id: String = World.AREAS.ember.sites.filter(func(s): return s.id.begins_with("ash"))[0].id
		lies[str(World.AREAS.ember.camps.filter(func(c): return c[3] == id).map(func(c): return (Vector2(c[0], c[1]) - at).round()))] = true
	World.prepare(int(arena.adv.seed))
	_check("which drifts they are in differs (%d ways in 12 runs)" % lies.size(), lies.size() >= 8)
	arena.actors = arena.actors.filter(func(a): return a == me or ticks.has(a))
	me.reborn_t = 99.0
	put.call(me, mid + Vector2(-250, 0))
	await _wait(0.5)
	var centre: Array = ticks.filter(func(a): return a.home.distance_to(mid) < 140.0)
	_check("from 190 away they stay under", centre.size() == 4 and centre.all(func(a): return a.buried))
	put.call(me, mid + Vector2(-110, 0))
	await _wait(0.3)
	_check("come close and they burst out together", centre.all(func(a): return a.awake and not a.buried))
	arena.banner = ""
	arena.banner_t = 0.0
	put.call(me, mid)
	await _wait(0.2)
	_check("the chest hints at the rest of them", arena.banner.contains("under the ash"))
	_check("the other drifts stay quiet", ticks.filter(func(a): return a.buried).size() == 8)
	arena.actors = [me]
	arena.world_state().cleared.append_array(range(_ember_camps()).map(func(n): return World.camp_id("ember", n)))
	arena.world_state().chests.append_array(World.chests("ember").map(func(c): return c.id))
	var pace: Array = []
	for ash in [true, false]:
		put.call(me, mid + (Vector2(-100, 0) if ash else Vector2(-250, 60)))
		await _wait(0.1)
		var from: Vector2 = me.pos
		for i in 15:
			me.move = Vector2.RIGHT if ash else Vector2.LEFT
			await get_tree().process_frame
		pace.append(me.pos.distance_to(from))
		me.move = Vector2.ZERO
	_check("ash slows you (%d against %d)" % [pace[0], pace[1]], pace[0] < pace[1] * 0.85 and pace[0] > pace[1] * 0.5)


## scripts/run_hidden.ps1 -Test cindershots   the Cinderlands' own sites.
func _cinder_shots() -> void:
	shots = true
	Game.persist = false
	for view in [["vents", Vector2(-120, 330)], ["bridge", Vector2(0, 330)], ["ash", Vector2(-190, -20)]]:
		_to_cinders("beetle", view[0], view[1])
		arena.me.reborn_t = 99.0
		await get_tree().create_timer(1.6).timeout
		await _shot("cinders_" + view[0])
		if view[0] == "bridge":
			arena.me.pos.y -= 120.0
			await get_tree().create_timer(0.5).timeout
			arena.me.pos.y -= 190.0
			await get_tree().create_timer(0.6).timeout
			await _shot("cinders_bridge2")
		if view[0] == "ash":
			arena.me.pos.x += 60.0
			await get_tree().create_timer(0.5).timeout
			await _shot("cinders_ash2")
	get_tree().quit()


## The Lava Tide and the Ember Moth.
func _tide_test() -> void:
	var mid := _to_tide("beetle")
	await _wait(0.3)
	var Tide = Arena.Maps.Tide
	var map = arena.map
	var me = arena.me
	var f: Dictionary = map.features.filter(func(g): return g.t == "tide")[0]
	var at_cycle := func(cyc: float): map.time = 400.0 + cyc - f.phase
	var put := func(a, p: Vector2):
		a.pos = p
		a.last_pos = p
		a.placed = false
		a.knock = Vector2.ZERO
		a.route_until = 0.0
		a.burn_t = 0.0
		a.env_acc = 0.0
		a.hp = a.max_hp
	var isle: Vector2 = mid + Vector2(-295, 5)
	var low: Vector2 = mid + Vector2(-80, 180)
	var camped: Array = arena.actors.filter(func(a): return a.team == 1 and a.pos.distance_to(mid) < 700.0)
	_check("its camps (%d foes) all sleep where the lava never comes" % camped.size(), camped.size() == 7 and camped.all(func(a): return map.height(a.pos) >= Tide.DRY or a.pos.distance_to(mid) > f.r))
	at_cycle.call(Tide.WARN + Tide.RISE + 1.0)
	_check("at high tide the basin burns, but not its islands or the rim", map.burning(mid) and map.burning(low) and not map.burning(isle) and not map.burning(mid + Vector2(0, f.r + 5.0)))
	_check("the foot of a ramp floods and its top does not", map.burning(mid + Vector2(-110, 5)) and not map.burning(mid + Vector2(-200, 5)))
	at_cycle.call(Tide.WARN + Tide.RISE * 0.5)
	_check("it fills from the middle outwards", map.burning(mid + Vector2(0, 150)) and not map.burning(mid + Vector2(0, 300)))
	at_cycle.call(Tide.WARN + Tide.RISE + Tide.HIGH + Tide.DRAIN + 1.0)
	_check("and then it is dry", not map.burning(mid))
	arena.actors = [me]
	arena.world_state().cleared.append_array(range(_ember_camps()).map(func(n): return Arena.World.camp_id("ember", n)))
	arena.banner = ""
	put.call(me, mid + Vector2(0, 400))
	at_cycle.call(-0.05)
	await _wait(0.2)
	_check("it is announced", arena.banner.contains("rising"))
	for spot in [[low, true], [isle, false]]:
		at_cycle.call(Tide.WARN + Tide.RISE + 0.5)
		put.call(me, spot[0])
		await _wait(1.5)
		_check("standing %s through it %s (%d of %d)" % ["in the basin" if spot[1] else "on an island", "hurts" if spot[1] else "is safe", me.hp, me.max_hp], (me.hp < me.max_hp - 15.0) == spot[1])
	# A computer player caught anywhere in the basin gets out in time.
	me.control = "ai"
	var hurt := 0
	var tried := 0
	for i in 14:
		var from: Vector2 = mid + Vector2.from_angle(i * 2.4) * (30.0 + i * 28.0)
		if map.height(from) != 0.0:
			continue
		tried += 1
		at_cycle.call(0.0)
		put.call(me, from)
		await _wait(Tide.WARN + Tide.RISE + 1.0)
		if me.hp < me.max_hp - 1.0:
			hurt += 1
			print("  hurt from %s, now at %s" % [from - mid, (me.pos - mid).round()])
	_check("a computer player leaves the basin in time (%d of %d starts)" % [tried - hurt, tried], hurt == 0 and tried > 6)
	me.control = "local"
	# Foes that are slow off the mark are caught.
	put.call(me, mid + Vector2(0, 520))
	var stag = arena._make_foe("brute")
	arena._place_sleeper(stag, mid + Vector2(0, 60), 400.0)
	arena.wake(stag)
	at_cycle.call(Tide.WARN + 0.2)
	me.reborn_t = 99.0
	for i in 110:
		stag.pos = stag.pos if stag.pos.distance_to(mid) < 300.0 else mid + Vector2(0, 290)
		await _wait(0.1)
		if not stag.alive:
			break
	_check("a foe that stays in the basin dies in the lava", not stag.alive)
	# The Ember Moth.
	arena.actors = [me]
	arena.zones.clear()
	at_cycle.call(Tide.WARN + Tide.RISE + 0.5)
	var moth = arena._make_foe("emoth")
	arena._place_sleeper(moth, mid + Vector2(0, 250), 400.0)
	arena.wake(moth)
	moth.attack_t = 99.0
	await _wait(2.5)
	_check("the Ember Moth flies over lava unhurt", moth.alive and moth.hp == moth.max_hp)
	at_cycle.call(Tide.WARN + Tide.RISE + Tide.HIGH + Tide.DRAIN)
	var pit: Dictionary = map.everything.filter(func(g): return g.t == "pit")[0]
	put.call(me, map.safe_spot(pit.box.get_center() + Vector2(0, 220)))  # strays far from you are cleared away
	put.call(moth, pit.box.get_center())
	moth.knock = Vector2(500, 0)
	await _wait(0.2)
	_check("no pit can swallow it", moth.alive and moth.hp == moth.max_hp)
	put.call(me, mid + Vector2(0, 600))
	me.reborn_t = 0.0
	moth.home = mid + Vector2(0, 380)  # or it would fly home from that far pit
	moth.going_home = false
	arena.wake(moth)
	put.call(moth, mid + Vector2(0, 380))
	moth.attack_t = 0.0
	var dusty := 0
	for i in 30:
		await _wait(0.1)
		dusty = maxi(dusty, arena.zones.filter(func(z): return z.kind == "dust").size())
	_check("it swoops over you and shakes out burning dust (%d patches, %d of %d health)" % [dusty, me.hp, me.max_hp], dusty >= 5 and me.hp < me.max_hp - 1.0)
	arena.zones.clear()
	arena.shed_dust(moth)
	put.call(me, arena.zones[0].pos)
	await _wait(0.4)
	_check("the dust gives you a moment before it burns", me.burn_t <= 0.0)
	put.call(me, mid + Vector2(0, 600))
	me.reborn_t = 0.0
	put.call(moth, me.pos + Vector2(30, 0))
	moth.awake = true
	arena.hit(moth, 500.0, Vector2.ZERO, me)
	_check("and it dies like any other bug", not moth.alive)
	for chest in Arena.World.chests("ember"):
		if chest.id.begins_with("tide"):
			put.call(me, chest.at)
	at_cycle.call(Tide.WARN + Tide.RISE + Tide.HIGH + Tide.DRAIN + 1.0)
	var shells: int = int(arena.adv.shells)
	await _wait(0.3)
	_check("with its camps beaten, the chest gives an ember and a spare shell", arena.world_state().petals == 1 and int(arena.adv.shells) == shells + 1)


func _ember_camps() -> int:
	return Arena.World.AREAS.ember.camps.size()


## scripts/run_hidden.ps1 -Test tideshots   the Lava Tide at each stage, and Ember Moths.
func _tide_shots() -> void:
	shots = true
	Game.persist = false
	var mid := _to_tide("beetle")
	await get_tree().create_timer(0.5).timeout
	var me = arena.me
	var map = arena.map
	var Tide = Arena.Maps.Tide
	me.reborn_t = 99.0
	arena.load_area("ember", "", mid + Vector2(0, 330))
	map = arena.map
	me.pos = mid + Vector2(-295, 40)
	var f: Dictionary = map.features.filter(func(g): return g.t == "tide")[0]
	arena.actors = arena.actors.filter(func(a): return a.team == 0 or a.kind != "spitter")
	for stage in [["dry", -8.0], ["warn", Tide.WARN * 0.6], ["rising", Tide.WARN + 1.2], ["high", Tide.WARN + Tide.RISE + 2.0]]:
		map.time = 400.0 + stage[1] - f.phase
		me.pos = mid + Vector2(-250, 40)
		await get_tree().create_timer(0.35).timeout
		await _shot("tide_" + stage[0])
	arena.actors = [me]
	map.time = 400.0 - 12.0 - f.phase
	me.pos = mid + Vector2(0, 700)
	for k in 3:
		var moth = arena._make_foe("emoth")
		arena._place_sleeper(moth, me.pos + Vector2(-230 + k * 200, -170 - 40 * (k % 2)), 400.0)
		arena.wake(moth)
		moth.attack_t = [0.0, 0.6, 9.0][k]
	await get_tree().create_timer(1.35).timeout
	await _shot("tide_moths")
	get_tree().quit()


func _stack_test() -> void:
	Game.persist = false
	_new_run("beetle")
	arena.set_process(false)
	var adv: Dictionary = arena.adv
	var twist = Arena.Twist
	var total := 0
	var sound := true
	var layouts := true
	for seed_value in 12:
		Arena.World.prepare(seed_value)
		for key in ["bloom"]+Run.WORLDS:
			var def: Dictionary = Arena.World.AREAS[key]
			layouts = layouts and def.elites.size()==3 and def.spots.filter(func(s): return s.kind=="shrine").size()==1
	_check("a shrine and three elites in each of 132 worlds",layouts)
	Arena.World.prepare(adv.seed)
	var shrine: Dictionary = Arena.World.AREAS.bloom.spots.filter(func(s): return s.kind=="shrine")[0]
	arena.me.pos = shrine.at
	arena._visit_one()
	arena._visit_one()
	_check("shrine grants one reward",adv.get("prizes",[]).size()==1 and arena.world_state().used.has(shrine.id))
	if arena.paused:
		arena.toggle_pause()
	adv.jelly = 2
	Run.trade(arena,"twist",arena.me.pos)
	_check("a twist costs two jelly and no health",adv.jelly==0 and adv.body.toll==0 and adv.prizes.size()==2)
	var bonus: Array = twist.offers(adv)
	_check("bonus twist does not advance the run",Run.choose(arena,bonus[0],false) and adv.stage==1 and adv.prizes.size()==1 and not arena.leaving)
	adv.prizes.clear()
	arena.load_area("den","",Vector2(0,400))
	for el in Data.ELEMENT_ORDER:
		adv.kits[0] = Data.kit(el)
		adv.stage = 2
		adv.twists = ["","","","","","",""]
		adv.cocoon = []
		for i in 21:
			var cards: Array = twist.offers(adv,true)
			if cards.size()!=mini(3,21-i) or twist.best(cards)<mini(1,twist.best(twist.eligible(adv))):
				sound = false
				break
			adv.jelly = 2
			if i<18:
				var floor_tier: int = twist.best(cards)
				sound = sound and twist.reroll(adv) and adv.jelly==1 and twist.best(adv.cocoon)>=floor_tier and adv.cocoon.any(func(o):return not o in cards)
			var selected: Array = adv.cocoon[0]
			if twist.take(adv,selected):
				total += 1
			sound = sound and not twist.take(adv,selected)
		Run.apply(arena)
		for slot in Data.SLOTS:
			var keys: PackedStringArray = twist.stack(adv.twists[slot])
			sound = sound and keys.size()==3 and Run.swaps(adv,slot).is_empty()
			arena.me.cds[slot] = 0
			arena._cast(arena.me,slot,arena.me.pos+Vector2.RIGHT*130)
			twist.tick(arena,arena.me,2.0)
			arena._update_shots(0.03)
			arena._update_zones(0.03)
		_check(el+" full stacks",twist.eligible(adv).is_empty())
	_check("231 choices, guaranteed rarity, rerolls and locks",total==231 and sound)
	adv.twists = ["","","","","","",""]
	adv.stage = 1
	adv.cocoon = []
	var cards: Array = twist.offers(adv,true)
	_check("no first-world legendary",twist.eligible(adv).all(func(o): return twist.rank(o[1])<2))
	var first: bool = Run.choose(arena,cards[0],true)
	_check("first boss pick stays",not first and adv.stage==1 and Run.remaining(adv)==1)
	var copy: Dictionary = JSON.parse_string(JSON.stringify(adv))
	Run.fix(copy)
	_check("saving after first pick keeps the count",Run.remaining(copy)==1 and copy.twists==adv.twists)
	var next: Array = twist.offers(adv,true)
	_check("second boss pick advances",Run.choose(arena,next[0],true) and adv.stage==2)
	get_tree().quit()


## Every twist: what it is offered for, and what it does.
func _twist_test() -> void:
	_new_run("beetle")
	await _wait(0.2)
	var Twist = Arena.Twist
	var adv: Dictionary = arena.adv
	var got: Array = Twist.offers(adv).duplicate()
	_check("world one offers only Common and Rare", got.size() == 2 and Twist.best(got)==1 and got.all(func(o): return o[0] == 0 and Twist.fits(o[1], adv.kits[0][0])))
	_check("and looking again changes nothing", Twist.offers(adv) == got)
	var fine := true
	var seen := {}
	adv.stage = 2
	for i in 300:
		for slot in Data.SLOTS:
			adv.kits[0][slot] = Data.kit(Data.ELEMENTS.keys().pick_random())[slot]
		adv.cocoon = []
		var three: Array = Twist.offers(adv)
		var slots := {}
		for o in three:
			seen[o[1]] = true
			slots[o[0]] = true
			fine = fine and Twist.fits(o[1], adv.kits[0][o[0]])
		fine = fine and three.size() == 3 and slots.size() == 3
	_check("with a full body, three different abilities every time", fine)
	adv.cocoon = []
	# An open floor with foes that stand still.
	arena.load_area("den", "", Vector2(0, 480))
	arena.map.features.clear()
	var me = arena.me
	var stage := func(id: String, twist: String, spots: Array) -> Array:
		var slot: int = Data.ABILITIES[id].slot
		arena.actors = [me]
		arena.boss_ref = null
		arena.shots.clear()
		arena.zones.clear()
		me.twists = ["", "", "", "", "", "", ""]
		me.spells[slot] = id
		me.twists[slot] = twist
		me.echoes = []
		me.again_t = 0.0
		me.cds[slot] = 0.0
		me.pos = Vector2(-300, 0)
		me.knock = Vector2.ZERO
		me.facing = Vector2.RIGHT
		me.hp = me.max_hp
		var out: Array = []
		for at in spots:
			var foe = arena._make_foe("dummy") if Data.FOES.has("dummy") else arena._make_foe("mound")
			foe.hp = 10000.0
			arena._place_sleeper(foe, me.pos + at, 10.0)
			foe.awake = true
			foe.home = foe.pos
			foe.kind = "dummy"
			out.append(foe)
		return out
	var use := func(slot: int): arena._cast(me, slot, me.pos + me.facing * 100.0)  # past the cast time: hazardtest covers that
	var hurt := func(foe) -> float: return foe.max_hp - foe.hp
	var foes: Array = stage.call("dung_pellet", "split", [Vector2(200, 0)])
	use.call(0)
	await _wait(0.08)
	_check("splitting: three shots, the side ones weaker", arena.shots.size() == 3 and arena.shots[1].hi < arena.shots[0].hi * 0.6)
	foes = stage.call("dung_pellet", "bounce", [Vector2(150, 0), Vector2(200, 170)])
	use.call(0)
	await _wait(1.5)
	_check("bouncing: the second foe is hit too (%.0f, %.0f)" % [hurt.call(foes[0]), hurt.call(foes[1])], hurt.call(foes[0]) > 0.0 and hurt.call(foes[1]) > 0.0 and arena.shots.is_empty())
	foes = stage.call("scythe_flick", "", [Vector2(150, 0)])
	use.call(0)
	await _wait(2.5)
	var plain: float = hurt.call(foes[0])
	foes = stage.call("scythe_flick", "return", [Vector2(150, 0)])
	use.call(0)
	await _wait(2.5)
	_check("returning: a piercing shot hits again on its way back (%.0f against %.0f)" % [hurt.call(foes[0]), plain], hurt.call(foes[0]) > plain * 1.2 and arena.shots.is_empty())
	foes = stage.call("dung_pellet", "return", [])
	use.call(0)
	await _wait(0.1)
	var gone_out: bool = arena.shots.size() == 1
	await _wait(4.0)
	_check("and a shot that meets nobody comes home", gone_out and arena.shots.is_empty())
	foes = stage.call("shell_bash", "", [Vector2(45, 0), Vector2(-45, 0)])
	use.call(2)
	await _wait(0.5)
	var behind: float = hurt.call(foes[1])
	plain = hurt.call(foes[0])
	foes = stage.call("shell_bash", "round", [Vector2(45, 0), Vector2(-45, 0)])
	use.call(2)
	await _wait(0.5)
	_check("sweeping: the foe behind you is hit too", behind == 0.0 and hurt.call(foes[1]) > 0.0)
	foes = stage.call("shell_bash", "twice", [Vector2(45, 0)])
	use.call(2)
	await _wait(0.1)
	var one: float = hurt.call(foes[0])
	await _wait(0.5)
	_check("twofold: a second blow lands (%.0f, then %.0f)" % [one, hurt.call(foes[0]) - one], one > 0.0 and hurt.call(foes[0]) > one * 1.3)
	stage.call("roll", "double", [])
	use.call(3)
	await _wait(0.6)
	var ready: bool = me.cds[3] <= 0.0
	use.call(3)
	await _wait(0.2)
	_check("doubled: ready again at once, then a full recharge (%.1f s)" % me.cds[3], ready and me.cds[3] > arena.cooldown("roll") - 0.5)
	stage.call("roll", "double", [])
	use.call(3)
	await _wait(3.0)
	_check("and left unused, the recharge runs on from the first (%.1f s)" % me.cds[3], me.cds[3] > 0.0 and me.cds[3] <= arena.cooldown("roll") - 2.5)
	foes = stage.call("roll", "burst", [Vector2(-60, 0)])
	use.call(3)
	await _wait(0.7)
	_check("bursting: the place you left goes off", hurt.call(foes[0]) > 0.0)
	var reach: float = Data.ABILITIES.wing_flare.range
	foes = stage.call("wing_flare", "pull", [Vector2(reach * 1.2, 0)])
	foes[0].resist = 0.0
	use.call(4)
	await _wait(1.5)
	_check("gathering: a foe beyond its usual reach is dragged in (%.0f from %.0f)" % [foes[0].pos.distance_to(me.pos), reach * 1.2], hurt.call(foes[0]) > 0.0 and foes[0].pos.distance_to(me.pos) < reach * 0.7)
	for id in ["wing_flare", "titan_slam", "silk_cocoon", "lethal_dose"]:
		foes = stage.call(id, "echo", [Vector2(60, 0)])
		foes[0].resist = 1.0
		use.call(Data.ABILITIES[id].slot)
		await _wait(0.2)
		one = hurt.call(foes[0])
		foes[0].venom = 0.0
		await _wait(0.9)
		_check("echoing: %s goes off twice" % Data.ABILITIES[id].name, one > 0.0 and hurt.call(foes[0]) > one * 1.2)
	for id in ["hard_elytra", "raised_scythes", "curl_up", "ant_ring", "raised_claws", "wing_blur"]:
		if not Data.ABILITIES.has(id):
			_check("no such defensive: " + id, false)
			continue
		foes = stage.call(id, "rupture", [Vector2(80, 0)])
		use.call(6)
		await _wait(0.3)
		one = hurt.call(foes[0])
		for i in 60:
			await _wait(0.2)
			if hurt.call(foes[0]) > one:
				break
		_check("rupturing: %s bursts when it ends" % Data.ABILITIES[id].name, one == 0.0 and hurt.call(foes[0]) > 0.0 and me.rupture == 0.0)
	# A part changed at the Molting Stone keeps its twist only if it fits.
	adv.kits[0][4] = "wing_flare"
	adv.twists[4] = "echo"
	Run.swap(arena, 4, "ion_burst")
	var kept: bool = adv.twists[4] == "echo"
	Run.swap(arena, 4, "leaf_mimic")
	_check("twisted parts cannot be swapped", kept and adv.kits[0][4]=="wing_flare" and Run.swaps(adv,4).is_empty())
	# Foes asleep are not woken by a bounce.
	foes = stage.call("dung_pellet", "bounce", [Vector2(150, 0), Vector2(200, 170)])
	foes[1].awake = false
	use.call(0)
	await _wait(1.5)
	_check("a bounce never goes to a sleeper", hurt.call(foes[1]) == 0.0)


## What you might have by the time three petals are won: five parts, five molts, a spare shell.
func _ready_for_boss(el: String) -> void:
	_new_run(el)
	var adv: Dictionary = arena.adv
	var slots := [1, 2, 3, 4, 6]
	slots.shuffle()
	for slot in slots.slice(0, 4):
		adv.kits[0][slot] = Data.kit(Run.unlocked().pick_random())[slot]
	adv.points = 5
	adv.level = 6
	for i in 5:
		Run.grow(arena, Run.molt_parts(adv).pick_random())
	arena.me.hp = arena.me.max_hp


## godot --headless --fixed-fps 30 --path game -- --orchidfights 4 beetle   the computer fights her
## (add "scorpion", "pit", "eyrie" or "chamber" for another world's boss instead).
func _orchid_fights() -> void:
	Game.persist = false
	autotest = true
	var runs := 4
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.is_valid_int():
			runs = int(a)
	for el in Data.STARTERS:
		if Data.STARTERS.any(func(one): return args.has(one)) and not args.has(el):
			continue
		var won := 0
		var shells := 0
		for i in runs:
			_ready_for_boss(el)
			arena.finished.disconnect(_on_adventure_finished)
			var den := "den"
			for other in ["scorpion", "pit", "eyrie", "chamber", "court_den", "cay", "moonlake"]:
				if args.has(other):
					den = other
			if den != "den":
				arena.adv.worlds = ["bloom", Arena.World.AREAS[den].out[0], "ember"]
				# As you would come to it: another world of molts and a twist.
				arena.adv.points = 6
				for n in 6:
					Run.grow(arena, Run.molt_parts(arena.adv).pick_random())
				var pick: Array = Arena.Twist.offers(arena.adv).pick_random()
				Run.emerge(arena, int(pick[0]), pick[1])
				arena.leaving = false
				arena.me.hp = arena.me.max_hp
			arena.load_area(den, "", Vector2(0, 480))
			var boss = arena.boss_ref
			arena.wake(boss)
			var start: float = arena.time
			var stages := [0.0, 0.0, 0.0]
			var caught := 0
			var found := 0
			var was := ""
			var last: float = arena.me.hp
			var by := {}  # what cost you health: the boss's mood at the time, or the ground
			while arena.time - start < 300.0 and arena.me.alive and boss.alive and arena.area == den:
				await get_tree().process_frame
				stages[int(boss.mind.get("stage", 1)) - 1] += 1.0 / 30.0
				if arena.me.hp < last - 0.01:
					var why: String = "lava" if arena.map.burning(arena.me.pos) or arena.me.burn_t > 0.0 else boss.mind.get("state", "")
					by[why] = int(by.get(why, 0) + (last - arena.me.hp) * 10.0)
				last = arena.me.hp
				if boss.mind.get("state", "") != was:
					was = boss.mind.state
					caught += 1 if was in ["held", "dazed", "stuck", "rest", "silent"] else 0
					found += 1 if was == "open" else 0
			var did: bool = not boss.alive
			won += 1 if did else 0
			shells += int(arena.adv.shells)
			print("  %s %d: %s after %.0f s (stages %.0f, %.0f, %.0f), boss %d%%, you %d%%, shells %d, found %d, caught %d, parts %s" % [el, i + 1, "won" if did else ("lost" if arena.area == den else "walked out"), arena.time - start,
				stages[0], stages[1], stages[2], 100.0 * boss.hp / boss.max_hp, 100.0 * arena.me.hp / arena.me.max_hp, int(arena.adv.shells), found, caught, ", ".join(arena.me.spells.filter(func(s): return s != ""))])
			for why in by:
				by[why] = int(by[why] / 10.0)
			print("    of %d health, lost to %s" % [arena.me.max_hp, by])
			arena.queue_free()
			await get_tree().process_frame
		print("ORCHID %s won %d of %d, spare shell kept %d" % [Data.BUGS[el], won, runs, shells])
	get_tree().quit()


## scripts/run_hidden.ps1 -Test cocoonshots   the cocoon, its screen, a twisted bug and the Cinderlands.
func _cocoon_shots() -> void:
	shots = true
	Game.persist = false
	_new_run("beetle")
	arena.adv.kits[0] = ["dung_pellet", "crescent_cut", "horn_toss", "roll", "wing_flare", "", "raised_scythes"]
	Run.apply(arena)
	await get_tree().create_timer(0.5).timeout
	arena.load_area("den", "", Vector2(0, 100))
	var me = arena.me
	arena.dot(arena.boss_ref, 100000.0, Color.WHITE)
	arena.adv.points = 0
	await get_tree().create_timer(1.6).timeout
	await _shot("cocoon_den")
	arena.adv.jelly = 2
	me.pos = Vector2(0, -110)
	await get_tree().create_timer(2.4).timeout
	await _shot("cocoon_choose")
	arena.pause_layer.get_child(0)._reroll()
	await _wait(2.3)
	arena.pause_layer.get_child(0)._choose(0)
	await _wait(3.6)
	await _shot("cocoon_second")
	arena.pause_layer.get_child(0)._choose(1)
	await get_tree().create_timer(0.45).timeout
	await _shot("cocoon_out")
	await get_tree().create_timer(2.0).timeout
	await _shot("cinder_start")
	arena.adv.twists = ["split+bounce+return", "return", "twice", "double", "echo", "", "rupture"]
	Run.apply(arena)
	arena.load_area("ember", "", Vector2(-850, 560))
	me.reborn_t = 60.0
	await get_tree().create_timer(0.8).timeout
	me.casts.append([0, me.pos + Vector2(100, 0)])
	await get_tree().create_timer(0.35).timeout
	await _shot("cinder_pass")
	arena.load_area("ember", "", Vector2(700, -100))
	await get_tree().create_timer(0.8).timeout
	arena.toggle_pause()
	await get_tree().create_timer(0.3).timeout
	await _shot("cinder_menu")
	get_tree().quit()


## scripts/run_hidden.ps1 -Test orchidshots   the Orchid Mantis in each stage.
func _orchid_shots() -> void:
	shots = true
	Game.persist = false
	_ready_for_boss("beetle")
	await get_tree().create_timer(0.5).timeout
	arena.load_area("den", "", Vector2(0, 480))
	var me = arena.me
	var boss = arena.boss_ref
	me.pos = Vector2(0, 170)
	me.reborn_t = 0.0
	await get_tree().create_timer(2.8).timeout
	await _shot("orchid_hide")
	boss.pos = Vector2(-60, -120)
	boss.mind.spot = boss.pos
	arena.hit(boss, 10.0, Vector2.ZERO, me)
	await get_tree().create_timer(0.5).timeout
	await _shot("orchid_found")
	boss.hp = boss.max_hp * 0.6
	boss.mind.state = "hunt"
	boss.mind.t = 9.0
	await get_tree().create_timer(1.0).timeout
	boss.mind.state = "aim"
	boss.mind.t = 1.0
	boss.pos = Vector2(-300, 100)
	boss.mind.dir = Vector2(1, -0.1).normalized()
	me.pos = Vector2(60, 170)
	await get_tree().create_timer(0.4).timeout
	await _shot("orchid_aim")
	await get_tree().create_timer(0.9).timeout
	await _shot("orchid_caught")
	boss.hp = boss.max_hp * 0.2
	boss.mind.state = "hunt"
	boss.mind.t = 9.0
	await get_tree().create_timer(1.0).timeout
	me.hp = me.max_hp
	boss.mind.state = "burst"
	boss.mind.t = 0.1
	await get_tree().create_timer(0.6).timeout
	await _shot("orchid_frenzy")
	get_tree().quit()


## The hungry garden: what each plant does to you and to a foe, and feeding the great flower.
func _garden_test() -> void:
	var World = Arena.World
	_new_run("earth")
	await _wait(0.2)
	var flower: Dictionary = World.AREAS.bloom.spots.filter(func(s): return s.kind == "flower")[0]
	World.AREAS.bloom.camps = []
	_to_meadow(flower.at + Vector2(0, 400))
	await _wait(0.2)
	var me = arena.me
	var w: Dictionary = arena.world_state()
	var plant := func(kind: String, n: int = 0) -> Dictionary:
		return arena.map.features.filter(func(f): return f.t == kind and f.p.distance_to(flower.at) < 700.0)[n]
	var put := func(at: Vector2):
		me.pos = at
		me.last_pos = at
		me.placed = false
		me.knock = Vector2.ZERO
		me.root_t = 0.0
		me.hp = me.max_hp
	var foe_at := func(kind: String, at: Vector2):
		arena.actors = [me]
		var foe = arena._make_foe(kind)
		arena._place_sleeper(foe, at, 0.0)
		foe.camp = "test"
		return foe
	var fresh := func(f: Dictionary):
		for key in ["open", "snap", "held"]:
			f.erase(key)
		f.wait = 0.0
	# The flytrap.
	var trap: Dictionary = plant.call("flytrap")
	arena.scent_t = 99.0
	put.call(trap.p)
	await _wait(0.85)
	_check("a flytrap bites and holds you (%d of %d)" % [me.hp, me.max_hp], me.hp < me.max_hp * 0.9 and me.root_t > 0.0)
	put.call(flower.at + Vector2(0, 400))
	fresh.call(trap)
	put.call(trap.p + Vector2(-90, 0))
	arena.stick_vec = Vector2.RIGHT
	me.facing = Vector2.RIGHT
	await _wait(1.6)
	arena.stick_vec = Vector2.ZERO
	_check("the slowest bug can walk straight across in time", me.hp == me.max_hp and me.pos.x > trap.p.x + trap.r)
	put.call(flower.at + Vector2(0, 400))
	fresh.call(trap)
	var foe = foe_at.call("brute", trap.p)
	await _wait(0.7)
	_check("a sleeping foe does not set it off", foe.hp == foe.max_hp)
	foe.awake = true
	await _wait(0.8)
	_check("a waking one is bitten and held", foe.hp < foe.max_hp and foe.stun_t > 0.0 and int(w.fed) == 0)
	arena.dot(foe, 1000.0, Color.WHITE)
	_check("finishing it in the jaws feeds the flower", int(w.fed) == 1)
	# Leading ticks across it, which is what the garden is for.
	var caught := 0
	w.fed = -99  # not counted, or the flower would open here
	for n in 6:
		var way := Vector2.from_angle(TAU * n / 6.0)
		fresh.call(trap)
		foe = foe_at.call("imp", trap.p - way * 190.0)
		foe.awake = true
		put.call(trap.p - way * 100.0)
		me.facing = way
		me.reborn_t = 0.0
		arena.stick_vec = way
		await _wait(2.2)
		arena.stick_vec = Vector2.ZERO
		caught += 0 if foe.alive else 1
	w.fed = 1
	_check("leading a tick over it works %d times in 6" % caught, caught >= 4)
	# The sundew.
	var dew: Dictionary = plant.call("sundew")
	put.call(dew.p)
	await _wait(0.1)
	_check("a sundew slows you", me.slow_t > 0.0)
	put.call(dew.p + Vector2(dew.r + 90.0, 0))
	me.facing = Vector2.LEFT
	me.cds[0] = 0.0
	foe = foe_at.call("brute", dew.p + Vector2(-dew.r - 60.0, 0))
	arena._cast(me, 0, me.pos + Vector2.LEFT * 100.0)
	await _wait(1.0)
	_check("it catches a shot that flies in", foe.hp == foe.max_hp and arena.shots.is_empty())
	foe = foe_at.call("brute", dew.p + Vector2(-dew.r - 60.0, 0))
	put.call(dew.p)
	me.facing = Vector2.LEFT
	me.cds[0] = 0.0
	arena._cast(me, 0, me.pos + Vector2.LEFT * 100.0)
	await _wait(0.7)
	_check("but not one fired from inside it", foe.hp < foe.max_hp)
	# The pitcher.
	var cup: Dictionary = plant.call("pitcher")
	foe = foe_at.call("imp", cup.p + Vector2(cup.r + 70.0, 0))
	put.call(cup.p + Vector2(cup.r + 190.0, 0))
	foe.awake = true
	arena.hit(foe, 1.0, Vector2.LEFT * 750.0, me)
	await _wait(0.8)
	_check("a foe shoved into a pitcher is gone, and that feeds the flower", not foe.alive and int(w.fed) == 2)
	await _wait(2.0)
	put.call(cup.p)
	await _wait(0.3)
	_check("you are spat out hurt", me.hp < me.max_hp * 0.95 and me.pos.distance_to(cup.p) > cup.r + 40.0)
	arena.actors = [me]
	foe = foe_at.call("imp", cup.p + Vector2(170, 0))
	foe.awake = true
	put.call(cup.p + Vector2(-170, 0))
	me.reborn_t = 9.0
	await _wait(4.0)
	_check("a chasing tick goes round the pitcher", foe.alive and int(w.fed) == 2)
	me.reborn_t = 0.0
	# With nobody left, more come; the third meal opens the flower.
	arena.actors = [me]
	arena.scent_t = 0.5
	put.call(flower.at + Vector2(0, 130))
	await _wait(1.0)
	var drawn: Array = arena.actors.filter(func(a): return a.bred)
	_check("the scent draws more ticks when none are left", drawn.size() == 2)
	fresh.call(trap)
	var before: int = int(w.petals)
	var xp: int = int(arena.adv.xp)
	drawn[0].pos = trap.p + (trap.p - me.pos).normalized() * 45.0  # it runs at you, over the trap
	drawn[0].knock = Vector2.ZERO
	me.reborn_t = 9.0
	await _wait(0.8)
	_check("the third meal opens it: a petal and parts", w.used.has(flower.id) and int(w.petals) == before + 1 and Run.drops_here(arena).size() == 1)
	_check("drawn ticks give no growth", int(arena.adv.xp) == xp)
	arena.actors = [me]
	arena.scent_t = 0.2
	await _wait(1.0)
	_check("and the scent is gone", arena.actors.size() == 1)
	World.prepare(int(arena.adv.seed))


## The rules of a run: one bug with one ability, locked parts, molting, the spare shell, the end.
func _run_test() -> void:
	Game.data.adventure = {"kits": [Data.kit("fire")], "level": 4}
	_check("a save from before the overhaul is not continued", Run.saved().is_empty())
	await _leaf_check()
	_new_run("earth")
	await _wait(0.3)
	_check("starting a run puts the last one away", get_children().filter(func(n): return n is Arena and not n.is_queued_for_deletion()).size() == 1)
	var adv: Dictionary = arena.adv
	_check("you are alone with one ability", arena.actors.filter(func(a): return a.team == 0).size() == 1 and Run.owned(adv) == 1 and arena.me.spells[0] == "pebble_flick")
	_check("a run starts in the large world", arena.area == "bloom" and arena.place == "The Crossroads")
	_to_meadow(Vector2(-700, 1750))
	await _wait(0.4)
	# The nearest one: a neighbouring site's rival can be loaded at the edge of reach.
	var novice = null
	for a in arena.actors:
		if a.team == 1 and a.kind == "wizard" and (novice == null or a.pos.distance_to(arena.me.pos) < novice.pos.distance_to(arena.me.pos)):
			novice = a
	_check("the first rival is another kind with one ability", novice != null and novice.element != "earth" and novice.spells.filter(func(id): return id != "").size() == 1)
	arena.dot(novice, 1000.0, Color.WHITE)
	await _wait(0.1)
	var drops: Array = Run.drops_here(arena)
	_check("it leaves three parts for empty slots", drops.size() == 1 and drops[0].opts.size() == 3 and drops[0].opts.all(func(o): return adv.kits[0][Data.ABILITIES[o.id].slot] == ""))
	arena.me.pos = Vector2(drops[0].x, drops[0].y)
	await _wait(0.2)
	_check("standing on them opens the choice", arena.paused and arena.overlay == "parts")
	arena.toggle_pause()
	await _wait(0.2)
	_check("turned down, they stay and do not reopen", not arena.paused and Run.drops_here(arena).size() == 1)
	arena.me.pos += Vector2(0, -150)
	await _wait(0.2)
	arena.me.pos = Vector2(drops[0].x, drops[0].y)
	await _wait(0.2)
	var want: String = drops[0].opts[0].id
	arena.pause_layer.get_child(0).t = 9.0
	arena.pause_layer.get_child(0)._take(0)
	await _wait(0.1)
	_check("the part attaches at once", arena.me.spells[Data.ABILITIES[want].slot] == want and Run.owned(adv) == 2 and Run.drops_here(arena).is_empty() and not arena.paused)
	# Odds, over many drops.
	var own := 0
	var upgraded := 0
	var stray := 0
	var all := 0
	for i in 1500:
		for o in Run.roll(Run.fresh("beetle", 1), "grass"):
			all += 1
			if Data.ABILITIES[o.id].el == "grass":
				own += 1
				upgraded += 1 if o.lv > 1 else 0
			elif o.lv > 1:
				stray += 1
	print("RUN drops: %d%% of the rival's kind, %d%% of those upgraded" % [100.0 * own / all, 100.0 * upgraded / own])
	var defs := {}
	for i in 300:
		for o in Run.roll(Run.fresh("beetle", 1), "grass"):
			if int(Data.ABILITIES[o.id].slot) == Data.SHIELD:
				defs[o.id] = true
	_check("each bug's own defensive can be won, never the Ward", defs.size() == Run.unlocked().size() and not defs.has("ward"))
	_check("only its own kind comes upgraded", stray == 0 and upgraded > 0 and own > all * 0.4)
	# The meadow's own ground is worth one molt, and a world about six.
	var World = Arena.World
	var worth := func(camps: Array) -> int:
		var sum := 0
		for camp in camps:
			for kind in camp[2]:
				sum += int(Data.XP["wizard" if kind in ["rival", "novice"] else kind]) * int(camp[2][kind])
		return sum
	var lower: int = worth.call(World.SITES.meadow.camps + World.AREAS.warren.camps + World.AREAS.under.camps)
	_check("the lower area (%d xp) gives one molt" % lower, lower >= Run.FIRST_MOLT and lower < Run.FIRST_MOLT + Run.MOLT_COST[0])
	for key in ["bloom"] + Run.WORLDS:
		var full := 0.0
		for n in 20:
			World.prepare(n)
			full += worth.call(World.AREAS[key].camps) + 120.0
			full += 30.0 * World.chests(key).filter(func(c): return c.gives == "xp").size()
			if key != "bloom":
				# Two or three drops fill you up; every one after that is a meal.
				full += Run.MEAL * 3.0
		full /= 20.0
		var cost: float = Run.MOLT_COST[0 if key == "bloom" else 1]
		var count: float = (full - Run.FIRST_MOLT) / cost + 1.0 if key == "bloom" else full / cost
		# Nobody clears everything: four fifths of it is a thorough visit.
		_check("%s holds %d xp: %.1f molts for all of it, %.1f for a thorough visit" % [key, full, count, count * 0.8], count * 0.8 > 4.4 and count * 0.8 < 7.0)
	World.prepare(int(adv.seed))
	# Molting.
	arena.actors = arena.actors.filter(func(a): return a.team == 0)
	arena._add_xp(Run.need(adv))
	var parts: Array = Run.molt_parts(adv).duplicate()
	_check("a molt offers three parts and does not change its mind", parts.size() == 3 and Run.molt_parts(adv) == parts)
	arena.me.hp = arena.me.max_hp * 0.5
	var points: int = adv.points
	arena.try_molt()
	await _wait(1.0)
	_check("molting opens", arena.paused and arena.overlay == "molt")
	arena.pause_layer.get_child(0)._choose(parts[0])
	await _wait(1.6)
	_check("it grows, heals a little and leaves a husk", int(adv.points) == points - 1 and not arena.paused and arena.me.hp > arena.me.max_hp * 0.6 and arena.world_state().husks.size() == 1)
	adv.points = 1
	adv.jelly = 1
	var first: Array = Run.molt_parts(adv).duplicate()
	Run.reroll(arena)
	_check("royal jelly offers three others, once", int(adv.jelly) == 0 and adv.molt.size() == 3 and not adv.molt.any(func(p): return p in first))
	first = adv.molt.duplicate()
	Run.reroll(arena)
	_check("and none means no change", adv.molt == first)
	# The save file turns numbers into decimals: the run must survive that.
	Run.save(arena)
	Game.data.adventure = JSON.parse_string(JSON.stringify(Game.data.adventure))
	var back := Run.saved()
	_check("a run survives saving", back.kits == adv.kits and back.level == adv.level and back.body == adv.body and is_equal_approx(back.hp, adv.hp))
	arena.queue_free()
	start_adventure()
	await _wait(0.3)
	_check("and continues where it was", arena.area == "bloom" and arena.place == "Low Meadow" and absf(arena.me.hp / arena.me.max_hp - back.hp) < 0.05)
	arena.dot(arena.me, 10000.0, Color.WHITE)
	_check("the spare shell saves you once", arena.me.alive and int(arena.adv.shells) == 0 and absf(arena.me.hp - arena.me.max_hp * 0.5) < 1.0)
	await _wait(2.3)
	arena.actors = arena.actors.filter(func(a): return a.team == 0)
	arena.dot(arena.me, 10000.0, Color.WHITE)
	await _wait(2.2)
	_check("then the run ends and the next starts fresh", arena == null and Game.data.adventure.is_empty())


## What molting grows: the numbers, each part's growth and each part's trait.
func _growth_test() -> void:
	var G = Arena.Growth
	var near := func(a: float, b: float) -> bool: return absf(a - b) < 0.011
	_check("18% first, then 5% more each time", near.call(G.share("gun", 1), 0.18) and near.call(G.share("gun", 2), 0.23) and near.call(G.share("gun", 3), 0.28) and near.call(G.share("gun", 16), 0.93) and G.share("gun", 0) == 0.0)
	_check("legs 8% and 2%", near.call(G.share("leg", 1), 0.08) and near.call(G.share("leg", 3), 0.12))
	_check("the ultimate stops at 90%, the shell at 70%, nothing else does", near.call(G.share("head", 30), 0.9) and near.call(G.share("shell", 30), 0.7) and G.share("can", 30) > 1.5)
	var font: Font = Game.theme.default_font if Game.theme.default_font != null else ThemeDB.fallback_font
	var widest := 0.0
	var longest := ""
	for p in G.PARTS:
		for n in 19:  # every molt of a run in one part
			for line in G.gain(p, n).split("\n"):
				var wide: float = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, preload("res://molt.gd").TEXT).x
				if wide > widest:
					widest = wide
					longest = line
	_check("the words fit their cards (%d wide: %s)" % [widest, longest], widest > 100.0 and widest < 338.0)
	# Offers.
	var seen := {}
	var adv: Dictionary = Run.fresh("beetle", 1)
	for i in 1400:
		adv.molt = []
		for p in Run.molt_parts(adv):
			seen[p] = int(seen.get(p, 0)) + 1
	_check("all seven parts turn up alike, the head too without an ultimate: %s" % str(seen), seen.size() == 7 and seen.values().all(func(n): return n > 500 and n < 700))
	adv.molt = []
	adv.body.shell = 12
	var shells := 0
	for i in 200:
		adv.molt = []
		shells += 1 if "shell" in Run.molt_parts(adv) else 0
	_check("a part at its cap is no longer offered", shells == 0)
	# Ultimates wait for the second world.
	var ults := func(run: Dictionary) -> Array:
		var out := []
		for i in 200:
			out.append(Run.roll(run, "grass").filter(func(o): return int(Data.ABILITIES[o.id].slot) == Data.ULTIMATE).size())
		return out
	adv = Run.fresh("beetle", 1)
	var held: Array = ults.call(adv)
	adv.stage = 2
	var given: Array = ults.call(adv)
	_check("no ultimate in the first world, one in every drop of the second until you have it", held.max() == 0 and given.min() == 1 and given.max() == 1)
	adv.kits[0] = Data.kit("beetle")
	adv.kits[0][Data.ULTIMATE] = ""
	_check("even when it is the only place left", Run.roll(adv, "grass").size() == 3)

	_new_run("beetle")
	await _wait(0.3)
	arena.load_area("den", "", Vector2(0, 250))
	adv = arena.adv
	var me = arena.me
	# A clear stage: no boss, nothing on the ground, a stag (or whatever is asked for) beside you.
	var stage := func(body: Dictionary, kind: String = "brute", gap: float = 60.0):
		for p in G.PARTS:
			adv.body[p] = int(body.get(p, 0))
		Run.apply(arena)
		me.hp = me.max_hp
		me.force_t = 0.0
		me.force_open = 0.0
		me.spare = false
		me.spare_t = -1.0
		arena.actors = [me]
		arena.zones.clear()
		arena.shots.clear()
		arena.map.features = arena.map.features.filter(func(f): return f.t == "none")
		_put(me, Vector2(0, 0))
		me.facing = Vector2.RIGHT
		var foe = arena._make_foe(kind)
		arena._place_sleeper(foe, Vector2(gap, 0), 500.0)
		arena.wake(foe)
		foe.max_hp = 1000.0
		foe.hp = 1000.0
		foe.speed = 0.0
		foe.attack_t = 999.0
		return foe
	# Right claw.
	var foe = stage.call({})
	arena.hit(foe, 10.0, Vector2(400, 0), me)
	var plain: float = foe.knock.x
	foe = stage.call({"gun": 1})
	arena.hit(foe, 10.0, Vector2(400, 0), me)
	_check("right claw: 18%% more shove (%.2f)" % (foe.knock.x / plain), near.call(foe.knock.x / plain, 1.18))
	foe = stage.call({"gun": 3})
	arena.hit(foe, 10.0, Vector2(400, 0), me)
	var first: float = foe.knock.x / plain
	foe.knock = Vector2.ZERO
	foe.hp = 1000.0
	await _wait(0.5)
	foe.knock = Vector2.ZERO
	arena.hit(foe, 10.0, Vector2(400, 0), me)
	_check("third molt: the first blow shoves double, the next does not (%.2f, %.2f)" % [first, foe.knock.x / plain], near.call(first, 2.56) and near.call(foe.knock.x / plain, 1.28) and me.force_t > 9.0)
	# Back gland.
	var dealt := func(body: Dictionary, hurt: float = 1.0) -> float:
		var sum := 0.0
		for i in 12:
			var f = stage.call(body)
			f.hp = 1000.0 - hurt
			seed(i)
			me.cds[Data.PRIMARY] = 0.0
			arena._cast(me, Data.PRIMARY, Vector2(100, 0))
			await _until(func(): return f.hp < 1000.0 - hurt, 1.5)
			sum += 1000.0 - hurt - f.hp
		return sum
	var base: float = await dealt.call({})
	var more: float = await dealt.call({"can": 1})
	_check("back gland: 18%% more damage (%.2f)" % (more / base), near.call(more / base, 1.18))
	more = await dealt.call({"can": 3}, 0.0)
	_check("third molt: double to an unhurt foe (%.2f)" % (more / base), near.call(more / base, 2.56))
	more = await dealt.call({"can": 3})
	_check("but not to a hurt one (%.2f)" % (more / base), near.call(more / base, 1.28))
	# Left claw.
	adv.kits[0][Data.MELEE] = "horn_toss"
	var swing := func():
		me.cds[Data.MELEE] = 0.0
		me.facing = Vector2.RIGHT
		arena._cast(me, Data.MELEE, me.pos + Vector2(100, 0))
	foe = stage.call({})
	swing.call()
	var none: float = foe.slow_t
	foe = stage.call({"melee": 1})
	swing.call()
	_check("left claw: melee slows, 18%% longer (%.1f s)" % foe.slow_t, none == 0.0 and near.call(foe.slow_t, G.CLAW_SLOW * 1.18))
	foe = stage.call({"melee": 1}, "warden")
	swing.call()
	arena.impair(foe, "root", 2.0, me)
	_check("a boss is slowed, never rooted", foe.slow_t > 0.0 and foe.root_t == 0.0)
	foe = stage.call({"melee": 3})
	swing.call()
	var once: bool = foe.crippled
	await _wait(0.5)
	_put(foe, Vector2(60, 0))
	swing.call()
	var twice: bool = foe.crippled
	foe.hp = 900.0
	arena.hit(foe, 100.0, Vector2.ZERO, me)
	_check("third molt: impaired twice is crippled, a quarter more damage (%.0f)" % (900.0 - foe.hp), not once and twice and near.call((900.0 - foe.hp) / 100.0, 1.25))
	foe.slow_t = 0.0
	foe.root_t = 0.0
	await _wait(0.1)
	_check("until it is free again", not foe.crippled)
	foe = stage.call({"melee": 3})
	for i in 20:
		arena.impair(foe, "slow", 0.5, me, "web")
		await _wait(0.1)
	_check("standing in one web is not two", not foe.crippled)
	# Legs.
	foe = stage.call({})
	var slow: float = me.speed
	stage.call({"leg": 1})
	var quick: float = me.speed
	stage.call({"leg": 3})
	me.slow_t = 2.0
	me.root_t = 2.0
	await _wait(0.5)
	_check("legs: 8%% faster, and from the third molt control wears off twice as fast (%.1f left)" % me.slow_t, near.call(quick / slow, 1.08) and absf(me.slow_t - 1.0) < 0.15 and absf(me.root_t - 1.0) < 0.15)
	me.slow_t = 0.0
	me.root_t = 0.0
	# Abdomen.
	foe = stage.call({"pack": 1})
	arena.hit(foe, 100.0, Vector2.ZERO, me)
	var after: float = foe.hp
	await _wait(4.2)
	_check("abdomen: a blow of 100 bleeds %.0f more" % (after - foe.hp), absf(after - foe.hp - 35.4) < 3.0 and foe.venom == 0.0)
	arena.ignite(foe, 2.0, 3.0, me)
	arena.envenom(foe, 1.0, me)
	_check("burns and venom last 18% longer", near.call(foe.burn_t, 3.54) and near.call(foe.venom_t, 5.9) and G.mix(foe) == 1.0)
	foe = stage.call({"pack": 3})
	arena.hit(foe, 100.0, Vector2.ZERO, me)
	var clean: bool = foe.venom == 0.0
	arena.hit(foe, 100.0, Vector2.ZERO, me)
	_check("third molt: a bleeding wound festers, and two wounds feed each other", clean and foe.venom == 1.0 and near.call(G.mix(foe), 1.25))
	arena.ignite(foe, 2.0, 3.0, me)
	_check("three feed each other more", near.call(G.mix(foe), 1.5))
	# Head.
	stage.call({"head": 4})
	await _wait(0.3)
	_check("the head does nothing without an ultimate", not me.spare)
	adv.kits[0][Data.ULTIMATE] = "titan_slam"
	stage.call({})
	var whole: float = arena.recharge(me, Data.ULTIMATE)
	stage.call({"head": 1})
	_check("head: the ultimate is back 18%% sooner (%.0f s to %.0f)" % [whole, arena.recharge(me, Data.ULTIMATE)], near.call(arena.recharge(me, Data.ULTIMATE) / whole, 0.82))
	me.cds[Data.ULTIMATE] = 0.0
	arena._cast(me, Data.ULTIMATE, Vector2(100, 0))
	var alone: float = me.cds[Data.ULTIMATE]
	stage.call({"head": 3})
	var short: float = arena.recharge(me, Data.ULTIMATE)
	me.cds[Data.ULTIMATE] = 0.0
	await _wait(0.1)
	var filling: bool = not me.spare and me.spare_t > 0.0
	me.spare_t = 0.05
	await _wait(0.2)
	var ready: bool = me.spare
	arena._cast(me, Data.ULTIMATE, Vector2(100, 0))
	var soon: float = me.cds[Data.ULTIMATE]
	me.cds[Data.ULTIMATE] = 0.0
	arena._cast(me, Data.ULTIMATE, Vector2(100, 0))
	_check("third molt: a second charge, then a full wait (%.1f s, %.1f of %.1f)" % [soon, me.cds[Data.ULTIMATE], short], alone > short and filling and ready and soon < 1.0 and me.cds[Data.ULTIMATE] > short - 1.0)
	# Shell.
	foe = stage.call({"shell": 1})
	me.reborn_t = 0.0
	arena.hit(me, 20.0, Vector2.ZERO, null)
	var took: float = me.max_hp - me.hp
	me.hp = me.max_hp
	arena.dot(me, 20.0, Color.WHITE)
	_check("shell: 18%% less damage, wounds included (%.1f, %.1f of 20)" % [took, me.max_hp - me.hp], near.call(took / 20.0, 0.82) and near.call((me.max_hp - me.hp) / 20.0, 0.82))
	stage.call({"shell": 3})
	arena.hit(me, 4.0, Vector2(300, 0), null)
	var same: bool = me.hp == me.max_hp and me.knock == Vector2.ZERO
	arena.hit(me, 20.0, Vector2.ZERO, null)
	_check("third molt: small hits do nothing, larger ones do", same and me.hp < me.max_hp)
	# Thrown against something.
	foe = stage.call({}, "brute", 60.0)
	arena.map.features.append({"t": "rock", "p": Vector2(170, 0), "r": 40.0, "wait": 0.0})
	arena.hit(foe, 1.0, Vector2(900, 0), me)
	var left: float = foe.hp
	await _wait(0.8)
	var crash: float = left - foe.hp
	foe = stage.call({}, "brute", 60.0)
	arena.hit(foe, 1.0, Vector2(900, 0), me)
	left = foe.hp
	await _wait(0.8)
	_check("a foe thrown against a rock is hurt (%.0f), and not in the open (%.0f)" % [crash, left - foe.hp], crash > 5.0 and crash <= G.SLAM_MOST and left - foe.hp < 0.5)
	foe = stage.call({}, "warden", 60.0)
	foe.mind = {}
	arena.map.features.append({"t": "rock", "p": Vector2(60.0 + foe.radius + 41.0, 0), "r": 40.0, "wait": 0.0})
	arena.hit(foe, 1.0, Vector2(900, 0), me)
	left = foe.hp
	await _wait(0.5)
	_check("a boss with its back to one too (%.0f)" % (left - foe.hp), left - foe.hp > 5.0)
	# The run survives saving with its growth.
	stage.call({"gun": 2, "pack": 4})
	adv.jelly = 2
	Run.save(arena)
	var back: Dictionary = JSON.parse_string(JSON.stringify(Game.data.adventure))
	Game.data.adventure = back
	back = Run.saved()
	_check("growth and jelly are saved", back.body.gun == 2 and back.body.pack == 4 and back.jelly == 2)
	arena.queue_free()
	arena = null


## The points of interest, each tried the way a player meets it.
## Swaps the Bloom's camps under a loaded map, which keeps its own index of them.
func _set_camps(camps: Array) -> void:
	Arena.World.AREAS.bloom.camps = camps
	arena.map.chunk_camps.clear()
	arena.map.index_camps(camps)
	arena.map.anchors.clear()


func _sites_test() -> void:
	var World = Arena.World
	# What every layout must hold.
	var fine := true
	var layouts := {}
	for n in 200:
		World.prepare(n)
		var names: Array = World.AREAS.bloom.sites.map(func(site): return site.id.get_slice(" ", 0))
		layouts[str(names)] = true
		var petals: int = World.AREAS.bloom.sites.filter(func(site): return site.major).size()
		if petals < World.PETALS_NEEDED + 2 or names.count("nest") != 3 or names.count("pond") != 1 or names[1] != "meadow":
			fine = false
	_check("200 runs: %d different layouts, all with three nests, a pond and petals to spare" % layouts.size(), fine and layouts.size() > 150)
	World.prepare(5)
	var once := str(World.AREAS.bloom)
	World.prepare(6)
	World.prepare(5)
	_check("a run's layout comes back the same", str(World.AREAS.bloom) == once)
	_new_run("beetle")
	await _wait(0.2)
	# One of each, whatever this run drew, on the meadow's ground with nobody about.
	var adv: Dictionary = arena.adv
	var w: Dictionary = arena.world_state()
	var alone := func(): arena.actors = arena.actors.filter(func(a): return a == arena.me)
	var stage := func(kind: String) -> Dictionary:
		var spot := {"id": "test " + kind, "kind": kind, "at": arena.map.safe_spot(Vector2(-700, 1700))}
		World.AREAS.bloom.spots = [spot]
		_set_camps([])
		alone.call()
		arena.me.pos = spot.at + Vector2(0, 160)
		arena.me.placed = false
		await _wait(0.2)
		arena.me.pos = spot.at + Vector2(0, 20)
		await _wait(0.15)
		return spot
	_to_meadow(Vector2(-700, 1900))
	var spot: Dictionary = await stage.call("well")
	_check("a well is kept for when you are hurt", not w.used.has(spot.id))
	arena.me.hp = 10.0
	await _wait(0.2)
	_check("it heals you fully, once", arena.me.hp == arena.me.max_hp and w.used.has(spot.id))
	# Husks: over many runs, all three things turn up.
	var held := {"shell": 0, "ticks": 0, "jelly": 0, "xp": 0}
	for n in 400:
		held[Arena.husk_holds("husk 4", n)] += 1
	_check("husks hold a shell %d, ticks %d, royal jelly %d, growth %d times in 400" % [held.shell, held.ticks, held.jelly, held.xp], held.shell > 30 and held.ticks > 120 and held.jelly > 20 and held.xp > 100)
	adv.seed = range(100).filter(func(n): return Arena.husk_holds("test husk", n) == "ticks")[0]
	spot = await stage.call("husk")
	_check("ticks burst out of a lived-in husk", arena.actors.filter(func(a): return a.kind == "imp" and a.awake).size() == 4)
	# The mound.
	alone.call()
	World.AREAS.bloom.spots = []
	_set_camps([[-700, 1700, {"mound": 1}, "mound"]])
	w.cleared.clear()
	arena.me.pos = Vector2(-700, 1950)
	await _wait(0.5)
	var mound = arena.actors.filter(func(a): return a.kind == "mound")[0]
	arena.me.reborn_t = 60.0
	for i in 4:
		await _wait(7.0)
	var ticks: int = arena.actors.filter(func(a): return a.bred).size()
	_check("a mound sends out ticks, %d at most" % Arena.MOUND_LIMIT, ticks >= 2 and ticks <= Arena.MOUND_LIMIT and mound.pos.distance_to(mound.home) < 1.0)
	var xp: int = adv.xp
	arena.dot(arena.actors.filter(func(a): return a.bred)[0], 1000.0, Color.WHITE)
	_check("which are worth nothing", int(adv.xp) == xp)
	arena.dot(mound, 1000.0, Color.WHITE)
	_check("breaking it clears the place", w.cleared.has("bloom#0"))
	arena.me.reborn_t = 0.0
	# The egg, lost sight of, won, and broken.
	spot = await stage.call("egg")
	_check("touching the egg starts the fight", arena.egg != null and arena.actors.has(arena.egg))
	arena.me.pos = spot.at + Vector2(900, 0)
	arena.me.placed = false
	await _wait(0.2)
	_check("leaving it calls the fight off", arena.egg == null and not w.used.has(spot.id) and arena.actors.size() == 1)
	spot = await stage.call("egg")
	var waves := 0
	var petals: int = w.petals
	for i in 60:
		await _wait(0.5)
		arena.me.hp = arena.me.max_hp
		if arena.egg == null:
			break
		waves = maxi(waves, arena.wave)
		arena.egg.hp = arena.egg.max_hp
		for foe in arena.wave_foes:
			arena.dot(foe, 1000.0, Color.WHITE)
	_check("three waves beaten: it hatches, with parts and a petal", waves == 3 and w.used.has(spot.id) and w.petals == petals + 1 and Run.drops_here(arena).size() == 1)
	w.drops.clear()
	w.used.clear()
	spot = await stage.call("egg")
	arena.me.reborn_t = 60.0
	arena.egg.hp = 12.0
	arena.me.pos = spot.at + Vector2(0, 500)
	arena.me.placed = false
	for i in 40:
		await _wait(0.5)
		arena.me.pos = spot.at + Vector2(0, 500)  # or a tick shoves you far enough off to end the fight
		if arena.egg == null:
			break
	_check("left alone, the foes break it, and it gives nothing", w.used.has(spot.id) and w.petals == petals + 1 and w.drops.is_empty())
	arena.me.reborn_t = 0.0
	# The snail.
	spot = await stage.call("snail")
	_check("the snail opens its shop", arena.paused and arena.overlay == "snail")
	arena.toggle_pause()
	await _wait(0.3)
	_check("turned down, it waits until you step away", not arena.paused and not w.used.has(spot.id))
	spot = await stage.call("snail")
	var full: float = arena.me.max_hp
	var instar := Run.instar(adv)
	var points: int = adv.points
	arena.pause_layer.get_child(0).t = 9.0
	arena.pause_layer.get_child(0)._trade("growth")
	await _wait(0.2)
	_check("growth costs a tenth of your full health (%d to %d)" % [full, arena.me.max_hp], int(adv.points) == points + 1 and Run.instar(adv) == instar and absf(arena.me.max_hp - full * 0.9) < 0.5 and w.used.has(spot.id) and not arena.paused)
	w.used.clear()
	spot = await stage.call("snail")
	arena.pause_layer.get_child(0).t = 9.0
	arena.pause_layer.get_child(0)._trade("part")
	await _wait(0.1)
	_check("or it leaves three parts", Run.drops_here(arena).size() == 1 and Run.drops_here(arena)[0].opts.size() == 3)
	w.drops.clear()
	# The stone.
	adv.levels[0][Data.PRIMARY] = 2
	spot = await stage.call("stone")
	var page = arena.pause_layer.get_child(0)
	page.t = 9.0
	page._choose(Data.PRIMARY)
	page.t = 9.0
	var offers := Run.swaps(adv, Data.PRIMARY)
	_check("the stone offers the other kinds' part", arena.overlay == "stone" and offers.size() == Run.unlocked().size() - 1 and not "dung_pellet" in offers)
	page._swap(Data.PRIMARY, offers[0])
	await _wait(0.2)
	_check("the part changes and stays upgraded", arena.me.spells[Data.PRIMARY] == offers[0] and int(arena.me.levels[Data.PRIMARY]) == 2 and w.used.has(spot.id) and not arena.paused)
	Run.save(arena)
	Game.data.adventure = JSON.parse_string(JSON.stringify(Game.data.adventure))
	var kept: float = arena.me.max_hp
	arena.queue_free()
	start_adventure()
	await _wait(0.3)
	_check("what the snail took stays gone after loading", absf(arena.me.max_hp - kept) < 0.5 and arena.world_state().used.has(spot.id))
	arena.queue_free()


## Stands you at the north side of the Low Meadow, with its camps awake to you.
func _to_meadow(at: Vector2 = Vector2(-700, 1290)) -> void:
	arena.load_area("bloom", "", at)


## godot --headless --fixed-fps 30 --path game -- --warrentest   can the slowest bug steer through the warren, and how quick must you be?
func _warren_test() -> void:
	var World = Arena.World
	var map = World.make_map("warren")
	var cell := 10.0
	var wide := int(World.HALF.x * 2.0 / cell)
	var high := int(World.HALF.y * 2.0 / cell)
	var speed: float = Data.STATS.earth.speed * Data.PACE_SPEED
	var winds: Array = []
	var state := PackedByteArray()  # 0 open, 1 wall, 2 hole, 3 too near a hole for comfort
	for y in high:
		for x in wide:
			var p: Vector2 = Vector2(x + 0.5, y + 0.5) * cell - World.HALF
			var what := 0
			if absf(p.x) > World.HALF.x - 18.0 or absf(p.y) > World.HALF.y - 18.0:
				what = 1
			for f in map.features:
				if f.t == "wall" and Geometry2D.get_closest_point_to_segment(p, f.a, f.b).distance_to(p) < 30.0:
					what = 1
			for link in World.AREAS["warren"].links:
				if link.kind == "hole" and link.box.grow(4.0).has_point(p):
					what = 2
				elif link.kind == "hole" and what == 0 and link.box.grow(24.0).has_point(p):
					what = 3
			state.append(what)
			winds.append(map.wind_at(p))
	var index := func(p: Vector2) -> int:
		var c := Vector2i(((p + World.HALF) / cell).floor()).clamp(Vector2i.ZERO, Vector2i(wide - 1, high - 1))
		return c.y * wide + c.x
	# Where a tenth of a second of walking one way leaves you: -1 down a hole. Walls stop you.
	var step := func(p: Vector2, way: Vector2) -> Variant:
		for i in 5:
			var to: Vector2 = p + (way * speed + winds[index.call(p)] * Maps.GALE_PUSH) * 0.02
			if state[index.call(to)] == 1:
				if state[index.call(Vector2(to.x, p.y))] != 1:
					to.y = p.y
				elif state[index.call(Vector2(p.x, to.y))] != 1:
					to.x = p.x
				else:
					to = p
			p = to
			if state[index.call(p)] == 2:
				return null
		return p
	var ways: Array = [Vector2.ZERO]
	for i in 8:
		ways.append(Vector2.from_angle(TAU * i / 8.0))
	# How long each spot is from the middle, worked backwards.
	var from := {}
	for i in state.size():
		if state[i] in [1, 2]:
			continue
		var p: Vector2 = Vector2(i % wide + 0.5, i / wide + 0.5) * cell - World.HALF
		for way in ways:
			var to = step.call(p, way)
			if to != null:
				var j: int = index.call(to)
				if j != i and (state[j] != 3 or state[i] == 3):
					if not from.has(j):
						from[j] = []
					from[j].append(i)
	var togo := {}
	var queue: Array = [index.call(Vector2(0, 0))]
	togo[queue[0]] = 0
	var head := 0
	while head < queue.size():
		var j: int = queue[head]
		head += 1
		for i in from.get(j, []):
			if not togo.has(i):
				togo[i] = togo[j] + 1
				queue.append(i)
	var start: Vector2 = World.AREAS["warren"].start
	print("WARREN a way through exists for the slowest bug: %s (%.1f s)" % ["ok" if togo.has(index.call(start)) else "FAIL", togo.get(index.call(start), 0) * 0.1])
	# Players who keep clear of the edges, change their mind only so often, and now and then push the wrong way.
	for lag in [1, 3, 5, 7]:
		var made := 0
		for n in 60:
			var p: Vector2 = start
			var best := Vector2.ZERO
			for t in 400:
				if t % lag == 0:
					var least := 99999
					for way in ways:
						# Where holding this way until the next decision would leave you.
						var to = p
						for k in lag:
							to = step.call(to, way) if to != null else null
						if to != null and togo.get(index.call(to), 99999) < least:
							least = togo[index.call(to)]
							best = way
					if randf() < 0.1:
						best = ways[randi() % ways.size()]
				var next = step.call(p, best)
				if next == null:
					break
				p = next
				if p.length() < 60.0:
					made += 1
					break
		print("WARREN deciding every %.1f s: %d of 60 reach the middle without falling" % [lag * 0.1, made])
	# Someone who only follows the wind.
	var lucky := 0
	for n in 60:
		var p: Vector2 = start + Vector2(190, randf_range(-90, 70))
		for t in 400:
			var next = step.call(p, ways[0] if winds[index.call(p)] != Vector2.ZERO else (Vector2.RIGHT if p.x < 400.0 else Vector2.LEFT))
			if next == null:
				break
			p = next
			if p.length() < 60.0:
				lucky += 1
				break
	print("WARREN just drifting: %d of 60" % lucky)
	# The same again in the game itself, as a Pill Bug.
	Game.persist = false
	_new_run("earth")
	await _wait(0.2)
	var won := [0, 0]  # of 4 careful tries, and of 12 that push the wrong way now and then
	var woken := 0
	for n in 16:
		arena.load_area("warren", "n")
		arena.me.hp = arena.me.max_hp
		for t in 450:
			# Pressed against a wall the model has no answer: think from the nearest clear spot.
			var at: Vector2 = arena.me.pos
			for k in 48:
				if togo.has(index.call(at)):
					break
				at = arena.me.pos + Vector2.from_angle(TAU * (k % 8) / 8.0) * 8.0 * (1 + k / 8)
			var best: Vector2 = Vector2.ZERO if n < 4 or randf() > 0.1 else ways[randi() % ways.size()]
			var least := 99999 if best == Vector2.ZERO else -1
			for way in ways:
				var to = at
				var close := 0  # moments spent too near a hole
				for k in 4:
					to = step.call(to, way) if to != null else null
					close += 1 if to != null and state[index.call(to)] == 3 else 0
				if to != null and togo.get(index.call(to), 99999) + close * 25 < least:
					least = togo[index.call(to)] + close * 25
					best = way
			arena.stick_vec = best
			await _wait(0.1)
			if arena.area != "warren" or arena.me.pos.length() < 250.0:
				break
			woken = maxi(woken, arena.actors.filter(func(a): return a.team == 1 and a.awake).size())
		won[0 if n < 4 else 1] += 1 if arena.area == "warren" and arena.me.pos.length() < 250.0 else 0
	arena.stick_vec = Vector2.ZERO
	print("WARREN in the game itself: %d of 4 careful players and %d of 12 careless ones reach the middle without falling: %s" % [won[0], won[1], "ok" if won[0] > 0 else "FAIL"])
	print("WARREN the guards sleep until you are in their room: %s" % ("ok" if woken == 0 else "FAIL"))
	arena.load_area("warren", "n")
	arena.actors.filter(func(a): return a.team == 1).map(func(a): a.pos += Vector2(-330, 0))
	arena.me.pos = Vector2.ZERO
	await _wait(0.1)
	var shut: bool = not arena.world_state().chests.has("warren")
	for a in arena.actors.filter(func(a): return a.team == 1):
		arena.dot(a, 10000.0, Color.WHITE)
	arena.me.pos = Vector2.ZERO
	await _wait(0.1)
	print("WARREN the chest opens only once the guards are beaten: %s" % ("ok" if shut and arena.world_state().chests.has("warren") else "FAIL"))
	get_tree().quit()


## godot --headless --fixed-fps 30 --path game -- --openingtest 10 fire   the computer plays Low Meadow as each bug.
func _opening_test() -> void:
	Game.persist = false
	autotest = true
	var runs := 5
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			runs = int(a)
	# Name a bug (fire, grass, earth) to test only that one, so they can run side by side.
	for el in Data.STARTERS:
		if Data.STARTERS.any(func(one): return OS.get_cmdline_user_args().has(one)) and not OS.get_cmdline_user_args().has(el):
			continue
		var lived := 0
		var shells := 0
		var time := 0.0
		var molts := 0
		var health := 0.0
		for i in runs:
			_new_run(el)
			arena.finished.disconnect(_on_adventure_finished)
			# Only the meadow's own camps, so the computer does not set off across the world.
			var mine: Array = []
			for n in Arena.World.AREAS.bloom.camps.size():
				if Arena.World.AREAS.bloom.camps[n][3].begins_with("meadow"):
					mine.append(Arena.World.camp_id("bloom", n))
				else:
					arena.world_state().cleared.append(Arena.World.camp_id("bloom", n))
			_to_meadow()
			var falls := 0
			var strays := 0
			while arena.time < 240.0 and arena.me.alive and mine.any(func(id): return not arena.world_state().cleared.has(id)):
				await get_tree().process_frame
				if not arena.actors.any(func(a): return a.alive and a.team == 1):
					# The computer has strayed too far to see the camps that are left: back to work.
					for id in mine:
						if not arena.world_state().cleared.has(id):
							var camp: Array = Arena.World.AREAS.bloom.camps[int(id.get_slice("#", 1))]
							arena.me.pos = arena.map.safe_spot(Vector2(camp[0], camp[1] - 400))
							arena.me.placed = false
							strays += 1
							break
					await _wait(0.4)
				falls += arena.fx.filter(func(f): return f.kind == "fall" and f.t > f.max - 0.034 and f.r == arena.me.radius * 1.5).size()
			print("  %s run %d: %.0f s, alive %s, falls %d, strayed %d, spells %d, foes left %d" % [el, i + 1, arena.time, arena.me.alive, falls, strays, Run.owned(arena.adv), arena.actors.filter(func(a): return a.alive and a.team == 1).size()])
			if arena.time >= 240.0:
				print("    out of time at %s, aiming for %s" % [arena.me.pos.round(), arena.actors.filter(func(a): return a.alive and a.team == 1).map(func(a): return "%s %s awake %s home %s" % [a.kind, a.pos.round(), a.awake, a.going_home])])
			lived += 1 if arena.me.alive and arena.time < 240.0 else 0
			shells += int(arena.adv.shells)
			time += arena.time
			molts += int(arena.adv.level) - 1
			health += maxf(0.0, arena.me.hp / arena.me.max_hp)
			arena.queue_free()
			await get_tree().process_frame
		print("OPENING %-9s cleared %d of %d, spare shell kept %d, %.0f s, %.1f molts, %d%% health left" % [Data.BUGS[el], lived, runs, shells, time / runs, float(molts) / runs, 100.0 * health / runs])
	get_tree().quit()


## godot --path game -- --advshots [--direct]   screenshots of the island and the level-up menu.
func _adv_shots() -> void:
	shots = true
	Game.persist = false
	Game.data.adventure = {}
	show_adventure_menu()
	await _shot("adv_choose")
	if OS.get_cmdline_user_args().has("--direct"):
		Bugs.atlas = null  # draw the shapes themselves, as when painting them once has failed
	_new_run("beetle")
	await get_tree().create_timer(1.5).timeout
	if OS.get_cmdline_user_args().has("--terrain"):
		for k in Arena.World.LOGS.size():
			var mid: Vector2 = Arena.World.LOGS[k]
			arena.me.pos = mid - Vector2(310,0)
			arena.me.facing = Vector2.RIGHT
			arena.cam.position = arena.me.pos
			arena.map.follow(arena.me.pos)
			for i in range(-200,201,10):
				assert(arena.map.solid_at(mid+Vector2(i,0),20) == null)
			assert(arena.map.solid_at(mid+Vector2(0,105),8) != null)
			for mode in 3:
				await _wait(0.25)
				if k == 0:
					await _shot("trail_%d" % mode)
				arena.cycle_camera()
			arena.me.pos = mid
			arena.cycle_camera()
			await _wait(0.3)
			await _shot("inside_%d" % k)
			arena.me.facing = Vector2.UP
			await _wait(0.2)
			var eye: Vector3 = arena.view3d.cam.global_position
			var sample: Vector2 = Vector2(eye.x,eye.z) / arena.view3d.S
			assert(arena.map.solid_at(sample, 8) == null)
			assert(eye.y < arena.view3d.meadow.ceiling(sample))
			assert(eye.y > arena.view3d._floor_at(sample))
			arena.me.facing = Vector2.RIGHT
			arena.cycle_camera()
			arena.cycle_camera()
		arena.me.pos = Vector2(-2650, 970)
		arena.me.facing = Vector2.UP
		arena.cam.position = arena.me.pos
		for mode in 3:
			await _wait(0.35)
			await _shot("hills_%d" % mode)
			arena.cycle_camera()
		# Drive through both mouths using the local input path in each view.
		for mode in 3:
			var mid: Vector2 = Arena.World.LOGS[0]
			arena.me.pos = mid - Vector2(182,0)
			arena.me.facing = Vector2.RIGHT
			arena.stick_vec = Vector2.RIGHT if mode == 0 else Vector2.UP
			for step in 36:
				await _wait(0.1)
				if arena.me.pos.x > mid.x + 180:
					break
			arena.stick_vec = Vector2.ZERO
			assert(arena.me.pos.x > mid.x + 180)
			arena.cycle_camera()
		arena.cycle_camera()
		arena.load_area("warren", "")
		await _wait(0.3)
		assert(arena.view3d.meadow == null and arena.camera_mode() == 0)
		arena.load_area("bloom", "")
		await _wait(0.4)
		assert(arena.view3d.meadow != null and arena.camera_mode() == 1)
		print("BLOOM TERRAIN OK")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--combatviews"):
		var foe = arena._make_foe("thorn_archer")
		arena._place_sleeper(foe, arena.me.pos + arena.me.facing * 190, 0.0)
		foe.attack_t = 8.0
		for mode in [1, 2]:
			arena.cycle_camera()
			foe.mind.aim = -arena.me.facing
			foe.mind.wait = 2.0
			arena.slam(foe, arena.me.pos, 91, 1.6, 1, 0)
			arena.spit(foe, (-arena.me.facing).rotated(0.135), 350, 1, 0)
			arena.spit(foe, (-arena.me.facing).rotated(-0.135), 350, 1, 0)
			await _wait(0.24)
			assert(arena.hud._sight(arena, [foe]).target == foe)
			await _shot("combat_view_%d" % mode)
			arena.zones.clear()
			arena.shots.clear()
		arena.me.casts.append([Data.PRIMARY, arena.facing_aim(Data.PRIMARY)])
		await _wait(0.8)
		assert(foe.hp < foe.max_hp)
		arena.cycle_camera()
		await _wait(0.2)
		print("COMBAT VIEWS OK")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--cameras"):
		for mode in [1, 2, 0]:
			if mode == 1:
				var key := InputEventKey.new()
				key.physical_keycode = KEY_V
				key.pressed = true
				arena._unhandled_input(key)
			elif mode == 2:
				arena._touch_down(0, arena.hud.camera_rect().get_center())
			else:
				await _pad(JOY_BUTTON_RIGHT_STICK)
			await _wait(0.15)
			if mode != 0:
				var start: Vector2 = arena.me.pos
				var heading: Vector2 = arena.me.facing
				arena.stick_vec = Vector2.UP
				await _wait(0.25)
				assert((arena.me.pos - start).dot(heading) > 5)
				arena.stick_vec = Vector2.RIGHT if mode == 1 else Vector2.LEFT
				await _wait(0.22)
				arena.stick_vec = Vector2.ZERO
				assert(absf(heading.angle_to(arena.me.facing)) > 0.1)
				if mode == 2:
					arena.me.casts.append([Data.PRIMARY, arena.facing_aim(Data.PRIMARY)])
					await _wait(0.35)
					assert(not arena.shots.is_empty())
			await _wait(0.1)
			assert(arena.camera_mode() == mode)
			await _shot("bloom_camera_%d" % mode)
		get_tree().quit()
		return
	await _shot("adv_start")
	_to_meadow(Vector2(-700, 1750))
	await get_tree().create_timer(1.0).timeout
	for a in arena.actors:
		if a.team == 1 and a.kind == "wizard":
			arena.dot(a, 1000.0, Color.WHITE)
	arena.actors = arena.actors.filter(func(a): return a.team == 0)
	var d: Dictionary = Run.drops_here(arena)[0]
	d.opts = [{"id": "vine_whip", "lv": 2}, {"id": "roll", "lv": 1}, {"id": "fireball", "lv": 1}]
	arena.me.pos = Vector2(d.x, d.y - 120)
	await get_tree().create_timer(1.0).timeout
	arena._add_xp(Run.need(arena.adv))
	await get_tree().create_timer(0.5).timeout
	await _shot("adv_drop")
	arena.me.pos = Vector2(d.x, d.y)
	await get_tree().create_timer(1.2).timeout
	await _shot("adv_parts")
	arena.touch_mode = true
	arena.pause_layer.get_child(0)._take(0)
	await get_tree().create_timer(0.3).timeout
	arena.adv.molt = ["gun", "melee", "shell"]
	arena.adv.jelly = 1
	arena.adv.body.merge({"melee": 2, "gun": 1}, true)
	Run.apply(arena)
	await _shot("adv_touch")
	arena.touch_mode = false
	arena.try_molt()
	await get_tree().create_timer(1.2).timeout
	await _shot("adv_molt")
	arena.pause_layer.get_child(0)._choose("melee")
	await get_tree().create_timer(0.1).timeout
	await _shot("adv_burst")
	await get_tree().create_timer(1.5).timeout
	arena.me.pos += Vector2(90, -60)
	arena.adv.body.merge({"gun": 7, "melee": 3, "shell": 3, "head": 1}, true)
	Run.apply(arena)
	await get_tree().create_timer(0.6).timeout
	await _shot("adv_grown")
	arena.adv.points = 1
	arena.toggle_pause()
	await _shot("adv_menu_early")
	arena.toggle_pause()
	arena.adv.kits[0] = ["ember_dart", "boulder_toss", "vine_whip", "roll", "bloom", "", "scorch_shell"]
	Run.apply(arena)
	for site in Arena.World.AREAS.bloom.sites:
		arena.load_area("bloom", "", site.at + Vector2(0, 170))
		arena.me.reborn_t = 9.0
		await get_tree().create_timer(0.9).timeout
		await _shot("adv_%s" % site.id.replace(" ", "_"))
	for key in ["den", "warren", "under"]:
		arena.load_area(key, "", Vector2(0, 250))
		await get_tree().create_timer(0.9).timeout
		await _shot("adv_%s" % key)
	# Each new kind of site, whatever this run drew.
	var World = Arena.World
	World.AREAS.bloom.camps = [[-700, 1760, {"mound": 1, "imp": 2}, "mound"]]
	var at := Vector2(-700, 1760)
	arena.load_area("bloom", "", at + Vector2(0, 170))
	arena.me.reborn_t = 9.0
	await get_tree().create_timer(2.5).timeout
	await _shot("adv_mound")
	_set_camps([])
	for kind in ["well", "husk", "egg", "snail", "stone"]:
		World.AREAS.bloom.spots = [{"id": "shot " + kind, "kind": kind, "at": at}]
		if kind == "stone":
			arena.adv.kits[0][Data.ULTIMATE] = "pyre_nova"  # the longest list there can be
			Run.apply(arena)
		arena.load_area("bloom", "", at + Vector2(0, 150))
		await get_tree().create_timer(0.9).timeout
		await _shot("adv_site_" + kind)
		if kind in ["egg", "snail", "stone"]:
			arena.me.pos = at + Vector2(0, 55)
			await get_tree().create_timer(5.5 if kind == "egg" else 0.8).timeout
			await _shot("adv_visit_" + kind)
			if kind == "stone":
				arena.pause_layer.get_child(0).t = 9.0
				arena.pause_layer.get_child(0)._choose(0)
				await get_tree().create_timer(0.8).timeout
				await _shot("adv_visit_swap")
			if arena.paused:
				arena.toggle_pause()
	arena.load_area("bloom", "", Vector2(3500, 2300))
	await get_tree().create_timer(0.9).timeout
	await _shot("adv_corner")
	arena.toggle_pause()
	await _shot("adv_menu")
	get_tree().quit()


## godot --path game -- --padtest   drives the menus and the walking with made-up controller input.
func _pad_test() -> void:
	Game.persist = false
	Game.data.adventure = {}
	# With the race off (a saved choice) the draft waits for a pick this test does not make.
	Game.data.race = true
	show_title()
	await _wait(0.3)
	_report("title")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_report("down x3")
	show_help()
	await _wait(0.3)
	_report("How to Play")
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


## godot --path game -- --advpadtest   choose a bug, take a part and molt, all with the controller.
func _adv_pad_test() -> void:
	Game.persist = false
	Game.data.adventure = {}
	show_adventure_menu()
	await _wait(0.3)
	_report("choose a bug")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_A)
	print("PADTEST started as %s" % arena.me.base)
	Run.drop(arena, arena.me.pos, "fire")
	await _wait(1.0)
	_report("parts to choose from")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_report("right")
	await _pad(JOY_BUTTON_A)
	print("PADTEST parts owned %d, paused %s" % [Run.owned(arena.adv), arena.paused])
	arena._add_xp(Run.need(arena.adv))
	arena.adv.jelly = 1
	await _wait(0.2)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _wait(0.8)
	print("PADTEST D-pad down opens: %s" % arena.overlay)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_report("molt, down")
	await _pad(JOY_BUTTON_A)
	await _wait(0.8)
	_report("jelly used, %d left" % int(arena.adv.jelly))
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_report("molt, right")
	await _pad(JOY_BUTTON_A)
	await _wait(1.4)
	print("PADTEST molted: instar %d, paused %s" % [Run.instar(arena.adv), arena.paused])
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
	await _wait(1.0)  # the atlas is painted a few frames in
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
	sheet.visible = false
	var others := Node2D.new()
	add_child(others)
	others.draw.connect(func():
		others.draw_rect(Rect2(0, 0, 1280, 720), Color(0.31, 0.29, 0.33))
		var kinds := ["emoth", "cricket", "lacewing", "clicker", "lure", "tumbler", "marshal", "needlewing", "fiddler", "hermit", "trapdoor"]
		for i in kinds.size():
			var a := Arena.Actor.new()
			a.kind = kinds[i]
			a.radius = Data.FOES[kinds[i]].r * 1.6
			a.pos = Vector2(160 + 240 * (i % 5), 150 + 220 * (i / 5))
			a.look = Vector2.UP
			a.facing = Vector2.UP
			a.mind = {"mode": "open" if a.kind == "lure" else "guard", "mark": a.pos, "dir": Vector2.UP}
			Arena.Art.actor(others, a, false, false)
			others.draw_set_transform(Vector2.ZERO)
			others.draw_string(ThemeDB.fallback_font, a.pos + Vector2(-100, 100), Data.FOES[a.kind].name, 1, 200, 18))
	await _shot("monsters2")
	others.visible = false
	var bosses := Node2D.new()
	add_child(bosses)
	bosses.draw.connect(func():
		bosses.draw_rect(Rect2(0, 0, 1280, 720), Color(0.31, 0.29, 0.33))
		var kinds := ["antlion", "ironhorn", "regent", "widowqueen", "falsemoon", "seamstress", "islander"]
		for i in kinds.size():
			var a := Arena.Actor.new()
			a.kind = kinds[i]
			a.radius = Data.FOES[kinds[i]].r
			a.pos = Vector2(160 + 320 * (i % 4), 180 + 340 * (i / 4))
			a.look = Vector2.UP
			a.facing = Vector2.UP
			a.mind = {"state": "fly", "mode": "guard", "stage": 1, "lit": true, "age": 0.0, "dir": Vector2.UP, "mark": a.pos, "t": 1.0}
			Arena.Art.actor(bosses, a, false, false)
			bosses.draw_set_transform(Vector2.ZERO)
			bosses.draw_string(ThemeDB.fallback_font, a.pos + Vector2(-120, 160), Data.FOES[a.kind].name, 1, 240, 18))
	await _shot("monsters3")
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
	arena.queue_free()
	_new_run("beetle")
	for at in [Vector2(-2600, 1760), Vector2(-2700, 300), Vector2(2550, 1300), Vector2(2450, -950)]:
		arena.load_area("bloom", "", at)
		arena.me.reborn_t = 99.0
		await _wait(1.0)
		var calls := 0.0
		var process := 0.0
		for i in 60:
			await get_tree().process_frame
			calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			process += Performance.get_monitor(Performance.TIME_PROCESS)
		print("PERF Bloom at %s: %.0f draw calls, %.1f ms process, %d bugs" % [at, calls / 60.0, process / 60.0 * 1000.0, arena.actors.size()])
	get_tree().quit()


## Cross the region in each camera, then exercise both shared underground entrances.
## scripts/run_hidden.ps1 -Test shrineshots   the Dew Pond's spring, the Shrine of Metamorphosis and the wrapping.
func _shrine_shots() -> void:
	shots = true
	Game.persist = false
	Game.data.three = true
	Game.data.great_wilds = Run.fresh("earth", 7, true)
	start_adventure("great_wilds")
	await _wait(1.0)
	var spot := {}
	for s in Arena.World.AREAS[arena.area].spots:
		if s.kind == "shrine":
			spot = s
	arena.intro_t = 0
	arena.fade = 0
	var me = arena.me
	me.reborn_t = 600.0
	for mode in 3:
		arena.bloom_camera = mode
		for view in [["shrine", spot.at + Vector2(0, 190)], ["spring", spot.at + Vector2(0, 168 + 230)]]:
			me.pos = view[1]
			me.facing = Vector2.UP
			me.look = Vector2.UP
			arena.cam.position = me.pos
			await _wait(0.8)
			arena.banner_t = 0
			await _shot("%s_%d" % [view[0], mode])
	arena.bloom_camera = 1
	me.pos = spot.at
	await _wait(0.6)
	me.pos = spot.at + Vector2(0, 80)
	for i in 600:  # the choice comes once nothing is hunting you
		if arena.overlay == "twist":
			break
		for a in arena.actors:
			if a.team != me.team:
				a.alive = false
		await get_tree().process_frame
	print("SHRINE choice open: ", arena.overlay == "twist")
	if arena.overlay == "twist":
		var page = arena.pause_layer.get_child(0)
		for at in [["start", 0.5], ["half", 0.8], ["wrapped", 2.0]]:
			await _wait(at[1])
			await _shot("wrap_" + at[0])
		page._choose(0)
		await _wait(0.45)
		await _shot("wrap_split")
		await _wait(0.45)
		await _shot("wrap_out")
		await _wait(1.0)
	print("SHRINE done: ", arena.overlay == "" and not arena.paused)
	get_tree().quit()


func _first_meadow_test() -> void:
	Game.persist = false
	Game.data.three = true
	var render := OS.get_cmdline_user_args().has("--render")
	if render:
		show_title()
		await _shot("first_title")
		show_wilds()
		await _shot("first_menu")
	Game.data.adventure = Run.fresh("grass", 99)
	Game.data.great_wilds = Run.fresh("beetle", 7, true)
	start_adventure("great_wilds")
	arena.set_process(false)
	var land: Dictionary = Arena.World.AREAS.first_meadow
	print("FIRST ", land.sites.size(), " sites, ", land.camps.size(), " camps, ", land.paths.size(), " paths, ", land.f.size(), " features")
	var failures := []
	var check := func(test: bool, label: String):
		if not test:
			failures.append(label)
	check.call(land.half * 2 == Vector2(14400,9600) and land.sites.size() == 48 and land.camps.size() >= 100, "layout")
	var designs := Arena.World.First.sites()
	for id in designs:
		check.call(Arena.World.SITES[id].name == designs[id].name, id)
	arena.intro_t = 0
	arena.fade = 0
	arena.me.facing = Vector2.RIGHT
	arena.me.look = Vector2.RIGHT
	for mode in 3:
		if render and mode > 0:
			arena.cycle_camera()
			check.call(arena.camera_mode() == mode, "cycle %d" % mode)
		else:
			arena.bloom_camera = mode
		for p in [land.sites[47].at, land.sites[20].at, land.start]:
			arena.me.pos = p
			arena.cam.position = p
			arena.stir_t = 0
			arena._stir(0.3)
			arena.banner_t = 0
			arena.queue_redraw()
			var key := Arena.Maps.chunk_at(p)
			if render:
				for frame in 5:
					await get_tree().process_frame
				check.call(arena.can_switch_camera() and arena.view3d.meadow.beds.has(key), "vegetation %d at %s" % [mode, key])
			check.call(arena.ground_tiles.has(key) and arena.map.active_chunks.has(key), "ground %d at %s" % [mode, key])
		if render:
			await _shot("first_%d" % mode)
	await _meadow_life_check(land, check, render)
	await _discovery_check(land, check, render)
	await _town_check(land, check, render)
	await _quest_check(check, render)
	await _under_check(check, render)
	await _legacy_check(check, render)
	await _woodland_check(check, render)
	await _fen_check(check, render)
	arena.bloom_camera = 1  # the screenshots above move it; this is about it being remembered
	arena.cycle_camera()
	arena._snapshot_camps()
	arena.load_area("warren", "", Vector2(0,-480))
	arena.travel_to = "n"
	arena._process(0.033)
	check.call(arena.area == "first_meadow" and arena.me.pos.distance_to(land.sites[3].at) < 250, "warren exit")
	Run.save(arena)
	_on_adventure_finished("quit")
	Game.data.great_wilds = JSON.parse_string(JSON.stringify(Game.data.great_wilds))
	start_adventure("great_wilds")
	check.call(arena.area == "first_meadow" and arena.bloom_camera == 2 and arena.me.pos.distance_to(land.sites[3].at) < 250, "resume")
	arena.set_process(false)
	var gate: Vector2 = land.sites[47].at
	var w: Dictionary = arena.world_state()
	for chest in land.chests.filter(func(c): return c.major).slice(0, 3):
		arena.me.pos = gate
		arena._keep_in_area(arena.me)
		check.call(arena.link_to.is_empty(), "closed gate")
		w.cleared.append_array(Arena.World.guards("first_meadow", chest))
		arena._open(chest)
		check.call((Data.ULTIMATE in Run.open_slots(arena.adv)) == (w.petals >= 2), "ultimate")
	arena._keep_in_area(arena.me)
	# A random rare chest can open a modal twist choice on the next tick.
	arena.adv["prizes"] = []
	check.call(w.petals == 3 and arena.link_to.get("to", "") == "den", "three petals")
	arena._process(0.033)
	check.call(arena.area == "den" and arena.boss_ref != null and Run.last_world(arena.adv), "boss")
	arena.travel_to = "s"
	arena._process(0.033)
	check.call(arena.area == "first_meadow" and arena.me.pos.distance_to(gate) < 250, "den exit")
	_on_adventure_finished("won")
	check.call(Run.saved("great_wilds").is_empty() and Run.saved().seed == 99, "separate slots")

	var ok := failures.is_empty()
	print("FIRST failures ", failures)
	print("FIRST ", "OK" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)


## The Ancient Woodland: its layout, the pass, its own people and finds, hazards, boss and way back.
func _woodland_check(check: Callable, render: bool) -> void:
	var Wood = preload("res://woodland.gd")
	var World = preload("res://world.gd")
	var meadow: Dictionary = World.AREAS.first_meadow
	var wood: Dictionary = World.AREAS.woodland
	var species: Array = preload("res://wildlife.gd").ROSTERS.woodland
	print("WOOD ", wood.sites.size(), " sites, ", wood.camps.size(), " camps, ", wood.f.size(), " features, ", wood.hazards.size(), " hazards")
	check.call(wood.sites.size() == 48 and wood.camps.size() >= 100 and wood.towns.size() == 2 and wood.quests.size() == 4, "woodland layout")
	check.call(wood.finds.landmarks.size() == 8 and wood.finds.seeds.size() == 24 and wood.finds.rares.size() == 4, "woodland finds")
	var ids := func(land: Dictionary) -> Array:
		var out: Array = land.sites.map(func(s): return s.id)  # sites and finds are remembered in different lists
		for kind in ["landmarks", "clearings", "puzzles", "burrows", "seeds", "rares"]:
			out.append_array(land.finds[kind].map(func(o): return "find " + o.id))
		return out
	var theirs: Array = ids.call(meadow)
	var shared: Array = ids.call(wood).filter(func(id): return id in theirs)
	check.call(shared.is_empty(), "no id is used by both regions %s" % [shared])
	var cast := {}
	for camp in wood.camps:
		for kind in camp[2]:
			cast[kind] = true
	check.call(species.all(func(k): return cast.has(k)) and not cast.has("imp") and not cast.has("leaf_nipper"), "its own creatures %s" % [cast.keys()])
	check.call(wood.sites.filter(func(s): return s.major).size() == 4 and wood.chests.filter(func(c): return c.major).size() == 4, "four great sites")
	var keep_adv: Dictionary = arena.adv.duplicate(true)
	var w: Dictionary = arena.world_state()
	arena.set_process(false)
	var still := func(p: Vector2):
		arena.me.alive = true
		arena.me.hp = arena.me.max_hp
		arena.me.pos = p
		arena.me.placed = false
		arena.cam.position = p
		arena.map.follow(p)
		arena.stir_t = 0.0
		arena._stir(0.3)
	arena.load_area("first_meadow", "", Wood.PASS_OUT - Vector2(260, 0))
	arena.paused = false
	arena.overlay = ""
	# The pass is shut until the Orchid Mantis falls.
	w.boss = false
	arena.me.pos = Wood.PASS_OUT
	arena._keep_in_area(arena.me)
	check.call(arena.link_to.is_empty(), "the pass is shut")
	w.boss = true
	arena.me.pos = Wood.PASS_OUT
	arena._keep_in_area(arena.me)
	check.call(arena.link_to.get("to", "") == "woodland", "the pass opens")
	var meadow_fog: String = w.fog
	var meadow_cleared: Array = w.cleared.duplicate()
	arena._process(0.033)
	check.call(arena.area == "woodland" and arena.me.pos.distance_to(Wood.PASS_IN) < 320.0 and arena.land_finds(), "through it")
	arena.me.pos = Vector2(Wood.PASS_IN.x + 700, 0)
	arena._keep_in_area(arena.me)
	check.call(arena.link_to.is_empty(), "arriving does not send you back")
	check.call(w.fogs.first_meadow == meadow_fog, "the meadow's map is kept")
	for k in [0, 1]:
		still.call(wood.towns[k].at + Vector2(0, 260))
		if render:
			arena.bloom_camera = k * 1
			arena.banner_t = 0
			arena.fade = 0.0
			await _shot("wood_village_%d" % k)
	arena.toggle_pause() if arena.paused else null
	# A district's story, start to finish.
	var Town = preload("res://town.gd")
	var Quests = preload("res://quests.gd")
	w.town = w.get("town", {})
	w.town["4"] = 2
	check.call(Quests.open(w, "roots") and not Quests.open(w, "rot"), "stories wait for their village")
	Quests.accept(w, "roots")
	for p in wood.quests.roots[0].points:
		still.call(p)
		Quests.step(arena, 0.1)
	check.call(Quests.met(wood, w, "woodland", "roots"), "the lamps are lit")
	check.call(not Quests.finish(wood, w, "woodland", "roots").is_empty(), "and paid for")
	Quests.accept(w, "roots")
	still.call(wood.quests.roots[1].at + Vector2(0, 500))
	check.call(arena.actors.any(func(a): return a.title == "The Sawjaw"), "the Sawjaw appears")
	w.cleared.append("woodland#%d" % wood.quests.roots[1].camp)
	check.call(Quests.met(wood, w, "woodland", "roots"), "and can be beaten")
	# Hazards.
	arena.actors = arena.actors.filter(func(a): return a.team == 0)
	var puff: Dictionary = wood.hazards[0]
	var at_index := 0
	still.call(puff.p)
	w.puffs = {}
	arena.burst = {}
	Wood.step(arena)
	check.call(w.puffs.has(str(at_index)), "a puffball swells when brushed")
	var whole: float = arena.me.hp
	w.clock = float(w.get("clock", 0.0)) + 1.0
	arena.me.dodge_t = 0.0
	arena.me.reborn_t = 0.0
	Wood.step(arena)
	check.call(arena.me.hp < whole and arena.me.slow_t > 0.0, "and bursts")
	var fall: Dictionary = wood.hazards.filter(func(h): return h.t == "fall")[0]
	still.call(fall.p)
	arena.me.slow_t = 0.0
	arena.burst = {}
	w.clock = fall.period * 10.0 - fall.phase - 0.5
	Wood.step(arena)
	if render:
		arena.bloom_camera = 0
		arena.banner_t = 0
		arena.fade = 0.0
		arena.queue_redraw()
		await _shot("wood_hazard")
	whole = arena.me.hp
	w.clock += 1.0
	Wood.step(arena)
	check.call(arena.me.hp < whole, "dead wood falls")
	# The creatures fight.
	var spot: Vector2 = wood.sites[18].at + Vector2(0, 900)  # open ground between sites
	still.call(spot)
	arena.actors = arena.actors.filter(func(a): return a.team == 0)
	var pack: Array = arena._ambush({"bark_skitter": 1, "sap_weevil": 1, "spore_mite": 1, "timber_borer": 1}, spot + Vector2(0, -190), 90.0)
	check.call(pack.size() == 4, "a woodland pack")
	for foe in pack:
		foe.awake = true
		foe.hp = foe.max_hp * 0.8
	arena.me.facing = Vector2.UP
	arena.fade = 0.0
	arena.intro_t = 0.0
	arena.set_process(true)
	for mode in 3:
		if render:
			arena.bloom_camera = mode
			await _wait(0.5)
			arena.me.hp = arena.me.max_hp
			arena.banner_t = 0
			await _shot("wood_fight_%d" % mode)
	var before: float = arena.me.hp
	for i in 60:
		await get_tree().process_frame
		if not render:
			arena._process(0.05)
	arena.set_process(false)
	check.call(arena.shots.size() + arena.zones.size() > 0 or arena.me.hp < before, "they attack")
	arena.actors = arena.actors.filter(func(a): return a.team == 0)
	arena.shots.clear()
	arena.zones.clear()
	if render:
		# Frame rate once settled, meadow against woodland, on open ground.
		for region in ["first_meadow", "woodland"]:
			var land: Dictionary = World.AREAS[region]
			arena.load_area(region, "", land.sites[18].at + Vector2(0, 900))
			arena.set_process(true)
			for mode in 3:
				arena.bloom_camera = mode
				await _wait(3.0)
				var total := 0.0
				for i in 60:
					await get_tree().process_frame
					total += get_process_delta_time()
				print("PERF ", region, " view ", mode, "  ", snappedf(60.0 / total, 1.0), " fps  draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "  tris ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			arena.set_process(false)
		arena.load_area("woodland", "", spot)
	# Three hearts open the way to the boss.
	arena.bloom_camera = 0
	var gate: Dictionary = wood.sites.filter(func(s): return s.id.begins_with("w_gate"))[0]
	still.call(gate.at)
	arena._keep_in_area(arena.me)
	check.call(arena.link_to.is_empty(), "the stair is shut")
	var petals: int = w.petals
	for chest in wood.chests.filter(func(c): return c.major).slice(0, 3):
		still.call(chest.at)
		w.cleared.append_array(World.guards("woodland", chest))
		arena._open(chest)
		arena.adv["prizes"] = []
		if arena.paused:
			arena.toggle_pause()
	check.call(arena.goal_count() == 3 and w.petals == petals, "three hearts, counted apart from petals")
	arena.me.pos = gate.at
	arena._keep_in_area(arena.me)
	check.call(arena.link_to.get("to", "") == "rotheart", "the stair opens")
	arena.actors = arena.actors.filter(func(a): return a.team == 0)
	arena._process(0.033)
	check.call(arena.area == "rotheart" and arena.boss_ref != null and arena.boss_ref.kind == "thousandfoot", "Old Thousandfoot waits")
	var boss = arena.boss_ref
	arena.me.pos = boss.pos + Vector2(0, 260)
	arena.me.placed = false
	arena.set_process(true)
	var states := {}
	for i in 900:
		arena.me.alive = true
		arena.me.hp = arena.me.max_hp
		if i == 300:
			boss.hp = boss.max_hp * 0.6
		if i == 600:
			boss.hp = boss.max_hp * 0.25
		if render:
			if i % 9 == 0:
				await get_tree().process_frame
		arena._process(0.033)
		states[boss.mind.state] = true
		if arena.paused:
			arena.overlay = ""
			arena.toggle_pause()
		if render and i in [200, 640]:
			arena.banner_t = 0
			arena.bloom_camera = 0 if i == 200 else 1
			await _shot("wood_boss_%d" % i)
	check.call(["hunt", "windup", "charge", "coil", "burrow", "rest"].all(func(s): return states.has(s)) and boss.mind.stage == 3, "it does all it can %s" % [states.keys()])
	arena.bloom_camera = 0
	boss.under = false
	boss.reborn_t = 0.0
	arena.hit(boss, boss.max_hp * 3.0, Vector2.ZERO, arena.me)
	arena.set_process(false)
	arena._process(0.033)
	check.call(not boss.alive and w.get("wood_boss", false) and arena.result == "" and arena.end_t < 0.0, "beating it does not end the expedition")
	arena.adv["prizes"] = []
	if arena.paused:
		arena.toggle_pause()
	arena.travel_to = "s"
	arena._process(0.033)
	check.call(arena.area == "woodland" and arena.me.pos.distance_to(gate.at) < 260.0, "back out")
	# Down to the Rootways and up again, then home to the meadow.
	var down: Dictionary = wood.links.filter(func(l): return l.to == "underroot")[0]
	arena.actors = arena.actors.filter(func(a): return a.team == 0)
	still.call(down.box.get_center())
	arena._keep_in_area(arena.me)
	arena._process(0.033)
	check.call(arena.area == "underroot", "down from the woodland")
	var up: Dictionary = World.AREAS.underroot.links.filter(func(l): return l.to == "woodland")[0]
	arena.actors = arena.actors.filter(func(a): return a.team == 0)
	arena.me.pos = up.box.get_center()
	arena.me.placed = false
	arena._keep_in_area(arena.me)
	arena._process(0.033)
	check.call(arena.area == "woodland", "and up again")
	Run.save(arena)
	var saved = JSON.parse_string(JSON.stringify(arena.adv.world))
	check.call(saved.at == "woodland" and saved.wood_boss and int(saved.heartwood) == 3 and saved.fogs.has("first_meadow"), "it all saves")
	arena.load_area("first_meadow", "", Wood.PASS_OUT - Vector2(260, 0))
	check.call(arena.area == "first_meadow" and w.cleared.has(meadow_cleared[0]) if not meadow_cleared.is_empty() else arena.area == "first_meadow", "the meadow is as you left it")
	if render:
		arena.bloom_camera = 1
		arena.me.facing = Vector2.RIGHT
		arena.me.look = Vector2.RIGHT
		still.call(Wood.PASS_OUT - Vector2(330, 0))
		arena.banner_t = 0
		arena.fade = 0.0
		await _shot("wood_pass")
		arena.bloom_camera = 0
		arena.load_area("woodland", "", wood.sites[9].at + Vector2(0, 200))
		arena.banner_t = 0
		arena.fade = 0.0
		await _shot("wood_overhead")
		arena.bloom_camera = 2
		arena.banner_t = 0
		arena.fade = 0.0
		await _shot("wood_first")
		arena.load_area("first_meadow", "", Wood.PASS_OUT - Vector2(260, 0))
	arena.adv.clear()  # the same dictionary the arena and your bug hold
	arena.adv.merge(keep_adv)
	arena.adv.world.at = "first_meadow"
	arena.adv.world.boss = false


## The Midnight Fen: its layout, the pass from the woodland, its people and finds, hazards, boss and way back.
func _fen_check(check: Callable, render: bool) -> void:
	var Marsh = preload("res://fenland.gd")
	var World = preload("res://world.gd")
	var Town = preload("res://town.gd")
	var Quests = preload("res://quests.gd")
	var wood: Dictionary = World.AREAS.woodland
	var fen: Dictionary = World.AREAS.marsh
	var species: Array = preload("res://wildlife.gd").ROSTERS.fen
	print("FEN ", fen.sites.size(), " sites, ", fen.camps.size(), " camps, ", fen.f.size(), " features, ", fen.hazards.size(), " hazards")
	check.call(fen.sites.size() == 48 and fen.camps.size() >= 90 and fen.towns.size() == 2 and fen.quests.size() == 4, "fen layout")
	check.call(fen.finds.landmarks.size() == 8 and fen.finds.seeds.size() == 24 and fen.finds.rares.size() == 4, "fen finds")
	var ids := func(land: Dictionary) -> Array:
		var out: Array = land.sites.map(func(s): return s.id)
		for kind in ["landmarks", "clearings", "puzzles", "burrows", "seeds", "rares"]:
			out.append_array(land.finds[kind].map(func(o): return "find " + o.id))
		return out
	for other in [World.AREAS.first_meadow, wood]:
		var theirs: Array = ids.call(other)
		var shared: Array = ids.call(fen).filter(func(id): return id in theirs)
		check.call(shared.is_empty(), "no id is shared with %s %s" % [other.name, shared])
	var cast := {}
	for camp in fen.camps:
		for kind in camp[2]:
			cast[kind] = true
	check.call(species.all(func(k): return cast.has(k)) and cast.has("lure") and not cast.has("imp"), "fen creatures %s" % [cast.keys()])
	check.call(fen.sites.filter(func(s): return s.major).size() == 4 and fen.chests.filter(func(c): return c.major).size() == 4, "four great sites")
	var keep_adv: Dictionary = arena.adv.duplicate(true)
	var w: Dictionary = arena.world_state()
	arena.set_process(false)
	var still := func(p: Vector2):
		arena.me.alive = true
		arena.me.hp = arena.me.max_hp
		arena.me.pos = p
		arena.me.placed = false
		arena.cam.position = p
		arena.map.follow(p)
		arena.stir_t = 0.0
		arena._stir(0.3)
	var hush := func():
		arena.actors = arena.actors.filter(func(a): return a.team == 0)
		arena.shots.clear()
		arena.zones.clear()
	var shot := func(label: String, mode: int):
		arena.bloom_camera = mode
		arena.banner_t = 0
		arena.fade = 0.0
		arena.queue_redraw()
		await _shot(label)
	arena.load_area("woodland", "", Marsh.PASS_OUT - Vector2(260, 0))
	arena.paused = false
	arena.overlay = ""
	w.wood_boss = false
	arena.me.pos = Marsh.PASS_OUT
	arena._keep_in_area(arena.me)
	check.call(arena.link_to.is_empty(), "the way to the fen is shut")
	w.wood_boss = true
	arena.me.pos = Marsh.PASS_OUT
	arena._keep_in_area(arena.me)
	check.call(arena.link_to.get("to", "") == "marsh", "and opens")
	arena._process(0.033)
	check.call(arena.area == "marsh" and arena.me.pos.distance_to(Marsh.PASS_IN) < 320.0 and arena.land_finds() and arena.map.fen != null, "into the fen")
	arena.me.pos = Vector2(Marsh.PASS_IN.x + 700, 0)
	arena._keep_in_area(arena.me)
	check.call(arena.link_to.is_empty(), "arriving does not send you back")
	for k in 2:
		still.call(fen.towns[k].at + Vector2(0, 260))
		hush.call()
		if render:
			await shot.call("fen_village_%d" % k, k)
	w.town = w.get("town", {})
	w.town["8"] = 2
	check.call(Quests.open(w, "reeds") and not Quests.open(w, "tide"), "fen stories wait for their village")
	Quests.accept(w, "reeds")
	for p in fen.quests.reeds[0].points:
		still.call(p)
		Quests.step(arena, 0.1)
	check.call(Quests.met(fen, w, "marsh", "reeds") and not Quests.finish(fen, w, "marsh", "reeds").is_empty(), "the beacons are lit and paid for")
	check.call(int(Town.def_of(9).pack.bog_lantern) == 1 and Town.def_of(4).name == "Mosslight", "villages by district")
	# Mire and wisps.
	hush.call()
	var mire: Dictionary = fen.hazards.filter(func(h): return h.t == "mire")[0]
	still.call(mire.p)
	hush.call()
	Marsh.step(arena)
	check.call(arena.me.wade < 1.0, "mire slows")
	if render:
		await shot.call("fen_mire", 0)
	still.call(mire.p + Vector2(mire.r + 60.0, 0))
	hush.call()
	Marsh.step(arena)
	check.call(arena.me.wade == 1.0, "and lets go")
	var wisp: Dictionary = fen.hazards.filter(func(h): return h.t == "wisp")[0]
	var clock: float = float(w.get("clock", 0.0))
	still.call(Marsh.wisp_at(wisp, clock))
	hush.call()
	arena.burst = {}
	arena.me.dodge_t = 0.0
	arena.me.reborn_t = 0.0
	var whole: float = arena.me.hp
	Marsh.step(arena)
	check.call(arena.me.hp < whole, "a wisp burns")
	# The four great sites keep their rules.
	for key in ["lanterns", "cathedral", "mirrorpool", "festival"]:
		var site: Dictionary = fen.sites.filter(func(s): return s.id.begins_with(key + " "))[0]
		still.call(site.at + Vector2(0, 120))
		for i in 4:
			arena._process(0.033)
		hush.call()
		if render:
			await shot.call("fen_" + key, {"lanterns": 0, "cathedral": 1, "mirrorpool": 0, "festival": 2}[key])
	# The creatures fight.
	var spot: Vector2 = fen.sites[18].at + Vector2(0, 900)
	still.call(spot)
	hush.call()
	var pack: Array = arena._ambush({"wick_skipper": 1, "lantern_fly": 1, "dew_mender": 1, "bog_lantern": 1}, spot + Vector2(0, -190), 90.0)
	check.call(pack.size() == 4, "a fen pack")
	for foe in pack:
		foe.awake = true
		foe.hp = foe.max_hp * 0.8
	arena.me.facing = Vector2.UP
	arena.fade = 0.0
	arena.intro_t = 0.0
	arena.set_process(true)
	for mode in 3:
		if render:
			arena.bloom_camera = mode
			await _wait(0.5)
			arena.me.hp = arena.me.max_hp
			await shot.call("fen_fight_%d" % mode, mode)
	var before: float = arena.me.hp
	for i in 60:
		await get_tree().process_frame
		if not render:
			arena._process(0.05)
	arena.set_process(false)
	check.call(arena.shots.size() + arena.zones.size() > 0 or arena.me.hp < before, "they attack")
	hush.call()
	if render:
		for region in ["woodland", "marsh"]:
			var land: Dictionary = World.AREAS[region]
			arena.load_area(region, "", land.sites[18].at + Vector2(0, 900))
			arena.set_process(true)
			for mode in 3:
				arena.bloom_camera = mode
				await _wait(3.0)
				var total := 0.0
				for i in 60:
					await get_tree().process_frame
					total += get_process_delta_time()
				print("PERF ", region, " view ", mode, "  ", snappedf(60.0 / total, 1.0), " fps  draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			arena.set_process(false)
		arena.load_area("marsh", "", spot)
	# Three moon drops, the stair, the False Moon.
	arena.bloom_camera = 0
	var gate: Dictionary = fen.sites.filter(func(s): return s.id.begins_with("m_gate"))[0]
	still.call(gate.at)
	arena._keep_in_area(arena.me)
	check.call(arena.link_to.is_empty(), "the sunken stair is shut")
	for chest in fen.chests.filter(func(c): return c.major).slice(0, 3):
		still.call(chest.at)
		hush.call()
		w.cleared.append_array(World.guards("marsh", chest))
		arena._open(chest)
		arena.adv["prizes"] = []
		if arena.paused:
			arena.toggle_pause()
	check.call(arena.goal_count() == 3 and int(w.moondrops) == 3, "three moon drops")
	arena.me.pos = gate.at
	arena._keep_in_area(arena.me)
	check.call(arena.link_to.get("to", "") == "drownedmoon", "the stair opens")
	hush.call()
	arena._process(0.033)
	check.call(arena.area == "drownedmoon" and arena.boss_ref != null and arena.boss_ref.kind == "falsemoon", "the False Moon waits")
	var boss = arena.boss_ref
	arena.me.pos = boss.pos + Vector2(0, 260)
	arena.me.placed = false
	arena.set_process(true)
	for i in 300:
		arena.me.alive = true
		arena.me.hp = arena.me.max_hp
		if i == 150:
			boss.hp = boss.max_hp * 0.5
		if render and i % 9 == 0:
			await get_tree().process_frame
		arena._process(0.033)
		if arena.paused:
			arena.overlay = ""
			arena.toggle_pause()
	if render:
		await shot.call("fen_boss", 0)
	boss.reborn_t = 0.0
	boss.mind.moons.clear()
	arena.hit(boss, boss.max_hp * 5.0, Vector2.ZERO, arena.me)
	arena.set_process(false)
	arena._process(0.033)
	check.call(not boss.alive and w.get("fen_boss", false) and arena.result == "" and arena.end_t < 0.0, "beating it does not end the expedition")
	arena.adv["prizes"] = []
	if arena.paused:
		arena.toggle_pause()
	arena.travel_to = "s"
	arena._process(0.033)
	check.call(arena.area == "marsh" and arena.me.pos.distance_to(gate.at) < 260.0, "back out")
	var down: Dictionary = fen.links.filter(func(l): return l.to == "underroot")[0]
	hush.call()
	still.call(down.box.get_center())
	arena._keep_in_area(arena.me)
	arena._process(0.033)
	check.call(arena.area == "underroot", "down from the fen")
	var up: Dictionary = World.AREAS.underroot.links.filter(func(l): return l.to == "marsh")[0]
	hush.call()
	arena.me.pos = up.box.get_center()
	arena.me.placed = false
	arena._keep_in_area(arena.me)
	arena._process(0.033)
	check.call(arena.area == "marsh", "and up again")
	Run.save(arena)
	var saved = JSON.parse_string(JSON.stringify(arena.adv.world))
	check.call(saved.at == "marsh" and saved.fen_boss and int(saved.moondrops) == 3 and saved.fogs.has("first_meadow"), "it all saves")
	if render:
		await shot.call("fen_first", 2)
		await shot.call("fen_overhead", 0)
	arena.bloom_camera = 0
	arena.load_area("first_meadow", "", Vector2(-6000, 4000))
	check.call(arena.area == "first_meadow" and arena.map.fen == null, "home again")
	arena.adv.clear()
	arena.adv.merge(keep_adv)
	arena.adv.world.at = "first_meadow"
	arena.adv.world.boss = false


## Everything there is to discover, the map, travel and what is saved.
func _discovery_check(land: Dictionary, check: Callable, render: bool) -> void:
	var Discovery = preload("res://discovery.gd")
	var World = preload("res://world.gd")
	var finds: Dictionary = land.finds
	arena.bloom_camera = 0
	arena.world_state().found = []
	arena.world_state().marks = []
	arena.world_state().guide = []
	check.call(finds.landmarks.size() == 8 and finds.clearings.size() == 8 and finds.puzzles.size() == 4 and finds.seeds.size() == 24 and finds.rares.size() == 4 and finds.burrows.size() == 2, "all the discoveries are placed")
	var spots: Array = []
	for kind in ["landmarks", "clearings", "puzzles", "seeds", "rares"]:
		for one in finds[kind]:
			spots.append(one.at)
	for one in finds.burrows:
		spots.append_array(one.ends)
	var bad := spots.filter(func(p): return land.f.any(func(f):
		if f.t in ["pit", "high"]:
			return f.box.has_point(p)
		return f.t == "rock" and not f.has("landmark") and p.distance_to(f.p) < f.r))
	check.call(bad.is_empty(), "none is in a pit, on a ledge or inside a rock (%d)" % bad.size())
	World.prepare(int(arena.adv.seed), true)
	var again: Dictionary = World.AREAS.first_meadow
	check.call(again.finds.landmarks.map(func(o): return o.at) == finds.landmarks.map(func(o): return o.at) and again.camps.size() == land.camps.size(), "the same seed hides them in the same places")
	World.AREAS.first_meadow = land
	var go := func(p: Vector2):
		for a in arena.actors:
			if a.team != 0:
				a.alive = false
		arena.me.pos = p
		arena.me.placed = false
		arena.cam.position = p
		arena.map.follow(p)
		arena._stir(0.3)
		arena.me.pos = p
		arena.me.placed = false
		arena.banner_t = 0.0
		Discovery.step(arena)
	var has := func(id: String) -> bool: return arena.world_state().found.has(id)
	var xp_before: int = arena.adv.xp + arena.adv.level * 1000
	go.call(finds.landmarks[0].at + Vector2(0, 100))
	check.call(has.call("land 0") and arena.adv.xp + arena.adv.level * 1000 > xp_before, "a landmark is discovered and rewarded")
	go.call(finds.clearings[0].at)
	check.call(has.call("cache 0"), "a hidden cache opens")
	go.call(finds.seeds[0].at)
	check.call(has.call("seed 0"), "a glimmer seed is collected")
	var puzzle: Dictionary = finds.puzzles[0]
	var by_order: Array = puzzle.stones.duplicate()
	by_order.sort_custom(func(a, b): return a.pips < b.pips)
	go.call(by_order[1].at)
	go.call(puzzle.at)
	check.call(not has.call("puzzle 0") and arena.puzzle_done.get("puzzle 0", 0) == 0, "the wrong stone starts it again")
	var jelly: int = arena.adv.jelly
	for stone in by_order:
		go.call(stone.at)
		go.call(puzzle.at)
	check.call(has.call("puzzle 0") and arena.adv.jelly == jelly + 1, "the stones in order pay royal jelly")
	var burrow: Dictionary = finds.burrows[0]
	go.call(burrow.ends[0])
	check.call(arena.me.pos.distance_to(burrow.ends[1]) < 200.0 and has.call("burrow 0"), "a burrow comes out at its other end")
	Discovery.step(arena)
	check.call(arena.me.pos.distance_to(burrow.ends[1]) < 200.0, "and does not throw you straight back")
	go.call(land.start)
	var rare: Dictionary = finds.rares[0]
	arena.me.pos = rare.at + Vector2(0, 700)
	arena.me.placed = false
	arena.map.follow(arena.me.pos)
	arena._stir(0.3)
	var id: String = World.camp_id("first_meadow", rare.camp)
	var beasts: Array = arena.actors.filter(func(a): return a.alive and a.camp == id)
	check.call(beasts.size() == 1 and beasts[0].elite and beasts[0].title == rare.name, "the rare bug waits")
	if not beasts.is_empty():
		arena.world_state().cleared.append(id)
		Discovery.step(arena)
		check.call(has.call("rare 0"), "beating it is recorded")
	# The map: open, mark, guide, travel, close.
	go.call(land.start)
	arena.paused = false
	var key := InputEventKey.new()
	key.physical_keycode = KEY_M
	key.pressed = true
	arena._unhandled_input(key)
	await get_tree().process_frame
	check.call(arena.paused and arena.overlay == "map", "M opens the map")
	var page = arena.pause_layer.get_child(0)
	page.cursor = finds.landmarks[0].at
	page.do("Marker")
	check.call(arena.world_state().marks.size() == 1, "a marker is placed")
	page.do("Guide me")
	check.call(arena.world_state().guide.size() == 2, "a place to be guided to")
	page.do("Marker")
	check.call(arena.world_state().marks.is_empty(), "and the marker taken off")
	page.do("Marker")
	page.cursor = finds.landmarks[1].at
	page.do("Travel")
	check.call(arena.overlay == "map", "no travel to a landmark not yet found")
	if render:
		arena.set_process(true)
		await _wait(0.5)
		await _shot("find_map")
		arena.set_process(false)
	page.cursor = finds.landmarks[0].at
	page.do("Travel")
	check.call(not arena.paused and arena.me.pos.distance_to(finds.landmarks[0].at) < 260.0, "fast travel to a found landmark")
	var back := InputEventJoypadButton.new()
	back.button_index = JOY_BUTTON_BACK
	back.pressed = true
	arena._unhandled_input(back)
	await get_tree().process_frame
	check.call(arena.overlay == "map", "a controller opens the map")
	arena.pause_layer.get_child(0).do("Close")
	check.call(not arena.paused and arena.overlay == "", "and closes it")
	var saved = JSON.parse_string(JSON.stringify(arena.adv.world))
	check.call(saved.found.has("puzzle 0") and saved.marks.size() == 1 and saved.has("guide"), "discoveries and markers are saved")
	if not render:
		arena.bloom_camera = 2
		return
	arena.world_state().found = []
	start_adventure("great_wilds")  # back in 3D after the flat-graphics shot
	await _wait(0.6)
	arena.set_process(true)
	var views := {"mark": finds.landmarks[0].at + Vector2(0, 330), "clear": finds.clearings[0].at + Vector2(0, 260), "stones": finds.puzzles[0].at + Vector2(0, 330)}
	for name in views:
		for mode in [0, 2]:
			arena.bloom_camera = mode
			arena.world_state().found = ["land 0"]
			for a in arena.actors:
				if a.team != 0:
					a.alive = false
			arena.me.pos = views[name]
			arena.me.placed = false
			arena.me.facing = Vector2.UP
			arena.me.look = Vector2.UP
			arena.map.follow(views[name])
			arena._stir(0.3)
			arena.cam.position = views[name]
			arena.world_state().guide = [finds.landmarks[1].at.x, finds.landmarks[1].at.y]
			arena.me.reborn_t = 99.0
			arena.banner_t = 0.0
			await _wait(1.2)
			await _shot("find_%s_%d" % [name, mode])
			print("PERF find %s %d: %d fps, %d triangles" % [name, mode, Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	arena.set_process(false)
	arena.world_state().guide = []
	arena.bloom_camera = 2


## Villages: where they stand, talking, services, their troubles and what is saved.
## What carries over and what does not: unlocks, bringing an ability, relics, tempering, growth.
func _legacy_check(check: Callable, render: bool) -> void:
	var held: Dictionary = {"unlocked": Game.data.get("unlocked", []).duplicate(), "abilities": Game.data.get("abilities", []).duplicate()}
	Game.data["unlocked"] = []
	Game.data["abilities"] = []
	var keep_adv: Dictionary = arena.adv.duplicate(true)
	var w: Dictionary = arena.world_state()
	for key in ["quest", "chests", "found"]:
		w[key] = {} if key == "quest" else []
	for key in ["relics", "worn"]:
		arena.adv.erase(key)
	for slot in range(1, Data.SLOTS):
		arena.adv.kits[0][slot] = ""
	arena.me.alive = true
	Legacy.step(arena)
	check.call(Run.unlocked().size() == 3 and Legacy.bringable().is_empty(), "nothing is unlocked to begin with")
	w.quest = {"vale": {"done": true}, "honey": {"done": true}, "thistle": {"done": true}, "heights": {"done": true}}
	w.chests = Legacy.HOARD_BUGS.keys()
	w.found = ["rare 0", "rare 1", "rare 2", "rare 3"]
	Legacy.step(arena)
	check.call(Run.unlocked().size() == Data.BUGS.size(), "eight deeds unlock the other eight bugs (%d)" % Run.unlocked().size())
	check.call(arena.pool.size() == Data.BUGS.size(), "and they turn up at once")
	check.call(arena.adv.relics.size() == 8 and arena.adv.worn.size() == 2, "eight relics, two worn")
	Legacy.step(arena)
	check.call(arena.adv.relics.size() == 8 and Game.data.unlocked.size() == 8, "each only once")
	# Relics do what they say.
	arena.adv.worn = []
	Run.apply(arena)
	var hp: float = arena.me.max_hp
	var pace: float = arena.me.speed
	var cool: float = arena.recharge(arena.me, Data.PRIMARY)
	Legacy.wear(arena, "plate")
	Legacy.wear(arena, "tarsus")
	check.call(absf(arena.me.max_hp - hp * 1.2) < 0.5 and absf(arena.me.speed - pace * 1.12) < 0.5, "plate and tarsus")
	Legacy.wear(arena, "gland")
	check.call(arena.adv.worn == ["tarsus", "gland"] and absf(arena.recharge(arena.me, Data.PRIMARY) - cool * 0.88) < 0.01 and absf(arena.me.max_hp - hp) < 0.5, "a third pushes the first off")
	# An ability you have had is remembered, and can start the next expedition.
	var move: String = Data.kit("spider")[Data.MOVEMENT]
	arena.adv.kits[0][Data.MOVEMENT] = move
	Legacy.step(arena)
	check.call(Legacy.bringable() == [move], "an equipped ability is remembered, the primary is not")
	# Tempering.
	check.call(Legacy.temper_price(arena.adv, Data.MOVEMENT) == 40 and Legacy.temper_price(arena.adv, Data.ULTIMATE) == 0, "only what you wear can be tempered")
	arena.adv.levels[0][Data.MOVEMENT] = 3
	check.call(Legacy.temper_price(arena.adv, Data.MOVEMENT) == 0, "three levels and no more")
	arena.adv.levels[0][Data.MOVEMENT] = 1
	Run.apply(arena)
	# The world grows as you do, but Adventure does not change.
	var level: int = arena.adv.level
	arena.adv.level = level + 5
	check.call(Run.foe_health(arena.adv) > 1.2 and Run.foe_damage(arena.adv) <= 1.4, "foes grow with your instar")
	var plain: Dictionary = Run.fresh("beetle", 5)
	plain.level = 6
	check.call(Run.foe_health(plain) == 1.0 and Run.foe_damage(plain) == 1.0, "standard Adventure is as it was")
	arena.adv.level = level
	arena.adv.relics = ["plate", "tarsus", "nectar"]
	if render:
		arena.open_journal()
		await get_tree().process_frame
		await get_tree().process_frame
		var rows: Array = arena.pause_layer.get_child(0).find_children("*", "ScrollContainer", true, false)
		rows[0].scroll_vertical = 5000
		await get_tree().process_frame
		await _shot("relics")
		arena.toggle_pause()
	# A new expedition, bringing it.
	var was = arena
	var saved_slot: Dictionary = Game.data.great_wilds.duplicate(true)
	var chosen: Dictionary = Run.fresh("air", 77, true)
	check.call(chosen.kits[0][Data.MOVEMENT] == "", "a new expedition starts bare")
	if render:
		was.process_mode = Node.PROCESS_MODE_DISABLED
		was.visible = false
		show_wilds()
		await get_tree().process_frame
		await _shot("wilds_menu")
		_choose_bug("great_wilds")
		await get_tree().process_frame
		await get_tree().process_frame
		await _shot("choose_bug")
		_choose_ability("air", "great_wilds")
		await get_tree().process_frame
		await get_tree().process_frame
		await _shot("choose_ability")
		_clear_screen()
		was.process_mode = Node.PROCESS_MODE_INHERIT
		was.visible = true
	_new_run("air", "great_wilds", move)
	check.call(arena.adv.kits[0][Data.MOVEMENT] == move and arena.me.spells[Data.MOVEMENT] == move and arena.me.base == "air", "the brought ability is on the new bug")
	check.call(arena.adv.get("relics", []).is_empty() and arena.world_state().get("quest", {}).is_empty(), "relics and stories start over")
	check.call(Run.unlocked().size() == Data.BUGS.size(), "unlocks do not")
	arena.set_process(false)
	Game.data.great_wilds = saved_slot
	arena.queue_free()
	arena = null
	start_adventure("great_wilds")
	arena.set_process(false)
	Game.data["unlocked"] = held.unlocked
	Game.data["abilities"] = held.abilities
	arena.adv.merge(keep_adv, true)


## The Rootways: its shape, the ways down and back, gates, puzzles, hoards and saving.
func _under_check(check: Callable, render: bool) -> void:
	var Under = preload("res://underground.gd")
	var World = preload("res://world.gd")
	var bad := 0
	for n in 40:
		World.prepare(n * 977 + 3, true)
		var one: Dictionary = World.AREAS.first_meadow
		for i in 4:
			var p: Vector2 = one.ways_down[i]
			if preload("res://firstmeadow.gd").district(p) != i:
				bad += 1
			for feature in one.f:
				if (feature.t == "rock" and p.distance_to(feature.p) < feature.r + 60.0) or (feature.t in ["pit", "high"] and feature.box.grow(80).has_point(p)):
					bad += 1
			for c in one.camps:
				if Vector2(c[0], c[1]).distance_to(p) < 230.0 and not str(c[3]).begins_with("raid"):
					bad += 1
	World.prepare(int(arena.adv.seed), true)
	check.call(bad == 0, "in 40 layouts every district has a clear way down (%d)" % bad)
	# Every chamber can be walked to, except what a gate keeps.
	var reach := func(open: Array) -> Array:
		var shut: Array = Under.GATES.keys().filter(func(id): return not open.has(id)).map(func(id): return Under.gate_line(id))
		var seen := {}
		var todo: Array = [Vector2i((Under.CHAMBERS.shaft0.at / 40.0).round())]
		seen[todo[0]] = true
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next: Vector2i = c + d
				var p := Vector2(next) * 40.0
				if seen.has(next) or Under.field(p) > -30.0:
					continue
				if shut.any(func(l): return Geometry2D.get_closest_point_to_segment(p, l[0], l[1]).distance_to(p) < 45.0):
					continue
				seen[next] = true
				todo.append(next)
		return Under.CHAMBERS.keys().filter(func(id): return seen.has(Vector2i((Under.CHAMBERS[id].at / 40.0).round())))
	var open_rooms: Array = reach.call([])
	check.call(open_rooms.size() == Under.CHAMBERS.size() - 2 and not open_rooms.has("vault1") and not open_rooms.has("vault2"), "all but the two shut vaults can be reached (%d)" % open_rooms.size())
	check.call(reach.call(["vault1", "vault2", "shortcut"]).size() == Under.CHAMBERS.size(), "with the gates open, all of it")
	var w: Dictionary = arena.world_state()
	for key in ["gates", "levers", "fogs"]:
		w.erase(key)
	w.found = []
	w.cleared = []
	w.chests = []
	w.amber = 0
	var clear_foes := func():
		for a in arena.actors:
			if a.team != 0:
				a.alive = false
	var go := func(p: Vector2):
		clear_foes.call()
		arena.adv.prizes = []
		if arena.paused:
			arena.toggle_pause()
		arena.me.alive = true
		arena.me.hp = arena.me.max_hp
		arena.me.pos = p
		arena.me.placed = false
		arena.cam.position = p
		arena.map.follow(p)
		arena._stir(0.3)
		arena.me.pos = p
		arena.me.placed = false
	var ticks := func(n: int):
		for i in n:
			await get_tree().process_frame
	var meadow_land: Dictionary = arena.area_def()
	arena.set_process(true)  # this one is played, not stepped by hand
	go.call(meadow_land.ways_down[0] + Vector2(0, 200))
	await ticks.call(3)
	check.call(w.found.has("deep 0"), "coming near notices the way down")
	var meadow_fog: String = w.fog
	check.call(meadow_fog.count("1") > 0, "the meadow map is uncovered")
	go.call(meadow_land.ways_down[0])
	await ticks.call(4)
	check.call(arena.area == "underroot", "stepping in goes down")
	if arena.area != "underroot":
		arena.set_process(false)
		return
	check.call(arena.me.pos.distance_to(Under.CHAMBERS.shaft0.at) < 200.0, "into the district's own shaft")
	await ticks.call(4)
	check.call(arena.area == "underroot", "and does not bounce straight back")
	check.call(w.fog.length() == World.fog_size("underroot").x * World.fog_size("underroot").y and w.fogs.first_meadow == meadow_fog, "its map is kept apart")
	check.call(arena.can_switch_camera() == (arena.view3d != null), "all three views below")
	go.call(Under.CHAMBERS.roots.at + Vector2(0, -900))
	await ticks.call(3)
	check.call(Under.field(arena.me.pos) <= 0.0, "nothing gets through the rock")
	var gate: Array = Under.gate_line("vault1")
	var mid: Vector2 = gate[0].lerp(gate[1], 0.5)
	go.call(mid)
	await ticks.call(3)
	check.call(arena.me.pos.distance_to(mid) > 20.0, "a shut gate holds")
	check.call(arena.map.blocked(mid - Vector2(0, 0) + (Under.CHAMBERS.silk.at - mid).normalized() * 90.0, mid + (Under.CHAMBERS.vault1.at - mid).normalized() * 90.0) or not arena.map.features.any(func(x): return x.has("gate")), "and stops shots")
	# The glowcaps, wrong then right.
	var caps: Array = Under.CAPS.duplicate()
	caps.sort_custom(func(a, b): return a.pips < b.pips)
	go.call(caps[2].at)
	await ticks.call(3)
	check.call(not Under.opened(w, "vault1"), "a wrong cap opens nothing")
	for cap in caps:
		go.call(cap.at)
		await ticks.call(3)
	check.call(Under.opened(w, "vault1"), "the glowcaps open their vault")
	for i in Under.LEVERS.size():
		go.call(Under.LEVERS[i].at)
		await ticks.call(3)
	check.call(Under.opened(w, "shortcut") and Under.opened(w, "vault2"), "the levers open the shortcut and the second vault")
	go.call(mid)
	await ticks.call(3)
	check.call(arena.me.pos.distance_to(mid) < 40.0, "the way is clear once open")
	# Hoards: unguarded ones open, guarded ones wait for their master.
	var amber := int(w.get("amber", 0))
	go.call(Vector2.ZERO)
	await ticks.call(3)
	check.call(w.chests.has("deep island") and int(w.amber) == amber + 40, "the island hoard pays in amber")
	var land: Dictionary = arena.area_def()
	for hoard in Under.HOARDS:
		go.call(hoard.lair + Vector2(0, 300))
		arena.map.follow(hoard.lair)
		var n: int = land.camps.find(land.camps.filter(func(c): return c[3] == hoard.id)[0])
		arena._spawn_camp(n)
		var chief: Array = arena.actors.filter(func(a): return a.alive and a.title == hoard.name)
		check.call(not chief.is_empty(), "%s waits in its lair" % hoard.name)
		go.call(hoard.at)
		await ticks.call(2)
		check.call(not w.chests.has(hoard.id), "%s: the hoard is guarded" % hoard.name)
		w.cleared.append("underroot#%d" % n)
		go.call(hoard.at)
		await ticks.call(3)
		check.call(w.chests.has(hoard.id), "%s: beaten, the hoard opens" % hoard.name)
		if arena.paused:
			arena.toggle_pause()
	go.call(Vector2(230, 250))
	await ticks.call(3)
	check.call(arena.me.slow_t > 0.0, "wading the lake is slow")
	var saved = JSON.parse_string(JSON.stringify(w))
	check.call(Under.opened(saved, "vault1") and saved.at == "underroot" and saved.fogs.has("first_meadow"), "it all survives saving")
	if render:
		var spots := {"mushrooms": Vector2(0, 260), "lake": Vector2(0, 400), "silk": Vector2(120, 250), "ants": Vector2(0, 250), "shaft0": Vector2(0, 80)}
		for id in spots:
			go.call(Under.CHAMBERS[id].at + spots[id])
			arena.me.facing = Vector2.UP
			arena.me.look = Vector2.UP
			for mode in 3:
				arena.bloom_camera = mode
				arena.banner_t = 0.0
				for frame in 30:
					clear_foes.call()
					arena.me.hp = arena.me.max_hp
					await get_tree().process_frame
				print("FIRST under %s %d fps %d tris %d" % [id, mode, Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
				await _shot("under_%s_%d" % [id, mode])
		arena.bloom_camera = 0
	# Up by a different shaft: a shortcut across the meadow.
	go.call(Under.CHAMBERS.shaft3.at + Vector2(0, -135))
	await ticks.call(4)
	check.call(arena.area == "first_meadow", "climbing out")
	if arena.area == "first_meadow":
		check.call(arena.me.pos.distance_to(meadow_land.ways_down[3]) < 320.0, "comes up in the far district")
		await ticks.call(3)
		check.call(arena.area == "first_meadow" and w.fog.count("1") >= meadow_fog.count("1"), "with the meadow map as it was")
	w.erase("gates")
	w.erase("levers")
	arena.set_process(false)


## Every story and request, start to finish, then the journal and a save.
func _quest_check(check: Callable, render: bool) -> void:
	var Quests = preload("res://quests.gd")
	var Town = preload("res://town.gd")
	var World = preload("res://world.gd")
	var clashes := 0
	for n in 40:
		World.prepare(n * 977 + 3, true)
		var one: Dictionary = World.AREAS.first_meadow
		for id in one.quests:
			for spot in one.quests[id]:
				for p in spot.get("points", []) + ([spot.at] if spot.has("at") else []):
					for f in one.f:
						if (f.t == "rock" and p.distance_to(f.p) < f.r + 20.0) or (f.t in ["pit", "high"] and f.box.has_point(p)):
							clashes += 1
	World.prepare(int(arena.adv.seed), true)
	var land: Dictionary = arena.area_def()
	check.call(clashes == 0, "in 40 layouts no quest spot is inside something (%d)" % clashes)
	var w: Dictionary = arena.world_state()
	for key in ["quest", "tracked", "town", "amber", "silk", "lost"]:
		w.erase(key)
	w.found = []
	w.cleared = []
	arena.adv.jelly = 0
	var go := func(p: Vector2):
		for a in arena.actors:
			if a.team != 0:
				a.alive = false
		if arena.paused:
			arena.toggle_pause()
		arena.me.pos = p
		arena.me.placed = false
		arena.cam.position = p
		arena.map.follow(p)
		arena._stir(0.3)
		arena.me.pos = p
		arena.me.placed = false
		Quests.step(arena, 0.1)
	var page := func(): return arena.pause_layer.get_child(0)
	var talk := func(village: int, role: String):
		go.call(land.towns[village].at + Vector2(0, 260))
		arena.town_left = false
		for one in Town.people(land.towns[village], w):
			if one.role == role:
				go.call(one.at + Vector2(0, 30))
		Town.step(arena, 0.1)
		await get_tree().process_frame
		if arena.overlay != "talk":
			return false
		page.call().t = 1.0
		return arena.talk_ref.role == role
	check.call(not Quests.open(w, "vale"), "a district's story waits for its village's trouble")
	check.call(Quests.dormant(w, "quest vale 1"), "and its camps are not there yet")
	w.town = {"0": 2, "1": 2, "2": 2, "3": 2}
	for id in land.quests:
		var def: Dictionary = Quests.LIST[id]
		if def.giver.is_empty():
			continue
		for s in def.stages.size():
			var stage: Dictionary = def.stages[s]
			var spot: Dictionary = land.quests[id][s]
			if not await talk.call(def.giver[0], def.giver[1]):
				check.call(false, "%s: nobody to ask" % id)
				break
			page.call().take_quest()
			check.call(Quests.of(w, id).get("on", false) and Quests.chapter(w, id) == s and w.tracked == id, "%s %d taken on and followed" % [id, s])
			page.call().t = 1.0
			page.call().finish_quest()
			check.call(Quests.chapter(w, id) == s and not Quests.done(w, id), "%s %d cannot be turned in early" % [id, s])
			match stage.kind:
				"points":
					for p in spot.points:
						go.call(p)
				"found":
					for one in stage.ids:
						w.found.append(one)
				"camp", "escort":
					if spot.has("camp"):
						go.call(spot.at + Vector2(0, 500))
						arena.map.follow(spot.at)
						var camp: String = "first_meadow#%d" % spot.camp
						check.call(not Quests.dormant(w, "quest %s %d" % [id, s]), "%s: its foes are out" % id)
						w.cleared.append(camp)
					if stage.kind == "escort":
						go.call(spot.at)
						check.call(Quests.of(w, id).get("with", false), "%s: they follow" % id)
						var home: Vector2 = land.towns[def.district].at
						var walker: Vector2 = spot.at
						for n in 900:
							var at: Array = Quests.of(w, id).at if Quests.of(w, id).has("at") else [walker.x, walker.y]
							walker = Vector2(at[0], at[1])
							if Quests.of(w, id).get("home", false):
								break
							arena.me.pos = walker + walker.direction_to(home) * 150.0
							Quests.step(arena, 0.1)
						check.call(Quests.of(w, id).get("home", false), "%s: brought home" % id)
			check.call(await talk.call(def.giver[0], def.giver[1]), "%s: back to the %s" % [id, def.giver[1]])
			var amber := int(w.get("amber", 0))
			page.call().finish_quest()
			check.call((Quests.done(w, id) or Quests.chapter(w, id) == s + 1) and int(w.amber) == amber + int(stage.reward[2]), "%s %d pays" % [id, s])
			page.call().t = 1.0
			page.call().finish_quest()
			check.call(int(w.amber) == amber + int(stage.reward[2]), "%s %d pays once" % [id, s])
	check.call(range(4).all(func(d): return Quests.restored(w, d)), "all four districts bloom again")
	# The hidden chain.
	w.erase("quest")
	w.found = []
	go.call(land.towns[0].at + Vector2(0, 500))
	check.call(Quests.of(w, "carvings").is_empty(), "no carvings before a puzzle is solved")
	w.found = ["puzzle 0"]
	go.call(land.towns[0].at + Vector2(0, 500))
	for s in 3:
		check.call(Quests.of(w, "carvings").get("on", false) and Quests.chapter(w, "carvings") == s, "carving %d" % s)
		go.call(land.quests.carvings[s].points[0])
	check.call(Quests.done(w, "carvings"), "the hidden chain ends in its reward")
	# The journal.
	w.quest = {}
	w.tracked = ""
	w.found = ["town 0"]
	w.town = {"0": 2}
	go.call(land.towns[0].at + Vector2(0, 600))
	arena.open_journal()
	await get_tree().process_frame
	await get_tree().process_frame
	check.call(arena.overlay == "journal" and get_viewport().gui_get_focus_owner() != null, "the journal opens with something to press")
	check.call(Quests.journal(w).has("vale") and Quests.journal(w).has("nectar") and not Quests.journal(w).has("honey"), "it lists what this village offers")
	if render:
		await _shot("journal")
	page.call().follow_quest("nectar", Quests.target(land, w, arena.area, "nectar"))
	check.call(not arena.paused and w.tracked == "nectar" and w.guide.size() == 2, "pressing a quest follows it")
	var saved = JSON.parse_string(JSON.stringify(w))
	Quests.accept(saved, "nectar")
	saved.quest.nectar.n = [0.0]
	check.call(Quests.goal_line(land, saved, arena.area, "nectar").ends_with("(1/3)") and Quests.target(land, saved, arena.area, "nectar") == land.quests.nectar[0].points[1], "progress survives saving")
	if render:
		w.quest = {"vale": {"s": 0, "on": true}}
		go.call(land.quests.vale[0].points[0] + Vector2(0, 120))
		for mode in 3:
			arena.bloom_camera = mode
			for frame in 20:
				await get_tree().process_frame
			await _shot("quest_spring_%d" % mode)
		arena.bloom_camera = 1
		w.quest = {"vale": {"s": 1, "on": true, "with": true, "at": [land.towns[0].at.x, land.towns[0].at.y + 150.0]}, "nectar": {"s": 0, "done": true}}
		w.quest.honey = {"s": 1, "done": true}
		go.call(land.towns[0].at + Vector2(0, 300))
		for frame in 30:
			await get_tree().process_frame
		await _shot("quest_escort")
		w.quest = {"vale": {"s": 1, "done": true}}
		for frame in 30:
			await get_tree().process_frame
		await _shot("quest_bloom")
		arena.bloom_camera = 0
	w.erase("quest")


func _town_check(_old: Dictionary, check: Callable, render: bool) -> void:
	var Town = preload("res://town.gd")
	var World = preload("res://world.gd")
	var crowded := 0
	for n in 40:
		World.prepare(n * 977 + 3, true)
		var one: Dictionary = World.AREAS.first_meadow
		for v in one.towns:
			crowded += one.camps.filter(func(c): return not str(c[3]).begins_with("raid") and Vector2(c[0], c[1]).distance_to(v.at) < 430.0).size()
			crowded += one.sites.filter(func(site): return Rect2(site.at - site.reach, site.reach * 2.0).grow(100.0).has_point(v.at)).size()
	World.prepare(int(arena.adv.seed), true)
	check.call(crowded == 0, "in 40 layouts no village is crowded by a camp or site (%d)" % crowded)
	var land: Dictionary = arena.area_def()
	arena.bloom_camera = 0
	var w: Dictionary = arena.world_state()
	for key in ["town", "silk", "lost", "healed", "amber", "clock"]:
		w.erase(key)
	w.found = []
	w.cleared = []
	check.call(land.towns.size() == 4, "four villages")
	var bad := 0
	for village in land.towns:
		for camp in land.camps:
			if not str(camp[3]).begins_with("raid") and Vector2(camp[0], camp[1]).distance_to(village.at) < 430.0:
				bad += 1
		for feature in land.f:
			if not feature.has("hut") and feature.has("p") and feature.p.distance_to(village.at) < 300.0:
				bad += 1
	check.call(bad == 0, "villages stand on clear ground, away from camps (%d)" % bad)
	var go := func(p: Vector2):
		for a in arena.actors:
			if a.team != 0:
				a.alive = false
		if arena.paused:
			arena.toggle_pause()
		arena.me.pos = p
		arena.me.placed = false
		arena.cam.position = p
		arena.map.follow(p)
		arena._stir(0.3)
		arena.me.pos = p
		arena.me.placed = false
		arena.banner_t = 0.0
		Town.step(arena, 0.1)
	var page := func(): return arena.pause_layer.get_child(0)
	var talk := func(village: Dictionary, role: String):
		go.call(village.at + Vector2(0, 260))  # step away first
		for one in Town.people(village, w):
			if one.role == role:
				go.call(one.at + Vector2(0, 30))
		await get_tree().process_frame
		if arena.overlay != "talk":
			return false
		page.call().t = 1.0
		return arena.talk_ref.role == role
	var first: Dictionary = land.towns[0]
	go.call(first.at + Vector2(0, 260))
	check.call(w.found.has("town 0"), "arriving marks a village as visited")
	check.call(preload("res://discovery.gd").waypoints(land, w).any(func(o): return o.name == first.name), "and it can be travelled back to")
	check.call(await talk.call(first, "villager"), "walking up to someone starts a conversation")
	await get_tree().process_frame
	check.call(get_viewport().gui_get_focus_owner() != null, "a controller has a button to press")
	var back := InputEventJoypadButton.new()
	back.button_index = JOY_BUTTON_B
	back.pressed = true
	arena._unhandled_input(back)
	Town.step(arena, 0.1)
	check.call(not arena.paused and arena.overlay == "", "B leaves, and it does not start again underfoot")
	# Each village's trouble, start to finish.
	for i in 4:
		var village: Dictionary = land.towns[i]
		check.call(await talk.call(village, "elder"), "%s: the elder speaks" % village.name)
		if arena.overlay != "talk":
			continue
		page.call().finish()
		check.call(Town.state(w, i) == 0, "nothing to report yet")
		page.call().accept()
		check.call(Town.state(w, i) == 1 and w.guide.size() == 2, "the trouble is taken on, with a way to it")
		match Town.VILLAGES[i].kind:
			"raid":
				go.call(village.goal + Vector2(0, 600))
				var id := "first_meadow#%d" % village.camp
				arena._stir(0.3)
				w.cleared.append(id)
			"lost":
				go.call(village.goal)
				check.call(w.get("lost", false), "the forager is found")
			"silk":
				for p in village.bundles:
					go.call(p)
				check.call(w.get("silk", []).size() == 3, "all the silk is gathered")
		check.call(await talk.call(village, "elder"), "back to the elder")
		if arena.overlay != "talk":
			continue
		var amber := int(w.get("amber", 0))
		page.call().finish()
		check.call(Town.state(w, i) == 2 and int(w.amber) == amber + 30, "%s is helped and pays once" % village.name)
		page.call().t = 1.0
		page.call().finish()
		check.call(int(w.amber) == amber + 30, "and only once")
	check.call(Town.price(0, w, "jelly") == 16 and Town.price(1, w, "jelly") == 20, "a helped village lowers its prices")
	# Services.
	w.amber = 0
	check.call(await talk.call(first, "merchant"), "the merchant speaks")
	var jelly: int = arena.adv.jelly
	page.call().buy("jelly")
	check.call(arena.adv.jelly == jelly, "no amber, no jelly")
	w.amber = 100
	page.call().t = 1.0
	page.call().buy("jelly")
	check.call(arena.adv.jelly == jelly + 1 and w.amber == 84, "amber buys jelly")
	page.call().t = 1.0
	page.call().buy("chart")
	check.call(w.fog.count("1") > 300, "a chart uncovers the district")
	check.call(await talk.call(first, "healer"), "the healer speaks")
	arena.me.hp = 1.0
	page.call().heal()
	check.call(arena.me.hp >= arena.me.max_hp - 0.5, "healed")
	arena.me.hp = 1.0
	page.call().t = 1.0
	page.call().heal()
	check.call(arena.me.hp < 2.0 and Town.heal_wait(0, w) > 0.0, "the healer must rest between")
	var stop: int = Town.trader_village(w)
	go.call(first.at + Vector2(0, 260))
	go.call(first.at + Town.BED)
	await get_tree().process_frame
	check.call(arena.overlay == "talk" and arena.talk_ref.role == "bed", "the leaf bed")
	if arena.overlay == "talk":
		page.call().t = 1.0
		page.call().rest()
		check.call(Town.trader_village(w) == (stop + 1) % 4 and Town.heal_wait(0, w) == 0.0 and arena.me.hp > 1.0, "resting passes the time")
	var host: Dictionary = land.towns[Town.trader_village(w)]
	check.call(await talk.call(host, "trader"), "the trader has moved there")
	if arena.paused:
		arena.toggle_pause()
	# The guards keep foes off.
	var id := "first_meadow#%d" % land.towns[0].camp
	w.cleared.erase(id)
	arena.actors = arena.actors.filter(func(a): return a.team == 0)
	arena.map.follow(land.towns[0].goal)
	arena.me.pos = land.towns[0].goal + Vector2(0, 700)
	arena.me.placed = false
	arena._stir(0.3)
	var beasts: Array = arena.actors.filter(func(a): return a.alive and a.camp == id)
	check.call(not beasts.is_empty(), "the raiders are in their camp")
	if not beasts.is_empty():
		var beast = beasts[0]
		beast.awake = true
		beast.pos = first.at + Vector2(0, 250)
		arena.me.pos = first.at
		arena.me.placed = false
		Town.step(arena, 0.1)
		check.call(not beast.awake and beast.going_home, "a chase ends at the village")
	var saved = JSON.parse_string(JSON.stringify(w))
	check.call(Town.state(saved, 2) == 2 and saved.amber > 0 and saved.silk.size() == 3 and saved.lost, "village progress is saved")
	if arena.paused:
		arena.toggle_pause()
	if not render:
		arena.bloom_camera = 2
		return
	start_adventure("great_wilds")
	await _wait(0.6)
	land = arena.area_def()
	arena.set_process(true)
	for i in 4:
		var village: Dictionary = land.towns[i]
		for mode in ([0, 1, 2] if i == 0 else [2]):
			arena.bloom_camera = mode
			for a in arena.actors:
				if a.team != 0:
					a.alive = false
			arena.me.pos = village.at + Vector2(0, 300)
			arena.me.placed = false
			arena.me.facing = Vector2.UP
			arena.me.look = Vector2.UP
			arena.map.follow(arena.me.pos)
			arena._stir(0.3)
			arena.cam.position = arena.me.pos
			arena.me.reborn_t = 99.0
			await _wait(1.2)
			arena.banner_t = 0.0
			await _wait(0.1)
			await _shot("town_%d_%d" % [i, mode])
			print("PERF town %d view %d: %d fps, %d triangles" % [i, mode, Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	arena.bloom_camera = 0
	arena.world_state().amber = 40
	var merchant: Dictionary = Town.people(land.towns[0], arena.world_state()).filter(func(o): return o.role == "merchant")[0]
	arena.open_talk(land.towns[0], merchant)
	await _wait(0.8)
	await _shot("town_talk")
	arena.toggle_pause()
	arena.set_process(false)
	arena.bloom_camera = 2


## The living meadow: harmless creatures, roaming camps, warnings, and (rendered) each district.
func _meadow_life_check(land: Dictionary, check: Callable, render: bool) -> void:
	arena.bloom_camera = 0
	var go := func(p: Vector2):
		arena.me.pos = arena.map.safe_spot(p)
		arena.me.placed = false  # a jump, not a step up a cliff
		arena.cam.position = arena.me.pos
		arena.stir_t = 0.0
		arena._stir(0.3)
		arena.banner_t = 0.0
	var run := func(steps: int):
		for i in steps:
			arena.me.reborn_t = 99.0
			arena._process(1.0 / 30.0)
			arena.paused = false
	go.call(land.start)
	run.call(2)
	var before: Array = arena.life.all()
	var stuck := before.filter(func(c): return not c.kind in Ecology.FLYERS and arena.map.height(c.pos) != 0)
	check.call(stuck.is_empty(), "no walker starts in a pit or on a ledge (%d)" % stuck.size())
	check.call(before.size() > 10, "wildlife near the start (%d)" % before.size())
	var spots: Array = before.map(func(c): return c.pos)
	var fighters: int = arena.actors.size()
	run.call(90)
	var moved := 0
	var after: Array = arena.life.all()
	for i in mini(spots.size(), after.size()):
		if after[i].pos.distance_to(spots[i]) > 3.0:
			moved += 1
	check.call(moved > spots.size() / 3, "wildlife moves on its own (%d of %d)" % [moved, spots.size()])
	check.call(arena.actors.size() <= fighters + 12, "wildlife adds no combatants")
	var shy = after.filter(func(c): return c.kind in ["butterfly", "ladybird", "cricket", "ant"])[0]
	var start_at: Vector2 = shy.pos
	arena.me.pos = shy.pos + Vector2(30, 0)
	for i in 20:
		arena.me.pos = start_at + Vector2(30, 0)
		arena.life.step(arena, 1.0 / 30.0)
	check.call(shy.pos.distance_to(arena.me.pos) > 45.0, "%s flees a bug (%d)" % [shy.kind, shy.pos.distance_to(arena.me.pos)])
	# A roaming camp walks its round; a wary one warns before it attacks.
	var walker = null
	var guard = null
	for n in land.camps.size():
		var camp: Array = land.camps[n]
		if walker != null and guard != null:
			break
		go.call(Vector2(camp[0], camp[1]) + Vector2(0, 700))
		for a in arena.actors:
			if a.team != 1 or not a.alive or a.awake:
				continue
			if walker == null and a.roams:
				walker = a
				var from: Vector2 = a.pos
				run.call(120)
				check.call(a.awake or a.pos.distance_to(from) > 25.0, "a roaming camp walks (%d)" % a.pos.distance_to(from))
				break
			if guard == null and walker != null and a.wary and a.kind != "wizard":
				for side in 8:
					var at: Vector2 = a.pos + Vector2.from_angle(TAU * side / 8.0) * a.aggro * 1.25
					if arena.map.solid_at(at, 24) == null and arena.map.height(at) == arena.map.height(a.pos):
						guard = a
						arena.me.pos = at
						break
				if guard != null:
					run.call(8)
					check.call(guard.alert and not guard.awake, "a guard warns first")
					break
	check.call(walker != null and guard != null, "found a roaming camp and a guard")
	arena.bloom_camera = 2  # the caller's last view
	if not render:
		return
	arena.set_process(true)
	var names := ["vale", "honey", "thistle", "heights"]
	for d in 4:
		var middle := Vector2(3600 if d % 2 else -3600, -2400 if d >= 2 else 2400)
		for mode in [0, 2]:
			arena.bloom_camera = mode
			arena.me.facing = Vector2.UP
			arena.me.look = Vector2.UP
			go.call(middle)
			arena.me.reborn_t = 99.0
			await _wait(1.2)
			await _shot("life_%s_%d" % [names[d], mode])
			print("PERF %s view %d: %d fps, %d draw calls, %d triangles, %d creatures" % [names[d], mode, Engine.get_frames_per_second(),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), arena.life.all().size()])
	# Flat graphics: the same wildlife, painted from the atlas.
	var three: bool = Game.data.get("three", true)
	Game.data.three = false
	start_adventure("great_wilds")
	await _wait(0.6)
	go.call(Vector2(3600, 2400))
	arena.me.reborn_t = 99.0
	await _wait(1.0)
	await _shot("life_flat")
	Game.data.three = three
	arena.set_process(false)
	arena.bloom_camera = 2


## Exercise streaming without touching the installed save. The rendered variant
## also verifies the local camera's floor and vegetation at a signed boundary.
func _stream_test() -> void:
	Game.persist = false
	Game.data.three = true
	Game.data.adventure = Run.fresh("beetle", 7)
	start_adventure()
	arena.set_process(false)
	var render := OS.get_cmdline_user_args().has("--render")
	var world = Arena.World
	var maps = Arena.Maps
	var failures := []
	var check := func(ok: bool, label: String):
		_check(label, ok)
		if not ok:
			failures.append(label)
	var positions := [Vector2(-2600,1760), Vector2(285,1790), Vector2(2950,-1950)]
	var m = arena.map
	for i in [2,0,1]:
		positions[i] += Vector2(256,0)
		m.follow_many(positions)
		var expected := []
		for f in m.everything:
			for at in m.anchors:
				if maps._seen(f,Rect2(Vector2(at)*m.cell - maps.NEAR, maps.NEAR*2)):
					expected.append(f)
					break
		check.call(expected == m.features, "player %d moves independently" % (i+1))
	var scout = Arena.Actor.new()
	scout.pos = positions[1]
	m.path_dir(scout, scout.pos+Vector2(80,0))
	var local = m._route_for(scout.pos)
	check.call(local != m and local.grid.region.has_point(Vector2i((scout.pos/m.cell).round())), "remote player gets a local route grid")
	m.follow(positions[0])
	check.call(m.routes.is_empty() and not arena._within([Vector2(0,2000),Vector2(2000,0)], Vector2.ZERO, arena.CAMP_NEAR), "disconnected party retires distant routes without phantom camps")
	var go := func(p: Vector2):
		arena.me.pos = p
		arena.cam.position = p
		arena.banner_t = 0.0
		arena.nums.clear()
		arena.stir_t = 0
		arena._stir(0.3)
		arena.banner_t = 0.0
		arena.queue_redraw()
	var start := Vector2(-1180,2200)
	go.call(start)
	var id := world.camp_id("bloom",3)
	var group := func(): return arena.actors.filter(func(a): return a.alive and a.camp == id)
	var foes: Array = group.call()
	check.call(foes.size() == 2, "Low Meadow pair wakes once")
	if foes.size() != 2:
		get_tree().quit(1)
		return
	arena._die(foes[0])
	foes[1].hp = foes[1].max_hp * 0.4
	var path := "user://stream_test_%d.json" % OS.get_process_id()
	arena.me.facing = Vector2.LEFT
	arena.bloom_camera = 2
	Game.data["camera"] = 2  # the view is a setting of the game's, whatever you play
	Run.save(arena)
	var stored := Game._store(path, {}) and Game._store(path, Game.data.adventure)
	check.call(stored, "replace isolated save on disk")
	if not stored:
		get_tree().quit(1)
		return
	var restored = JSON.parse_string(FileAccess.get_file_as_string(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	arena.queue_free()
	await get_tree().process_frame
	Game.data.adventure = restored
	start_adventure()
	arena.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	arena.fade = 0.0
	arena.banner_t = 0.0
	arena.intro_t = 0.0
	check.call(arena.me.pos.distance_to(start) < 100, "resume near checkpoint")
	check.call(arena.bloom_camera == 2 and arena.me.facing.x < -0.99, "restore heading and camera")
	arena.me.facing = Vector2.RIGHT
	arena.me.look = Vector2.RIGHT
	go.call(start)
	foes = group.call()
	check.call(foes.size() == 1 and foes[0].camp_slot == 1 and is_equal_approx(foes[0].hp / foes[0].max_hp, 0.4), "defeat and damage survive reload")
	var initial: Array = arena.ground_tiles.keys()
	go.call(Vector2(2900,-1900))
	check.call(group.call().is_empty() and not initial.any(func(k): return arena.ground_tiles.has(k)), "teleport evicts old tiles and camp")
	go.call(start)
	foes = group.call()
	check.call(foes.size() == 1 and foes[0].camp_slot == 1 and foes[0].hp == foes[0].max_hp, "only the survivor returns rested")
	if not foes.is_empty():
		arena._die(foes[0])
	go.call(Vector2(2900,-1900))
	go.call(start)
	check.call(group.call().is_empty() and arena.adv.world.cleared.has(id), "cleared camp stays empty")
	for mode in 3:
		arena.bloom_camera = mode
		for x in [-2200,-1801,-1799,-1550,2000]:
			go.call(Vector2(x,1710))
			if render:
				await _wait(0.15)
			var key := maps.chunk_at(arena.me.pos)
			var ok: bool = arena.ground_tiles.has(key) and arena.ground_tiles.size() <= 25 and arena.map.active_chunks.has(key)
			if render:
				ok = ok and arena.view3d.meadow.beds.has(key) and arena.view3d.meadow.beds.size() == arena.ground_tiles.size()
				if x == -1799:
					await _shot("stream_%d" % mode)
			check.call(ok, "mode %d at x=%d" % [mode,x])
	print("STREAM failures ", failures)
	get_tree().quit(0 if failures.is_empty() else 1)


## godot --headless --path game -- --bigtest   what walking through a large world costs, frame by frame.
func _big_test() -> void:
	Game.persist = false
	_new_run("beetle")
	await _wait(0.3)
	for word in OS.get_cmdline_user_args():
		if word in Run.WORLDS:
			_to_world(word, "beetle", Arena.World.AREAS[word].sites[0].id.get_slice(" ", 0))
	arena.set_process(false)
	var spent: Array = []
	var finding: Array = []
	var most := 0
	var at := 0
	var sites: Array = Arena.World.AREAS[arena.area].sites
	while at < sites.size():
		arena.me.pos = arena.me.pos.move_toward(sites[at].at + Vector2(0, 170), 157.0 * 2.0 / 60.0)
		arena.me.hp = arena.me.max_hp
		if arena.me.pos.distance_to(sites[at].at + Vector2(0, 170)) < 2.0:
			at += 1
		var t0 := Time.get_ticks_usec()
		arena._stir(1.0 / 60.0)
		spent.append((Time.get_ticks_usec() - t0) / 1000.0)
		# A waking bug asks for a route a few times a second.
		if spent.size() % 12 == 0:
			t0 = Time.get_ticks_usec()
			arena.map.path_dir(arena.me, arena.me.pos + Vector2(300, 100))
			finding.append((Time.get_ticks_usec() - t0) / 1000.0)
		most = maxi(most, arena.actors.size())
	for pair in [["keeping up with you", spent], ["finding a route", finding]]:
		pair[1].sort()
		print("BIG %s: usual %.2f ms, one in a hundred %.2f ms, worst %.2f ms" % [pair[0], pair[1][pair[1].size() / 2], pair[1][int(pair[1].size() * 0.99)], pair[1][-1]])
	print("BIG most bugs on the map at once: %d" % most)
	get_tree().quit()


## godot --path game -- --fpshots   a few stages seen from a bug's height, to judge them for first person.
## Not playable: the flat overlays (rings, shots, health bars) are left out, as they do not fit that view.
func _fp_shots() -> void:
	shots = true
	Game.persist = false
	levels = []
	bases = ["fire", "plasma", "grass"]
	await _wait(1.0)
	run_maps = Maps.ids()
	while run_maps.size() % Data.ROUNDS.size() != 0:
		run_maps.append(run_maps[0])
	for id in ["grass", "pools", "breathing", "lightsout", "gates", "loom", "shellrush", "switchback", "nursery", "palace", "stampede", "disturb"]:
		round_index = 2
		run_maps[round_index] = id
		kits = [Data.kit("fire"), Data.kit("plasma"), Data.kit("grass")]
		if arena:
			arena.queue_free()
		start_round()
		arena.finished.disconnect(_on_round_finished)
		await _wait(3.0)
		arena.self_modulate = Color(1, 1, 1, 0)
		arena.cover_layer.visible = false
		arena.hud.visible = false
		arena.view3d.ground_eye = [Vector2(-330, 120), -0.35]
		await _wait(0.6)
		await _shot("ground_%s" % id)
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
		# A quick elimination during a screenshot must not start a draft.
		arena.finished.disconnect(_on_round_finished)
		await _wait(5.0)
		print("PERF map %s: %.0f draw calls, %d bugs alive" % [all[i], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			arena.actors.filter(func(a): return a.alive).size()])
		await _shot("map_%s" % all[i])
	get_tree().quit()


func _pit_ai_test(report: Callable) -> void:
	var field = Arena.new()
	field.map = Maps.make("crosswinds")
	var bot = Arena.Actor.new()
	bot.pos = Vector2(310, 0)
	bot.spells[Data.PRIMARY] = "ember_dart"
	bot.spells[Data.SECONDARY] = "cyclone"
	var edge = Arena.Actor.new()
	edge.team = 1
	edge.pos = Vector2(420, 0)
	var near = Arena.Actor.new()
	near.team = 1
	near.pos = Vector2(310, 60)
	field.actors = [bot, near, edge]
	Arena.Brain._plan_pit(bot, field, 2)
	report.call("Hard prioritizes the exposed foe", bot.pit_target == edge.get_instance_id())
	var choice := func(): return Arena.Brain._pit_slot(bot, field, edge, Vector2.RIGHT, 2)
	report.call("mixed kit chooses Cyclone over a weak dart", choice.call() == Data.SECONDARY)
	bot.cds[Data.SECONDARY] = 1.0
	report.call("no finish when Cyclone is cooling down", choice.call() == -1)
	bot.cds[Data.SECONDARY] = 0.0
	edge.resist = 0.8
	report.call("resistance stops the predicted fall", choice.call() == -1)
	edge.resist = 0.0
	edge.shield_hp = 20.0
	report.call("no finish through a ward", choice.call() == -1)
	edge.shield_hp = 0.0
	edge.pos = Vector2(510, 0)
	report.call("Medium sees an immediate drop", Arena.Brain._pit_slot(bot, field, edge, Vector2.RIGHT, 1) >= 0)
	bot.pos = Vector2(180, 0)
	report.call("rock blocks the shot", choice.call() == -1)
	field.actors = [bot, edge]
	bot.pos = Vector2(510, -100)
	Arena.Brain._plan_pit(bot, field, 2)
	report.call("Hard circles to the left of the exposed foe", bot.pit_target == edge.get_instance_id() and bot.pit_side < 0.0)
	edge.pos = Vector2(370, 0)
	var calm := Arena.Brain._pit_score(field, edge, Vector2.RIGHT, 580.0, 18)
	edge.pos.y = -180
	var gale := Arena.Brain._pit_score(field, edge, Vector2.RIGHT, 580.0, 18)
	report.call("tailwind makes a short shove lethal", calm == 0.0 and gale > 0.0)
	field.free()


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
	_pit_ai_test(report)
	# practice heals you, so watch the damage from the other side
	fresh.call("crucible", Vector2.ZERO)
	arena.practice = false  # the range would heal you every frame
	await _wait(1.0)
	report.call("lava burns (hp %d)" % me.hp, me.hp < me.max_hp - 10.0)
	var lost := []
	var quick := []
	for el in ["fire", "air"]:
		arena.set_element(me, el)
		me.base = el
		arena.apply_stats(me)
		me.pos = Vector2(5000, 0)
		quick.append(arena.scramble(me))
		me.pos = Vector2.ZERO
		lost.append(arena.ground(me))
	report.call("a Dragonfly takes half from the ground and scrambles back over lava (%s %s)" % [str(lost), str(quick)], lost == [1.0, 0.5] and quick == [0.0, 1.0])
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
	# wind: a gale carries you, and a shot it takes is stronger and nobody's friend
	fresh.call("crosswinds", Vector2(-300, -182))
	await _wait(0.4)
	report.call("gale carries you along (x %d)" % me.pos.x, me.pos.x > -230.0)
	me.pos = Vector2(-300, -182)
	me.last_pos = me.pos
	me.move = Vector2.LEFT
	for i in 30:
		me.move = Vector2.LEFT
		me.pos += me.move * 220.0 / 60.0
		arena.map._touch(me, 1.0 / 60.0, arena)
	report.call("nobody walks against it (x %d)" % me.pos.x, me.pos.x > -300.0)
	fresh.call("crosswinds", Vector2(0, -90))
	var shot: Dictionary = arena._shoot(me, "ember_dart", Data.ABILITIES.ember_dart, Vector2.UP)
	var base_lo: float = shot.lo
	var base_kb: float = shot.kb
	await _wait(0.2)
	report.call("gale turns a shot and powers it up", shot.get("wild", false) and shot.vel.x > 500.0 and shot.lo > base_lo and shot.kb > base_kb)
	for key in ["bellows", "switchback", "dandelion", "loom"]:
		var layout = Maps.make(key)
		report.call(key + " safe starts", layout.spawns.all(func(at): return layout.on_floor(at) and not layout._bad_start(at)))
	fresh.call("bellows", Vector2.ZERO)
	report.call("bellows converge", arena.map.wind_at(Vector2(-200, 0)) == Vector2.RIGHT and arena.map.wind_at(Vector2(200, 0)) == Vector2.LEFT)
	fresh.call("switchback", Vector2(-240, 0))
	report.call("switchback splits", arena.map.wind_at(me.pos) == Vector2.DOWN and arena.map.wind_at(-me.pos) == Vector2.UP)
	fresh.call("dandelion", Vector2(180, 0))
	report.call("clock calm eye and rim", arena.map.wind_at(Vector2.ZERO).is_zero_approx() and arena.map.wind_at(Vector2(265, 0)).is_zero_approx())
	arena.map._touch(me, 0.05, arena)
	report.call("clock carries clockwise", me.pos.y > 10.0)
	var orbit: Dictionary = arena._shoot(me, "ember_dart", Data.ABILITIES.ember_dart, Vector2.UP)
	orbit.pos = Vector2(180, 0)
	var original: float = orbit.lo
	for frame in 48:
		arena._catch_gale(orbit, 1.0 / 60.0)
		orbit.pos += orbit.vel / 60.0
	report.call("clock reaches opposite side with one boost", orbit.pos.distance_to(Vector2(-180, 0)) < 12.0 and is_equal_approx(orbit.lo, original * Arena.GALE_BOOST) and orbit.life > 1.6)
	me.knock = Vector2.ZERO
	arena.map.time = Maps.CLOCK_PERIOD - 0.01
	arena.map.update(0.02, arena)
	report.call("burst shoves outward and releases the shot", me.knock.x > 0.0 and orbit.get("released", false) and orbit.vel.normalized().dot(orbit.pos.normalized()) > 0.99)
	var impulse: Vector2 = me.knock
	arena.map.update(0.02, arena)
	report.call("one impulse and a lull", me.knock == impulse and arena.map.wind_at(me.pos).is_zero_approx())
	arena.map.time += Maps.CLOCK_REST
	arena._catch_gale(orbit, 0.02)
	report.call("wind returns without recapturing the shot", not arena.map.wind_at(me.pos).is_zero_approx() and orbit.vel.normalized().dot(orbit.pos.normalized()) > 0.99)
	me.knock = Vector2.ZERO
	for key in ["stampede", "ricochet", "splinter", "boulders", "gauntlet", "titan"]:
		var charge_map = Maps.make(key)
		report.call(key + " safe starts", charge_map.theme == "charge" and charge_map.spawns.all(func(at): return charge_map.on_floor(at) and not charge_map._bad_start(at)))
	fresh.call("stampede", Vector2(0, -160))
	arena.map.time = 1.4 + Maps.Charge.HERD_WARN + 615.0 / 490.0
	me.knock = Vector2.ZERO
	arena.map.update(0.01, arena)
	report.call("herd carries a bug", me.knock.x > 0.0)
	fresh.call("ricochet", Vector2.ZERO)
	var rail: Dictionary = arena.map.features[0]
	var normal: Vector2 = (rail.b - rail.a).orthogonal().normalized()
	var bolt := {"pos": rail.a.lerp(rail.b, 0.5) + normal * 12, "vel": -normal * 400, "r": 8.0}
	var bank = Maps.Charge.shot(arena.map, bolt, rail)
	me.knock = -normal * 300.0
	Maps.Charge.wall_contact(arena.map, rail, me, normal)
	report.call("rail banks shots and amplifies shoves", bank == null and bolt.vel.dot(normal) > 390 and me.knock.dot(normal) > 400)
	fresh.call("splinter", Vector2.ZERO)
	var log_wall: Dictionary = arena.map.features[0]
	for i in 3:
		Maps.Charge.shot(arena.map, bolt, log_wall)
	report.call("timber breaks on third hit", arena.map.solid_at(log_wall.a, 1.0) == null)
	var other_log: Dictionary = arena.map.features[1]
	me.rush_t = 0.1
	Maps.Charge.wall_contact(arena.map, other_log, me, Vector2.LEFT)
	me.rush_t = 0.0
	report.call("dash breaks timber and clears route", other_log.wood == 0 and arena.map.grid == null)
	fresh.call("boulders", Vector2.ZERO)
	var ball: Dictionary = arena.map.features[0]
	bolt.pos = ball.p
	bolt.vel = Vector2.DOWN * 400
	Maps.Charge.shot(arena.map, bolt, null)
	report.call("shot redirects a stone", ball.v == Vector2.DOWN * 450)
	ball.p = Vector2(496, 0)
	ball.v = Vector2.RIGHT * 440
	Maps.Charge.roll(arena.map, ball, 0.03)
	report.call("boulder rebounds inside the rim", ball.v.x < 0 and ball.p.x <= 497.1)
	me.pos = ball.p + Vector2(0, 12)
	me.rush_dir = Vector2.UP
	me.rush_t = 0.15
	arena.map.update(0.01, arena)
	me.rush_t = 0.0
	report.call("dash steers a boulder", ball.v.y < -500)
	fresh.call("gauntlet", Vector2(-235, 0))
	me.knock = Vector2.ZERO
	arena.map.time = 2.45
	arena.practice = false
	arena.map.update(0.01, arena)
	arena.practice = true
	report.call("jaws crush and eject", me.knock.length() > 300 and me.hp < me.max_hp)
	fresh.call("titan", Vector2(-350, 0))
	me.knock = Vector2.ZERO
	arena.map.time = 3.99
	arena.map.update(0.02, arena)
	report.call("titan bucks before opening", me.knock.length() > 150)
	arena.map.time = 6.2
	report.call("wing gap and end bridge", arena.map.height(Vector2.ZERO) < 0 and arena.map.height(me.pos) == 0)
	arena.map.time = 9.0
	report.call("wing cases close", arena.map.height(Vector2.ZERO) == 0)
	me.knock = Vector2.ZERO
	for key in ["lantern", "lightsout", "chasing", "afterglow", "moonflower", "constellation"]:
		var night = Maps.make(key)
		report.call("glow spawn " + key, night.glow != null and night.spawns.all(func(at): return night.on_floor(at) and not night._bad_start(at)))
	fresh.call("lantern", Vector2.ZERO)
	var light = arena.map.glow
	me.hp -= 20.0
	light.update(arena.map, arena, 1.0)
	report.call("glow mushroom spends light", light.fuel[2] == 21 and me.hp == me.max_hp - 11)
	me.pos = Vector2(-395,0)
	light.update(arena.map, arena, 1.0)
	report.call("glow mushroom recharges", light.fuel[2] == 24)
	fresh.call("lightsout", Vector2.ZERO)
	arena.map.time = 5.0
	me.knock = Vector2.ZERO
	me.move = Vector2.ZERO
	me.rush_t = 0
	me.act_t = 0
	me.reveal_t = 0
	arena.map.update(0.02, arena)
	var unseen: bool = me.hidden
	me.move = Vector2.RIGHT
	arena.map.update(0.02, arena)
	report.call("glow hiding and movement", unseen and not me.hidden)
	me.move = Vector2.ZERO
	me.reveal_t = 0
	arena.dot(me, 1.0, Color.WHITE)
	arena.map.update(0.02, arena)
	report.call("glow damage reveals", not me.hidden)
	fresh.call("chasing", Vector2.ZERO)
	me.hp -= 20
	arena.map.glow.update(arena.map, arena, 0.5)
	report.call("glow swarm heals", me.hp == me.max_hp - 15)
	fresh.call("afterglow", Vector2.ZERO)
	light = arena.map.glow
	arena.practice = false
	light.traces = [[Vector2.LEFT, Vector2.RIGHT, me.team, 0.0]]
	light.update(arena.map, arena, 0.05)
	var safe: bool = me.hp == me.max_hp
	light.traces[0][2] = 1 - me.team
	light.update(arena.map, arena, 0.05)
	report.call("glow only enemy trails hurt", safe and me.hp < me.max_hp)
	arena.practice = true
	fresh.call("moonflower", Vector2(-215,0))
	arena.map.time = 5.1
	arena.map.glow.update(arena.map, arena, 0.02)
	report.call("glow closing flower traps", me.root_t > 1.0)
	me.root_t = 0
	fresh.call("constellation", Vector2.ZERO)
	light = arena.map.glow
	me.hp -= 20
	light.update(arena.map, arena, 0.5)
	report.call("glow crown heals", me.hp == me.max_hp - 17)
	arena.map.time = 8.2
	var node: Vector2 = Maps.Glow.node_pos(8.2, 0)
	var beam: bool = light.beam_at(8.2, node, 5)
	arena.map.strike_area(node, 8.0, Vector2.ZERO, PI, arena)
	report.call("glow web breaks and reconnects", beam and not light.linked(8.2, 0, 3) and light.linked(11, 0, 3))
	var remote_light = Maps.make("constellation").glow
	remote_light.restore(light.snapshot().duplicate(true))
	report.call("glow remote disruption", not remote_light.linked(8.2, 0, 3) and remote_light.offsets[0] == light.offsets[0])
	me.pos = Maps.Glow.node_pos(8.2, 1)
	arena.practice = false
	var before_beam: float = me.hp
	light.update(arena.map, arena, 0.04)
	arena.practice = true
	report.call("glow linked beams hurt", me.hp < before_beam)
	me.pos = Vector2.ZERO
	report.call("glow spiral rotates", Maps.Glow.node_pos(15, 4).distance_to(Maps.Glow.node_pos(16, 4)) > 50)
	arena.map.time = 26.51
	me.stun_guard = 0
	light.update(arena.map, arena, 0.02)
	report.call("glow eclipse pulses", me.stun_t > 0.5)
	me.stun_t = 0
	me.knock = Vector2.ZERO
	for key in ["harvest", "excavation", "antbridges", "nursery", "scent", "queenhall"]:
		var anthill = Maps.make(key)
		report.call("colony fresh " + key, anthill.colony != null and anthill.colony.state.rep == [0,0] and anthill.spawns.all(func(at): return anthill.on_floor(at) and not anthill._bad_start(at)))
	fresh.call("harvest", Maps.Colony.cargo(0, 3))
	var colony = arena.map.colony
	colony.hit(arena.map, arena, me, me.pos, 4, Vector2.ZERO, PI)
	report.call("colony dropped food", colony.state.goods.size() == 1)
	colony.update(arena.map, arena, 0.02)
	report.call("colony leaf boosts speed", me.haste_t > 2 and colony.state.goods.is_empty())
	fresh.call("excavation", Maps.Colony.tunnel(0,0))
	arena.map.update(0.01, arena)
	report.call("colony tunnel crosses chamber", me.pos.distance_to(Maps.Colony.tunnel(0,1)) < 2)
	var dirt: Dictionary = arena.map.features[0]
	var dug: bool = not arena.map.standing(dirt)
	arena.map.time = 1.4
	report.call("colony wall rises", dug and arena.map.standing(dirt))
	fresh.call("antbridges", Vector2.ZERO)
	colony = arena.map.colony
	colony.traffic(arena.map, arena, 2.5)
	report.call("colony bridge warns under load", arena.map.shift_warn(arena.map.features[3]))
	arena.map.time = 1.1
	report.call("colony bridge falls independently", arena.map.height(Vector2.ZERO) < 0 and arena.map.height(Vector2(0,180)) == 0)
	arena.map.time = 4.2
	report.call("colony bridge reforms", arena.map.height(Vector2.ZERO) == 0)
	fresh.call("nursery", Vector2.ZERO)
	colony = arena.map.colony
	arena.map.strike_area(Maps.Colony.EGGS[0], 5, Vector2.ZERO, PI, arena, me)
	report.call("colony guards pursue the culprit", colony.state.guards.size() == 3 and colony.targets[1] == me)
	fresh.call("scent", Vector2.ZERO)
	colony = arena.map.colony
	colony.update(arena.map, arena, 0.01)
	var rival = Arena.Actor.new()
	rival.team = 1
	rival.pos = me.pos
	arena.actors.append(rival)
	arena.map.time = 1.0
	colony.update(arena.map, arena, 0.01)
	report.call("colony mark passes by touch", colony.marked == rival)
	arena.map.time = 6.5
	colony.update(arena.map, arena, 0.01)
	report.call("colony mark expires", colony.marked == null)
	arena.actors.erase(rival)
	fresh.call("queenhall", Maps.Colony.FOOD[0])
	colony = arena.map.colony
	colony.update(arena.map, arena, 0.01)
	report.call("colony theft causes suspicion", colony.state.rep == [-1,0] and colony.thieves.has(me))
	me.pos = Maps.Colony.NEST + Vector2(70,0)
	colony.update(arena.map, arena, 0.01)
	report.call("colony return earns favor", colony.state.rep == [2,0] and not colony.thieves.has(me))
	colony.hit(arena.map, arena, rival, Maps.Colony.NEST + Vector2(0, 88), 85, Vector2.ZERO, PI, true)
	report.call("colony nearby blasts spare queen", colony.state.rep[1] == 0)
	colony.hit(arena.map, arena, rival, Maps.Colony.NEST, 5, Vector2.ZERO, PI)
	report.call("colony reputation independent", colony.state.rep[0] > 0 and colony.state.rep[1] <= -2)
	colony.hit(arena.map, arena, me, Maps.Colony.NEST, 5, Vector2.ZERO, PI)
	report.call("colony both teams hostile", colony.state.rep[0] <= -2 and colony.state.rep[1] <= -2)
	arena.map.time = 5
	report.call("colony fortification blocks shots", arena.map.solid_at(Vector2(103,-150), 4) != null)
	arena.map.time = 8.5
	colony.update(arena.map, arena, 0.01)
	report.call("colony defend dispatch", colony.state.guards.size() >= 3)
	arena.map.time = 13.5
	report.call("colony evacuation collapses floor", arena.map.height(Vector2(0,180)) < 0)
	fresh.call("queenhall", Vector2(-390,0))
	colony = arena.map.colony
	colony.update(arena.map, arena, 0.01)
	report.call("colony fresh queen round resets both teams", colony.state.rep == [0,0] and colony.state.guards.is_empty())
	colony.hit(arena.map, arena, me, colony.state.raid[0].p, 2, Vector2.ZERO, PI)
	report.call("colony protecting the nest earns favor", colony.state.rep == [2,0])
	var shuffled: bool = true
	for trial in 24:
		var picks: Array = Maps.run_order(Data.ROUNDS.size())
		var distinct := {}
		for pick in picks:
			distinct[Maps.make(pick).theme] = true
		shuffled = shuffled and distinct.size() == mini(Maps.THEME_ORDER.size(), Data.ROUNDS.size())
	report.call("colony independent shuffled rounds", shuffled)
	for inlet_id in ["breakers","drains","pearls","shellrush","sandbars","kinggrip"]:
		var inlet = Maps.make(inlet_id)
		report.call("shore starts "+inlet_id, inlet.shore != null and inlet.spawns.all(func(at): return inlet.on_floor(at) and not inlet._bad_start(at)))
	fresh.call("breakers", Vector2.ZERO)
	me.shield_hp = 0
	me.rush_t = 0
	me.dodge_t = 0
	me.knock = Vector2.ZERO
	arena.map.time = 2.46
	arena.map.shore.wave(arena.map, arena)
	var eastward: bool = me.knock.x > 0
	me.knock = Vector2.ZERO
	arena.map.time += 5
	arena.map.shore.wave(arena.map, arena)
	report.call("shore alternating breakers", eastward and me.knock.x < 0)
	fresh.call("drains", Maps.Shore.DRAINS[0])
	arena.map.shore.update(arena.map, arena, 0.02)
	report.call("shore drain exit", me.pos == Maps.Shore.DRAINS[1] and me.port_t > 0)
	fresh.call("pearls", Vector2(-310,0))
	arena._shoot(me, "ember_dart", Data.ABILITIES.ember_dart, Vector2.RIGHT)
	var pearl_shot = arena.shots.pop_back()
	pearl_shot.pos = Vector2.ZERO
	var caught_pearl: bool = arena.map.shore.catch_pearl(arena.map, pearl_shot)
	arena.map.time = 0.95
	arena.map.shore.release(arena.map, arena)
	report.call("shore pearl returns once", caught_pearl and arena.shots.has(pearl_shot) and pearl_shot.vel.x < 0 and pearl_shot.wild and not arena.map.shore.catch_pearl(arena.map, pearl_shot))
	fresh.call("shellrush", Maps.Shore.SHELLS[0])
	me.rush_t = 0.1
	arena.map.shore.update(arena.map, arena, 0.02)
	rival.pos = me.pos + Vector2(18,0)
	rival.knock = Vector2.ZERO
	arena.actors.append(rival)
	arena.map.shore.update(arena.map, arena, 0.02)
	report.call("shore shell ram", rival.knock.x > 0 and arena.map.shore.worn.is_empty())
	arena.actors.erase(rival)
	me.rush_t = 0
	fresh.call("sandbars", Vector2.ZERO)
	arena.map.time = 3.2
	report.call("shore staggered sand", arena.map.shift_live(arena.map.features[0]) != arena.map.shift_live(arena.map.features[1]))
	fresh.call("kinggrip", Vector2.ZERO)
	var claw_tick := func(t: float):
		arena.map.time = t
		arena.map.shore.king(arena.map, arena)
	claw_tick.call(1.2)
	me.pos.x = 225
	claw_tick.call(2.4)
	report.call("shore dodge", arena.map.shore.state.phase == "miss")
	claw_tick.call(6.8)
	claw_tick.call(8.1)
	report.call("shore grab", arena.map.shore.victim == me)
	arena.map.strike_area(me.pos, 44, Vector2.RIGHT, PI, arena, me)
	report.call("shore rescue", arena.map.shore.state.phase == "free")
	claw_tick.call(12.4)
	claw_tick.call(13.7)
	claw_tick.call(15.4)
	report.call("shore throw", arena.map.shore.state.phase == "thrown" and me.knock.y > 0)
	for nest_id in ["palace","bitter","gallery","orchard","intruder","disturb"]:
		var hive = Maps.make(nest_id)
		report.call("nest safe "+nest_id,hive.nest != null and hive.spawns.all(func(at): return hive.on_floor(at) and not hive._bad_start(at)))
	fresh.call("palace",Vector2(-100,0))
	var n_tick := func(t: float):
		arena.map.time = t
		arena.map.nest.update(arena.map,arena,0.03)
	arena.map.strike_area(me.pos,80,Vector2.RIGHT,0.1,arena,me)
	report.call("nest breach",arena.map.solid_at(Vector2.ZERO,10)==null and arena.map.nest.state.guards.size()==1)
	fresh.call("bitter",Maps.Nest.BUD[0]+Vector2(100,0))
	me.venom = 0
	arena.map.nest.hit(arena.map,arena,Maps.Nest.BUD[0],10,Vector2.RIGHT,PI,false)
	n_tick.call(0.1)
	report.call("nest spray",me.venom>0)
	fresh.call("gallery",Vector2.ZERO)
	n_tick.call(1.6)
	me.venom = 0
	n_tick.call(2.8)
	report.call("nest pierce",me.venom>0)
	fresh.call("orchard",Vector2.ZERO)
	me.venom = 0
	arena.map.nest.hit(arena.map,arena,Vector2.ZERO,10,Vector2.ZERO,PI,false)
	n_tick.call(0.5)
	report.call("nest fruit",me.venom>0)
	me.pos = Maps.Nest.FRUIT[3]
	me.hp = me.max_hp-15
	arena.map.nest.hit(arena.map,arena,me.pos,10,Vector2.ZERO,PI,false)
	n_tick.call(1.6)
	report.call("nest nectar",me.hp > me.max_hp-15)
	fresh.call("intruder",Vector2.ZERO)
	n_tick.call(2.0)
	report.call("nest scout",arena.map.nest.marked==me and arena.map.nest.state.guards.size()==3)
	me.pos = Vector2(-300,-85)
	for step in 23:
		n_tick.call(2.0)
	report.call("nest lost sight",arena.map.nest.marked==null and arena.map.nest.state.guards.is_empty())
	fresh.call("disturb",Vector2.ZERO)
	arena.map.nest.noise(0,40)
	n_tick.call(1.2)
	report.call("nest quiet",arena.map.nest.state.heat<40)
	arena.map.nest.noise(1.2,80)
	n_tick.call(1.3)
	report.call("nest eruption",arena.map.nest.state.guards.size()==16)
	for step in 60:
		n_tick.call(6.5+step*0.03)
	report.call("nest settles",arena.map.nest.state.guards.is_empty())
	me.venom = 0
	me.venom_t = 0
	# fired into the wind from inside it, it comes straight back
	fresh.call("crosswinds", Vector2(100, -182))
	arena.practice = false
	me.hp = me.max_hp
	arena._shoot(me, "ember_dart", Data.ABILITIES.ember_dart, Vector2.LEFT)
	await _wait(0.3)
	report.call("a wild shot can hit its own shooter (hp %d)" % me.hp, me.hp < me.max_hp)
	arena.practice = true
	# a computer bug has to turn before it can shoot
	fresh.call("", Vector2(-200, 0))
	arena.set_kit(me, Data.kit("fire"))
	var mark = arena.actors.filter(func(x): return x.kind == "dummy")[0]
	mark.pos = Vector2(100, 0)
	me.facing = Vector2.LEFT
	me.move = Vector2.ZERO
	me.casts.clear()
	arena.shots.clear()
	me.casts.append([Data.PRIMARY, mark.pos])
	arena._update_actor(me, 1.0 / 60.0)
	var waited: bool = me.casting == Data.PRIMARY and arena.shots.is_empty() and arena.rooted_by_cast(me)
	arena._update_actor(me, 1.0)
	report.call("an attack takes a moment to cast and holds the bug", waited and me.casting < 0)
	report.call("an attack goes the way the bug faces", arena.shots.size() == 1 and arena.shots[0].vel.x < 0.0)
	me.cds[Data.PRIMARY] = 0.0
	me.casts.append([Data.PRIMARY, mark.pos])
	arena._update_actor(me, 1.0 / 60.0)
	me.stun_t = 1.0
	arena._update_actor(me, 1.0 / 60.0)
	report.call("a stun breaks the cast and the attack is not spent", me.casting < 0 and me.cds[Data.PRIMARY] <= 0.0)
	me.stun_t = 0.0
	arena.set_kit(me, Data.kit("air"))
	me.casts.append([Data.PRIMARY, mark.pos])
	arena.shots.clear()
	arena._update_actor(me, 1.0 / 60.0)
	report.call("Gale casts at once", me.casting < 0 and arena.shots.size() == 1)
	arena.set_kit(me, Data.kit("fire"))
	me.cds[Data.PRIMARY] = 0.0
	me.aim_slot = -1
	Arena.Brain._start_aim(me, Data.PRIMARY, mark, Vector2.ZERO)
	me.casts.clear()
	Arena.Brain._line_up(me, arena, 1.0 / 60.0, null)
	report.call("the computer walks to line up instead", me.casts.is_empty() and me.move.x > 0.9)
	for i in 90:
		if me.casts.is_empty():
			arena._turn(me, 1.0 / 60.0)
			Arena.Brain._line_up(me, arena, 1.0 / 60.0, null)
	report.call("and shoots once it has turned", me.casts.size() == 1 and me.facing.x > 0.9)
	me.casts.clear()
	# the pill bug: a roll knocks foes aside, a hard shell takes half
	fresh.call("", Vector2(-200, 0))
	arena.set_kit(me, Data.kit("earth"))
	var rolled = arena.actors.filter(func(x): return x.kind == "dummy")[0]
	rolled.pos = Vector2(-90, 0)
	rolled.hp = rolled.max_hp
	me.facing = Vector2.RIGHT
	arena._cast(me, Data.MOVEMENT, me.pos + Vector2.RIGHT * 200.0)
	for i in 30:
		arena._update_actor(me, 1.0 / 60.0)
	report.call("a roll strikes and sweeps a foe aside (hp %d, y %d)" % [rolled.hp, rolled.pos.y], rolled.hp < rolled.max_hp and absf(rolled.knock.y) + absf(rolled.pos.y) > 10.0)
	arena.practice = false
	me.hp = me.max_hp
	me.shield_hp = 0.0
	me.guard_t = 0.0
	arena.hit(me, 10.0, Vector2.ZERO, null)
	var plain: float = me.max_hp - me.hp
	me.hp = me.max_hp
	me.cds[Data.UTILITY] = 0.0
	arena._cast(me, Data.UTILITY, me.pos)
	arena.hit(me, 10.0, Vector2.ZERO, null)
	report.call("harden halves damage (%.0f then %.0f)" % [plain, me.max_hp - me.hp], me.max_hp - me.hp < plain * 0.6)
	arena.practice = true
	# off the edge of a sky map
	fresh.call("crosswinds", Vector2(-400, 0))
	arena.practice = false
	me.hp = me.max_hp
	me.knock = Vector2.ZERO
	me.blown = false
	me.rush_t = 0.0
	me.placed = false
	arena._settle(me)
	me.move = Vector2.LEFT
	for i in 60:
		me.move = Vector2.LEFT
		me.pos.x -= 5.0
		arena._settle(me)
	report.call("you cannot walk off a sky map (x %d)" % me.pos.x, me.alive and arena.map.on_floor(me.pos))
	me.knock = Vector2.LEFT * 600.0
	me.pos = Vector2(-640, 0)
	arena._settle(me)
	report.call("knocked off a sky map you die", not me.alive)
	me.alive = true
	me.hp = me.max_hp
	me.knock = Vector2.ZERO
	arena.practice = true
	# the dragonfly's own tricks
	arena.set_kit(me, Data.kit("air"))
	fresh.call("", Vector2(0, 0))
	var back: Dictionary = {"pos": Vector2(90, 0), "vel": Vector2(-250, 0), "team": 1, "from": arena.actors.filter(func(a): return a.kind == "dummy")[0], "id": "spit",
		"lo": 8.0, "hi": 8.0, "kb": 100.0, "r": 10.0, "life": 2.0, "color": Color.WHITE, "burn": [], "h": 0.0, "heal_self": 0.0, "blast": 0.0, "seed": 0.0, "steer": false, "hit": {}, "pow": 1.0, "heal": 1.0}
	arena.shots.append(back)
	arena._cast(me, Data.UTILITY, Vector2(90, 0))
	report.call("wing storm throws a shot back", back.team == 0 and back.vel.x > 0.0)
	fresh.call("", Vector2(-200, 0))
	var prey = arena.actors.filter(func(a): return a.kind == "dummy")[0]
	prey.pos = Vector2(10, 40)
	prey.hp = prey.max_hp
	var from: Vector2 = prey.pos
	me.cds[Data.ULTIMATE] = 0.0
	arena._cast(me, Data.ULTIMATE, Vector2(100, 0))
	await _wait(4.2)
	report.call("tornado hurts and throws (hp %d, moved %d)" % [prey.hp, prey.pos.distance_to(from)], prey.hp < prey.max_hp - 10.0 and prey.pos.distance_to(from) > 60.0)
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
	# Shifting ground: it lifts whoever stands on it, shuts out whoever does not, and drops
	# whoever is over a pit when it opens.
	fresh.call("seesaw", Vector2(180, 0))
	arena.map.time = 0.2
	await _wait(1.5)
	report.call("rising ground lifts you (level %.1f, moved %d)" % [me.level, me.pos.distance_to(Vector2(180, 0))], me.level > 0.9 and me.pos.distance_to(Vector2(180, 0)) < 40.0)
	fresh.call("seesaw", Vector2(0, 0))
	arena.map.time = 0.9
	me.rush_dir = Vector2.RIGHT
	me.rush_t = 0.4
	await _wait(1.0)
	report.call("rising ground is a cliff from outside (x %d)" % me.pos.x, me.pos.x < 70.0)
	fresh.call("seesaw", Vector2(0, 0))
	arena.map.time = 4.5
	me.rush_dir = Vector2.RIGHT
	me.rush_t = 0.4
	await _wait(1.0)
	report.call("resting ground can be walked on (x %d)" % me.pos.x, me.pos.x > 70.0)
	fresh.call("breathing", Vector2(0, 0))
	arena.map.time = 0.2
	await _wait(1.4)
	report.call("an opening pit drops you out (%d, %d)" % [me.pos.x, me.pos.y], not arena.map.opening_at(me.pos) and arena.map.height(me.pos) >= 0.0 and me.pos.length() > 90.0)
	get_tree().quit()


# ---------------------------------------------------------------- the duel

func start_duel() -> void:
	arena = null
	duel = {"score": [0, 0], "round": 0, "first": rng.randi() % 2, "bases": ["", ""], "maps": Maps.run_order(3), "pool": Data.draw_pool(rng),
		"kits": [["", "", "", "", "", "", ""], ["", "", "", "", "", "", ""]], "turns": [], "wait": 0.0, "slot": -9, "pvp": 0}
	if online.is_host() and online.players.size() > 1:
		duel.pvp = online.players[1].id  # a friend plays the rival
	_start_duel_draft()


## This round's picks, in order: each slot goes to whoever picks first, then to the other.
func _start_duel_draft() -> void:
	var slots: Array = DUEL_SLOTS[duel.round].duplicate()
	if duel.round == 0:
		slots.push_front(-1)  # the starting bug
	duel.turns = []
	for slot in slots:
		duel.turns.append([slot, duel.first])
		duel.turns.append([slot, 1 - duel.first])
	duel.slot = -9
	drafting = true
	_next_duel_turn()


func _next_duel_turn() -> void:
	if duel.turns.is_empty():
		_start_duel_round()
		return
	var turn: Array = duel.turns[0]
	if turn[0] != duel.slot:
		duel.slot = turn[0]
		draft_slot = turn[0]
		draft_claims.clear()
		_duel_screen()
	duel.wait = rng.randf_range(0.7, 1.4) if turn[1] == 1 else 0.0
	_duel_status()
	_duel_send_draft()


## Is a friend playing the rival (and still here)?
func _duel_pvp() -> bool:
	return not duel.is_empty() and int(duel.get("pvp", 0)) != 0 and online.is_host() and online.players.any(func(p): return p.id == int(duel.pvp))


## The friend's screen for this turn: the same cards, and whether it is their turn.
func _duel_send_draft() -> void:
	if not _duel_pvp() or duel.turns.is_empty():
		return
	var score: Array = duel.score
	var note := "Duel round %d on %s.   Host %d, You %d." % [duel.round + 1, Maps.make(duel.maps[duel.round]).title, score[0], score[1]]
	online.send_draft(int(duel.pvp), {"slot": draft_slot, "mode": "duel", "round": duel.round, "map": "", "pool": duel.pool, "you": 1,
		"options": _options(), "claims": draft_claims.duplicate(), "names": ["Host", online.name_of(int(duel.pvp))], "kit": duel.kits[1],
		"levels": [1, 1, 1, 1, 1, 1, 1], "base": duel.bases[1], "note": note, "mine": duel.turns[0][1] == 1})


func _duel_screen() -> void:
	draft_cards.clear()
	var v := _new_screen()
	var heading: String = "Pick your bug" if draft_slot < 0 else "Pick your %s" % Data.SLOT_NAMES[draft_slot]
	v.add_child(UI.label(heading, 46, Color(1.0, 0.62, 0.25), true))
	var score: Array = duel.score
	v.add_child(UI.label("Duel round %d on %s.   You %d, Rival %d.   %s rival." % [duel.round + 1, Maps.make(duel.maps[duel.round]).title, score[0], score[1], Data.DIFFICULTY[clampi(int(Game.data.get("ai", 1)), 0, 2)].name], 24, Color(0.9, 0.82, 0.8), true))
	draft_log = UI.label("", 26, Color(1.0, 0.9, 0.55), true)
	v.add_child(draft_log)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for id in _options():
		var title: String = Data.BUGS[id] if draft_slot < 0 else Data.ABILITIES[id].name
		var body: String = "%s. %s" % [Data.ELEMENTS[id].name, Data.ELEMENTS[id].tag] if draft_slot < 0 else Data.ABILITIES[id].desc
		var card := UI.card(title, body, Data.element_color(_el_of(id)), 480 if draft_slot < 0 else 420, _duel_grab.bind(id))
		card.custom_minimum_size.x = 350
		row.add_child(card)
		var column: VBoxContainer = card.get_meta("content").get_child(0)
		var spells: Array = duel.kits[0].duplicate()
		if draft_slot >= 0:
			spells[draft_slot] = id
		var base: String = id if draft_slot < 0 else duel.bases[0]
		var pic: Control = _preview(Bugs.build(spells, base)) if draft_slot < 0 else _demo(id, Bugs.build(spells, base))
		column.add_child(pic)
		column.move_child(pic, 1)
		if draft_slot < 0:
			_bars(column, spells, base)
		else:
			_bars(column, spells, base, duel.kits[0])
		draft_cards[id] = card
	for side in 2:
		var have: Array = []
		for slot in Data.SLOTS:
			if duel.kits[side][slot] != "":
				have.append(Data.ABILITIES[duel.kits[side][slot]].name)
		var who := "Your" if side == 0 else "Rival's"
		var bug: String = "" if duel.bases[side] == "" else "%s: " % Data.BUGS[duel.bases[side]]
		v.add_child(UI.label("%s %s%s" % [who, bug, ", ".join(have) if not have.is_empty() else "abilities: none yet"], 22, Color(0.75, 0.68, 0.7) if side == 0 else Color(0.85, 0.55, 0.55), true))
	back_action = show_title


func _duel_status() -> void:
	if not is_instance_valid(draft_log) or duel.turns.is_empty():
		return
	var mine: bool = duel.turns[0][1] == 0
	var rival: String = "The rival" if not _duel_pvp() else online.name_of(int(duel.pvp))
	var why := ""
	var score: Array = duel.score
	if score[0] != score[1]:
		why = " The one behind picks first."
	draft_log.text = ("Your pick." if mine else rival + " is picking...") + (why if draft_claims.is_empty() else "")


func _duel_grab(id: String) -> void:
	if drafting and not duel.turns.is_empty() and duel.turns[0][1] == 0 and not draft_claims.has(id):
		_duel_take(0, id)


func _duel_take(side: int, id: String) -> void:
	draft_claims[id] = side
	if draft_slot < 0:
		duel.bases[side] = id
	else:
		duel.kits[side][draft_slot] = id
	var card: Button = draft_cards[id]
	var had_focus := card.has_focus()
	card.disabled = true
	if had_focus:
		UI.focus_first(screen)
	var column: VBoxContainer = card.get_meta("content").get_child(0)
	column.add_child(UI.label("YOURS" if side == 0 else "Taken by the rival", 26, Color(1.0, 0.85, 0.4) if side == 0 else Color(0.9, 0.5, 0.5)))
	if side == 1:
		card.modulate = Color(1, 1, 1, 0.45)
	Game.sfx("pick")
	duel.turns.pop_front()
	if _duel_pvp():
		online.send_claims(draft_claims, ["Host", online.name_of(int(duel.pvp))])
	if duel.turns.is_empty() or duel.turns[0][0] != draft_slot:
		draft_log.text = ""
		duel.wait = 1.1  # a moment to see what went where
	else:
		_next_duel_turn()


## The rival favours its own bug's element a little, and otherwise takes what is there.
func _duel_choice(side: int) -> String:
	var options: Array = _options().filter(func(id): return not draft_claims.has(id))
	for id in options:
		if _el_of(id) == duel.bases[side] and rng.randf() < 0.4:
			return id
	return options[rng.randi() % options.size()]


func _duel_process(delta: float) -> void:
	if not drafting:
		return
	# Both picks of a slot are in: show them briefly, then move on.
	if duel.turns.is_empty() or duel.turns[0][0] != draft_slot:
		duel.wait -= delta
		if duel.wait <= 0.0 or duel_test > 0:
			_next_duel_turn()
		return
	var side: int = duel.turns[0][1]
	if side == 1 and _duel_pvp():
		return  # the friend chooses
	if side == 1 or duel_test > 0:
		duel.wait -= delta
		if duel.wait <= 0.0 or duel_test > 0:
			_duel_take(side, _duel_choice(side))


func _start_duel_round() -> void:
	drafting = false
	_clear_screen()
	arena = Arena.new()
	arena.duel = true
	arena.duel_round = duel.round
	arena.duel_score = duel.score
	arena.map_id = duel.maps[duel.round]
	arena.kits = duel.kits
	arena.bases = duel.bases
	arena.pool = duel.pool
	arena.autoplay = duel_test > 0 or shots
	arena.finished.connect(_on_round_finished)
	if _duel_pvp():
		arena.net = "host"
		arena.online = online
		online.send_round({"duel": true, "map": arena.map_id, "round": duel.round})
	add_child(arena)


func _on_duel_round_finished(result: String) -> void:
	var seconds: float = arena.time
	var map_id: String = arena.map_id
	arena.queue_free()
	arena = null
	if result == "quit":
		show_title()
		return
	var winner := 0 if result == "won" else 1
	duel.score[winner] += 1
	if duel_test > 0:
		print("DUELTEST round %d on %s: %s after %.0fs, score %d-%d, kits %s / %s" % [duel.round + 1, map_id, result, seconds,
			duel.score[0], duel.score[1], str(duel.kits[0]), str(duel.kits[1])])
	if duel.score[winner] >= DUEL_WINS:
		if duel_test > 0:
			duel_test -= 1
			if duel_test > 0:
				start_duel()
			else:
				get_tree().quit()
			return
		_show_duel_end(winner == 0)
		return
	# Whoever is behind picks first; level scores go to whoever just lost.
	var score: Array = duel.score
	duel.first = 1 - winner if score[0] == score[1] else (0 if score[0] < score[1] else 1)
	duel.round += 1
	_start_duel_draft()


func _show_duel_end(won: bool) -> void:
	if _duel_pvp():
		online.send_end("duel_lost" if won else "duel_won")
	var score: Array = duel.score
	duel = {}
	var v := _new_screen()
	v.add_child(UI.label("You Win the Duel" if won else "The Rival Wins", 60, Color(1.0, 0.85, 0.4) if won else Color(0.9, 0.45, 0.4), true))
	v.add_child(UI.label("%d rounds to %d." % [maxi(score[0], score[1]), mini(score[0], score[1])], 28, Color(0.9, 0.82, 0.8), true))
	var box := _narrow_box(v)
	box.add_child(UI.button("Duel Again", start_duel, 80))
	box.add_child(UI.button("Main Menu", show_title, 72))
	back_action = show_title


## godot --path game -- --duelshots   the draft and a duel round.
func _duel_shots() -> void:
	shots = true
	Game.persist = false
	await _wait(0.5)
	show_title()
	await _shot("duel_title")
	start_duel()
	duel.first = 1
	_start_duel_draft()
	await _wait(2.0)
	await _shot("duel_draft_bug")
	duel.bases = ["fire", "plasma"]
	duel.score = [0, 1]
	duel.round = 1
	duel.first = 0
	duel.kits = [["ember_dart", "plasma_orb", "", "", "", "", ""], ["arc_bolt", "fireball", "", "", "", "", ""]]
	_start_duel_draft()
	await _shot("duel_draft")
	_start_duel_round()
	await _wait(4.0)
	await _shot("duel_round")
	get_tree().quit()


## godot --headless --path game -- --pathtest   can a computer player walk to a target on every map?
func _path_test() -> void:
	Game.persist = false
	start_practice()
	await _wait(0.2)
	arena.set_process(false)
	var total := 0
	var made := 0
	seed(7)
	for id in Maps.ids():
		var ok := 0
		var tries := 30
		for n in tries:
			var map = Maps.make(id)
			map.radius = 345.0
			arena.map = map
			var spot := func() -> Vector2:
				return map.safe_spot(Vector2(randf_range(-480.0, 480.0), randf_range(-290.0, 290.0)))
			var a = Arena.Actor.new()
			var goal = Arena.Actor.new()
			a.radius = 20.0
			a.speed = 175.0
			a.pos = spot.call()
			goal.team = 1
			goal.pos = spot.call()
			a.last_pos = a.pos
			arena.actors.assign([a])
			for step in 360:  # twelve seconds
				var move: Vector2 = map.steer(a, (goal.pos - a.pos).normalized(), goal)
				a.pos += move * a.speed / 30.0
				a.hp = a.max_hp
				a.stun_t = 0.0
				map.update(1.0 / 30.0, arena)
				if a.pos.distance_to(goal.pos) < 90.0 and not map.blocked(a.pos, goal.pos):
					ok += 1
					break
		print("PATH %-10s %d of %d" % [id, ok, tries])
		total += tries
		made += ok
	print("PATH total %d of %d" % [made, total])
	get_tree().quit()


## godot --path game -- --worldmap   a top-down picture of the whole adventure world.
func _world_map() -> void:
	Game.persist = false
	var World = Arena.World
	var land := "bloom"
	for word in OS.get_cmdline_user_args():
		if word in Run.WORLDS or word in ["first_meadow", "woodland", "marsh"]:
			land = word
	World.prepare(7, land in ["first_meadow", "woodland", "marsh"])
	var scale := 0.125 if land in ["first_meadow", "woodland", "marsh"] else 0.25
	var port := SubViewport.new()
	port.size = Vector2i(((World.half(land) * 2.0 + Vector2(240, 240)) * scale).round())
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	var sheet := Node2D.new()
	sheet.position = Vector2(port.size) / 2.0
	sheet.scale = Vector2(scale, scale)
	sheet.draw.connect(_draw_area_picture.bind(sheet, land))
	port.add_child(sheet)
	add_child(port)
	for i in 4:
		await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("user://world_map_%s.png" % land)
	port.get_texture().get_image().save_png(path)
	print("SHOT " + path)
	get_tree().quit()


func _draw_area_picture(c: Node2D, key: String) -> void:
	var World = Arena.World
	var def: Dictionary = World.AREAS[key]
	World.draw_land(c, key)
	var size: Vector2 = World.half(key)
	for x in ceili(size.x / 450):
		for y in ceili(size.y / 400):
			World.draw_tile(c, key, Rect2(-size + Vector2(x * 900, y * 800), Vector2(900, 800)))
	var map = World.make_map(key)
	map.features = map.everything
	map.draw_floor(c)
	World.draw_things(c, key, [], 0, 0.0)
	for camp in def.camps:
		var members: Array = []
		for kind in camp[2]:
			for k in int(camp[2][kind]):
				members.append(kind)
		for k in members.size():
			var at: Vector2 = Vector2(camp[0], camp[1]) + Vector2.from_angle(TAU * k / members.size()) * (20.0 + 12.0 * members.size())
			var kind: String = members[k]
			if kind in ["rival", "novice"]:
				Bugs.draw(c, Bugs.build(["", "", "", "", "", "", ""], "spider"), at, PI / 2.0, 0.9, Color(0.85, 0.25, 0.3))
			elif kind == "mound":
				Arena.Art.mound(c, at, 40.0, false, 0.0)
			else:
				Bugs.draw_monster(c, kind, at, PI / 2.0, Data.FOES[kind].r * 1.3, Arena.Art.tint_of(kind), 0.0, false, false)
	if def.has("boss"):
		Bugs.draw_monster(c, "warden", Vector2(def.boss[0], def.boss[1]), PI / 2.0, 70.0, Arena.Art.tint_of("warden"), 0.0, false, false)
	map.draw_cover(c, [])
	var font := ThemeDB.fallback_font
	for site in def.sites:
		var at: Vector2 = site.at + Vector2(-400, -site.reach.y - 20.0)
		c.draw_string_outline(font, at, site.name, HORIZONTAL_ALIGNMENT_CENTER, 800, 84, 20, Color(0, 0, 0, 0.9))
		c.draw_string(font, at, site.name, HORIZONTAL_ALIGNMENT_CENTER, 800, 84, Color(1.0, 0.7, 0.85) if site.major else Color.WHITE)


## godot --headless --path game -- --updatetest   asks GitHub for the latest release as if this were
## an old version, downloads it into a scratch folder and checks the swap.
func _update_test() -> void:
	Game.persist = false
	var dir := ProjectSettings.globalize_path("user://updatetest")
	DirAccess.make_dir_recursive_absolute(dir)
	var exe := dir + "/KickinChitin.exe"
	var f := FileAccess.open(exe, FileAccess.WRITE)
	f.store_string("old game")
	f.close()
	var u = Updater.new()
	u.current_version = "0.0.1"
	u.install_exe = exe
	u.relaunch = false
	add_child(u)
	var results: Array = []
	var say := func(what: String, ok: bool): print("UPDATE ", "ok   " if ok else "FAIL ", what)
	say.call("1.10.0 is newer than 1.9.0", Updater.is_newer("1.10.0", "1.9.0") and not Updater.is_newer("1.7.0", "1.7.0") and not Updater.is_newer("1.6.9", "1.7.0"))
	u.check()
	await u.changed
	say.call("finds the latest release (%s)" % u.found_version, u.state == "found" and u.found_version != "")
	u.install()
	while u.state == "downloading" or u.state == "installing":
		await u.changed
	say.call("installs it (%s)" % u.message, u.state == "installed")
	var size := FileAccess.open(exe, FileAccess.READ).get_length() if FileAccess.file_exists(exe) else 0
	say.call("the new game is in place (%d MB)" % (size / 1048576), size > 20 * 1048576)
	say.call("the old game was kept aside", FileAccess.file_exists(exe + ".old"))
	DirAccess.remove_absolute(exe)
	DirAccess.remove_absolute(exe + ".old")
	get_tree().quit()


## godot --headless --path game -- --costtest   how long the route grid takes to rebuild on each map.
func _cost_test() -> void:
	Game.persist = false
	start_practice()
	await _wait(0.2)
	arena.set_process(false)
	var World = Arena.World
	var maps: Array = []
	for id in Maps.ids():
		maps.append([id, Maps.make(id)])
	for key in World.AREAS:
		maps.append(["area " + key, World.make_map(key)])
	for pair in maps:
		var m = pair[1]
		m.radius = 345.0
		var t0 := Time.get_ticks_usec()
		for i in 5:
			m.grid = null
			m._build_grid()
		var build: float = (Time.get_ticks_usec() - t0) / 5000.0
		t0 = Time.get_ticks_usec()
		for i in 20:
			m.time += 0.4
			m._build_grid()
		var again: float = (Time.get_ticks_usec() - t0) / 20000.0
		var a = Arena.Actor.new()
		a.pos = m.safe_spot(Vector2(-300, 0))
		var goal = Arena.Actor.new()
		goal.pos = m.safe_spot(Vector2(300, 0))
		t0 = Time.get_ticks_usec()
		for i in 20:
			m.path_dir(a, goal.pos)
		var path: float = (Time.get_ticks_usec() - t0) / 20000.0
		print("COST %-18s grid %.2f ms   refresh %.2f ms   route %.2f ms" % [pair[0], build, again, path])
	get_tree().quit()


## godot --headless --path game -- --heighttest   ramps, cliffs, pits and shooting up and down.
func _height_test() -> void:
	Game.persist = false
	start_practice()
	await _wait(0.3)
	var a = arena.me
	arena.set_process(false)
	var Maps = load("res://maps.gd")
	arena.map = Maps.make("mesa")
	arena.map.radius = arena.radius
	var say := func(what: String, ok: bool): print("HEIGHT %s: %s" % [what, "ok" if ok else "FAIL"])
	var put := func(at: Vector2):
		a.pos = at
		a.placed = false
		a.rush_t = 0.0
		a.over_pit = false
		a.knock = Vector2.ZERO
		a.hp = a.max_hp
		arena._settle(a)
	var walk := func(move: Vector2, steps: int):
		for i in steps:
			a.pos += move * 6.0
			arena._settle(a)
	put.call(Vector2(0, 220))
	walk.call(Vector2.UP, 40)
	say.call("a cliff stops you walking up", a.level == 0.0 and a.pos.y >= 139.0)
	put.call(Vector2(-380, 0))
	walk.call(Vector2.RIGHT, 50)
	say.call("the ramp takes you up", a.level == 1.0)
	walk.call(Vector2.DOWN, 40)
	say.call("you can drop off the edge", a.level == 0.0 and a.pos.y > 140.0)
	say.call("attacks do not reach up", arena.map.blocked(Vector2(0, 220), Vector2(0, 0)))
	say.call("attacks reach down", not arena.map.blocked(Vector2(0, 0), Vector2(0, 220)))
	arena.map = Maps.make("sinkholes")
	arena.map.radius = arena.radius
	put.call(Vector2(-310, -155))
	walk.call(Vector2.RIGHT, 30)
	say.call("you stop at the lip of a pit", a.pos.x <= -240.0 and a.hp == a.max_hp)
	put.call(Vector2(-250, -155))
	a.knock = Vector2(400, 0)
	a.pos.x += 30.0
	var before: float = a.hp
	var keep: bool = arena.practice
	arena.practice = false
	arena._settle(a)
	say.call("a knockback drops you in", a.hp < before and arena.map.height(a.pos) == 0.0)
	put.call(Vector2(-250, -155))
	before = a.hp
	a.rush_t = 0.2
	a.pos.x = -160.0
	arena._settle(a)
	say.call("a dash flies over", a.hp == before and a.pos.x == -160.0)
	a.rush_t = 0.0
	arena._settle(a)
	say.call("a dash that ends over one falls", a.hp < before)
	arena.practice = keep
	# every new map: the computer finds its way from one side to the other and up top
	for id in ["mesa", "sinkholes", "terraces"]:
		var map = Maps.make(id)
		map.radius = arena.radius
		arena.map = map
		var goals: Array = [map.spawns[1]]
		if id == "mesa":
			goals.append(Vector2(0, 0))
		if id == "terraces":
			goals.append(Vector2(0, -225))
		for goal_pos in goals:
			for from in [map.spawns[0], Vector2(0, 260), Vector2(0, -280) if id != "terraces" else Vector2(-430, -200)]:
				var b = Arena.Actor.new()
				b.radius = 20.0
				b.pos = map.safe_spot(from)
				arena._settle(b)
				var goal = Arena.Actor.new()
				goal.team = 1
				goal.pos = goal_pos
				var team: Array = arena.actors
				arena.actors = [b]
				var there := false
				for step in 900:
					var move: Vector2 = map.steer(b, (goal.pos - b.pos).normalized(), goal)
					b.pos += move * 175.0 / 30.0
					b.hp = b.max_hp
					b.stun_t = 0.0
					map.update(1.0 / 30.0, arena)
					arena._settle(b)
					if b.pos.distance_to(goal.pos) < 40.0 and absf(b.level - map.height(goal.pos)) < 0.5:
						there = true
						break
				arena.actors = team
				say.call("%s: from %s reaches %s (stopped %s)" % [id, from, goal_pos, b.pos.round()], there)
	get_tree().quit()


## godot --headless --path game -- --silktest   the wall of webs, ground webs and the weaver.
func _silk_test() -> void:
	Game.persist = false
	start_practice()
	await _wait(0.3)
	var me = arena.me
	me.control = "test"
	var report := func(what: String, ok: bool): print("SILKTEST %s: %s" % [what, "ok" if ok else "FAIL"])
	var fresh := func(id: String, at: Vector2):
		arena.practice_reset()
		arena._load_map(id)
		me.pos = at
		me.last_pos = at
		me.hp = me.max_hp
		me.root_t = 0.0
		me.web_guard = 0.0
		me.wrap_t = 0.0
		me.stun_t = 0.0
		me.move = Vector2.ZERO
	var ids: Array = ["wheel", "funnel", "gossamer", "larder", "loom", "weaver"]
	var spawned := true
	for id in ids:
		var m = Maps.make(id)
		spawned = spawned and m.on_floor(m.spawns[0]) and m.on_floor(m.spawns[1]) and m.theme == "silk"
	report.call("six silk maps, spawns on the floor", spawned and Maps.THEME_ORDER.has("silk"))
	fresh.call("larder", Vector2(440, 0))
	me.move = Vector2.RIGHT
	await _wait(0.4)
	report.call("the wall catches whoever walks into it (root %.2f, guard %.2f)" % [me.root_t, me.web_guard], me.web_guard > 0.0 and arena.map.on_floor(me.pos))
	me.move = Vector2.ZERO
	await _wait(0.6)
	report.call("a moment of being free of it after (root %.2f, guard %.2f)" % [me.root_t, me.web_guard], me.root_t <= 0.0 and me.web_guard > 0.0)
	fresh.call("wheel", Vector2(190, 0))
	await _wait(0.15)
	report.call("a web on the ground sticks too", me.root_t > 0.0)
	fresh.call("larder", Vector2(430, 0))
	arena.shots.clear()
	me.facing = Vector2.RIGHT
	me.cds[Data.PRIMARY] = 0.0
	arena._cast(me, Data.PRIMARY, Vector2(100, 0))
	await _wait(1.2)
	var past := false
	for p in arena.shots:
		past = past or not arena.map.on_floor(p.pos)
	report.call("shots stop at the wall", not past and arena.shots.is_empty())
	# The weaver
	fresh.call("weaver", Vector2(-250, 0))
	var weaver: Dictionary = {}
	for f in arena.map.features:
		if f.t == "weaver":
			weaver = f
	await _wait(0.2)
	report.call("the weaver walks outside the wall", not weaver.is_empty() and not arena.map.on_floor(weaver.p))
	me.pos = Vector2(-120, -100)
	var wrapped := false
	var waited := 0.0
	while waited < 6.0 and not wrapped:
		await _wait(0.1)
		waited += 0.1
		wrapped = me.wrap_t > 0.0
		if not wrapped and me.web_guard <= 0.0 and me.root_t <= 0.0:
			me.pos = Vector2(-120, -100)  # keep touching the web
	report.call("touching a web gets you spat on (after %.1f s)" % waited, wrapped and me.stun_t > 0.0)
	arena.hit(me, 1.0, Vector2.ZERO, null)
	report.call("a blow breaks the web", me.wrap_t <= 0.0 and me.stun_t <= 0.0)
	# Caught, and staying put
	fresh.call("weaver", Vector2(-250, 0))
	for f in arena.map.features:
		if f.t == "weaver":
			weaver = f
	await _wait(0.1)
	Silk.web_up(arena, weaver, me)
	var took := false
	for i in 30:
		await _wait(0.1)
		for l in weaver.landed:
			took = took or l.took
	report.call("someone who stays where they were is grabbed", took)
	# Caught, then walking away in time
	fresh.call("weaver", Vector2(-250, 0))
	for f in arena.map.features:
		if f.t == "weaver":
			weaver = f
	await _wait(0.1)
	Silk.web_up(arena, weaver, me)
	await _wait(Silk.WRAP + 0.05)
	me.pos += Vector2(100, 0)
	await _wait(0.8)
	var missed := false
	for l in weaver.landed:
		missed = missed or not l.took
	report.call("someone who walks away in time is missed", missed and me.alive)
	arena.map.taken = [2, 0]
	report.call("two carried off loses the side", Silk.lost(arena.map, 0) and not Silk.lost(arena.map, 1))
	get_tree().quit()


## godot --headless --path game -- --onlinetest   a host and a friend (a second copy of the game) meet in the lobby and part.
func _online_test(as_client: bool) -> void:
	var report := func(what: String, ok: bool): print("ONLINETEST %s %s: %s" % ["friend" if as_client else "host", what, "ok" if ok else "FAIL"])
	var file := "user://online_client.txt"
	if as_client:
		online.join("127.0.0.1")
		var waited := 0.0
		while waited < 12.0 and not (online.mode == "client" and online.players.size() == 2):
			await _wait(0.1)
			waited += 0.1
		var seen: bool = online.mode == "client" and online.players.size() == 2
		var f := FileAccess.open(file, FileAccess.WRITE)
		f.store_string("%s|%s|%s" % ["yes" if seen else "no", online.roster(), str(online.settings.get("ai", -1))])
		f.close()
		await _wait(1.0)
		online.leave()
		get_tree().quit()
		return
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	report.call("opens a lobby", online.host() and online.mode == "host" and online.players.size() == 1)
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--onlinetest", "client"])
	var waited := 0.0
	while waited < 20.0 and online.players.size() < 2:
		await _wait(0.1)
		waited += 0.1
	report.call("a friend joins (%d in the lobby after %.1f s)" % [online.players.size(), waited], online.players.size() == 2 and online.name_of(online.players[1].id) == "Friend 2")
	waited = 0.0
	while waited < 10.0 and not FileAccess.file_exists(file):
		await _wait(0.1)
		waited += 0.1
	var said := ""
	if FileAccess.file_exists(file):
		said = FileAccess.get_file_as_string(file)
	report.call("the friend sees the lobby and the host's settings (%s)" % said, said == "yes|Host, Friend 2 (you)|%d" % int(Game.data.get("ai", 1)))
	waited = 0.0
	while waited < 10.0 and online.players.size() > 1:
		await _wait(0.1)
		waited += 0.1
	report.call("the lobby shrinks when the friend leaves", online.players.size() == 1)
	online.leave()
	report.call("leaving goes back to offline", online.mode == "off" and online.players.is_empty())
	get_tree().quit()


## godot --headless --path game -- --nettest   a round hosted for a friend: the friend's controls drive an ally on the host and the friend's screen follows the host.
func _net_test(as_client: bool) -> void:
	var report := func(what: String, ok: bool): print("NETTEST %s %s: %s" % ["friend" if as_client else "host", what, "ok" if ok else "FAIL"])
	var file := "user://net_client.txt"
	if as_client:
		online.join("127.0.0.1")
		var waited := 0.0
		while waited < 15.0 and not (arena != null and arena.net == "client" and arena.me.nid > 0):
			await _wait(0.1)
			waited += 0.1
		if arena == null or arena.net != "client" or arena.me.nid == 0:
			FileAccess.open(file, FileAccess.WRITE).store_string("nothing")
			get_tree().quit()
			return
		var start: Vector2 = arena.me.pos
		await _wait(2.4)   # the round opens with a moment of waiting
		if OS.get_cmdline_user_args().has("--render"):
			await _shot("net_friend")
		var key := InputEventKey.new()
		key.physical_keycode = KEY_D
		key.keycode = KEY_D
		key.pressed = true
		Input.parse_input_event(key)
		await _wait(1.6)
		key.pressed = false
		Input.parse_input_event(key)
		online.send_cast(Data.PRIMARY)
		await _wait(0.8)
		var out := FileAccess.open(file, FileAccess.WRITE)
		out.store_string(JSON.stringify({"actors": arena.actors.size(), "moved": arena.me.pos.x - start.x, "me": [arena.me.pos.x, arena.me.pos.y], "nid": arena.me.nid, "title": arena.me.title}))
		out.close()
		await _wait(1.5)
		online.leave()
		get_tree().quit()
		return
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	online.host()
	if OS.get_cmdline_user_args().has("--render"):
		OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), "--resolution", "1280x720", "--", "--nettest", "client", "--render"])
	else:
		OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--nettest", "client"])
	var waited := 0.0
	while waited < 20.0 and online.players.size() < 2:
		await _wait(0.1)
		waited += 0.1
	report.call("friend in the lobby", online.players.size() == 2)
	round_index = 0
	kits = [Data.kit("fire"), Data.kit("grass"), Data.kit("earth")]
	bases = ["fire", "grass", "earth"]
	levels = [[1, 1, 1, 1, 1, 1, 1], [1, 1, 1, 1, 1, 1, 1], [1, 1, 1, 1, 1, 1, 1]]
	pool = Data.draw_pool(rng)
	start_round()
	var ally = null
	for a in arena.actors:
		if a.control == "net":
			ally = a
	report.call("the friend's wizard is an ally of the host", ally != null and ally.net_peer == online.players[1].id)
	var from: Vector2 = ally.pos
	var casts_seen := false
	waited = 0.0
	while waited < 9.0 and not FileAccess.file_exists(file):
		await _wait(0.05)
		waited += 0.05
		casts_seen = casts_seen or ally.cds[Data.PRIMARY] > 0.0
	var said := {}
	if FileAccess.file_exists(file):
		said = JSON.parse_string(FileAccess.get_file_as_string(file))
	report.call("the friend's screen has the host's actors (%s)" % str(said), said.has("actors") and int(said.actors) >= arena.actors.size() - 3 and int(said.actors) >= 5)
	report.call("the friend's keys moved their wizard on the host (%.0f px)" % (ally.pos.x - from.x), ally.pos.x - from.x > 80.0)
	report.call("and on their own screen (%.0f px)" % float(said.get("moved", 0.0)), float(said.get("moved", 0.0)) > 80.0)
	report.call("the friend's ability press was cast", casts_seen)
	var there := Vector2(said.get("me", [0, 0])[0], said.get("me", [0, 0])[1])
	report.call("both screens agree where it is (%.0f px apart)" % there.distance_to(ally.pos), there.distance_to(ally.pos) < 90.0)
	report.call("the friend is named", String(said.get("title", "")) == "You")
	online.leave()
	await _wait(0.3)
	report.call("when the friend is gone the computer takes the wizard back", ally.control == "ai")
	get_tree().quit()


## godot --headless --path game -- --nettest draft   a friend picks their own bug and abilities in the race.
func _net_draft_test(as_client: bool) -> void:
	var report := func(what: String, ok: bool): print("NETTEST draft %s %s: %s" % ["friend" if as_client else "host", what, "ok" if ok else "FAIL"])
	var file := "user://net_draft.txt"
	if as_client:
		online.join("127.0.0.1")
		var picks: Array = []
		var waited := 0.0
		var last_slot := -99
		while waited < 40.0 and not (arena != null and arena.net == "client"):
			await _wait(0.1)
			waited += 0.1
			if screen_kind == "draft" and not net_chosen:
				var take := ""
				for id in draft_cards:
					if not net_marked.has(id) and take == "":
						take = id
				if take != "":
					picks.append(take)
					_net_grab(take)
		var out := FileAccess.open(file, FileAccess.WRITE)
		out.store_string(JSON.stringify({"picks": picks, "arena": arena != null}))
		out.close()
		await _wait(1.0)
		online.leave()
		get_tree().quit()
		return
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	online.host()
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--nettest", "draft", "client"])
	var waited := 0.0
	while waited < 20.0 and online.players.size() < 2:
		await _wait(0.1)
		waited += 0.1
	start_run()
	waited = 0.0
	while waited < 45.0 and arena == null:
		await _wait(0.1)
		waited += 0.1
		if drafting and draft_next_t < 0.0 and draft_cards.size() > 0 and not _has_pick(0):
			for id in draft_cards:
				if not draft_claims.has(id):
					_grab(id)
					break
	report.call("the race finished and the round began (%.0f s)" % waited, arena != null and arena.net == "host")
	waited = 0.0
	while waited < 10.0 and not FileAccess.file_exists(file):
		await _wait(0.1)
		waited += 0.1
	var said := {}
	if FileAccess.file_exists(file):
		said = JSON.parse_string(FileAccess.get_file_as_string(file))
	var theirs: Array = said.get("picks", [])
	report.call("the friend saw %d cards to pick from: %s" % [theirs.size(), str(theirs)], theirs.size() == 3 and said.get("arena", false))
	report.call("the friend's bug is the one they picked", theirs.size() > 0 and bases[1] == theirs[0])
	report.call("and their abilities are theirs: %s" % str(kits[1]), theirs.size() == 3 and kits[1].has(theirs[1]) and kits[1].has(theirs[2]))
	report.call("the host's and the friend's picks differ", bases[0] != bases[1] and kits[0] != kits[1])
	online.leave()
	get_tree().quit()


## What the map has near a point, as plain numbers, so a host's and a friend's can be laid side by side.
func _feat_dump(near: Vector2) -> Dictionary:
	var out := {}
	for f in arena.map.here(near):
		var at := Vector2.INF
		if f.has("p"):
			at = f.p
		elif f.has("box"):
			at = f.box.get_center()
		if at == Vector2.INF or at.distance_to(near) > 700.0:
			continue
		var vals := {}
		for k in f:
			var v = f[k]
			if v is float or v is int or v is bool or v is String:
				vals[k] = snappedf(float(v), 0.1) if v is float else v
		out["%s@%d,%d" % [f.t, roundi(at.x), roundi(at.y)]] = vals
	return out


## godot --headless --path game -- --nettest worlds   a friend joins a host's Adventure in each world: what differs between the two screens?
func _net_worlds_test(as_client: bool) -> void:
	var file := "user://net_worlds.json"
	if as_client:
		online.join("127.0.0.1")
		var waited := 0.0
		var done := "user://net_worlds_done.txt"
		var every := 0.0
		while waited < 400.0 and not FileAccess.file_exists(done):
			await _wait(0.1)
			waited += 0.1
			every -= 0.1
			if arena == null or arena.net != "client":
				continue
			if arena.net_prompt_layer != null:
				arena._net_choose(1 if arena.net_prompt_info.kind == "starter" else 0)
			elif arena.me.nid > 0 and arena.net_area != "" and every <= 0.0:
				every = 0.5
				var foes := 0
				for a in arena.actors:
					if a.alive and a.team == 1:
						foes += 1
				var out := FileAccess.open(file, FileAccess.WRITE)
				out.store_string(JSON.stringify({"area": arena.net_area, "feats": _feat_dump(arena.me.pos), "foes": foes, "mt": arena.map.time}))
				out.close()
		online.leave()
		get_tree().quit()
		return
	for f in [file, "user://net_worlds_done.txt"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	online.host()
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--nettest", "worlds", "client"])
	var waited := 0.0
	while waited < 20.0 and online.players.size() < 2:
		await _wait(0.1)
		waited += 0.1
	var keys: Array = ["bloom"] + Run.WORLDS
	var only := OS.get_cmdline_user_args()
	for key in keys:
		if only.has("only") and not only.has(key):
			continue
		if arena != null:
			arena.queue_free()
			arena = null
			await _wait(0.5)
		Game.data.adventure = Run.fresh("beetle", 7)
		if key != "bloom":
			Game.data.adventure.worlds = ["bloom", key, "ember"]
			Game.data.adventure.stage = 2
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
		start_adventure()
		waited = 0.0
		while waited < 20.0 and arena.friends.is_empty():
			await _wait(0.1)
			waited += 0.1
		await _wait(2.0)
		if not arena.friends.is_empty():
			var fp: Vector2 = arena.friends.values()[0].pos
			for f in arena.map.here(fp):
				var fid: String = arena._feat_id(f)
				if fid != "" and not f.has("zz_test"):
					f["zz_test"] = 7.0   # a change only the host made
					break
		await _wait(3.0)
		var friend = arena.friends.values()[0] if not arena.friends.is_empty() else null
		if friend == null:
			print("NETWORLD %s: the friend never joined" % key)
			continue
		var theirs := {}
		if FileAccess.file_exists(file):
			theirs = JSON.parse_string(FileAccess.get_file_as_string(file))
		if theirs.is_empty() or theirs.area != arena.area:
			print("NETWORLD %s: the friend's screen was not ready (area %s)" % [key, str(theirs.get("area", "none"))])
			continue
		var mine: Dictionary = _feat_dump(arena.friends.values()[0].pos)
		var their_feats: Dictionary = theirs.feats
		var diffs := {}
		var only_host := 0
		var only_friend := 0
		var shared := 0
		for id in mine:
			if not their_feats.has(id):
				only_host += 1
				continue
			shared += 1
			for k in mine[id]:
				var a = mine[id][k]
				var b = their_feats[id].get(k)
				var same: bool = (absf(float(a) - float(b)) < 1.0) if (a is float or a is int) and (b is float or b is int) else a == b
				if not same:
					var tag: String = "%s.%s" % [id.split("@")[0], k]
					diffs[tag] = int(diffs.get(tag, 0)) + 1
		for id in their_feats:
			if not mine.has(id):
				only_friend += 1
		var foes := 0
		for a in arena.actors:
			if a.alive and a.team == 1 and a.pos.distance_to(friend.pos) < arena.NET_VIEW.x:
				foes += 1
		print("NETWORLD %s: %d features shared, %d only on the host, %d only on the friend; foes host %d / friend %d; differing fields: %s" % [key, shared, only_host, only_friend, foes, int(theirs.foes), str(diffs)])
	FileAccess.open("user://net_worlds_done.txt", FileAccess.WRITE).store_string("done")
	await _wait(1.0)
	online.leave()
	get_tree().quit()


## godot --headless --path game -- --nettest duel   a friend takes the rival's seat in a Duel: drafts, fights, and the next round's draft follows.
func _net_duel_test(as_client: bool) -> void:
	var report := func(what: String, ok: bool): print("NETTEST duel %s %s: %s" % ["friend" if as_client else "host", what, "ok" if ok else "FAIL"])
	var file := "user://net_duel.txt"
	if as_client:
		online.join("127.0.0.1")
		var log := {"picks": [], "turns_blocked": 0, "ended": false, "next": false, "moved": 0.0, "team": -1, "trace": []}
		var key := InputEventKey.new()
		key.physical_keycode = KEY_D
		key.keycode = KEY_D
		var waited := 0.0
		var start = null
		var held := 0.0
		while waited < 45.0 and not log.next:
			await _wait(0.1)
			waited += 0.1
			if int(waited * 10) % 20 == 0:
				pass
			if arena != null and arena.net == "client":
				log["had"] = true
				if arena.me.nid > 0 and arena.intro_t <= 0.0:
					log.team = arena.me.team
					if start == null:
						start = arena.me.pos
						key.pressed = true
						Input.parse_input_event(key)
					elif held >= 0.0:
						held += 0.1
						log.moved = arena.me.pos.x - start.x
						if held > 1.5:
							held = -1.0
							key.pressed = false
							Input.parse_input_event(key)
				continue
			if log.get("had", false):
				log.ended = true
			if screen_kind == "draft":
				if net_chosen:
					if not net_draft.get("mine", true):
						log.turns_blocked += 1
					continue
				var take := ""
				for id in draft_cards:
					if not net_marked.has(id) and take == "":
						take = id
				if take != "":
					log.picks.append(take)
					_net_grab(take)
				if log.ended:
					log.next = true
		var out := FileAccess.open(file, FileAccess.WRITE)
		out.store_string(JSON.stringify(log))
		out.close()
		await _wait(0.5)
		online.leave()
		get_tree().quit()
		return
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	online.host()
	OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--nettest", "duel", "client"])
	var waited := 0.0
	while waited < 20.0 and online.players.size() < 2:
		await _wait(0.1)
		waited += 0.1
	start_duel()
	var peer: int = online.players[1].id
	report.call("the friend has the rival's seat", int(duel.pvp) == peer)
	waited = 0.0
	while waited < 60.0 and arena == null:
		await _wait(0.1)
		waited += 0.1
		if drafting and not duel.turns.is_empty() and duel.turns[0][1] == 0 and draft_cards.size() > 0:
			for id in draft_cards:
				if not draft_claims.has(id):
					_duel_grab(id)
					break
	report.call("both drafted and the round began (%.0f s)" % waited, arena != null and arena.duel and arena.net == "host")
	var rival = null
	for a in arena.actors:
		if a.team == 1 and a.kind == "wizard":
			rival = a
	report.call("the rival is the friend's, with their own kit", rival != null and rival.control == "net" and rival.net_peer == peer and duel.kits[1][0] != "" and duel.kits[0] != duel.kits[1])
	var from: float = rival.pos.x if rival != null else 0.0
	await _wait(3.0)
	report.call("their keys move the rival (%.0f px)" % (rival.pos.x - from), rival != null and rival.pos.x - from > 40.0)
	arena.me.hp = 0.0
	arena.me.alive = false
	arena._check_end(0.1)
	waited = 0.0
	while waited < 20.0 and (arena != null or duel.score[1] < 1):
		await _wait(0.1)
		waited += 0.1
	report.call("the friend's win is scored (%s)" % str(duel.score), duel.score[1] == 1 and duel.round == 1)
	waited = 0.0
	while waited < 40.0 and not FileAccess.file_exists(file):
		await _wait(0.1)
		waited += 0.1
		if drafting and not duel.is_empty() and not duel.turns.is_empty() and duel.turns[0][1] == 0 and draft_cards.size() > 0:
			for id in draft_cards:
				if not draft_claims.has(id):
					_duel_grab(id)
					break
	var said := {}
	if FileAccess.file_exists(file):
		said = JSON.parse_string(FileAccess.get_file_as_string(file))
	report.call("the friend saw their own bug on team 1 (%s) and the round end" % str(said.get("team", "?")), int(said.get("team", -1)) == 1 and said.get("ended", false))
	report.call("and the next draft (picks %s)" % str(said.get("picks", [])), said.get("next", false) and said.get("picks", []).size() >= 3)
	online.leave()
	get_tree().quit()


## godot --headless --path game -- --nettest adventure   a friend joins a host's Adventure: own bug, own XP, molt and parts.
func _net_adventure_test(as_client: bool) -> void:
	var report := func(what: String, ok: bool): print("NETTEST adventure %s %s: %s" % ["friend" if as_client else "host", what, "ok" if ok else "FAIL"])
	var file := "user://net_adv.txt"
	var done := "user://net_adv_done.txt"
	if as_client:
		online.join("127.0.0.1")
		var log := {"prompts": [], "area": "", "moved": 0.0, "actors": 0}
		var waited := 0.0
		var start = null
		var held := 0.0
		var key := InputEventKey.new()
		key.physical_keycode = KEY_D
		key.keycode = KEY_D
		var asked := 0.0
		while waited < 60.0 and not FileAccess.file_exists(done):
			await _wait(0.1)
			waited += 0.1
			asked -= 0.1
			if arena == null or arena.net != "client":
				continue
			if arena.net_prompt_layer != null:
				var k: String = arena.net_prompt_info.kind
				log.prompts.append(k)
				arena._net_choose(1 if k == "starter" else 0)
			elif arena.me.nid > 0 and arena.net_area != "":
				log.area = arena.net_area
				log["party"] = arena.party_view().map(func(m): return m.n)
				if log.has("rel") and not log.has("drift") and Time.get_ticks_msec() - int(log.rel) > 1500:
					log["drift"] = arena.me.pos.distance_to(arena.me.net_pos)
				log.actors = arena.actors.size()
				if start == null:
					start = arena.me.pos
					key.pressed = true
					Input.parse_input_event(key)
				elif held >= 0.0:
					held += 0.1
					log.moved = arena.me.pos.x - start.x
					if held > 1.5:
						held = -1.0
						log["rel"] = Time.get_ticks_msec()
						arena.toggle_pause()
						await _wait(0.3)
						log["menu"] = arena.paused and arena.pause_layer != null and arena.net_area != ""
						await _wait(0.5)
						log["live"] = arena.net_area != "" and arena.nets.size() > 0
						arena.toggle_pause()
						key.pressed = false
						Input.parse_input_event(key)
						if OS.get_cmdline_user_args().has("--render"):
							await _shot("net_adv_friend")
				if arena.net_mine.get("molt", false) and asked <= 0.0:
					asked = 1.0
					online.send_act("molt")
		var out := FileAccess.open(file, FileAccess.WRITE)
		out.store_string(JSON.stringify(log))
		out.close()
		await _wait(0.5)
		online.leave()
		get_tree().quit()
		return
	for f in [file, done]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	online.host()
	if OS.get_cmdline_user_args().has("--render"):
		OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), "--resolution", "1280x720", "--", "--nettest", "adventure", "client", "--render"])
	else:
		OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--nettest", "adventure", "client"])
	var waited := 0.0
	while waited < 20.0 and online.players.size() < 2:
		await _wait(0.1)
		waited += 0.1
	Game.data.adventure = Run.fresh("beetle", 7)
	start_adventure()
	waited = 0.0
	while waited < 20.0 and arena.friends.is_empty():
		await _wait(0.1)
		waited += 0.1
	report.call("the friend chose a bug and joined the party (%.1f s)" % waited, arena.friends.size() == 1)
	var peer: int = online.players[1].id
	var friend = arena.friends.get(peer)
	if friend == null:
		online.leave()
		get_tree().quit()
		return
	report.call("they chose the second card (%s), and the host's bug is unchanged (%s)" % [friend.base, arena.me.base], friend.base == Run.unlocked()[1] and arena.me.base == "beetle")
	report.call("their run is their own", friend.run != arena.adv and Run.owned(friend.run) == 1 and friend.control == "net")
	var previous: Dictionary = arena.adv.world
	arena._as(friend,func(): arena._award_party("Test shrine"))
	report.call("guest shrine keeps the world and awards both players",arena.adv.has("world") and is_same(arena.adv.world,previous) and friend.run.prizes.size()==1 and arena.adv.prizes.size()==1)
	friend.run.prizes.clear()
	arena.adv.prizes.clear()
	var from: float = friend.pos.x
	await _wait(2.4)
	report.call("their keys move them in the shared world (%.0f px)" % (friend.pos.x - from), friend.pos.x - from > 60.0)
	arena._add_xp(Run.need(arena.adv))
	report.call("XP goes to both players", int(arena.adv.points) == 1 and int(friend.run.points) == 1)
	waited = 0.0
	while waited < 12.0 and int(friend.run.points) > 0:
		await _wait(0.1)
		waited += 0.1
	var grown := 0
	for k in friend.run.body:
		grown += int(friend.run.body[k])
	report.call("the friend molted on their own screen's choice (%d part grown, host still has %d point)" % [grown, int(arena.adv.points)], grown == 1 and int(arena.adv.points) == 1)
	Run.drop(arena, friend.pos, "fire")
	var heaps: Array = arena.world_state().drops
	report.call("each player has a heap of their own (%d)" % heaps.size(), heaps.size() == 2 and int(heaps[0].get("who", 0)) != int(heaps[1].get("who", 0)))
	waited = 0.0
	while waited < 12.0 and Run.owned(friend.run) < 2:
		await _wait(0.1)
		waited += 0.1
	report.call("the friend took a part from theirs (%d owned), the host has %d" % [Run.owned(friend.run), Run.owned(arena.adv)], Run.owned(friend.run) == 2 and Run.owned(arena.adv) == 1)
	# The Trader Snail, the Molting Stone and the cocoon, for a friend.
	var snail := {"id": "t_snail", "kind": "snail", "at": friend.pos + Vector2(0, -1500)}
	var toll_host: int = int(arena.adv.body.toll)
	arena._as(friend, arena._remote_spot.bind(snail))
	waited = 0.0
	while waited < 8.0 and not arena.world_state().used.has("t_snail"):
		await _wait(0.1)
		waited += 0.1
	var wares := 0
	for d in arena.world_state().drops:
		if int(d.get("who", 0)) == peer:
			wares += 1
	report.call("the friend paid the snail for parts: their toll %d, the host's %d, wares %d" % [int(friend.run.body.toll), int(arena.adv.body.toll), wares],
		int(friend.run.body.toll) == 1 and int(arena.adv.body.toll) == toll_host and wares == 1)
	var stone := {"id": "t_stone", "kind": "stone", "at": friend.pos + Vector2(0, -1500)}
	var before: String = friend.run.kits[0][0]
	arena._as(friend, arena._remote_spot.bind(stone))
	waited = 0.0
	while waited < 8.0 and not arena.world_state().used.has("t_stone"):
		await _wait(0.1)
		waited += 0.1
	report.call("the Molting Stone changed their primary (%s to %s); the host's is %s" % [before, friend.run.kits[0][0], arena.adv.kits[0][0]], friend.run.kits[0][0] != before and arena.world_state().used.has("t_stone"))
	arena.load_area("den", "")
	arena.actors = arena.actors.filter(func(a): return a.team == 0)
	arena.world_state().boss = true
	friend.pos = arena.World.AREAS.den.cocoon
	waited = 0.0
	while waited < 8.0 and int(friend.run.get("emerged", -1)) != int(arena.adv.stage):
		await _wait(0.1)
		waited += 0.1
	var twisted := 0
	for tw in friend.run.twists:
		if tw != "":
			twisted += Arena.Twist.stack(tw).size()
	var host_twists := 0
	for tw in arena.adv.twists:
		if tw != "":
			host_twists += 1
	report.call("at the cocoon the friend chose two twists (%d), the world stays (stage %d, leaving %s, host twists %d)" % [twisted, int(arena.adv.stage), str(arena.leaving), host_twists], twisted == 2 and not arena.leaving and host_twists == 0)
	Game.sfx("boom", friend.pos + Vector2(300, 0))
	Game.sfx("hit", friend.pos + Vector2(5000, 0))
	var heard: Array = arena._net_pack(peer).get("snd", []).map(func(e): return e[0])
	report.call("a friend is sent sounds next to their bug, not far-off ones (%s)" % str(heard), heard.has("boom") and not heard.has("hit"))
	var saved: Dictionary = Run.saved()
	report.call("the friend's run is in the save under their own id", saved.has("friends") and online.key_of(peer) != "" and saved.friends.has(online.key_of(peer)))
	# Doors take the whole party, and only when it is together.
	var host_at: Vector2 = arena.me.pos
	friend.pos = host_at + Vector2(2500, 0)
	report.call("a door will not open for one when the party is spread out", not arena._gathered(arena.me))
	friend.pos = host_at + Vector2(200, 0)
	report.call("but does when it is together", arena._gathered(arena.me))
	arena.load_area("bloom", "", Vector2(100, 100))
	report.call("a new area brings the friend along (%.0f px from the host)" % friend.pos.distance_to(arena.me.pos), friend in arena.actors and friend.pos.distance_to(arena.me.pos) < 300.0)
	# A spare shell, then a fall; the host carries on.
	friend.run.shells = 1
	arena._die(friend)
	report.call("a spare shell saves a fallen friend and is theirs alone", friend.alive and int(friend.run.shells) == 0 and int(arena.adv.shells) == 1)
	arena._die(friend)
	arena._check_end(0.1)
	report.call("a friend with no shell left falls, and the run goes on while the host stands", not friend.alive and arena.end_t < 0.0)
	# A friend who leaves and comes back finds their bug as it was.
	var parts_before: int = Run.owned(friend.run)
	arena.actors.erase(friend)
	arena.friends.erase(peer)
	online.players[1].name = "Friend 3"
	await _wait(0.3)
	var back = arena.friends.get(peer)
	report.call("a returning friend gets their own run back (%d parts, was %d)" % [Run.owned(back.run) if back != null else -1, parts_before], back != null and Run.owned(back.run) == parts_before and back != friend)
	# A save from before ids filed the run under the seat.
	arena.adv.friends = {"Friend 3": back.run}
	arena.actors.erase(back)
	arena.friends.erase(peer)
	await _wait(0.3)
	back = arena.friends.get(peer)
	report.call("an older save's run moves to the friend's id", back != null and arena.adv.friends.keys() == [online.key_of(peer)] and Run.owned(back.run) == parts_before)
	arena.me.alive = false
	back.alive = false
	arena._check_end(0.1)
	report.call("when everyone has fallen the run is lost", arena.end_t >= 0.0 and arena.result == "lost")
	FileAccess.open(done, FileAccess.WRITE).store_string("done")
	waited = 0.0
	while waited < 10.0 and not FileAccess.file_exists(file):
		await _wait(0.1)
		waited += 0.1
	var said := {}
	if FileAccess.file_exists(file):
		said = JSON.parse_string(FileAccess.get_file_as_string(file))
	report.call("the friend's screen showed the same area (%s) with the host's actors (%s)" % [str(said.get("area", "")), str(said.get("actors", 0))], String(said.get("area", "")) == arena.area and int(said.get("actors", 0)) >= 2)
	report.call("the friend's HUD lists the whole party: %s" % str(said.get("party", [])), said.get("party", []).has("Host") and said.get("party", []).has("You"))
	report.call("the friend's predicted bug settles on the host's position when it stops (%.1f px apart)" % float(said.get("drift", 99.0)), float(said.get("drift", 99.0)) < 6.0)
	report.call("the friend's menu opened with the game going on", bool(said.get("menu", false)) and bool(said.get("live", false)))
	report.call("they were asked starter, molt, parts, snail, stone, cocoon: %s" % str(said.get("prompts", [])), said.get("prompts", []) == ["starter", "molt", "parts", "snail", "stone", "stone2", "cocoon", "cocoon"])
	online.leave()
	get_tree().quit()
