extends RefCounted
## Painted and lit ground under the 3D bugs: seamless pictures made by scripts/art3d_ground.py.
## A map theme with no picture keeps its flat colours.

const TILE := 384.0  # how much ground one picture covers, in map units
const FLOORS := {"grove": preload("res://art3d/ground_grove.png"), "lava": preload("res://art3d/ground_lava.png"),
	"earth": preload("res://art3d/ground_earth.png"), "charge": preload("res://art3d/ground_charge.png"),
	"trap": preload("res://art3d/ground_trap.png"), "sky": preload("res://art3d/ground_sky.png"), "silk": preload("res://art3d/ground_silk.png"),
	"glow": preload("res://art3d/ground_glow.png"), "tide": preload("res://art3d/ground_tide.png"),
	"swarm": preload("res://art3d/ground_swarm.png"), "venom": preload("res://art3d/ground_venom.png")}
const AROUND := {"grove": preload("res://art3d/ground_grove_around.png"), "lava": preload("res://art3d/ground_lava_sea.png")}
## The lip of the platform, and the light along the top of it.
const DIM := {"grove": 0.8, "lava": 0.68}  # the surroundings stay quieter than the fighting ground
const LIPS := {"grove": [Color("3f5a2c"), Color("a9d873")], "lava": [Color("3a2a2e"), Color("d3b0a2")],
	"earth": [Color("4a3626"), Color("c49a6c")], "charge": [Color("4a3626"), Color("d8b47a")],
	"trap": [Color("20304c"), Color("76deff")], "sky": [Color("47557a"), Color("dbe8ff")], "silk": [Color("4a4666"), Color("e8e6ff")],
	"glow": [Color("14384a"), Color("7ef0d0")], "tide": [Color("7a5a3a"), Color("fff0c8")],
	"swarm": [Color("4a2a20"), Color("e8a06a")], "venom": [Color("3c2c34"), Color("d8b06a")]}


## Depth without bumps, for the 3D view: [metres the lowest spot seems sunk, how dark it gets, grain].
const SUNK := {"lava": [0.13, 0.5, "stone"], "sky": [0.09, 0.4, "stone"], "glow": [0.09, 0.4, "stone"],
	"venom": [0.05, 0.22, "fibre"], "trap": [0.05, 0.32, "metal"], "earth": [0.022, 0.1, "soil"], "charge": [0.022, 0.1, "soil"],
	"swarm": [0.022, 0.1, "soil"], "grove": [0.03, 0.15, "moss"], "tide": [0.018, 0.09, "sand"], "silk": [0.035, 0.18, "fibre"]}


static func has(theme: String) -> bool:
	return FLOORS.has(theme)


static func fill(c: CanvasItem, points: PackedVector2Array, picture: Texture2D, light := Color.WHITE, drift := Vector2.ZERO) -> void:
	var uvs := PackedVector2Array()
	for p in points:
		uvs.append((p + drift) / TILE)
	c.draw_polygon(points, PackedColorArray([light]), uvs, picture)


## Everything off the platform, over the part of the world on screen. `drift` moves the picture, for lava that flows.
static func around(c: CanvasItem, theme: String, centre: Vector2, half: Vector2, drift := Vector2.ZERO) -> void:
	var box := Rect2(centre - half, half * 2.0)
	fill(c, PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]),
		AROUND[theme], Color(DIM[theme], DIM[theme], DIM[theme]), drift)


## A platform made of `pieces` that may overlap: a rocky side below, then the floor, a shadow inside the
## edge and a lit lip. `open` says whether a point is off every piece, so seams between pieces stay clean.
static func platform(c: CanvasItem, theme: String, pieces: Array, open: Callable) -> void:
	var picture: Texture2D = FLOORS[theme]
	var edges: Array = []  # [from, to, inward]
	for piece in pieces:
		var turn := 0.0
		for i in piece.size():
			turn += piece[i].cross(piece[(i + 1) % piece.size()])
		for i in piece.size():
			var a: Vector2 = piece[i]
			var b: Vector2 = piece[(i + 1) % piece.size()]
			var inward := (b - a).normalized().orthogonal() * (-signf(turn))
			var steps := maxi(1, int(a.distance_to(b) / 24.0))
			for j in steps:
				var from := a.lerp(b, float(j) / steps)
				var to := a.lerp(b, float(j + 1) / steps)
				if open.call((from + to) / 2.0 - inward * 4.0):
					edges.append([from, to, inward])
	# The side, seen below the platform: the same stone in shade, darker further down.
	for drop in [34.0, 24.0, 13.0]:
		c.draw_set_transform(Vector2(0, drop))
		var shade: float = 0.5 - drop * 0.011
		for piece in pieces:
			fill(c, piece, picture, Color(shade, shade * 0.92, shade * 0.9), Vector2(137, 59))
	c.draw_set_transform(Vector2.ZERO)
	for piece in pieces:
		fill(c, piece, picture)
	var dark := Color(0, 0, 0, 0.42)
	var clear := Color(0, 0, 0, 0)
	for e in edges:
		var deep: Vector2 = e[2] * 30.0
		c.draw_polygon(PackedVector2Array([e[0], e[1], e[1] + deep, e[0] + deep]), PackedColorArray([dark, dark, clear, clear]))
	var lip: Array = LIPS[theme]
	for e in edges:
		c.draw_line(e[0], e[1], lip[0], 11.0, true)
		c.draw_circle(e[1], 5.5, lip[0])
	for e in edges:
		c.draw_line(e[0] + e[2], e[1] + e[2], lip[1], 3.0, true)
