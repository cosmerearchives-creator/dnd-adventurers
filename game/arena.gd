extends Node2D
## One round: the platform, the lava, every spell, and this device's controls.
## The arena is centred on (0, 0).

signal finished(result: String)  # "won", "lost" or "quit"

const Data = preload("res://data.gd")
const Actor = preload("res://actor.gd")
const Brain = preload("res://brain.gd")
const Art = preload("res://art.gd")
const Hud = preload("res://hud.gd")
const UI = preload("res://ui.gd")
const Layer = preload("res://layer.gd")
const Practice = preload("res://practice.gd")

const START_RADIUS := 345.0
const MIN_RADIUS := 140.0
const SHRINK_AFTER := 18.0
const SHRINK_SPEED := 4.0
const LAVA_DPS := 24.0
const INTRO := 1.8

var round_index := 0
var loadouts: Array = []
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

# Touch controls: left stick moves, right stick turns, spell buttons fire where you face.
var touch_mode := false
var stick_id := -1
var stick_origin := Vector2.ZERO
var stick_vec := Vector2.ZERO
var aim_stick_id := -1
var aim_stick_origin := Vector2.ZERO
var aim_stick_vec := Vector2.ZERO
var aim_frac := 0.75  # how far Blink reaches, set by how far the right stick is pushed
var held_slots := {}  # touch index -> spell slot


func _ready() -> void:
	touch_mode = DisplayServer.is_touchscreen_available()
	_spawn_team()
	if practice:
		intro_t = 0.0
		_spawn_dummies()
	else:
		_spawn_enemies()
	# Slow-changing scenery sits behind the actors and is only repainted now and then.
	lava_layer = Layer.new()
	lava_layer.show_behind_parent = true
	lava_layer.painter = func(c): Art.lava(c, time + INTRO - maxf(0.0, intro_t))
	add_child(lava_layer)
	platform_layer = Layer.new()
	platform_layer.show_behind_parent = true
	platform_layer.painter = func(c): Art.platform(c, radius, START_RADIUS, time + INTRO - maxf(0.0, intro_t))
	add_child(platform_layer)
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	hud = Hud.new()
	hud.arena = self
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _spawn_team() -> void:
	for i in (1 if practice else 3):
		var a := Actor.new()
		a.team = 0
		a.title = Data.TEAM_NAMES[i]
		a.color = Data.TEAM_COLORS[i]
		a.spells = loadouts[i].spells.duplicate()
		a.levels = loadouts[i].levels.duplicate()
		a.hp = Data.WIZARD_HP
		a.max_hp = Data.WIZARD_HP
		a.pos = Vector2(-150, 0) if practice else Vector2(-210, (i - 1) * 110)
		a.skill = 0.55
		a.control = "local" if i == 0 and not autoplay else "ai"
		if i == 0:
			me = a
		actors.append(a)


func _spawn_enemies() -> void:
	var def: Dictionary = Data.ROUNDS[round_index]
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var list: Array = []
	for i in int(def.get("rivals", 0)):
		var a := Actor.new()
		a.title = "Rival"
		a.color = [Color(0.85, 0.25, 0.3), Color(0.75, 0.3, 0.75), Color(0.9, 0.45, 0.2)][i % 3]
		var lo := Data.empty_loadout()
		for slot in 4:
			# The first rivals only carry a bolt and a blast.
			if slot < 2 or round_index >= 3:
				var pool := Data.spells_in(slot)
				lo.spells[slot] = pool[rng.randi() % pool.size()]
				lo.levels[slot] = def.level
		a.spells = lo.spells
		a.levels = lo.levels
		a.hp = 55.0 + 5.0 * round_index
		a.skill = def.skill
		list.append(a)
	if def.get("archmage", false):
		var boss := Actor.new()
		boss.title = "Ashen Archmage"
		boss.color = Color(0.45, 0.4, 0.5)
		boss.spells = ["ember", "star", "blink", "mirror"]
		boss.levels = [3, 3, 2, 2]
		boss.hp = 320.0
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


func boss_actor():
	for a in actors:
		if a.alive and (a.kind == "warden" or a.title == "Ashen Archmage"):
			return a
	return null


# ---------------------------------------------------------------- simulation

## Runs once per drawn frame, so motion stays smooth on 90 and 120 Hz screens.
## A fixed 60 Hz step would show the same picture on some frames and jump on others.
func _process(delta: float) -> void:
	delta = minf(delta, 1.0 / 30.0)  # a long hitch must not teleport anyone
	lava_age += delta
	platform_age += delta
	if lava_age > 0.12:
		lava_age = 0.0
		lava_layer.queue_redraw()
	if platform_age > 0.12 or absf(radius - drawn_radius) > 0.6:
		platform_age = 0.0
		drawn_radius = radius
		platform_layer.queue_redraw()
	if paused:
		return
	if intro_t > 0.0:
		intro_t -= delta
		queue_redraw()
		return
	time += delta
	if time > SHRINK_AFTER and end_t < 0.0 and not practice:
		radius = maxf(MIN_RADIUS, radius - SHRINK_SPEED * delta)
	if me.control == "local":
		_read_local()
	for a in actors:
		if a.alive:
			if a.control == "ai":
				a.move = Vector2.ZERO
				Brain.think(a, self, delta)
			_update_actor(a, delta)
	_separate()
	_update_shots(delta)
	_update_zones(delta)
	for f in fx:
		f.t -= delta
	fx = fx.filter(func(f): return f.t > 0.0)
	for n in nums:
		n.t -= delta
		n.pos.y -= 40.0 * delta
	nums = nums.filter(func(n): return n.t > 0.0)
	shake = maxf(0.0, shake - delta * 30.0)
	cam.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	if practice:
		_practice_upkeep(delta)
	else:
		_check_end(delta)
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
		if a.alive:
			if a.team == 0:
				mine = true
			else:
				theirs = true
	if not theirs or not mine:
		result = "won" if mine else "lost"
		end_t = 1.6
		Game.sfx("win" if mine else "lose")


func _update_actor(a, delta: float) -> void:
	a.anim += delta
	a.hurt_t = maxf(0.0, a.hurt_t - delta)
	a.slow_t = maxf(0.0, a.slow_t - delta)
	a.mirror_t = maxf(0.0, a.mirror_t - delta)
	a.stone_t = maxf(0.0, a.stone_t - delta)
	for i in 4:
		a.cds[i] = maxf(0.0, a.cds[i] - delta)
	for c in a.casts:
		_cast(a, c[0], c[1])
	a.casts.clear()
	var walk: Vector2 = a.move * a.speed * (0.45 if a.slow_t > 0.0 else 1.0)
	if a.rush_t > 0.0:
		a.rush_t -= delta
		walk = a.rush_dir * 760.0
		for o in actors:
			if o.alive and o.team != a.team and not a.rush_hit.has(o) and a.pos.distance_to(o.pos) < a.radius + o.radius + 8.0:
				a.rush_hit[o] = true
				var lv: int = a.levels[2]
				hit(o, _dmg("rush", lv), a.rush_dir * _kb("rush", lv), a)
	a.pos += (walk + a.knock) * delta
	a.knock *= exp(-3.0 * delta)
	if a.pos.length() > radius:
		var burn: float = LAVA_DPS
		if a.kind == "warden":
			burn *= 0.7
		elif a.kind != "wizard":
			burn *= 2.0
		a.hp -= burn * delta
		if practice and a.team == 0:
			a.hp = a.max_hp
		a.lava_t -= delta
		if a.lava_t <= 0.0:
			a.lava_t = 0.12
			fx.append({"kind": "spark", "pos": a.pos + Vector2(randf_range(-12, 12), randf_range(-6, 10)), "t": 0.4, "max": 0.4, "color": Color(1.0, 0.75, 0.2), "r": 4.0})
		a.pos = a.pos.limit_length(START_RADIUS + 60.0)
		if a.hp <= 0.0:
			_die(a)


func _separate() -> void:
	for i in actors.size():
		var a = actors[i]
		if not a.alive:
			continue
		for j in range(i + 1, actors.size()):
			var b = actors[j]
			if not b.alive:
				continue
			var d: Vector2 = b.pos - a.pos
			var overlap: float = a.radius + b.radius - d.length()
			if overlap > 0.0:
				var push: Vector2 = d.normalized() * overlap * 0.5 if d.length() > 0.01 else Vector2(overlap, 0)
				a.pos -= push
				b.pos += push


func hit(a, dmg: float, kb: Vector2, _from) -> void:
	if not a.alive or end_t >= 0.0:
		return
	if a.stone_t > 0.0:
		dmg *= 0.5
		kb = Vector2.ZERO
	a.hp -= dmg
	a.since_hit = 0.0
	if practice and a.team == 0:
		a.hp = a.max_hp
	# The more hurt you are, the further you fly.
	var hurt: float = 1.0 + (1.0 - clampf(a.hp / a.max_hp, 0.0, 1.0)) * 0.9
	a.knock += kb * hurt * (1.0 - a.resist)
	a.hurt_t = 0.18
	if dmg >= 1.0:
		nums.append({"pos": a.pos + Vector2(randf_range(-10, 10), -30), "text": str(int(round(dmg))), "t": 0.6,
			"color": Color(1, 0.5, 0.45) if a.team == 0 else Color.WHITE})
	if a == me:
		shake = maxf(shake, 6.0)
	Game.sfx("hit")
	if a.hp <= 0.0:
		_die(a)


func _die(a) -> void:
	a.alive = false
	a.hp = 0.0
	for i in 14:
		var off := Vector2.from_angle(TAU * i / 14.0) * randf_range(8, 40)
		fx.append({"kind": "spark", "pos": a.pos + off, "t": 0.6, "max": 0.6, "color": Art.tint(a), "r": 6.0})
	Game.sfx("die")


func _dmg(id: String, level: int) -> float:
	return Data.SPELLS[id].dmg * (1.0 + 0.25 * (level - 1))


func _kb(id: String, level: int) -> float:
	return Data.SPELLS[id].kb * (1.0 + 0.12 * (level - 1))


func cooldown(id: String, level: int) -> float:
	return Data.SPELLS[id].cd * (1.0 - 0.1 * (level - 1))


func _cast(a, slot: int, aim: Vector2) -> void:
	var id: String = a.spells[slot]
	if id == "" or a.cds[slot] > 0.0:
		return
	var s: Dictionary = Data.SPELLS[id]
	var lv: int = a.levels[slot]
	a.cds[slot] = cooldown(id, lv)
	if a.team == 1:
		a.cds[slot] *= 1.35
	var dir: Vector2 = (aim - a.pos).normalized()
	if dir == Vector2.ZERO:
		dir = a.facing
	a.facing = dir
	match id:
		"ember", "rime", "spark":
			_shoot(a, id, lv, dir)
		"sickle":
			var p := _shoot(a, id, lv, dir.rotated(-0.55))
			p.curve = 1.7
			p.life = 1.5
			p.boomerang = true
		"gale":
			for i in 5:
				_shoot(a, id, lv, dir.rotated((i - 2) * 0.22))
		"tether":
			var p := _shoot(a, id, lv, dir)
			p.pull = true
		"quake":
			_cone(a, dir, s.range + 15.0 * (lv - 1), _dmg(id, lv), _kb(id, lv), s.color)
		"star":
			var p := _shoot(a, id, lv, dir)
			p.blast = 90.0 + 8.0 * (lv - 1)
		"briar":
			var p := _shoot(a, id, lv, dir)
			p.seed = 78.0 + 8.0 * (lv - 1)
			p.zdmg = _dmg(id, lv)
			p.dmg = 0.0
		"blink":
			# No aim means "get me to safety".
			var to: Vector2 = -a.pos if aim == Vector2.ZERO else aim - a.pos
			_ring(a.pos, 30.0, s.color)
			a.pos += to.limit_length(s.range + 30.0 * (lv - 1))
			a.knock = Vector2.ZERO
			_ring(a.pos, 30.0, s.color)
		"rush":
			if aim == Vector2.ZERO:
				dir = -a.pos.normalized()
			a.rush_dir = dir
			a.rush_t = 0.32
			a.rush_hit = {}
			a.knock = Vector2.ZERO
		"mirror":
			a.mirror_t = 1.1 + 0.25 * (lv - 1)
		"stone":
			a.stone_t = 2.4 + 0.5 * (lv - 1)
			a.knock = Vector2.ZERO
		"mend":
			_ring(a.pos, s.range, s.color)
			for o in actors:
				if o.alive and o.team == a.team and a.pos.distance_to(o.pos) <= s.range + o.radius:
					var heal := minf(_dmg(id, lv), o.max_hp - o.hp)
					o.hp += heal
					if heal >= 1.0:
						nums.append({"pos": o.pos + Vector2(0, -30), "text": "+%d" % int(heal), "t": 0.7, "color": Color(0.5, 1.0, 0.6)})
	Game.sfx("cast")


func _shoot(a, id: String, lv: int, dir: Vector2) -> Dictionary:
	var s: Dictionary = Data.SPELLS[id]
	var p := {"pos": a.pos + dir * (a.radius + s.r), "vel": dir * s.speed, "team": a.team, "from": a, "id": id,
		"dmg": _dmg(id, lv), "kb": _kb(id, lv), "r": s.r, "life": s.range / s.speed, "color": s.color,
		"curve": 0.0, "boomerang": false, "pull": false, "hit": {}, "blast": 0.0, "seed": 0.0, "zdmg": 0.0}
	shots.append(p)
	return p


## A monster's projectile.
func spit(a, dir: Vector2, speed: float, dmg: float, kb: float) -> void:
	shots.append({"pos": a.pos + dir * a.radius, "vel": dir * speed, "team": a.team, "from": a, "id": "spit",
		"dmg": dmg, "kb": kb, "r": 10.0, "life": 2.2, "color": Color(0.75, 0.35, 0.95),
		"curve": 0.0, "boomerang": false, "pull": false, "hit": {}, "blast": 0.0, "seed": 0.0, "zdmg": 0.0})


## A warned area that strikes after a delay.
func slam(a, pos: Vector2, r: float, delay: float, dmg: float, kb: float) -> void:
	zones.append({"kind": "slam", "pos": pos, "r": r, "delay": delay, "max": delay, "team": a.team,
		"dmg": dmg, "kb": kb, "from": a, "color": Color(1.0, 0.25, 0.2)})


func _ring(pos: Vector2, r: float, color: Color) -> void:
	fx.append({"kind": "ring", "pos": pos, "r": r, "t": 0.35, "max": 0.35, "color": color})


## A wide wedge of force in front of the caster.
func _cone(a, dir: Vector2, reach: float, dmg: float, kb: float, color: Color) -> void:
	fx.append({"kind": "cone", "pos": a.pos, "dir": dir, "r": reach, "t": 0.3, "max": 0.3, "color": color})
	shake = maxf(shake, 6.0)
	Game.sfx("boom")
	for o in actors:
		if not o.alive or o.team == a.team:
			continue
		var to: Vector2 = o.pos - a.pos
		if to.length() > reach + o.radius:
			continue
		# Wide enough that a foe's body still counts when its center is just outside the wedge.
		var slack: float = asin(clampf(o.radius / maxf(to.length(), 1.0), 0.0, 1.0))
		if absf(dir.angle_to(to)) <= 0.8 + slack:
			hit(o, dmg, to.normalized() * kb, a)


func _blast(pos: Vector2, r: float, team: int, dmg: float, kb: float, from, color: Color) -> void:
	_ring(pos, r, color)
	shake = maxf(shake, 7.0)
	Game.sfx("boom")
	for o in actors:
		if o.alive and o.team != team and pos.distance_to(o.pos) <= r + o.radius:
			var away: Vector2 = (o.pos - pos).normalized()
			if away == Vector2.ZERO:
				away = Vector2.RIGHT
			hit(o, dmg, away * kb, from)


func _update_shots(delta: float) -> void:
	var keep: Array = []
	for p in shots:
		p.life -= delta
		if p.boomerang:
			if p.life < 0.75 and p.from.alive:
				var back: Vector2 = (p.from.pos - p.pos).normalized() * p.vel.length()
				p.vel = p.vel.lerp(back, minf(1.0, 7.0 * delta))
				if p.curve != 0.0:
					p.curve = 0.0
					p.hit = {}
				if p.pos.distance_to(p.from.pos) < 24.0:
					continue
		if p.curve != 0.0:
			p.vel = p.vel.rotated(p.curve * delta)
		p.pos += p.vel * delta
		var gone := false
		for o in actors:
			if not o.alive or o.team == p.team or p.hit.has(o) or p.pos.distance_to(o.pos) > p.r + o.radius:
				continue
			p.hit[o] = true
			if o.mirror_t > 0.0:
				p.team = o.team
				p.from = o
				p.vel = -p.vel
				p.curve = 0.0
				p.boomerang = false
				p.life = 0.9
				p.hit = {}
				_ring(o.pos, o.radius + 16.0, Color(0.8, 0.95, 1.0))
				break
			var push: Vector2 = p.vel.normalized()
			if p.pull and p.from.alive:
				push = (p.from.pos - o.pos).normalized()
			if p.id == "rime":
				o.slow_t = 2.0
			if p.blast > 0.0:
				_blast(p.pos, p.blast, p.team, p.dmg, p.kb, p.from, p.color)
				gone = true
				break
			if p.seed > 0.0:
				_plant(p)
				gone = true
				break
			hit(o, p.dmg, push * p.kb, p.from)
			if p.id != "sickle":
				gone = true
				_ring(p.pos, p.r * 2.2, p.color)
				break
		if not gone and p.life > 0.0:
			keep.append(p)
		elif not gone and p.seed > 0.0:
			_plant(p)
		elif not gone and p.blast > 0.0:
			_ring(p.pos, 20.0, p.color)
	shots = keep


## A thorn seed takes root where it stopped.
func _plant(p: Dictionary) -> void:
	zones.append({"kind": "briar", "pos": p.pos, "r": p.seed, "delay": 3.0, "max": 3.0, "team": p.team,
		"dmg": p.zdmg, "kb": 0.0, "from": p.from, "color": p.color, "tick": 0.0})
	_ring(p.pos, p.seed * 0.5, p.color)


func _update_zones(delta: float) -> void:
	var keep: Array = []
	for z in zones:
		z.delay -= delta
		if z.kind == "briar":
			z.tick -= delta
			for o in actors:
				if o.alive and o.team != z.team and z.pos.distance_to(o.pos) <= z.r:
					o.slow_t = maxf(o.slow_t, 0.25)
					o.knock *= exp(-5.0 * delta)
					if z.tick <= 0.0:
						hit(o, z.dmg * 0.5, Vector2.ZERO, z.from)
			if z.tick <= 0.0:
				z.tick = 0.5
		elif z.delay <= 0.0:
			# A monster's slam is cancelled if it dies while winding up.
			if z.from.alive or z.from.kind == "wizard":
				_blast(z.pos, z.r, z.team, z.dmg, z.kb, z.from, z.color)
		if z.delay > 0.0:
			keep.append(z)
	zones = keep


# ---------------------------------------------------------------- controls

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
	me.move = v.normalized() if v != Vector2.ZERO else stick_vec
	if touch_mode:
		# Moving never turns you. Only the right stick does, and you keep the heading when you let go.
		if aim_stick_vec.length() > 0.15:
			me.facing = aim_stick_vec.normalized()
		for slot in held_slots.values():
			if me.cds[slot] <= 0.0:
				me.casts.append([slot, facing_aim(slot)])
	else:
		var m := get_global_mouse_position()
		if m.distance_to(me.pos) > 8.0:
			me.facing = (m - me.pos).normalized()
		# Holding a button keeps casting whenever the spell is ready.
		var held := [
			Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_Q),
			Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_physical_key_pressed(KEY_E),
			Input.is_physical_key_pressed(KEY_SPACE),
			Input.is_physical_key_pressed(KEY_R) or Input.is_physical_key_pressed(KEY_F),
		]
		for slot in 4:
			if held[slot] and me.cds[slot] <= 0.0:
				me.casts.append([slot, m])


## Where a touch cast lands: straight ahead along the way you are facing.
func facing_aim(slot: int) -> Vector2:
	var id: String = me.spells[slot]
	# Steps taken from the lava edge go back toward the middle instead.
	if (id == "blink" or id == "rush") and me.pos.length() > radius - 30.0:
		return Vector2.ZERO
	var reach: float = Data.SPELLS[id].range
	if id == "blink":
		reach *= aim_frac
	return me.pos + me.facing * reach


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		touch_mode = false
		if event.physical_keycode == KEY_ESCAPE:
			toggle_pause()
	elif event is InputEventMouseButton and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
		touch_mode = false
		if hud.pause_rect().has_point(event.position):
			toggle_pause()
	elif event is InputEventScreenTouch:
		touch_mode = true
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
		elif event.index == aim_stick_id:
			var d: Vector2 = event.position - aim_stick_origin
			if d.length() > 90.0:
				aim_stick_origin = event.position - d.limit_length(90.0)
			aim_stick_vec = (d / 60.0).limit_length(1.0)
			aim_frac = clampf(aim_stick_vec.length(), 0.3, 1.0)


func _touch_down(index: int, p: Vector2) -> void:
	if paused:
		return
	if hud.pause_rect().has_point(p):
		toggle_pause()
		return
	for slot in 4:
		if me.spells[slot] != "" and p.distance_to(hud.button_center(slot)) < hud.button_radius(slot) + 14.0:
			held_slots[index] = slot
			return
	if p.x < get_viewport_rect().size.x * 0.45:
		if stick_id == -1:
			stick_id = index
			stick_origin = p
			stick_vec = Vector2.ZERO
	elif aim_stick_id == -1:
		aim_stick_id = index
		aim_stick_origin = p
		aim_stick_vec = Vector2.ZERO


func _touch_up(index: int) -> void:
	held_slots.erase(index)
	if index == stick_id:
		stick_id = -1
		stick_vec = Vector2.ZERO
	elif index == aim_stick_id:
		aim_stick_id = -1
		aim_stick_vec = Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not autoplay and not paused and is_inside_tree():
		toggle_pause()


func toggle_pause() -> void:
	paused = not paused
	stick_id = -1
	stick_vec = Vector2.ZERO
	aim_stick_id = -1
	aim_stick_vec = Vector2.ZERO
	held_slots.clear()
	if not paused:
		if pause_layer:
			pause_layer.queue_free()
			pause_layer = null
		return
	open_menu()


## The pause menu. The practice range's version also lets you change spells.
func open_menu() -> void:
	if pause_layer:
		pause_layer.queue_free()
	pause_layer = CanvasLayer.new()
	pause_layer.layer = 10
	add_child(pause_layer)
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
	if practice:
		Practice.fill(self, v)
		return
	v.custom_minimum_size.x = 420
	v.add_child(UI.label("Paused", 56, Color.WHITE, true))
	v.add_child(UI.button("Resume", toggle_pause))
	v.add_child(UI.button("Give Up Run", func(): finished.emit("quit")))


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	for z in zones:
		Art.zone(self, z)
	if me.alive and me.control == "local":
		_draw_aim()
	var order := actors.filter(func(a): return a.alive)
	order.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	for a in order:
		Art.actor(self, a, a == me, a.pos.length() > radius)
	for p in shots:
		Art.shot(self, p)
	for f in fx:
		var k: float = f.t / f.max
		if f.kind == "ring":
			draw_circle(f.pos, f.r * (1.0 - k * 0.5), Color(f.color, 0.22 * k))
			draw_arc(f.pos, f.r * (1.0 - k * 0.5), 0, TAU, 48, Color(f.color, k), 4.0, true)
		elif f.kind == "cone":
			_draw_cone(f.pos, f.dir, f.r * (1.0 - k * 0.3), Color(f.color, 0.55 * k))
		else:
			draw_circle(f.pos, f.r * k, Color(f.color, k))
	var font := ThemeDB.fallback_font
	for n in nums:
		draw_string_outline(font, n.pos - Vector2(30, 0), n.text, HORIZONTAL_ALIGNMENT_CENTER, 60, 19, 5, Color(0, 0, 0, 0.8))
		draw_string(font, n.pos - Vector2(30, 0), n.text, HORIZONTAL_ALIGNMENT_CENTER, 60, 19, n.color)


func _draw_aim() -> void:
	var f: Vector2 = me.facing
	# A small arrow always shows which way you are facing.
	var tip: Vector2 = me.pos + f * 58.0
	var white := Color(1, 1, 1, 0.75)
	draw_line(me.pos + f * 36.0, tip, white, 3.0, true)
	draw_line(tip, tip - f.rotated(0.55) * 13.0, white, 3.0, true)
	draw_line(tip, tip - f.rotated(-0.55) * 13.0, white, 3.0, true)
	var slot := 0
	var target: Vector2
	if touch_mode:
		for held_slot in held_slots.values():
			slot = held_slot
		target = facing_aim(slot)
		if target == Vector2.ZERO:
			return
	else:
		target = get_global_mouse_position()
	var id: String = me.spells[slot]
	if id == "":
		return
	var s: Dictionary = Data.SPELLS[id]
	var col := Color(s.color, 0.45)
	var dir: Vector2 = (target - me.pos).normalized()
	if dir == Vector2.ZERO:
		dir = f
	var shot_like: bool = s.has("speed")
	var end: Vector2 = me.pos + (dir * s.range if shot_like else (target - me.pos).limit_length(s.range))
	if id == "quake":
		_draw_cone(me.pos, dir, s.range, Color(s.color, 0.2))
		return
	draw_line(me.pos, end, col, 4.0, true)
	if id == "mend":
		draw_arc(me.pos, s.range, 0, TAU, 48, col, 3.0, true)
	elif id == "star":
		draw_arc(end, 90.0, 0, TAU, 48, Color(s.color, 0.2), 2.0, true)
	elif id == "briar":
		draw_arc(end, 78.0, 0, TAU, 48, Color(s.color, 0.3), 2.0, true)
	else:
		draw_circle(end, 7.0, col)


func _draw_cone(origin: Vector2, dir: Vector2, reach: float, color: Color) -> void:
	var pts := PackedVector2Array([origin])
	for i in 13:
		pts.append(origin + dir.rotated(-0.8 + 1.6 * i / 12.0) * reach)
	draw_colored_polygon(pts, color)
	draw_line(origin, pts[1], Color(color, 0.9), 2.0, true)
	draw_line(origin, pts[13], Color(color, 0.9), 2.0, true)


# ---------------------------------------------------------------- practice range

func _spawn_dummies() -> void:
	for spot in [Vector2(130, 0), Vector2(230, -120), Vector2(230, 120)]:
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
		for i in 4:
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
		for i in 4:
			a.cds[i] = 0.0
	me.pos = Vector2(-150, 0)
	me.knock = Vector2.ZERO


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
		for slot in 4:
			var pool := Data.spells_in(slot)
			a.spells[slot] = pool[rng.randi() % pool.size()]
			a.levels[slot] = practice_level
		a.hp = 70.0
		a.skill = 0.5
		a.pos = Vector2(250, 0)
		list.append(a)
	for a in list:
		a.team = 1
		a.max_hp = a.hp
		a.facing = Vector2.LEFT
		actors.append(a)
