extends RefCounted
## Computer control for allies, rival wizards and monsters.

const Data = preload("res://data.gd")
const Orchid = preload("res://orchid.gd")
const Bosses = preload("res://bosses.gd")
const HIDDEN_SIGHT := 95.0  # how close you must be to notice a bug in hiding


static func think(a, arena, delta: float) -> void:
	# Adventure monsters sleep until someone comes close.
	if arena.adventure and a.team == 1 and not a.awake:
		a.move = Vector2.ZERO
		if a.going_home:
			var back: Vector2 = a.home - a.pos
			if back.length() < 40.0:
				a.going_home = false
			else:
				a.move = arena.map.steer(a, back.normalized(), {"pos": a.home})
				return
		# Looking around is checked a few times a second, not every frame.
		a.think_t -= delta
		if a.think_t <= 0.0:
			a.think_t = 0.2
			for o in arena.actors:
				# A leaf does not wake anyone until they are nearly touching it.
				var sight: float = minf(a.aggro, HIDDEN_SIGHT) if o.cloak_t > 0.0 else a.aggro
				if o.alive and o.team == 0 and o.pos.distance_to(a.pos) < sight:
					arena.wake(a)
					break
		return
	if a.kind == "wizard":
		_wizard(a, arena, delta)
	elif a.kind == "errand":
		_errand(a, arena, delta)
	else:
		_monster(a, arena, delta)


static func nearest_foe(a, arena):
	var best = null
	var bd := INF
	for o in arena.actors:
		if o.alive and o.team != a.team and o.kind != "errand" and not ((o.hidden or o.cloak_t > 0.0) and a.pos.distance_to(o.pos) > HIDDEN_SIGHT):
			var d: float = a.pos.distance_squared_to(o.pos)
			if not arena.map.on_floor(o.pos):
				d *= 1.4
			if d < bd:
				bd = d
				best = o
	return best


## Where a foe in the adventure looks for someone who has hidden: where it last saw them, else its home.
static func search_spot(a) -> Vector2:
	return a.seen if a.seen.is_finite() else a.home


## Goes to that spot, then pokes about near it.
static func _search(a) -> Vector2:
	var to: Vector2 = search_spot(a) - a.pos
	if to.length() > 90.0:
		return to.normalized()
	return Vector2.from_angle(a.anim * 0.7 + a.strafe * 2.0) * 0.5


## A summoned ant: walks to the nearest foe, uses its summoner's melee once, then burrows away.
## It also leaves, without having struck, when its time runs out.
static func _errand(a, arena, delta: float) -> void:
	if a.burrow_t > 0.0:
		return
	a.life -= delta
	if a.struck:
		a.done_t -= delta
		a.move = Vector2.ZERO
		if a.done_t <= 0.0:
			arena.burrow(a)
		return
	if a.life <= 0.0:
		arena.burrow(a)
		return
	var t = nearest_foe(a, arena)
	if t == null:
		a.move = Vector2.ZERO
		return
	var to: Vector2 = t.pos - a.pos
	a.move = to.normalized()
	var id: String = a.spells[Data.MELEE]
	if id == "":
		arena.burrow(a)
		return
	var reach: float = float(Data.ABILITIES[id].range) * 0.75 + t.radius
	if to.length() < reach and a.facing.dot(to.normalized()) > 0.8 and a.cds[Data.MELEE] <= 0.0:
		a.casts.append([Data.MELEE, t.pos])
		a.struck = true
		a.done_t = 0.4


static func _threat(a, arena):
	for p in arena.shots:
		if p.team == a.team and not p.get("wild", false):
			continue
		var to: Vector2 = a.pos - p.pos
		if to.length() < 190.0 and p.vel.normalized().dot(to.normalized()) > 0.9:
			return p
	return null


static func _wizard(a, arena, delta: float) -> void:
	var t = nearest_foe(a, arena)
	# In the adventure, allies only fight what is near them and otherwise stay with the leader.
	if arena.adventure and a.team == 0 and a != arena.me:
		if t != null and a.pos.distance_to(t.pos) > 520.0:
			t = null
	a.think_t -= delta
	if a.think_t <= 0.0:
		a.think_t = 0.5 + randf() * 0.9
		a.strafe = -a.strafe if randf() < 0.45 else a.strafe
	if t == null:
		if arena.adventure and a.team == 0:
			var leader = arena.me if arena.me.alive and a != arena.me else null
			if leader != null:
				var gap: Vector2 = leader.pos - a.pos
				a.move = gap.normalized() if gap.length() > 130.0 else Vector2.ZERO
			return
		a.move = _search(a) if arena.adventure else -a.pos.limit_length(1.0)
		return
	a.seen = t.pos
	var to: Vector2 = t.pos - a.pos
	var dist := to.length()
	var dir := to.normalized()
	var want: float = 210.0 + (60.0 if a.hp < a.max_hp * 0.4 else 0.0)
	var mv: Vector2 = dir.orthogonal() * a.strafe * 0.8 + dir * clampf((dist - want) / 90.0, -1.0, 1.0)
	var threat = _threat(a, arena)
	if threat != null:
		var side: Vector2 = threat.vel.normalized().orthogonal()
		if side.dot(a.pos - threat.pos) < 0.0:
			side = -side
		mv = mv.lerp(side, a.skill)
	for z in arena.zones:
		if z.team != a.team and a.pos.distance_to(z.pos) < z.r + 20.0:
			mv += (a.pos - z.pos).normalized() * (1.0 + a.skill)
	var off: bool = not arena.map.on_floor(a.pos)
	if off:
		mv = (arena.map.nearest_floor(a.pos) - a.pos).normalized() * 3.0
	else:
		var close: Vector2 = arena.map.edge_push(a.pos, 30.0)
		mv += close * 2.5 if close != Vector2.ZERO else arena.map.edge_push(a.pos, 80.0) * 1.2
	mv += Bosses.dodge(a, arena.boss_ref, arena)
	a.move = mv.limit_length(1.0)

	# Abilities. Weaker wizards hesitate and aim worse.
	a.attack_t -= delta
	var sloppy: float = (1.0 - a.skill) * 70.0
	var err := Vector2(randf_range(-sloppy, sloppy), randf_range(-sloppy, sloppy))
	# Out of the circle: step toward the middle (a zero aim means "go to safety").
	if off and _ready_spell(a, Data.MOVEMENT):
		a.casts.append([Data.MOVEMENT, arena.map.nearest_floor(a.pos)])
		return
	if _ready_spell(a, Data.SHIELD):
		var sb: Dictionary = Data.ABILITIES[a.spells[Data.SHIELD]]
		var wanted: bool = (threat != null and randf() < a.skill * 0.25) or (a.hp < a.max_hp * 0.35 and dist < 170.0 and randf() < 0.05)
		if sb.kind == "counter":
			# Raise the claws so the window opens just as the blow lands: better players time it better.
			wanted = false
			if threat != null and threat.vel.length() > 1.0:
				var arrives: float = a.pos.distance_to(threat.pos) / threat.vel.length()
				var lead: float = sb.wind + sb.window * 0.5
				wanted = absf(arrives - lead) < 0.1 + (1.0 - a.skill) * 0.25 and randf() < 0.5
			elif dist < 90.0 and randf() < 0.02 * a.skill:
				wanted = true
		# A push is for foes close by; a mending cloak for when hurt.
		if sb.has("push") and dist < sb.push[0] and randf() < 0.1:
			wanted = true
		if sb.has("heal") and a.hp < a.max_hp * 0.6 and randf() < 0.1:
			wanted = true
		if wanted:
			a.casts.append([Data.SHIELD, a.pos])
	if _ready_spell(a, Data.UTILITY) and randf() < 0.2:
		var ub: Dictionary = Data.ABILITIES[a.spells[Data.UTILITY]]
		if ub.kind == "cloak":
			# Vanish while closing in, so the first blow lands from hiding.
			if dist > 160.0 and dist < 520.0 and a.cloak_t <= 0.0:
				a.casts.append([Data.UTILITY, t.pos])
		elif dist < ub.range + 20.0 or ((ub.has("reflect") or ub.has("taken")) and threat != null and a.pos.distance_to(threat.pos) < ub.range) or (ub.has("heal") and _ally_hurt(a, arena, ub.range, 0.65)):
			a.casts.append([Data.UTILITY, t.pos])
	if _ready_spell(a, Data.ULTIMATE):
		var ult: Dictionary = Data.ABILITIES[a.spells[Data.ULTIMATE]]
		var go := false
		match ult.kind:
			"beam":
				go = dist < ult.range * 0.9
			"twister":
				go = dist < 330.0
			"field":
				go = dist < ult.range or _ally_hurt(a, arena, ult.range, 0.55)
			_:
				go = dist < ult.range * 0.85
		if go and randf() < 0.3:
			if ult.kind in ["nova", "field", "swarm", "dose", "cocoon"]:
				a.casts.append([Data.ULTIMATE, t.pos])  # all round: nothing to line up
			elif a.aim_slot != Data.ULTIMATE:
				_start_aim(a, Data.ULTIMATE, t, Vector2.ZERO)
	if a.aim_slot >= 0:
		_line_up(a, arena, delta, threat)
		return
	if a.attack_t > 0.0:
		return
	# Nothing to shoot at through a wall: keep walking round it.
	if arena.map.blocked(a.pos, t.pos):
		return
	var choices: Array = []
	if _ready_spell(a, Data.PRIMARY) and dist < Data.ABILITIES[a.spells[Data.PRIMARY]].range + 30.0:
		choices.append(Data.PRIMARY)
		choices.append(Data.PRIMARY)
	if _ready_spell(a, Data.SECONDARY) and dist < Data.ABILITIES[a.spells[Data.SECONDARY]].range * 0.9:
		choices.append(Data.SECONDARY)
		choices.append(Data.SECONDARY)
	if _ready_spell(a, Data.MELEE) and dist < Data.ABILITIES[a.spells[Data.MELEE]].range + t.radius:
		choices.append(Data.MELEE)
		choices.append(Data.MELEE)
		choices.append(Data.MELEE)
	if choices.is_empty():
		return
	_start_aim(a, choices[randi() % choices.size()], t, err)
	_line_up(a, arena, delta, threat)


static func _start_aim(a, slot: int, t, error: Vector2) -> void:
	a.aim_slot = slot
	a.aim_who = t
	a.aim_error = error
	a.aim_t = 0.9


## A computer bug can only attack the way it faces, like anyone else: it walks towards where
## it wants the attack to go until it has turned that way, then lets fly.
static func _line_up(a, arena, delta: float, threat) -> void:
	var t = a.aim_who
	a.aim_t -= delta
	if t == null or not t.alive or a.aim_t <= 0.0 or not _ready_spell(a, a.aim_slot):
		a.aim_slot = -1
		a.attack_t = maxf(a.attack_t, 0.2)
		return
	var spell: Dictionary = Data.ABILITIES[a.spells[a.aim_slot]]
	var dist: float = a.pos.distance_to(t.pos)
	var aim: Vector2 = t.pos + a.aim_error
	if spell.has("speed"):
		aim += t.move * t.speed * (dist / spell.speed) * a.skill
	var want: Vector2 = (aim - a.pos).normalized()
	var close_enough: float = 0.6 if spell.kind == "melee" else 0.12
	if absf(a.facing.angle_to(want)) <= close_enough:
		# Your allies hold fire when one of you is in the way; rivals only as far as their skill goes.
		var line: Vector2 = a.pos + a.facing * a.pos.distance_to(aim)
		if (a.team == 0 or randf() < a.skill) and _friend_in_way(a, arena, spell, line):
			a.attack_t = 0.15
		else:
			a.casts.append([a.aim_slot, line])
			a.attack_t = lerpf(1.3, 0.25, a.skill) * (0.6 + randf() * 0.8)
		a.aim_slot = -1
		return
	# Getting out of the way of a shot, or off bad ground, comes before turning to aim.
	var busy: bool = threat != null and randf() < a.skill
	var ahead: Vector2 = a.pos + want * 45.0
	if not busy and arena.map.on_floor(ahead) and not arena.map.burning(ahead):
		a.move = want


## Would this attack catch a teammate, on the way there or in its blast?
static func _friend_in_way(a, arena, spell: Dictionary, aim: Vector2) -> bool:
	var dir: Vector2 = (aim - a.pos).normalized()
	var far: float = a.pos.distance_to(aim)
	for o in arena.actors:
		if o == a or not o.alive or o.team != a.team or o.kind != "wizard":
			continue
		var to: Vector2 = o.pos - a.pos
		var along := to.dot(dir)
		if spell.has("speed"):
			if along > 0.0 and along < far and absf(to.cross(dir)) < o.radius + spell.get("r", 8.0) + 6.0:
				return true
			if o.pos.distance_to(aim) < spell.get("blast", 0.0) + o.radius:
				return true
		elif along > 0.0 and to.length() < spell.get("range", 60.0) + o.radius and absf(dir.angle_to(to)) < 1.1:
			return true
	return false


## Is a teammate (or the caster) hurt and close enough to be worth a heal?
static func _ally_hurt(a, arena, within: float, fraction: float) -> bool:
	for o in arena.actors:
		if o.alive and o.team == a.team and o.kind == "wizard" and o.hp < o.max_hp * fraction and a.pos.distance_to(o.pos) < within:
			return true
	return false


static func _ready_spell(a, slot: int) -> bool:
	return a.spells[slot] != "" and a.cds[slot] <= 0.0


const SWOOP_TIME := 1.15
const SWOOP_SPEED := 360.0

## The Ember Moth hangs back out of reach, over lava if it can, then swoops low over you and shakes
## burning dust from its wings all the way. It has to come close to do it, which is your chance.
static func _moth(a, arena, delta: float, dir: Vector2, dist: float) -> void:
	var m: Dictionary = a.mind
	if m.get("swoop", 0.0) > 0.0:
		m.swoop -= delta
		a.facing = m.dir
		a.pos += m.dir * SWOOP_SPEED * delta
		m.shed = m.get("shed", 0.0) - delta
		if m.shed <= 0.0:
			m.shed = 0.13
			arena.shed_dust(a)
		return
	if m.get("ready", false):
		# The windup is over. It flies where you were when it made up its mind.
		m.ready = false
		m.swoop = SWOOP_TIME
		m.shed = 0.0
		return
	a.facing = dir
	var round_: Vector2 = dir.orthogonal() * a.strafe
	a.move = ((dir if dist > 260.0 else (-dir if dist < 190.0 else Vector2.ZERO)) + round_ * 0.7).limit_length(1.0)
	if a.attack_t <= 0.0 and dist < 330.0:
		a.attack_t = (2.6 + randf()) * Data.PACE_MONSTER
		a.windup = 0.6
		m.ready = true
		m.dir = dir
		a.move = Vector2.ZERO


## The Mole Cricket digs towards you, out of reach, bursts up on a marked spot, and then has to walk
## about in the open for a while before it can dig again.
static func _cricket(a, arena, delta: float, t, dir: Vector2, dist: float) -> void:
	var m: Dictionary = a.mind
	m.t = m.get("t", 0.0) - delta
	a.facing = dir
	match m.get("state", "up"):
		"up":
			a.move = dir if dist > a.radius + t.radius + 4.0 else Vector2.ZERO
			if dist < a.radius + t.radius + 8.0 and a.attack_t <= 0.0 and t.level <= a.level + 0.35:
				a.attack_t = 1.4 * Data.PACE_MONSTER
				arena.hit(t, 6.0, dir * 320.0, a)
			if m.t <= 0.0 and dist < 480.0 and dist > 90.0 and absf(a.level - t.level) < 0.3:
				m.state = "dig"
				m.t = 2.6
				a.under = true
				arena._ring(a.pos, 44.0, Color(0.75, 0.6, 0.42))
		"dig":
			a.move = dir * 2.1
			if dist < 46.0 or m.t <= 0.0:
				m.state = "burst"
				m.t = 0.6
				arena.slam(a, a.pos, 72.0, 0.6, 11.0, 520.0)
		"burst":
			a.move = Vector2.ZERO
			if m.t <= 0.0:
				a.under = false
				m.state = "up"
				m.t = 4.5 + randf() * 1.5


const FAN_REACH := 250.0
const FAN_HALF := 0.55

## The Gale Lacewing hurts little by itself, but the gust from its wings throws you a long way.
static func _lacewing(a, arena, _delta: float, t, dir: Vector2, dist: float) -> void:
	var m: Dictionary = a.mind
	if m.get("ready", false):
		m.ready = false
		arena._ring(a.pos, 60.0, Color(0.8, 1.0, 0.95))
		Game.sfx("hit")
		for o in arena.actors:
			var to: Vector2 = o.pos - a.pos
			if o.alive and o.team != a.team and to.length() < FAN_REACH and absf(to.angle_to(m.dir)) < FAN_HALF and o.hop.is_empty():
				arena.hit(o, 4.0, m.dir * 820.0, a)
		return
	a.facing = dir
	a.move = ((dir if dist > 210.0 else (-dir if dist < 140.0 else Vector2.ZERO)) + dir.orthogonal() * a.strafe * 0.8).limit_length(1.0)
	if a.attack_t <= 0.0 and dist < FAN_REACH * 0.85:
		a.attack_t = (2.4 + randf()) * Data.PACE_MONSTER
		a.windup = 0.8
		m.ready = true
		m.dir = dir
		a.move = Vector2.ZERO


## The Click Beetle snaps itself into the air and comes down on a marked spot, stunning whoever is there.
static func _clicker(a, arena, delta: float, t, dir: Vector2, dist: float) -> void:
	var m: Dictionary = a.mind
	if m.get("fly", 0.0) > 0.0:
		m.fly -= delta
		var k: float = clampf(1.0 - m.fly / 0.6, 0.0, 1.0)
		a.pos = m.from.lerp(m.to, k)
		a.lift = sin(k * PI) * 95.0
		a.placed = arena.map.height(a.pos) < 0.0
		a.rush_t = 0.06
		if m.fly <= 0.0:
			a.rush_t = 0.0
			a.placed = false
			a.attack_t = (2.2 + randf()) * Data.PACE_MONSTER
			if t.pos.distance_to(a.pos) < 66.0 + t.radius and t.dodge_t <= 0.0:
				arena.map.stun(t, 0.8, arena)
		return
	if m.get("ready", false):
		m.ready = false
		m.fly = 0.6
		m.from = a.pos
		Game.sfx("hit")
		return
	a.facing = dir
	a.move = dir if dist > 70.0 else dir.orthogonal() * a.strafe * 0.5
	if a.attack_t <= 0.0 and dist < 330.0 and arena.map.height(t.pos) >= 0.0:
		a.windup = 0.45
		m.ready = true
		m.to = t.pos
		arena.slam(a, t.pos, 66.0, 1.05, 10.0, 380.0)
		a.move = Vector2.ZERO


static func _monster(a, arena, delta: float) -> void:
	a.move = Vector2.ZERO
	if a.kind == "dummy" or a.kind == "egg" or a.kind == "falseflower":
		return
	if Bosses.of(a) != null:
		Bosses.of(a).think(a, arena, delta, nearest_foe(a, arena))
		return
	a.attack_t -= delta
	if a.kind == "mound":
		if a.attack_t <= 0.0:
			a.attack_t = 5.5
			arena.breed(a)
		return
	var t = nearest_foe(a, arena)
	if t == null:
		# Everyone is hiding: prowl about until something turns up.
		a.move = _search(a) if arena.adventure else Vector2.from_angle(a.anim * 0.7 + a.strafe * 2.0) * 0.5 - a.pos / 600.0
		return
	a.seen = t.pos
	var to: Vector2 = t.pos - a.pos
	var dist := to.length()
	var dir := to.normalized()
	if a.kind == "cricket":
		_cricket(a, arena, delta, t, dir, dist)
		return
	if a.windup > 0.0:
		a.windup -= delta
		return
	if a.kind == "lacewing":
		_lacewing(a, arena, delta, t, dir, dist)
		return
	if a.kind == "clicker":
		_clicker(a, arena, delta, t, dir, dist)
		return
	if a.kind == "emoth":
		_moth(a, arena, delta, dir, dist)
		return
	a.facing = dir
	match a.kind:
		"imp":
			a.move = (dir + dir.orthogonal() * sin(a.anim * 3.0) * 0.5).limit_length(1.0)
			if dist < a.radius + t.radius + 6.0 and a.attack_t <= 0.0 and t.level <= a.level + 0.35:
				a.attack_t = 1.1 * Data.PACE_MONSTER
				arena.hit(t, 5.0, dir * 340.0, a)
		"spitter":
			if dist > 270.0:
				a.move = dir
			elif dist < 170.0:
				a.move = -dir
			else:
				a.move = dir.orthogonal() * a.strafe * 0.5
			if a.attack_t <= 0.0 and dist < 380.0:
				a.attack_t = (2.4 + randf()) * Data.PACE_MONSTER
				arena.spit(a, dir, 250.0, 8.0, 320.0)
		"brute":
			a.move = dir if dist > 55.0 else Vector2.ZERO
			if a.attack_t <= 0.0 and dist < 90.0:
				a.attack_t = 2.6 * Data.PACE_MONSTER
				a.windup = 0.8
				arena.slam(a, a.pos + dir * 45.0, 80.0, 0.8, 15.0, 620.0)
		"warden":
			a.move = dir if dist > 90.0 else Vector2.ZERO
			if a.attack_t <= 0.0:
				a.attack_t = 3.2 * Data.PACE_MONSTER
				if dist < 150.0:
					a.windup = 1.0
					arena.slam(a, a.pos, 150.0, 1.0, 18.0, 700.0)
				elif randf() < 0.5:
					for i in 10:
						arena.spit(a, Vector2.from_angle(TAU * i / 10.0 + a.anim), 210.0, 9.0, 330.0)
				else:
					a.windup = 0.4
					for o in arena.actors:
						if o.alive and o.team == 0:
							arena.slam(a, o.pos, 72.0, 1.1, 14.0, 520.0)
	if not arena.adventure and arena.map.shapes.is_empty() and a.pos.length() > arena.radius - a.radius - 6.0 and a.move.dot(a.pos) > 0.0:
		a.move = a.move.slide(a.pos.normalized())
