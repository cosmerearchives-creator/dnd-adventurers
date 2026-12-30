extends RefCounted
## The end of the Great Wilds' long road (Phase 17): the Withered Crown, opened by the three region
## bosses; the Rot Cellar hidden beneath it; the Hollow Matriarch; echoes of beaten bosses; and the
## rare abilities these give, which are kept for good.

const Data = preload("res://data.gd")
const Bosses = preload("res://bosses.gd")

const AREAS := ["crown", "cellar", "hollowcrown"]
const FLAGS := ["boss", "wood_boss", "fen_boss"]
const HEARTS := ["c_heart 1", "c_heart 2", "c_heart 3"]
## Den -> the boss there, its flag, where the echo stands, and the rare ability its first echo gives.
const DENS := {
	"den": {"kind": "orchid", "flag": "boss", "rare": "mantid_dance"},
	"rotheart": {"kind": "thousandfoot", "flag": "wood_boss", "rare": "thousand_march"},
	"drownedmoon": {"kind": "falsemoon", "flag": "fen_boss", "rare": "moonfall"},
	"hollowcrown": {"kind": "matriarch", "flag": "crown_boss", "rare": ""},
}
const CROWN_PRIZE := "crown_ward"    # for the Matriarch herself
const CELLAR_PRIZE := "rot_lance"    # for the Rot Warden's hoard
const STONE := Vector2(0, 230)       # where an echo is called, in every den
const REACH := 70.0


# ---------------------------------------------------------------- the places

static func sites() -> Dictionary:
	var heart := func(a: Dictionary, b: Dictionary) -> Dictionary:
		return {"name": "Sap Heart", "theme": "lava", "guarded": true, "chest": [0, -40, "xp"],
			"camps": [[0, 40, a], [-240, -100, b], [240, -100, b]],
			"f": [{"t": "rock", "p": Vector2(-330, 180), "r": 70.0}, {"t": "rock", "p": Vector2(330, 180), "r": 70.0}, {"t": "rock", "p": Vector2(0, -260), "r": 60.0}]}
	return {
		"c_bridge": {"name": "Rootbridge", "theme": "lava", "camps": [], "spot": "well",
			"f": [{"t": "rock", "p": Vector2(-280, 60), "r": 60.0}, {"t": "rock", "p": Vector2(280, 60), "r": 60.0}]},
		"c_heart": heart.call({"gate_soldier": 2, "crown_hornet": 1}, {"thorn_mite": 2, "barb_wasp": 1}),
		"c_gate": {"name": "The Matriarch's Door", "theme": "lava", "camps": [],
			"f": [{"t": "rock", "p": Vector2(-260, -40), "r": 90.0}, {"t": "rock", "p": Vector2(260, -40), "r": 90.0}],
			"links": [{"kind": "burrow", "box": Rect2(-65, -100, 130, 110), "to": "hollowcrown", "at": Vector2(0, 470), "chests": HEARTS,
				"shut": "The door is sealed by three sap hearts. Win what each one guards.", "msg": "The Hollow Crown"}]},
		"c_hollow": {"name": "A Crack in the Bark", "theme": "lava", "camps": [],
			"f": [{"t": "rock", "p": Vector2(-150, -40), "r": 70.0}, {"t": "rock", "p": Vector2(150, -40), "r": 70.0}],
			"links": [{"kind": "burrow", "box": Rect2(-55, -60, 110, 90), "to": "cellar", "at": Vector2(0, 380), "msg": "The Rot Cellar. Something old is down here."}]},
	}


## Builds the three places, and the way up to them from the fen.
static func prepare(World: GDScript, run_seed: int) -> void:
	if not World.SITES.has("c_bridge"):
		World.SITES.merge(sites())
	var places := [["c_bridge", Vector2(0, 1100), true], ["c_heart", Vector2(-1500, 300), true], ["c_heart", Vector2(0, -150), true],
		["c_heart", Vector2(1500, 300), true], ["c_gate", Vector2(0, -1150), true], ["c_hollow", Vector2(-1850, -1100), true]]
	var crown: Dictionary = World._large("The Withered Crown", "lava", places, [[0, 1], [0, 2], [0, 3], [2, 4]], Vector2(2400, 1600), run_seed + 3)
	crown.quests = {}
	crown.towns = []
	World.AREAS.crown = crown
	World.AREAS.cellar = {"name": "The Rot Cellar", "theme": "earth", "exits": "", "start": Vector2(0, 380), "chest": [0, -330, "xp"], "guarded": true,
		"camps": [[0, -170, {"gate_soldier": 1}], [-280, -40, {"crown_hornet": 2}], [280, -40, {"crown_hornet": 2}]],
		"chiefs": {0: ["The Rot Warden", 6.0]},
		"f": [{"t": "rock", "p": Vector2(-380, 160), "r": 65.0}, {"t": "rock", "p": Vector2(380, 160), "r": 65.0}, {"t": "rock", "p": Vector2(-160, -340), "r": 50.0}, {"t": "rock", "p": Vector2(160, -340), "r": 50.0}],
		"links": [{"kind": "stairs", "box": Rect2(-600, 330, 120, 110), "to": "crown", "at": Vector2(-1850, -900), "msg": "Back into the light."}]}
	World.AREAS.hollowcrown = {"name": "The Hollow Crown", "theme": "lava", "exits": "s", "out": ["crown", Vector2(0, -900)], "boss": [0, -170], "boss_kind": "matriarch",
		"flag": "crown_boss", "camps": [], "f": [{"t": "rock", "p": Vector2(-640, -360), "r": 80.0}, {"t": "rock", "p": Vector2(640, -360), "r": 80.0}]}
	# The way up stands on the first clear ground near the fen's landing.
	var fen: Dictionary = World.AREAS.marsh
	var at: Vector2 = fen.start + Vector2(0, 260)
	for offset in [Vector2(0, 260), Vector2(260, 200), Vector2(-260, 200), Vector2(330, -40), Vector2(0, -320)]:
		var p: Vector2 = fen.start + offset
		if not fen.f.any(func(f): return f.has("p") and f.p.distance_to(p) < float(f.get("r", 40.0)) + 110.0):
			at = p
			break
	fen.links.append({"kind": "burrow", "box": Rect2(at - Vector2(65, 70), Vector2(130, 110)), "to": "crown", "at": crown.start, "flags": FLAGS,
		"shut": "A withered stair climbs the great tree. Something holds it shut while the three regions still suffer.", "msg": "The Withered Crown"})
	crown.links.append({"kind": "stairs", "box": Rect2(crown.start + Vector2(-60, 190), Vector2(120, 100)), "to": "marsh", "at": at + Vector2(0, 170), "msg": "Back down to the fen."})


static func open(w: Dictionary) -> bool:
	return FLAGS.all(func(f): return w.get(f, false))


# ---------------------------------------------------------------- rare abilities

## What this player may wear: their own from before, and what this expedition has won.
static func rares(adv: Dictionary) -> Array:
	var out: Array = []
	for id in Game.data.get("rare", []) + adv.get("rare", []):
		if Data.ABILITIES.has(id) and not out.has(id):
			out.append(id)
	return out


static func keep(id: String) -> void:
	for key in ["rare", "abilities"]:
		var list: Array = Game.data.get(key, [])
		if not list.has(id):
			list.append(id)
			Game.data[key] = list
			Game.save()


static func grant(arena, id: String) -> void:
	for p in arena.party():
		arena._as(p, func():
			var list: Array = arena.adv.get("rare", [])
			if not list.has(id):
				list.append(id)
				arena.adv.rare = list)
	keep(id)
	arena.banner = "Rare ability: %s. Put it on from your journal." % Data.ABILITIES[id].name
	arena.banner_t = 6.0


## Puts a rare ability in its place, if nothing is hunting you and that place is not twisted.
static func equip(arena, id: String) -> bool:
	var adv: Dictionary = arena.adv
	if not Data.ABILITIES.has(id) or not Data.ABILITIES[id].get("rare", false):
		return false
	var slot: int = Data.ABILITIES[id].slot
	if not arena.Run.calm(arena) or adv.twists[slot] != "":
		return false
	adv.kits[0][slot] = id
	adv.levels[0][slot] = maxi(1, int(adv.levels[0][slot]))
	arena.Run.apply(arena)
	arena.Run.save(arena)
	return true


# ---------------------------------------------------------------- echoes

static func echoes(w: Dictionary, kind: String) -> int:
	return int(w.get("echoes", {}).get(kind, 0))


## Whether an echo can be called where you are.
static func stone(arena) -> bool:
	if not arena.Legacy.wilds(arena.adv) or not DENS.has(arena.area):
		return false
	if not arena.world_state().get(DENS[arena.area].flag, false):
		return false
	return not arena.actors.any(func(a): return a.alive and a.boss())  # also true on a friend's screen


## Stand in the circle to call it, having stepped out of it first.
static func step(arena) -> void:
	if not stone(arena):
		return
	var near: bool = arena.party().any(func(p): return p.alive and p.pos.distance_to(STONE) < REACH)
	if not near:
		arena.echo_armed = true
	elif arena.echo_armed:
		arena.echo_armed = false
		call_echo(arena)


static func call_echo(arena) -> void:
	var den: Dictionary = DENS[arena.area]
	var def: Dictionary = arena.area_def()
	var n := echoes(arena.world_state(), den.kind) + 1
	var a = arena._make_foe(den.kind)
	arena.boss_ref = a
	arena._place_sleeper(a, Vector2(def.boss[0], def.boss[1]), 560.0)
	Bosses.begin(a, arena)
	a.title = "Echo of %s (%d)" % [a.title, n]
	a.hp *= 1.0 + 0.35 * n
	a.max_hp = a.hp
	a.power = 1.0 + 0.12 * n
	a.set_meta("echo", n)
	arena.banner = "%s rises, stronger than before." % a.title
	arena.banner_t = 4.0
	Game.sfx("boom", a.pos)


static func echo_fell(arena, a) -> void:
	var w: Dictionary = arena.world_state()
	var den: Dictionary = DENS[arena.area]
	var n: int = a.get_meta("echo")
	var all: Dictionary = w.get("echoes", {})
	all[den.kind] = n
	w.echoes = all
	w.amber = int(w.get("amber", 0)) + 20 + 10 * n
	arena.banner = "The echo fades."
	arena.banner_t = 3.0
	arena.reward(120 + 40 * n, 2)
	if den.rare != "" and n == 1:
		grant(arena, den.rare)
	arena.echo_armed = false
	arena.Run.save(arena)


## The circle an echo is called from, painted on the ground.
static func draw(c: CanvasItem, arena, time: float) -> void:
	if not stone(arena):
		return
	var pulse := 0.55 + 0.35 * sin(time * 3.0)
	c.draw_circle(STONE, REACH, Color(0.75, 0.55, 1.0, 0.14))
	c.draw_arc(STONE, REACH, 0, TAU, 40, Color(0.85, 0.65, 1.0, pulse), 4.0)
	c.draw_arc(STONE, REACH * 0.55, time, time + TAU * 0.75, 30, Color(1.0, 0.9, 1.0, pulse), 3.0)


## The long road, for the journal: [what, whether it is done].
static func road(w: Dictionary) -> Array:
	return [["The Orchid Mantis, in the First Meadow", w.get("boss", false)],
		["Old Thousandfoot, under the Ancient Woodland", w.get("wood_boss", false)],
		["The False Moon, beneath the Midnight Fen", w.get("fen_boss", false)],
		["Climb to the Withered Crown (from the fen's landing)", w.get("chests", []).any(func(id): return id in HEARTS)],
		["End the Hollow Matriarch, who drinks the bloom", w.get("crown_boss", false)]]
