extends Node2D
## One level: waves of enemies, in-level XP and level-ups. Character level always starts at 1.

signal finished(action: String, level: int, class_id: String)

const Data = preload("res://data.gd")
const Stick = preload("res://stickman.gd")
const UI = preload("res://ui.gd")
const Hud = preload("res://hud.gd")

const WORLD := Rect2(0, 0, 2400, 2400)
const CELL := 96.0
const MAX_ALIVE := 110
const PLAYER_R := 14.0
const JOY_RADIUS := 90.0
const RUNNING := ["intro", "fight", "break", "victory_wait"]

var level_index := 0
var class_id := "swordsman"
var level_def: Dictionary
var cls: Dictionary
var autoplay := false

var rng := RandomNumberGenerator.new()
var cam: Camera2D
var hud: Control
var overlay_layer: CanvasLayer
var overlay: Control = null

var state := "intro"
var resume_state := "fight"
var state_t := 0.0
var time := 0.0
var banner := ""
var banner_t := 0.0
var shake := 0.0
var hurt_flash := 0.0

# Player
var ppos := Vector2(1200, 1200)
var paim := Vector2.RIGHT
var pphase := 0.0
var moving := false
var st := {}
var hp := 100.0
var invuln := 0.0
var attack_t := 0.5
var swing_t := 0.0
var ability_t := 0.0
var lightning_t := 2.0
var blade_angle := 0.0
var slash_count := 0
var shield_ready := false
var shield_t := 0.0
var char_level := 1
var xp := 0.0
var xp_k := 5.0
var xp_growth := 0.12
var pending_levelups := 0
var ranks := {}
var rerolls := 0
var revive_left := 0
var gold := 0.0
var kills := 0

# World
var enemies: Array = []
var shots: Array = []
var eshots: Array = []
var drops: Array = []
var fx: Array = []
var nums: Array = []
var decor: Array = []
var grid := {}
var next_id := 1
var magnet_all := false

# Waves
var waves: Array = []
var wave := 0
var spawn_queue: Array = []
var spawn_t := 0.0

# Touch input
var move_touch := -1
var joy_origin := Vector2.ZERO
var joy_vec := Vector2.ZERO


func setup(p_level: int, p_class: String) -> void:
	level_index = p_level
	class_id = p_class


func _ready() -> void:
	rng.randomize()
	cls = Data.CLASSES[class_id]
	level_def = Data.level(level_index)
	_build_stats()
	_generate_waves()
	cam = Camera2D.new()
	cam.limit_left = int(WORLD.position.x)
	cam.limit_top = int(WORLD.position.y)
	cam.limit_right = int(WORLD.end.x)
	cam.limit_bottom = int(WORLD.end.y)
	cam.position = ppos
	cam.zoom = Vector2(1.12, 1.12)
	add_child(cam)
	cam.make_current()
	for n in 320:
		decor.append({"pos": Vector2(rng.randf_range(0, WORLD.size.x), rng.randf_range(0, WORLD.size.y)),
			"kind": rng.randi() % 3, "s": rng.randf_range(0.6, 1.4)})
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	hud = Hud.new()
	hud.arena = self
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_layer = CanvasLayer.new()
	overlay_layer.layer = 10
	add_child(overlay_layer)
	_start_wave(0)


# ---------------------------------------------------------------- setup

func _build_stats() -> void:
	st = {
		"max_hp": float(cls.hp) + 12.0 * Game.perm_rank("vitality"),
		"speed": float(cls.speed) * (1.0 + 0.04 * Game.perm_rank("swiftness")),
		"damage": float(cls.damage) * (1.0 + 0.06 * Game.perm_rank("strength")),
		"cooldown": float(cls.cooldown) / (1.0 + 0.05 * Game.perm_rank("haste")),
		"range": float(cls.range),
		"area": 1.0,
		"count": 1,
		"pierce": int(cls.pierce),
		"crit": 0.05,
		"regen": 0.4 * Game.perm_rank("recovery"),
		"armor": int(cls.armor) + Game.perm_rank("armor"),
		"pickup": 90.0 * (1.0 + 0.2 * Game.perm_rank("magnetism")),
		"xp_mult": 1.0 + 0.08 * Game.perm_rank("wisdom"),
		"gold_mult": 1.0 + 0.15 * Game.perm_rank("greed"),
		"kill_heal": 0,
		"blades": 0,
		"lightning": 0,
		"ability_cd": float(cls.ability_cd),
		"ability_area": 1.0,
		# Hero-specific upgrade stats
		"arc": 125.0,
		"wave": 0,
		"thorns": 0,
		"fire": 0,
		"poison": 0,
		"crit_mult": 2.0,
		"dodge": 0.0,
		"slow": 0,
		"shield": 0,
		"shot_speed": 950.0,
	}
	hp = st.max_hp
	rerolls = Game.perm_rank("reroll")
	revive_left = Game.perm_rank("second_wind")


func _pick_type(w: int) -> String:
	var i := level_index
	var weights := {"grunt": 1.0}
	if w >= 1 or i >= 1:
		weights["runner"] = 0.5
	if i >= 1:
		weights["thrower"] = 0.3
	if (i >= 1 and w >= 2) or i >= 2:
		weights["brute"] = 0.12 + 0.02 * i
	if i >= 3:
		weights["bomber"] = 0.25
	var total := 0.0
	for k in weights:
		total += float(weights[k])
	var roll := rng.randf() * total
	for k in weights:
		roll -= float(weights[k])
		if roll <= 0.0:
			return k
	return "grunt"


func _generate_waves() -> void:
	var total_xp := 0.0
	var count_waves: int = level_def.waves
	for w in count_waves:
		var count := int(round((6 + 3 * w) * (1.0 + 0.12 * level_index)))
		var list: Array = []
		for n in count:
			list.append(_pick_type(w))
		if w == count_waves - 1:
			list.append("boss")
		for t in list:
			total_xp += float(Data.ENEMIES[t].xp)
		waves.append(list)
	# Calibrate the XP curve: the first level-up comes early in wave 1, and the whole level yields
	# about level_def.levelups level-ups (before Wisdom bonuses).
	var first_wave_xp := 0.0
	for t in waves[0]:
		first_wave_xp += float(Data.ENEMIES[t].xp)
	var target: float = level_def.levelups
	xp_k = first_wave_xp * 0.4
	xp_growth = maxf(0.0, (total_xp * 0.92 / xp_k - target) / (target * (target - 1.0) * 0.5))


func xp_needed() -> float:
	return xp_k * (1.0 + xp_growth * (char_level - 1))


# ---------------------------------------------------------------- waves

func _start_wave(w: int) -> void:
	wave = w
	spawn_queue = waves[w].duplicate()
	spawn_queue.shuffle()
	var boss_i := spawn_queue.find("boss")
	if boss_i >= 0:
		spawn_queue.remove_at(boss_i)
		spawn_queue.append("boss")  # pop_back() spawns it first
	magnet_all = false
	state = "intro"
	state_t = 1.6
	spawn_t = 0.0
	banner = "Boss Wave!" if boss_i >= 0 else "Wave %d" % (w + 1)
	banner_t = 1.8


func _update_waves(delta: float) -> void:
	match state:
		"intro":
			state_t -= delta
			if state_t <= 0.0:
				state = "fight"
		"fight":
			spawn_t -= delta
			if spawn_t <= 0.0 and not spawn_queue.is_empty() and enemies.size() < MAX_ALIVE:
				var group := mini(spawn_queue.size(), 1 + rng.randi() % 3 + wave / 3)
				var base := _spawn_point()
				for g in group:
					_spawn_enemy(spawn_queue.pop_back(), base + Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 60)))
				spawn_t = float(level_def.spawn_interval) * (0.4 if enemies.size() < 6 else 1.0)
			if spawn_queue.is_empty() and enemies.is_empty():
				magnet_all = true
				if wave >= waves.size() - 1:
					state = "victory_wait"
					state_t = 1.8
					banner = "Victory!"
				else:
					state = "break"
					state_t = 2.6
					banner = "Wave Cleared!"
				banner_t = 1.8
		"break":
			state_t -= delta
			if state_t <= 0.0:
				_start_wave(wave + 1)
		"victory_wait":
			state_t -= delta
			if state_t <= 0.0:
				_victory()


func _spawn_point() -> Vector2:
	var inner := WORLD.grow(-40)
	for tries in 16:
		var p := ppos + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(720, 860)
		if inner.has_point(p):
			return p
	return (ppos + Vector2.from_angle(rng.randf() * TAU) * 700).clamp(inner.position, inner.end)


func _spawn_enemy(t: String, p: Vector2) -> void:
	var d: Dictionary = Data.ENEMIES[t]
	var hm: float = level_def.hp_mult * (1.0 + 0.05 * wave)
	enemies.append({
		"id": next_id, "type": t, "pos": p.clamp(WORLD.position + Vector2(20, 20), WORLD.end - Vector2(20, 20)),
		"hp": d.hp * hm, "max_hp": d.hp * hm,
		"speed": d.speed * rng.randf_range(0.9, 1.1), "dmg": d.dmg * level_def.dmg_mult,
		"r": d.r, "xp": d.xp, "color": d.color, "size": d.size, "weapon": d.weapon, "heavy": d.heavy,
		"phase": rng.randf() * TAU, "flash": 0.0, "kb": Vector2.ZERO, "aim": Vector2.LEFT,
		"cd": rng.randf_range(1.0, 2.5), "blade_next": 0.0, "dead": false,
		"slow": 0.0, "slow_t": 0.0, "poison_t": 0.0, "poison_dps": 0.0,
	})
	next_id += 1


# ---------------------------------------------------------------- main loop

func _process(delta: float) -> void:
	if not RUNNING.has(state):
		hud.queue_redraw()
		return
	delta = minf(delta, 0.05)
	if autoplay and int(time / 15.0) != int((time + delta) / 15.0):
		print("AUTOTEST t=%.0fs state=%s wave=%d/%d alive=%d queue=%d lv=%d hp=%.0f fps=%d" % [time + delta, state, wave + 1, waves.size(),
			enemies.size(), spawn_queue.size(), char_level, hp, Engine.get_frames_per_second()])
	if autoplay and OS.get_cmdline_user_args().has("--shots") and int(time / 30.0) != int((time + delta) / 30.0):
		var path := "user://shot_%s_%d.png" % [class_id, int((time + delta) / 30.0)]
		get_viewport().get_texture().get_image().save_png(path)
		print("SHOT ", ProjectSettings.globalize_path(path))
	time += delta
	banner_t -= delta
	hurt_flash = maxf(0.0, hurt_flash - delta)
	_update_player(delta)
	_build_grid()
	_update_enemies(delta)
	_update_shots(delta)
	_update_drops(delta)
	_update_fx(delta)
	enemies = enemies.filter(func(e): return not e.dead)
	if RUNNING.has(state):
		_update_waves(delta)
	cam.position = ppos
	shake = maxf(0.0, shake - delta * 30.0)
	cam.offset = Vector2(rng.randf_range(-shake, shake), rng.randf_range(-shake, shake))
	queue_redraw()
	hud.queue_redraw()
	if pending_levelups > 0 and RUNNING.has(state):
		_show_levelup()


func _update_player(delta: float) -> void:
	var mv := joy_vec
	var k := Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if k != Vector2.ZERO:
		mv = k.normalized()
	if autoplay:
		mv = _autoplay_move()
	if mv.length() > 1.0:
		mv = mv.normalized()
	ppos += mv * float(st.speed) * delta
	ppos = ppos.clamp(WORLD.position + Vector2(30, 30), WORLD.end - Vector2(30, 30))
	moving = mv.length() > 0.1
	if moving:
		pphase += delta * 12.0
	invuln -= delta
	swing_t -= delta
	hp = minf(float(st.max_hp), hp + float(st.regen) * delta)
	ability_t = maxf(0.0, ability_t - delta)
	if int(st.shield) > 0 and not shield_ready:
		shield_t -= delta
		if shield_t <= 0.0:
			shield_ready = true
	if autoplay and ability_t <= 0.0 and enemies.size() > 8:
		use_ability()

	attack_t -= delta
	var reach: float = float(st.range) * (float(st.area) if class_id == "swordsman" else 1.0)
	var target = _nearest(ppos, reach + 30.0)
	if target != null:
		paim = (target.pos - ppos).normalized()
	elif moving:
		paim = mv.normalized()
	if attack_t <= 0.0 and target != null:
		attack_t = float(st.cooldown)
		swing_t = 0.18 if class_id != "shooter" else minf(0.3, float(st.cooldown) * 0.6)
		match class_id:
			"swordsman":
				_sword_slash(reach)
			"shooter":
				_shoot()
			"sorcerer":
				_cast()

	# Spinning blades
	var blades: int = st.blades
	if blades > 0:
		blade_angle += delta * 3.2
		var radius := 85.0 * float(st.area)
		for i in blades:
			var bp := ppos + Vector2.from_angle(blade_angle + TAU * i / blades) * radius
			for e in _query(bp, 60.0):
				if time >= e.blade_next and bp.distance_to(e.pos) < 16.0 + e.r:
					e.blade_next = time + 0.5
					_hit(e, float(st.damage) * 0.6, (e.pos - ppos).normalized(), 60.0)
					if class_id == "sorcerer" and int(st.slow) > 0:
						_chill(e)

	# Lightning
	var bolts: int = st.lightning
	if bolts > 0:
		lightning_t -= delta
		if lightning_t <= 0.0:
			lightning_t = 2.0
			var near := _query(ppos, 550.0)
			near.shuffle()
			for i in mini(bolts, near.size()):
				var e: Dictionary = near[i]
				fx.append({"kind": "bolt", "pos": e.pos, "t": 0.0, "dur": 0.25, "color": Color(0.7, 0.85, 1.0)})
				_hit(e, float(st.damage) * 1.5, Vector2.ZERO, 0.0)


func _autoplay_move() -> Vector2:
	# Simple bot used by the --autotest balance check.
	var keep := 80.0 if class_id == "swordsman" else 260.0
	var mv := Vector2.ZERO
	var crowd := 0
	for e in _query(ppos, keep):
		var d: Vector2 = ppos - e.pos
		mv += d.normalized()
		crowd += 1
	var target = _nearest(ppos, 3000.0)
	if crowd == 0 and target != null and ppos.distance_to(target.pos) > keep:
		mv = (target.pos - ppos).normalized()
	elif target == null:
		for d in drops:
			mv = (d.pos - ppos).normalized()
			break
	mv += (WORLD.get_center() - ppos) / 2400.0
	return mv.normalized()


# ---------------------------------------------------------------- attacks

func _sword_slash(radius: float) -> void:
	var n: int = st.count
	var arc := deg_to_rad(float(st.arc))
	var hit := {}
	slash_count += 1
	var wave_rank: int = st.wave
	if wave_rank > 0 and slash_count % (4 - wave_rank) == 0:
		shots.append({"kind": "wave", "pos": ppos + Vector2(0, -12), "vel": paim * 650.0, "dmg": float(st.damage) * 0.8,
			"pierce": 999, "r": 26.0, "life": 0.6, "hit": {}})
	for i in n:
		var a := paim.angle() + TAU * i / n
		fx.append({"kind": "slash", "pos": ppos, "ang": a, "arc": arc, "radius": radius, "t": 0.0, "dur": 0.2,
			"color": Color(0.85, 0.95, 1.0)})
		for e in _query(ppos, radius + 40.0):
			if hit.has(e.id):
				continue
			var to: Vector2 = e.pos - ppos
			var dist := to.length()
			if dist > radius + e.r:
				continue
			if dist > 30.0 and absf(wrapf(to.angle() - a, -PI, PI)) > arc * 0.5:
				continue
			hit[e.id] = true
			_hit(e, float(st.damage), to.normalized(), 90.0)


func _shoot() -> void:
	var n: int = st.count
	for i in n:
		var a := paim.angle() + (i - (n - 1) * 0.5) * 0.13
		var spd: float = st.shot_speed
		shots.append({"kind": "arrow", "pos": ppos + paim * 18.0 + Vector2(0, -15), "vel": Vector2.from_angle(a) * spd,
			"dmg": float(st.damage), "pierce": int(st.pierce), "r": 7.0, "life": float(st.range) / spd + 0.15, "hit": {}})


func _cast() -> void:
	var n: int = st.count
	for i in n:
		var a := paim.angle() + (i - (n - 1) * 0.5) * 0.3
		shots.append({"kind": "orb", "pos": ppos + Vector2(0, -40), "vel": Vector2.from_angle(a) * 520.0,
			"dmg": float(st.damage), "pierce": 0, "r": 11.0, "life": 1.6, "hit": {}, "aoe": 75.0 * float(st.area)})


func use_ability() -> void:
	if ability_t > 0.0 or not RUNNING.has(state):
		return
	ability_t = float(st.ability_cd)
	match class_id:
		"swordsman":
			var r := 190.0 * float(st.area) * float(st.ability_area)
			fx.append({"kind": "ring", "pos": ppos, "radius": r, "t": 0.0, "dur": 0.35, "color": cls.color})
			for e in _query(ppos, r + 40.0):
				if ppos.distance_to(e.pos) < r + e.r:
					_hit(e, float(st.damage) * 3.0, (e.pos - ppos).normalized(), 320.0)
		"shooter":
			# Arrow Rain: the crowd around the nearest enemy (or straight ahead) is struck from above.
			var t = _nearest(ppos, 650.0)
			var center: Vector2 = t.pos if t != null else ppos + paim * 250.0
			var r := 190.0 * float(st.ability_area)
			fx.append({"kind": "rain", "pos": center, "radius": r, "t": 0.0, "dur": 0.45, "color": cls.color})
			for e in _query(center, r + 40.0):
				if center.distance_to(e.pos) < r + e.r:
					_hit(e, float(st.damage) * 3.0, Vector2.ZERO, 0.0, "arrow")
		"sorcerer":
			_explode(ppos, 280.0 * float(st.area) * float(st.ability_area), float(st.damage) * 4.0, 220.0)
	shake = 6.0


func _explode(p: Vector2, radius: float, dmg: float, knock: float = 90.0, color: Color = Color(0, 0, 0, 0), chill: bool = false) -> void:
	fx.append({"kind": "boom", "pos": p, "radius": radius, "t": 0.0, "dur": 0.3, "color": cls.color if color.a == 0.0 else color})
	for e in _query(p, radius + 40.0):
		if p.distance_to(e.pos) < radius + e.r:
			_hit(e, dmg, (e.pos - p).normalized(), knock)
			if chill:
				_chill(e)


func _chill(e: Dictionary) -> void:
	e.slow_t = 2.0
	e.slow = clampf(0.2 + 0.15 * int(st.slow), 0.0, 0.65)


## src "arrow" applies the Shooter's poison.
func _hit(e: Dictionary, dmg: float, dir: Vector2, knock: float, src: String = "") -> void:
	if e.dead:
		return
	var crit := rng.randf() < float(st.crit)
	var amount := dmg * (float(st.crit_mult) if crit else 1.0)
	if src == "arrow" and int(st.poison) > 0:
		e.poison_t = 3.0
		e.poison_dps = maxf(float(e.poison_dps), float(st.damage) * 0.3 * int(st.poison))
	e.hp -= amount
	e.flash = 0.1
	e.kb += dir * knock * (0.2 if e.heavy else 1.0)
	_num(e.pos + Vector2(0, -e.r * 2.2), str(int(round(amount))), Color(1.0, 0.85, 0.3) if crit else Color.WHITE, crit)
	if e.hp <= 0.0:
		_kill(e)


func _kill(e: Dictionary) -> void:
	e.dead = true
	kills += 1
	drops.append({"kind": "xp", "pos": e.pos, "value": float(e.xp), "mag": false, "spd": 150.0, "done": false})
	if e.type == "boss":
		for k in 12:
			drops.append({"kind": "gold", "pos": e.pos + Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 60)),
				"value": 3.0, "mag": false, "spd": 150.0, "done": false})
		shake = 12.0
	elif rng.randf() < 0.12:
		drops.append({"kind": "gold", "pos": e.pos + Vector2(10, 6), "value": float(1 + rng.randi() % 2), "mag": false, "spd": 150.0, "done": false})
	if rng.randf() < 0.012:
		drops.append({"kind": "heart", "pos": e.pos + Vector2(-10, 6), "value": 0.25, "mag": false, "spd": 150.0, "done": false})
	if int(st.kill_heal) > 0:
		hp = minf(float(st.max_hp), hp + float(st.kill_heal))
	fx.append({"kind": "poof", "pos": e.pos, "radius": float(e.r) * 1.6, "t": 0.0, "dur": 0.3, "color": e.color})


func _hurt(amount: float) -> void:
	if invuln > 0.0 or not RUNNING.has(state):
		return
	if rng.randf() < float(st.dodge):
		invuln = 0.25
		_num(ppos + Vector2(0, -55), "Dodge", Color(0.6, 1.0, 0.6), false)
		return
	if shield_ready:
		shield_ready = false
		shield_t = 10.0 - 2.0 * (int(st.shield) - 1)
		invuln = 0.4
		_num(ppos + Vector2(0, -55), "Blocked", Color(0.75, 0.6, 1.0), false)
		fx.append({"kind": "ring", "pos": ppos + Vector2(0, -10), "radius": 50.0, "t": 0.0, "dur": 0.3, "color": cls.color})
		return
	if int(st.thorns) > 0:
		for e in _query(ppos, 110.0):
			if ppos.distance_to(e.pos) < 80.0 + e.r:
				_hit(e, float(st.damage) * int(st.thorns), (e.pos - ppos).normalized(), 160.0)
		fx.append({"kind": "ring", "pos": ppos, "radius": 90.0, "t": 0.0, "dur": 0.25, "color": Color(1.0, 0.5, 0.4)})
	var dmg := amount * (1.0 - minf(0.6, float(st.armor) * 0.04))
	hp -= dmg
	invuln = 0.45
	shake = 8.0
	hurt_flash = 0.25
	_num(ppos + Vector2(0, -55), str(int(ceil(dmg))), Color(1.0, 0.35, 0.35), false)
	if hp <= 0.0:
		if revive_left > 0:
			revive_left -= 1
			hp = float(st.max_hp) * 0.5
			invuln = 2.0
			banner = "Second Wind!"
			banner_t = 1.6
			_explode(ppos, 260.0, float(st.damage) * 5.0, 300.0)
		else:
			hp = 0.0
			_defeat()


# ---------------------------------------------------------------- simulation

func _build_grid() -> void:
	grid.clear()
	for e in enemies:
		var c := Vector2i(int(e.pos.x / CELL), int(e.pos.y / CELL))
		if grid.has(c):
			grid[c].append(e)
		else:
			grid[c] = [e]


func _query(p: Vector2, r: float) -> Array:
	var out: Array = []
	for x in range(int(floor((p.x - r) / CELL)), int(floor((p.x + r) / CELL)) + 1):
		for y in range(int(floor((p.y - r) / CELL)), int(floor((p.y + r) / CELL)) + 1):
			var c := Vector2i(x, y)
			if grid.has(c):
				for e in grid[c]:
					if not e.dead:
						out.append(e)
	return out


func _nearest(p: Vector2, max_d: float):
	var best = null
	var bd := max_d * max_d
	for e in enemies:
		if e.dead:
			continue
		var d2: float = p.distance_squared_to(e.pos)
		if d2 < bd:
			bd = d2
			best = e
	return best


func _update_enemies(delta: float) -> void:
	var lo := WORLD.position + Vector2(20, 20)
	var hi := WORLD.end - Vector2(20, 20)
	for e in enemies:
		if e.dead:
			continue
		var to: Vector2 = ppos - e.pos
		var d := to.length()
		var dir := to / maxf(d, 0.001)
		var want := dir
		e.aim = dir
		match e.type:
			"thrower":
				if d < 260.0:
					want = -dir * 0.5
				elif d < 400.0:
					want = dir.orthogonal() * 0.4
				e.cd -= delta
				if e.cd <= 0.0 and d < 620.0:
					e.cd = 2.4
					eshots.append({"pos": e.pos + Vector2(0, -15), "vel": dir * 330.0, "dmg": e.dmg, "r": 7.0, "life": 2.5,
						"color": Color(0.55, 1.0, 0.45), "spear": true})
			"bomber":
				if d < float(e.r) + PLAYER_R + 10.0:
					e.dead = true
					fx.append({"kind": "boom", "pos": e.pos, "radius": 90.0, "t": 0.0, "dur": 0.35, "color": Color(1.0, 0.6, 0.15)})
					_hurt(e.dmg)
					continue
			"boss":
				e.cd -= delta
				if e.cd <= 0.0:
					e.cd = 3.2
					var off := rng.randf() * TAU
					for i in 14:
						eshots.append({"pos": e.pos + Vector2(0, -40), "vel": Vector2.from_angle(off + TAU * i / 14.0) * 240.0,
							"dmg": e.dmg * 0.6, "r": 9.0, "life": 4.0, "color": Color(1.0, 0.3, 0.3)})
		var speed_mult := 1.0
		if e.slow_t > 0.0:
			e.slow_t -= delta
			speed_mult = 1.0 - float(e.slow)
		if e.poison_t > 0.0:
			e.poison_t -= delta
			e.hp -= e.poison_dps * delta
			if e.hp <= 0.0:
				_kill(e)
				continue
		e.pos += (want * e.speed * speed_mult + e.kb) * delta
		e.kb = e.kb.move_toward(Vector2.ZERO, 1000.0 * delta)
		e.phase += delta * e.speed * 0.07
		e.flash -= delta
		# Separation from neighbours.
		var c := Vector2i(int(e.pos.x / CELL), int(e.pos.y / CELL))
		for x in range(c.x - 1, c.x + 2):
			for y in range(c.y - 1, c.y + 2):
				var cell := Vector2i(x, y)
				if not grid.has(cell):
					continue
				for o in grid[cell]:
					if o.id == e.id or o.dead:
						continue
					var dv: Vector2 = e.pos - o.pos
					var dd := dv.length_squared()
					var rr: float = e.r + o.r
					if dd < rr * rr and dd > 0.01:
						var dl := sqrt(dd)
						e.pos += dv / dl * (rr - dl) * 0.5
		e.pos = e.pos.clamp(lo, hi)
		if e.type != "bomber" and d < float(e.r) + PLAYER_R:
			_hurt(e.dmg)


func _update_shots(delta: float) -> void:
	for s in shots:
		s.life -= delta
		if s.kind == "orb":
			var t = _nearest(s.pos, 320.0)
			if t != null:
				var want: Vector2 = (t.pos - s.pos).normalized() * s.vel.length()
				s.vel = s.vel.lerp(want, minf(1.0, delta * 4.0))
		s.pos += s.vel * delta
		for e in _query(s.pos, float(s.r) + 50.0):
			if s.hit.has(e.id):
				continue
			if s.pos.distance_to(e.pos) < s.r + e.r:
				if s.kind == "orb":
					_explode(s.pos, s.aoe, s.dmg, 90.0, Color(0, 0, 0, 0), int(st.slow) > 0)
					s.life = 0.0
					break
				s.hit[e.id] = true
				_hit(e, s.dmg, s.vel.normalized(), 45.0, "arrow" if s.kind == "arrow" else "")
				if s.kind == "arrow" and int(st.fire) > 0:
					_explode(s.pos, 30.0 + 15.0 * int(st.fire), s.dmg * 0.4, 20.0, Color(1.0, 0.55, 0.15))
				s.pierce -= 1
				if s.pierce < 0:
					s.life = 0.0
					break
	shots = shots.filter(func(s): return s.life > 0.0)
	for s in eshots:
		s.life -= delta
		s.pos += s.vel * delta
		if s.pos.distance_to(ppos + Vector2(0, -10)) < s.r + PLAYER_R:
			_hurt(s.dmg)
			s.life = 0.0
	eshots = eshots.filter(func(s): return s.life > 0.0)


func _update_drops(delta: float) -> void:
	for d in drops:
		var to: Vector2 = ppos - d.pos
		var dist := to.length()
		if magnet_all or dist < float(st.pickup):
			d.mag = true
		if d.mag:
			d.spd += 1400.0 * delta
			d.pos += to.normalized() * minf(dist, d.spd * delta)
			if dist < 24.0:
				d.done = true
				match d.kind:
					"xp":
						_gain_xp(d.value * float(st.xp_mult))
					"gold":
						gold += d.value * float(st.gold_mult)
					"heart":
						hp = minf(float(st.max_hp), hp + float(st.max_hp) * d.value)
	drops = drops.filter(func(d): return not d.done)


func _gain_xp(v: float) -> void:
	xp += v
	while xp >= xp_needed():
		xp -= xp_needed()
		char_level += 1
		pending_levelups += 1


func _update_fx(delta: float) -> void:
	for f in fx:
		f.t += delta
	fx = fx.filter(func(f): return f.t < f.dur)
	for n in nums:
		n.t += delta
		n.pos += Vector2(0, -50) * delta
	nums = nums.filter(func(n): return n.t < 0.7)


func _num(p: Vector2, text: String, col: Color, big: bool) -> void:
	if nums.size() > 45:
		nums.pop_front()
	nums.append({"pos": p + Vector2(rng.randf_range(-8, 8), 0), "text": text, "t": 0.0, "color": col, "big": big})


# ---------------------------------------------------------------- input

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if not RUNNING.has(state):
				return
			if hud.pause_rect().has_point(event.position):
				_pause()
				get_viewport().set_input_as_handled()
				return
			if event.position.distance_to(hud.ability_center()) < 85.0:
				use_ability()
				get_viewport().set_input_as_handled()
				return
			if move_touch == -1:
				move_touch = event.index
				joy_origin = event.position
				joy_vec = Vector2.ZERO
		elif event.index == move_touch:
			move_touch = -1
			joy_vec = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == move_touch:
		var off: Vector2 = event.position - joy_origin
		if off.length() > JOY_RADIUS:
			joy_origin = event.position - off.normalized() * JOY_RADIUS
			off = off.normalized() * JOY_RADIUS
		joy_vec = off / JOY_RADIUS
		if joy_vec.length() < 0.15:
			joy_vec = Vector2.ZERO
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_E:
			use_ability()
		elif event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			if RUNNING.has(state):
				_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and RUNNING.has(state) and not autoplay:
		_pause()


func _release_touch() -> void:
	move_touch = -1
	joy_vec = Vector2.ZERO


# ---------------------------------------------------------------- overlays

func _open_overlay() -> VBoxContainer:
	_close_overlay()
	var root := Control.new()
	root.theme = Game.theme
	overlay_layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := MarginContainer.new()
	root.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 36)
	for side in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 70)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 20)
	m.add_child(v)
	overlay = root
	return v


func _close_overlay() -> void:
	if overlay:
		overlay.queue_free()
		overlay = null


func _roll_choices() -> Array:
	var pool: Array = []
	for u in Data.RUN_UPGRADES:
		var classes: Array = u.classes
		if (classes.is_empty() or classes.has(class_id)) and int(ranks.get(u.id, 0)) < int(u.max):
			pool.append(u)
	pool.shuffle()
	var choices := pool.slice(0, 3)
	var fb := 0
	while choices.size() < 3:
		choices.append(Data.FALLBACK_UPGRADES[fb % Data.FALLBACK_UPGRADES.size()])
		fb += 1
	return choices


func _show_levelup() -> void:
	resume_state = state
	state = "levelup"
	_release_touch()
	if autoplay:
		_pick_upgrade(_roll_choices()[0])
		return
	_build_levelup_overlay(_roll_choices())


func _build_levelup_overlay(choices: Array) -> void:
	var v := _open_overlay()
	v.add_child(UI.label("LEVEL UP!", 60, Color(1.0, 0.85, 0.3), true))
	var sub := "Level %d - choose an upgrade" % (char_level - pending_levelups + 1)
	if pending_levelups > 1:
		sub += "  (%d more waiting)" % (pending_levelups - 1)
	v.add_child(UI.label(sub, 26, Color(0.8, 0.82, 0.9), true))
	for u in choices:
		var r := int(ranks.get(u.id, 0))
		var title: String = u.name
		if int(u.max) < 999:
			title += "   %d/%d" % [r + 1, int(u.max)]
		v.add_child(UI.card(title, u.desc, cls.color, 150, _pick_upgrade.bind(u)))
	if rerolls > 0:
		v.add_child(UI.button("Reroll (%d left)" % rerolls, func():
			rerolls -= 1
			_build_levelup_overlay(_roll_choices()), 80))


func _pick_upgrade(u: Dictionary) -> void:
	ranks[u.id] = int(ranks.get(u.id, 0)) + 1
	match u.id:
		"damage": st.damage *= 1.2
		"atk_speed": st.cooldown /= 1.15
		"vitality":
			st.max_hp += 25.0
			hp = minf(float(st.max_hp), hp + 25.0)
		"move": st.speed *= 1.1
		"magnet": st.pickup *= 1.4
		"regen": st.regen += 1.5
		"crit": st.crit += 0.08
		# Swordsman
		"wide_arc":
			st.arc += 30.0
			st.area *= 1.1
		"twin_slash", "multishot", "multicast": st.count += 1
		"shockwave": st.wave += 1
		"iron_skin": st.armor += 2
		"bloodthirst": st.kill_heal += 1
		"thorns": st.thorns += 1
		"blades", "wisps": st.blades += 1
		"whirl_mastery", "rain_mastery", "nova_mastery":
			st.ability_cd *= 0.85
			st.ability_area *= 1.15
		# Shooter
		"pierce": st.pierce += 1
		"longbow":
			st.range *= 1.15
			st.shot_speed *= 1.15
		"fire_arrows": st.fire += 1
		"poison": st.poison += 1
		"hunters_mark": st.crit_mult += 0.5
		"evasion": st.dodge += 0.08
		# Sorcerer
		"big_blast": st.area *= 1.15
		"frost": st.slow += 1
		"lightning": st.lightning += 1
		"shield":
			st.shield += 1
			if not shield_ready and shield_t <= 0.0:
				shield_ready = true
		"heal": hp = minf(float(st.max_hp), hp + float(st.max_hp) * 0.3)
		"gold": gold += 15.0
	pending_levelups -= 1
	_close_overlay()
	state = resume_state


func _pause() -> void:
	resume_state = state
	state = "paused"
	_release_touch()
	var v := _open_overlay()
	v.add_child(UI.label("Paused", 60, Color.WHITE, true))
	v.add_child(UI.label("%s - Wave %d/%d\n%s level %d" % [level_def.name, wave + 1, waves.size(), cls.name, char_level],
		26, Color(0.8, 0.82, 0.9), true))
	var owned: Array = []
	for u in Data.RUN_UPGRADES:
		if ranks.has(u.id):
			owned.append("%s %d" % [u.name, ranks[u.id]])
	v.add_child(UI.label("Upgrades: " + (", ".join(owned) if not owned.is_empty() else "none yet"), 24, Color(0.7, 0.75, 0.85), true))
	v.add_child(UI.button("Resume", func():
		_close_overlay()
		state = resume_state))
	v.add_child(UI.button("Quit Level (keep gold)", func():
		Game.add_gold(int(gold))
		finished.emit("levels", level_index, class_id)))


func _victory() -> void:
	state = "over"
	var bonus := int(round(float(level_def.gold) * float(st.gold_mult)))
	var total := int(gold) + bonus
	Game.add_gold(total)
	Game.mark_cleared(level_index, class_id)
	if autoplay:
		print("AUTOTEST victory level=%d class=%s char_level=%d kills=%d gold=%d time=%.0fs hp=%.0f" % [level_index, class_id, char_level, kills, total, time, hp])
		finished.emit("quit", level_index, class_id)
		return
	var v := _open_overlay()
	v.add_child(UI.label("Level Complete!", 58, Color(1.0, 0.85, 0.3), true))
	v.add_child(UI.label("%s cleared as %s" % [level_def.name, cls.name], 28, Color.WHITE, true))
	v.add_child(UI.label("Reached character level %d  -  %d kills" % [char_level, kills], 26, Color(0.8, 0.82, 0.9), true))
	v.add_child(UI.label("Gold collected: %d\nCompletion bonus: %d\nTotal: %d gold" % [int(gold), bonus, total], 30, Color(1.0, 0.85, 0.3), true))
	v.add_child(UI.button("Continue", func(): finished.emit("levels", level_index, class_id)))


func _defeat() -> void:
	state = "over"
	Game.add_gold(int(gold))
	if autoplay:
		print("AUTOTEST defeat level=%d class=%s wave=%d/%d char_level=%d kills=%d time=%.0fs" % [level_index, class_id, wave + 1, waves.size(), char_level, kills, time])
		finished.emit("quit", level_index, class_id)
		return
	var v := _open_overlay()
	v.add_child(UI.label("Defeated", 60, Color(1.0, 0.35, 0.35), true))
	v.add_child(UI.label("Fell on wave %d of %d at character level %d" % [wave + 1, waves.size(), char_level], 28, Color.WHITE, true))
	v.add_child(UI.label("You keep the %d gold you collected.\nSpend it on permanent upgrades!" % int(gold), 26, Color(1.0, 0.85, 0.3), true))
	v.add_child(UI.button("Retry", func(): finished.emit("retry", level_index, class_id)))
	v.add_child(UI.button("Back to Levels", func(): finished.emit("levels", level_index, class_id)))


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var vs := get_viewport_rect().size
	var view := Rect2(cam.get_screen_center_position() - vs * 0.5, vs).grow(90)
	var ground: Color = level_def.ground
	draw_rect(WORLD.grow(400), ground.darkened(0.5))
	draw_rect(WORLD, ground)
	var line_col := ground.lightened(0.08)
	var gs := 120.0
	for x in range(int(floor(maxf(view.position.x, 0) / gs)), int(ceil(minf(view.end.x, WORLD.end.x) / gs)) + 1):
		draw_line(Vector2(x * gs, maxf(view.position.y, 0)), Vector2(x * gs, minf(view.end.y, WORLD.end.y)), line_col, 2.0)
	for y in range(int(floor(maxf(view.position.y, 0) / gs)), int(ceil(minf(view.end.y, WORLD.end.y) / gs)) + 1):
		draw_line(Vector2(maxf(view.position.x, 0), y * gs), Vector2(minf(view.end.x, WORLD.end.x), y * gs), line_col, 2.0)
	draw_rect(WORLD, ground.lightened(0.3), false, 8.0)
	var tuft := ground.lightened(0.18)
	for d in decor:
		if not view.has_point(d.pos):
			continue
		var p: Vector2 = d.pos
		var s: float = d.s
		match d.kind:
			0:
				draw_line(p, p + Vector2(-4, -9) * s, tuft, 2.0)
				draw_line(p, p + Vector2(0, -12) * s, tuft, 2.0)
				draw_line(p, p + Vector2(4, -9) * s, tuft, 2.0)
			1:
				draw_circle(p, 5.0 * s, ground.lightened(0.12))
			2:
				draw_circle(p, 3.0 * s, ground.darkened(0.25))

	for d in drops:
		if not view.has_point(d.pos):
			continue
		var p: Vector2 = d.pos
		match d.kind:
			"xp":
				var r := 6.0 + minf(float(d.value), 10.0)
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.7, 0), p + Vector2(0, r), p + Vector2(-r * 0.7, 0)]),
					Color(0.35, 0.75, 1.0) if d.value < 5.0 else Color(0.4, 1.0, 0.6))
			"gold":
				draw_circle(p, 8.0, Color(1.0, 0.8, 0.2))
				draw_circle(p, 4.0, Color(1.0, 0.95, 0.6))
			"heart":
				draw_circle(p + Vector2(-5, -3), 6.0, Color(1.0, 0.3, 0.4))
				draw_circle(p + Vector2(5, -3), 6.0, Color(1.0, 0.3, 0.4))
				draw_colored_polygon(PackedVector2Array([p + Vector2(-10.5, -1), p + Vector2(10.5, -1), p + Vector2(0, 11)]), Color(1.0, 0.3, 0.4))

	for e in enemies:
		if not view.has_point(e.pos):
			continue
		var col: Color = e.color
		if e.slow_t > 0.0:
			col = col.lerp(Color(0.55, 0.8, 1.0), 0.6)
		if e.poison_t > 0.0:
			col = col.lerp(Color(0.3, 0.9, 0.2), 0.4)
		if e.flash > 0.0:
			col = Color.WHITE
		Stick.draw(self, e.pos, e.size, col, e.phase, true, e.aim, e.weapon, sin(e.phase) * 0.3)
		if e.hp < e.max_hp:
			var w: float = 30.0 * maxf(1.0, e.size * 0.8)
			var top: Vector2 = e.pos + Vector2(-w * 0.5, -48.0 * e.size)
			draw_rect(Rect2(top, Vector2(w, 5)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(top, Vector2(w * clampf(e.hp / e.max_hp, 0.0, 1.0), 5)), Color(1.0, 0.3, 0.3))

	# Player
	var pc: Color = cls.color
	draw_arc(ppos + Vector2(0, 19), 22, 0, TAU, 28, Color(pc, 0.7), 3.0, true)
	var blink := invuln > 0.0 and int(time * 20.0) % 2 == 0
	var body := Color(0.97, 0.97, 1.0, 0.45 if blink else 1.0)
	var swing := 0.0
	if swing_t > 0.0:
		swing = lerpf(1.4, -1.4, 1.0 - swing_t / 0.18) if class_id == "swordsman" else swing_t / 0.3
	if shield_ready:
		draw_arc(ppos + Vector2(0, -8), 40, 0, TAU, 32, Color(pc, 0.55), 3.0, true)
	Stick.draw(self, ppos, 1.25, body, pphase, moving, paim, cls.weapon, swing, pc)

	var blades: int = st.blades
	for i in blades:
		var bp := ppos + Vector2.from_angle(blade_angle + TAU * i / blades) * 85.0 * float(st.area)
		if class_id == "sorcerer":
			draw_circle(bp, 13.0, Color(pc, 0.3))
			draw_circle(bp, 7.0, Color(0.95, 0.85, 1.0))
		else:
			var bd := Vector2.from_angle(blade_angle * 3.0 + i)
			draw_line(bp - bd * 16, bp + bd * 16, Color(0.85, 0.9, 1.0), 5.0, true)
			draw_line(bp - bd * 16, bp - bd * 9, pc, 6.0, true)

	for s in shots:
		if s.kind == "orb":
			draw_circle(s.pos, s.r + 6.0, Color(pc, 0.3))
			draw_circle(s.pos, s.r, pc)
		elif s.kind == "wave":
			var wa: float = s.vel.angle()
			draw_arc(s.pos - s.vel.normalized() * 14.0, 30.0, wa - 1.0, wa + 1.0, 14, Color(0.85, 0.95, 1.0, 0.85), 7.0, true)
		else:
			_draw_arrow(s.pos, s.vel.normalized(), Color(1.0, 0.55, 0.15) if int(st.fire) > 0 else Color(0.9, 0.85, 0.75),
				Color(0.4, 1.0, 0.3) if int(st.poison) > 0 else pc)
	for s in eshots:
		if s.get("spear", false):
			var sd: Vector2 = s.vel.normalized()
			draw_line(s.pos - sd * 22.0, s.pos, Color(0.55, 0.4, 0.22), 3.0, true)
			draw_colored_polygon(PackedVector2Array([s.pos + sd * 8.0, s.pos + sd.orthogonal() * 4.0, s.pos - sd.orthogonal() * 4.0]), Color(0.85, 0.88, 0.9))
		else:
			draw_circle(s.pos, s.r + 3.0, Color(s.color, 0.35))
			draw_circle(s.pos, s.r, s.color)

	for f in fx:
		var k: float = f.t / f.dur
		var c: Color = f.color
		match f.kind:
			"slash":
				draw_arc(f.pos + Vector2(0, -12), f.radius * (0.75 + 0.25 * k), f.ang - f.arc * 0.5, f.ang + f.arc * 0.5, 18,
					Color(c, 0.85 * (1.0 - k)), 12.0 * (1.0 - k) + 2.0, true)
			"ring":
				draw_arc(f.pos, f.radius * (0.3 + 0.7 * k), 0, TAU, 48, Color(c, 1.0 - k), 14.0 * (1.0 - k) + 2.0, true)
			"boom":
				draw_circle(f.pos, f.radius * (0.4 + 0.6 * k), Color(c, 0.4 * (1.0 - k)))
				draw_arc(f.pos, f.radius * (0.4 + 0.6 * k), 0, TAU, 40, Color(c, 0.9 * (1.0 - k)), 4.0, true)
			"rain":
				var rr: float = f.radius
				var center: Vector2 = f.pos
				for j in 22:
					var off := Vector2(rng.randf_range(-rr, rr), rng.randf_range(-rr, rr)) * 0.8
					if off.length() > rr:
						continue
					var drop := 60.0 * (1.0 - k)
					draw_line(center + off + Vector2(4, -drop - 26), center + off + Vector2(0, -drop), Color(0.9, 0.85, 0.75, 1.0 - k), 2.5, true)
				draw_arc(center, rr, 0, TAU, 40, Color(c, 0.6 * (1.0 - k)), 3.0, true)
			"poof":
				draw_arc(f.pos, f.radius * (0.5 + k), 0, TAU, 16, Color(c, 0.7 * (1.0 - k)), 3.0, true)
			"bolt":
				var pts := PackedVector2Array()
				var p: Vector2 = f.pos
				for j in 7:
					pts.append(p + Vector2((rng.randf() - 0.5) * 40.0 if j > 0 and j < 6 else 0.0, -420.0 + 70.0 * j))
				draw_polyline(pts, Color(c, 1.0 - k), 4.0, true)
				draw_circle(p, 22.0 * (1.0 - k), Color(c, 0.5))

	var font := ThemeDB.fallback_font
	for n in nums:
		var a: float = 1.0 - n.t / 0.7
		var size := 30 if n.big else 22
		draw_string_outline(font, n.pos - Vector2(40, 0), n.text, HORIZONTAL_ALIGNMENT_CENTER, 80, size, 4, Color(0, 0, 0, a))
		draw_string(font, n.pos - Vector2(40, 0), n.text, HORIZONTAL_ALIGNMENT_CENTER, 80, size, Color(n.color, a))


func _draw_arrow(p: Vector2, d: Vector2, head: Color, fletch: Color) -> void:
	draw_line(p - d * 24.0, p, Color(0.6, 0.45, 0.28), 3.0, true)
	draw_colored_polygon(PackedVector2Array([p + d * 8.0, p + d.orthogonal() * 4.5, p - d.orthogonal() * 4.5]), head)
	var back := p - d * 24.0
	draw_line(back, back - d * 6.0 + d.orthogonal() * 4.0, fletch, 2.0, true)
	draw_line(back, back - d * 6.0 - d.orthogonal() * 4.0, fletch, 2.0, true)


func boss_enemy():
	for e in enemies:
		if e.type == "boss" and not e.dead:
			return e
	return null
