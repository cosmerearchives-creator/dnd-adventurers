extends Node2D
## One round: the platform, the lava, every ability, and this device's controls.
## The arena is centred on (0, 0).

signal finished(result: String)  # "won", "lost" or "quit"

const Ground = preload("res://ground.gd")
const View3D = preload("res://view3d.gd")
const Settings = preload("res://settings.gd")
const Loading = preload("res://loading.gd")
var loading := false  # behind the loading screen: the world waits
const Wildlife = preload("res://wildlife.gd")
const Data = preload("res://data.gd")
const Actor = preload("res://actor.gd")
const Ecology = preload("res://ecology.gd")
const Discovery = preload("res://discovery.gd")
const WorldMap = preload("res://worldmap.gd")
const Town = preload("res://town.gd")
const Talk = preload("res://talk.gd")
const Quests = preload("res://quests.gd")
const Regions = preload("res://regions.gd")
const Wood = preload("res://woodland.gd")
const Marsh = preload("res://fenland.gd")
const Journal = preload("res://journal.gd")
const Under = preload("res://underground.gd")
const Legacy = preload("res://legacy.gd")
const Brain = preload("res://brain.gd")
const Art = preload("res://art.gd")
const Bugs = preload("res://bugs.gd")
const World = preload("res://world.gd")
const Hud = preload("res://hud.gd")
const UI = preload("res://ui.gd")
const Layer = preload("res://layer.gd")
const Practice = preload("res://practice.gd")
const Terrain = preload("res://terrain.gd")
const Maps = preload("res://maps.gd")
const Run = preload("res://run.gd")
const Twist = preload("res://twist.gd")
const Cocoon = preload("res://cocoon.gd")
const Molt = preload("res://molt.gd")
const PartPicker = preload("res://partpicker.gd")
const Visit = preload("res://visit.gd")

const START_RADIUS := 345.0
const MIN_RADIUS := 140.0
const RING_SPIN := 2.2  # how fast the ants of an ant ring circle
const SHRINK_AFTER := 35.0
const SHRINK_SPEED := 4.0
const LAVA_DPS := 24.0
const SUDDEN_DEATH := 120.0
const INTRO := 1.8
const DASH_SPEED := 760.0
const MELEE_HALF := 0.95     # half the swing arc, in radians
const STICK_DEAD := 0.25
const STRAIGHT := 0.14    # radians: a stick this near up, down or across counts as exactly that
const STEER_DEAD := 0.22  # third and first person: sideways lean ignored, so that forward stays forward
const TURN_RATE := 5.0  # radians a second: about two thirds of a second to turn right round
const FINE_TURN := 0.45  # fine aim turns at this fraction of that
const LOOK_RATE := 14.0

var round_index := 0
var duel := false  # one against one: no allies, no monsters
var diff: Dictionary = Data.DIFFICULTY[1]
var duel_round := 0
var duel_score: Array = [0, 0]
var map_id := ""  # "" is the plain platform
var map = null
var cover_layer: Node2D
var bases: Array = []  # the bug each team member started as
var pool: Array = Data.ELEMENT_ORDER  # the elements in this game: rivals use only these
var kits: Array = []  # the seven ability ids of each team member, you first
var levels: Array = []  # ability levels per team member (optional)
var adventure := false
const PIT_SHOVE := 90.0  # moving this fast from a blow, you cannot stop at the edge
const PIT_HURT := 0.3    # share of full health lost down a pit
# The Dragonfly's footing, in full for a bug that is all Dragonfly and by the share of its parts otherwise.
const AIR_GROUND_GUARD := 0.5  # this much less harm from the ground: lava, pits, walls and map hazards
const AIR_OUT_SPEED := 0.5     # this much faster while over the edge or in lava
const AIR_OUT_TURN := 0.75     # and turns this much faster there
const GALE_BOOST := 1.2       # damage and shove of a shot the wind has taken
const GALE_BOOST_SPEED := 1.25
var area := ""          # which part of the adventure's world you are in
var travel_to := ""     # the edge you have just walked out of
var link_to := {}       # the stairs or hole you have just stepped on
var fade := 0.0
var banner := ""
var banner_t := 0.0
var adv: Dictionary = {}  # the saved Adventure run (see run.gd)
var leaving := false       # a twist has been chosen: the next world is about to load
var overlay := ""         # "molt" or "parts" while one of those fills the screen instead of the pause menu
var drop_ref = null       # the parts being looked at
var spot_ref: Dictionary = {}  # the site being visited
var spot_left := false    # the same for a site
var drop_left := false    # you turned them down: step away before they are offered again
var full_radius := START_RADIUS
var boss_ref = null
var gust := Vector2.ZERO  # the Emperor Dragonfly's wind over its whole eyrie
const Bosses = preload("res://bosses.gd")
const Growth = preload("res://growth.gd")
const Silk = preload("res://silk.gd")
var level_pending := false
var cast_id := ""
var cast_pow := 1.0   # damage multiplier of the ability being cast
var cast_heal := 1.0  # healing multiplier of the ability being cast
var autoplay := false
var practice := false
var no_cooldowns := false
var practice_focus := ""
var practice_level := 1

var actors: Array = []
var shots: Array = []
var zones: Array = []
var fx: Array = []
var nums: Array = []
var radius := START_RADIUS
var time := 0.0
var intro_t := INTRO
var end_t := -1.0
var result := ""
var paused := false
var shake := 0.0

var cam: Camera2D
var lava_layer: Node2D
var platform_layer: Node2D
var lava_age := 1.0
var platform_age := 1.0
var drawn_radius := 0.0
var hud: Control
var pause_layer: CanvasLayer
var me = null  # the actor this device controls
var host_me = null      # Adventure: the host's own wizard (`me` is swapped while one friend's turn is worked out)
var host_adv: Dictionary = {}  # and the shared run
var friends := {}       # Adventure online: peer id -> that friend's wizard
var prompts := {}       # Adventure online: peer id -> what is on their screen, waiting for an answer
var net_seen := {}      # Adventure online: peer id -> the actors that friend's screen already knows
var net_prompt_info := {}
var net_prompt_layer: CanvasLayer = null   # a friend's screen: the choice the host has put to them
var net_sent_world := {}   # Adventure online: peer id -> the area whose world state they were last sent
var net_mine := {}      # a friend's screen: their own run, as the host sends it
var net_world := {}     # a friend's screen: the shared world's state
var net_area := ""
var net := ""          # online: "host" (runs the round for friends), "client" (shows the host's round) or ""
var online = null      # the lobby (online.gd), when net is set
var net_t := 0.0
var net_tick := 0
var net_next := 1
var net_known := {}    # host: which actors have had their fixed details sent
var nets := {}         # client: the actors it has been told about, by nid
var net_send_t := 0.0
# A friend's own bug is moved at once by their keys, then eased towards where the host says it is:
# the host's position is old by the round trip, so the walking done since then is added to it.
var net_ft := {}              # host: for each friend, what each nearby map feature looked like when last sent
var net_party: Array = []     # a friend's screen: everyone in the party, as the host lists them (see party_view)
var pred_hist: Array = []     # [time, displacement] for each recent frame
var pred_gain := 1.0          # how much of the intended walking the host really lets happen (walls, roots)
var pred_intent := 0.0        # intended walking since the last snapshot
var pred_last := Vector2.INF  # the host's position at the last snapshot
var pred_speed := 0.0
var pred_key := ""

# Touch controls: left stick walks, the big button attacks (tap = primary,
# hold and swipe = the others), and two small buttons for movement and shield.
var touch_mode := false
var tiers: Array = []     # tests only: a difficulty tier for each team, instead of the setting
var test_skill := -1.0    # tests only: every wizard's base skill
var touch_bend := 0       # the phone's bend buttons: -1 left, 1 right, 0 straight
var pad_mode := false  # a controller was the last thing used
var stick_id := -1
var stick_origin := Vector2.ZERO
var stick_vec := Vector2.ZERO
var radial_id := -1
var radial_origin := Vector2.ZERO
var radial_vec := Vector2.ZERO
var radial_t := 0.0
var radial_sel := -1  # slot chosen by the swipe, or -1
var prev_held := [false, false, false, false, false, false, false]
var swallow := true  # buttons still held from a menu do nothing until let go

var town_left := false    # walked away from whoever you last spoke to
var talk_ref := {}        # who you are speaking to
var burrow_used := false  # in a burrow mouth already: step out before it takes you again
var burst := {}  # the woodland's hazards that have gone off (woodland.gd)
var puzzle_done := {}     # puzzle id -> stones touched in order
var puzzle_last := ""     # the stone being stood on
var life: RefCounted = null  # the First Meadow's harmless wildlife (ecology.gd)
var view3d: Node3D = null  # draws the game in 3D, unless the player chose flat graphics
var floor_layer: Node2D

func _ready() -> void:
	diff = Data.DIFFICULTY[clampi(int(Game.data.get("ai", 1)), 0, 2)]
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	touch_mode = DisplayServer.is_touchscreen_available()
	if adventure:
		intro_t = 0.0
	if net == "client":
		me = Actor.new()   # until the host says which wizard is yours
	else:
		_spawn_team()
		if practice:
			intro_t = 0.0
			_spawn_dummies()
		elif not adventure:
			_spawn_enemies()
	_load_map(map_id)
	if net == "host":
		_net_claim()
	# Slow-changing scenery sits behind the actors and is only repainted now and then.
	lava_layer = Layer.new()
	lava_layer.show_behind_parent = true
	lava_layer.painter = func(c):
		Bugs.fresh(c)
		if adventure:
			if area != "" and World.large(area):
				World.draw_land(c, area)
			elif area != "":
				World.draw_ground(c, area)
		else:
			var age: float = time + INTRO - maxf(0.0, intro_t)
			var half: Vector2 = get_viewport_rect().size / 2.0 + Vector2(220, 220)
			var middle: Vector2 = cam.position
			if view3d and view3d.behind_rect.has_area():
				half = view3d.behind_rect.size / 2.0 + Vector2(60, 60)
				middle = view3d.behind_rect.get_center()
			if map.backdrop == "lava":
				Ground.around(c, "lava", middle, half, Vector2(age * 7.0, age * 3.0))
			elif map.theme == "grove" and not (map.nest or map.shore or map.colony or map.glow or map.webbed() or map.deadly()):
				Ground.around(c, "grove", middle, half)
			elif map.nest:
				map.nest.forest(c, middle, half)
			elif map.shore:
				map.shore.ocean(c, age, middle, half)
			elif map.colony:
				map.colony.soil(c, middle, half)
			elif map.glow:
				map.glow.pond(c, age, middle, half)
			elif map.webbed():
				Silk.backdrop(c, age, middle, half)
			elif map.deadly():
				Art.sky(c, age, 1.0, middle, half)
			else:
				Art.surroundings(c, map.theme, age, middle, half)
	lava_layer.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(lava_layer)
	platform_layer = Layer.new()
	platform_layer.show_behind_parent = true
	platform_layer.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	platform_layer.painter = func(c):
		Bugs.fresh(c)
		var t: float = time + INTRO - maxf(0.0, intro_t)
		if adventure:
			return
		if map.shapes.is_empty():
			Art.platform(c, radius, full_radius, t, Color(0.31, 0.29, 0.33), Color(0.24, 0.22, 0.27))
		else:
			map.draw_platform(c, t)
	add_child(platform_layer)
	# Leaves hang over everything else.
	cover_layer = Layer.new()
	cover_layer.painter = func(c):
		Bugs.fresh(c)
		var half: Vector2 = get_viewport_rect().size / 2.0 + Vector2(90, 90)
		map.draw_cover(c, actors.filter(func(a): return a.team == 0), Rect2(cam.position - half, half * 2.0) if adventure else Rect2())
	add_child(cover_layer)
	Maps.solid3d = bool(Game.data.get("three", true))
	Art.modelled = Maps.solid3d
	if Maps.solid3d:
		# The ground is painted into the 3D view's own pictures instead of straight onto the screen.
		view3d = View3D.new()
		add_child(view3d)
		view3d.setup(self)
		floor_layer = Layer.new()
		floor_layer.painter = func(c):
			Bugs.fresh(c)
			if not (net == "client" and adventure and net_area == "") and view3d.paint_rect.has_area():
				_draw_ground(c, view3d.paint_rect)
		for layer_in in [lava_layer, platform_layer, floor_layer]:
			if layer_in.get_parent() != null:
				remove_child(layer_in)
			layer_in.show_behind_parent = false
			layer_in.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			layer_in.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		(view3d.paint if adventure else view3d.behind).add_child(lava_layer)
		view3d.paint.add_child(platform_layer)
		view3d.paint.add_child(floor_layer)
		for canvas in [self, lava_layer, platform_layer, floor_layer, cover_layer]:
			Bugs.world3d[canvas] = []
	bloom_camera = clampi(int(Game.data.get("camera", 0)), 0, 2)
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	hud_layer = layer
	if adventure and Legacy.wilds(adv):
		_make_sky()
	hud = Hud.new()
	hud.arena = self
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if adventure and net == "client":
		adv = Run.fresh("beetle", 0)   # until the host says what the run is
		adv.world = {}
		cam.zoom = Vector2.ONE
	elif adventure:
		Run.apply(self)
		host_me = me
		host_adv = adv
		me.run = adv
		me.hp = me.max_hp * clampf(float(adv.hp), 0.05, 1.0)
		World.prepare(int(adv.seed), Run.world_key(adv) == "first_meadow")
		var w := world_state()
		if World.large(w.at) and w.has("heading"):
			me.facing = Vector2.from_angle(float(w.heading))
			me.look = me.facing
		load_area(w.at, "", Vector2(w.spot[0], w.spot[1]) if World.large(w.at) and not w.spot.is_empty() else Vector2.INF)


## The Great Wilds' sky and factions: on the host they run, on a friend's screen they only show.
func _make_sky() -> void:
	sky = Weather.new()
	factions = Factions.new()
	var fx_sky := SkyFx.new()
	fx_sky.arena = self
	hud_layer.add_child(fx_sky)
	hud_layer.move_child(fx_sky, 0)  # under the HUD, so it stays readable
	fx_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _spawn_team() -> void:
	for i in (1 if practice or duel or adventure else 3):
		var a := Actor.new()
		a.team = 0
		a.title = Data.TEAM_NAMES[i]
		a.color = Data.TEAM_COLORS[i]
		set_kit(a, kits[i])
		a.power = Data.power_for_round(round_index)
		a.hp = Data.WIZARD_HP
		a.max_hp = Data.WIZARD_HP
		if i < levels.size():
			a.levels = levels[i].duplicate()
		if i < bases.size():
			a.base = bases[i]
		if adventure:
			a.pos = Vector2.ZERO
		else:
			a.pos = Vector2(-150, 0) if practice else Vector2(-210, (i - 1) * 110)
		a.skill = 0.55
		a.control = "local" if i == 0 and not autoplay else "ai"
		if i == 0:
			me = a
		apply_stats(a)
		actors.append(a)


## Sets HP, speed and damage from the bug's parts. Call after its abilities or base change.
func apply_stats(a, base_hp: float = Data.WIZARD_HP) -> void:
	var s: Dictionary = Bugs.stats(a.spells, a.base)
	a.speed = s.speed * Data.PACE_SPEED
	a.might = s.damage
	a.max_hp = base_hp * s.hp / 100.0
	a.hp = a.max_hp


## How much of a bug is Dragonfly, 0 to 1.
func footing(a) -> float:
	if a.kind != "wizard":
		return 0.0
	var parts: Dictionary = Bugs.build(a.spells, a.base)
	return float(parts.values().count("air")) / parts.size()


## What is left of harm from the ground itself.
func ground(a) -> float:
	return 1.0 - AIR_GROUND_GUARD * footing(a)


## Harm from a map's own hazard (not from anyone's attack). A fall that kills still kills.
func terrain(a, amount: float, color: Color) -> void:
	dot(a, amount * ground(a), color)


## The footing that helps a bug get back: only while it is in lava or past the edge.
func scramble(a) -> float:
	if map.burning(a.pos) or (not adventure and not map.deadly() and not map.on_floor(a.pos)):
		return footing(a)
	return 0.0


## Gives a wizard an element's whole kit.
func set_element(a, element: String) -> void:
	set_kit(a, Data.kit(element))


## Gives a wizard any set of seven abilities.
func set_kit(a, kit: Array) -> void:
	a.spells = kit.duplicate()
	a.radius = Data.BUG_RADIUS
	# The element of their primary attack.
	a.element = Data.ABILITIES[kit[Data.PRIMARY]].el if kit[Data.PRIMARY] != "" else ""
	for i in Data.SLOTS:
		a.cds[i] = 0.0
	a.cds[Data.ULTIMATE] = Data.ULTIMATE_START


## The duel's one opponent, with the abilities it drafted and no handicap either way.
func _spawn_rival() -> void:
	var a := Actor.new()
	a.team = 1
	a.title = "Rival"
	a.color = Color(0.85, 0.25, 0.3)
	set_kit(a, kits[1])
	a.base = bases[1]
	a.hp = Data.WIZARD_HP
	a.max_hp = Data.WIZARD_HP
	apply_stats(a)
	a.skill = diff.aim
	a.pos = Vector2(210, 0)
	a.facing = Vector2.LEFT
	a.look = Vector2.LEFT
	actors.append(a)


func _spawn_enemies() -> void:
	if duel:
		_spawn_rival()
		return
	var def: Dictionary = Data.ROUNDS[round_index]
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var list: Array = []
	for i in int(def.get("rivals", 0)):
		var a := Actor.new()
		a.title = "Rival"
		a.color = [Color(0.85, 0.25, 0.3), Color(0.75, 0.3, 0.75), Color(0.9, 0.45, 0.2)][i % 3]
		set_element(a, pool[rng.randi() % pool.size()])
		# Rivals never have an ultimate, and the first ones carry only the basics.
		a.spells[Data.ULTIMATE] = ""
		# Early rivals carry only a few abilities.
		if round_index < 6:
			a.spells[Data.UTILITY] = ""
			a.spells[Data.SHIELD] = ""
		if round_index < 3:
			a.spells[Data.MELEE] = ""
			a.spells[Data.MOVEMENT] = ""
		a.power = 1.0 + 0.3 * (int(def.level) - 1) + 0.04 * round_index
		a.base = a.element
		apply_stats(a, 70.0 + 7.0 * round_index)
		a.skill = def.skill * diff.arena_aim
		list.append(a)
	if def.get("archmage", false):
		var boss := Actor.new()
		boss.title = "Ember Queen"
		boss.color = Color(0.45, 0.4, 0.5)
		set_element(boss, "fire")
		boss.power = 1.2
		boss.hp = 340.0
		boss.radius = 27.0
		boss.resist = 0.55
		boss.skill = 0.85
		list.push_front(boss)
	var foes: Dictionary = def.get("foes", {})
	for kind in foes:
		for i in int(foes[kind]):
			var f: Dictionary = Data.FOES[kind]
			var a := Actor.new()
			a.kind = kind
			a.title = f.name
			a.hp = f.hp
			a.speed = f.speed
			a.radius = f.r
			a.resist = f.resist
			a.attack_t = 1.0 + rng.randf() * 1.5
			list.append(a)
	for i in list.size():
		var a = list[i]
		a.team = 1
		a.max_hp = a.hp
		var column: int = int(i / 6.0)
		var in_column := mini(6, list.size() - column * 6)
		a.pos = Vector2(230 - column * 85, (i % 6 - (in_column - 1) * 0.5) * 78)
		a.facing = Vector2.LEFT
		a.strafe = 1.0 if i % 2 == 0 else -1.0
		actors.append(a)


## Lays out a map and moves anyone who would start on a hazard.
func _load_map(id: String) -> void:
	map_id = id
	map = Maps.make(id)
	map.radius = radius
	var mine := 1 if duel else 0  # a lone fighter stands on the middle of the spawn point
	var theirs := 0
	var count := actors.filter(func(a): return a.team == 1).size()
	for a in actors:
		a.hidden = false
		if adventure:
			continue
		if a.kind == "dummy":
			a.pos = map.safe_spot(a.home)
			continue
		if not map.spawns.is_empty() and not practice:
			if a.team == 0:
				a.pos = map.spawns[0] + Vector2(0, (mine - 1) * 90)
				mine += 1
			else:
				var column: int = int(theirs / 6.0)
				var in_column := mini(6, count - column * 6)
				a.pos = map.spawns[1] + Vector2(-column * 80, (theirs % 6 - (in_column - 1) * 0.5) * 70)
				theirs += 1
		a.pos = map.safe_spot(a.pos)
		a.last_pos = a.pos
		a.placed = false
	if platform_layer != null:
		platform_layer.queue_redraw()
		lava_layer.queue_redraw()
		cover_layer.queue_redraw()


## A word that floats up from a bug.
func say(pos: Vector2, text: String, color: Color) -> void:
	nums.append({"pos": pos + Vector2(0, -44), "text": text, "t": 0.9, "color": color})


func boss_actor():
	for a in actors:
		if a.alive and ((duel and a.team != me.team and a.kind == "wizard") or a.boss() or a.title == "Ember Queen"):
			return a
	return null


# ---------------------------------------------------------------- simulation

## Does `job`, which takes you to area `to`, behind the loading screen. Online and computer play go straight
## there: a host that stopped would stop its friends.
func travel(to: String, job: Callable) -> void:
	if net != "" or autoplay or not Loading.wanted():
		job.call()
		return
	loading = true
	Loading.cover(get_tree(), World.AREAS[to].name, func():
		loading = false
		job.call(), me.spells, adv.bases[0])


## The air of the place you are in: wind by day, crickets by night, rain, or water dripping underground.
func _sounds_of_place() -> void:
	if not adventure or area == "" or me == null:
		return
	if sky != null and sky.surface:
		var now: float = sky.clock(self)
		var dark: float = sky.darkness(now)
		var rain: float = sky.of("rain")
		Game.ambience({"wind": 0.5 - 0.2 * dark, "cricket": dark * (1.0 - rain), "rain": rain})
	elif area in ["underroot", "under", "warren", "cellar", "rotheart", "hollows"]:
		Game.ambience({"drip": 1.0, "wind": 0.15})
	else:
		Game.ambience({"wind": 0.6})


## Runs once per drawn frame, so motion stays smooth on 90 and 120 Hz screens.
## A fixed 60 Hz step would show the same picture on some frames and jump on others.
func _process(delta: float) -> void:
	if loading:
		return
	delta = minf(delta, 1.0 / 30.0)  # a long hitch must not teleport anyone
	if me != null:
		Game.ear = me.pos
	_turn_looks(delta)
	_sounds_of_place()
	lava_age += delta
	platform_age += delta
	if lava_age > 0.12 and not adventure:
		lava_age = 0.0
		lava_layer.queue_redraw()
	# The island never shrinks, so its picture only needs repainting once.
	if map.id == "titan" or (platform_age > 0.12 and not adventure) or absf(radius - drawn_radius) > 0.6:
		platform_age = 0.0
		drawn_radius = radius
		platform_layer.queue_redraw()
	if life != null and (not paused or _live_pause() or net == "client") and not (net == "client" and net_area == ""):
		life.step(self, delta)
	if net == "client":
		_client_step(delta)
		return
	if net == "host":
		net_t -= delta
		if net_t <= 0.0:
			net_t = NET_STEP
			net_tick += 1
			Game.tapping = true
			if adventure:
				for i in range(1, online.players.size()):
					online.send_snapshot_to(online.players[i].id, _net_pack(online.players[i].id))
			else:
				online.send_snapshot(_net_pack())
			Game.tap.clear()
	if paused and not _live_pause():
		return
	if radial_id >= 0:
		radial_t += delta
	if intro_t > 0.0:
		intro_t -= delta
		queue_redraw()
		return
	if leaving:
		_next_world()
		return
	time += delta
	if sky != null and end_t < 0.0:
		sky.step(self, delta)
		factions.step(self, delta)
	if actors.any(func(e): return e.kind == "errand" and not e.alive):
		actors = actors.filter(func(e): return e.kind != "errand" or e.alive)
	if time > SHRINK_AFTER and end_t < 0.0 and not practice and not adventure:
		# A fight that still will not end loses the whole floor.
		var least: float = maxf(MIN_RADIUS, map.min_radius) if time < SUDDEN_DEATH else 50.0
		radius = maxf(least, radius - SHRINK_SPEED * delta)
	if me.control == "local":
		if paused:
			me.move = Vector2.ZERO   # in a menu while the game goes on for friends
			me.turn_only = Vector2.ZERO
			me.casts.clear()
		else:
			_read_local()
		_turn(me, delta)
	for a in actors:
		if a.alive:
			if a.control == "net":
				_net_drive(a, delta)
			if a.control == "ai":
				a.move = Vector2.ZERO
				if a.stun_t <= 0.0:
					Brain.think(a, self, delta)
					if a.awake and not a.flies():
						a.move = map.steer(a, a.move, _goal_of(a))
				if a.kind == "wizard" or a.kind == "errand":
					_turn(a, delta)
			_update_actor(a, delta)
	_separate()
	if adventure:
		fade = maxf(0.0, fade - delta * 2.8)
		banner_t = maxf(0.0, banner_t - delta)
		if travel_to != "":
			var dest: Array = World.AREAS[area].out
			if dest[0] == "bloom" and Run.world_key(adv) == "first_meadow":
				for site in World.AREAS.first_meadow.sites:
					if site.get("to","") == area:
						dest = ["first_meadow", site.at + Vector2(0, 190)]
						break
			travel(dest[0], load_area.bind(dest[0], "", dest[1]))
			if loading:
				return
		elif not link_to.is_empty():
			var link: Dictionary = link_to
			link_to = {}
			travel(link.to, func():
				load_area(link.to, "", link.at, link.get("hurt", 0.0))
				banner = link.get("msg", banner)
				banner_t = 3.0)
			if loading:
				return
		if net == "host":
			_net_adv(delta)
		_open_chest()
		_look_at_parts()
		_stir(delta)
		_visit()
		Discovery.step(self)
		Town.step(self, delta)
		Quests.step(self, delta)
		if factions != null and not friends.is_empty():
			Coop.friends_talk(self)
			Coop.revive(self, delta)
		Wood.step(self)
		Marsh.step(self)
		Endgame.step(self)
		if area == Under.KEY:
			Under.step(self)
		elif land_finds():
			Under.look(self)
		for p in _party():
			_as(p, func():
				Legacy.step(self)
				if me.alive and me.relics.has("moss") and Run.calm(self):
					me.hp = minf(me.max_hp, me.hp + me.max_hp * 0.02 * delta))
		_guard_egg(delta)
		_scent(delta)
	_update_shots(delta)
	_update_zones(delta)
	map.radius = radius
	map.update(delta, self)
	for a in actors:
		if a.alive:
			_settle(a)
	if map.has_cover():
		cover_layer.queue_redraw()
	for f in fx:
		f.t -= delta
	fx = fx.filter(func(f): return f.t > 0.0)
	for n in nums:
		n.t -= delta
		n.pos.y -= 40.0 * delta
	nums = nums.filter(func(n): return n.t > 0.0)
	shake = maxf(0.0, shake - delta * 30.0)
	# Narrow windows pull the camera back so a wide map still fits.
	if not adventure:
		var view := get_viewport_rect().size
		cam.zoom = Vector2.ONE * (1.0 if map.shapes.is_empty() else minf(1.0, minf(view.x / 1180.0, view.y / 700.0)))
	cam.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake)) * (1.0 if Game.choice("shake") == 0 else 0.0)
	if practice:
		_practice_upkeep(delta)
	else:
		_check_end(delta)
	if practice and map.hills and me.alive:
		cam.position = cam.position.lerp(me.pos, 1.0 - exp(-9.0 * delta))
	if adventure:
		if me.alive:
			cam.position = cam.position.lerp(_camera_spot(), 1.0 - exp(-9.0 * delta))
		if level_pending:
			level_pending = false
			banner = "Your shell is cracking!" if _cocoon_at() == Vector2.INF else "Your shell is cracking, and a cocoon is left behind."
			banner_t = 2.2 if _cocoon_at() == Vector2.INF else 4.0
		if autoplay and Run.can_molt(adv) and Run.calm(self):
			Run.grow(self, Run.molt_parts(adv).pick_random())
	queue_redraw()


func _check_end(delta: float) -> void:
	if end_t >= 0.0:
		end_t -= delta
		if end_t < 0.0:
			set_process(false)
			finished.emit(result)
		return
	var mine := false
	var theirs := false
	for a in actors:
		if a.alive and a.kind != "errand":
			if a.team == 0:
				mine = true
			else:
				theirs = true
	if adventure:
		# The adventure is won when the boss falls.
		# The Great Wilds is never won: its bosses open more of it (the owner's decision).
		theirs = Legacy.wilds(adv) or not (world_state().boss and Run.last_world(adv))
		mine = _party().any(func(p): return p.alive)  # an egg left standing does not keep the run going
	if map.webbed():
		if Silk.lost(map, 0):
			mine = false
		if Silk.lost(map, 1):
			theirs = false
	if not theirs or not mine:
		result = "won" if mine else "lost"
		end_t = 1.6
		Game.sfx("win" if mine else "lose")


func _update_actor(a, delta: float) -> void:
	a.anim += delta
	a.hurt_t = maxf(0.0, a.hurt_t - delta)
	if a.burrow_t > 0.0:
		a.burrow_t -= delta
		a.move = Vector2.ZERO
		a.casts.clear()
		if a.burrow_t <= 0.0:
			a.alive = false
			for i in 6:
				fx.append({"kind": "spark", "pos": a.pos + Vector2.from_angle(TAU * i / 6.0) * 8.0, "t": 0.4, "max": 0.4, "color": Color(0.55, 0.4, 0.28), "r": 5.0})
			return
	a.slow_t = maxf(0.0, a.slow_t - delta)
	a.marked_t = maxf(0.0, a.marked_t - delta)
	a.root_t = maxf(0.0, a.root_t - delta)
	if not a.grown.is_empty():
		a.force_t = maxf(0.0, a.force_t - delta)
		a.force_open = maxf(0.0, a.force_open - delta)
		Growth.charge(self, a, delta)
		if Growth.has_trait(a, "leg"):
			a.slow_t = maxf(0.0, a.slow_t - delta)
			a.root_t = maxf(0.0, a.root_t - delta)
			a.stun_t = maxf(0.0, a.stun_t - delta)
	if a.crippled and a.slow_t <= 0.0 and a.root_t <= 0.0 and a.stun_t <= 0.0:
		a.crippled = false
	if a.counter_wind > 0.0:
		a.counter_wind -= delta
		if a.counter_wind <= 0.0:
			a.counter_window = a.counter_ab.window
			a.counter_hold = a.counter_ab.window + a.counter_ab.hold
	elif a.counter_hold > 0.0:
		a.counter_hold -= delta
		a.counter_window = maxf(0.0, a.counter_window - delta)
		if a.counter_hold <= 0.0:
			a.counter_used = false
	if a.ring_t > 0.0:
		a.ring_t -= delta
		if a.ring_t <= 0.0:
			a.ring = []
	if a.swarm_t > 0.0:
		a.swarm_t -= delta
		a.swarm_acc -= delta
		while a.swarm_acc <= 0.0:
			a.swarm_acc += 0.07 if a.swarm_ab.get("frenzy",false) else 0.14
			var sab: Dictionary = a.swarm_ab
			cast_pow = a.swarm_pow
			cast_id = "the_swarm"
			for k in 2:
				var p := _shoot(a, cast_id, sab, Vector2.from_angle(randf() * TAU))
				_make_ant(p, sab)
	a.shield_t = maxf(0.0, a.shield_t - delta)
	if a.shield_t <= 0.0:
		a.shield_hp = 0.0
	for i in Data.SLOTS:
		a.cds[i] = maxf(0.0, a.cds[i] - delta)
	a.guard_t = maxf(0.0, a.guard_t - delta)
	a.stun_t = maxf(0.0, a.stun_t - delta)
	a.stun_guard = maxf(0.0, a.stun_guard - delta)
	a.haste_t = maxf(0.0, a.haste_t - delta)
	a.port_t = maxf(0.0, a.port_t - delta)
	a.lift = maxf(0.0, a.lift - delta * 170.0)
	a.reveal_t = maxf(0.0, a.reveal_t - delta)
	a.reborn_t = maxf(0.0, a.reborn_t - delta)
	if a.stun_t > 0.0:
		a.casts.clear()
		a.move = Vector2.ZERO
	_run_casts(a, delta)
	Twist.tick(self, a, delta)
	_update_status(a, delta)
	if not a.alive:
		return
	var walk: Vector2 = a.move * a.speed * a.wade * (0.45 if a.slow_t > 0.0 else 1.0) * (1.45 if a.haste_t > 0.0 else 1.0) * (1.0 + AIR_OUT_SPEED * scramble(a))
	if a.root_t > 0.0 or rooted_by_cast(a):
		walk = Vector2.ZERO
	if a.rush_t > 0.0:
		a.rush_t -= delta
		if a.rush_turn != 0.0:
			a.rush_dir = a.rush_dir.rotated(a.rush_turn * delta)
			a.facing = a.rush_dir
		walk = a.rush_dir * DASH_SPEED
		if a.leap.x > 0.0:
			a.lift = a.leap.y * sin(PI * clampf(1.0 - a.rush_t / a.leap.x, 0.0, 1.0))
		if a.trail == "fire":
			a.trail_t -= delta
			if a.trail_t <= 0.0:
				a.trail_t = 0.05
				zones.append({"kind": "fire", "pos": a.pos, "r": 30.0, "delay": 2.0 * Growth.linger(a), "max": 2.0 * Growth.linger(a), "team": a.team,
					"power": a.trail_pow, "from": a, "color": Data.element_color("fire")})
	if a.rush_t > 0.0 and not a.ram.is_empty():
		_plough(a)
	var before: Vector2 = a.pos
	a.pos += (walk + a.knock) * delta
	if map.walled() and not map.on_floor(a.pos):
		a.pos = map.wall_stop(before, a.pos)
		a.knock *= 0.4
		if map.webbed():
			Silk.stick(self, a)
	if a.thrown_t > 0.0:
		_crash(a, delta)
	a.knock *= exp(-3.0 * delta)
	if adventure:
		_keep_in_area(a)
	elif not map.deadly() and not map.on_floor(a.pos):
		var burn: float = LAVA_DPS * ground(a)
		if a.kind == "warden":
			burn *= 0.7
		elif a.kind != "wizard":
			burn *= 2.0
		a.hp -= burn * delta
		if map.id == "lightsout":
			a.reveal_t = 0.8
		if practice and a.team == 0:
			a.hp = a.max_hp
		a.lava_t -= delta
		if a.lava_t <= 0.0:
			a.lava_t = 0.12
			fx.append({"kind": "spark", "pos": a.pos + Vector2(randf_range(-12, 12), randf_range(-6, 10)), "t": 0.4, "max": 0.4, "color": map.edge_color(time), "r": 4.0})
		if map.shapes.is_empty():
			a.pos = a.pos.limit_length(full_radius + 60.0)
		else:
			a.pos = a.pos.clamp(Vector2(-630, -390), Vector2(630, 390))
		if a.hp <= 0.0:
			_die(a)


## A foe thrown against a rock, a wall, a cliff or the edge of the world is hurt by it, once a throw.
func _crash(a, delta: float) -> void:
	a.thrown_t -= delta
	if a.knock.length() < 20.0 or a.flies():
		return
	var next: Vector2 = a.pos + a.knock.normalized() * (a.radius + 5.0)
	var edge: Vector2 = World.half(area)
	if absf(next.x) < edge.x and absf(next.y) < edge.y and map.solid_at(next, 4.0) == null and map.height(next) <= a.level + Maps.STEP:
		return
	a.thrown_t = 0.0
	a.knock *= 0.3
	shake = maxf(shake, 5.0)
	_ring(next, 34.0, Color(1.0, 0.85, 0.6))
	terrain(a, minf(a.thrown * Growth.SLAM, Growth.SLAM_MOST), Color(1.0, 0.8, 0.5))


## Slows ("slow"), roots ("root", which bosses shrug off) or holds anyone ("hold"). `source` names
## something that goes on and on, like a web: it does not count as impairing the same foe twice.
func impair(o, kind: String, seconds: float, from, source: String = "") -> void:
	var longer: float = Growth.of(from, "melee") if from != null else 0.0
	seconds *= 1.0 + longer
	if o.relics.has("hair"):
		seconds *= 0.5
	if kind == "root" and o.boss():
		if longer <= 0.0:
			return
		kind = "slow"
		seconds *= 0.5
	if o.slow_t <= 0.0 and o.root_t <= 0.0 and o.stun_t <= 0.0:
		o.impair_at = time
		o.impair_by = source
	elif not o.crippled and from != null and Growth.has_trait(from, "melee") and o.team != from.team and time - o.impair_at > 0.3 and (source == "" or source != o.impair_by):
		o.crippled = true
		say(o.pos, "CRIPPLED", Color(0.8, 0.65, 1.0))
	if kind == "slow":
		o.slow_t = maxf(o.slow_t, seconds)
	else:
		o.root_t = maxf(o.root_t, seconds)


## Keeps a bug on ground it could have reached: up by ramps only, down anywhere, and into
## a pit only if something threw it there or a dash ran out over one.
func _settle(a) -> void:
	var h: float = map.height(a.pos)
	if not a.hop.is_empty():
		return  # in the air until the updraft sets it down
	if a.flies():
		a.level = maxf(h, 0.0)
		a.placed = true
		a.safe = a.pos if h >= 0.0 else a.safe
		return
	if not a.placed:
		a.placed = true
		if h < 0.0:
			a.pos = map.safe_spot(a.pos)
			h = map.height(a.pos)
		a.level = maxf(h, 0.0)
		a.safe = a.pos
		return
	if h < 0.0:
		if a.rush_t > 0.0:
			a.over_pit = true
		elif a.over_pit or a.blown or a.knock.length() > PIT_SHOVE or map.opening_at(a.pos) or (adventure and map.height(a.safe) < 0.0):
			_fall(a)  # thrown in, or what held it up over the drop is gone
		else:
			_slide(a)
		return
	a.over_pit = false
	if h > a.level + Maps.STEP and map.rising_at(a.safe) and map.rising_at(a.pos):
		# The ground under you is heaving up: you go with it.
		a.level = h
		a.safe = a.pos
		a.lift = 0.0
		_ring(a.pos, a.radius + 14.0, Color(0.8, 0.7, 0.5))
		return
	if h > a.level + Maps.STEP:
		_slide(a)
		a.knock *= 0.3
		a.rush_t = 0.0
		return
	if h < a.level - 0.5:
		a.lift = (a.level - h) * 30.0
		_ring(a.pos, a.radius + 10.0, Color(0.9, 0.85, 0.7))
	a.level = h
	a.safe = a.pos


## Stopped by a cliff or the lip of a pit: keep whichever half of the step is allowed.
func _slide(a) -> void:
	for spot in [Vector2(a.pos.x, a.safe.y), Vector2(a.safe.x, a.pos.y)]:
		var h: float = map.height(spot)
		if h >= 0.0 and h <= a.level + Maps.STEP:
			a.pos = spot
			a.safe = spot
			a.level = h
			return
	a.pos = a.safe
	# A shrinking sky map can crumble away from under the last safe spot.
	if map.height(a.pos) < 0.0:
		a.pos = map.nearest_floor(a.pos)
		a.safe = a.pos


## Down a pit: monsters are gone, everyone else climbs back out hurt.
func _fall(a) -> void:
	fx.append({"kind": "fall", "pos": a.pos, "t": 0.5, "max": 0.5, "color": Art.tint(a), "r": a.radius * 1.5})
	Game.sfx("die", a.pos)
	var back: Vector2 = a.safe if map.height(a.safe) >= 0.0 else map.nearest_floor(a.safe)
	if map.height(back) < 0.0 or map.opening_at(back):
		back = map.dry_spot(a.pos)
	var further: Vector2 = back + (back - a.pos).normalized() * 34.0
	if absf(map.height(further) - a.level) < 0.1:
		back = further
	a.over_pit = false
	a.knock = Vector2.ZERO
	a.rush_t = 0.0
	a.pos = back
	a.safe = back
	if map.deadly() and a.kind != "warden":
		say(a.pos, "FELL", Color(0.8, 0.8, 1.0))
		dot(a, 100000.0, Color(0.8, 0.8, 1.0))
	elif a.kind == "wizard":
		say(a.pos, "FELL", Color(0.8, 0.8, 1.0))
		terrain(a, a.max_hp * PIT_HURT, Color(0.8, 0.8, 1.0))
	elif a.kind == "warden":
		dot(a, a.max_hp * 0.15, Color(0.8, 0.8, 1.0))
	elif adventure and a.team == 1:
		dot(a, 100000.0, Color(0.8, 0.8, 1.0))
	else:
		terrain(a, a.max_hp * PIT_HURT, Color(0.8, 0.8, 1.0))


## Burning, the flame ring and the overgrowth field.
func _update_status(a, delta: float) -> void:
	if a.venom_t > 0.0:
		a.venom_t -= delta
		a.venom_acc += a.venom * 1.6 * Growth.mix(a) * delta
		if a.venom_acc >= a.venom * 0.8 or a.venom_t <= 0.0:
			var dose: float = a.venom_acc
			a.venom_acc = 0.0
			if dose > 0.0:
				dot(a, dose, Color(0.55, 0.9, 0.25))
		if a.venom_t <= 0.0:
			a.venom = 0.0
	if a.bleed_t > 0.0:
		a.bleed_acc += a.bleed_dps * Growth.mix(a) * minf(delta, a.bleed_t)
		a.bleed_t -= delta
		if a.bleed_acc >= a.bleed_dps * 0.5 or a.bleed_t <= 0.0:
			var drop: float = a.bleed_acc
			a.bleed_acc = 0.0
			dot(a, drop, Color(0.95, 0.3, 0.35))
	elif a.festers and a.burn_t <= 0.0 and a.venom_t <= 0.0:
		a.festers = false
	a.dodge_t = maxf(0.0, a.dodge_t - delta)
	a.cloak_t = maxf(0.0, a.cloak_t - delta)
	if a.burn_t > 0.0:
		a.burn_t -= delta
		a.burn_acc += a.burn_dps * Growth.mix(a) * delta
		if a.burn_acc >= a.burn_dps * 0.5 or a.burn_t <= 0.0:
			var amount: float = a.burn_acc
			a.burn_acc = 0.0
			if amount > 0.0:
				dot(a, amount, Color(1.0, 0.6, 0.25))
	if not a.alive:
		return
	if a.aura_t > 0.0:
		a.aura_t -= delta
		var ab: Dictionary = Data.ABILITIES.smolder_aura
		for o in actors:
			if o.alive and o.team != a.team and o.level <= a.level + Maps.STEP and a.pos.distance_to(o.pos) <= a.aura_r + o.radius:
				ignite(o, ab.burn[0] * a.aura_pow, ab.burn[1], a)
	if a.field_t > 0.0:
		a.field_t -= delta
		a.field_tick -= delta
		if a.field_tick <= 0.0:
			a.field_tick = 0.5
			var ab: Dictionary = Data.ABILITIES.overgrowth
			for o in actors:
				if not o.alive or a.pos.distance_to(o.pos) > a.field_r + o.radius:
					continue
				if o.team == a.team:
					heal(o, ab.hps * 0.5 * a.field_heal)
				elif o.level <= a.level + Maps.STEP:
					impair(o, "slow", 0.7, a, "field")
					dot(o, ab.dps * 0.5 * a.field_pow, Color(0.55, 0.9, 0.4))


func _separate() -> void:
	for i in actors.size():
		var a = actors[i]
		if not a.alive:
			continue
		for j in range(i + 1, actors.size()):
			var b = actors[j]
			if not b.alive or a.kind == "errand" or b.kind == "errand" or a.flies() != b.flies() or a.under or b.under:
				continue
			var d: Vector2 = b.pos - a.pos
			var overlap: float = a.radius + b.radius - d.length()
			if overlap > 0.0:
				var push: Vector2 = d.normalized() * overlap * 0.5 if d.length() > 0.01 else Vector2(overlap, 0)
				a.pos -= push
				b.pos += push
	for a in actors:
		if a.kind == "mound" or a.kind == "falseflower":
			a.pos = a.home  # a heap of earth does not budge


## Venom: up to five stacks, each one hurting over time; every new sting refreshes the five seconds.
func envenom(o, stacks: float, from) -> void:
	if o.kind == "errand" or not o.alive or stacks <= 0.0:
		return
	o.venom = minf(5.0, o.venom + stacks)
	o.venom_t = maxf(o.venom_t, Growth.VENOM_TIME * Growth.linger(from))
	o.venom_from = from


## Raised Claws. A strong boss attack is only sent back by a perfect catch, and then no harder than
## the catcher's own ultimate.
func _strong(from) -> bool:
	return from != null and (from.boss() or from.title == "Ember Queen")


func _counter_cap(a) -> float:
	var id: String = a.spells[Data.ULTIMATE]
	if id == "" or not Data.ABILITIES[id].has("hi"):
		return 30.0
	return Data.ABILITIES[id].hi * Data.PACE_DAMAGE.get(Data.ULTIMATE, 1.0) * a.power * a.might * Data.level_mult(a.levels[Data.ULTIMATE])


## Marks the catch: one per cast, a perfect one (inside the window) gives the recharge back.
func _counted(a) -> bool:
	a.counter_used = true
	var perfect: bool = a.counter_window > 0.0
	if perfect:
		a.cds[Data.SHIELD] = 0.0
		say(a.pos, "PERFECT", Color(1.0, 0.9, 0.3))
		shake = maxf(shake, 8.0)
		_ring(a.pos, a.radius + 34.0, Color(1.0, 0.9, 0.3))
		Game.sfx("win", a.pos)
	else:
		say(a.pos, "CAUGHT", Color(0.7, 0.9, 1.0))
		_ring(a.pos, a.radius + 26.0, Color(0.6, 0.85, 1.0))
		Game.sfx("hit", a.pos)
	return perfect


## A blow that is not a shot (a bite, a blast, a slam): the damage goes back to whoever dealt it.
func _catch_hit(a, dmg: float, kb: Vector2, from) -> void:
	var perfect := _counted(a)
	var back: float = dmg * (1.5 if perfect else 1.0)
	if _strong(from):
		back = minf(back, _counter_cap(a)) if perfect else 0.0
	if back > 0.0 and from.alive:
		var away: Vector2 = (from.pos - a.pos).normalized()
		if away == Vector2.ZERO:
			away = Vector2.RIGHT
		hit(from, back, away * maxf(kb.length(), 260.0), a)


## A shot is turned round in the air and sent back. Returns true when it is simply stopped.
func _catch_shot(a, p: Dictionary) -> bool:
	var perfect := _counted(a)
	var strong: bool = _strong(p.from)
	if strong and not perfect:
		return true
	var boost: float = 1.5 if perfect else 1.0
	if strong:
		boost = minf(boost, _counter_cap(a) / maxf(float(p.hi), 0.1))
	p.lo *= boost
	p.hi *= boost
	var back: Vector2 = -p.vel.normalized()
	if p.from != null and p.from.alive:
		back = (p.from.pos - p.pos).normalized()
	p.vel = back * p.vel.length() * 1.2
	p.team = a.team
	p.from = a
	p.hit = {}
	p["wild"] = false
	for key in ["bounce", "return", "back"]:
		p.erase(key)
	p.steer = false
	p.life = maxf(p.life, 1.0)
	if perfect:
		p.color = Color(1.0, 0.9, 0.3)
	return false


func hit(a, dmg: float, kb: Vector2, _from) -> void:
	if a.kind=="islander" and a.mind.get("state","")=="rest" and _from!=null:
		var front:bool=a.mind.dir.dot(a.pos.direction_to(_from.pos))>0
		dmg *= 1.45 if front!=a.mind.wet else 0.4
	if map.coast and map.coast.blocks(a,_from):
		_ring(a.pos,a.radius+7,Color("fef0bd"))
		return
	if not a.alive or end_t >= 0.0 or a.reborn_t > 0.0 or a.under:
		return
	if a.wrap_t > 0.0:
		Silk.broken(self, a)
	if a.kind == "errand":
		a.knock += kb * (1.0 - a.resist)
		a.hurt_t = 0.18
		return
	if a.dodge_t > 0.0:
		return
	if a.counter_hold > 0.0 and not a.counter_used and _from != null and _from != a and _from.team != a.team:
		_catch_hit(a, dmg, kb, _from)
		return
	if adventure and a.team == 1 and not a.awake:
		wake(a)
	if adventure and a.team == 0 and _from != null and _from.team == 1:
		dmg *= Run.foe_damage(adv)
	if a.boss():
		dmg *= Bosses.struck(a, self)
	if _from != null and _from.relics.has("fang"):
		dmg *= 1.12
	if a.marked_t > 0.0 and _from != null and _from.team != a.team:
		dmg *= 1.25
	if a.crippled:
		dmg *= Growth.CRIPPLE
	if not a.grown.is_empty() and _from != a:
		dmg *= 1.0 - Growth.of(a, "shell")
		if Growth.has_trait(a, "shell") and dmg < a.max_hp * Growth.SMALL_HIT:
			_ring(a.pos, a.radius + 8.0, Color(0.9, 0.85, 0.7))
			return
	if _from != null:
		var blow: Array = Growth.blow(self, a, dmg, kb, _from)
		dmg = blow[0]
		kb = blow[1]
	if a.ring_t > 0.0 and not a.ring.is_empty():
		# The ant on the side the blow came from takes it; once it falls there is a gap there.
		var from_angle: float = (_from.pos - a.pos).angle() if _from != null else randf() * TAU
		var best := -1
		var best_gap := 99.0
		for i in a.ring.size():
			if a.ring[i] > 0.0:
				var gap: float = absf(angle_difference(a.anim * RING_SPIN + TAU * i / a.ring.size(), from_angle))
				if gap < best_gap:
					best_gap = gap
					best = i
		if best >= 0 and best_gap < 1.2:
			var took := minf(a.ring[best], dmg)
			a.ring[best] -= took
			dmg -= took
			kb *= 0.5
			if a.ring[best] <= 0.0:
				var at: Vector2 = a.pos + Vector2.from_angle(a.anim * RING_SPIN + TAU * best / a.ring.size()) * (a.radius + 18.0)
				for i in 5:
					fx.append({"kind": "spark", "pos": at, "t": 0.4, "max": 0.4, "color": Color(0.8, 0.3, 0.2), "r": 4.0})
				if a.ring.all(func(h): return h <= 0.0):
					a.ring_t = 0.0
			if dmg < 0.5:
				Game.sfx("hit", a.pos)
				return
	if a.shield_hp > 0.0:
		var soaked := minf(a.shield_hp, dmg)
		a.shield_hp -= soaked
		dmg -= soaked
		kb = Vector2.ZERO
		_ring(a.pos, a.radius + 14.0, Color(0.8, 0.95, 1.0))
		# A thorned shield hurts whoever struck it (never twice in a row from the same blow).
		if a.shield_thorns > 0.0 and _from != null and _from.alive and _from.team != a.team and _from.shield_thorns <= 0.0:
			hit(_from, a.shield_thorns, Vector2.ZERO, null)
		if a.shield_snare > 0.0 and _from != null and _from.alive and _from.team != a.team and not _from.boss():
			impair(_from, "root", a.shield_snare, a)
		if a.shield_hp <= 0.0:
			a.shield_t = 0.0
		if dmg < 0.5:
			Game.sfx("hit", a.pos)
			return
	if a.steady and a.rush_t > 0.0:
		kb = Vector2.ZERO
	if a.guard_t > 0.0:
		dmg *= a.guard_taken
		kb *= a.guard_shove
	a.hp -= dmg
	a.since_hit = 0.0
	a.reveal_t = maxf(a.reveal_t, 0.8)
	if practice and a.team == 0:
		a.hp = a.max_hp
	# The more hurt you are, the further you fly.
	var hurt: float = 1.0 + (1.0 - clampf(a.hp / a.max_hp, 0.0, 1.0)) * 0.9
	if map.id == "disturb" and (dmg >= 15 or kb.length() >= 300):
		map.nest.noise(map.time, 11)
	a.knock += kb * hurt * (1.0 - a.resist)
	if adventure and a.team == 1 and _from != null and _from.team == 0 and kb.length() > 60.0:
		a.thrown = kb.length() * hurt
		a.thrown_t = 0.9
	a.hurt_t = 0.18
	if _from != null and a.hp > 0.0:
		Growth.wound(self, a, dmg, _from)
	if dmg >= 0.5:
		nums.append({"pos": a.pos + Vector2(randf_range(-10, 10), -30), "text": str(maxi(1, int(round(dmg)))), "t": 0.6,
			"color": Color(1, 0.5, 0.45) if a.team == 0 else Color.WHITE})
	if a == me:
		shake = maxf(shake, 6.0)
	Game.sfx("hit", a.pos)
	if a.hp <= 0.0:
		_die(a)


## A bug's own side: its attacks reach a teammate, but never do them any harm.
func teammate(o, team: int, from) -> bool:
	return o != from and o.team == team and o.kind == "wizard" and from != null and from.kind == "wizard"


## A teammate's attack landing: the knockback and nothing that damages. A ward stops it.
func shove(a, kb: Vector2) -> void:
	if not a.alive or end_t >= 0.0:
		return
	if a.wrap_t > 0.0:
		Silk.broken(self, a)
	if a.shield_hp > 0.0:
		_ring(a.pos, a.radius + 14.0, Color(0.8, 0.95, 1.0))
	elif not (a.steady and a.rush_t > 0.0):
		var hurt: float = 1.0 + (1.0 - clampf(a.hp / a.max_hp, 0.0, 1.0)) * 0.9
		if map.id == "disturb" and kb.length() >= 300:
			map.nest.noise(map.time, 11)
		a.knock += kb * hurt * (1.0 - a.resist) * (a.guard_shove if a.guard_t > 0.0 else 1.0)
		a.reveal_t = maxf(a.reveal_t, 0.8)
		if a == me:
			shake = maxf(shake, 5.0)
	Game.sfx("hit", a.pos)


## Damage over time: no flinch, no shove, no sound.
func dot(a, amount: float, color: Color) -> void:
	if not a.alive or end_t >= 0.0 or a.reborn_t > 0.0 or a.kind == "errand" or a.under:
		return
	if adventure and a.team == 1 and not a.awake:
		wake(a)
	if a.boss():
		amount *= Bosses.struck(a, self)
	if a.crippled:
		amount *= Growth.CRIPPLE
	if not a.grown.is_empty():
		amount *= 1.0 - Growth.of(a, "shell")
	a.hp -= amount
	if map.id == "lightsout" and amount > 0:
		a.reveal_t = maxf(a.reveal_t, 0.8)
	a.since_hit = 0.0
	if practice and a.team == 0:
		a.hp = a.max_hp
	if amount >= 0.5:
		nums.append({"pos": a.pos + Vector2(randf_range(-14, 14), -22), "text": str(maxi(1, int(round(amount)))), "t": 0.5, "color": color})
	if a.hp <= 0.0:
		_die(a)


func heal(a, amount: float) -> void:
	if not a.alive or amount <= 0.0:
		return
	var got := minf(amount, a.max_hp - a.hp)
	if got <= 0.0:
		return
	a.hp += got
	if got >= 0.5:
		nums.append({"pos": a.pos + Vector2(randf_range(-12, 12), -34), "text": "+%d" % maxi(1, int(round(got))), "t": 0.7, "color": Color(0.5, 1.0, 0.6)})


func ignite(o, dps: float, dur: float, from) -> void:
	if not o.alive:
		return
	if o.burn_t <= 0.0 or dps >= o.burn_dps:
		o.burn_dps = dps
	o.burn_t = maxf(o.burn_t, dur * Growth.linger(from))
	o.burn_from = from


func _die(a) -> void:
	if adventure and (a == me or a.control == "net") and a.kind == "wizard" and _as(a, func(): return Run.second_chance(self)):
		return
	a.alive = false
	a.casting = -1
	a.hp = 0.0
	a.burn_t = 0.0
	if factions != null:
		factions.fell(self, a)
	if a.has_meta("sky_rare"):
		banner = "%s is brought down." % a.title
		banner_t = 4.0
		reward(60, 1)
	if adventure and a.team == 1:
		for p in party():
			if p.alive and p.relics.has("nectar"):
				heal(p, p.max_hp * 0.05)
		if area in ["first_meadow", "woodland", "rotheart", "marsh", "drownedmoon", Under.KEY] and party().any(func(p): return p.relics.has("nose")):
			world_state().amber = int(world_state().get("amber", 0)) + (3 if a.elite else 1)
		if a.camp_slot >= 0:
			_remember_member(a, world_state())
		if not a.bred:
			_add_xp(int(Data.XP.get(a.kind, 10)))
			if land_finds():
				world_state().amber = int(world_state().get("amber", 0)) + (5 if a.elite else 1)
		if Maps.Garden.holding(map, a):
			_feed(a)
		var w := world_state()
		if a.elite and not w.used.has("elite "+a.camp):
			w.used.append("elite "+a.camp)
			if randf()<0.25:
				_award_party("Elite victory")
			Run.save(self)
		if a.boss() and a.has_meta("echo"):
			Bosses.finish(a, self)
			Endgame.echo_fell(self, a)
		elif a.boss():
			w[World.AREAS[area].get("flag", "boss")] = true
			Bosses.finish(a, self)
			if not Run.last_world(adv):
				banner = "A cocoon is left behind."
				banner_t = 4.0
			elif Legacy.wilds(adv):
				_wild_victory()
		if a.camp != "" and not actors.any(func(o): return o.alive and o.camp == a.camp) and not w.cleared.has(a.camp):
			w.cleared.append(a.camp)
			w.get("camp_hp", {}).erase(a.camp)
			Run.save(self)
		if a.kind == "wizard":
			Run.drop(self, a.safe, a.element)
	for i in 14:
		var off := Vector2.from_angle(TAU * i / 14.0) * randf_range(8, 40)
		fx.append({"kind": "spark", "pos": a.pos + off, "t": 0.6, "max": 0.6, "color": Art.tint(a), "r": 6.0})
	Game.sfx("die", a.pos)


# ---------------------------------------------------------------- abilities

func cooldown(id: String, level: int = 1) -> float:
	return Data.paced_cd(Data.ABILITIES[id]) * Data.cd_mult(level)


## How long a slot takes to come back for this bug, with whatever growth has done to it.
func recharge(a, slot: int) -> float:
	var whole: float = cooldown(a.spells[slot], a.levels[slot])
	if a.relics.has("gland"):
		whole *= 0.88
	return whole * (1.0 - Growth.of(a, "head")) if slot == Data.ULTIMATE else whole


## Hit one target with a roll between lo and hi; burn it and heal the caster if the ability says so.
func _strike(o, lo: float, hi: float, kb: Vector2, from, burn: Array, heal_self: float) -> void:
	hit(o, randf_range(lo, hi), kb, from)
	if not burn.is_empty() and o.alive:
		ignite(o, burn[0], burn[1], from)
	if heal_self > 0.0 and from != null:
		var healed = from.owner if from.kind == "errand" else from
		if healed != null and healed.alive:
			heal(healed, heal_self)


## A burst round the caster. An echoing one comes here twice.
func _go_off(a, ab: Dictionary) -> void:
	match ab.kind:
		"nova":
			_blast(a.pos, ab.range, a.team, ab.lo * cast_pow, ab.hi * cast_pow, ab.kb, a, Data.element_color(ab.el), _burn_of(ab, a), 0.0)
			_ring(a.pos, ab.range * 0.6, Color(1.0, 0.85, 0.5))
			shake = maxf(shake, 10.0)
		"pulse":
			_pulse(a, ab)
		"cocoon":
			_ring(a.pos, ab.range, Data.element_color(ab.el))
			shake = maxf(shake, 4.0)
			for o in actors:
				if o.alive and o.team != a.team and o.kind != "errand" and o.level <= a.level + Maps.STEP and a.pos.distance_to(o.pos) <= ab.range + o.radius and not map.blocked(a.pos, o.pos):
					_strike(o, ab.lo * cast_pow, ab.hi * cast_pow, (o.pos - a.pos).normalized() * ab.kb, a, [], 0.0)
					if o.alive:
						impair(o, "root", ab.root, a)
		"dose":
			_ring(a.pos, ab.range, Data.element_color(ab.el))
			shake = maxf(shake, 6.0)
			for o in actors:
				if o.alive and o.team != a.team and o.kind != "errand" and o.level <= a.level + Maps.STEP and a.pos.distance_to(o.pos) <= ab.range + o.radius and not map.blocked(a.pos, o.pos):
					envenom(o, ab.stacks, a)
					var burst: float = (ab.lo + ab.per_stack * o.venom) * cast_pow
					_strike(o, burst, burst, (o.pos - a.pos).normalized() * ab.kb, a, [], 0.0)


func _burn_of(ab: Dictionary, a) -> Array:
	if not ab.has("burn"):
		return []
	return [ab.burn[0] * cast_pow, ab.burn[1]]


## Standing still to get an ability off. Movement abilities never hold a bug.
func rooted_by_cast(a) -> bool:
	return a.casting >= 0 and a.casting != Data.MOVEMENT


## Presses become casts, and casts go off. Only wizards wind up: monsters have their own warnings.
func _run_casts(a, delta: float) -> void:
	if a.stun_t > 0.0:
		a.casting = -1
	if a.casting >= 0:
		a.cast_left -= delta
		if a.cast_left <= 0.0:
			var slot: int = a.casting
			a.casting = -1
			a.curve_in = a.cast_curve
			_cast(a, slot, _aim_of(a, slot))
	for c in a.casts:
		var slot: int = c[0]
		# A bug attacks the way it faces, whoever is driving it. Monsters aim as they like.
		if a.kind != "wizard":
			_cast(a, slot, _aim_of(a, slot) if a.kind == "errand" else c[1])
			continue
		if a.casting >= 0 or a.spells[slot] == "" or a.cds[slot] > 0.0:
			continue
		var wait := Data.cast_time(a.spells[slot])
		if wait <= 0.0:
			_cast(a, slot, _aim_of(a, slot))
			continue
		a.casting = slot
		a.cast_left = wait
		a.cast_curve = a.curve_in
		a.reveal_t = maxf(a.reveal_t, wait + 0.2)
	a.casts.clear()


func _cast(a, slot: int, aim: Vector2) -> void:
	var id: String = a.spells[slot]
	if id == "" or a.cds[slot] > 0.0:
		return
	var ab: Dictionary = Data.ABILITIES[id]
	var lv: int = a.levels[slot]
	cast_id = id
	cast_pow = a.power * a.might * Data.level_mult(lv) * Data.PACE_DAMAGE.get(slot, 1.0) * (1.0 + Growth.of(a, "can"))
	cast_heal = Data.level_mult(lv)
	# Striking out of hiding: the leaf mimic gives way to a harder blow.
	if a.cloak_t > 0.0 and ab.kind != "cloak":
		cast_pow *= 1.6
		a.cloak_t = 0.0
	a.cds[slot] = recharge(a, slot) * (1.35 if a.team == 1 and a.kind != "wizard" else 1.0)  # wild bugs only: wizards recharge alike
	if slot == Data.ULTIMATE and not a.grown.is_empty():
		a.cds[slot] = Growth.spend(self, a, a.cds[slot])
	a.reveal_t = 1.2
	a.act_t = 0.16
	a.act_slot = slot
	var dir: Vector2 = (aim - a.pos).normalized()
	if dir == Vector2.ZERO:
		dir = a.facing
	if map.fen and slot in [0,1,2,5]:
		map.fen.attack(self,a,dir,slot)
	var keep_facing: Vector2 = a.facing
	var sideways: bool = slot == Data.MOVEMENT and ab.get("side", false)
	if sideways:
		# Scuttle to one side of where the body faces, whichever way is being pushed.
		var across: Vector2 = a.facing.orthogonal()
		dir = -across if a.move != Vector2.ZERO and a.move.dot(across) < 0.0 else across
	# A step taken from the lava's rim never goes further into it.
	# Jumping a gap is fine; leaping out over open lava is turned back.
	if slot == Data.MOVEMENT and not map.on_floor(a.pos + dir * 60.0) and not map.on_floor(a.pos + dir * ab.get("dist", 150.0)):
		var back: Vector2 = map.edge_push(a.pos, 60.0)
		dir = back if back != Vector2.ZERO else (map.nearest_floor(a.pos) - a.pos).normalized()
	a.facing = keep_facing if sideways else dir
	var twists := Twist.stack(a.twists[slot])
	var start: Vector2 = a.pos
	var first_shot := shots.size()
	for twist in twists:
		ab = Twist.before(ab, twist)
	match ab.kind:
		"shot":
			if ab.has("fan"):
				_fan_shots(a, id, ab, dir)
			elif ab.has("ants"):
				_ant_shots(a, id, ab, dir)
			else:
				_shoot(a, id, ab, dir)
		"nova", "pulse", "cocoon", "dose":
			_go_off(a, ab)
		"melee":
			_melee(a, ab, dir)
		"dash":
			_dash(a, ab, dir, id)
		"teleport":
			_teleport(a, ab, dir)
		"aura":
			a.aura_t = ab.time * Growth.linger(a)
			a.aura_r = ab.range
			a.aura_pow = cast_pow
			_ring(a.pos, ab.range, Data.element_color(ab.el))
		"field":
			a.field_t = ab.time * Growth.linger(a)
			a.field_r = ab.range
			a.field_pow = cast_pow
			a.field_heal = cast_heal
			a.field_tick = 0.0
			_ring(a.pos, ab.range, Data.element_color(ab.el))
		"beam":
			_beam(a, ab, dir)
		"plate":
			a.guard_t = ab.time
			a.guard_taken = ab.taken
			a.guard_shove = ab.shove
			_ring(a.pos, a.radius + 16.0, Data.element_color(ab.el))
		"quake":
			for i in 3:
				zones.append({"kind": "slam", "pos": a.pos + dir * (ab.range * (0.3 + 0.35 * i)), "r": ab.r, "delay": 0.55 + 0.3 * i, "max": 0.55 + 0.3 * i,
					"team": a.team, "dmg": ab.lo * cast_pow, "kb": ab.kb, "from": a, "color": Data.element_color(ab.el)})
			shake = maxf(shake, 5.0)
		"twister":
			zones.append({"kind": "twister", "pos": a.pos + dir * 70.0, "vel": dir * ab.speed, "r": ab.range, "delay": ab.time * Growth.linger(a), "max": ab.time * Growth.linger(a),
				"team": a.team, "from": a, "power": cast_pow, "level": a.level, "tick": 0.0, "color": Data.element_color(ab.el)})
		"web":
			var web_at: Vector2 = a.pos + dir * ab.range
			if not map.on_floor(web_at):
				web_at = a.pos
			zones.append({"kind": "web", "pos": web_at, "r": ab.r, "delay": ab.time, "max": ab.time, "team": a.team, "from": a,
				"level": a.level, "tick": 0.0, "color": Data.element_color(ab.el)})
			_ring(web_at, ab.r, Data.element_color(ab.el))
		"cloak":
			a.cloak_t = ab.time
			_ring(a.pos, a.radius + 20.0, Data.element_color(ab.el))
		"dodge":
			a.dodge_t = ab.time
			a.haste_t = maxf(a.haste_t, ab.time + 0.4)
			_ring(a.pos, a.radius + 22.0, Data.element_color(ab.el))
		"cloud":
			var cloud_at: Vector2 = a.pos + dir * ab.range
			if not map.on_floor(cloud_at):
				cloud_at = a.pos
			zones.append({"kind": "toxic", "drift": ab.get("drift",false), "pos": cloud_at, "r": ab.r, "delay": ab.time * Growth.linger(a), "max": ab.time * Growth.linger(a), "team": a.team, "from": a,
				"level": a.level, "tick": 0.0, "color": Data.element_color(ab.el), "settle": map.hills and ab.get("travel", "") == "settle"})
			_ring(cloud_at, ab.r, Data.element_color(ab.el))
		"pool":
			var spot: Vector2 = a.pos + dir * ab.range
			if not map.on_floor(spot):
				spot = a.pos
			zones.append({"kind": "tide", "drift": ab.get("drift",false), "pos": spot, "r": ab.r, "delay": ab.time, "max": ab.time, "team": a.team, "from": a,
				"level": a.level, "color": Data.element_color(ab.el)})
			_ring(spot, ab.r, Data.element_color(ab.el))
		"counter":
			a.counter_wind = ab.wind
			a.counter_window = 0.0
			a.counter_hold = 0.0
			a.counter_used = false
			a.counter_ab = ab
		"swarm":
			a.swarm_t = ab.time
			a.swarm_acc = 0.0
			a.swarm_ab = ab
			a.swarm_pow = cast_pow
			_ring(a.pos, 60.0, Data.element_color("ant"))
			shake = maxf(shake, 4.0)
		"ringguard":
			a.ring = []
			for i in int(ab.count):
				a.ring.append(float(ab.ant_hp))
			a.ring_t = ab.time
			_ring(a.pos, a.radius + 24.0, Data.element_color("ant"))
		"errand":
			_errand(a, ab, lv)
		"shield":
			a.shield_t = ab.time
			a.shield_hp = ab.absorb
			a.shield_thorns = ab.get("thorns", 0.0)
			a.shield_snare = ab.get("snare", 0.0)
			var tint: Color = Data.element_color(ab.el) if ab.el != "" else Color(0.8, 0.95, 1.0)
			_ring(a.pos, a.radius + 14.0, tint)
			if ab.has("heal"):
				heal(a, ab.heal * cast_heal)
			if ab.has("slow"):
				a.slow_t = maxf(a.slow_t, ab.slow)
			if ab.has("push"):
				_ring(a.pos, ab.push[0], tint)
				for o in actors:
					if o.alive and o.team != a.team and o != a and a.pos.distance_to(o.pos) <= ab.push[0] + o.radius:
						shove(o, (o.pos - a.pos).normalized() * ab.push[1])
						if adventure and a.team == 0:
							o.thrown = ab.push[1]
							o.thrown_t = 0.9
	for twist in twists:
		Twist.after(self, a, slot, ab, twist, start, first_shot)
	Game.sfx("cast", a.pos)


## Sends ants dressed in the caster's melee part. One at first, two from level 3, three from level 5.
func _errand(a, ab: Dictionary, lv: int) -> void:
	var count: int = 1 + int(ab.get("extra",0)) + (1 if lv >= 3 or (adventure and lv >= 2) else 0) + (1 if lv >= 5 else 0)
	for i in count:
		var e := Actor.new()
		e.kind = "errand"
		e.title = "Ant"
		e.team = a.team
		e.owner = a
		e.control = "ai"
		e.color = a.color
		e.element = a.element
		e.hp = 9999.0
		e.max_hp = 9999.0
		e.radius = 10.0
		e.speed = ab.speed
		e.life = ab.time
		# With no melee part to wear yet, the ant bites with its own pincers.
		e.spells[Data.MELEE] = a.spells[Data.MELEE] if a.spells[Data.MELEE] != "" else "pincer_snap"
		e.levels = a.levels.duplicate()
		e.power = a.power
		e.might = a.might * 0.9  # what its sender has grown counts too (growth.gd, doer)
		var side: float = (i - (count - 1) * 0.5) * 22.0
		e.pos = a.pos + a.facing * (a.radius + 14.0) + a.facing.orthogonal() * side
		e.facing = a.facing
		e.look = a.facing
		e.placed = false
		actors.append(e)
		fx.append({"kind": "ring", "pos": e.pos, "r": 18.0, "t": 0.3, "max": 0.3, "color": Color(0.85, 0.5, 0.3)})
	Game.sfx("cast", a.pos)


## An errand ant is finished: it burrows into the ground and is gone.
func burrow(e) -> void:
	if e.burrow_t > 0.0 or not e.alive:
		return
	e.burrow_t = 0.5
	e.move = Vector2.ZERO


## Turns a shot into a small ant that curves towards a foe.
func _make_ant(p: Dictionary, ab: Dictionary) -> void:
	p["ant"] = true
	p["home"] = ab.get("home", 2.0)
	p["steer"] = false


## Droplets in a short fan.
func _fan_shots(a, id: String, ab: Dictionary, dir: Vector2) -> void:
	var n: int = ab.fan
	for i in n:
		_shoot(a, id, ab, dir.rotated((i - (n - 1) * 0.5) * 0.2))


## A volley of ants: spread side by side, or lined up one behind the other for a column.
func _ant_shots(a, id: String, ab: Dictionary, dir: Vector2) -> void:
	var n: int = ab.ants
	var column: bool = ab.get("column", false)
	for i in n:
		var d: Vector2 = dir if column else dir.rotated((i - (n - 1) * 0.5) * 0.22)
		var p := _shoot(a, id, ab, d)
		_make_ant(p, ab)
		if column:
			p.pos = a.pos + dir * (a.radius + ab.r - i * 20.0)


## Who an ant runs at: a marked foe first, otherwise the nearest.
func _ant_target(p: Dictionary):
	var best = null
	var bd := 330.0 * 330.0
	for o in actors:
		if not o.alive or o.team == p.team or o.kind == "errand" or o.level > p.h + Maps.STEP:
			continue
		var d: float = p.pos.distance_squared_to(o.pos)
		if o.marked_t > 0.0:
			d *= 0.25
		if d < bd:
			bd = d
			best = o
	return best


## How fast, in radians a second, whatever `a` fires now turns: left or right as it was held when
## the attack began (`curve_in` is -1, 0 or 1), times the attack's own curve multiplier.
func bend_of(a, id: String) -> float:
	if a.kind != "wizard" or a.curve_in == 0.0:
		return 0.0
	return signf(a.curve_in) * Data.CURVE_BASE * Data.curve_of(id)


func _shoot(a, id: String, ab: Dictionary, dir: Vector2) -> Dictionary:
	if map.weave:
		map.weave.sound(a.pos,true)
	var p := {"pos": a.pos + dir * (a.radius + ab.r), "vel": dir * ab.speed, "team": a.team, "from": a, "id": id,
		"lo": ab.lo * cast_pow, "hi": ab.hi * cast_pow, "kb": ab.kb, "r": ab.r, "life": ab.range / ab.speed,
		"color": Data.element_color(ab.el), "burn": _burn_of(ab, a), "heal_self": ab.get("heal_self", 0.0) * cast_heal, "h": a.level,
		"blast": ab.get("blast", 0.0), "seed": ab.get("seed", 0.0), "steer": bend_of(a, id) != 0.0, "turn": bend_of(a, id), "hit": {},
		"pow": cast_pow, "heal": cast_heal, "venom": ab.get("venom", 0), "slow": ab.get("slow", 0.0), "root": ab.get("root", 0.0), "pierce": ab.get("pierce", false), "wave": ab.get("wave", false)}
	if map.hills and ab.has("travel"):
		Terrain.launch(self, p, a, ab, dir)
	shots.append(p)
	return p


## A monster's projectile.
func spit(a, dir: Vector2, speed: float, dmg: float, kb: float, echo: bool = false) -> void:
	if map.fen and not echo and a.team==1:
		map.fen.attack(self,a,dir,0)
	if map.id == "lightsout":
		a.reveal_t = 1.2
	shots.append({"pos": a.pos + dir * a.radius, "vel": dir * speed, "team": a.team, "from": a, "id": "spit",
		"lo": dmg, "hi": dmg, "kb": kb, "r": 10.0, "life": 2.2, "color": Color(0.75, 0.35, 0.95),
		"burn": [], "h": a.level, "heal_self": 0.0, "blast": 0.0, "seed": 0.0, "steer": false, "hit": {}, "pow": 1.0, "heal": 1.0})


const DUST_FALL := 0.55

## Burning dust shaken from an Ember Moth's wings. None lands in a pit or in lava.
func shed_dust(a) -> void:
	if map.height(a.pos) < 0.0 or map.burning(a.pos):
		return
	zones.append({"kind": "dust", "pos": a.pos, "r": 32.0, "delay": 2.8, "max": 2.8, "team": a.team, "from": a,
		"dps": 5.0 * (Run.foe_damage(adv) if adventure else 1.0), "color": Color(1.0, 0.6, 0.2)})


## A warned area that strikes after a delay.
func slam(a, pos: Vector2, r: float, delay: float, dmg: float, kb: float) -> void:
	zones.append({"kind": "slam", "pos": pos, "r": r, "delay": delay, "max": delay, "team": a.team,
		"dmg": dmg, "kb": kb, "from": a, "color": Color(1.0, 0.25, 0.2)})


func _ring(pos: Vector2, r: float, color: Color) -> void:
	fx.append({"kind": "ring", "pos": pos, "r": r, "t": 0.35, "max": 0.35, "color": color})


func _blast(pos: Vector2, r: float, team: int, lo: float, hi: float, kb: float, from, color: Color, burn: Array, heal_self: float, wild: bool = false) -> void:
	_ring(pos, r, color)
	if map.fen and from!=null:
		map.fen.hit(self,from,pos,r,Vector2.ZERO,PI)
	if map.weave and from != null:
		map.weave.hit(self,from,pos,r,Vector2.ZERO,PI)
	if map.nest:
		map.nest.hit(map, self, pos, r, Vector2.ZERO, PI, true)
	if map.id == "kinggrip":
		map.shore.rescue(map, self, pos, r, Vector2.ZERO, PI)
	if map.colony and from != null:
		map.colony.hit(map, self, from, pos, r, Vector2.ZERO, PI, true)
	if map.id == "constellation":
		map.glow.strike(map, pos, r, Vector2.ZERO, PI)
	shake = maxf(shake, 7.0)
	Game.sfx("boom", pos)
	for o in actors:
		if o.alive and (wild or o.team != team or teammate(o, team, from)) and pos.distance_to(o.pos) <= r + o.radius and not map.blocked(pos, o.pos):
			var away: Vector2 = (o.pos - pos).normalized()
			if away == Vector2.ZERO:
				away = Vector2.RIGHT
			if o.team == team and not wild:
				shove(o, away * kb)
			else:
				_strike(o, lo, hi, away * kb, from, burn, 0.0 if o.team == team else heal_self)


## A swing in front of the caster.
func _melee(a, ab: Dictionary, dir: Vector2) -> void:
	var color: Color = Data.element_color(ab.el)
	fx.append({"kind": "cone", "pos": a.pos, "dir": dir, "r": ab.range, "half": ab.get("half", MELEE_HALF), "t": 0.22, "max": 0.22, "color": color})
	Game.sfx("boom", a.pos)
	var half: float = ab.get("half", MELEE_HALF)
	map.strike_area(a.pos, ab.range, dir, half, self, a)
	for o in actors:
		if not o.alive or (o.team == a.team and not teammate(o, a.team, a)):
			continue
		var to: Vector2 = o.pos - a.pos
		var d := to.length()
		if d > ab.range + o.radius or map.blocked(a.pos, o.pos):
			continue
		# A foe's body still counts when its centre is just outside the swing.
		var slack: float = asin(clampf(o.radius / maxf(d, 1.0), 0.0, 1.0))
		if absf(dir.angle_to(to)) <= half + slack:
			if o.team == a.team:
				shove(o, to.normalized() * ab.kb)
				continue
			if ab.has("crack") and o.team != a.team:
				o.shield_hp = 0.0
				o.shield_t = 0.0
				o.ring = []
				o.ring_t = 0.0
			var extra: float = ab.get("per_stack", 0.0) * o.venom * cast_pow if o.team != a.team else 0.0
			if ab.has("execute") and o.team != a.team and o.hp < o.max_hp * 0.4:
				extra += ab.lo * ab.execute * cast_pow
			_strike(o, ab.lo * cast_pow + extra, ab.hi * cast_pow + extra, to.normalized() * ab.kb, a, _burn_of(ab, a), ab.get("heal_self", 0.0) * cast_heal)
			if ab.has("siphon") and o.team != a.team:
				heal(a,ab.siphon)
			if ab.has("venom") and o.alive and o.team != a.team:
				envenom(o, ab.venom, a)
			if ab.has("root") and o.alive and o.team != a.team:
				impair(o, "hold", ab.root, a)
			elif o.alive and Growth.count(a, "melee") > 0:
				impair(o, "slow", Growth.CLAW_SLOW, a)
			if ab.has("mark") and o.alive and o.team != a.team:
				o.marked_t = ab.mark


func _dash(a, ab: Dictionary, dir: Vector2, id: String = "") -> void:
	a.rush_dir = dir
	a.rush_turn = bend_of(a, id) if not ab.has("side") else 0.0
	a.rush_t = ab.dist / DASH_SPEED
	a.leap = Vector2.ZERO
	if map.hills and ab.get("travel", "") == "leap":
		# Further downhill, shorter uphill.
		var drop: float = Terrain.height(a.pos) - Terrain.height(a.pos + dir * ab.dist)
		a.rush_t *= clampf(1.0 + drop * 0.25, 0.65, 1.4)
		a.leap = Vector2(a.rush_t, 75.0)
	a.steady = ab.get("steady", false)
	a.ram = ab.get("ram", {})
	a.rammed = []
	if ab.has("haste"):
		a.haste_t = a.rush_t + ab.haste
	a.trail = ab.get("trail", "")
	a.trail_pow = cast_pow
	a.trail_t = 0.0
	a.knock = Vector2.ZERO
	if ab.has("leave"):
		# Ants spill out where the bug started and go for the nearest foe.
		for i in int(ab.leave):
			var p := _shoot(a, cast_id, ab, (-dir).rotated((i - (int(ab.leave) - 1) * 0.5) * 0.9))
			_make_ant(p, ab)
	if ab.has("heal_start"):
		_ring(a.pos, ab.heal_range, Data.element_color(ab.el))
		for o in actors:
			if o.alive and o.team == a.team and a.pos.distance_to(o.pos) <= ab.heal_range + o.radius:
				heal(o, ab.heal_start * cast_heal)


func _teleport(a, ab: Dictionary, dir: Vector2) -> void:
	var color: Color = Data.element_color(ab.el)
	_ring(a.pos, 30.0, color)
	var to: Vector2 = a.pos + dir * ab.dist
	# From solid ground you never blink into the lava: you come up short instead.
	if map.on_floor(a.pos) and (not map.on_floor(to) or map.height(to) < 0.0):
		while to.distance_to(a.pos) > 12.0 and (not map.on_floor(to) or map.height(to) < 0.0):
			to = to.move_toward(a.pos, 12.0)
		to = to.move_toward(a.pos, 12.0)
	a.pos = to
	a.placed = false
	a.knock = Vector2.ZERO
	_ring(a.pos, ab.range, color)
	for o in actors:
		if o.alive and o.team != a.team and o.level <= maxf(map.height(a.pos), 0.0) + Maps.STEP and a.pos.distance_to(o.pos) <= ab.range + o.radius:
			_strike(o, ab.lo * cast_pow, ab.hi * cast_pow, (o.pos - a.pos).normalized() * ab.kb, a, [], 0.0)
		elif o.alive and teammate(o, a.team, a) and a.pos.distance_to(o.pos) <= ab.range + o.radius:
			shove(o, (o.pos - a.pos).normalized() * ab.kb)


## A burst around the caster: hurts the other side, heals this one if the ability heals.
func _pulse(a, ab: Dictionary) -> void:
	var color: Color = Data.element_color(ab.el)
	_ring(a.pos, ab.range, color)
	shake = maxf(shake, 5.0)
	Game.sfx("boom", a.pos)
	map.strike_area(a.pos, ab.range, Vector2.ZERO, PI, self, a)
	if ab.has("reflect"):
		_throw_back(a, ab.range)
	for o in actors:
		if not o.alive or a.pos.distance_to(o.pos) > ab.range + o.radius:
			continue
		if o.team != a.team and map.blocked(a.pos, o.pos):
			continue
		if o.team == a.team:
			if ab.has("heal"):
				heal(o, ab.heal * cast_heal)
			elif teammate(o, a.team, a) and not map.blocked(a.pos, o.pos):
				shove(o, (o.pos - a.pos).normalized() * ab.kb)
		else:
			var away: Vector2 = (o.pos - a.pos).normalized()
			_strike(o, ab.lo * cast_pow, ab.hi * cast_pow, away * ab.kb, a, [], 0.0)


## A rolling bug strikes each foe it runs into, once, and throws it clear to the side.
func _plough(a) -> void:
	for o in actors:
		if not o.alive or o == a or o.team == a.team and not teammate(o, a.team, a) or a.rammed.has(o):
			continue
		if o.level > a.level + Maps.STEP or a.pos.distance_to(o.pos) > a.radius + o.radius + 6.0:
			continue
		a.rammed.append(o)
		var side: Vector2 = a.rush_dir.orthogonal() * (1.0 if (o.pos - a.pos).dot(a.rush_dir.orthogonal()) >= 0.0 else -1.0)
		var push: Vector2 = (side + a.rush_dir * 0.4).normalized() * a.ram.kb
		if o.team == a.team:
			shove(o, push)
		else:
			_strike(o, a.ram.lo * cast_pow, a.ram.hi * cast_pow, push, a, [], 0.0)
			if a.ram.has("venom") and o.alive and o.team != a.team:
				envenom(o, a.ram.venom, a)
		_ring(o.pos, o.radius + 10.0, Data.element_color("earth"))


## Sends the other side's shots back the way they came; they are now yours.
func _throw_back(a, reach: float) -> void:
	for p in shots:
		if (p.team == a.team and not p.get("wild", false)) or a.pos.distance_to(p.pos) > reach + p.r:
			continue
		var away: Vector2 = (p.pos - a.pos).normalized()
		if away == Vector2.ZERO:
			away = a.facing
		p.vel = away * p.vel.length()
		p.team = a.team
		p.from = a
		p.wild = false
		p.steer = false
		p.hit = {}
		p.life = maxf(p.life, 0.6)


## A shot that meets a gale is carried off along it: quicker, harder, and no longer
## anybody's friend. It only gains once, however many gales it crosses.
func _catch_gale(p: Dictionary, delta: float) -> void:
	if map.id == "dandelion":
		if p.get("released", false) or map.wind_at(p.pos) == Vector2.ZERO or p.vel.length() < 1.0:
			return
		if not p.get("wild", false):
			_take_shot(p, p.vel.normalized())
			p.life = maxf(p.life, TAU * p.pos.length() / p.vel.length() + 0.08)
		p.vel = Maps.clock_velocity(p.pos, p.vel.length(), delta)
		return
	for f in map.features:
		if f.t != "gale" or not f.box.has_point(p.pos):
			continue
		var seen: Dictionary = p.get("gales", {})
		if seen.has(f.box):
			continue
		seen[f.box] = true
		p.gales = seen
		_take_shot(p, f.dir)


func _take_shot(p: Dictionary, direction: Vector2) -> void:
	var speed: float = p.vel.length()
	if not p.get("wild", false):
		p.wild = true
		speed *= GALE_BOOST_SPEED
		p.lo *= GALE_BOOST
		p.hi *= GALE_BOOST
		p.kb *= GALE_BOOST
		p.life += 0.35
	p.vel = direction * speed
	p.steer = false
	p.hit = {}
	_ring(p.pos, p.r * 2.6, Color(0.85, 0.98, 1.0))


## A piercing beam: everything along its length is struck.
func _beam(a, ab: Dictionary, dir: Vector2) -> void:
	fx.append({"kind": "beam", "pos": a.pos, "dir": dir, "len": ab.range, "w": ab.r, "t": 0.35, "max": 0.35, "color": Data.element_color(ab.el)})
	shake = maxf(shake, 9.0)
	Game.sfx("boom", a.pos)
	map.strike_area(a.pos, ab.range, dir, 0.08, self, a)
	for o in actors:
		if not o.alive or (o.team == a.team and not teammate(o, a.team, a)):
			continue
		var to: Vector2 = o.pos - a.pos
		var along := to.dot(dir)
		if along < 0.0 or along > ab.range + o.radius:
			continue
		if absf(to.cross(dir)) <= ab.r + o.radius and not map.blocked(a.pos, o.pos):
			if o.team == a.team:
				shove(o, dir * ab.kb)
				continue
			_strike(o, ab.lo * cast_pow, ab.hi * cast_pow, dir * ab.kb, a, [], 0.0)


func _update_shots(delta: float) -> void:
	var keep: Array = []
	for p in shots:
		p.life -= delta
		if not p.has("dew"):
			p.dew = map.sundew_at(p.pos)  # one fired from inside a sundew gets out
		if p.steer:
			p.vel = p.vel.rotated(p.get("turn", 0.0) * delta)
		if p.get("home", 0.0) > 0.0:
			var prey = _ant_target(p)
			if prey != null:
				var diff: float = angle_difference(p.vel.angle(), (prey.pos - p.pos).angle())
				p.vel = p.vel.rotated(clampf(diff, -p.home * 3.0 * delta, p.home * 3.0 * delta))
		if Twist.homing(self, p):
			continue
		p.pos += p.vel * delta
		_catch_gale(p, delta)
		var aground: bool = p.has("travel") and not Terrain.fly(p, delta)
		var wild: bool = p.get("wild", false)
		var gone := false
		if map.id == "constellation":
			map.glow.strike(map, p.pos, p.r, p.vel.normalized(), PI)
		var wall = map.solid_at(p.pos, p.r)
		if map.theme == "charge":
			wall = Maps.Charge.shot(map, p, wall)
		if map.fen and wall==null and p.from!=null and map.fen.hit(self,p.from,p.pos,p.r,p.vel.normalized(),PI) and not p.get("pierce",false):
			wall={"t":"moon"}
		if map.coast and wall==null and map.coast.catch_shot(p):
			continue
		if map.weave and wall == null and p.from != null and map.weave.hit(self,p.from,p.pos,p.r,p.vel.normalized(),PI,true) and not p.get("pierce",false):
			wall = {"t":"strand"}
		if map.nest and (wall == null or map.id == "palace") and map.nest.hit(map, self, p.pos, p.r, p.vel.normalized(), PI, false):
			wall = {"t":"nest"}
		if wall == null and map.id == "pearls" and map.shore.catch_pearl(map, p):
			continue
		if wall == null and map.id == "kinggrip" and map.shore.rescue(map, self, p.pos, p.r, p.vel.normalized(), PI):
			continue
		if wall == null and map.colony and map.colony.hit(map, self, p.from, p.pos, p.r, p.vel.normalized(), PI) and not p.get("pierce", false):
			wall = {"t": "colony"}
		if wall == null and aground and not p.get("landed", false):
			wall = {"t": "ground"}  # into the side of a rise
		if wall == null and map.height(p.pos) > p.h + Maps.STEP:
			wall = {"t": "wall"}  # the face of a cliff
		if wall == null and map.webbed() and not map.on_floor(p.pos):
			wall = {"t": "web"}  # the wall of webs round a silk map
		if wall == null:
			var dew = map.sundew_at(p.pos)
			if dew != null and not is_same(dew, p.dew):
				wall = dew
		if wall != null:
			if wall.t == "wall":
				p.pos -= p.vel.normalized() * (p.r + 16.0)
			_ring(p.pos, p.r * 2.2, p.color)
			if wall.t == "tree" and p.from.kind == "wizard":
				map.shake_tree(wall, p.pos, self)
			if p.blast > 0.0:
				_blast(p.pos, p.blast, p.team, p.lo, p.hi, p.kb, p.from, p.color, p.burn, p.heal_self, wild)
			elif p.seed > 0.0:
				_plant(p)
			continue
		var stopped := false
		for o in actors:
			if o.alive and o.counter_hold > 0.0 and not o.counter_used and o.team != p.team and p.pos.distance_to(o.pos) <= p.r + o.radius + 14.0:
				stopped = _catch_shot(o, p)
				break
		if stopped:
			continue
		for o in actors:
			if not o.alive or o.dodge_t > 0.0 or p.hit.has(o) or o.level > p.h + Maps.STEP or (not wild and o.team == p.team and not teammate(o, p.team, p.from)) or p.pos.distance_to(o.pos) > p.r * (2.2 if p.get("landed", false) else 1.0) + o.radius or not Terrain.meets(p, o):
				continue
			p.hit[o] = true
			gone = not p.get("pierce", false)
			_ring(p.pos, p.r * 2.2, p.color)
			if p.blast > 0.0:
				_blast(p.pos, p.blast, p.team, p.lo, p.hi, p.kb, p.from, p.color, p.burn, p.heal_self, wild)
			elif o.team == p.team and not wild:
				shove(o, p.vel.normalized() * p.kb)
				if p.seed > 0.0:
					_plant(p)
			else:
				_strike(o, p.lo, p.hi, p.vel.normalized() * p.kb, p.from, p.burn, 0.0 if o.team == p.team else p.heal_self)
				if p.get("slow", 0.0) > 0.0 and o.alive:
					impair(o, "slow", p.slow, p.from)
				if p.get("root", 0.0) > 0.0 and o.alive and o.team != p.team:
					impair(o, "root", p.root, p.from)
				if p.get("venom", 0) > 0 and o.alive and o.team != p.team:
					envenom(o, p.venom, p.from)
				if p.seed > 0.0:
					_plant(p)
			if o.team != p.team and Twist.struck(self, p, o):
				gone = false
				break
			if gone:
				break
		if p.get("landed", false) and not gone:
			_ring(p.pos, p.r * 2.2, p.color)  # a lobbed shot bursts where it comes down
			continue
		if not gone and (p.life > 0.0 or Twist.spent(p)):
			keep.append(p)
		elif not gone and p.seed > 0.0:
			_plant(p)
		elif not gone and p.blast > 0.0:
			_ring(p.pos, 20.0, p.color)
	shots = keep


## A seed takes root where it stopped: a thorn patch that heals this side and cuts the other.
func _plant(p: Dictionary) -> void:
	zones.append({"kind": "briar", "pos": p.pos, "r": p.seed, "delay": 3.0 * Growth.linger(p.from), "max": 3.0 * Growth.linger(p.from), "team": p.team,
		"power": p.pow, "heal": p.heal, "from": p.from, "color": p.color, "tick": 0.0})
	_ring(p.pos, p.seed * 0.5, p.color)


func _update_zones(delta: float) -> void:
	var keep: Array = []
	for z in zones:
		z.delay -= delta
		if z.get("settle", false):
			Terrain.settle(z, delta)
		if z.get("drift",false) and z.from.alive:
			z.pos = z.pos.move_toward(z.from.pos,180*delta)
			z.level = map.height(z.pos)
		if z.kind == "briar":
			z.tick -= delta
			var strike: bool = z.tick <= 0.0
			for o in actors:
				if not o.alive or z.pos.distance_to(o.pos) > z.r or absf(o.level - map.height(z.pos)) > 0.6:
					continue
				if o.team == z.team:
					if strike:
						heal(o, 1.0 * z.heal)
				else:
					impair(o, "slow", 0.25, z.from, "briar")
					o.knock *= exp(-5.0 * delta)
					if strike:
						dot(o, 1.5 * z.power, Color(0.55, 0.9, 0.4))
			if strike:
				z.tick = 0.5
		elif z.kind == "fire":
			for o in actors:
				if o.alive and o.team != z.team and absf(o.level - map.height(z.pos)) <= 0.6 and z.pos.distance_to(o.pos) <= z.r + o.radius:
					ignite(o, 3.0 * z.power, 1.0, z.from)
		elif z.kind == "dust":
			# Glowing dust settles for a moment before it burns.
			if z.max - z.delay >= DUST_FALL:
				for o in actors:
					if o.alive and o.team != z.team and o.kind != "errand" and absf(o.level - map.height(z.pos)) <= 0.6 and z.pos.distance_to(o.pos) <= z.r + o.radius * 0.5:
						ignite(o, z.dps, 1.0, z.from)
		elif z.kind == "web":
			z.tick -= delta
			if z.tick <= 0.0:
				z.tick = 0.25
				for o in actors:
					if o.alive and o.team != z.team and o.kind != "errand" and absf(o.level - map.height(z.pos)) <= 0.6 and z.pos.distance_to(o.pos) <= z.r + o.radius * 0.5:
						impair(o, "slow", 0.5, z.from, "web")
		elif z.kind == "toxic":
			z.tick -= delta
			if z.tick <= 0.0:
				z.tick = 0.6
				for o in actors:
					if o.alive and o.team != z.team and o.kind != "errand" and absf(o.level - map.height(z.pos)) <= 0.6 and z.pos.distance_to(o.pos) <= z.r + o.radius * 0.5:
						envenom(o, 1.0, z.from)
		elif z.kind == "tide":
			for o in actors:
				if o.alive and absf(o.level - map.height(z.pos)) <= 0.6 and z.pos.distance_to(o.pos) <= z.r + o.radius * 0.5:
					if o.team == z.team:
						o.haste_t = maxf(o.haste_t, 0.3)
					else:
						impair(o, "slow", 0.3, z.from, "tide")
		elif z.kind == "twister":
			_spin(z, delta)
		elif z.kind == "puddle":
			for o in actors:
				if o.alive and not o.flies() and o.kind != "errand" and absf(o.level - map.height(z.pos)) <= 0.6 and z.pos.distance_to(o.pos) <= z.r:
					impair(o, "slow", 0.2, null, "puddle")
		elif z.kind == "raindrop":
			if z.delay <= 0.0:
				sky.splash(self, z)
		elif z.kind == "dew":
			for o in party():
				if o.alive and o.hp < o.max_hp and z.delay > 0.0 and z.pos.distance_to(o.pos) <= z.r + o.radius:
					heal(o, o.max_hp * 0.08)
					z.delay = 0.0
		elif z.kind == "stone":
			if z.delay <= 0.0:
				Maps.Works.land(self, z)
		elif z.delay <= 0.0:
			# A monster's slam is cancelled if it dies while winding up.
			if z.from.alive or z.from.kind == "wizard":
				_blast(z.pos, z.r, z.team, z.dmg, z.dmg, z.kb, z.from, z.color, [], 0.0)
		if z.delay > 0.0:
			keep.append(z)
	zones = keep


## The tornado: drifts on, drags whoever is near round and in, and throws them as it dies.
func _spin(z: Dictionary, delta: float) -> void:
	var next: Vector2 = z.pos + z.vel * delta
	if map.on_floor(next) and map.height(next) <= z.level + Maps.STEP and map.solid_at(next, 20.0) == null:
		z.pos = next
	z.tick -= delta
	var bite: bool = z.tick <= 0.0
	if bite:
		z.tick = 0.5
	var ab: Dictionary = Data.ABILITIES.tornado
	for o in actors:
		if not o.alive or o.level > z.level + Maps.STEP or z.pos.distance_to(o.pos) > z.r + o.radius:
			continue
		var friend: bool = teammate(o, z.team, z.from)
		if o.team == z.team and not friend:
			continue
		if o.shield_hp <= 0.0:
			var to: Vector2 = z.pos - o.pos
			o.pos += (to.limit_length(1.0) * 80.0 + to.orthogonal().normalized() * 110.0) * delta * (1.0 - o.resist * 0.8)
		if bite and not friend:
			dot(o, ab.dps * 0.5 * z.power, z.color)
	if z.delay <= 0.0:
		_blast(z.pos, z.r, z.team, ab.lo * z.power, ab.hi * z.power, ab.kb, z.from, z.color, [], 0.0)


# ---------------------------------------------------------------- controls

## Keyboard and mouse bindings, and the controller's, by slot.
const PAD_BUTTONS := [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_UP, JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER]


var bloom_camera := 0
const Weather = preload("res://weather.gd")
const Factions = preload("res://factions.gd")
const Coop = preload("res://coop.gd")
const Endgame = preload("res://endgame.gd")
var echo_armed := false  # stood clear of an echo's circle since arriving
var factions: RefCounted = null  # and its factions and world events
const SkyFx = preload("res://skyfx.gd")
var hud_layer: CanvasLayer = null
var sky: RefCounted = null  # the Great Wilds' clock and weather; null everywhere else

func can_switch_camera() -> bool:
	return view3d != null  # every mode and area; only flat graphics has no close views

func camera_mode() -> int:
	return bloom_camera if can_switch_camera() else 0

func cycle_camera() -> void:
	if can_switch_camera() and not paused:
		bloom_camera = (bloom_camera + 1) % 3
		Game.data["camera"] = bloom_camera
		Game.save()

## Whose eyes the close views use: yours, or while you are out, a teammate still standing.
func watched():
	if me != null and me.alive:
		return me
	for a in actors:
		if a.alive and a.team == me.team and a.kind == "wizard":
			return a
	return me

func _read_local() -> void:
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		v.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		v.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		v.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		v.y += 1
	var pad_move := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	me.turn_only = Vector2.ZERO
	if v != Vector2.ZERO:
		if Input.is_physical_key_pressed(KEY_CTRL):
			# Fine aim: swing round slowly without walking, to face between the eight keys' directions.
			me.turn_only = v.normalized()
			me.move = Vector2.ZERO
		else:
			me.move = v.normalized()
	elif pad_move.length() > STICK_DEAD:
		me.move = _steady(pad_move)
		pad_mode = true
	else:
		me.move = _steady(stick_vec)
	if camera_mode() != 0:
		# Both inputs travel through the normal controller and network paths.
		var drive: Vector2 = me.move if me.turn_only == Vector2.ZERO else me.turn_only
		var throttle: float = -drive.y if me.turn_only == Vector2.ZERO and absf(drive.y) > 0.2 else 0.0
		# A key turns at full speed; a stick turns as fast as it is leaned, after a dead band.
		var side: float = signf(drive.x)
		if v == Vector2.ZERO:
			side *= pow(clampf((absf(drive.x) - STEER_DEAD) / (1.0 - STEER_DEAD), 0.0, 1.0), 1.5)
		me.move = me.facing * throttle
		# Which way to turn is the direction of turn_only; how fast is its length.
		if side != 0.0:
			me.turn_only = me.facing.rotated(signf(side) * PI / 2.0) * absf(side)
		else:
			me.turn_only = me.facing if drive != Vector2.ZERO else Vector2.ZERO
	# Holding a trigger (or Z / C) as you attack bends that attack: left (counterclockwise) or right
	# (clockwise), one strength, kept for its whole flight. On a phone the two bend buttons stay on
	# until you tap them off, and tilting the phone (if switched on) bends too.
	var bend := 0.0
	var pull: float = Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
	if absf(pull) > 0.5:
		bend = signf(pull)
	if Input.is_physical_key_pressed(KEY_C):
		bend = 1.0
	elif Input.is_physical_key_pressed(KEY_Z):
		bend = -1.0
	if bend == 0.0 and touch_mode:
		bend = float(touch_bend) if touch_bend != 0 else _tilt()
	me.curve_in = bend
	if touch_mode:
		return
	var aim_point: Vector2 = me.pos + me.facing * 100.0
	var held := [
		Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT),
		Input.is_physical_key_pressed(KEY_E),
		Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT),
		Input.is_physical_key_pressed(KEY_SPACE),
		Input.is_physical_key_pressed(KEY_Q),
		Input.is_physical_key_pressed(KEY_F),
		Input.is_physical_key_pressed(KEY_SHIFT),
	]
	for slot in Data.SLOTS:
		if Input.is_joy_button_pressed(0, PAD_BUTTONS[slot]):
			held[slot] = true
			pad_mode = true
	if swallow:
		swallow = held.has(true)
		for slot in Data.SLOTS:
			prev_held[slot] = held[slot]
		return
	for slot in Data.SLOTS:
		# Attacks keep firing while held; movement, utility, ultimate and shield fire once per press.
		var repeat: bool = slot <= Data.MELEE
		if held[slot] and (repeat or not prev_held[slot]) and me.cds[slot] <= 0.0:
			me.casts.append([slot, facing_aim(slot) if slot == Data.MOVEMENT else aim_point])
		prev_held[slot] = held[slot]


## Where a touch or controller cast is aimed: straight ahead along the way you are facing.
func facing_aim(slot: int) -> Vector2:
	return _aim_of(me, slot)


## Where an ability lands: straight ahead of the bug using it, at the ability's reach.
func _aim_of(a, slot: int) -> Vector2:
	var id: String = a.spells[slot]
	var reach := 100.0
	if id != "" and Data.ABILITIES[id].has("range"):
		reach = Data.ABILITIES[id].range
	if id != "" and Data.ABILITIES[id].has("dist"):
		reach = Data.ABILITIES[id].dist
	# A dash or blink goes the way you are pushing, even before the body has finished turning.
	var heading: Vector2 = a.move.normalized() if slot == Data.MOVEMENT and a.move != Vector2.ZERO else a.facing
	return a.pos + heading * reach


## Walking turns a bug: the body swings round towards the way it is pushing. There is no other
## way to turn, for you or for the computer.
func _turn(a, delta: float) -> void:
	if a.stun_t > 0.0:
		return
	var rate: float = TURN_RATE * (1.0 + AIR_OUT_TURN * scramble(a))
	if a.alive and a.move != Vector2.ZERO and a.turn_only == Vector2.ZERO:
		var turn: float = a.facing.angle_to(a.move)
		a.facing = a.facing.rotated(clampf(turn, -rate * delta, rate * delta))
	elif a.alive and a.turn_only != Vector2.ZERO:
		var fine: float = a.facing.angle_to(a.turn_only)
		var step: float = rate * FINE_TURN * delta * minf(1.0, a.turn_only.length())
		a.facing = a.facing.rotated(clampf(fine, -step, step))


## A stick is never held quite true: close to straight is taken as straight.
static func _steady(stick: Vector2) -> Vector2:
	var near: float = snappedf(stick.angle(), PI / 2.0)
	if absf(angle_difference(stick.angle(), near)) < STRAIGHT:
		return Vector2.from_angle(near) * minf(stick.length(), 1.0)
	return stick.limit_length(1.0)


## The slot a swipe picks: right secondary, down melee, left utility, up ultimate.
static func radial_slot(vec: Vector2) -> int:
	if vec.length() < 34.0:
		return -1
	if absf(vec.x) > absf(vec.y):
		return Data.SECONDARY if vec.x > 0.0 else Data.UTILITY
	return Data.MELEE if vec.y > 0.0 else Data.ULTIMATE


func radial_open() -> bool:
	return radial_id >= 0 and (radial_t > 0.18 or radial_sel >= 0)


func _unhandled_input(event: InputEvent) -> void:
	if loading:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		touch_mode = false
		pad_mode = false
		if event.physical_keycode == KEY_ESCAPE:
			toggle_pause()
		elif event.physical_keycode == KEY_V:
			cycle_camera()
		elif event.physical_keycode == KEY_R:
			try_molt()
		elif event.physical_keycode == KEY_M:
			open_world_map()
		elif event.physical_keycode == KEY_J:
			open_journal()
	elif event is InputEventJoypadButton and event.pressed:
		touch_mode = false
		pad_mode = true
		if event.button_index == JOY_BUTTON_START or (paused and event.button_index == JOY_BUTTON_B):
			toggle_pause()
		elif event.button_index == JOY_BUTTON_RIGHT_STICK:
			cycle_camera()
		elif event.button_index == JOY_BUTTON_DPAD_DOWN:
			try_molt()
		elif event.button_index == JOY_BUTTON_BACK:
			open_world_map()
	elif event is InputEventMouseButton and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
		touch_mode = false
		pad_mode = false
		if can_switch_camera() and hud.camera_rect().has_point(event.position):
			swallow = true
			cycle_camera()
		elif hud.pause_rect().has_point(event.position):
			toggle_pause()
		elif land_finds() and hud.map_rect().has_point(event.position):
			swallow = true
			open_world_map()
	elif event is InputEventScreenTouch:
		touch_mode = true
		pad_mode = false
		if event.pressed:
			_touch_down(event.index, event.position)
		else:
			_touch_up(event.index)
	elif event is InputEventScreenDrag:
		if event.index == stick_id:
			var d: Vector2 = event.position - stick_origin
			# The stick follows a thumb that drifts too far.
			if d.length() > 90.0:
				stick_origin = event.position - d.limit_length(90.0)
			stick_vec = (d / 60.0).limit_length(1.0)
		elif event.index == radial_id:
			radial_vec = event.position - radial_origin
			radial_sel = radial_slot(radial_vec)


## Tilting the phone left or right bends what you attack with, when that is switched on. Held
## in landscape the phone rolls like a steering wheel. Not tested on a phone yet.
func _tilt() -> float:
	if not Game.data.get("gyro", false):
		return 0.0
	var g: Vector3 = Input.get_gravity()
	if g.length() < 1.0:
		return 0.0
	var tilt: float = clampf(g.y / g.length(), -1.0, 1.0)
	if DisplayServer.screen_get_orientation() == DisplayServer.SCREEN_REVERSE_LANDSCAPE:
		tilt = -tilt
	return 0.0 if absf(tilt) < 0.26 else signf(tilt)   # about 15 degrees: a steady hand bends nothing


func _touch_down(index: int, p: Vector2) -> void:
	if not paused and land_finds() and hud.map_rect().has_point(p):
		open_world_map()
		return
	if paused:
		return
	if can_switch_camera() and hud.camera_rect().has_point(p):
		cycle_camera()
		return
	if hud.pause_rect().has_point(p):
		toggle_pause()
		return
	for side in [-1, 1]:
		if p.distance_to(hud.bend_center(side)) < hud.BEND_RADIUS + 14.0:
			touch_bend = 0 if touch_bend == side else side
			return
	if hud.molt_ready() and hud.molt_rect().has_point(p):
		try_molt()
		return
	if radial_id == -1 and p.distance_to(hud.main_center()) < hud.MAIN_RADIUS + 16.0:
		radial_id = index
		radial_origin = p
		radial_vec = Vector2.ZERO
		radial_t = 0.0
		radial_sel = -1
		return
	for slot in [Data.MOVEMENT, Data.SHIELD]:
		if p.distance_to(hud.small_center(slot)) < hud.SMALL_RADIUS + 14.0:
			me.casts.append([slot, facing_aim(slot)])
			return
	if p.x < get_viewport_rect().size.x * 0.45:
		if stick_id == -1:
			stick_id = index
			stick_origin = p
			stick_vec = Vector2.ZERO


func _touch_up(index: int) -> void:
	if index == radial_id:
		# A tap fires the primary attack; a swipe fires the one it points at.
		var slot: int = radial_sel if radial_sel >= 0 else Data.PRIMARY
		if me.alive and not paused:
			me.casts.append([slot, facing_aim(slot)])
		radial_id = -1
		radial_sel = -1
	if index == stick_id:
		stick_id = -1
		stick_vec = Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not autoplay and not paused and is_inside_tree():
		toggle_pause.call_deferred()


func toggle_pause() -> void:
	paused = not paused
	stick_id = -1
	stick_vec = Vector2.ZERO
	radial_id = -1
	radial_sel = -1
	if not paused:
		swallow = true
		drop_left = overlay == "parts"
		spot_left = overlay in ["snail", "stone", "cocoon"]
		overlay = ""
		if adventure:
			cam.zoom = Vector2.ONE
			cam.position = _camera_spot()
		if pause_layer:
			pause_layer.queue_free()
			pause_layer = null
		return
	open_menu()


## A friend's menu: the host's game goes on while it is open.
func _client_menu(v: VBoxContainer) -> void:
	v.custom_minimum_size.x = 460
	v.add_child(UI.label("Menu", 56, Color.WHITE, true))
	v.add_child(UI.label("The game goes on without a pause.", 24, Color(0.85, 0.8, 0.8), true))
	v.add_child(UI.button("Resume", toggle_pause))
	if land_finds():
		v.add_child(UI.button("World Map", open_world_map))
	if Legacy.wilds(adv):
		v.add_child(UI.button("Quest Journal", open_journal))
	var snd := UI.button("Sound: %s" % ("on" if Game.data.sound else "off"), func():
		Game.data.sound = not Game.data.sound
		Game.save()
		open_menu())
	v.add_child(snd)
	v.add_child(UI.button("Leave the game", func(): finished.emit("quit")))


## The pause menu, or whichever Adventure screen is up. The practice range's version also lets you change element.
func open_menu() -> void:
	var keep := -1
	if pause_layer:
		keep = UI.focus_index(pause_layer)
		pause_layer.queue_free()
	pause_layer = CanvasLayer.new()
	pause_layer.layer = 10
	add_child(pause_layer)
	if overlay == "settings":
		var chosen := Settings.new()
		chosen.done = func():
			overlay = ""
			open_menu()
		pause_layer.add_child(chosen)
		chosen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return
	if overlay != "":
		var page: Control = Journal.new() if overlay == "journal" else Talk.new() if overlay == "talk" else WorldMap.new() if overlay == "map" else Cocoon.new() if overlay in ["cocoon","twist"] else Molt.new() if overlay == "molt" else (PartPicker.new() if overlay == "parts" else Visit.new())
		page.arena = self
		pause_layer.add_child(page)
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if overlay != "map":  # the map is worked by its own cursor
			UI.focus_first.call_deferred(page, keep)
		return
	var root := ColorRect.new()
	root.color = Color(0, 0, 0, 0.8 if practice else 0.65)
	root.theme = Game.theme
	pause_layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	center.add_child(v)
	UI.focus_first.call_deferred(root, keep)
	if net == "client":
		_client_menu(v)
	elif practice:
		Practice.fill(self, v)
	elif adventure:
		_adventure_menu(v)
	else:
		_arena_menu(v)
	var gear := UI.button("Settings", _open_overlay.bind("settings"), 54)
	gear.add_theme_font_size_override("font_size", 22)
	root.add_child(gear)
	gear.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)


func _arena_menu(v: VBoxContainer) -> void:
	v.custom_minimum_size.x = 420
	v.add_child(UI.label("Paused", 56, Color.WHITE, true))
	v.add_child(UI.button("Resume", toggle_pause))
	v.add_child(UI.button("Give Up Run", func(): finished.emit("quit")))


# ---------------------------------------------------------------- drawing

func _turn_looks(delta: float) -> void:
	for a in actors:
		a.act_t = maxf(0.0, a.act_t - delta)
		var turn: float = a.look.angle_to(a.facing)
		a.look = a.look.rotated(clampf(turn, -LOOK_RATE * delta, LOOK_RATE * delta))


## The floor and everything lying on it.
func _draw_ground(c: CanvasItem, view: Rect2) -> void:
	map.draw_floor(c, view)
	if adventure and area != "":
		var w := world_state()
		World.draw_things(c, area, w.chests + w.used, goal_count(), time, view, int(w.fed))
		var silk := _cocoon_at()
		if silk != Vector2.INF:
			Cocoon.draw_waiting(c, silk, time)
		for h in w.husks:
			if h.area == area and view.has_point(Vector2(h.x, h.y)):
				if not c.get_viewport().disable_3d:  # the 3D view lays a shell model here
					Bugs.draw_husk(c, h.parts, Vector2(h.x, h.y), float(h.a), Art.BUG_SIZE)
		for d in w.drops:
			if d.area == area and int(d.get("who", 0)) == me.net_peer and view.has_point(Vector2(d.x, d.y)):
				PartPicker.draw_drop(c, d, time)
	for z in zones:
		# In 3D a puddle is level water of its own (view3d.gd), not paint that would drape over a slope.
		if view.grow(z.r).has_point(z.pos) and not (z.kind == "puddle" and c.get_viewport().disable_3d):
			Art.zone(c, z)
	if boss_ref != null:
		Bosses.draw_warning(c, boss_ref, map)
	if factions != null and (net == "client" or not friends.is_empty()):
		Coop.draw_fallen(c, actors, time)
	if adventure and area != "":
		Endgame.draw(c, self, time)
	if camera_mode() != 0:
		_draw_effects(c, view)
		# What the flat view paints over everything lies on the ground in the close ones.
		if map.shore:
			map.shore.over(c, map)
		if map.id == "queenhall":
			map.colony.orders(c, map.time)
		if map.webbed():
			Silk.draw_over(c, map, time)
		for bug in actors:
			if not bug.alive or not view.has_point(bug.pos):
				continue
			if bug.shield_hp > 0 or bug.guard_t > 0:
				c.draw_arc(bug.pos, bug.radius + 10, 0, TAU, 32, Color.SKY_BLUE, 4)
			if bug.team == me.team:
				continue
			var danger := Color(1, 0.22, 0.09, 0.75)
			if bug.kind == "leaf_nipper" and bug.mind.has("aim"):
				var at: Vector2 = bug.pos + bug.mind.aim * 34
				c.draw_circle(at, 32, Color(danger, 0.35))
				c.draw_arc(at, 32, 0, TAU, 32, danger, 3)
			elif bug.kind == "thorn_archer" and bug.mind.has("aim"):
				for angle in [-0.135, 0.135]:
					c.draw_line(bug.pos, bug.pos + bug.mind.aim.rotated(angle) * (bug.radius + 350 * 2.2), danger, 3)
			elif bug.casting >= 0 and bug.spells[bug.casting] != "" and bug.cloak_t <= 0:
				var ab: Dictionary = Data.ABILITIES[bug.spells[bug.casting]]
				if ab.kind == "melee":
					_draw_cone(c, bug.pos, bug.facing, ab.range, ab.get("half", MELEE_HALF), Color(danger, 0.4))
				elif ab.kind == "shot":
					c.draw_line(bug.pos, bug.pos + bug.facing * ab.range, danger, 3)
	if adventure and area == Under.KEY:
		Under.draw_floor(c, self, view)
	if land_finds():
		Discovery.draw_floor(c, World.AREAS[area], world_state(), view)
		Town.draw_floor(c, World.AREAS[area], world_state(), view)
		Wood.draw_floor(c, area, World.AREAS[area], world_state(), view)
		Marsh.draw_floor(c, area, World.AREAS[area], world_state(), view)
		for mark in Quests.marks(World.AREAS[area], world_state()):
			if view.grow(100.0).has_point(mark.at):
				if mark.done:
					for i in 6:
						c.draw_circle(mark.at + Vector2.from_angle(TAU * i / 6.0) * 17.0, 11.0, Color(1.0, 0.8, 0.45))
					c.draw_circle(mark.at, 10.0, Color(1.0, 0.95, 0.6))
				else:
					c.draw_circle(mark.at, 30.0, Color(0.25, 0.18, 0.1, 0.8))
					c.draw_arc(mark.at, 38.0 + sin(time * 3.0) * 4.0, 0.0, TAU, 24, Color(0.7, 1.0, 0.75, 0.8), 3.0)


func _draw() -> void:
	Bugs.fresh(self)
	if net == "client" and adventure and net_area == "":
		return
	# Anything off screen is skipped: the island is much bigger than the view.
	var half: Vector2 = get_viewport_rect().size / 2.0 + Vector2(130, 130)
	var view := Rect2(cam.position - half, half * 2.0)
	if map.glow:
		map.glow.viewer = me.team
	if map.colony:
		map.colony.viewer = me.team
	if view3d == null:
		_draw_ground(self, view)
	else:
		# Logs show their damage over the 3D model, as they do on the flat one.
		for f in map.features:
			if f.t == "wall" and f.has("wood") and f.wood > 0 and f.wood < 3:
				var axis: Vector2 = (f.b - f.a).normalized()
				var across := axis.orthogonal()
				for i in 3 - int(f.wood):
					var at: Vector2 = f.a.lerp(f.b, 0.34 + i * 0.3) - Vector2(0, 16)
					draw_polyline(PackedVector2Array([at - across * 14, at + axis * 9, at + across * 14]), Color(0.1, 0.06, 0.04), 5.0, true)
	if me.alive and me.control == "local":
		_draw_aim()
	if camera_mode() != 0:
		view = view3d.paint_rect
	if life != null:
		life.draw(self, view, watched().pos if camera_mode() != 0 else cam.position)
	if land_finds():
		if view3d == null:
			Discovery.draw_standing(self, World.AREAS[area], world_state(), view, time)
		Town.draw_people(self, World.AREAS[area], world_state(), view, time, me.pos, view3d == null)
		if factions != null:
			factions.draw_caravan(self, view)
		var walkers: Array = Quests.wanderers(World.AREAS[area], world_state())
		for one in walkers:
			if view.grow(120.0).has_point(one.at):
				if Town.Critters.has():
					Town._person(self, Bugs, one, one.at.angle_to_point(me.pos))
				draw_set_transform(Vector2.ZERO)
				if view3d == null:
					draw_string(ThemeDB.fallback_font, one.at - Vector2(100, 34), one.name, HORIZONTAL_ALIGNMENT_CENTER, 200, 15, Color(0.85, 1.0, 0.85))
	var order := actors.filter(func(a): return a.alive and view.has_point(a.pos))
	order.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	for a in order:
		if map.glow and a.hidden and a.team != me.team and a.pos.distance_to(me.pos) > Brain.HIDDEN_SIGHT:
			continue
		if a.elite:
			draw_arc(a.pos,a.radius+9,0,TAU,6,Color("ffce64"),3,true)
			draw_string(ThemeDB.fallback_font,a.pos-Vector2(50,a.radius+19),"ELITE",1,100,16,Color("ffce64"))
		Art.actor(self, a, a == me, not map.on_floor(a.pos))
		# A ring filling round a bug shows a cast on its way, yours and theirs.
		if a.casting >= 0 and a.spells[a.casting] != "":
			var id: String = a.spells[a.casting]
			var done: float = 1.0 - clampf(a.cast_left / maxf(Data.cast_time(id), 0.01), 0.0, 1.0)
			draw_arc(a.pos, a.radius + 9.0, -PI / 2.0, -PI / 2.0 + TAU * done, 32, Data.element_color(Data.ABILITIES[id].el), 3.5)
		if a == me and map.id == "lightsout" and a.hidden:
			var label := "Concealed"
			for enemy in actors:
				if enemy.alive and enemy.team != a.team and a.pos.distance_to(enemy.pos) <= Brain.HIDDEN_SIGHT:
					label = "Spotted"
					break
			draw_string_outline(ThemeDB.fallback_font, a.pos + Vector2(-55, 49), label, HORIZONTAL_ALIGNMENT_CENTER, 110, 15, 4, Color.BLACK)
			draw_string(ThemeDB.fallback_font, a.pos + Vector2(-55, 49), label, HORIZONTAL_ALIGNMENT_CENTER, 110, 15, Maps.Glow.MINT)
	if map.webbed() and camera_mode() == 0:
		Silk.draw_over(self, map, time)
	if me.alive and me.force_t <= 0.0 and Growth.has_trait(me, "gun"):
		# The right claw is ready to throw someone twice as far.
		var claw: Vector2 = me.pos - Vector2(0, me.lift) + (me.look * 30.0 + me.look.orthogonal() * 18.0) * Art.BUG_SIZE
		World._blob(self, claw, 9.0 + 2.0 * sin(time * 6.0), Color(1.0, 0.65, 0.2, 0.45))
	if adventure and me.alive and Run.can_molt(adv):
		Molt.cracks(self, me.pos - Vector2(0, me.lift), Art.BUG_SIZE, time, me.look.angle() + PI / 2.0)
	for p in shots:
		if view.has_point(p.pos):
			if map.hills and p.has("travel") and p.travel != "wave":
				# Its shadow lies on the ground; from overhead the shot itself is drawn as high as it flies.
				draw_circle(p.pos, p.r * 0.8, Color(0, 0, 0, 0.25))
				if camera_mode() == 0:
					var air: float = p.z - Terrain.height(p.pos)
					var lifted: Dictionary = p.duplicate()
					lifted.pos = p.pos - Vector2(0, air / Terrain.S * 0.6)
					Art.shot(self, lifted)
			else:
				Art.shot(self, p)
	if camera_mode() != 0:
		return
	_draw_effects(self, view)
	var font := ThemeDB.fallback_font
	for n in nums:
		if not view.has_point(n.pos):
			continue
		draw_string_outline(font, n.pos - Vector2(80, 0), n.text, HORIZONTAL_ALIGNMENT_CENTER, 160, 19, 5, Color(0, 0, 0, 0.8))
		draw_string(font, n.pos - Vector2(80, 0), n.text, HORIZONTAL_ALIGNMENT_CENTER, 160, 19, n.color)
	if map.shore:
		map.shore.over(self, map)
	if map.id == "queenhall":
		map.colony.orders(self, map.time)


func _draw_effects(c: CanvasItem, view: Rect2) -> void:
	for f in fx:
		if not view.grow(f.get("r", 100.0)).has_point(f.pos):
			continue
		var k: float = f.t / f.max
		if f.kind == "ring":
			c.draw_circle(f.pos, f.r * (1.0 - k * 0.5), Color(f.color, 0.22 * k))
			c.draw_arc(f.pos, f.r * (1.0 - k * 0.5), 0, TAU, 48, Color(f.color, k), 4.0, true)
		elif f.kind == "fall":
			c.draw_circle(f.pos, f.r * k, f.color.darkened(1.0 - k))
		elif f.kind == "cone":
			_draw_cone(c, f.pos, f.dir, f.r * (1.0 - k * 0.3), f.half, Color(f.color, 0.55 * k))
		elif f.kind == "beam":
			var side: Vector2 = f.dir.orthogonal() * f.w * (0.4 + 0.6 * k)
			var tip: Vector2 = f.pos + f.dir * f.len
			c.draw_colored_polygon(PackedVector2Array([f.pos - side, tip - side * 0.5, tip + side * 0.5, f.pos + side]), Color(f.color, 0.6 * k))
			c.draw_line(f.pos, tip, Color(1, 1, 1, k), 4.0 * k + 1.0, true)
		else:
			c.draw_circle(f.pos, f.r * k, Color(f.color, k))

func _draw_aim() -> void:
	var f: Vector2 = me.facing
	# A small arrow always shows which way you are facing.
	var tip: Vector2 = me.pos + f * 58.0
	var white := Color(1, 1, 1, 0.75)
	draw_line(me.pos + f * 36.0, tip, white, 3.0, true)
	draw_line(tip, tip - f.rotated(0.55) * 13.0, white, 3.0, true)
	draw_line(tip, tip - f.rotated(-0.55) * 13.0, white, 3.0, true)


func _draw_cone(c: CanvasItem, origin: Vector2, dir: Vector2, reach: float, half: float, color: Color) -> void:
	var pts := PackedVector2Array([origin])
	for i in 13:
		pts.append(origin + dir.rotated(-half + 2.0 * half * i / 12.0) * reach)
	c.draw_colored_polygon(pts, color)
	c.draw_line(origin, pts[1], Color(color, 0.9), 2.0, true)
	c.draw_line(origin, pts[13], Color(color, 0.9), 2.0, true)


# ---------------------------------------------------------------- adventure

func _make_foe(kind: String):
	var f: Dictionary = Data.FOES[kind]
	var a := Actor.new()
	a.kind = kind
	a.title = f.name
	a.hp = f.hp
	a.speed = f.speed
	a.radius = f.r
	a.resist = f.resist
	a.attack_t = 1.0
	return a


func _make_rival(rng: RandomNumberGenerator, novice: bool = false):
	var a := Actor.new()
	a.title = "Rival"
	a.color = [Color(0.85, 0.25, 0.3), Color(0.75, 0.3, 0.75), Color(0.9, 0.45, 0.2)][rng.randi() % 3]
	if novice:
		# The first rival of a run is never your own kind, so its parts show you something new.
		var kinds: Array = pool.filter(func(el): return el != me.base)
		set_element(a, kinds[rng.randi() % kinds.size()])
		for slot in range(1, Data.SLOTS):
			a.spells[slot] = ""
		a.power = 0.7
		a.hp = 60.0
		a.skill = 0.3
		return a
	set_element(a, pool[rng.randi() % pool.size()])
	a.spells[Data.ULTIMATE] = ""
	a.power = 1.1
	a.hp = 80.0
	a.skill = 0.45
	return a


func _place_sleeper(m, pos: Vector2, aggro: float) -> void:
	m.team = 1
	if adventure:
		m.hp *= Run.foe_health(adv)
	m.max_hp = m.hp
	m.pos = pos
	m.home = pos
	m.facing = Vector2.LEFT
	m.awake = false
	m.aggro = aggro
	m.strafe = 1.0 if actors.size() % 2 == 0 else -1.0
	actors.append(m)


## Where the adventure has got to, kept in the save file.
func world_state() -> Dictionary:
	if not adv.has("world") or adv.world.is_empty():
		adv.world = {"at": Run.world_key(adv), "spot": [], "cleared": [], "chests": [], "seen": [], "fog": "", "used": [], "petals": 0, "fed": 0, "boss": false, "drops": [], "husks": []}
	adv.world.petals = int(adv.world.petals)
	return adv.world


## Builds the area you have walked into and brings your team through its edge.
func load_area(key: String, from_side: String, at: Vector2 = Vector2.INF, hurt: float = 0.0) -> void:
	var w := world_state()
	_snapshot_camps()
	if World.large(key):
		var mapped: String = w.get("fog_of", Run.world_key(adv))
		if mapped != key:
			var fogs: Dictionary = w.get("fogs", {})
			fogs[mapped] = w.fog
			w.fog = fogs.get(key, "")
			w.fogs = fogs
			w.fog_of = key
	area = key
	travel_to = ""
	link_to = {}
	w.at = key
	if not w.seen.has(key):
		w.seen.append(key)
	actors = actors.filter(func(a): return a.team == 0 and a.kind != "egg" and a.kind != "errand" and not a.has_meta("faction"))
	if factions != null:
		factions.leave()
	egg = null
	spot_left = false
	shots.clear()
	zones.clear()
	fx.clear()
	nums.clear()
	boss_ref = null
	echo_armed = false
	gust = Vector2.ZERO
	map = World.make_map(key)
	map.radius = radius
	life = Ecology.new() if Regions.wild(key) else null
	checkpoint_age = 0.0
	place = ""
	_lay_ground()
	var entry := Vector2(0, 110) if from_side == "" else World.door(from_side) - World.door(from_side).normalized() * 110.0
	if at != Vector2.INF:
		entry = at
	elif from_side == "" and World.AREAS[key].has("start"):
		entry = World.AREAS[key].start
	map.follow(entry)
	checkpoint_chunk = Maps.chunk_at(entry)
	var i := 0
	for a in actors:
		# Fallen friends get back up when you move on.
		if not a.alive:
			a.alive = true
			a.hp = a.max_hp * 0.5
		var beside := Vector2(0, (i - 1) * 60.0) if from_side in ["e", "w"] else Vector2((i - 1) * 60.0, 0)
		a.pos = map.safe_spot(entry + (Vector2.ZERO if a == me else beside * 1.2))
		a.last_pos = a.pos
		a.placed = false
		a.knock = Vector2.ZERO
		a.rush_t = 0.0
		a.casting = -1
		a.stun_t = 0.0
		a.burn_t = 0.0
		if hurt > 0.0:
			a.hp = maxf(1.0, a.hp - a.max_hp * hurt)
		if from_side != "":
			a.facing = -World.door(from_side).normalized()
			a.look = a.facing
		i += 1
	_spawn_area(key)
	drop_left = false
	cam.position = _camera_spot()
	fade = 1.0
	banner = World.AREAS[key].name
	banner_t = 2.2
	if Endgame.stone(self):
		banner = "An echo lingers here. Stand in the circle to face it again."
		banner_t = 4.0
	lava_layer.queue_redraw()
	cover_layer.queue_redraw()
	Run.save(self)


func _spawn_area(key: String) -> void:
	var def: Dictionary = World.AREAS[key]
	var w := world_state()
	# A large world wakes its camps as you come near them.
	if World.large(key):
		stir_t = 0.0
		_stir(0.0)
	else:
		for n in def.camps.size():
			_spawn_camp(n)
	if def.has("boss") and not w.get(def.get("flag", "boss"), false):
		var at := Vector2(def.boss[0], def.boss[1])
		boss_ref = _make_foe(def.boss_kind)
		_place_sleeper(boss_ref, at, 560.0)
		Bosses.begin(boss_ref, self)


## Puts a camp's sleepers on the map, unless you have already beaten it.
func _spawn_camp(n: int) -> void:
	var def: Dictionary = World.AREAS[area]
	var camp: Array = def.camps[n]
	var id := World.camp_id(area, n)
	if world_state().cleared.has(id):
		return
	if Regions.wild(area) and camp.size() > 3 and Quests.dormant(world_state(), str(camp[3])):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %d" % [id, int(adv.get("seed", 0))])
	var members: Array = []
	for kind in camp[2]:
		for k in int(camp[2][kind]):
			members.append(_make_rival(rng, kind == "novice") if kind in ["rival", "novice"] else _make_foe(kind))
	if area=="depths" and int(adv.stage)==3 and camp[2].has("trapdoor") and members.size()==1:
		members.append(_make_foe("trapdoor"))
	var roaming: bool = Regions.wild(area) and (camp.size() < 4 or camp[3] == "") and absi(hash(id)) % 3 == 0
	for member in members:
		member.wary = Regions.wild(area)
		member.roams = roaming
	if camp.size() > 3 and str(camp[3]).begins_with("rare "):
		for member in members:
			member.elite = true
			member.title = Discovery.RARES[int(str(camp[3]).get_slice(" ", 1))][1]
			member.hp *= 2.2
			member.max_hp *= 2.2
			member.speed *= 1.1
	if camp.size() > 3 and str(camp[3]).begins_with("quest "):
		var stage: Dictionary = Quests.LIST[str(camp[3]).get_slice(" ", 1)].stages[int(str(camp[3]).get_slice(" ", 2))]
		if stage.has("beast"):
			var chief = members[0]
			chief.elite = true
			chief.title = stage.beast
			chief.hp *= 2.6
			chief.max_hp *= 2.6
			chief.speed *= 1.1
	if def.get("chiefs", {}).has(n):
		var chief = members[0]
		chief.elite = true
		chief.title = def.chiefs[n][0]
		chief.hp *= def.chiefs[n][1]
		chief.max_hp *= def.chiefs[n][1]
		chief.speed *= 1.1
	if n in def.get("elites",[]):
		for leader in members:
			if Wildlife.species.has(leader.kind):
				leader.elite = true
				leader.title = "Elite " + leader.title
				leader.hp *= 1.5
				leader.speed *= 1.12
				break
	var saved: Dictionary = world_state().get("camp_hp", {}).get(id, {})
	for k in members.size():
		var fraction := float(saved.get(str(k), 1.0))
		if fraction <= 0:
			continue
		members[k].camp_slot = k
		var spot: Vector2 = Vector2(camp[0], camp[1]) + Vector2.from_angle(TAU * k / members.size()) * (20.0 + 12.0 * members.size())
		if members[k].kind=="trapdoor" and int(adv.stage)==3:
			spot += Vector2.from_angle(TAU*k/members.size())*84
		members[k].camp = id
		var lies: Vector2 = map.safe_spot(spot)
		var sight: float = def.get("aggro", 260.0 if members[k].kind == "brute" else 310.0)
		if members[k].kind == "imp" and Maps.Cinders.in_drift(map, lies):
			sight = Maps.Cinders.NEAR
			members[k].buried = true
		_place_sleeper(members[k], lies, sight)
		members[k].hp *= minf(1.0, fraction)


const CAMP_NEAR := Vector2(1150, 850)  # camps this close to you are on the map
const CAMP_FAR := Vector2(1350, 1050)  # and beyond this they are put away again
const LEASH := 900.0                   # how far foes follow you from home

var stir_t := 0.0
var place := ""
var ground_tiles := {}
var ground_anchor := Vector2i.MAX
var checkpoint_age := 0.0
var checkpoint_chunk := Vector2i.ZERO


# Sparse JSON deltas. Camps regenerate from the seed, including elite stats
# and rival kits. Index a member before skipping its defeated siblings.
## Forgets the faction bugs on the map (tests).
func fac_reset() -> void:
	if factions != null:
		factions.leave()


func _remember_member(a, w: Dictionary) -> void:
	if a.camp_slot < 0 or not World.large(area) or w.cleared.has(a.camp):
		return
	var slot := str(a.camp_slot)
	if a.hp >= a.max_hp:
		if w.get("camp_hp", {}).has(a.camp):
			w.camp_hp[a.camp].erase(slot)
			if w.camp_hp[a.camp].is_empty():
				w.camp_hp.erase(a.camp)
		return
	if not w.has("camp_hp"):
		w.camp_hp = {}
	if not w.camp_hp.has(a.camp):
		w.camp_hp[a.camp] = {}
	w.camp_hp[a.camp][slot] = clampf(a.hp / a.max_hp, 0, 1)


func _snapshot_camps() -> void:
	if net == "client" or area == "" or not World.large(area) or adv.get("world", {}).get("at", "") != area:
		return
	for a in actors:
		if a.camp_slot >= 0:
			_remember_member(a, adv.world)
	if me == host_me and me.alive:
		adv.world.spot = [me.pos.x, me.pos.y]
		adv.world.heading = me.facing.angle()


func _within(points: Array, p: Vector2, reach: Vector2) -> bool:
	for center in points:
		var d: Vector2 = (center - p).abs()
		if d.x <= reach.x and d.y <= reach.y:
			return true
	return false


func _stir(delta: float) -> void:
	if not World.large(area):
		return
	var points := []
	for player in _party():
		if player.alive:
			points.append(player.pos)
	if points.is_empty():
		points.append(me.pos)
	map.follow_many(points)
	_stream_ground()
	checkpoint_age += delta
	stir_t -= delta
	if stir_t > 0.0:
		return
	stir_t = 0.25
	var w := world_state()
	var def: Dictionary = World.AREAS[area]
	var about := {}
	for a in actors:
		if a.team == 1 and a.alive and a.camp_slot >= 0:
			if not about.has(a.camp):
				about[a.camp] = []
			about[a.camp].append(a)
			if a.awake and a.pos.distance_to(a.home) > LEASH:
				a.awake = false
				a.going_home = true
	# Check active camps separately: teleporting can leave a camp entirely
	# outside the new neighborhood. Keep pursuers until they leave every player.
	var retiring := {}
	for id in about:
		var camp: Array = def.camps[int(id.get_slice("#", 1))]
		if _within(points, Vector2(camp[0], camp[1]), CAMP_FAR):
			continue
		if about[id].any(func(a): return _within(points, a.pos, CAMP_NEAR)):
			continue
		for a in about[id]:
			# Leaving a camp gives survivors time to recover, as before.
			# Defeated slots stay empty even when the rest of the group returns.
			a.hp = a.max_hp
			_remember_member(a, w)
		retiring[id] = true
	actors = actors.filter(func(a):
		if a.team == 0:
			return not a.has_meta("faction") or (a.alive and _within(points, a.pos, CAMP_FAR))
		if not a.alive:
			return false
		return not retiring.has(a.camp) if a.camp != "" else _within(points, a.pos, CAMP_FAR))
	for n in map.nearby_camps:
		var id := World.camp_id(area, n)
		var camp: Array = def.camps[n]
		if not about.has(id) and _within(points, Vector2(camp[0],camp[1]), CAMP_NEAR):
			_spawn_camp(n)
	w.spot = [me.pos.x, me.pos.y]
	for point in points:
		_clear_fog(w, point)
	var site: Dictionary = World.site_at(area, me.pos)
	place = site.get("name", Regions.DISTRICTS[Regions.district(area, me.pos)] if Regions.wild(area) else "")
	if not site.is_empty() and not w.seen.has(site.id):
		w.seen.append(site.id)
		if banner != Maps.Tide.WARNING or banner_t <= 0.0:
			banner = site.name
			banner_t = 2.2
	var chunk := Maps.chunk_at(me.pos)
	if me.alive and (checkpoint_age >= 12.0 or (chunk != checkpoint_chunk and checkpoint_age >= 2.0)):
		checkpoint_age = 0.0
		checkpoint_chunk = chunk
		Run.save(self)


## The map uncovers as you go: one character a square, a 1 where you have been near.
func _clear_fog(w: Dictionary, point: Vector2) -> void:
	var size: Vector2i = World.fog_size(area)
	if w.fog.length() != size.x * size.y:
		w.fog = "0".repeat(size.x * size.y)
	var half: Vector2 = World.half(area)
	var fog: String = w.fog
	var center := Vector2i(((point + half) / World.FOG).floor())
	for y in range(maxi(0,center.y-2), mini(size.y,center.y+3)):
		for x in range(maxi(0,center.x-3), mini(size.x,center.x+4)):
			var off: Vector2 = ((Vector2(x, y) + Vector2(0.5, 0.5)) * World.FOG - half - point).abs()
			if off.x < 640.0 and off.y < 440.0 and fog[y * size.x + x] == "0":
				fog[y * size.x + x] = "1"
	w.fog = fog


## A large world's grass and trees are painted in tiles, so only those on screen cost anything.
func _lay_ground() -> void:
	for tile in ground_tiles.values():
		tile.queue_free()
	ground_tiles.clear()
	ground_anchor = Vector2i.MAX


# Only the local camera needs drawing layers, even on a split-party host.
func _stream_ground() -> void:
	var anchor := Vector2i((me.pos / 150.0).floor())
	if ground_anchor == anchor:
		return
	ground_anchor = anchor
	var center := Vector2(anchor) * 150 + Vector2(75,75)
	var half: Vector2 = World.half(area)
	var bounds := Rect2(-half, half * 2)
	var wanted := {}
	for key in Maps.chunks_in(Rect2(center - Vector2(1420,1420), Vector2(2840,2840))):
		var tile_box := Rect2(Vector2(key) * Maps.CHUNK, Maps.CHUNK)
		if not bounds.intersects(tile_box):
			continue
		wanted[key] = true
		if not ground_tiles.has(key):
			var tile := Layer.new()
			tile.painter = World.draw_tile.bind(area, tile_box)
			lava_layer.add_child(tile)
			ground_tiles[key] = tile
	for key in ground_tiles.keys():
		if not wanted.has(key):
			ground_tiles[key].queue_free()
			ground_tiles.erase(key)


func _keep_in_area(a) -> void:
	var room: Vector2 = World.half(area) - Vector2(a.radius, a.radius) * 0.8
	if adventure and a.team == 0 and a.kind == "wizard" and (a == me or a.control == "net"):
		var def: Dictionary = World.AREAS[area]
		for side in def.exits:
			var out := Vector2(World.SIDES[side])
			var across: float = absf(a.pos.dot(out.orthogonal()))
			if a.pos.dot(out) > World.door(side).dot(out) - a.radius and across <= World.DOOR:
				# In a boss fight you may walk out, but a blow cannot throw you out.
				if boss_ref != null and boss_ref.alive and boss_ref.awake and (a.knock.length() > 60.0 or a.move.dot(out) < 0.4):
					continue
				if _gathered(a):
					travel_to = side
		for link in def.get("links", []):
			if link.box.has_point(a.pos) and a.alive:
				if link.has("flag") and not world_state().get(link.flag, false):
					if banner_t <= 0.0:
						banner = link.shut
						banner_t = 2.5
					continue
				if (link.has("flags") and not link.flags.all(func(f): return world_state().get(f, false))) or (link.has("chests") and not link.chests.all(func(id): return id in world_state().chests)):
					if banner_t <= 0.0:
						banner = link.shut
						banner_t = 2.5
					continue
				if goal_count() < int(link.get("petals", 0)):
					if banner_t <= 0.0:
						banner = "Shut tight. It opens with %d %s (you have %d)." % [link.petals, World.GOAL[goal_key()][0] + ("" if goal_key() == "woodland" else "s"), goal_count()]
						banner_t = 2.0
					continue
				if _gathered(a):
					link_to = link
	a.pos = a.pos.clamp(-room, room)


## Who a computer player is trying to reach: a waking foe near by, or else (for your allies) you.
## A foe that has lost sight of you makes for where it last saw you.
func _goal_of(a):
	var foe = Brain.nearest_foe(a, self)
	if not adventure or a == me:
		return foe
	if foe != null and foe.awake and a.pos.distance_to(foe.pos) < 520.0:
		return foe
	if a.team == 0:
		return me
	return {"pos": Brain.search_spot(a)} if foe == null else null


func _camera_spot() -> Vector2:
	var half: Vector2 = get_viewport_rect().size / 2.0
	var room: Vector2 = (World.half(area) + Vector2(90, 90) - half).max(Vector2.ZERO)
	return me.pos.clamp(-room, room)


func _open_chest() -> void:
	for p in _party():
		_as(p, _open_chest_one)


func _open_chest_one() -> void:
	if not me.alive:
		return
	for chest in World.chests(area):
		if me.pos.distance_to(chest.at) <= 46.0 and absf(me.level - map.height(chest.at)) <= 0.5:
			_open(chest)


func _open(chest: Dictionary) -> void:
	var w := world_state()
	if w.chests.has(chest.id):
		return
	if World.guards(area, chest).any(func(id): return not w.cleared.has(id)):
		if banner_t <= 0.0:
			banner = "Something still stirs under the ash." if actors.any(func(a): return a.alive and a.buried) else "Beat the guards to open it."
			banner_t = 1.5
		return
	w.chests.append(chest.id)
	if area == "cellar" and Legacy.wilds(adv):
		Endgame.grant(self, Endgame.CELLAR_PRIZE)
		return
	if chest.major and chest.get("guarded",false) and randf()<0.10:
		_award_party("Rare chest")
	Game.sfx("win", me.pos)
	match chest.gives:
		"part":
			banner = "Someone's shed parts!"
			Run.drop(self, chest.at, "")
		"shell":
			for p in _party():
				_as(p, func(): adv.shells = int(adv.shells) + 1)
			banner = "A spare shell!"
		"amber":
			banner = "A hoard of amber!"
			w.amber = int(w.get("amber", 0)) + 40
		"xp":
			banner = "A cache of experience!"
			_add_xp(30)
	banner_t = 3.0
	if chest.major:
		_win_petal()
	for a in actors:
		if a.team == 0 and a.alive:
			heal(a, a.max_hp * 0.4)
	Run.save(self)


func _win_petal() -> void:
	var w := world_state()
	var count := goal_count() + 1
	w[Regions.LANDS[goal_key()].count if goal_key() in ["woodland", "marsh"] else "petals"] = count
	if count == World.PETALS_NEEDED:
		banner = "The third %s! %s is open." % World.GOAL[goal_key()]
	elif count < World.PETALS_NEEDED:
		banner += "  And %s %s (%d of %d)." % ["an" if World.GOAL[goal_key()][0][0] in "aeiou" else "a", World.GOAL[goal_key()][0], count, World.PETALS_NEEDED]
	banner_t = 3.0


func use_spot(spot: Dictionary) -> void:
	world_state().used.append(spot.id)
	Run.save(self)


const SPOT_REACH := {"shrine":66.0, "well": 50.0, "husk": 80.0, "egg": 62.0, "snail": 80.0, "stone": 70.0, "flower": 150.0, "pylons": 90.0, "cocoon": 70.0}


## Walking up to a site's well, husk, egg, snail or stone. Each works once.
func _visit() -> void:
	for p in _party():
		_as(p, _visit_one)


func _award_party(source: String) -> void:
	for player in _party():
		# This may run inside a visit as a guest. Never nest world swaps here.
		Run.award(player.run,source)


func _visit_one() -> void:
	if not me.alive or end_t >= 0.0 or egg != null or (overlay != "" and me == host_me):
		return
	var pending: Array = adv.get("prizes",[])
	if not pending.is_empty() and not prompts.has(me.net_peer) and Run.calm(self) and not Twist.eligible(adv).is_empty():
		if autoplay:
			Run.choose(self,Twist.offers(adv).pick_random(),false)
		elif me==host_me:
			_open_overlay("twist")
		else:
			_remote_cocoon(false)
		return
	var at: Dictionary = {}
	var silk := _cocoon_at()
	if silk != Vector2.INF and me.pos.distance_to(silk) < SPOT_REACH.cocoon:
		at = {"id": "cocoon", "kind": "cocoon", "at": silk}
	for spot in World.AREAS[area].get("spots", []):
		if me.pos.distance_to(spot.at) < SPOT_REACH[spot.kind] and not world_state().used.has(spot.id):
			at = spot
	if at.is_empty():
		spot_left = false
		return
	if spot_left:
		return
	match at.kind:
		"shrine":
			_award_party("Shrine of Metamorphosis")
			use_spot(at)
			banner = "Twist earned. Choose when safe."
			banner_t = 2.5
		"well":
			if me.hp > me.max_hp - 1.0:
				if banner_t <= 0.0:
					banner = "Nectar. Come back when you are hurt."
					banner_t = 1.5
				return
			heal(me, me.max_hp)
			_ring(at.at, 80.0, Color(1.0, 0.8, 0.4))
			banner = "The nectar heals you."
			banner_t = 2.5
			Game.sfx("win", me.pos)
			use_spot(at)
		"husk":
			_search_husk(at)
		"egg":
			_start_egg(at)
		"flower":
			spot_left = true  # say it once each time you walk up
			banner = "The great flower is hungry. Let the plants eat your foes (%d of %d)." % [int(world_state().fed), World.MEALS]
			banner_t = 4.0
		"pylons":
			spot_left = true
			banner = "They play a tune. Touch the pylons in the order they flash."
			banner_t = 4.0
		"cocoon":
			if me != host_me:
				_remote_cocoon()  # a friend chooses their own twist
			elif autoplay:
				var choices := Twist.offers(adv,true)
				var pick: Array = [-1,""] if choices.is_empty() else choices.pick_random()
				Run.emerge(self,int(pick[0]),pick[1])
			else:
				_open_overlay("cocoon")
				for f in friends.values():
					if f.alive:
						_as(f, _remote_cocoon)  # the silk closes round everyone
		"snail", "stone":
			if autoplay:
				return
			if me != host_me:
				_remote_spot(at)
				return
			if not Run.calm(self):
				if banner_t <= 0.0:
					banner = "Not with a fight going on."
					banner_t = 1.5
				return
			spot_ref = at
			_open_overlay(at.kind)


## Which world's great sites you are working on: a Great Wilds region has its own.
func goal_key() -> String:
	var land := Regions.of(area)
	return land if land != "" and land != "first_meadow" else Run.world_key(adv)


func goal_count() -> int:
	var w := world_state()
	var land := goal_key()
	return int(w.get(Regions.LANDS[land].count, 0)) if land in ["woodland", "marsh"] else int(w.petals)


## A great boss of the Great Wilds has fallen. The expedition carries on.
func _wild_victory() -> void:
	var first_region := area == "den"
	banner = {"den": "The thorns part in the east. A pass to the Ancient Woodland!", "rotheart": "Old Thousandfoot is still. The Woodland breathes again!",
		"drownedmoon": "The false moon gutters out. The fen is dark and quiet.", "hollowcrown": "The Hollow Matriarch is dead. The bloom will hold!"}.get(area, "A great foe has fallen.")
	if area in ["den", "rotheart", "drownedmoon"] and Endgame.open(world_state()):
		banner = "All three regions are free. The withered stair in the Midnight Fen is open!"
	banner_t = 6.0
	Game.sfx("win", me.pos)
	reward(120 if first_region else (500 if area == "hollowcrown" else 220), 3)
	if area == "hollowcrown":
		Endgame.grant(self, Endgame.CROWN_PRIZE)
	reward_twist()
	for p in party():
		if p.alive:
			heal(p, p.max_hp)
	Run.save(self)


## Where the cocoon stands once the boss of any world but the last has fallen.
func _cocoon_at() -> Vector2:
	if leaving or not World.AREAS[area].has("cocoon") or not world_state().boss or Run.last_world(adv):
		return Vector2.INF
	return World.AREAS[area].cocoon


## Out of the cocoon and into the next world, whole again.
func _next_world() -> void:
	leaving = false
	for id in prompts.keys():
		if prompts[id].kind in ["snail", "stone", "stone2", "cocoon","twist"]:
			prompts.erase(id)
			online.send_prompt(id, {"kind": "close"})
	travel(Run.world_key(adv), func():
		load_area(Run.world_key(adv), "")
		me.hp = me.max_hp
		me.reborn_t = 1.5
		banner_t = 4.0
		Run.save(self))


## What is in an old husk was settled when the run began.
static func husk_holds(spot_id: String, run_seed: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("husk %s %d" % [spot_id, run_seed])
	var roll := rng.randf()
	return "shell" if roll < 0.15 else ("ticks" if roll < 0.55 else ("jelly" if roll < 0.65 else "xp"))


func _search_husk(spot: Dictionary) -> void:
	use_spot(spot)
	banner_t = 2.5
	match husk_holds(spot.id, int(adv.seed)):
		"shell":
			adv.shells = int(adv.shells) + 1
			banner = "A spare shell that still fits!"
			Game.sfx("win", me.pos)
		"jelly":
			adv.jelly = int(adv.jelly) + 1
			banner = "Royal Jelly! Reroll a molt or a twist."
			Game.sfx("win", me.pos)
			Run.save(self)
		"ticks":
			banner = "Something still lives in it!"
			Game.sfx("boom", me.pos)
			shake = 8.0
			for foe in _ambush({"imp": 4}, spot.at, 85.0):
				foe.attack_t = 1.2  # a moment to see them
		_:
			banner = "Something good left inside."
			Game.sfx("win", me.pos)
			_add_xp(25)


## Wide-awake foes round a point, belonging to no camp.
func _ambush(kinds: Dictionary, at: Vector2, reach: float) -> Array:
	var out: Array = []
	for kind in kinds:
		for k in int(kinds[kind]):
			out.append(_make_foe(kind))
	var turn := randf() * TAU
	for k in out.size():
		_place_sleeper(out[k], map.safe_spot(at + Vector2.from_angle(turn + TAU * k / out.size()) * reach), 310.0)
		out[k].home = at
		out[k].awake = true
		_ring(out[k].pos, 26.0, Color(0.9, 0.5, 0.3))
	return out


const MOUND_LIMIT := 4  # ticks from a mound that can be about at once

## A mound sends out another tick.
func breed(mound) -> void:
	if actors.filter(func(a): return a.bred and a.alive).size() >= MOUND_LIMIT:
		return
	var tick = _make_foe("imp")
	_place_sleeper(tick, map.safe_spot(mound.pos + (me.pos - mound.pos).normalized() * 62.0), 310.0)
	tick.home = mound.pos
	tick.awake = true
	tick.bred = true
	_ring(tick.pos, 22.0, Color(0.8, 0.5, 0.3))


# ---------------------------------------------------------------- the hungry garden

const SCENT_FROM := 400.0   # how far out the foes it draws come from
var scent_t := 0.0


func _great_flower() -> Dictionary:
	for spot in World.AREAS[area].get("spots", []):
		if spot.kind == "flower" and not world_state().used.has(spot.id):
			return spot
	return {}


## With nobody left to feed it, the flower's scent draws more ticks while you stand near it,
## so beating the garden's bugs yourself never shuts you out. They are worth no XP.
func _scent(delta: float) -> void:
	var flower := _great_flower()
	if flower.is_empty() or not me.alive or me.pos.distance_to(flower.at) > 420.0 or actors.any(func(a): return a.team == 1 and a.alive and a.pos.distance_to(flower.at) < 750.0):
		scent_t = 3.0
		return
	scent_t -= delta
	if scent_t > 0.0:
		return
	for tick in _ambush({"imp": 2}, flower.at, SCENT_FROM):
		tick.bred = true
	if banner_t <= 0.0:
		banner = "The scent draws more of them."
		banner_t = 2.0


## A plant has eaten a foe.
func _feed(a) -> void:
	var flower := _great_flower()
	if flower.is_empty() or a.pos.distance_to(flower.at) > 900.0:
		return
	var w := world_state()
	w.fed = int(w.fed) + 1
	for i in 10:
		fx.append({"kind": "spark", "pos": a.pos.lerp(flower.at, i / 9.0), "t": 0.3 + i * 0.05, "max": 0.8, "color": Color(1.0, 0.6, 0.8), "r": 6.0})
	_ring(flower.at, 130.0, Color(1.0, 0.6, 0.8))
	if int(w.fed) < World.MEALS:
		banner = "The great flower feeds (%d of %d)." % [int(w.fed), World.MEALS]
		banner_t = 2.2
		Run.save(self)
		return
	banner = "The great flower opens!"
	use_spot(flower)
	Game.sfx("win", me.pos)
	Run.drop(self, flower.at + Vector2(0, 150), "")
	_win_petal()
	Run.save(self)


const WAVES := [{"imp": 3}, {"imp": 2, "spitter": 1}, {"imp": 2, "brute": 1}]
const WAVE_FROM := 360.0   # how far out they come from
const EGG_LEAVE := 800.0   # go further than this and the egg settles down again

var egg = null             # the egg while it is being fought over
var egg_spot: Dictionary = {}
var wave := 0
var wave_t := 0.0
var wave_foes: Array = []


func _start_egg(spot: Dictionary) -> void:
	egg_spot = spot
	egg = _make_foe("egg")
	egg.title = "Egg"
	egg.color = Color(1.0, 0.75, 0.85)
	_place_sleeper(egg, spot.at, 0.0)
	egg.team = 0
	egg.awake = true
	wave = 0
	wave_t = 2.5
	wave_foes = []
	banner = "The egg stirs. Others smell it. Guard it!"
	banner_t = 3.0
	Game.sfx("boom", me.pos)


## The fight over the egg: three waves, then it hatches. They go for whichever of you is nearer.
func _guard_egg(delta: float) -> void:
	if egg == null:
		return
	egg.pos = egg_spot.at
	egg.knock = Vector2.ZERO
	if not egg.alive:
		banner = "The egg is broken."
		banner_t = 2.5
		use_spot(egg_spot)
		_end_egg()
		return
	if me.pos.distance_to(egg_spot.at) > EGG_LEAVE:
		# You can come back and try again from the start.
		actors = actors.filter(func(a): return not a in wave_foes)
		banner = "The egg goes quiet again."
		banner_t = 2.0
		_end_egg()
		return
	wave_t -= delta
	if wave_foes.any(func(a): return a.alive) or wave_t > 0.0:
		return
	if wave < WAVES.size():
		wave_foes = _ambush(WAVES[wave], egg_spot.at, WAVE_FROM)
		wave += 1
		wave_t = 2.0
		banner = "Wave %d of %d" % [wave, WAVES.size()]
		banner_t = 1.8
		return
	banner = "It hatches! It leaves you a gift."
	use_spot(egg_spot)
	_ring(egg_spot.at, 120.0, Color(1.0, 0.7, 0.85))
	Game.sfx("win", me.pos)
	var at: Vector2 = egg_spot.at
	_end_egg()
	Run.drop(self, at + Vector2(0, 160), "")
	_win_petal()
	Run.save(self)


func _end_egg() -> void:
	actors.erase(egg)
	egg = null
	wave_foes = []


## Wake a monster and its neighbours.
func wake(a) -> void:
	a.awake = true
	a.going_home = false
	a.seen = Vector2.INF
	for o in actors:
		if o.alive and o.team == a.team and not o.awake and o.pos.distance_to(a.pos) < 260.0:
			o.awake = true
			o.going_home = false
			o.seen = Vector2.INF


## Curl up and molt, if your shell is ready and nothing is after you.
func try_molt() -> void:
	if net == "client" and adventure:
		if me.alive and net_prompt_layer == null and net_mine.get("molt", false):
			online.send_act("molt")
		return
	if not adventure or paused or not me.alive or end_t >= 0.0 or not Run.can_molt(adv):
		return
	if not Run.calm(self):
		banner = "Too close to a fight to molt."
		banner_t = 1.8
		return
	_open_overlay("molt")


func _open_overlay(kind: String) -> void:
	if me != host_me:
		_remote_overlay(kind)
		return
	overlay = kind
	if paused:
		open_menu()
	else:
		toggle_pause()


## The layout of where you are.
func area_def() -> Dictionary:
	return World.AREAS[area]


## Whether there are things to discover here (the Great Wilds).
func land_finds() -> bool:
	return adventure and Regions.wild(area) and World.AREAS[area].has("finds")


func open_world_map() -> void:
	if not land_finds() or (paused and overlay != "") or end_t >= 0.0:
		return
	overlay = "map"
	if paused:
		open_menu()
	else:
		toggle_pause()


func open_talk(village: Dictionary, one: Dictionary) -> void:
	if paused or end_t >= 0.0:
		return
	town_left = true
	talk_ref = one
	overlay = "talk"
	toggle_pause()


func open_journal() -> void:
	if not (adventure and Legacy.wilds(adv)) or end_t >= 0.0 or (paused and overlay not in ["", "map"]):
		return
	overlay = "journal"
	if paused:
		open_menu()
	else:
		toggle_pause()


## Marks a village as visited, which makes it somewhere you can travel back to.
func note_visit(id: String, title: String) -> void:
	var w := world_state()
	if not w.has("found"):
		w.found = []
	if not w.found.has(id):
		w.found.append(id)
		banner = "%s. You can travel here from the map." % title
		banner_t = 3.0
		Run.save(self)


## Heals everyone on your side by a share of their health, and gets the fallen up.
func mend(share: float) -> void:
	for a in actors:
		if a.team == 0 and a.kind == "wizard":
			if not a.alive:
				a.alive = true
				a.hp = 1.0
			heal(a, a.max_hp * share)
	Game.sfx("win", me.pos)


func reward_twist() -> void:
	_award_party("Village merchant")


## Uncovers the whole of one district on the map.
func chart(district: int) -> void:
	var w := world_state()
	var size: Vector2i = World.fog_size(area)
	if w.fog.length() != size.x * size.y:
		w.fog = "0".repeat(size.x * size.y)
	var half: Vector2 = World.half(area)
	var fog: String = w.fog
	for y in size.y:
		for x in size.x:
			if Regions.district(area, (Vector2(x, y) + Vector2(0.5, 0.5)) * World.FOG - half) == district:
				fog[y * size.x + x] = "1"
	w.fog = fog


## Takes the whole party somewhere far off in this area: a burrow, or travel from the map.
func move_party(to: Vector2) -> void:
	_snapshot_camps()
	map.follow(to)
	var i := 0
	for a in actors:
		if a.team != 0 or a.kind == "errand" or a.has_meta("faction") or not a.alive:
			continue
		var beside := Vector2.ZERO if a == me else Vector2((i % 2) * 120.0 - 60.0, 50.0)
		a.pos = map.safe_spot(to + beside)
		a.last_pos = a.pos
		a.placed = false
		a.knock = Vector2.ZERO
		a.rush_t = 0.0
		i += 1
	shots.clear()
	zones.clear()
	cam.position = _camera_spot()
	fade = 1.0
	burrow_used = true
	Quests.bring(world_state(), to)
	stir_t = 0.0
	_stir(0.3)
	Run.save(self)


## Experience and royal jelly for the whole party.
func reward(xp: int, jelly: int) -> void:
	if xp > 0:
		_add_xp(xp)
	if jelly > 0:
		for p in _party():
			_as(p, func(): adv.jelly = int(adv.jelly) + jelly)
	Game.sfx("win", me.pos)


func hud_draw_petal(c: CanvasItem, p: Vector2, color: Color) -> void:
	for i in 5:
		World._blob(c, p + Vector2.from_angle(TAU * i / 5.0 - PI / 2.0) * 4.5, 4.0, Color(0.1, 0.05, 0.08, color.a))
	for i in 5:
		World._blob(c, p + Vector2.from_angle(TAU * i / 5.0 - PI / 2.0) * 4.5, 2.8, color)


## Standing on parts opens the choice; after turning them down you have to step away first.
func _look_at_parts() -> void:
	for p in _party():
		_as(p, _look_at_parts_one)


func _look_at_parts_one() -> void:
	var d = Run.drop_at(self) if me.alive and end_t < 0.0 else null
	if d == null:
		drop_left = false
		return
	if drop_left or travel_to != "":
		return
	# Something you have attached since may have filled a slot on offer.
	d.opts = Run.roll(adv, d.kind, d.opts)
	if d.opts.is_empty():
		world_state().drops.erase(d)
		say(me.pos, "A rich meal", Color(1.0, 0.85, 0.5))
		_add_xp(Run.MEAL)
	elif autoplay:
		Run.take(self, d, randi() % d.opts.size())
	else:
		drop_ref = d
		_open_overlay("parts")


func _add_xp(amount: int) -> void:
	for p in _party():
		_as(p, _gain_xp.bind(amount))


func _gain_xp(amount: int) -> void:
	if adv.is_empty():
		return
	adv.xp = int(adv.xp) + amount
	nums.append({"pos": me.pos + Vector2(0, -56), "text": "+%d xp" % amount, "t": 0.8, "color": Color(0.6, 0.85, 1.0)})
	while int(adv.xp) >= Run.need(adv):
		adv.xp = int(adv.xp) - Run.need(adv)
		adv.level = int(adv.level) + 1
		adv.points = int(adv.points) + 1
		if me == host_me:
			level_pending = true
		else:
			say(me.pos, "Your shell is cracking! (R to molt)", Color(1.0, 0.8, 0.4))
		Game.sfx("win", me.pos)
	Run.save(self)


func _adventure_menu(v: VBoxContainer) -> void:
	v.custom_minimum_size.x = 860
	v.add_theme_constant_override("separation", 8)
	v.add_child(UI.label("Adventure: instar %d" % Run.instar(adv), 44, Color(1.0, 0.62, 0.25), true))
	v.add_child(UI.label("Next molt %d / %d    Spare shells: %d    Royal jelly: %d" % [int(adv.xp), Run.need(adv), int(adv.shells), int(adv.jelly)], 24, Color(0.6, 0.85, 1.0), true))
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 16)
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(both)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 5)
	list.custom_minimum_size.x = 440
	both.add_child(list)
	# The ability under the cursor (or focus) is explained on the right: its description and a demonstration.
	var detail := PanelContainer.new()
	detail.custom_minimum_size = Vector2(460, 0)
	both.add_child(detail)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	detail.add_child(inner)
	var d_name := UI.label("", 28, Color.WHITE, true)
	inner.add_child(d_name)
	var demo := Control.new()
	demo.set_script(preload("res://abilitydemo.gd"))
	var details := ScrollContainer.new()
	details.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var d_desc := UI.label("", 20, Color(0.85, 0.8, 0.8), true)
	d_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_desc.custom_minimum_size.x = 360
	var show_slot := func(slot: int) -> void:
		details.scroll_vertical = 0
		var id: String = me.spells[slot]
		var part: String = Growth.PARTS[slot]
		var molts := Growth.count(me, part)
		var body := ""
		if molts > 0:
			body = "\n\n%s, grown %d: %s %s.%s" % [Data.PART_NAMES[slot].capitalize(), molts, Growth.INFO[part][0].to_lower(), Growth.percent(part, molts), " " + Growth.MORE[part] if molts >= Growth.TRAIT else ""]
		demo.visible = id != ""
		if id == "":
			d_name.text = Data.SLOT_NAMES[slot]
			d_name.add_theme_color_override("font_color", Color(0.8, 0.75, 0.75))
			d_desc.text = "Nothing here yet. Beat rival bugs to win parts." + (" Your second world always has an ultimate." if slot == Data.ULTIMATE else "") + body
			return
		d_name.text = Data.ABILITIES[id].name
		d_name.add_theme_color_override("font_color", Data.element_color(Data.ABILITIES[id].el) if Data.ABILITIES[id].el != "" else Color(0.8, 0.95, 1.0))
		d_desc.text = Data.ABILITIES[id].desc
		if me.twists[slot] != "":
			d_desc.text += "\n%s: %s" % ["Twists", Twist.summary(me.twists[slot])]
		d_desc.text += body
		demo.setup(id, Bugs.build(me.spells, me.base))
		demo.time = 0.0
	inner.add_child(demo)
	inner.add_child(details)
	details.add_child(d_desc)
	# All seven slots, filled or not.
	for slot in Data.SLOTS:
		var id: String = me.spells[slot]
		var text := "%s: empty" % Data.SLOT_NAMES[slot]
		var tint := Color(0.6, 0.56, 0.56)
		if id != "":
			var lv := int(adv.levels[0][slot])
			text = "%s: %s%s%s" % [Data.SLOT_NAMES[slot], "" if me.twists[slot] == "" else "%d× " % Twist.stack(me.twists[slot]).size(), Data.ABILITIES[id].name, " +" if lv >= Run.UPGRADED_LEVEL else ""]
			tint = Data.element_color(Data.ABILITIES[id].el) if Data.ABILITIES[id].el != "" else Color(0.8, 0.95, 1.0)
		if Growth.count(me, Growth.PARTS[slot]) > 0:
			text += "   (grown %d)" % Growth.count(me, Growth.PARTS[slot])
		var b := UI.button(text, func(): pass, 46)
		b.add_theme_font_size_override("font_size", 22)
		b.add_theme_color_override("font_color", tint)
		b.focus_mode = Control.FOCUS_ALL
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(show_slot.bind(slot))
		b.focus_entered.connect(show_slot.bind(slot))
		b.mouse_entered.connect(b.grab_focus)
		list.add_child(b)
	show_slot.call(Data.PRIMARY)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var resume := UI.button("Resume", toggle_pause, 64)
	resume.set_meta("default_focus", true)
	row.add_child(resume)
	if Run.can_molt(adv):
		var molt := UI.button("Molt" if Run.calm(self) else "Molt (foes near)", _open_overlay.bind("molt"), 64)
		molt.disabled = not Run.calm(self)
		row.add_child(molt)
	row.add_child(UI.button("Save and Leave", func():
		Run.save(self)
		finished.emit("quit"), 64))
	for b in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 26)


# ---------------------------------------------------------------- practice range

## The test ground: a ridge, a hill and a hollow, with a dummy placed to show each, and a kit to try on them.
func practice_hills(on: bool) -> void:
	practice_reset()
	radius = Terrain.RADIUS if on else START_RADIUS
	_load_map("")
	map.hills = on
	var spots: Array = Terrain.DUMMIES if on else [Vector2(130, 0), Vector2(230, -120), Vector2(230, 120)]
	actors = actors.filter(func(a): return a.kind != "dummy")
	_spawn_dummies(spots)
	me.pos = Terrain.START if on else Vector2(-150, 0)
	me.facing = Vector2.UP if on else Vector2.RIGHT
	if on:
		for pick in [[Data.PRIMARY, "stinger_dart"], [1, "dung_roller"], [3, "pounce"], [4, "toxic_cloud"], [5, "tidal_surge"]]:
			practice_equip(pick[0], pick[1])
	cam.position = me.pos if on else Vector2.ZERO


func _spawn_dummies(spots: Array = [Vector2(130, 0), Vector2(230, -120), Vector2(230, 120)]) -> void:
	for spot in spots:
		var f: Dictionary = Data.FOES.dummy
		var a := Actor.new()
		a.kind = "dummy"
		a.title = f.name
		a.team = 1
		a.hp = f.hp
		a.max_hp = f.hp
		a.speed = 0.0
		a.radius = f.r
		a.pos = spot
		a.home = spot
		a.facing = Vector2.LEFT
		actors.append(a)


## Dummies heal and drift home a moment after the last hit, so every test starts from the same place.
func _practice_upkeep(delta: float) -> void:
	me.hp = me.max_hp
	if no_cooldowns:
		for i in Data.SLOTS:
			me.cds[i] = 0.0
	for a in actors:
		if a.kind != "dummy":
			continue
		a.since_hit += delta
		if not a.alive:
			if a.since_hit > 1.5:
				a.alive = true
				a.hp = a.max_hp
				a.pos = a.home
				a.knock = Vector2.ZERO
				_ring(a.pos, 30.0, Color(1, 1, 1))
		elif a.since_hit > 2.5:
			a.hp = a.max_hp
			a.pos = a.pos.move_toward(a.home, 300.0 * delta)


func practice_reset() -> void:
	actors = actors.filter(func(a): return a.team == 0 or a.kind == "dummy")
	zones.clear()
	shots.clear()
	for a in actors:
		if a.kind == "dummy":
			a.alive = true
			a.hp = a.max_hp
			a.pos = a.home
			a.knock = Vector2.ZERO
			a.burn_t = 0.0
			a.slow_t = 0.0
		for i in Data.SLOTS:
			a.cds[i] = 0.0
		a.shield_t = 0.0
		a.swarm_t = 0.0
		a.venom = 0.0
		a.venom_t = 0.0
		a.dodge_t = 0.0
		a.cloak_t = 0.0
		a.shield_snare = 0.0
		a.counter_wind = 0.0
		a.counter_hold = 0.0
		a.counter_used = false
		a.root_t = 0.0
		a.ring_t = 0.0
		a.ring = []
		a.marked_t = 0.0
		a.shield_hp = 0.0
		a.aura_t = 0.0
		a.field_t = 0.0
	me.pos = map.safe_spot(Vector2(-150, 0) if map.spawns.is_empty() else map.spawns[0])
	me.knock = Vector2.ZERO
	me.rush_t = 0.0
	me.casting = -1
	me.stun_t = 0.0
	me.haste_t = 0.0
	map.fruits.clear()


## Steps through the maps, with the plain platform as one of them.
func practice_map(step: int) -> void:
	var list: Array = [""] + Maps.ids()
	if map.hills:
		practice_hills(false)
	practice_reset()
	_load_map(list[posmod(list.find(map_id) + step, list.size())])
	me.pos = map.safe_spot(Vector2(-150, 0) if map.spawns.is_empty() else map.spawns[0])


func practice_element(element: String) -> void:
	set_element(me, element)
	me.base = element
	apply_stats(me)
	for i in Data.SLOTS:
		me.cds[i] = 0.0
	Game.sfx("pick")


## Swap one slot to another element's version.
func practice_set_level(level: int) -> void:
	practice_level = level
	for i in Data.SLOTS:
		me.levels[i] = level
	Game.sfx("pick")


func practice_equip(slot: int, id: String) -> void:
	me.spells[slot] = id
	me.cds[slot] = 0.0
	apply_stats(me)
	if slot == Data.PRIMARY:
		me.element = Data.ABILITIES[id].el
	Game.sfx("pick")


func practice_spawn(kind: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var list: Array = []
	if kind == "imps":
		for i in 3:
			var f: Dictionary = Data.FOES.imp
			var a := Actor.new()
			a.kind = "imp"
			a.title = f.name
			a.hp = f.hp
			a.speed = f.speed
			a.radius = f.r
			a.attack_t = 1.0
			a.pos = Vector2(250, (i - 1) * 90)
			list.append(a)
	else:
		var a := Actor.new()
		a.title = "Rival"
		a.color = Color(0.85, 0.25, 0.3)
		set_element(a, pool[rng.randi() % pool.size()])
		a.spells[Data.ULTIMATE] = ""
		a.hp = 70.0
		a.skill = 0.5
		a.pos = Vector2(250, 0)
		list.append(a)
	for a in list:
		a.team = 1
		a.max_hp = a.hp
		a.facing = Vector2.LEFT
		actors.append(a)


# ---------------------------------------------------------------- online (online.gd)
# The host runs the round. A friend takes over an ally wizard: its controls only write that actor's
# move, turn_only, curve_in and casts. Every NET_STEP seconds the host sends a snapshot; a friend's
# arena (net "client") runs no simulation: it keeps the actors, shots and zones the snapshots
# describe, glides them between snapshots, and sends its own controls back.

const NET_STEP := 0.05
# What an actor looks like on a friend's screen. The fixed ones go out when it first appears and
# about once a second; the rest every snapshot, and only when they differ from a fresh actor.
const NET_FIXED := ["elite", "kind", "team", "title", "color", "element", "base", "spells", "levels", "radius", "growth"]
const NET_LIVE := ["hp", "max_hp", "alive", "cds", "act_slot", "act_t", "aura_r", "aura_t", "buried", "burn_t", "burrow_t",
	"cloak_t", "counter_hold", "counter_used", "counter_wind", "counter_window", "crippled", "dodge_t", "field_r", "field_t",
	"guard_t", "haste_t", "hurt_t", "lift", "marked_t", "move", "reborn_t", "ring", "ring_t", "root_t", "shield_hp", "shield_t",
	"slow_t", "stun_t", "under", "venom", "venom_t", "windup", "wrap_t", "hidden", "level", "attack_t", "rush_t", "web_guard",
	"curve_in", "swarm_t", "burn_dps", "casting", "cast_left", "revive_t"]
const NET_SHOT := ["team", "life", "wild", "pos", "vel", "r", "color", "blast", "wave", "ant"]
const NET_FLOOR := ["wait", "flash"]
static var _fresh = null


static func _plain(v) -> bool:
	match typeof(v):
		TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME, TYPE_VECTOR2, TYPE_COLOR, TYPE_RECT2:
			return true
		TYPE_ARRAY:
			for x in v:
				if not _plain(x):
					return false
			return true
	return false


## The parts of a dictionary that can be sent: no actors, no functions.
static func _flat(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		if _plain(d[k]):
			out[k] = d[k]
	return out


func _net_claim() -> void:
	if duel:
		# A friend plays the rival.
		var foes: Array = actors.filter(func(a): return a.team == 1 and a.kind == "wizard")
		if not foes.is_empty() and online.players.size() > 1:
			foes[0].control = "net"
			foes[0].net_peer = online.players[1].id
			foes[0].title = online.players[1].name
		return
	var allies: Array = actors.filter(func(a): return a.team == 0 and a.kind == "wizard" and a != me)
	for i in range(1, online.players.size()):
		if i - 1 < allies.size():
			var a = allies[i - 1]
			a.control = "net"
			a.net_peer = online.players[i].id
			a.title = online.players[i].name


## A friend's controls become this wizard's. If the friend has gone, the computer takes it back.
func _net_drive(a, delta: float) -> void:
	if not online.players.any(func(p): return p.id == a.net_peer):
		a.control = "ai"
		return
	var inp: Dictionary = online.inputs.get(a.net_peer, {})
	a.move = Vector2(inp.get("move", Vector2.ZERO)).limit_length(1.0)
	a.turn_only = Vector2(inp.get("turn", Vector2.ZERO)).limit_length(1.0)
	a.curve_in = clampf(float(inp.get("curve", 0.0)), -1.0, 1.0)
	var queue: Array = online.cast_queue.get(a.net_peer, [])
	for slot in queue:
		if int(slot) >= 0 and int(slot) < Data.SLOTS:
			a.casts.append([int(slot), a.pos + a.facing * 100.0])
	queue.clear()
	_turn(a, delta)


const NET_VIEW := Vector2(1500, 900)  # Adventure: a friend is sent what lies this far from their wizard


## `peer` is a friend's id for Adventure, where each is sent only what is near them; 0 sends everything.
func _net_pack(peer: int = 0) -> Dictionary:
	if _fresh == null:
		_fresh = Actor.new()
	var list: Array = []
	var claims := {}
	var focus = friends.get(peer) if peer != 0 else null
	var view := Rect2()
	var known: Dictionary = net_known
	if focus != null:
		view = Rect2(focus.pos - NET_VIEW, NET_VIEW * 2.0)
		if not net_seen.has(peer):
			net_seen[peer] = {}
		known = net_seen[peer]
	var here := {}
	for a in actors:
		if a.nid == 0:
			a.nid = net_next
			net_next += 1
		if focus != null and a != focus and not view.has_point(a.pos):
			continue
		here[a.nid] = true
		var d := {"n": a.nid, "pos": a.pos, "face": a.facing}
		if not known.has(a.nid) or net_tick % 20 == 0:
			known[a.nid] = true
			var fixed := {}
			for f in NET_FIXED:
				fixed[f] = a.get(f)
			if a.control == "local" and a.team == 0:
				fixed["title"] = "Host"   # on a friend's screen "You" is them
			d["fx"] = fixed
		for f in NET_LIVE:
			var v = a.get(f)
			if v != _fresh.get(f):
				d[f] = v
		if Wildlife.species.has(a.kind) or a.kind in ["seamstress","trapdoor","fiddler","hermit","islander","lure","tumbler","ironhorn","marshal","regent","needlewing","widowqueen","falsemoon","thousandfoot"]:
			d["silk_mind"] = a.mind
		list.append(d)
		if a.control == "net":
			claims[a.net_peer] = a.nid
		elif a == me:
			claims[1] = a.nid
	if focus != null:
		for id in known.keys():
			if not here.has(id):
				known.erase(id)
	var sh: Array = []
	for p in shots:
		if focus != null and not view.has_point(p.pos):
			continue
		var s := {}
		for k in NET_SHOT:
			if p.has(k):
				s[k] = p[k]
		sh.append(s)
	var zs: Array = zones.filter(func(z): return focus == null or view.grow(z.get("r", 0.0)).has_point(z.pos)).map(func(z): return _flat(z))
	var fxs: Array = fx.filter(func(f): return focus == null or not f.has("pos") or view.has_point(f.pos)).map(func(f): return _flat(f))
	var ns: Array = nums.filter(func(n): return focus == null or view.has_point(n.pos)).map(func(n): return _flat(n))
	var feats: Array = []
	for f in (map.features if not adventure else []):
		var d := {}
		for k in NET_FLOOR:
			if f.has(k) and f[k] != 0.0 and f[k] != -9.0:
				d[k] = f[k]
		if f.t == "ball":
			d.ball = [f.p, f.v]
		if f.has("wood"):
			d.wood = f.wood
		if f.t == "weaver" and f.has("ang"):
			d["wv"] = {"p": f.p, "look": f.look, "mode": f.mode, "timer": f.timer, "aim": f.aim_at != null,
				"grabs": f.grabs.map(func(g): return {"spot": g.spot, "t": g.t}),
				"landed": f.landed.map(func(l): return {"pos": l.pos, "t": l.t, "took": l.took}),
				"spits": f.spits.map(func(s): return {"pos": s.pos})}
		feats.append(d)
	var out := {"t": time, "i": intro_t, "e": end_t, "r": result, "rad": radius, "mt": map.time, "tk": map.taken,
		"ds": duel_score, "snd": Game.tap.filter(func(e): return focus == null or e[1] == Vector2.INF or e[1].distance_to(focus.pos) < Game.SOUND_RANGE), "a": list, "claims": claims, "sh": sh, "z": zs, "fx": fxs, "nums": ns, "f": feats,
		"fruit": map.fruits.map(func(f): return {"pos": f.pos, "t": f.t})}
	if map.shore:
		out["shore"] = map.shore.state
	if map.weave:
		out["weave"] = map.weave.state
	if map.coast:
		out["coast"]=map.coast.state
	if map.trails:
		out["trail_time"]=map.trails.clock
	if map.fen:
		out["fen"]=map.fen.state
	if map.nest:
		out["nest"] = map.nest.state
	if map.colony:
		out["colony"] = map.colony.state
	if map.glow:
		out["glow"] = map.glow.snapshot()
	if focus != null:
		out["ad"] = _net_adventure(peer, focus)
	return out


## What only an Adventure adds: where you are, your own run, the banner and (now and then) the shared world.
func _net_adventure(peer: int, focus) -> Dictionary:
	var out := {"area": area, "worlds": host_adv.worlds, "seed": int(host_adv.seed), "stage": int(host_adv.stage), "bn": banner if banner_t > 0.0 else "", "mine": _net_mine(focus), "boss": boss_ref.nid if boss_ref != null else 0,
		"party": party().map(func(m): return {"n": "You" if m == focus else ("Host" if m == host_me else m.title), "hp": m.hp, "mx": m.max_hp, "al": m.alive,
			"c": m.color, "p": m.pos, "you": m == focus, "lv": Run.instar(m.run), "sh": int(m.run.shells)})}
	if net_tick % 20 == peer % 20 or not net_sent_world.has(peer) or net_sent_world[peer] != area:
		net_sent_world[peer] = area
		var w: Dictionary = world_state()
		out["w"] = {"used": w.used, "chests": w.chests, "petals": w.petals, "heartwood": w.get("heartwood", 0), "wood_boss": w.get("wood_boss", false), "moondrops": w.get("moondrops", 0), "fen_boss": w.get("fen_boss", false), "crown_boss": w.get("crown_boss", false), "echoes": w.get("echoes", {}), "puffs": w.get("puffs", {}), "fed": int(w.fed), "boss": w.boss, "fog": w.fog, "seen": w.seen, "found": w.get("found", []), "town": w.get("town", {}), "amber": w.get("amber", 0), "clock": w.get("clock", 0.0), "silk": w.get("silk", []), "lost": w.get("lost", false), "quest": w.get("quest", {}), "tracked": w.get("tracked", ""), "guide": w.get("guide", []), "gates": w.get("gates", []), "levers": w.get("levers", []),
			"husks": w.husks.filter(func(h): return h.area == area), "factions": w.get("factions", {}), "drops": w.drops.filter(func(d): return d.area == area and int(d.get("who", 0)) == peer),
			"spot": w.spot, "cleared": w.cleared}
	if sky != null:
		out["sky"] = [sky.clock(self), sky.kind, sky.strength]
	if net_tick % 4 == peer % 4 and focus != null:
		if net_tick % 100 == peer % 100:
			net_ft.erase(peer)  # now and then everything again, in case a packet was lost
		var ft := _net_feats(peer, focus)
		if not ft.is_empty():
			out["ft"] = ft
	return out


## Where a map feature is, as a name that is the same on the host's map and the friend's (both are built from the seed).
func _feat_id(f: Dictionary) -> String:
	var at := Vector2.INF
	if f.has("p"):
		at = f.p
	elif f.has("box"):
		at = f.box.get_center()
	if at == Vector2.INF:
		return ""
	return "%s@%d,%d" % [f.t, roundi(at.x), roundi(at.y)]


## The map features within `reach` of a point, from the live squares.
func _feats_near(c: Vector2, reach: float) -> Array:
	var out: Array = []
	var seen := {}
	var n := int(ceil(reach / Maps.SQUARE))
	for dx in range(-n, n + 1):
		for dy in range(-n, n + 1):
			for f in map.here(c + Vector2(dx, dy) * Maps.SQUARE):
				var id := _feat_id(f)
				if id != "" and not seen.has(id):
					seen[id] = true
					out.append(f)
	return out


## What changed on the map near this friend: the plain-number fields of each feature, for the ones that are new or different.
func _net_feats(peer: int, focus) -> Dictionary:
	if not net_ft.has(peer):
		net_ft[peer] = {}
	var sent: Dictionary = net_ft[peer]
	var out := {}
	for f in _feats_near(focus.pos, NET_VIEW.x):
		var vals := {}
		for k in f:
			if k == "t" or k == "p" or k == "box":
				continue
			var v = f[k]
			if v is float or v is int or v is bool or v is String:
				vals[k] = v
		var id := _feat_id(f)
		var sig := str(vals)
		if sent.get(id, "") != sig:
			sent[id] = sig
			out[id] = vals
	return out


## A friend's screen takes in what the host says.
func net_apply(s: Dictionary) -> void:
	if s.has("ds"):
		duel_score = [s.ds[1], s.ds[0]]  # this friend plays the rival: their wins first
	for snd in s.get("snd", []):
		if Game._sounds.has(snd[0]):
			Game.sfx(snd[0], snd[1])
	if _fresh == null:
		_fresh = Actor.new()
	time = s.t
	intro_t = s.i
	end_t = s.e
	result = s.r
	radius = s.rad
	map.radius = radius
	map.time = s.mt
	if map.shore and s.has("shore"):
		map.shore.state = s.shore
	if map.nest and s.has("nest"):
		map.nest.state = s.nest
		map.nest.sync_cells(map)
	if map.colony and s.has("colony"):
		map.colony.state = s.colony
	if map.glow and s.has("glow"):
		map.glow.restore(s.glow)
	map.taken = s.tk
	var seen := {}
	for d in s.a:
		var a = nets.get(d.n)
		if a == null:
			a = Actor.new()
			a.nid = d.n
			a.pos = d.pos
			a.net_pos = d.pos
			nets[d.n] = a
			actors.append(a)
		seen[d.n] = true
		if d.has("fx"):
			for f in d.fx:
				if f == "title" and a == me:
					continue
				a.set(f, d.fx[f])
		for f in NET_LIVE:
			if f == "move" and a == me:
				continue
			a.set(f, d[f] if d.has(f) else _fresh.get(f))
		if d.has("silk_mind"):
			a.mind = d.silk_mind
		a.net_pos = d.pos
		if a == me and a.control == "local":
			_predict_sync(d.pos)
			var off: float = a.facing.angle_to(d.face)
			a.facing = d.face if absf(off) > 0.7 or a.rush_t > 0.0 else a.facing.rotated(off * 0.08)
		else:
			a.facing = d.face
	for nid in nets.keys():
		if not seen.has(nid):
			actors.erase(nets[nid])
			nets.erase(nid)
	var mine = s.claims.get(online.my_id)
	if mine != null and nets.has(mine) and me != nets[mine]:
		me = nets[mine]
		me.control = "local"
		me.net_peer = online.my_id
		me.title = "You"
	shots = s.sh.map(func(p): return p.duplicate())
	zones = s.z
	fx = s.fx
	nums = s.nums
	for i in mini(map.features.size(), s.f.size()):
		var f: Dictionary = map.features[i]
		var d: Dictionary = s.f[i]
		for k in NET_FLOOR:
			if f.has(k):
				f[k] = d.get(k, 0.0)
		if d.has("ball"):
			f.p = d.ball[0]
			f.v = d.ball[1]
		if d.has("wood"):
			f.wood = d.wood
		if d.has("wv"):
			var w: Dictionary = d.wv
			f.ang = 0.0
			f.p = w.p
			f.look = w.look
			f.mode = w.mode
			f.timer = w.timer
			f.aim_at = true if w.aim else null
			f.grabs = w.grabs
			f.landed = w.landed
			f.spits = w.spits
	map.fruits = s.fruit.duplicate()
	if s.has("ad"):
		_net_adv_apply(s.ad)
		if map.trails:
			map.trails.clock=s.get("trail_time",0.0)
		if map.fen and s.has("fen"):
			map.fen.state=s.fen
			boss_ref=nets.get(s.ad.boss)
		if map.coast and s.has("coast"):
			map.coast.state=s.coast
			boss_ref=nets.get(s.ad.boss)
		if map.weave and s.has("weave"):
			map.weave.state = s.weave
			boss_ref = nets.get(s.ad.boss)


## Adventure on a friend's screen: the area, their own run and the shared world, as the host says.
func _net_adv_apply(ad: Dictionary) -> void:
	if int(adv.seed) != int(ad.seed) or int(adv.stage) != int(ad.stage) or adv.worlds != ad.get("worlds", adv.worlds):
		adv = Run.fresh("beetle", int(ad.seed))
		adv.stage = int(ad.stage)
		adv.world = {}
		adv.worlds = ad.get("worlds", adv.worlds)
		World.prepare(int(ad.seed), Run.world_key(adv) == "first_meadow")
		net_area = ""
	if ad.area != net_area:
		boss_ref = null
		net_area = ad.area
		area = ad.area
		map = World.make_map(area)
		map.radius = radius
		_lay_ground()
		cam.position = _camera_spot()
		lava_layer.queue_redraw()
		cover_layer.queue_redraw()
		adv.world = {}
		banner = World.AREAS[area].name
		banner_t = 2.2
	elif ad.bn != "" and ad.bn != banner:
		banner = ad.bn
		banner_t = 1.0
	if ad.has("ft"):
		var here := {}
		for f in _feats_near(me.pos, NET_VIEW.x + 200.0):
			here[_feat_id(f)] = f
		for id in ad.ft:
			if here.has(id):
				for k in ad.ft[id]:
					here[id][k] = ad.ft[id][k]
	net_party = ad.get("party", [])
	net_mine = ad.mine
	if Legacy.wilds(adv):
		if sky == null:
			_make_sky()
		if ad.has("sky"):
			adv["clock"] = ad.sky[0]
			sky.kind = ad.sky[1]
			sky.strength = ad.sky[2]
			sky.surface = Regions.wild(area)
			sky.land = area
	adv.relics = net_mine.get("relics", [])
	adv.worn = net_mine.get("worn", [])
	adv.rare = net_mine.get("rare", [])
	for id in adv.rare:
		Endgame.keep(id)
	adv.xp = net_mine.xp
	adv.shells = net_mine.shells
	adv.jelly = net_mine.jelly
	adv.points = net_mine.points
	adv.level = net_mine.level
	adv.kits = [net_mine.kit]
	adv.levels = [net_mine.lv]
	adv.twists = net_mine.twists
	if me != null:
		me.base = net_mine.base
	if ad.has("w"):
		var w := world_state()
		for k in ad.w:
			w[k] = ad.w[k]
		w.at = area
		w.spot = ad.w.spot
		if Legacy.wilds(adv) and me != null:
			Legacy.remember(self, net_mine.kit)  # what a friend finds is theirs to keep


## Everyone on your side, for the HUD: name, health, whether down, colour, where they are. A friend's screen gets this
## from the host, so teammates far outside what is sent to it are still on the list.
func party_view() -> Array:
	if net == "client" and adventure and not net_party.is_empty():
		return net_party
	var out: Array = []
	for w in actors:
		if w.team != 0 or w.kind == "errand" or w.has_meta("faction"):
			continue
		var d := {"n": w.title, "hp": w.hp, "mx": w.max_hp, "al": w.alive, "c": w.color, "p": w.pos, "you": w == me, "lv": 0, "sh": -1}
		if adventure and not w.run.is_empty():
			d.lv = Run.instar(w.run)
			d.sh = int(w.run.shells)
		out.append(d)
	return out


## One frame of the friend's own walking, remembered so it can be added to the host's older position.
func _predict_step(delta: float) -> void:
	var key: String = "%s%s" % [str(me.spells), me.base]
	if key != pred_key:
		pred_key = key
		pred_speed = Bugs.stats(me.spells, me.base).speed * Data.PACE_SPEED
	var walk: Vector2 = me.move.limit_length(1.0) * pred_speed * (0.45 if me.slow_t > 0.0 else 1.0) * (1.45 if me.haste_t > 0.0 else 1.0) * (1.0 + AIR_OUT_SPEED * scramble(me))
	if me.root_t > 0.0 or me.stun_t > 0.0 or me.rush_t > 0.0 or me.wrap_t > 0.0 or rooted_by_cast(me):
		walk = Vector2.ZERO
	var now := Time.get_ticks_msec() / 1000.0
	pred_hist.append([now, walk * delta])
	pred_intent += walk.length() * delta
	while pred_hist.size() > 0 and now - float(pred_hist[0][0]) > 0.6:
		pred_hist.pop_front()


## A snapshot arrived: how much of the walking we wanted did the host really do?
func _predict_sync(host_pos: Vector2) -> void:
	if pred_last != Vector2.INF and pred_intent > 8.0:
		var real: float = host_pos.distance_to(pred_last)
		pred_gain = lerpf(pred_gain, clampf(real / pred_intent, 0.0, 1.0), 0.5)
		pred_intent = 0.0
	elif pred_last == Vector2.INF:
		pred_intent = 0.0
	pred_last = host_pos


## Where the friend's bug should be on screen: the host's position plus what they have walked since it was true.
func _predicted() -> Vector2:
	var lag: float = minf(online.rtt() + NET_STEP * 0.5, 0.35)
	var now := Time.get_ticks_msec() / 1000.0
	var extra := Vector2.ZERO
	for h in pred_hist:
		if now - float(h[0]) < lag:
			extra += h[1]
	return me.net_pos + extra * pred_gain


## What a friend's arena does each frame in place of the simulation.
func _client_step(delta: float) -> void:
	_turn_looks(delta)
	if intro_t > 0.0:
		intro_t -= delta
	else:
		time += delta
	map.time += delta
	for p in shots:
		p.pos += p.vel * delta
	for z in zones:
		z.delay = float(z.get("delay", 0.0)) - delta
	for f in fx:
		f.t -= delta
	for n in nums:
		n.t -= delta
		n.pos.y -= 40.0 * delta
	if adventure and net_area != "":
		fade = maxf(0.0, fade - delta * 2.8)
		banner_t = maxf(0.0, banner_t - delta)
		if World.large(area):
			map.follow(me.pos)
			_stream_ground()
	var glide: float = 1.0 - exp(-20.0 * delta)
	for a in actors:
		a.anim += delta
		a.hurt_t = maxf(0.0, a.hurt_t - delta)
		var want: Vector2 = a.net_pos
		if a == me and a.alive and a.control == "local":
			want = _predicted()
		a.pos = want if a.pos.distance_to(want) > 160.0 else a.pos.lerp(want, glide)
	if adventure and me.alive and net_area != "":
		cam.position = cam.position.lerp(_camera_spot(), 1.0 - exp(-9.0 * delta))
	if net_prompt_layer != null or paused:
		me.move = Vector2.ZERO
		me.turn_only = Vector2.ZERO
		online.send_input(Vector2.ZERO, Vector2.ZERO, 0.0)
	elif me.alive and end_t < 0.0 and intro_t <= 0.0:
		_read_local()
		_predict_step(delta)
		_turn(me, delta)
		net_send_t -= delta
		if net_send_t <= 0.0:
			net_send_t = 1.0 / 30.0
			online.send_input(me.move, me.turn_only, me.curve_in)
		for c in me.casts:
			online.send_cast(int(c[0]))
	me.casts.clear()
	queue_redraw()


# ---------------------------------------------------------------- adventure online
# Everyone shares one world, camps and chests. Each player has a run of their own (parts, molts, XP,
# shells), kept on their actor as `run`. The host works one player's turn out by swapping `me` and `adv`
# for theirs (`_as`), so every rule written for a single player works for each of them unchanged.

## With friends in the game a menu does not stop the world for them.
func _live_pause() -> bool:
	return net == "host" and online != null and online.players.size() > 1


const GATHER := 900.0  # the party has to be this close to go through a door together

## Everyone in the party: the host's wizard first, then each friend's.
func party() -> Array:
	if friends.is_empty():
		return [me]
	var out: Array = [me if me == host_me else host_me]
	for id in friends:
		if friends[id] in actors:
			out.append(friends[id])
	return out


func _party() -> Array:
	return party()


## Runs `f` as if `a` were the one player: their `me` and their run.
func _as(a, f: Callable):
	if a == me or a.run.is_empty() or friends.is_empty():
		return f.call()
	world_state()
	var keep_me = me
	var keep_adv: Dictionary = adv
	var keep_drop := drop_left
	var keep_spot := spot_left
	var r: Dictionary = a.run
	for k in ["seed", "worlds", "stage"]:
		r[k] = host_adv[k]
	r["world"] = host_adv.world
	me = a
	adv = r
	drop_left = a.drop_left
	spot_left = a.spot_left
	var out = f.call()
	a.drop_left = drop_left
	a.spot_left = spot_left
	me = keep_me
	adv = keep_adv
	drop_left = keep_drop
	spot_left = keep_spot
	if a != host_me:
		r.erase("world")
	return out


## Is the whole party near `a` (so that going through a door takes everyone)?
func _gathered(a) -> bool:
	for m in party():
		if m.alive and m != a and m.pos.distance_to(a.pos) > GATHER:
			if banner_t <= 0.0:
				banner = "Wait for the others."
				banner_t = 1.5
			return false
	return true


## The host, every frame: friends who are in the lobby join the party, and those who left drop out.
func _net_adv(_delta: float) -> void:
	if not online.replied.is_connected(_net_replied):
		online.replied.connect(_net_replied)
		online.acted.connect(_net_acted)
	for i in range(1, online.players.size()):
		var p: Dictionary = online.players[i]
		if not friends.has(p.id) and not prompts.has(p.id) and online.key_of(p.id) != "":
			_net_join(p)
	for id in friends.keys():
		if not online.players.any(func(p): return p.id == id):
			actors.erase(friends[id])
			friends.erase(id)
			net_seen.erase(id)
	for id in prompts.keys():
		if not online.players.any(func(p): return p.id == id):
			Coop.forget(prompts[id])
			prompts.erase(id)


## A friend arrives: a new player first chooses a bug; one who played before gets their own bug back.
func _net_join(p: Dictionary) -> void:
	online.send_round_to(p.id, {"adventure": true})
	var runs: Dictionary = adv.get("friends", {})
	var key: String = online.key_of(p.id)
	# Saves from before 2.7 filed a run under the seat ("Friend 2"): whoever sits there first takes it over.
	if not runs.has(key) and runs.has(p.name):
		runs[key] = runs[p.name]
		runs.erase(p.name)
		Run.save(self)
	if not runs.has(key):
		var cards: Array = []
		for el in Run.unlocked():
			var kit := ["", "", "", "", "", "", ""]
			kit[Data.PRIMARY] = Data.ELEMENTS[el].kit[Data.PRIMARY]
			var ab: Dictionary = Data.ABILITIES[kit[Data.PRIMARY]]
			cards.append({"name": Data.BUGS[el], "desc": "%s: %s" % [ab.name, ab.desc], "accent": Data.element_color(el), "spells": kit, "base": el})
		prompts[p.id] = {"kind": "starter"}
		online.send_prompt(p.id, {"kind": "starter", "title": "Choose your bug", "sub": "You start with one ability. Everything else you win on the way.", "cards": cards})
		return
	var run: Dictionary = runs[key]
	var a := Actor.new()
	a.team = 0
	a.title = p.name
	a.color = Data.TEAM_COLORS[1 + friends.size() % 2]
	a.control = "net"
	a.net_peer = p.id
	a.run = run
	a.base = run.bases[0]
	set_kit(a, run.kits[0])
	a.levels = run.levels[0].duplicate()
	a.skill = 0.55
	a.pos = map.safe_spot(me.pos + Vector2(60, 40))
	apply_stats(a)
	actors.append(a)
	friends[p.id] = a
	_as(a, _start_as)


func _start_as() -> void:
	Run.apply(self)
	me.hp = me.max_hp * clampf(float(adv.hp), 0.05, 1.0)


## What a friend chose on their screen.
func _net_replied(peer: int, choice: int) -> void:
	var pr = prompts.get(peer)
	if pr == null:
		return
	if pr.kind == "starter":
		var opts: Array = Run.unlocked()
		if choice < 0 or choice >= opts.size():
			return
		prompts.erase(peer)
		var run: Dictionary = Run.fresh(opts[choice], int(adv.seed))
		run.erase("world")
		if not adv.has("friends"):
			adv.friends = {}
		adv.friends[online.key_of(peer)] = run
		Run.save(self)
		return
	var a = friends.get(peer)
	prompts.erase(peer)
	if a == null:
		Coop.forget(pr)
		return
	_as(a, _apply_reply.bind(pr, choice))


func _apply_reply(pr: Dictionary, choice: int) -> void:
	match pr.kind:
		"talk":
			Coop.reply(self, pr, choice)
		"parts":
			if choice >= 0 and choice < pr.drop.opts.size() and world_state().drops.has(pr.drop):
				Run.take(self, pr.drop, choice)
			else:
				drop_left = true
		"snail":
			_snail_reply(pr, choice)
		"stone":
			_stone_reply(pr, choice)
		"stone2":
			_stone2_reply(pr, choice)
		"cocoon","twist":
			var boss: bool = pr.kind=="cocoon"
			if leaving or (boss and int(adv.get("emerged",-1))==int(adv.stage)):
				return
			if choice == -2:
				if Twist.reroll(adv):
					Run.save(self)
				_remote_cocoon(boss,true)
				return
			if choice<0 or choice>=pr.offers.size():
				return
			if not Run.choose(self,pr.offers[choice],boss):
				_remote_cocoon(boss,true)
			Game.sfx("boom",me.pos)
		"molt":
			if choice == -2 and int(adv.jelly) > 0:
				Run.reroll(self)
				_molt_prompt()
			elif choice >= 0 and choice < pr.parts.size():
				Run.grow(self, pr.parts[choice])


## A friend asked for something: to molt.
func _net_acted(peer: int, what: String) -> void:
	var a = friends.get(peer)
	if a != null and what.begins_with("equip:") and end_t < 0.0:
		_as(a, func(): Endgame.equip(self, what.trim_prefix("equip:")))
		return
	if a != null and what.begins_with("wear:") and end_t < 0.0:
		_as(a, func(): Legacy.wear(self, what.trim_prefix("wear:")))
		return
	if a == null or prompts.has(peer) or what != "molt" or end_t >= 0.0:
		return
	_as(a, _try_molt_as)


func _try_molt_as() -> void:
	if not me.alive:
		return
	if not Run.can_molt(adv):
		say(me.pos, "Not ready to molt", Color(1.0, 0.8, 0.5))
	elif not Run.calm(self):
		say(me.pos, "Too close to a fight to molt", Color(1.0, 0.8, 0.5))
	else:
		_molt_prompt()


## Called as one friend: the parts they could take are shown on their screen.
func _remote_overlay(kind: String) -> void:
	if not friends.has(me.net_peer) or prompts.has(me.net_peer):
		return
	if kind == "parts" and drop_ref != null:
		var d: Dictionary = drop_ref
		var cards: Array = []
		for o in d.opts:
			var ab: Dictionary = Data.ABILITIES[o.id]
			var slot: int = ab.slot
			var part: String = "Defensive" if slot == Data.SHIELD else "%s (%s)" % [Data.SLOT_NAMES[slot], Data.PART_NAMES[slot]]
			var tag: String = Data.BUGS[ab.el] if ab.el != "" else "Any bug"
			tag = ("UPGRADED %s part" % tag) if int(o.lv) > 1 else tag + " part"
			var spells: Array = adv.kits[0].duplicate()
			spells[slot] = o.id
			cards.append({"name": ab.name, "desc": "%s\n%s\n%s" % [part, ab.desc, tag], "accent": Data.element_color(ab.el) if ab.el != "" else Color(0.8, 0.95, 1.0), "id": o.id, "spells": spells, "base": me.base})
		prompts[me.net_peer] = {"kind": "parts", "drop": d}
		online.send_prompt(me.net_peer, {"kind": "parts", "title": "Take one part" if d.kind == "" else "The %s left these. Take one" % Data.BUGS[d.kind],
			"sub": "It stays on you for the whole run.", "cards": cards, "leave": true})
	elif kind == "molt":
		_molt_prompt()


## Called as one friend, standing at the Trader Snail or the Molting Stone.
func _remote_spot(at: Dictionary) -> void:
	var peer: int = me.net_peer
	if prompts.has(peer):
		return
	spot_left = true  # asked once each time they walk up
	if not Run.calm(self):
		say(me.pos, "Not with a fight going on", Color(1.0, 0.8, 0.5))
		return
	if at.kind == "snail":
		var full: bool = Run.open_slots(adv).is_empty()
		var cards: Array = [
			{"name": "Parts", "desc": "It has none you could use now." if full else "Three to choose from, for a place you have not filled.", "accent": Color(0.6, 1.0, 0.6)},
			{"name": "Growth", "desc": "Your shell cracks at once: one more molt.", "accent": Color(1.0, 0.8, 0.45)},
			{"name": "Royal jelly", "desc": "%d helpings. Spend one to reroll a molt or twist." % Run.JELLY, "accent": Color(1.0, 0.95, 0.7)}]
		if adv.jelly>=2:
			cards.append({"name":"Twist","desc":"Spend 2 Royal Jelly instead of health for a permanent twist.","accent":Color("ffce64")})
		prompts[peer] = {"kind": "snail", "spot": at}
		online.send_prompt(peer, {"kind": "snail", "title": "The Trader Snail", "sub": "One trade. Pay 2 Royal Jelly for a twist or %d%% of max health for anything else." % roundi(Run.TOLL * 100.0),
			"cards": cards, "width":280, "leave": true, "leave_text": "Keep your shell"})
		return
	var slots: Array = []
	var cards: Array = []
	for slot in Data.SLOTS:
		var id: String = adv.kits[0][slot]
		if id == "" or adv.twists[slot] != "":
			continue
		slots.append(slot)
		var ab: Dictionary = Data.ABILITIES[id]
		cards.append({"name": ab.name, "desc": "%s%s" % [Data.SLOT_NAMES[slot], "\n(upgraded)" if int(adv.levels[0][slot]) > 1 else ""],
			"accent": Data.element_color(ab.el) if ab.el != "" else Color(0.8, 0.95, 1.0)})
	prompts[peer] = {"kind": "stone", "spot": at, "slots": slots}
	online.send_prompt(peer, {"kind": "stone", "title": "The Molting Stone", "sub": "It can change one part you carry into another bug's. Growth stays. Twisted parts are locked.",
		"cards": cards, "leave": true, "leave_text": "Leave it", "width": 190, "height": 200})


func _spot_open(pr: Dictionary) -> bool:
	return not world_state().used.has(pr.spot.id) and Run.calm(self)


func _snail_reply(pr: Dictionary, choice: int) -> void:
	if choice < 0 or choice > 3 or (choice==3 and adv.jelly<2) or not _spot_open(pr):
		return
	var what: String = ["part", "growth", "jelly","twist"][choice]
	if what == "part" and Run.open_slots(adv).is_empty():
		return
	Run.trade(self, what, pr.spot.at + Vector2(0, 150))
	use_spot(pr.spot)


func _stone_reply(pr: Dictionary, choice: int) -> void:
	if choice < 0 or choice >= pr.slots.size() or not _spot_open(pr):
		return
	var slot: int = pr.slots[choice]
	var ids: Array = Run.swaps(adv, slot)
	var cards: Array = []
	for id in ids:
		var ab: Dictionary = Data.ABILITIES[id]
		var spells: Array = adv.kits[0].duplicate()
		spells[slot] = id
		cards.append({"name": ab.name, "desc": "%s part\n%s" % [Data.BUGS[ab.el], ab.desc], "accent": Data.element_color(ab.el), "id": id, "spells": spells, "base": me.base})
	prompts[me.net_peer] = {"kind": "stone2", "spot": pr.spot, "slot": slot, "ids": ids}
	online.send_prompt(me.net_peer, {"kind": "stone2", "title": "Change %s into" % Data.ABILITIES[adv.kits[0][slot]].name,
		"sub": "Upgraded, as it is now." if int(adv.levels[0][slot]) > 1 else "It works once.", "cards": cards, "leave": true, "leave_text": "Back", "width": 270 if ids.size() > 3 else 355})


func _stone2_reply(pr: Dictionary, choice: int) -> void:
	if choice == -1:
		_remote_spot(pr.spot)  # back to the list
		return
	if choice < 0 or choice >= pr.ids.size() or not _spot_open(pr):
		return
	Run.swap(self, pr.slot, pr.ids[choice])
	use_spot(pr.spot)


## Called as one friend, at the cocoon: their own three twists.
func _remote_cocoon(boss := true, continuing := false) -> void:
	var peer: int = me.net_peer
	if prompts.has(peer) or leaving:
		return
	if boss and ((not continuing and _cocoon_at()==Vector2.INF) or int(adv.get("emerged",-1))==int(adv.stage)):
		return
	var offers: Array = Twist.offers(adv,boss).duplicate()
	if offers.is_empty():
		if boss:
			Run.choose(self,[],true)
		return
	var cards := []
	for o in offers:
		var twist: Dictionary = Twist.ALL[o[1]]
		var tier := Twist.rank(o[1])
		cards.append({"name":twist.name,"desc":"%s • %s\n%s" % [Twist.LABELS[tier],Data.ABILITIES[me.spells[int(o[0])]].name,twist.desc],"accent":Twist.TINT[tier]})
	var kind := "cocoon" if boss else "twist"
	prompts[peer] = {"kind":kind,"offers":offers,"t":time}
	online.send_prompt(peer,{"kind":kind,"title":"Boss twist %d of 2" % (3-Run.remaining(adv)) if boss else adv.prizes[0],
		"sub":"Permanent for this run. The chosen ability cannot be swapped.","cards":cards,"jelly":adv.jelly if Twist.can_reroll(adv) else 0})


## Has a friend still to choose at the cocoon? (Not for ever: someone who has gone away does not hold everyone up.)
func cocoon_pending() -> bool:
	for pr in prompts.values():
		if pr.kind == "cocoon" and time - float(pr.t) < 45.0:
			return true
	return false


func _molt_prompt() -> void:
	var parts: Array = Run.molt_parts(adv).duplicate()
	var build: Dictionary = Bugs.build(me.spells, me.base)
	var cards: Array = []
	for part in parts:
		cards.append({"name": Run.part_title(adv, part), "desc": Growth.gain(part, int(adv.body[part])),
			"accent": Color(1.0, 0.88, 0.55) if part == "shell" else Data.element_color(build[part])})
	prompts[me.net_peer] = {"kind": "molt", "parts": parts}
	online.send_prompt(me.net_peer, {"kind": "molt", "title": "Your shell splits. What grows?", "sub": "", "cards": cards, "jelly": int(adv.jelly)})


## What a friend's HUD needs to know about their own run.
func _net_mine(a) -> Dictionary:
	return _as(a, _mine_now)


func _mine_now() -> Dictionary:
	return {"xp": int(adv.xp), "need": Run.need(adv), "shells": int(adv.shells), "jelly": int(adv.jelly), "points": int(adv.points),
		"instar": Run.instar(adv), "molt": Run.can_molt(adv), "calm": Run.calm(self), "kit": adv.kits[0].duplicate(), "lv": adv.levels[0].duplicate(),
		"twists": adv.twists.duplicate(), "base": me.base, "level": int(adv.level), "relics": adv.get("relics", []).duplicate(), "worn": adv.get("worn", []).duplicate(), "rare": adv.get("rare", []).duplicate()}


## The host asks this friend to choose: a bug, a part to take, what a molt grows. The answer goes back as an index.
func net_prompt(info: Dictionary) -> void:
	net_prompt_close()
	net_prompt_info = info
	if info.kind == "close":
		return
	net_prompt_layer = CanvasLayer.new()
	net_prompt_layer.layer = 10
	add_child(net_prompt_layer)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.03, 0.8)
	net_prompt_layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	net_prompt_layer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.theme = Game.theme
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 1100
	center.add_child(v)
	v.add_child(UI.label(info.title, 44, Color(1.0, 0.62, 0.25), true))
	if info.sub != "":
		v.add_child(UI.label(info.sub, 24, Color(0.9, 0.82, 0.8), true))
	var many: bool = info.cards.size() > 5
	var row: Container = GridContainer.new() if many else HBoxContainer.new()
	if many:
		row.columns = 4
	else:
		row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var born := Time.get_ticks_msec()
	for i in info.cards.size():
		var c: Dictionary = info.cards[i]
		var card := UI.card(c.name, c.desc, c.accent, int(info.get("height", 480 if c.has("spells") else 400)), func():
			if Time.get_ticks_msec() - born > 600:
				_net_choose(i))
		card.custom_minimum_size.x = int(info.get("width", 355))
		if many:
			card.custom_minimum_size = Vector2(272, 150)
		row.add_child(card)
		if c.has("spells") and not many:
			var column: VBoxContainer = card.get_meta("content").get_child(0)
			var pic := Control.new()
			pic.set_script(preload("res://abilitydemo.gd"))
			var id: String = c.get("id", c.spells[Data.PRIMARY])
			pic.setup(id, Bugs.build(c.spells, c.base))
			column.add_child(pic)
			column.move_child(pic, 1)
			var bars: Control = preload("res://statbars.gd").new()
			bars.setup(c.spells, c.base, me.spells if c.has("id") else [])
			column.add_child(bars)
			column.move_child(bars, 2)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 760 if info.has("list") else 460
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(box)
	var choices: Array = info.get("list", [])  # plain buttons: a conversation
	for i in choices.size():
		var b := UI.button(choices[i][0], func():
			if Time.get_ticks_msec() - born > 600:
				_net_choose(i), 54)
		b.add_theme_font_size_override("font_size", 25)
		b.disabled = not choices[i][1]
		box.add_child(b)
	if int(info.get("jelly", 0)) > 0:
		box.add_child(UI.button("Reroll for 1 Royal Jelly (%d left)" % int(info.jelly), func():
			if Time.get_ticks_msec() - born > 600:
				online.send_reply(-2)
				net_prompt_close(), 56))
	if info.get("leave", false):
		box.add_child(UI.button(info.get("leave_text", "Leave them here"), func():
			if Time.get_ticks_msec() - born > 600:
				_net_choose(-1), 64))
	UI.focus_first(net_prompt_layer)


func _net_choose(i: int) -> void:
	online.send_reply(i)
	net_prompt_close()


func net_prompt_close() -> void:
	if net_prompt_layer != null:
		net_prompt_layer.queue_free()
		net_prompt_layer = null
