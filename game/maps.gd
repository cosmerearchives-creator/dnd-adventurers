extends RefCounted
## The arena maps: five per theme. A layout is a list of features; this file also runs them
## (burning, traps, hiding, healing, the fruit tree) and draws them.
##
## To change a map, edit its list in LAYOUTS. Positions are from the middle of the arena,
## whose radius is 345. Your team starts on the left (x = -210), the enemy on the right.
##   pool   p, r                   lava you burn in
##   river  a, b, w                a lava channel, w is half its width
##   vent   p, r, period, phase    warns, then erupts
##   arm    angle, spin            a bar of fire sweeping round the middle
##   stun   p                      a plate that paralyzes, then recharges
##   node   p                      a random effect, then recharges
##   gate   p, q                   step in one, come out the other
##   bumper p, r                   solid; flings you away
##   arc    a, b, period, phase    two coils that zap whatever is between them
##   leaves p, r                   hides whoever is under it
##   bloom  p                      a flower that heals once, then regrows
##   spring p, r                   heals while you stand in it
##   tree   p, r, canopy           solid trunk; hit it and it drops healing fruit
##   rock   p, r                   a boulder: blocks walking and attacks
##   wall   a, b                   a wall (a log in the grove); with period, phase and up it
##                                 rises out of the floor for `up` seconds, then sinks

const THEMES := {
	"lava": {"name": "Ember", "floor": Color(0.34, 0.26, 0.27), "lines": Color(0.26, 0.19, 0.21)},
	"trap": {"name": "Static", "floor": Color(0.25, 0.27, 0.36), "lines": Color(0.19, 0.2, 0.29)},
	"grove": {"name": "Grove", "floor": Color(0.27, 0.34, 0.22), "lines": Color(0.21, 0.27, 0.17)},
}
const THEME_ORDER := ["lava", "trap", "grove"]

const LAVA_DPS := 18.0
const VENT_WARN := 1.1
const VENT_LIVE := 0.9
const ARC_WARN := 0.8
const ARC_LIVE := 0.6
const WALL_HALF := 13.0
const WALL_WARN := 0.9
const STUN_TIME := 1.1
const STUN_GUARD := 2.0   # after a stun nothing can stun you again this long
const HEAR := 95.0        # a hidden bug is still noticed this close

static var LAYOUTS := [
	# ------------------------------------------------ lava
	{"id": "pools", "theme": "lava", "name": "Ember Pools", "hint": "Pools of lava burn whoever stands in them.", "f": [
		{"t": "rock", "p": Vector2(-105, -55), "r": 26.0},
		{"t": "rock", "p": Vector2(105, 55), "r": 26.0},
		{"t": "pool", "p": Vector2(0, -190), "r": 70.0}, {"t": "pool", "p": Vector2(0, 190), "r": 70.0},
		{"t": "pool", "p": Vector2(0, 0), "r": 48.0}, {"t": "pool", "p": Vector2(-150, -150), "r": 36.0},
		{"t": "pool", "p": Vector2(150, 150), "r": 36.0}]},
	{"id": "crucible", "theme": "lava", "name": "The Crucible", "hint": "A lake of fire in the middle. Knock them in.", "min_radius": 200.0, "f": [
		{"t": "rock", "p": Vector2(-135, -135), "r": 30.0},
		{"t": "rock", "p": Vector2(135, -135), "r": 30.0},
		{"t": "rock", "p": Vector2(-135, 135), "r": 30.0},
		{"t": "rock", "p": Vector2(135, 135), "r": 30.0},
		{"t": "pool", "p": Vector2(0, 0), "r": 112.0}]},
	{"id": "rivers", "theme": "lava", "name": "Rivers of Fire", "hint": "Cross at the gaps, or burn.", "f": [
		{"t": "wall", "a": Vector2(-120, -110), "b": Vector2(-120, -30)},
		{"t": "wall", "a": Vector2(120, 30), "b": Vector2(120, 110)},
		{"t": "river", "a": Vector2(0, -345), "b": Vector2(0, -150), "w": 30.0},
		{"t": "river", "a": Vector2(0, -60), "b": Vector2(0, 60), "w": 30.0},
		{"t": "river", "a": Vector2(0, 150), "b": Vector2(0, 345), "w": 30.0},
		{"t": "river", "a": Vector2(-345, 0), "b": Vector2(-280, 0), "w": 24.0},
		{"t": "river", "a": Vector2(280, 0), "b": Vector2(345, 0), "w": 24.0}]},
	{"id": "vents", "theme": "lava", "name": "Vent Field", "hint": "Glowing vents are about to erupt.", "f": [
		{"t": "rock", "p": Vector2(-110, 0), "r": 24.0},
		{"t": "rock", "p": Vector2(110, 0), "r": 24.0},
		{"t": "vent", "p": Vector2(0, 0), "r": 80.0, "period": 4.0, "phase": 0.0},
		{"t": "vent", "p": Vector2(-120, -170), "r": 66.0, "period": 4.0, "phase": 1.3},
		{"t": "vent", "p": Vector2(120, 170), "r": 66.0, "period": 4.0, "phase": 1.3},
		{"t": "vent", "p": Vector2(120, -170), "r": 66.0, "period": 4.0, "phase": 2.6},
		{"t": "vent", "p": Vector2(-120, 170), "r": 66.0, "period": 4.0, "phase": 2.6},
		{"t": "vent", "p": Vector2(-240, 0), "r": 54.0, "period": 5.0, "phase": 3.5},
		{"t": "vent", "p": Vector2(240, 0), "r": 54.0, "period": 5.0, "phase": 3.5}]},
	{"id": "furnace", "theme": "lava", "name": "The Turning Furnace", "hint": "Arms of fire sweep the floor. Keep moving.", "f": [
		{"t": "rock", "p": Vector2(-200, -170), "r": 30.0},
		{"t": "rock", "p": Vector2(200, 170), "r": 30.0},
		{"t": "arm", "angle": PI / 2.0, "spin": 0.5}, {"t": "arm", "angle": -PI / 2.0, "spin": 0.5},
		{"t": "pool", "p": Vector2(0, 0), "r": 46.0}]},
	# ------------------------------------------------ traps
	{"id": "static", "theme": "trap", "name": "Static Floor", "hint": "Yellow plates paralyze whatever steps on them.", "f": [
		{"t": "wall", "a": Vector2(-55, -185), "b": Vector2(55, -185), "period": 6.0, "phase": 0.0, "up": 2.6},
		{"t": "wall", "a": Vector2(-55, 185), "b": Vector2(55, 185), "period": 6.0, "phase": 0.0, "up": 2.6},
		{"t": "wall", "a": Vector2(-60, -55), "b": Vector2(-60, 55), "period": 6.0, "phase": 3.0, "up": 2.6},
		{"t": "wall", "a": Vector2(60, -55), "b": Vector2(60, 55), "period": 6.0, "phase": 3.0, "up": 2.6},
		{"t": "stun", "p": Vector2(0, 0)}, {"t": "stun", "p": Vector2(0, -130)}, {"t": "stun", "p": Vector2(0, 130)},
		{"t": "stun", "p": Vector2(0, -255)}, {"t": "stun", "p": Vector2(0, 255)},
		{"t": "stun", "p": Vector2(-110, -65)}, {"t": "stun", "p": Vector2(110, 65)},
		{"t": "stun", "p": Vector2(-110, 190)}, {"t": "stun", "p": Vector2(110, -190)}]},
	{"id": "wild", "theme": "trap", "name": "Wild Circuit", "hint": "Each node does something different. Good luck.", "f": [
		{"t": "wall", "a": Vector2(-90, -80), "b": Vector2(90, -80), "period": 6.0, "phase": 0.0, "up": 2.6},
		{"t": "wall", "a": Vector2(-90, 80), "b": Vector2(90, 80), "period": 6.0, "phase": 3.0, "up": 2.6},
		{"t": "wall", "a": Vector2(-95, -55), "b": Vector2(-95, 55), "period": 6.0, "phase": 1.5, "up": 2.6},
		{"t": "wall", "a": Vector2(95, -55), "b": Vector2(95, 55), "period": 6.0, "phase": 4.5, "up": 2.6},
		{"t": "node", "p": Vector2(0, 0)}, {"t": "node", "p": Vector2(0, -170)}, {"t": "node", "p": Vector2(0, 170)},
		{"t": "node", "p": Vector2(-170, -110)}, {"t": "node", "p": Vector2(170, 110)},
		{"t": "node", "p": Vector2(-170, 170)}, {"t": "node", "p": Vector2(170, -170)}]},
	{"id": "gates", "theme": "trap", "name": "Blink Gates", "hint": "Step into a gate and come out of its twin.", "f": [
		{"t": "wall", "a": Vector2(0, -300), "b": Vector2(0, -150), "period": 6.0, "phase": 0.0, "up": 3.0},
		{"t": "wall", "a": Vector2(0, 150), "b": Vector2(0, 300), "period": 6.0, "phase": 0.0, "up": 3.0},
		{"t": "wall", "a": Vector2(-150, -140), "b": Vector2(-60, -50), "period": 6.0, "phase": 3.0, "up": 2.6},
		{"t": "wall", "a": Vector2(60, 50), "b": Vector2(150, 140), "period": 6.0, "phase": 3.0, "up": 2.6},
		{"t": "gate", "p": Vector2(-110, -220), "q": Vector2(110, 220)},
		{"t": "gate", "p": Vector2(110, -220), "q": Vector2(-110, 220)},
		{"t": "stun", "p": Vector2(0, -90)}, {"t": "stun", "p": Vector2(0, 0)}, {"t": "stun", "p": Vector2(0, 90)}]},
	{"id": "repulsor", "theme": "trap", "name": "The Repulsor", "hint": "The orbs fling anything that touches them.", "f": [
		{"t": "wall", "a": Vector2(-145, -40), "b": Vector2(-145, 40), "period": 5.0, "phase": 0.0, "up": 2.2},
		{"t": "wall", "a": Vector2(145, -40), "b": Vector2(145, 40), "period": 5.0, "phase": 2.5, "up": 2.2},
		{"t": "bumper", "p": Vector2(0, 0), "r": 46.0}, {"t": "bumper", "p": Vector2(-20, -200), "r": 30.0},
		{"t": "bumper", "p": Vector2(20, 200), "r": 30.0}, {"t": "bumper", "p": Vector2(-250, -200), "r": 26.0},
		{"t": "bumper", "p": Vector2(250, 200), "r": 26.0}, {"t": "node", "p": Vector2(0, -105)}, {"t": "node", "p": Vector2(0, 105)}]},
	{"id": "tesla", "theme": "trap", "name": "Tesla Ring", "hint": "The coils spark before they zap. Get out of the line.", "f": [
		{"t": "wall", "a": Vector2(-130, -45), "b": Vector2(-130, 45), "period": 6.0, "phase": 1.0, "up": 2.6},
		{"t": "wall", "a": Vector2(130, -45), "b": Vector2(130, 45), "period": 6.0, "phase": 4.0, "up": 2.6},
		{"t": "arc", "a": Vector2(0, -260), "b": Vector2(-225, -130), "period": 4.5, "phase": 0.0},
		{"t": "arc", "a": Vector2(225, -130), "b": Vector2(225, 130), "period": 4.5, "phase": 0.0},
		{"t": "arc", "a": Vector2(0, 260), "b": Vector2(-225, 130), "period": 4.5, "phase": 0.0},
		{"t": "arc", "a": Vector2(0, -260), "b": Vector2(0, 260), "period": 4.5, "phase": 1.5},
		{"t": "arc", "a": Vector2(-225, -130), "b": Vector2(225, 130), "period": 4.5, "phase": 3.0},
		{"t": "arc", "a": Vector2(-225, 130), "b": Vector2(225, -130), "period": 4.5, "phase": 3.0}]},
	# ------------------------------------------------ grove
	{"id": "litter", "theme": "grove", "name": "Leaf Litter", "hint": "Under the leaves, nobody can see you.", "f": [
		{"t": "wall", "a": Vector2(-140, -80), "b": Vector2(-70, -130)},
		{"t": "wall", "a": Vector2(70, 130), "b": Vector2(140, 80)},
		{"t": "leaves", "p": Vector2(0, 0), "r": 80.0}, {"t": "leaves", "p": Vector2(-80, -205), "r": 72.0},
		{"t": "leaves", "p": Vector2(90, 205), "r": 72.0}, {"t": "leaves", "p": Vector2(190, -120), "r": 60.0},
		{"t": "leaves", "p": Vector2(-190, 120), "r": 60.0}, {"t": "bloom", "p": Vector2(0, -130)}, {"t": "bloom", "p": Vector2(0, 130)}]},
	{"id": "grass", "theme": "grove", "name": "Tall Grass", "hint": "Cross the open ground between the green bands.", "f": [
		{"t": "rock", "p": Vector2(-175, -105), "r": 22.0},
		{"t": "rock", "p": Vector2(175, 105), "r": 22.0},
		{"t": "leaves", "p": Vector2(-60, -200), "r": 62.0}, {"t": "leaves", "p": Vector2(30, -200), "r": 62.0},
		{"t": "leaves", "p": Vector2(120, -200), "r": 62.0},
		{"t": "leaves", "p": Vector2(-90, 0), "r": 58.0}, {"t": "leaves", "p": Vector2(0, 0), "r": 58.0},
		{"t": "leaves", "p": Vector2(90, 0), "r": 58.0},
		{"t": "leaves", "p": Vector2(-120, 200), "r": 62.0}, {"t": "leaves", "p": Vector2(-30, 200), "r": 62.0},
		{"t": "leaves", "p": Vector2(60, 200), "r": 62.0},
		{"t": "bloom", "p": Vector2(0, -100)}, {"t": "bloom", "p": Vector2(0, 100)}]},
	{"id": "blooms", "theme": "grove", "name": "Bloom Garden", "hint": "Flowers heal you, then need time to regrow.", "f": [
		{"t": "wall", "a": Vector2(-75, -65), "b": Vector2(-75, 65)},
		{"t": "wall", "a": Vector2(75, -65), "b": Vector2(75, 65)},
		{"t": "bloom", "p": Vector2(0, 0)}, {"t": "bloom", "p": Vector2(0, -130)}, {"t": "bloom", "p": Vector2(0, 130)},
		{"t": "bloom", "p": Vector2(-130, -190)}, {"t": "bloom", "p": Vector2(130, 190)},
		{"t": "bloom", "p": Vector2(130, -190)}, {"t": "bloom", "p": Vector2(-130, 190)},
		{"t": "leaves", "p": Vector2(0, -235), "r": 58.0}, {"t": "leaves", "p": Vector2(0, 235), "r": 58.0},
		{"t": "leaves", "p": Vector2(0, -65), "r": 44.0}, {"t": "leaves", "p": Vector2(0, 65), "r": 44.0}]},
	{"id": "oldtree", "theme": "grove", "name": "The Old Tree", "hint": "Hit the tree and it drops a healing fruit.", "f": [
		{"t": "rock", "p": Vector2(-160, -150), "r": 24.0},
		{"t": "rock", "p": Vector2(160, 150), "r": 24.0},
		{"t": "wall", "a": Vector2(-40, -190), "b": Vector2(40, -190)},
		{"t": "wall", "a": Vector2(-40, 190), "b": Vector2(40, 190)},
		{"t": "tree", "p": Vector2(0, 0), "r": 52.0, "canopy": 128.0},
		{"t": "leaves", "p": Vector2(-70, -235), "r": 52.0}, {"t": "leaves", "p": Vector2(70, 235), "r": 52.0}]},
	{"id": "thicket", "theme": "grove", "name": "Deep Thicket", "hint": "Nearly all cover. A spring heals in the clearing.", "f": [
		{"t": "wall", "a": Vector2(-190, -20), "b": Vector2(-190, 60)},
		{"t": "wall", "a": Vector2(190, -60), "b": Vector2(190, 20)},
		{"t": "rock", "p": Vector2(60, -195), "r": 20.0},
		{"t": "rock", "p": Vector2(-60, 195), "r": 20.0},
		{"t": "spring", "p": Vector2(0, 0), "r": 56.0},
		{"t": "leaves", "p": Vector2(0, -130), "r": 72.0}, {"t": "leaves", "p": Vector2(0, 130), "r": 72.0},
		{"t": "leaves", "p": Vector2(-125, -65), "r": 66.0}, {"t": "leaves", "p": Vector2(125, 65), "r": 66.0},
		{"t": "leaves", "p": Vector2(125, -65), "r": 66.0}, {"t": "leaves", "p": Vector2(-125, 65), "r": 66.0},
		{"t": "leaves", "p": Vector2(0, -260), "r": 62.0}, {"t": "leaves", "p": Vector2(0, 260), "r": 62.0},
		{"t": "leaves", "p": Vector2(-235, -160), "r": 56.0}, {"t": "leaves", "p": Vector2(235, 160), "r": 56.0}]},
]

var id := ""
var title := ""
var hint := ""
var theme := ""
var min_radius := 140.0
var features: Array = []
var fruits: Array = []  # {"pos", "t"}
var time := 0.0
var fruit_wait := 0.0


## An empty id is the plain platform.
static func make(map_id: String):
	var m = load("res://maps.gd").new()
	for layout in LAYOUTS:
		if layout.id != map_id:
			continue
		m.id = layout.id
		m.title = layout.name
		m.hint = layout.hint
		m.theme = layout.theme
		m.min_radius = layout.get("min_radius", 140.0)
		for f in layout.f:
			var copy: Dictionary = f.duplicate()
			copy.wait = 0.0
			m.features.append(copy)
	return m


static func ids() -> Array:
	return LAYOUTS.map(func(l): return l.id)


## The maps for a run of `count` rounds: the themes take turns and no map repeats.
static func run_order(count: int) -> Array:
	var themes: Array = THEME_ORDER.duplicate()
	themes.shuffle()
	var piles := {}
	for t in themes:
		piles[t] = LAYOUTS.filter(func(l): return l.theme == t).map(func(l): return l.id)
		piles[t].shuffle()
	var out: Array = []
	for i in count:
		var pile: Array = piles[themes[i % themes.size()]]
		out.append(pile[int(i / float(themes.size())) % pile.size()])
	return out


# ---------------------------------------------------------------- where is what

static func _near_line(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


## Seconds into this feature's cycle: it warns first, is live next, then rests.
func _cycle(f: Dictionary) -> float:
	return fposmod(time + f.phase, f.period)


func _arm_end(f: Dictionary) -> Vector2:
	return Vector2.from_angle(f.angle + time * f.spin) * 345.0


## Lava at this spot? `soon` also counts what is about to burn.
func burning(p: Vector2, soon: bool = false) -> bool:
	for f in features:
		match f.t:
			"pool":
				if p.distance_to(f.p) < f.r - 4.0:
					return true
			"river":
				if _near_line(p, f.a, f.b) < f.w - 2.0:
					return true
			"vent":
				var c := _cycle(f)
				if c < VENT_WARN + VENT_LIVE and (soon or c >= VENT_WARN) and p.distance_to(f.p) < f.r:
					return true
			"arm":
				var end := _arm_end(f)
				if _near_line(p, Vector2.ZERO, end) < 18.0:
					return true
				# The floor just ahead of the arm is about to burn.
				if soon and _near_line(p, Vector2.ZERO, end.rotated(signf(f.spin) * 0.35)) < 24.0:
					return true
	return false


## Is a wall standing right now? Permanent walls always are.
func standing(f: Dictionary) -> bool:
	if not f.has("period"):
		return true
	var c := _cycle(f)
	return c >= WALL_WARN and c < WALL_WARN + f.up


## Somewhere a computer player should not walk. Monsters only know to avoid fire.
func danger(p: Vector2, clever: bool) -> bool:
	if burning(p, true):
		return true
	if not clever:
		return false
	for f in features:
		if f.t == "stun" and f.wait <= 0.0 and p.distance_to(f.p) < 34.0:
			return true
		if f.t == "arc" and _cycle(f) < ARC_WARN + ARC_LIVE and _near_line(p, f.a, f.b) < 26.0:
			return true
	return false


## Bends a computer player's walk away from danger.
func steer(a, move: Vector2) -> Vector2:
	if features.is_empty():
		return move
	var clever: bool = a.kind == "wizard"
	if danger(a.pos, clever):
		for reach in [45.0, 90.0]:
			for i in 8:
				var out := Vector2.from_angle(TAU * i / 8.0 + 0.2)
				if not danger(a.pos + out * reach, clever):
					return out
		return move
	if move == Vector2.ZERO:
		return move
	var step: Vector2 = move.normalized() * 42.0
	for turn in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4]:
		var at: Vector2 = a.pos + step.rotated(turn)
		if not danger(at, clever) and solid_at(at, a.radius * 0.6) == null:
			return move.rotated(turn)
	return Vector2.ZERO


## The nearest spot to `p` that is safe to start on.
func safe_spot(p: Vector2) -> Vector2:
	for reach in [0.0, 50.0, 90.0, 130.0]:
		for i in 12:
			var at: Vector2 = p + Vector2.from_angle(TAU * i / 12.0) * reach
			if at.length() < 320.0 and not _bad_start(at):
				return at
	return p


func _bad_start(p: Vector2) -> bool:
	if solid_at(p, 24.0) != null:
		return true
	for f in features:
		match f.t:
			"pool", "bumper", "tree":
				if p.distance_to(f.p) < f.r + 26.0:
					return true
			"river", "arc":
				if _near_line(p, f.a, f.b) < f.get("w", 10.0) + 26.0:
					return true
			"stun", "node":
				if p.distance_to(f.p) < 55.0:
					return true
			"gate":
				if p.distance_to(f.p) < 55.0 or p.distance_to(f.q) < 55.0:
					return true
			"arm":
				if _near_line(p, Vector2.ZERO, _arm_end(f)) < 70.0:
					return true
	return false


func covered(p: Vector2) -> bool:
	for f in features:
		if f.t == "leaves" and p.distance_to(f.p) < f.r - 6.0:
			return true
		if f.t == "tree" and p.distance_to(f.p) < f.canopy - 6.0:
			return true
	return false


func has_cover() -> bool:
	return features.any(func(f): return f.t == "leaves" or f.t == "tree")


## The solid thing a shot at `p` runs into, or null.
func solid_at(p: Vector2, r: float):
	for f in features:
		if (f.t == "tree" or f.t == "bumper" or f.t == "rock") and p.distance_to(f.p) < f.r + r:
			return f
		if f.t == "wall" and standing(f) and _near_line(p, f.a, f.b) < WALL_HALF + r:
			return f
	return null


## Is there something solid between these two points?
func blocked(from: Vector2, to: Vector2) -> bool:
	for f in features:
		if (f.t == "tree" or f.t == "rock") and from.distance_to(f.p) > f.r + 2.0 and to.distance_to(f.p) > f.r + 2.0:
			if _near_line(f.p, from, to) < f.r - 4.0:
				return true
		elif f.t == "wall" and standing(f) and Geometry2D.segment_intersects_segment(from, to, f.a, f.b) != null:
			return true
	return false


# ---------------------------------------------------------------- the fruit tree

## Something struck the tree from `from`: a fruit falls near that side of the trunk.
func shake_tree(f: Dictionary, from: Vector2, arena) -> void:
	if fruit_wait > 0.0 or fruits.size() >= 4:
		return
	fruit_wait = 0.7
	var out: Vector2 = (from - f.p).normalized()
	if out == Vector2.ZERO:
		out = Vector2.DOWN
	var at: Vector2 = f.p + out.rotated(randf_range(-0.35, 0.35)) * (f.r + randf_range(30.0, 48.0))
	fruits.append({"pos": at, "t": 14.0})
	arena._ring(at, 16.0, Color(1.0, 0.45, 0.5))


## An attack that reaches `reach` from `from` (a swing or a burst) also shakes the tree.
func strike_area(from: Vector2, reach: float, dir: Vector2, half: float, arena) -> void:
	for f in features:
		if f.t != "tree":
			continue
		var to: Vector2 = f.p - from
		if to.length() > reach + f.r:
			continue
		if dir == Vector2.ZERO or absf(dir.angle_to(to)) <= half + asin(clampf(f.r / maxf(to.length(), 1.0), 0.0, 1.0)):
			shake_tree(f, from, arena)


# ---------------------------------------------------------------- every frame

func update(delta: float, arena) -> void:
	time += delta
	fruit_wait -= delta
	for f in features:
		f.wait = maxf(0.0, f.wait - delta)
	for fruit in fruits:
		fruit.t -= delta
	for a in arena.actors:
		if a.alive:
			_touch(a, delta, arena)
	fruits = fruits.filter(func(fruit): return fruit.t > 0.0)


func _touch(a, delta: float, arena) -> void:
	# Solid things push you out, dummies included.
	for f in features:
		if f.t == "wall" and standing(f):
			_push_off_wall(a, f)
			continue
		if f.t != "tree" and f.t != "bumper" and f.t != "rock":
			continue
		var away: Vector2 = a.pos - f.p
		var gap: float = f.r + a.radius * 0.8
		if away.length() >= gap:
			continue
		var n: Vector2 = away.normalized() if away != Vector2.ZERO else Vector2.UP
		a.pos = f.p + n * gap
		if f.t == "bumper":
			a.knock = n * 640.0 * (1.0 - a.resist * 0.6)
			a.rush_t = 0.0
			f.flash = time
			Game.sfx("hit")
	a.last_pos = a.pos
	if a.kind == "dummy":
		return
	a.hidden = covered(a.pos) and a.reveal_t <= 0.0

	if burning(a.pos):
		a.env_acc += LAVA_DPS * delta * (0.4 if a.kind == "warden" else 1.0)
		if a.env_acc >= 6.0:
			arena.dot(a, a.env_acc, Color(1.0, 0.6, 0.2))
			a.env_acc = 0.0
			arena.ignite(a, 3.0, 1.0, null)
	if not a.alive:
		return

	for f in features:
		match f.t:
			"stun":
				if f.wait <= 0.0 and a.pos.distance_to(f.p) < 26.0 + a.radius * 0.4:
					f.wait = 4.0
					arena._ring(f.p, 40.0, Color(1.0, 0.95, 0.4))
					stun(a, STUN_TIME, arena)
			"node":
				if f.wait <= 0.0 and a.pos.distance_to(f.p) < 24.0 + a.radius * 0.4:
					f.wait = 5.0
					_random_effect(a, f, arena)
			"gate":
				if a.port_t <= 0.0:
					for pair in [[f.p, f.q], [f.q, f.p]]:
						if a.pos.distance_to(pair[0]) < 24.0:
							a.port_t = 1.5
							arena._ring(pair[0], 34.0, Color(0.6, 0.8, 1.0))
							a.pos = pair[1]
							a.knock = Vector2.ZERO
							a.rush_t = 0.0
							arena._ring(pair[1], 34.0, Color(0.6, 0.8, 1.0))
							break
			"arc":
				var c := _cycle(f)
				if c >= ARC_WARN and c < ARC_WARN + ARC_LIVE and a.stun_guard <= 0.0 and _near_line(a.pos, f.a, f.b) < 8.0 + a.radius * 0.6:
					arena.dot(a, 9.0, Color(1.0, 0.95, 0.5))
					stun(a, 0.9, arena)
			"bloom":
				if f.wait <= 0.0 and a.kind == "wizard" and a.hp < a.max_hp - 4.0 and a.pos.distance_to(f.p) < 20.0 + a.radius * 0.5:
					f.wait = 9.0
					arena.heal(a, 24.0)
					arena._ring(f.p, 30.0, Color(1.0, 0.7, 0.9))
			"spring":
				if a.kind == "wizard" and a.pos.distance_to(f.p) < f.r:
					a.spring_acc += 7.0 * delta
					if a.spring_acc >= 3.5:
						arena.heal(a, a.spring_acc)
						a.spring_acc = 0.0
	if a.kind == "wizard" and a.hp < a.max_hp - 1.0:
		for fruit in fruits:
			if fruit.t > 0.0 and a.pos.distance_to(fruit.pos) < a.radius + 10.0:
				fruit.t = 0.0
				arena.heal(a, 16.0)


## Keeps a bug on the side of the wall it came from, even at dashing speed.
func _push_off_wall(a, f: Dictionary) -> void:
	var near: Vector2 = Geometry2D.get_closest_point_to_segment(a.pos, f.a, f.b)
	var gap: float = WALL_HALF + a.radius * 0.8
	var crossed: bool = a.last_pos.distance_to(a.pos) < 80.0 and Geometry2D.segment_intersects_segment(a.last_pos, a.pos, f.a, f.b) != null
	if a.pos.distance_to(near) >= gap and not crossed:
		return
	var n: Vector2 = a.pos - near
	if crossed:
		near = Geometry2D.get_closest_point_to_segment(a.last_pos, f.a, f.b)
		n = a.last_pos - near
	if n == Vector2.ZERO:
		n = (f.b - f.a).orthogonal()
	a.pos = near + n.normalized() * gap


func stun(a, seconds: float, arena) -> void:
	if a.stun_guard > 0.0 or a.shield_hp > 0.0 or a.kind == "warden":
		return
	a.stun_t = seconds
	a.stun_guard = seconds + STUN_GUARD
	a.rush_t = 0.0
	arena.say(a.pos, "PARALYZED", Color(1.0, 0.95, 0.4))


func _random_effect(a, f: Dictionary, arena) -> void:
	arena._ring(f.p, 40.0, Color(0.75, 0.6, 1.0))
	match randi() % 6:
		0:
			stun(a, STUN_TIME, arena)
		1:
			a.slow_t = 3.0
			arena.say(a.pos, "SLOWED", Color(0.6, 0.75, 1.0))
		2:
			a.haste_t = 4.0
			arena.say(a.pos, "HASTE", Color(1.0, 0.85, 0.3))
		3:
			arena.say(a.pos, "SHOCK", Color(1.0, 0.6, 0.6))
			arena.dot(a, 14.0, Color(1.0, 0.95, 0.5))
		4:
			arena.say(a.pos, "WARP", Color(0.8, 0.7, 1.0))
			a.pos = safe_spot(Vector2.from_angle(randf() * TAU) * randf_range(60.0, minf(250.0, arena.radius - 40.0)))
			a.knock = Vector2.ZERO
			arena._ring(a.pos, 30.0, Color(0.75, 0.6, 1.0))
		5:
			arena.say(a.pos, "CHARGED", Color(0.55, 1.0, 0.65))
			arena.heal(a, 18.0)


# ---------------------------------------------------------------- drawing the floor

func draw_floor(c: CanvasItem, radius: float) -> void:
	for f in features:
		match f.t:
			"pool":
				_lava_disc(c, f.p, f.r)
			"river":
				_lava_line(c, f.a, f.b, f.w)
			"vent":
				_draw_vent(c, f)
			"arm":
				var end := _arm_end(f).limit_length(radius)
				_lava_line(c, Vector2.ZERO, end, 17.0)
				c.draw_line(Vector2.ZERO, _arm_end(f).rotated(signf(f.spin) * 0.3).limit_length(radius), Color(1.0, 0.5, 0.15, 0.25), 6.0, true)
			"stun":
				var live: bool = f.wait <= 0.0
				c.draw_circle(f.p, 28.0, Color(0.12, 0.13, 0.19))
				c.draw_circle(f.p, 23.0, Color(0.95, 0.82, 0.2, 0.75) if live else Color(0.42, 0.42, 0.45, 0.6))
				_bolt(c, f.p, 15.0, Color(0.15, 0.12, 0.05) if live else Color(0.2, 0.2, 0.22))
			"node":
				var on: bool = f.wait <= 0.0
				var hue := Color.from_hsv(fposmod(time * 0.35 + f.p.x * 0.003, 1.0), 0.6, 1.0) if on else Color(0.45, 0.45, 0.5)
				c.draw_circle(f.p, 26.0, Color(0.12, 0.13, 0.19))
				c.draw_arc(f.p, 20.0, 0, TAU, 32, hue, 4.0, true)
				c.draw_circle(f.p, 8.0, hue)
			"gate":
				for end in [f.p, f.q]:
					var col := Color(0.4, 0.75, 1.0) if f.p.x < 0.0 else Color(1.0, 0.55, 0.85)
					c.draw_circle(end, 30.0, Color(col, 0.22))
					for i in 3:
						var spin: float = time * 2.5 + TAU * i / 3.0
						c.draw_arc(end, 26.0, spin, spin + 1.4, 12, col, 4.0, true)
					c.draw_circle(end, 9.0, Color(col, 0.8))
			"bumper":
				var hot: bool = time - f.get("flash", -9.0) < 0.15
				c.draw_circle(f.p, f.r + 4.0, Color(0.11, 0.12, 0.17))
				c.draw_circle(f.p, f.r, Color(0.9, 0.95, 1.0) if hot else Color(0.35, 0.55, 0.9))
				c.draw_arc(f.p, f.r * 0.62, 0, TAU, 32, Color(0.75, 0.9, 1.0), 4.0, true)
			"arc":
				_draw_arc_trap(c, f)
			"spring":
				c.draw_circle(f.p, f.r, Color(0.3, 0.7, 0.75, 0.55))
				for i in 3:
					var k := fposmod(time * 0.5 + i / 3.0, 1.0)
					c.draw_arc(f.p, f.r * k, 0, TAU, 36, Color(0.75, 1.0, 0.95, 0.7 * (1.0 - k)), 3.0, true)
			"bloom":
				_draw_bloom(c, f)
			"tree":
				c.draw_circle(f.p + Vector2(0, 8), f.r + 6.0, Color(0, 0, 0, 0.3))
				for i in 7:
					var d := Vector2.from_angle(TAU * i / 7.0 + 0.3)
					c.draw_line(f.p + d * f.r * 0.6, f.p + d * (f.r + 16.0), Color(0.33, 0.22, 0.13), 10.0, true)
				c.draw_circle(f.p, f.r, Color(0.42, 0.29, 0.17))
				for ring in [0.75, 0.5, 0.25]:
					c.draw_arc(f.p, f.r * ring, 0, TAU, 32, Color(0.3, 0.2, 0.12), 3.0, true)
	for f in features:
		if f.t == "rock":
			_draw_rock(c, f)
		elif f.t == "wall":
			_draw_wall(c, f)
	for fruit in fruits:
		var hop: float = absf(sin(fruit.t * 7.0)) * 5.0 * clampf(fruit.t - 12.5, 0.0, 1.0)
		var at: Vector2 = fruit.pos + Vector2(0, -hop)
		c.draw_circle(at, 12.0, Color(1.0, 0.85, 0.85, 0.35))
		c.draw_circle(at, 9.0, Color(0.93, 0.22, 0.33))
		c.draw_circle(at + Vector2(-3, -3), 2.6, Color(1.0, 0.8, 0.8))
		c.draw_line(at + Vector2(0, -8), at + Vector2(4, -13), Color(0.4, 0.75, 0.25), 3.0, true)


func _draw_rock(c: CanvasItem, f: Dictionary) -> void:
	var body := Color(0.45, 0.42, 0.42) if theme == "lava" else Color(0.5, 0.53, 0.45)
	c.draw_circle(f.p + Vector2(0, 8), f.r + 2.0, Color(0, 0, 0, 0.35))
	c.draw_circle(f.p, f.r + 2.5, Color(0.11, 0.1, 0.11))
	c.draw_circle(f.p, f.r, body.darkened(0.25))
	c.draw_circle(f.p + Vector2(-3, -5), f.r * 0.74, body)
	c.draw_circle(f.p + Vector2(-f.r * 0.3, -f.r * 0.35), f.r * 0.22, body.lightened(0.25))


## A rounded bar, drawn as a line with round ends.
func _bar(c: CanvasItem, a: Vector2, b: Vector2, w: float, color: Color) -> void:
	c.draw_line(a, b, color, w * 2.0, true)
	c.draw_circle(a, w, color)
	c.draw_circle(b, w, color)


func _draw_wall(c: CanvasItem, f: Dictionary) -> void:
	if theme == "grove":
		_bar(c, f.a + Vector2(0, 7), f.b + Vector2(0, 7), WALL_HALF, Color(0, 0, 0, 0.3))
		_bar(c, f.a, f.b, WALL_HALF + 2.0, Color(0.12, 0.08, 0.05))
		_bar(c, f.a, f.b, WALL_HALF, Color(0.47, 0.32, 0.18))
		_bar(c, f.a.lerp(f.b, 0.08), f.a.lerp(f.b, 0.92), 3.0, Color(0.6, 0.43, 0.25))
		c.draw_arc(f.b, WALL_HALF * 0.55, 0, TAU, 16, Color(0.7, 0.55, 0.35), 2.5, true)
		return
	var rise := 1.0
	if f.has("period"):
		var cyc := _cycle(f)
		if not standing(f):
			# The slot it comes out of; it flickers just before it does.
			var warn: float = cyc / WALL_WARN if cyc < WALL_WARN else 0.0
			_bar(c, f.a, f.b, 7.0, Color(0.1, 0.11, 0.17))
			c.draw_line(f.a, f.b, Color(0.4, 0.8, 1.0, 0.25 + 0.75 * warn * (0.5 + 0.5 * sin(time * 30.0))), 4.0, true)
			return
		rise = clampf(minf(cyc - WALL_WARN, WALL_WARN + f.up - cyc) / 0.18, 0.15, 1.0)
	var lift := Vector2(0, -14.0 * rise)
	var side := Color(0.2, 0.35, 0.6) if theme == "trap" else Color(0.24, 0.18, 0.18)
	var top := Color(0.55, 0.85, 1.0) if theme == "trap" else Color(0.43, 0.36, 0.36)
	_bar(c, f.a + Vector2(0, 6), f.b + Vector2(0, 6), WALL_HALF, Color(0, 0, 0, 0.3))
	_bar(c, f.a, f.b, WALL_HALF + 2.0, Color(0.09, 0.09, 0.13))
	_bar(c, f.a, f.b, WALL_HALF, side)
	_bar(c, f.a + lift, f.b + lift, WALL_HALF + 1.5, Color(0.09, 0.09, 0.13))
	_bar(c, f.a + lift, f.b + lift, WALL_HALF - 1.0, top)
	c.draw_line(f.a + lift, f.b + lift, Color(1, 1, 1, 0.5), 3.0, true)


func _lava_disc(c: CanvasItem, p: Vector2, r: float) -> void:
	c.draw_circle(p, r + 5.0, Color(0.16, 0.09, 0.08))
	c.draw_circle(p, r, Color(0.78, 0.22, 0.05))
	for i in 5:
		var d := Vector2.from_angle(i * 2.39 + time * 0.25)
		var k := 0.5 + 0.5 * sin(time * 1.7 + i * 2.1)
		c.draw_circle(p + d * r * 0.55, r * (0.16 + 0.12 * k), Color(1.0, 0.55, 0.1, 0.75))
	c.draw_arc(p, r - 1.0, 0, TAU, 56, Color(1.0, 0.72, 0.2), 3.0, true)


func _lava_line(c: CanvasItem, a: Vector2, b: Vector2, w: float) -> void:
	for layer in [[w + 5.0, Color(0.16, 0.09, 0.08)], [w, Color(0.82, 0.25, 0.05)]]:
		c.draw_line(a, b, layer[1], layer[0] * 2.0, true)
		c.draw_circle(a, layer[0], layer[1])
		c.draw_circle(b, layer[0], layer[1])
	var count := maxi(1, int(a.distance_to(b) / 45.0))
	for i in count:
		var k := fposmod((i + time * 0.6) / count, 1.0)
		c.draw_circle(a.lerp(b, k), w * (0.35 + 0.15 * sin(time * 2.0 + i)), Color(1.0, 0.58, 0.1, 0.8))


func _draw_vent(c: CanvasItem, f: Dictionary) -> void:
	var cyc := _cycle(f)
	c.draw_circle(f.p, f.r * 0.3, Color(0.13, 0.08, 0.08))
	c.draw_arc(f.p, f.r, 0, TAU, 56, Color(1.0, 0.5, 0.2, 0.3), 2.0, true)
	for i in 3:
		var d := Vector2.from_angle(TAU * i / 3.0)
		c.draw_line(f.p, f.p + d * f.r * 0.45, Color(0.13, 0.08, 0.08), 5.0, true)
	if cyc < VENT_WARN:
		var k := cyc / VENT_WARN
		c.draw_circle(f.p, f.r * k, Color(1.0, 0.45, 0.1, 0.35))
		c.draw_arc(f.p, f.r, 0, TAU, 56, Color(1.0, 0.7, 0.25, 0.5 + 0.5 * k), 4.0, true)
	elif cyc < VENT_WARN + VENT_LIVE:
		_lava_disc(c, f.p, f.r)
		for i in 7:
			var d := Vector2.from_angle(i * 2.4 + cyc * 3.0)
			c.draw_circle(f.p + d * f.r * fposmod(i * 0.29 + cyc, 1.0), 9.0, Color(1.0, 0.85, 0.35, 0.9))


func _draw_arc_trap(c: CanvasItem, f: Dictionary) -> void:
	var cyc := _cycle(f)
	if cyc < ARC_WARN:
		c.draw_dashed_line(f.a, f.b, Color(1.0, 0.95, 0.4, 0.35 + 0.5 * cyc / ARC_WARN), 3.0, 14.0)
	elif cyc < ARC_WARN + ARC_LIVE:
		var side: Vector2 = (f.b - f.a).orthogonal().normalized()
		var pts := PackedVector2Array()
		var n := 14
		for i in n + 1:
			var jag: float = 0.0 if i == 0 or i == n else sin(i * 12.9 + floorf(time * 24.0) * 4.7) * 12.0
			pts.append(f.a.lerp(f.b, float(i) / n) + side * jag)
		c.draw_polyline(pts, Color(0.55, 0.7, 1.0, 0.6), 12.0, true)
		c.draw_polyline(pts, Color(1.0, 1.0, 0.8), 4.0, true)
	for end in [f.a, f.b]:
		c.draw_circle(end, 15.0, Color(0.11, 0.12, 0.17))
		c.draw_circle(end, 10.0, Color(1.0, 0.92, 0.4) if cyc < ARC_WARN + ARC_LIVE else Color(0.45, 0.55, 0.8))


func _draw_bloom(c: CanvasItem, f: Dictionary) -> void:
	for i in 4:
		var d := Vector2.from_angle(TAU * i / 4.0 + 0.6)
		c.draw_line(f.p, f.p + d * 22.0, Color(0.25, 0.55, 0.2), 7.0, true)
	if f.wait <= 0.0:
		var sway := sin(time * 2.0 + f.p.x) * 0.15
		for i in 6:
			var d := Vector2.from_angle(TAU * i / 6.0 + sway)
			c.draw_circle(f.p + d * 11.0, 8.0, Color(1.0, 0.6, 0.82))
		c.draw_circle(f.p, 8.0, Color(1.0, 0.9, 0.4))
	else:
		# The bud swells as it grows back.
		c.draw_circle(f.p, 3.0 + 6.0 * (1.0 - f.wait / 9.0), Color(0.55, 0.75, 0.35))


func _bolt(c: CanvasItem, p: Vector2, size: float, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(0.25, -1.0) * size, p + Vector2(-0.55, 0.15) * size,
		p + Vector2(-0.05, 0.15) * size, p + Vector2(-0.25, 1.0) * size, p + Vector2(0.55, -0.15) * size,
		p + Vector2(0.05, -0.15) * size]), color)


# ---------------------------------------------------------------- drawing the leaves

## Drawn over the bugs. A patch with one of your team in it turns see-through.
func draw_cover(c: CanvasItem, team: Array) -> void:
	for f in features:
		if f.t != "leaves" and f.t != "tree":
			continue
		var r: float = f.r if f.t == "leaves" else f.canopy
		var thin: bool = team.any(func(a): return a.alive and a.pos.distance_to(f.p) < r - 4.0)
		var alpha := 0.42 if thin else 1.0
		if f.t == "tree":
			# A ring of foliage round the trunk, which stays in view.
			for i in 9:
				var at: Vector2 = f.p + Vector2.from_angle(TAU * i / 9.0) * (r - 42.0)
				leaf_patch(c, at, 46.0, alpha, i)
		else:
			leaf_patch(c, f.p, r, alpha, int(absf(f.p.x + f.p.y)))


## One clump of leaves of radius `r`. The phone build stamps it from the atlas.
static func leaf_patch(c: CanvasItem, p: Vector2, r: float, alpha: float, turn: int) -> void:
	var bugs = load("res://bugs.gd")
	var size := r / 64.0
	var xform := Transform2D(turn * 1.3, Vector2(size, size), 0.0, p)
	if bugs.atlas != null:
		bugs._stamp(c, "leaves", xform, Color(1, 1, 1, alpha))
	else:
		c.draw_set_transform_matrix(xform)
		paint_leaves(c, alpha)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## The clump itself, drawn for a radius of 64.
static func paint_leaves(c: CanvasItem, alpha: float) -> void:
	c.draw_circle(Vector2.ZERO, 56.0, Color(0.17, 0.33, 0.13, alpha))
	var greens := [Color(0.24, 0.46, 0.17), Color(0.33, 0.57, 0.2), Color(0.43, 0.66, 0.24), Color(0.29, 0.52, 0.19)]
	for i in 34:
		var rim := i < 17
		var turn: float = TAU * i / 17.0 + (0.0 if rim else 0.19)
		var at := Vector2.from_angle(turn) * ((50.0 if rim else 27.0) + (i % 3) * 3.0)
		var d := Vector2.from_angle(turn + 0.7 * sin(i * 3.1))
		var s := d.orthogonal()
		var leaf := PackedVector2Array([at - d * 17.0, at - d * 6.0 + s * 9.0, at + d * 7.0 + s * 7.0, at + d * 18.0,
			at + d * 7.0 - s * 7.0, at - d * 6.0 - s * 9.0])
		c.draw_colored_polygon(leaf, Color(greens[i % 4], alpha))
		c.draw_line(at - d * 14.0, at + d * 12.0, Color(0.15, 0.3, 0.1, alpha * 0.8), 1.6, true)
