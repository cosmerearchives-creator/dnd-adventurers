extends RefCounted
## The Great Wilds' factions and the things that happen in it (Phase 15). What lasts is a few numbers
## in the expedition's world state (`w.factions`): reputation, who holds each district, a raid under
## way, villages damaged, bosses brought down and the news. Only what is near the party is ever bugs on
## the map; everything far off is that state ticking over on the expedition's clock.

const Data = preload("res://data.gd")
const Town = preload("res://town.gd")
const Regions = preload("res://regions.gd")
const First = preload("res://firstmeadow.gd")
const Weather = preload("res://weather.gd")

const COLONIES := {
	"column": {"name": "Amber Column", "rival": "swarm", "kinds": ["jaw_ant", "resin_ant"], "heavy": "gate_soldier", "color": Color(1.0, 0.76, 0.3)},
	"swarm": {"name": "Briar Swarm", "rival": "column", "kinds": ["thorn_mite", "barb_wasp"], "heavy": "crown_hornet", "color": Color(0.86, 0.55, 1.0)},
}
const HEARTH := "Hearthfolk"
const FRIEND := 30      # a colony this pleased with you fights at your side
const FOE := -10        # and this cross, attacks on sight
const RAID_EVERY := 300.0
const RAID_TIME := 180.0
const TICK := 90.0      # how often the far-off borders move
const REPAIR := 40      # amber to set a sacked village right
const CARAVAN_SPEED := 45.0
const CARAVAN := ["Caravan Master Bristle", "snail", Color(1.0, 0.82, 0.5)]
const HERDS := {"first_meadow": ["nectar_bee", "bark_stag"], "woodland": ["sap_weevil", "timber_borer"], "marsh": ["wick_skipper", "dew_mender"]}
## One rare world boss to a region: [name, the creature it is built on]. Placeholders until modelled.
const CHAMPIONS := {"first_meadow": ["The Rustback", "bark_stag"], "woodland": ["Old Cinderjaw", "gate_soldier"], "marsh": ["The Pale Sovereign", "crown_hornet"]}

var forced := false        # tests: nothing starts by itself
var patrol_t := 20.0
var skirmish_t := 110.0
var skirmish := {}         # {"district", "groups": {colony: [actors]}, "side": colony struck}
var raiders: Array = []
var guards: Array = []
var champion = null
var herd_t := 5.0
var caravan_left := false
var here := Vector2.ZERO  # which of the party the next event happens round
var rng := RandomNumberGenerator.new()


## The saved state, made on first asking.
static func state(w: Dictionary) -> Dictionary:
	if not w.has("factions"):
		var holds := {}
		for base in [0, 4, 8]:
			holds[str(base + 2)] = "column"
			holds[str(base + 3)] = "swarm"
		w.factions = {"rep": {"hearth": 0, "column": 0, "swarm": 0}, "holds": holds, "news": [],
			"next_raid": RAID_EVERY, "next_tick": TICK, "raid": {}, "damaged": [], "slain": [], "herd_day": 0}
	return w.factions


static func rep(w: Dictionary, who: String) -> int:
	return int(state(w).rep.get(who, 0))


static func holder(w: Dictionary, district: int) -> String:
	return state(w).holds.get(str(district), "")


static func damaged(w: Dictionary, village: int) -> bool:
	return w.has("factions") and w.factions.damaged.any(func(v): return int(v) == village)


static func standing(value: int) -> String:
	if value >= FRIEND:
		return "Allied"
	return "Hostile" if value <= FOE else ("Wary" if value < 10 else "Friendly")


static func change(w: Dictionary, who: String, by: int) -> void:
	var s := state(w)
	s.rep[who] = clampi(int(s.rep.get(who, 0)) + by, -100, 100)


static func news(w: Dictionary, line: String) -> void:
	var s := state(w)
	s.news.push_front(line)
	if s.news.size() > 6:
		s.news.resize(6)


func _say(arena, line: String) -> void:
	news(arena.world_state(), line)
	arena.banner = line
	arena.banner_t = 4.0


## What the HUD says about where you are and what is pressing.
func label(arena) -> String:
	var w: Dictionary = arena.world_state()
	var s := state(w)
	if not s.raid.is_empty():
		var left := maxi(0, int(float(s.raid.ends) - arena.sky.clock(arena)))
		return "%s under attack  %d:%02d" % [Town.def_of(int(s.raid.village)).name, left / 60, left % 60]
	if not Regions.wild(arena.area):
		return ""
	var held := holder(w, Regions.district(arena.area, arena.me.pos))
	return "" if held == "" else "%s ground" % COLONIES[held].name


# ---------------------------------------------------------------- bugs

func _put(arena, kind: String, at: Vector2, side: String, team: int):
	var a = arena._make_foe(kind)
	arena._place_sleeper(a, arena.map.safe_spot(at), 300.0)
	a.set_meta("faction", side)
	a.roams = true
	if team == 0:
		_join(a)
	return a


## Turns a bug to your side.
func _join(a) -> void:
	a.team = 0
	a.awake = true
	a.title = "Allied " + a.title.trim_prefix("Allied ")


## The living player nearest a place, or null.
func _near(arena, at: Vector2):
	var best = null
	for p in arena.party():
		if p.alive and (best == null or p.pos.distance_to(at) < best.pos.distance_to(at)):
			best = p
	return best


func _close(arena, at: Vector2, reach: float) -> bool:
	var p = _near(arena, at)
	return p != null and p.pos.distance_to(at) < reach


## Picks whom the next event is for: with friends exploring apart, each gets their share.
func _turn_to(arena) -> void:
	var up: Array = arena.party().filter(func(p): return p.alive)
	here = arena.me.pos if up.is_empty() else up[rng.randi() % up.size()].pos


## A clear patch of floor this far from where you are, or INF.
func _spot(arena, mid: Vector2, near: float, far: float) -> Vector2:
	for attempt in 12:
		var p := mid + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(near, far)
		if arena.map.on_floor(p) and arena.map.solid_at(p, 40.0) == null and not _in_village(arena, p):
			return p
	return Vector2.INF


func _in_village(arena, p: Vector2) -> bool:
	return arena.area_def().get("towns", []).any(func(t): return t.at.distance_to(p) < Town.SANCTUARY + 150.0)


func _alive(list: Array) -> Array:
	return list.filter(func(a): return a.alive)


func _march(a, to: Vector2, delta: float) -> void:
	if a.alive and not a.awake:
		a.home = a.home.move_toward(to, 55.0 * delta)


## A patrol of one colony: indifferent, hostile or on your side, as they think of you.
func patrol(arena, side: String, at: Vector2, to: Vector2) -> Array:
	var def: Dictionary = COLONIES[side]
	var thought := rep(arena.world_state(), side)
	var cast: Array = [def.kinds[0], def.kinds[0], def.kinds[1]]
	if rng.randf() < 0.25:
		cast.append(def.heavy)
	var out: Array = []
	for i in cast.size():
		var a = _put(arena, cast[i], at + Vector2.from_angle(TAU * i / cast.size()) * 45.0, side, 0 if thought >= FRIEND else 1)
		a.set_meta("march", to)
		if a.team == 1 and thought > FOE:
			a.aggro = 0.0  # they mind their business until you make it theirs
		a.wary = a.team == 1 and thought <= FOE
		out.append(a)
	return out


func _patrols(arena, delta: float) -> void:
	for a in arena.actors:
		if a.alive and a.has_meta("march"):
			_march(a, a.get_meta("march"), delta)
	patrol_t -= delta
	if patrol_t > 0.0:
		return
	patrol_t = rng.randf_range(35.0, 55.0)
	var w: Dictionary = arena.world_state()
	_turn_to(arena)
	var side := holder(w, Regions.district(arena.area, here))
	if side == "" or arena.actors.any(func(a): return a.alive and a.has_meta("march")):
		return
	var at := _spot(arena, here, 600.0, 800.0)
	if at == Vector2.INF:
		patrol_t = 4.0
		return
	var band := patrol(arena, side, at, here + (here - at))
	if band[0].team == 0:
		_say(arena, "A patrol of the %s falls in beside you." % COLONIES[side].name)


# ---------------------------------------------------------------- skirmishes

## Two patrols squaring off. Whichever you strike is your enemy, and the other your ally.
func start_skirmish(arena, at: Vector2) -> void:
	skirmish = {"district": Regions.district(arena.area, at), "at": at, "groups": {}, "side": ""}
	var shift := -190.0
	for side in COLONIES:
		var group: Array = []
		for i in 3:
			var a = _put(arena, COLONIES[side].kinds[i % 2], at + Vector2(shift, (i - 1) * 60.0), side, 1)
			a.aggro = 0.0
			a.roams = false
			a.facing = Vector2(-signf(shift), 0)
			group.append(a)
		skirmish.groups[side] = group
		shift = -shift
	_say(arena, "The Column and the Swarm are squaring off nearby. Strike one and the other stands with you.")


func _skirmishes(arena, delta: float) -> void:
	if not skirmish.is_empty():
		if skirmish.side == "":
			for side in skirmish.groups:
				if skirmish.groups[side].any(func(a): return a.awake or a.hp < a.max_hp or not a.alive):
					skirmish.side = side
					var other: String = COLONIES[side].rival
					for a in _alive(skirmish.groups[other]):
						_join(a)
					arena.banner = "You stand with the %s." % COLONIES[other].name
					arena.banner_t = 3.0
					break
		if skirmish.side != "" and _alive(skirmish.groups[skirmish.side]).is_empty():
			settle(arena, COLONIES[skirmish.side].rival, true)
		elif not _close(arena, skirmish.at, 1300.0):
			settle(arena, "column" if rng.randf() < 0.5 else "swarm", false)
		return
	if forced:
		return
	skirmish_t -= delta
	if skirmish_t > 0.0:
		return
	skirmish_t = rng.randf_range(150.0, 220.0)
	_turn_to(arena)
	if holder(arena.world_state(), Regions.district(arena.area, here)) == "":
		skirmish_t = 20.0
		return
	var at := _spot(arena, here, 550.0, 700.0)
	if at != Vector2.INF:
		start_skirmish(arena, at)


func settle(arena, winner: String, yours: bool) -> void:
	var w: Dictionary = arena.world_state()
	var district := int(skirmish.district)
	state(w).holds[str(district)] = winner
	var line := "The %s now holds %s." % [COLONIES[winner].name, Regions.DISTRICTS[district]]
	if yours:
		change(w, winner, 8)
		_say(arena, line)
	else:
		news(w, line)
	for group in skirmish.groups.values():
		for a in _alive(group):
			a.burrow_t = 0.6
	skirmish = {}


# ---------------------------------------------------------------- raids

## A colony marches on a village of this region that you know.
func start_raid(arena, village: Dictionary, side: String) -> void:
	var s := state(arena.world_state())
	s.raid = {"village": village.i, "side": side, "ends": arena.sky.clock(arena) + RAID_TIME, "waves": 2, "region": arena.area}
	raiders = []
	_say(arena, "The %s is marching on %s!" % [COLONIES[side].name, village.name])


func _raids(arena, delta: float) -> void:
	var w: Dictionary = arena.world_state()
	var s := state(w)
	var now: float = arena.sky.clock(arena)
	if s.raid.is_empty():
		if forced or now < float(s.next_raid):
			return
		var known: Array = arena.area_def().towns.filter(func(t): return w.get("found", []).has("town %d" % t.i))
		if known.is_empty():
			s.next_raid = now + 60.0
			return
		start_raid(arena, known[rng.randi() % known.size()], "column" if rng.randf() < 0.5 else "swarm")
		return
	var in_region: bool = s.raid.region == arena.area
	var village: Dictionary = Town.of(arena.area_def(), int(s.raid.village)) if in_region else {}
	var near: bool = in_region and _close(arena, village.at, 1000.0)
	if near:
		raiders = _alive(raiders)
		for a in raiders:
			_march(a, village.at, delta)
		if guards.is_empty():
			for side in [-1.0, 1.0]:
				var guard = _put(arena, "nectar_bee", village.at + Vector2(130.0 * side, -60), "hearth", 0)
				guard.title = "Village Guard"
				guard.set_meta("post", village.at + Vector2(110.0 * side, 0))
				guards.append(guard)
		if raiders.is_empty():
			if int(s.raid.waves) > 0:
				s.raid.waves = int(s.raid.waves) - 1
				_wave(arena, village, s.raid.side)
			else:
				_won(arena, village)
		return  # the clock cannot beat you while you are there fighting
	if now >= float(s.raid.ends):
		_lost(arena)


func _wave(arena, village: Dictionary, side: String) -> void:
	var def: Dictionary = COLONIES[side]
	var way := Vector2.from_angle(rng.randf() * TAU)
	var cast: Array = [def.kinds[0], def.kinds[0], def.kinds[1]]
	if int(state(arena.world_state()).raid.waves) == 0:
		cast.append(def.heavy)
	for i in cast.size():
		var a = _put(arena, cast[i], village.at + way * 560.0 + way.orthogonal() * (i - 1.5) * 55.0, side, 1)
		a.set_meta("raider", true)
		a.aggro = 420.0
		raiders.append(a)


func _won(arena, village: Dictionary) -> void:
	var w: Dictionary = arena.world_state()
	var s := state(w)
	change(w, "hearth", 20)
	change(w, s.raid.side, -10)
	w.amber = int(w.get("amber", 0)) + 30
	s.damaged = s.damaged.filter(func(v): return int(v) != int(village.i))
	_say(arena, "%s is safe. The Hearthfolk will remember it." % village.name)
	_end_raid(arena)
	arena.reward(60, 0)
	arena.Run.save(arena)


func _lost(arena) -> void:
	var w: Dictionary = arena.world_state()
	var s := state(w)
	var village := int(s.raid.village)
	if not damaged(w, village):
		s.damaged.append(village)
	change(w, "hearth", -5)
	s.holds[str(village)] = s.raid.side  # a village is numbered by its district
	_say(arena, "%s was overrun. Its healer is gone and its prices are up." % Town.def_of(village).name)
	_end_raid(arena)
	arena.Run.save(arena)


func _end_raid(arena) -> void:
	var s := state(arena.world_state())
	s.raid = {}
	s.next_raid = arena.sky.clock(arena) + RAID_EVERY
	for a in _alive(guards) + _alive(raiders):
		a.burrow_t = 0.6
	guards = []
	raiders = []


## Paying to set a village right, at its elder.
static func repair(w: Dictionary, village: int) -> bool:
	if not damaged(w, village) or int(w.get("amber", 0)) < REPAIR:
		return false
	w.amber = int(w.amber) - REPAIR
	state(w).damaged = state(w).damaged.filter(func(v): return int(v) != village)
	change(w, "hearth", 8)
	return true


# ---------------------------------------------------------------- the caravan

## Where the caravan has got to: round its region's villages on the clock, so nothing is simulated.
static func caravan_at(towns: Array, clock: float) -> Vector2:
	var total := 0.0
	for i in towns.size():
		total += towns[i].at.distance_to(towns[(i + 1) % towns.size()].at)
	var along := fposmod(clock * CARAVAN_SPEED, total)
	for i in towns.size():
		var a: Vector2 = towns[i].at
		var b: Vector2 = towns[(i + 1) % towns.size()].at
		var leg := a.distance_to(b)
		if along <= leg:
			return a.lerp(b, along / leg) + Vector2(0, 90)
		along -= leg
	return towns[0].at


func _caravan(arena) -> void:
	var towns: Array = arena.area_def().towns
	if towns.size() < 2:
		return
	var at := caravan_at(towns, arena.sky.clock(arena))
	if arena.me.pos.distance_to(at) > Town.TALK:
		caravan_left = false
	elif not caravan_left and arena.me.alive and arena.me == arena.host_me and arena.Run.calm(arena):
		caravan_left = true
		var near: Dictionary = towns[0]
		for t in towns:
			if t.at.distance_to(at) < near.at.distance_to(at):
				near = t
		arena.open_talk(near, {"village": near.i, "role": "trader", "name": CARAVAN[0], "at": at})


## The snail and her two walking guards.
func draw_caravan(arena, view: Rect2) -> void:
	var towns: Array = arena.area_def().towns
	if towns.size() < 2:
		return
	var at := caravan_at(towns, arena.sky.clock(arena))
	if not view.grow(150.0).has_point(at):
		return
	var way := at.direction_to(caravan_at(towns, arena.sky.clock(arena) + 1.0))
	var bugs: GDScript = load("res://bugs.gd")
	if Town.Critters.has():
		Town._person(arena, bugs, {"model": CARAVAN[1], "tint": CARAVAN[2], "at": at}, way.angle())
		for side in [-1.0, 1.0]:
			Town._person(arena, bugs, {"model": "clicker", "tint": Color(0.75, 0.75, 0.85), "at": at + way.orthogonal() * 55.0 * side - way * 30.0}, way.angle())
		arena.draw_set_transform(Vector2.ZERO)
	if arena.view3d == null:
		arena.draw_circle(at, 18.0, CARAVAN[2])
		arena.draw_string(ThemeDB.fallback_font, at - Vector2(100, 34), "Caravan", HORIZONTAL_ALIGNMENT_CENTER, 200, 15, Color(1, 0.97, 0.85))


# ---------------------------------------------------------------- herds and world bosses

func _herds(arena, delta: float) -> void:
	herd_t -= delta
	if herd_t > 0.0:
		return
	herd_t = 10.0
	var w: Dictionary = arena.world_state()
	var s := state(w)
	var day: int = Weather.day_number(arena.sky.clock(arena))
	if int(s.herd_day) == day:
		return
	var base: int = Regions.base(arena.area)
	var district := base + absi(hash("herd %d %d" % [day, int(arena.adv.get("seed", 0))])) % 4
	var there = arena.party().filter(func(p): return p.alive and Regions.district(arena.area, p.pos) == district)
	var kind: String = HERDS[arena.area][absi(hash("herdkind %d" % day)) % 2]
	if there.is_empty():
		if not s.news.any(func(n): return n.begins_with("Day %d:" % day)):
			news(w, "Day %d: a herd of %ss is crossing %s." % [day, Data.FOES[kind].name, Regions.DISTRICTS[district]])
		return
	here = there[0].pos
	var at := _spot(arena, here, 550.0, 750.0)
	if at == Vector2.INF:
		return
	s.herd_day = day
	var to := at + at.direction_to(here).orthogonal() * 2000.0
	for i in 5:
		var a = _put(arena, kind, at + Vector2.from_angle(TAU * i / 5.0) * 70.0, "herd", 1)
		a.aggro = 0.0
		a.set_meta("march", to)
	_say(arena, "A herd of %ss is passing through." % Data.FOES[kind].name)


func _champions(arena, delta: float) -> void:
	var w: Dictionary = arena.world_state()
	var s := state(w)
	if champion != null and champion.alive:
		var m: Dictionary = champion.mind
		m.quake = float(m.get("quake", 4.0)) - delta
		var mark = _near(arena, champion.pos)
		if champion.awake and m.quake <= 0.0 and mark != null:
			# Its own trick: the ground heaves in a ring of blows round where you stand.
			m.quake = 6.0
			for i in 5:
				var at: Vector2 = mark.pos + (Vector2.ZERO if i == 0 else Vector2.from_angle(TAU * i / 4.0) * 130.0)
				arena.zones.append({"kind": "slam", "pos": at, "r": 62.0, "delay": 1.2, "max": 1.2, "team": champion.team, "from": champion,
					"dmg": 16.0, "kb": 260.0, "color": Color(1.0, 0.6, 0.3)})
		return
	if arena.area in s.slain or Weather.day_number(arena.sky.clock(arena)) < 2:
		return
	var district: int = Regions.base(arena.area) + 1
	var there = arena.party().filter(func(p): return p.alive and Regions.district(arena.area, p.pos) == district)
	if there.is_empty():
		return
	var at := _spot(arena, there[0].pos, 600.0, 750.0)
	if at == Vector2.INF:
		return
	var def: Array = CHAMPIONS[arena.area]
	champion = _put(arena, def[1], at, "champion", 1)
	champion.title = def[0]
	champion.elite = true
	champion.hp *= 9.0
	champion.max_hp *= 9.0
	champion.radius *= 1.5
	champion.resist = 0.8
	champion.wary = true
	champion.aggro = 380.0
	_say(arena, "%s, a terror of these parts, is here." % def[0])


# ---------------------------------------------------------------- running it

## The far borders shift now and then, somewhere you are not.
func _borders(arena) -> void:
	var w: Dictionary = arena.world_state()
	var s := state(w)
	var now: float = arena.sky.clock(arena)
	if forced or now < float(s.next_tick):
		return
	s.next_tick = now + TICK
	var district := rng.randi() % 12
	if Regions.home(district) == arena.area:
		return
	var sides := ["", "column", "swarm"]
	var now_held := holder(w, district)
	var next: String = sides[(sides.find(now_held) + 1 + rng.randi() % 2) % 3]
	s.holds[str(district)] = next
	news(w, "%s has fallen quiet." % Regions.DISTRICTS[district] if next == "" else "The %s has moved into %s." % [COLONIES[next].name, Regions.DISTRICTS[district]])


func step(arena, delta: float) -> void:
	if arena.sky == null:
		return
	_borders(arena)
	if not Regions.wild(arena.area):
		if not state(arena.world_state()).raid.is_empty() and arena.sky.clock(arena) >= float(state(arena.world_state()).raid.ends):
			_lost(arena)
		return
	_prune(arena)
	_raids(arena, delta)
	_patrols(arena, delta) if not forced else _marching(arena, delta)
	_skirmishes(arena, delta)
	if not forced:
		_herds(arena, delta)
		_champions(arena, delta)
		_caravan(arena)


func _marching(arena, delta: float) -> void:
	for a in arena.actors:
		if a.alive and a.has_meta("march"):
			_march(a, a.get_meta("march"), delta)


## Someone has fallen: what each side makes of it.
func fell(arena, a) -> void:
	if not a.has_meta("faction") or a.team != 1:
		return
	var w: Dictionary = arena.world_state()
	var side: String = a.get_meta("faction")
	if COLONIES.has(side):
		change(w, side, -6)
		change(w, COLONIES[side].rival, 4)
	elif side == "champion":
		state(w).slain.append(arena.area)
		change(w, "hearth", 15)
		w.amber = int(w.get("amber", 0)) + 80
		_say(arena, "%s is slain." % a.title)
		champion = null
		arena.reward(150, 2)
		arena.Run.save(arena)


## The game puts away bugs you have walked far from: forget them, so nothing waits on them for ever.
func _prune(arena) -> void:
	var gone := func(a): return a.alive and not a in arena.actors
	if raiders.any(gone):
		var s := state(arena.world_state())
		if not s.raid.is_empty():
			s.raid.waves = int(s.raid.waves) + 1  # that wave comes again
		raiders = []
	if guards.any(gone):
		guards = []
	if champion != null and gone.call(champion):
		champion = null
	if not skirmish.is_empty() and skirmish.groups.values().any(func(group): return group.any(gone)):
		settle(arena, "column" if rng.randf() < 0.5 else "swarm", false)


## Leaving a region: its bugs go, the state stays.
func leave() -> void:
	raiders = []
	guards = []
	skirmish = {}
	champion = null
