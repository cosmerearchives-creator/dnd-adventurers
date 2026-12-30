extends RefCounted
## Computer control for allies, rival wizards and monsters.

const Wildlife = preload("res://wildlife.gd")
const Data = preload("res://data.gd")
const Orchid = preload("res://orchid.gd")
const Bosses = preload("res://bosses.gd")
const Maps = preload("res://maps.gd")
const Silk = preload("res://silk.gd")
static var skip: PackedStringArray = PackedStringArray()   # tests only: parts of Medium and Hard to switch off, to see what each is worth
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
		if a.roams and not a.alert:
			_patrol(a, arena)
		# Looking around is checked a few times a second, not every frame.
		a.think_t -= delta
		if a.think_t <= 0.0:
			a.think_t = 0.2
			var far: float = a.aggro if arena.sky == null else a.aggro * arena.sky.sight(arena, a)
			for o in arena.actors:
				# A leaf does not wake anyone until they are nearly touching it.
				var sight: float = minf(far, HIDDEN_SIGHT) if o.cloak_t > 0.0 else far
				if o.alive and o.team == 0 and o.pos.distance_to(a.pos) < sight:
					arena.wake(a)
					break
			if a.wary and not a.awake:
				_watch(a, arena)
		return
	if a.kind == "wizard":
		_wizard(a, arena, delta)
	elif a.kind == "errand":
		_errand(a, arena, delta)
	else:
		_monster(a, arena, delta)


## A camp out in the open walks a small round together, one corner every few seconds.
static func _patrol(a, arena) -> void:
	var corner := (int(arena.map.time / 7.0) + absi(hash(a.camp))) % 4
	var goal: Vector2 = a.home + Vector2.from_angle(corner * TAU / 4.0) * 170.0
	if a.pos.distance_to(goal) < 30.0:
		return
	a.move = arena.map.steer(a, a.pos.direction_to(goal), {"pos": goal}) * 0.4
	if a.kind != "wizard" and a.move != Vector2.ZERO:
		a.facing = a.move.normalized()


## Its ground: just outside the range at which it attacks, it stops, faces you and warns.
static func _watch(a, arena) -> void:
	var close = null
	for o in arena.actors:
		if o.alive and o.team == 0 and o.cloak_t <= 0.0 and o.pos.distance_to(a.pos) < a.aggro * 1.5:
			close = o
			break
	if close == null:
		a.alert = false
		return
	if not a.alert:
		a.alert = true
		arena.say(a.pos, "!", Color(1.0, 0.8, 0.25))
	# Rival bugs turn only by walking, so they hold still; wild ones turn to face you.
	if a.kind != "wizard":
		a.facing = a.pos.direction_to(close.pos)


static func nearest_foe(a, arena):
	var best = null
	var bd := INF
	for o in arena.actors:
		if o.alive and o.team != a.team and o.kind != "errand" and not ((o.hidden or o.cloak_t > 0.0) and a.pos.distance_to(o.pos) > HIDDEN_SIGHT):
			# Allies fight what is fighting; they do not go waking the country.
			if a.team == 0 and a.has_meta("faction") and (not o.awake or a.pos.distance_to(o.pos) > 420.0):
				continue
			var d: float = a.pos.distance_squared_to(o.pos)
			if o.kind == "sappod":
				d *= 0.3  # the pods come first: they feed her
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
	var reach := 260.0 if tier_of(a, arena) >= 2 else 190.0   # Hard sees a shot coming sooner
	for p in arena.shots:
		if p.team == a.team and not p.get("wild", false):
			continue
		var to: Vector2 = a.pos - p.pos
		if to.length() < reach and p.vel.normalized().dot(to.normalized()) > 0.9:
			return p
	return null


## Which of the three settings governs this wizard: bosses always play as they were written.
static func tier_of(a, arena) -> int:
	if a.boss():
		return 0
	return int(arena.tiers[a.team]) if not arena.tiers.is_empty() else int(arena.diff.tier)


## Medium and Hard: the foe worth hitting. Near, hurt and already someone's target all count.
static func pick_target(a, arena):
	var near = nearest_foe(a, arena)
	if near == null:
		return null
	var nd: float = a.pos.distance_to(near.pos)
	var best = near
	var bs := INF
	for o in arena.actors:
		if not o.alive or o.team == a.team or o.kind == "errand" or ((o.hidden or o.cloak_t > 0.0) and a.pos.distance_to(o.pos) > HIDDEN_SIGHT):
			continue
		var d: float = a.pos.distance_to(o.pos)
		if d > nd * 1.7 + 80.0 or not arena.map.on_floor(o.pos):
			continue
		var score: float = d * (0.55 + 0.45 * clampf(o.hp / maxf(o.max_hp, 1.0), 0.0, 1.0))
		if o.kind != "wizard":
			score *= 1.15   # a bug before its pets
		for friend in arena.actors:
			if friend != a and friend.alive and friend.team == a.team and friend.aim_who == o:
				score *= 0.8   # a friend is already on it
				break
		if score < bs:
			bs = score
			best = o
	return best


## Trace a short knockback arc. Integrate the same exponential drag as Arena,
## sampling the actual terrain so a wall or narrow hole changes the result.
static func _pit_score(arena, t, dir: Vector2, force: float, steps: int) -> float:
	var hurt: float = 1.0 + 0.9 * (1.0 - clampf(t.hp / t.max_hp, 0.0, 1.0))
	var guard: float = t.guard_shove if t.guard_t > 0.0 else 1.0
	var v: Vector2 = t.knock + dir * force * hurt * (1.0 - t.resist) * guard
	var p: Vector2 = t.pos
	var walk: Vector2 = t.move * t.speed if t.root_t <= 0.0 else Vector2.ZERO
	var decay := exp(-3.0 / 30.0)
	for i in steps:
		if v.length() <= arena.PIT_SHOVE:
			break
		var wind: Vector2 = arena.map.wind_at(p) * Maps.GALE_PUSH * (1.0 - t.resist * 0.7)
		var next := p + (v + wind + walk * maxf(0.0, 1.0 - i / 6.0)) / 30.0
		var h: float = arena.map.height(next)
		if h > t.level + Maps.STEP or arena.map.solid_at(next, t.radius) != null:
			break
		if h < 0.0:
			return 1.0 - i * 0.035
		p = next
		v *= decay
	return 0.0


## Only immediate, outward attacks qualify. A twister throws much later,
## and a dash moves the attacker as well. Keep their ordinary tactics.
static func _pit_slot(a, arena, t, dir: Vector2, tier: int) -> int:
	var dist: float = a.pos.distance_to(t.pos)
	if t.flies() or t.kind == "warden" or t.shield_hp > 0.0 or t.rush_t > 0.0 or arena.map.blocked(a.pos, t.pos):
		return -1
	var best := -1
	var score := 0.0
	for slot in [Data.PRIMARY, Data.SECONDARY, Data.MELEE, Data.UTILITY, Data.ULTIMATE, Data.SHIELD]:
		if not _ready_spell(a, slot):
			continue
		var ab: Dictionary = Data.ABILITIES[a.spells[slot]]
		var force := float(ab.get("kb", 0.0))
		var reach := float(ab.get("range", 0.0))
		if slot == Data.SHIELD and ab.has("push"):
			reach = ab.push[0]
			force = ab.push[1]
		elif ab.kind in ["melee", "pulse", "nova"]:
			reach += t.radius
		elif ab.kind not in ["shot", "beam"]:
			continue
		if dist > reach or force <= 0.0:
			continue
		var value := _pit_score(arena, t, dir, force, 6 if tier == 1 else 18)
		if ab.kind == "shot":
			value *= 1.0 / (1.0 + dist / maxf(1.0, ab.speed))
		if value > score:
			best = slot
			score = value
	return best


## Refresh a few times a second rather than tracing every spell every frame.
## Store only an ID so the plan cannot retain a dead actor.
static func _plan_pit(a, arena, tier: int) -> void:
	a.pit_target = 0
	a.pit_side = 0.0
	var best := INF
	for o in arena.actors:
		if not o.alive or o.team == a.team or o.kind == "errand":
			continue
		var d: float = a.pos.distance_to(o.pos)
		if d > 500.0 or ((o.hidden or o.cloak_t > 0.0) and d > HIDDEN_SIGHT):
			continue
		var dir: Vector2 = (o.pos - a.pos).normalized()
		for angle in ([0.0, 0.55, -0.55] if tier >= 2 else [0.0]):
			var cost: float = d + absf(angle) * 950.0
			if cost >= best or _pit_slot(a, arena, o, dir.rotated(angle), tier) < 0:
				continue
			best = cost
			a.pit_target = o.get_instance_id()
			a.pit_side = signf(angle)


static func _wizard(a, arena, delta: float) -> void:
	var tier: int = tier_of(a, arena)
	if not a.tuned:
		a.tuned = true
		if arena.test_skill >= 0.0:
			a.skill = arena.test_skill
		if tier > 0:
			a.skill = clampf(a.skill + Data.DIFFICULTY[tier].skill_bonus, 0.0, 1.0)
	# Mid-cast it stands and keeps its aim on the foe; a bent shot keeps the line it planned.
	if a.casting >= 0:
		var mark = nearest_foe(a, arena)
		a.move = a.facing
		if a.casting != Data.MOVEMENT:
			a.move = Vector2.ZERO if a.cast_curve != 0.0 or mark == null else a.pos.direction_to(mark.pos)
		return
	a.curve_in = 0.0   # an attack bends only when it is aimed to
	var t = pick_target(a, arena) if tier >= 1 and not skip.has("target") else nearest_foe(a, arena)
	var pit := false
	if tier >= 1 and not arena.adventure and arena.map.deadly() and not skip.has("pit"):
		a.pit_timer -= delta
		if a.pit_timer <= 0.0:
			a.pit_timer = 0.2 if tier >= 2 else 0.4
			_plan_pit(a, arena, tier)
		if a.pit_target != 0:
			for o in arena.actors:
				if o.get_instance_id() == a.pit_target and o.alive and not ((o.hidden or o.cloak_t > 0.0) and a.pos.distance_to(o.pos) > HIDDEN_SIGHT):
					t = o
					pit = true
					break
	# In the adventure, allies only fight what is near them and otherwise stay with the leader.
	if arena.adventure and a.team == 0 and a != arena.me:
		if t != null and a.pos.distance_to(t.pos) > 520.0:
			t = null
	a.think_t -= delta
	if a.think_t <= 0.0:
		a.think_t = 0.5 + randf() * 0.9
		a.strafe = -a.strafe if randf() < 0.45 else a.strafe
		if tier >= 2 and t != null and not skip.has("flank"):
			a.strafe = _flank_side(a, arena, t, a.strafe)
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
	if tier >= 1 and not skip.has("stand"):
		want = _stand_off(a, t)
	var mv: Vector2 = dir.orthogonal() * a.strafe * 0.8 + dir * clampf((dist - want) / 90.0, -1.0, 1.0)
	if pit and tier >= 2:
		# Move opposite the desired rotation of the outgoing push.
		var flank: Vector2 = dir.orthogonal() * a.pit_side
		var step: Vector2 = a.pos + flank * 65.0
		if arena.map.height(step) >= 0.0 and not arena.map.burning(step) and arena.map.solid_at(step, a.radius) == null:
			mv = flank + dir * clampf((dist - want) / 90.0, -0.4, 0.4)
	if tier >= 1 and a.hp < a.max_hp * 0.4 and not skip.has("heal"):
		var cure = _heal_spot(a, arena)
		if cure != null:
			mv = mv * 0.3 + (cure - a.pos).normalized() * 1.2
	var threat = _threat(a, arena)
	if threat != null:
		var side: Vector2 = threat.vel.normalized().orthogonal()
		if side.dot(a.pos - threat.pos) < 0.0:
			side = -side
		mv = mv.lerp(side, a.skill)
	for z in arena.zones:
		if z.team != a.team and z.kind != "dew" and a.pos.distance_to(z.pos) < z.r + 20.0:
			mv += (a.pos - z.pos).normalized() * (1.0 + a.skill)
	mv += Silk.steer(a, arena)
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
	if pit and not off and a.aim_slot < 0 and a.attack_t <= 0.0:
		var finish := _pit_slot(a, arena, t, dir, tier)
		if finish >= 0:
			var ability: Dictionary = Data.ABILITIES[a.spells[finish]]
			if finish == Data.SHIELD or ability.kind in ["pulse", "nova"]:
				a.casts.append([finish, t.pos])
				a.attack_t = 0.2
			else:
				_start_aim(a, finish, t, err)
				_line_up(a, arena, delta, threat)
			a.pit_timer = 0.0
			return
	if _ready_spell(a, Data.SHIELD):
		var sb: Dictionary = Data.ABILITIES[a.spells[Data.SHIELD]]
		var wanted: bool = (threat != null and randf() < a.skill * (0.6 if tier >= 2 else 0.25)) or (a.hp < a.max_hp * 0.35 and dist < 170.0 and randf() < 0.05)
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
	if tier >= 1 and not skip.has("dash") and _ready_spell(a, Data.MOVEMENT) and a.aim_slot < 0:
		var mb: Dictionary = Data.ABILITIES[a.spells[Data.MOVEMENT]]
		if mb.kind == "dash" and not mb.has("side"):
			var away: float = a.facing.dot(-dir)
			# Hurt and facing away from a close foe: run. A hitter far off and faced: close in.
			if a.hp < a.max_hp * 0.35 and dist < 230.0 and away > 0.8 and randf() < 0.3:
				a.casts.append([Data.MOVEMENT, a.pos])
			elif _melee_forward(a) and dist > 260.0 and dist < 480.0 and a.facing.dot(dir) > 0.93 and a.hp > a.max_hp * 0.5 and randf() < 0.15:
				a.casts.append([Data.MOVEMENT, t.pos])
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
	# Hard: a foe behind a shield is not worth a shot.
	if tier >= 2 and t.shield_hp > 0.0 and not skip.has("shield"):
		a.attack_t = 0.25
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


## Where a computer wizard wants to stand: a hitter close, a shooter at its gun's reach.
static func _stand_off(a, t) -> float:
	var far := 210.0
	var gun: String = a.spells[Data.PRIMARY]
	if gun != "":
		far = clampf(Data.ABILITIES[gun].range * 0.62, 130.0, 270.0)
	if _melee_forward(a) and a.hp > a.max_hp * 0.45:
		var blade: Dictionary = Data.ABILITIES[a.spells[Data.MELEE]]
		return maxf(blade.range * 0.6 + t.radius * 0.3, 55.0) if a.cds[Data.MELEE] <= 0.8 else far * 0.75
	return far + (50.0 if a.hp < a.max_hp * 0.4 else 0.0)


## Does this kit hit harder up close than from afar?
static func _melee_forward(a) -> bool:
	var id: String = a.spells[Data.MELEE]
	if id == "":
		return false
	var blade: Dictionary = Data.ABILITIES[id]
	var gun: String = a.spells[Data.PRIMARY]
	return gun == "" or (blade.lo + blade.hi) * 0.5 > (Data.ABILITIES[gun].lo + Data.ABILITIES[gun].hi) * 0.5 * 1.8


## A flower, spring or fruit worth a walk when hurt, or null.
static func _heal_spot(a, arena):
	var best = null
	var bd := 460.0
	for f in arena.map.features:
		if (f.t == "bloom" and f.wait <= 0.0) or f.t == "spring":
			var d: float = a.pos.distance_to(f.p)
			if d < bd:
				bd = d
				best = f.p
	for fruit in arena.map.fruits:
		var d2: float = a.pos.distance_to(fruit.pos)
		if fruit.t > 1.0 and d2 < bd:
			bd = d2
			best = fruit.pos
	return best


## Hard: circle to the side of the foe a friend is not on, so the foe cannot face both.
static func _flank_side(a, arena, t, current: float) -> float:
	var buddy = null
	var bd := INF
	for o in arena.actors:
		if o != a and o.alive and o.team == a.team and o.kind == "wizard":
			var d: float = a.pos.distance_to(o.pos)
			if d < bd:
				bd = d
				buddy = o
	if buddy == null:
		return current
	var across: Vector2 = (t.pos - a.pos).normalized().orthogonal()
	var their_side: float = signf(across.dot(buddy.pos - t.pos))
	if their_side == 0.0:
		return current
	return -their_side   # our strafe runs the other way round


## Hard: which way to bend an attack so it reaches where the foe is going, round whatever is in
## the way and with the wind. Walks each candidate shot forward the way the arena will fly it.
## Returns {"bend", "dir"}, or null when there is no better choice than shooting straight.
static func plan_bend(a, arena, slot: int, t) -> Variant:
	var id: String = a.spells[slot]
	if id == "":
		return null
	var ab: Dictionary = Data.ABILITIES[id]
	var mult: float = Data.curve_of(id)
	if ab.kind != "shot" or not ab.has("speed") or ab.has("fan") or ab.has("ants") or mult <= 0.0:
		return null
	var speed: float = ab.speed
	var life: float = ab.range / speed
	var dist: float = a.pos.distance_to(t.pos)
	var flight: float = minf(dist / speed, life)
	var lead: Vector2 = t.pos + t.move * t.speed * flight * a.skill
	var bearing: float = (lead - a.pos).angle()
	var best = null
	var best_score := INF
	for b in [0.0, -1.0, 1.0]:
		var w: float = b * Data.CURVE_BASE * mult
		var half: float = asin(clampf(a.pos.distance_to(lead) * absf(w) / (2.0 * speed), 0.0, 1.0)) if b != 0.0 else 0.0
		var centre: float = bearing - signf(w) * half
		for off in ([0.0] if b == 0.0 else [-0.1, 0.0, 0.1]):
			var h: float = centre + off
			var score: float = _fly(a, arena, ab, t, h, w, speed, life)
			if b != 0.0:
				score += 6.0   # a bend has to be clearly better than straight
			if score < best_score:
				best_score = score
				best = {"bend": b, "dir": Vector2.from_angle(h), "score": score}
	if best == null or best_score > t.radius + ab.r + 14.0:
		return null
	return best


## How near this shot would come to the foe, with a penalty if it would be stopped, would catch a
## friend, or would be turned back on its own shooter by a gale.
static func _fly(a, arena, ab: Dictionary, t, heading: float, w: float, speed: float, life: float) -> float:
	var dir: Vector2 = Vector2.from_angle(heading)
	var pos: Vector2 = a.pos + dir * (a.radius + ab.r)
	var vel: Vector2 = dir * speed
	var turn: float = w
	var wild := false
	var best := INF
	var time := 0.0
	var step := 0.05
	var rad: float = ab.r
	var friends: Array = arena.actors.filter(func(o): return o != a and o.alive and o.team == a.team and o.kind == "wizard")
	while time < life:
		if turn != 0.0:
			vel = vel.rotated(turn * step)
		var clock: bool = arena.map.id == "dandelion"
		var wind: Vector2 = arena.map.wind_at(pos)
		if clock:
			var at: float = arena.map.time + time
			wind = Maps.clock_wind(pos)
			if Maps.clock_rest(at):
				if wild and wind != Vector2.ZERO and not Maps.clock_rest(at - step):
					vel = pos.normalized() * vel.length()
					life = maxf(life, time + 0.65)
				wind = Vector2.ZERO
		if wind != Vector2.ZERO and not wild:
			wild = true
			turn = 0.0
			vel = wind * speed * 1.25
			if arena.map.id == "dandelion":
				life = maxf(life, time + TAU * pos.length() / maxf(1.0, vel.length()) + 0.08)
		if wild and arena.map.id == "dandelion" and wind != Vector2.ZERO:
			vel = Maps.clock_velocity(pos, vel.length(), step)
		pos += vel * step
		time += step
		if arena.map.solid_at(pos, rad) != null or arena.map.height(pos) > a.level + Maps.STEP:
			return best + 60.0 if best < INF else a.pos.distance_to(t.pos) + 80.0
		var there: Vector2 = t.pos + t.move * t.speed * time * a.skill
		best = minf(best, pos.distance_to(there))
		if best < t.radius + rad:
			break
		for o in friends:
			if pos.distance_to(o.pos) < o.radius + rad:
				return best + 90.0
		if wild and time > 0.25 and pos.distance_to(a.pos) < a.radius + rad:
			return best + 120.0   # the wind brought it home
	return best


static func _start_aim(a, slot: int, t, error: Vector2) -> void:
	a.aim_plan = false
	a.aim_bend = 0.0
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
	if tier_of(a, arena) >= 2 and not skip.has("curve"):
		if not a.aim_plan:
			a.aim_plan = true
			var plan = plan_bend(a, arena, a.aim_slot, t)
			if plan != null:
				a.aim_bend = plan.bend
				a.aim_dir = plan.dir
			else:
				a.aim_dir = Vector2.ZERO
		if a.aim_dir != Vector2.ZERO:
			want = a.aim_dir
			aim = a.pos + want * dist
	var close_enough: float = 0.6 if spell.kind == "melee" else 0.12
	if absf(a.facing.angle_to(want)) <= close_enough:
		# Your allies hold fire when one of you is in the way; rivals only as far as their skill goes.
		var line: Vector2 = a.pos + a.facing * a.pos.distance_to(aim)
		var bent: bool = a.aim_bend != 0.0
		if not bent and (a.team == 0 or randf() < a.skill) and _friend_in_way(a, arena, spell, line):
			a.attack_t = 0.15
		else:
			a.curve_in = a.aim_bend
			a.casts.append([a.aim_slot, line])
			a.attack_t = lerpf(1.3, 0.25, a.skill) * (0.6 + randf() * 0.8) * (0.7 if tier_of(a, arena) >= 2 else 1.0)
		a.aim_slot = -1
		return
	# Getting out of the way of a shot, or off bad ground, comes before turning to aim.
	var busy: bool = threat != null and randf() < a.skill
	var ahead: Vector2 = a.pos + want * 45.0
	if not busy and arena.map.on_floor(ahead) and not arena.map.burning(ahead) and (not arena.map.deadly() or arena.map.height(ahead) >= 0.0):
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
		Game.sfx("hit", a.pos)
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
		Game.sfx("hit", a.pos)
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
	if a.kind == "dummy" or a.kind == "egg" or a.kind == "falseflower" or a.kind == "sappod":
		return
	if a.kind in ["tumbler", "marshal", "needlewing"]:
		preload("res://frontier.gd").hunt(a,arena,delta,nearest_foe(a,arena))
		return
	if a.kind=="lure":
		preload("res://fen.gd").hunt(a,arena,delta,nearest_foe(a,arena))
		return
	if a.kind in ["fiddler","hermit"]:
		preload("res://reach.gd").crab(a,arena,delta,nearest_foe(a,arena))
		return
	if a.kind == "trapdoor":
		preload("res://depths.gd").ambush(a,arena,delta,nearest_foe(a,arena))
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
	if t == null and a.team == 0 and a.has_meta("faction"):
		var lead: Vector2 = a.get_meta("march", a.home) if arena.me.pos.distance_to(a.pos) > 700.0 else arena.me.pos
		if a.has_meta("post"):
			lead = a.get_meta("post")
		if a.pos.distance_to(lead) > 150.0:
			a.move = arena.map.steer(a, a.pos.direction_to(lead), {"pos": lead}) * 0.8
			a.facing = a.pos.direction_to(lead)
		return
	if t == null:
		# Everyone is hiding: prowl about until something turns up.
		a.move = _search(a) if arena.adventure else Vector2.from_angle(a.anim * 0.7 + a.strafe * 2.0) * 0.5 - a.pos / 600.0
		return
	a.seen = t.pos
	if Wildlife.species.has(a.kind):
		Wildlife.think(a, arena, delta, t)
		return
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
