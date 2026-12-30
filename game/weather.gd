extends RefCounted
## The Great Wilds' sky (Phase 14): a clock and the weather it brings. The clock is saved with the
## expedition (`adv.clock`); the weather is worked out from it and the seed, so nothing distant is ever
## simulated and any region's sky can be asked for. What the weather does happens only round the party,
## and only above ground: in dens and tunnels time passes and nothing else.
## `skyfx.gd` paints it over the screen, `view3d.gd` turns the sun and thickens the air.

const Data = preload("res://data.gd")
const Regions = preload("res://regions.gd")

const DAY := 720.0          # a whole day and night, in seconds of play
const DAWN_END := 90.0
const DUSK_START := 420.0
const NIGHT_START := 510.0
const NEW_DAY := 120.0      # an expedition sets out mid-morning
const SLOT := 150.0         # how long one kind of weather lasts
const TURN := 10.0          # seconds it takes to come and go
const Meadow = preload("res://meadow3d.gd")
const DRY_OUT := 45.0       # puddles outlast the rain by this
const KINDS := ["clear", "rain", "wind", "mist"]
const NAMES := {"clear": "Clear", "rain": "Rain", "wind": "Windy", "mist": "Mist"}
const PHASES := {"dawn": "Dawn", "day": "Daylight", "dusk": "Dusk", "night": "Night"}
const ODDS := {"first_meadow": [50, 20, 25, 5], "woodland": [40, 30, 10, 20], "marsh": [30, 25, 5, 40]}
const COMES := {"rain": "Rain begins to fall.", "wind": "The wind is getting up.", "mist": "A mist rolls in.", "clear": "The sky clears."}
const NOCTURNAL := {"first_meadow": ["wick_skipper", "lantern_fly"], "woodland": ["thread_hunter", "lantern_fly"], "marsh": ["wick_skipper", "bog_lantern"]}
## Once a day at most: [title, kind of foe].
const RARES := {"moonwing": ["The Moonwing", "lantern_fly"], "stormcaller": ["The Stormcaller", "storm_horn"]}
const PUDDLES := 6
const DEW := 5

var forced := ""            # tests only: hold one kind of weather
var land := "first_meadow"
var surface := false
var kind := "clear"
var strength := 0.0
var drop_t := 2.0
var night_t := 6.0
var puddle_t := 0.0
var rare_t := 5.0
var rng := RandomNumberGenerator.new()


static func hour(clock: float) -> float:
	return fposmod(clock, DAY)


static func day_number(clock: float) -> int:
	return int(clock / DAY) + 1


static func phase(clock: float) -> String:
	var h := hour(clock)
	if h < DAWN_END:
		return "dawn"
	if h < DUSK_START:
		return "day"
	return "dusk" if h < NIGHT_START else "night"


## 0 in full daylight, 1 in the dead of night.
static func darkness(clock: float) -> float:
	var h := hour(clock)
	if h < DAWN_END:
		return 1.0 - smoothstep(0.0, DAWN_END, h)
	return smoothstep(DUSK_START, NIGHT_START, h)


## How rosy the light is: most at the middle of dawn and of dusk.
static func rosy(clock: float) -> float:
	var h := hour(clock)
	if h < DAWN_END:
		return sin(PI * h / DAWN_END)
	if h >= DUSK_START and h < NIGHT_START:
		return sin(PI * (h - DUSK_START) / (NIGHT_START - DUSK_START))
	return 0.0


static func weather_of(slot: int, region: String, run_seed: int) -> String:
	if slot <= 0:
		return "clear"
	var odds: Array = ODDS.get(region, ODDS.first_meadow)
	var total := 0
	for n in odds:
		total += n
	var roll := absi(hash("sky %d %d %s" % [run_seed, slot, region])) % total
	for i in KINDS.size():
		roll -= odds[i]
		if roll < 0:
			return KINDS[i]
	return "clear"


## The way the wind blows in this stretch of weather.
static func wind_way(clock: float, run_seed: int) -> Vector2:
	return Vector2.from_angle(float(absi(hash("wind %d %d" % [run_seed, int(clock / SLOT)])) % 628) / 100.0)


func clock(arena) -> float:
	return float(arena.adv.get("clock", NEW_DAY))


## How hard the given weather is blowing right now, 0 to 1.
func of(what: String) -> float:
	return strength if surface and kind == what else 0.0


## How wet the ground is: rain, and for a while after it.
func wetness(arena) -> float:
	if not surface:
		return 0.0
	if kind == "rain":
		return strength
	var now := clock(arena)
	var since := fposmod(now, SLOT)
	if forced == "" and since < DRY_OUT and weather_of(int(now / SLOT) - 1, land, int(arena.adv.get("seed", 0))) == "rain":
		return 1.0 - since / DRY_OUT
	return 0.0


## Push on anything in the air, in map units a second.
func wind(arena) -> Vector2:
	if of("wind") <= 0.0:
		return Vector2.ZERO
	var gust := 2.4 if gusting(arena) else 1.0
	return wind_way(clock(arena), int(arena.adv.get("seed", 0))) * 55.0 * gust * strength


func gusting(arena) -> bool:
	return of("wind") > 0.5 and fposmod(clock(arena), 9.0) < 1.4


## How far a sleeping foe can see, as a share of usual.
func sight(arena, foe) -> float:
	if not surface:
		return 1.0
	var out := 1.0 - 0.4 * of("mist") - 0.15 * of("rain")
	if foe.has_meta("nocturnal"):
		return out * 1.25
	return out * (1.0 - 0.3 * darkness(clock(arena)))


func label(arena) -> String:
	var now := clock(arena)
	var out := "Day %d  ·  %s" % [day_number(now), PHASES[phase(now)]]
	return out + ("  ·  " + NAMES[kind] if surface and kind != "clear" else "")


func step(arena, delta: float) -> void:
	var now := clock(arena) + delta
	arena.adv["clock"] = now
	surface = Regions.wild(arena.area)
	if not surface:
		return
	land = arena.area
	var was := kind
	var run_seed := int(arena.adv.get("seed", 0))
	kind = forced if forced != "" else weather_of(int(now / SLOT), land, run_seed)
	var into := fposmod(now, SLOT)
	strength = 1.0 if forced != "" else clampf(minf(into, SLOT - into) / TURN, 0.0, 1.0)
	if was != kind and arena.banner_t <= 0.0:
		arena.banner = COMES[kind]
		arena.banner_t = 2.5
	_wind(arena, delta)
	_rain(arena, delta)
	_dew(arena)
	_night(arena, delta)
	_rares(arena, delta)


func _wind(arena, delta: float) -> void:
	var push := wind(arena)
	if push == Vector2.ZERO:
		return
	for shot in arena.shots:
		shot.vel += push * 1.6 * delta
	for a in arena.actors:
		if a.alive and not a.boss() and (a.team == 0 or a.awake):
			# Fliers are carried; the rest only lean, and stagger in a gust.
			var share := 0.5 if a.flies() else (0.35 if gusting(arena) else 0.0)
			if share > 0.0:
				a.knock += push * share * (1.0 - a.resist) * 3.0 * delta


## A clear patch of floor somewhere round the party, or INF.
func _spot(arena, near: float, far: float) -> Vector2:
	var party: Array = arena.party().filter(func(p): return p.alive)
	if party.is_empty():
		return Vector2.INF
	var mid: Vector2 = party[rng.randi() % party.size()].pos
	for attempt in 8:
		var p := mid + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(near, far)
		if arena.map.on_floor(p) and arena.map.solid_at(p, 40.0) == null and absf(arena.map.height(p)) < 0.1:
			return p
	return Vector2.INF


## A spot for standing water: of several clear patches, the lowest and most level.
func _hollow(arena, near: float, far: float) -> Vector2:
	var best := Vector2.INF
	var score := INF
	for attempt in 24:
		var p := _spot(arena, near, far)
		if p == Vector2.INF:
			continue
		var low := Meadow.rise(p)
		var high := low
		for i in 8:
			var h := Meadow.rise(p + Vector2.from_angle(TAU * i / 8.0) * 80.0)
			low = minf(low, h)
			high = maxf(high, h)
		var here := Meadow.rise(p) + (high - low) * 3.0
		if here < score:
			score = here
			best = p
	return best


func _zone(arena, what: String, at: Vector2, r: float, seconds: float, color: Color) -> void:
	arena.zones.append({"kind": what, "pos": at, "r": r, "delay": seconds, "max": seconds, "team": 2, "from": null, "color": color, "sky": true})


func _count(arena, what: String) -> int:
	return arena.zones.filter(func(z): return z.kind == what).size()


func _rain(arena, delta: float) -> void:
	var wet := wetness(arena)
	if wet <= 0.0:
		return
	for a in arena.actors:
		if a.alive:
			a.burn_t = maxf(0.0, a.burn_t - delta * wet)  # flames gutter out twice as fast
	puddle_t -= delta
	if puddle_t <= 0.0:
		puddle_t = 1.2
		if _count(arena, "puddle") < PUDDLES:
			var at := _hollow(arena, 120.0, 520.0)
			if at != Vector2.INF:
				_zone(arena, "puddle", at, rng.randf_range(55.0, 90.0), rng.randf_range(25.0, DRY_OUT), Color(0.55, 0.75, 0.95))
	if of("rain") < 0.9:
		return
	drop_t -= delta
	if drop_t <= 0.0:
		drop_t = rng.randf_range(2.0, 3.5)
		var at := _spot(arena, 0.0, 170.0)
		if at != Vector2.INF:
			_zone(arena, "raindrop", at, 55.0, 1.4, Color(0.6, 0.82, 1.0))


## A giant raindrop lands: it hurts whoever is under it, friend or foe.
func splash(arena, z: Dictionary) -> void:
	for a in arena.actors.duplicate():
		if a.alive and (a.team == 0 or a.awake) and not a.boss() and z.pos.distance_to(a.pos) <= z.r + a.radius * 0.5:
			a.knock += (a.pos - z.pos).limit_length(1.0) * 260.0 * (1.0 - a.resist)
			arena.dot(a, a.max_hp * 0.07, z.color)
	arena._ring(z.pos, z.r, z.color)
	Game.sfx("hit", z.pos)


func _dew(arena) -> void:
	if phase(clock(arena)) != "dawn":
		for z in arena.zones:
			if z.kind == "dew":
				z.delay = minf(z.delay, 0.5)
		return
	if _count(arena, "dew") < DEW:
		var at := _spot(arena, 150.0, 480.0)
		if at != Vector2.INF:
			_zone(arena, "dew", at, 17.0, 60.0, Color(0.75, 0.95, 1.0))


func _night(arena, delta: float) -> void:
	var now := phase(clock(arena))
	var out: Array = arena.actors.filter(func(a): return a.alive and a.has_meta("nocturnal"))
	if now != "night":
		# The night's hunters dig in as it gets light, unless they are busy with you.
		if now == "dawn" or now == "day":
			for a in out:
				if not a.awake and a.burrow_t <= 0.0:
					a.burrow_t = 0.6
		return
	night_t -= delta
	if night_t > 0.0 or out.size() >= 3:
		return
	night_t = rng.randf_range(30.0, 45.0)
	var at := _spot(arena, 520.0, 760.0)
	if at == Vector2.INF or not _wild_ground(arena, at):
		night_t = 3.0
		return
	var choices: Array = NOCTURNAL[land]
	for i in 2:
		var foe = _spawn(arena, choices[rng.randi() % choices.size()], arena.map.safe_spot(at + Vector2(46.0 * i, 0)))
		foe.set_meta("nocturnal", true)


## Away from sites and villages: nothing turns up in somebody's square.
func _wild_ground(arena, at: Vector2) -> bool:
	var def: Dictionary = arena.World.AREAS[land]
	for site in def.sites:
		if Rect2(site.at - site.reach, site.reach * 2.0).grow(80.0).has_point(at):
			return false
	for town in def.get("towns", []):
		if town.at.distance_to(at) < 650.0:
			return false
	return true


func _spawn(arena, what: String, at: Vector2):
	var foe = arena._make_foe(what)
	arena._place_sleeper(foe, at, 340.0)
	foe.wary = true
	foe.roams = true
	return foe


func _rares(arena, delta: float) -> void:
	rare_t -= delta
	if rare_t > 0.0:
		return
	rare_t = 8.0
	var now := clock(arena)
	var id := ""
	if phase(now) == "night" and of("mist") > 0.9:
		id = "moonwing"
	elif phase(now) == "day" and of("rain") > 0.9:
		id = "stormcaller"
	if id == "":
		return
	var met: Dictionary = arena.adv.get("sky_met", {})
	if int(met.get(id, 0)) == day_number(now):
		return
	var at := _spot(arena, 420.0, 640.0)
	if at == Vector2.INF or not _wild_ground(arena, at):
		rare_t = 2.0
		return
	met[id] = day_number(now)
	arena.adv["sky_met"] = met
	var foe = _spawn(arena, RARES[id][1], at)
	foe.elite = true
	foe.title = RARES[id][0]
	foe.hp *= 3.0
	foe.max_hp *= 3.0
	foe.set_meta("sky_rare", true)
	arena.banner = "%s is abroad. Look for it." % RARES[id][0]
	arena.banner_t = 4.0
