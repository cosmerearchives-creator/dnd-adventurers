extends RefCounted
## The adventure's world: screens-and-a-half sized areas on a grid, joined at their edges.
## Each area is data: what is in it (the same features as the arena maps, see maps.gd), the
## sleeping camps, and perhaps a chest. Add an area by adding an entry and an exit to it.

const Maps = preload("res://maps.gd")

const HALF := Vector2(900, 600)  # every area is 1800 x 1200
const DOOR := 150.0              # half the width of the opening in an edge
const KEYS_NEEDED := 2
const START := "0,0"
const SIDES := {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "w": Vector2i(-1, 0)}
const OPPOSITE := {"n": "s", "s": "n", "e": "w", "w": "e"}

## exits: which edges open. seal: an edge that stays shut until you hold the keys.
## camps: [x, y, {monster: count}] where "rival" is a rival bug. chest: [x, y, reward].
static var AREAS := {
	"0,0": {"name": "The Crossroads", "theme": "meadow", "exits": "nsew", "camps": [], "f": [
		{"t": "high", "box": Rect2(-760, -500, 380, 250), "h": 1},
		{"t": "ramp", "box": Rect2(-640, -250, 140, 130), "up": Vector2(0, -1), "h": 1},
		{"t": "pit", "box": Rect2(180, -450, 220, 150)},
		{"t": "spring", "p": Vector2(0, 0), "r": 80.0},
		{"t": "gale", "box": Rect2(-330, 300, 660, 100), "dir": Vector2(1, 0)},
		{"t": "bloom", "p": Vector2(-190, -130)}, {"t": "bloom", "p": Vector2(190, -130)},
		{"t": "bloom", "p": Vector2(-190, 130)}, {"t": "bloom", "p": Vector2(190, 130)},
		{"t": "rock", "p": Vector2(540, 300), "r": 60.0},
		{"t": "leaves", "p": Vector2(520, -350), "r": 90.0}, {"t": "leaves", "p": Vector2(-540, 340), "r": 90.0},
		{"t": "wall", "a": Vector2(420, 120), "b": Vector2(640, 120)}]},
	"0,1": {"name": "Low Meadow", "theme": "meadow", "exits": "n", "chest": [0, 420, "point"],
		"camps": [[-430, -150, {"imp": 3}], [420, 0, {"imp": 4}], [-200, 330, {"imp": 2, "spitter": 1}]], "f": [
		{"t": "high", "box": Rect2(-820, -90, 260, 260), "h": 1},
		{"t": "ramp", "box": Rect2(-560, -20, 140, 120), "up": Vector2(-1, 0), "h": 1},
		{"t": "pit", "box": Rect2(-660, -350, 200, 140)},
		{"t": "gale", "box": Rect2(-380, -270, 760, 100), "dir": Vector2(-1, 0)},
		{"t": "pit", "box": Rect2(500, 260, 220, 140)},
		{"t": "leaves", "p": Vector2(-150, -60), "r": 100.0}, {"t": "leaves", "p": Vector2(170, 180), "r": 100.0},
		{"t": "leaves", "p": Vector2(620, -330), "r": 110.0}, {"t": "bloom", "p": Vector2(0, 40)},
		{"t": "rock", "p": Vector2(-560, 250), "r": 55.0}, {"t": "rock", "p": Vector2(330, -300), "r": 45.0},
		{"t": "wall", "a": Vector2(-260, 420), "b": Vector2(-260, 560)}, {"t": "wall", "a": Vector2(260, 420), "b": Vector2(260, 560)}]},
	"-1,0": {"name": "Whisper Woods", "theme": "grove", "exits": "en", "chest": [-740, 420, "xp"],
		"camps": [[260, 260, {"imp": 4}], [-300, -240, {"spitter": 2, "imp": 2}], [-520, 250, {"brute": 1, "imp": 2}]], "f": [
		{"t": "high", "box": Rect2(-470, -430, 340, 270), "h": 1},
		{"t": "ramp", "box": Rect2(-370, -160, 140, 130), "up": Vector2(0, -1), "h": 1},
		{"t": "pit", "box": Rect2(520, -40, 200, 150)},
		{"t": "wall", "a": Vector2(420, -420), "b": Vector2(420, -150)}, {"t": "wall", "a": Vector2(80, -140), "b": Vector2(420, -150)},
		{"t": "wall", "a": Vector2(-120, 120), "b": Vector2(-120, 450)}, {"t": "wall", "a": Vector2(-650, 60), "b": Vector2(-380, 60)},
		{"t": "leaves", "p": Vector2(300, 40), "r": 100.0}, {"t": "leaves", "p": Vector2(-20, -330), "r": 120.0},
		{"t": "leaves", "p": Vector2(-560, -300), "r": 120.0}, {"t": "leaves", "p": Vector2(-330, 330), "r": 90.0},
		{"t": "leaves", "p": Vector2(560, 380), "r": 110.0}, {"t": "leaves", "p": Vector2(-700, 420), "r": 100.0},
		{"t": "bloom", "p": Vector2(180, -300)}, {"t": "rock", "p": Vector2(100, 380), "r": 48.0}]},
	"-1,-1": {"name": "Old Tree Glade", "theme": "grove", "exits": "s", "chest": [0, -430, "key"],
		"camps": [[-430, 220, {"spitter": 3}], [430, 180, {"brute": 1, "imp": 3}], [0, -300, {"brute": 2}]], "f": [
		{"t": "high", "box": Rect2(-240, -600, 480, 260), "h": 1},
		{"t": "ramp", "box": Rect2(240, -520, 140, 130), "up": Vector2(-1, 0), "h": 1},
		{"t": "tree", "p": Vector2(0, -20), "r": 90.0, "canopy": 220.0},
		{"t": "pit", "box": Rect2(-760, -420, 180, 190)}, {"t": "pit", "box": Rect2(580, -420, 180, 190)},
		{"t": "leaves", "p": Vector2(-650, -60), "r": 120.0}, {"t": "leaves", "p": Vector2(650, -80), "r": 120.0},
		{"t": "leaves", "p": Vector2(-300, 400), "r": 100.0}, {"t": "leaves", "p": Vector2(320, 420), "r": 100.0},
		{"t": "bloom", "p": Vector2(-260, -20)}, {"t": "bloom", "p": Vector2(260, -20)},
		{"t": "rock", "p": Vector2(-650, 380), "r": 60.0}, {"t": "rock", "p": Vector2(660, 360), "r": 50.0}]},
	"1,0": {"name": "Static Flats", "theme": "trap", "exits": "wn", "chest": [720, 420, "point"],
		"camps": [[-200, 280, {"imp": 5}], [380, -220, {"spitter": 3}], [520, 280, {"rival": 1, "imp": 2}]], "f": [
		{"t": "pit", "box": Rect2(-430, -450, 230, 160)},
		{"t": "pit", "box": Rect2(280, 340, 200, 140)},
		{"t": "stun", "p": Vector2(-420, 0)}, {"t": "stun", "p": Vector2(-330, -90)}, {"t": "stun", "p": Vector2(-330, 90)},
		{"t": "stun", "p": Vector2(120, -60)}, {"t": "stun", "p": Vector2(220, 60)}, {"t": "stun", "p": Vector2(120, 180)},
		{"t": "node", "p": Vector2(-60, -260)}, {"t": "node", "p": Vector2(600, 0)}, {"t": "node", "p": Vector2(-560, 320)},
		{"t": "bumper", "p": Vector2(-120, 30), "r": 50.0}, {"t": "bumper", "p": Vector2(420, 120), "r": 40.0},
		{"t": "bumper", "p": Vector2(-500, -300), "r": 45.0}, {"t": "wall", "a": Vector2(600, 180), "b": Vector2(600, 500)},
		{"t": "wall", "a": Vector2(180, -430), "b": Vector2(180, -200)}]},
	"1,-1": {"name": "Broken Circuit", "theme": "trap", "exits": "s", "chest": [0, -460, "key"],
		"camps": [[-480, -100, {"rival": 1}], [480, -120, {"rival": 1}], [0, -250, {"brute": 1, "spitter": 2}]], "f": [
		{"t": "high", "box": Rect2(-140, -580, 280, 200), "h": 1},
		{"t": "ramp", "box": Rect2(-70, -380, 140, 120), "up": Vector2(0, -1), "h": 1},
		{"t": "pit", "box": Rect2(-820, -90, 180, 220)}, {"t": "pit", "box": Rect2(640, -90, 180, 220)},
		{"t": "gate", "p": Vector2(-700, 400), "q": Vector2(700, -400)}, {"t": "gate", "p": Vector2(700, 400), "q": Vector2(-700, -400)},
		{"t": "wall", "a": Vector2(-700, 160), "b": Vector2(-220, 160)}, {"t": "wall", "a": Vector2(220, 160), "b": Vector2(700, 160)},
		{"t": "wall", "a": Vector2(-200, 160), "b": Vector2(200, 160), "period": 5.0, "phase": 0.0, "up": 2.2},
		{"t": "wall", "a": Vector2(-240, -340), "b": Vector2(-240, -120), "period": 6.0, "phase": 1.5, "up": 3.0},
		{"t": "wall", "a": Vector2(240, -340), "b": Vector2(240, -120), "period": 6.0, "phase": 4.5, "up": 3.0},
		{"t": "stun", "p": Vector2(-190, -300)}, {"t": "stun", "p": Vector2(190, -300)}, {"t": "node", "p": Vector2(0, -60)},
		{"t": "arc", "a": Vector2(-640, -200), "b": Vector2(-360, -360), "period": 4.5, "phase": 0.0},
		{"t": "arc", "a": Vector2(640, -200), "b": Vector2(360, -360), "period": 4.5, "phase": 2.0}]},
	"0,-1": {"name": "Cinder Pass", "theme": "lava", "exits": "sn", "seal": "n", "chest": [-740, -400, "xp"],
		"camps": [[-430, 100, {"imp": 4, "spitter": 1}], [430, -120, {"brute": 2}], [-350, -350, {"spitter": 3}], [400, 320, {"brute": 1, "imp": 3}]], "f": [
		{"t": "high", "box": Rect2(-520, -500, 260, 240), "h": 1},
		{"t": "ramp", "box": Rect2(-440, -260, 140, 110), "up": Vector2(0, -1), "h": 1},
		{"t": "pit", "box": Rect2(560, 130, 220, 130)},
		{"t": "river", "a": Vector2(-900, 260), "b": Vector2(-240, 200), "w": 42.0},
		{"t": "river", "a": Vector2(240, 80), "b": Vector2(900, 40), "w": 42.0},
		{"t": "river", "a": Vector2(-200, -180), "b": Vector2(200, -230), "w": 36.0},
		{"t": "pool", "p": Vector2(0, 40), "r": 110.0}, {"t": "pool", "p": Vector2(-640, -120), "r": 90.0},
		{"t": "pool", "p": Vector2(620, -360), "r": 100.0}, {"t": "pool", "p": Vector2(-250, 420), "r": 70.0},
		{"t": "vent", "p": Vector2(230, 260), "r": 75.0, "period": 4.5, "phase": 0.0},
		{"t": "vent", "p": Vector2(-260, -40), "r": 75.0, "period": 4.5, "phase": 2.0},
		{"t": "rock", "p": Vector2(-200, -470), "r": 55.0}, {"t": "rock", "p": Vector2(200, -470), "r": 55.0}]},
	"0,-2": {"name": "The Scorpion's Den", "theme": "lava", "exits": "s", "boss": [0, -220],
		"camps": [], "f": [
		{"t": "pit", "box": Rect2(-780, -90, 160, 240)}, {"t": "pit", "box": Rect2(620, -90, 160, 240)},
		{"t": "pool", "p": Vector2(-520, -260), "r": 140.0}, {"t": "pool", "p": Vector2(520, -260), "r": 140.0},
		{"t": "pool", "p": Vector2(-560, 260), "r": 100.0}, {"t": "pool", "p": Vector2(560, 260), "r": 100.0},
		{"t": "rock", "p": Vector2(-240, 80), "r": 55.0}, {"t": "rock", "p": Vector2(240, 80), "r": 55.0},
		{"t": "vent", "p": Vector2(-300, -250), "r": 80.0, "period": 5.0, "phase": 0.0},
		{"t": "vent", "p": Vector2(300, -250), "r": 80.0, "period": 5.0, "phase": 2.5}]},
}


static func coords(key: String) -> Vector2i:
	var bits := key.split(",")
	return Vector2i(int(bits[0]), int(bits[1]))


static func neighbour(key: String, side: String) -> String:
	var at: Vector2i = coords(key) + SIDES[side]
	return "%d,%d" % [at.x, at.y]


## The middle of an edge's opening.
static func door(side: String) -> Vector2:
	return Vector2(SIDES[side]) * HALF


static func make_map(key: String):
	var area: Dictionary = AREAS[key]
	var m = Maps.new()
	m.id = "area " + key
	m.title = area.name
	m.theme = area.theme
	m.shapes.append(PackedVector2Array([-HALF, Vector2(HALF.x, -HALF.y), HALF, Vector2(-HALF.x, HALF.y)]))
	m.cell = 32.0
	m.extent = Vector2i((HALF / 32.0).ceil())
	for f in area.f:
		var copy: Dictionary = f.duplicate()
		copy.wait = 0.0
		m.features.append(copy)
	return m


# ---------------------------------------------------------------- drawing

const EDGE := {"meadow": Color(0.11, 0.2, 0.11), "grove": Color(0.08, 0.16, 0.08), "trap": Color(0.09, 0.1, 0.16), "lava": Color(0.16, 0.09, 0.09)}


static var disc: ImageTexture = null


## A filled circle that costs one batched quad.
static func _blob(c: CanvasItem, p: Vector2, r: float, color: Color) -> void:
	if disc == null:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var d := Vector2(x - 63.5, y - 63.5).length()
				img.set_pixel(x, y, Color(1, 1, 1, clampf(63.5 - d, 0.0, 1.0)))
		img.generate_mipmaps()
		disc = ImageTexture.create_from_image(img)
	c.draw_texture_rect(disc, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, color)


## The ground and whatever walls the area in. Painted once when you arrive.
static func draw_ground(c: CanvasItem, key: String) -> void:
	var area: Dictionary = AREAS[key]
	var look: Dictionary = Maps.THEMES[area.theme]
	var edge: Color = EDGE[area.theme]
	c.draw_rect(Rect2(-HALF - Vector2(700, 500), HALF * 2.0 + Vector2(1400, 1000)), edge)
	c.draw_rect(Rect2(-HALF, HALF * 2.0), look.floor)
	# Worn paths lead from the middle to each way out.
	var path: Color = look.floor.lightened(0.09)
	for side in area.exits:
		var mouth := door(side)
		c.draw_line(Vector2.ZERO, mouth + mouth.normalized() * 260.0, path, 170.0 if side in ["e", "w"] else 190.0)
	c.draw_circle(Vector2.ZERO, 130.0, path)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	for i in 260:
		var p := Vector2(rng.randf_range(-HALF.x, HALF.x - 14), rng.randf_range(-HALF.y, HALF.y - 14))
		c.draw_rect(Rect2(p, Vector2(7, 7) if i % 3 else Vector2(13, 5)), look.lines)
	# Trees, boulders or spires stand along the edges, leaving the openings clear.
	var woody: bool = area.theme == "meadow" or area.theme == "grove"
	for side in SIDES:
		var across: bool = side == "n" or side == "s"
		var span: float = HALF.x if across else HALF.y
		var along := -span - 40.0
		while along <= span + 40.0:
			if not (side in area.exits and absf(along) < DOOR + 30.0):
				var out := rng.randf_range(16.0, 44.0)
				var p := Vector2(along, (HALF.y + out) * SIDES[side].y) if across else Vector2((HALF.x + out) * SIDES[side].x, along)
				var r := rng.randf_range(34.0, 52.0)
				var body: Color = edge.lightened(0.22) if woody else edge.lightened(0.16)
				_blob(c, p + Vector2(0, 8), r, Color(0, 0, 0, 0.3))
				_blob(c, p, r, body)
				_blob(c, p + Vector2(-8, -10), r * 0.6, body.lightened(0.12))
				if area.theme == "lava":
					_blob(c, p + Vector2(10, 12), r * 0.14, Color(1.0, 0.5, 0.1))
				elif area.theme == "trap":
					_blob(c, p, r * 0.16, Color(0.45, 0.8, 1.0))
			along += 74.0
	c.draw_rect(Rect2(-HALF, HALF * 2.0), edge.lightened(0.3), false, 4.0)


## The chest, open or shut, and the barrier over a sealed way. Drawn every frame.
static func draw_things(c: CanvasItem, key: String, opened: bool, keys: int, t: float) -> void:
	var area: Dictionary = AREAS[key]
	if area.has("chest"):
		var p := Vector2(area.chest[0], area.chest[1])
		c.draw_circle(p + Vector2(0, 12), 26.0, Color(0, 0, 0, 0.3))
		c.draw_rect(Rect2(p + Vector2(-24, -14), Vector2(48, 30)), Color(0.45, 0.28, 0.14))
		c.draw_rect(Rect2(p + Vector2(-24, -14), Vector2(48, 30)), Color(0.1, 0.07, 0.04), false, 3.0)
		if opened:
			c.draw_rect(Rect2(p + Vector2(-20, -10), Vector2(40, 10)), Color(0.07, 0.05, 0.03))
		else:
			var glow := Color(1.0, 0.75, 0.25) if area.chest[2] == "key" else Color(0.95, 0.85, 0.5)
			c.draw_rect(Rect2(p + Vector2(-24, -4), Vector2(48, 6)), glow)
			c.draw_circle(p + Vector2(0, -1), 6.0, glow.lightened(0.3))
			c.draw_arc(p, 34.0 + sin(t * 3.0) * 3.0, 0, TAU, 32, Color(glow, 0.5), 2.0, true)
	if area.has("seal") and keys < KEYS_NEEDED:
		var mouth := door(area.seal)
		var wide := Vector2(DOOR, 0) if area.seal in ["n", "s"] else Vector2(0, DOOR)
		for i in 3:
			var lift := -mouth.normalized() * (6.0 + i * 12.0)
			c.draw_line(mouth - wide + lift, mouth + wide + lift, Color(1.0, 0.45, 0.15, 0.85 - i * 0.22 + 0.12 * sin(t * 5.0 + i)), 7.0, true)
