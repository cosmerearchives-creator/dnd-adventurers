extends RefCounted
## What sets the First Meadow's districts apart in 3D: their own plants, giants growing from the
## boulders, growth round the hiding places, secret rings, drifting pollen and leaves, and the colour
## of the air. None of it is solid: whatever is big enough to block a bug grows out of rock that already is.

const World = preload("res://world.gd")
const ModelSkin = preload("res://modelskin.gd")
const Ecology = preload("res://ecology.gd")
const Discovery3D = preload("res://discovery3d.gd")
const Town3D = preload("res://town3d.gd")
const Quests3D = preload("res://quests3d.gd")
var quests: RefCounted
var towns: RefCounted
var finds: RefCounted
const S := 0.02

## Ground tint, sky, and what drifts in the air, by district: Buttercup Vale, the Honeybanks,
## Thistlewood, Orchid Heights.
const GROUND := [Color(1.05, 1.03, 0.9), Color(1.14, 0.98, 0.76), Color(0.74, 0.9, 0.84), Color(1.04, 0.87, 1.1),
	Color(0.62, 0.82, 0.55), Color(0.8, 0.72, 0.55), Color(0.72, 0.58, 0.8), Color(0.55, 0.8, 0.72),
	# The fen is blue-green and dim.
	Color(0.42, 0.62, 0.72), Color(0.5, 0.66, 0.62), Color(0.36, 0.52, 0.6), Color(0.46, 0.5, 0.8)]
const SKY := [Color("aedbe1"), Color("f2d9a0"), Color("7fa593"), Color("d5b9e4"),
	Color("4f6b4e"), Color("6b5a3c"), Color("4a3b5c"), Color("2f5450"),
	Color("1d3a52"), Color("26495a"), Color("172c44"), Color("22254e")]
const MOTE := [Color(1.0, 0.95, 0.45), Color(1.0, 0.72, 0.25), Color(0.6, 0.85, 0.35), Color(1.0, 0.66, 0.85),
	Color(0.7, 1.0, 0.5), Color(1.0, 0.75, 0.35), Color(0.95, 0.6, 0.9), Color(0.55, 1.0, 0.85),
	Color(0.45, 1.0, 0.9), Color(1.0, 0.95, 0.55), Color(0.55, 0.75, 1.0), Color(1.0, 0.55, 0.7)]
## [model, metres tall, chance weight]
const PLANTS := [
	[["around_grove", 0.42, 5], ["obj_moonflower", 0.32, 2], ["around_charge", 0.45, 1]],
	[["around_charge", 0.6, 5], ["obj_lamp", 0.65, 2], ["obj_bloom", 0.42, 2]],
	[["around_grove", 0.8, 4], ["obj_mushrooms", 0.55, 3], ["log", 0.17, 2]],
	[["obj_moonflower", 0.6, 3], ["obj_bloom", 0.7, 2], ["around_grove", 0.75, 3]],
	# The woodland grows taller and closer.
	[["around_grove", 1.15, 5], ["log", 0.3, 2], ["obj_mushrooms", 0.5, 2]],
	[["log", 0.45, 3], ["stump", 0.85, 2], ["around_charge", 0.8, 3]],
	[["obj_mushrooms", 1.1, 5], ["obj_lamp", 0.85, 2], ["around_grove", 0.7, 2]],
	[["around_grove", 1.45, 4], ["obj_moonflower", 0.95, 2], ["stump", 1.0, 2]],
	[["around_grove", 0.9, 5], ["obj_moonflower", 0.5, 2], ["log", 0.15, 1]],
	[["around_grove", 1.0, 5], ["obj_lamp", 0.7, 3], ["obj_moonflower", 0.6, 1]],
	[["obj_mushrooms", 0.7, 3], ["around_grove", 1.1, 4], ["stump", 0.5, 2]],
	[["obj_moonflower", 0.85, 4], ["around_grove", 0.9, 3], ["obj_bloom", 0.5, 1]],
]
const GIANTS := [["obj_dandelion", 4.2], ["obj_lamp", 3.4], ["obj_mushrooms", 3.2], ["obj_moonflower", 2.6],
	["stump", 6.5], ["log", 2.8], ["obj_mushrooms", 5.5], ["stump", 7.5],
	["obj_moonflower", 4.0], ["obj_lamp", 4.6], ["stump", 4.5], ["obj_moonflower", 5.0]]
const PETALS_HERE := [Color("fff06a"), Color("ffb04a"), Color("c9a6ff"), Color("ff9ccb"),
	Color("d8ffa0"), Color("ffc060"), Color("ff90e0"), Color("80ffd8"),
	Color("80ffe8"), Color("fff6a0"), Color("9cc4ff"), Color("ff90ac")]
const RING := ["around_grove", "around_charge", "around_grove", "around_charge", "around_grove", "log", "obj_mushrooms", "stump",
	"around_grove", "obj_moonflower", "around_grove", "obj_mushrooms"]  # a secret clearing's wall

var view
var land: Dictionary
var kits := {}            # model -> [[mesh, transform], ...], one metre tall on its base
var chunk_plants := {}    # chunk -> [[model, position, metres, turn], ...]
var far: Array = []        # every chunk with ground, for the giants
var solid: Array = []      # ledges, pits and rocks round the chunk being planted
var leaves := {}          # chunk -> leaf patches
var giants := {}          # chunk -> [[model, position, metres, turn], ...]
var nodes := {}           # model -> MultiMeshInstance3D list
var dirty := true
var close := false
var root := Node3D.new()
var motes: MultiMeshInstance3D
var drift := ShaderMaterial.new()
var per_chunk := 14

const DRIFT := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform vec3 centre;
uniform vec3 colour : source_color;
void vertex() {
	vec3 seed = MODEL_MATRIX[3].xyz;
	vec3 move = vec3(TIME * 0.35 + sin(TIME * 0.7 + seed.z) * 0.6, -TIME * 0.11, sin(TIME * 0.45 + seed.x) * 0.7);
	vec3 size = vec3(34.0, 4.0, 34.0);
	vec3 at = mod(seed + move - centre + size * 0.5, size) - size * 0.5 + centre;
	at.y = mod(seed.y + move.y, 3.6) + 0.25;
	float turn = TIME * (0.6 + fract(seed.x)) + seed.z;
	vec3 local = vec3(VERTEX.x * cos(turn) - VERTEX.y * sin(turn), VERTEX.x * sin(turn) + VERTEX.y * cos(turn), 0.0);
	vec3 moved = at + INV_VIEW_MATRIX[0].xyz * local.x + INV_VIEW_MATRIX[1].xyz * local.y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(moved, 1.0)).xyz;
}
void fragment() {
	ALBEDO = colour;
	ALPHA = 0.75 * smoothstep(1.0, 0.3, length(UV - 0.5) * 2.0);
}
"""


func _district(p: Vector2) -> int:
	return World.First.district(p) + int(land.get("base", 0))


func build(v, the_land: Dictionary) -> void:
	view = v
	land = the_land
	v.scenery.add_child(root)
	if OS.has_feature("mobile") or OS.has_feature("web"):
		per_chunk = 8
	for f in land.f:
		if f.t == "leaves":
			var key := World.Maps.chunk_at(f.p)
			if not leaves.has(key):
				leaves[key] = []
			leaves[key].append(f)
	_grow_giants()
	_motes()
	# The pass between the regions stands between two great stumps.
	for link in land.links:
		if link.kind == "pass":
			for side in [-1.0, 1.0]:
				for part in kit("stump"):
					var post := MeshInstance3D.new()
					post.mesh = part[0]
					var at: Vector2 = link.box.get_center() + Vector2(0, side * 190.0)
					post.transform = Transform3D(Basis.from_scale(Vector3.ONE * 2.6), Vector3(at.x * S, view.meadow.height_at(at) if view.meadow else 0.0, at.y * S)) * part[1]
					post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					root.add_child(post)
	if land.has("finds"):
		finds = Discovery3D.new()
		finds.build(v, self, land)
	if land.has("towns"):
		towns = Town3D.new()
		towns.build(v, kit, land)
	if land.has("quests"):
		quests = Quests3D.new()
		quests.build(v, kit, land)


## One giant to a stretch of country, standing on a boulder that has no spire.
func _grow_giants() -> void:
	var taken := {}
	var spires: Array = view.meadow.towers.map(func(t): return t[1])
	for f in land.f:
		if f.t != "rock" or f.r < 34 or f.p in spires or f.has("landmark") or f.has("hut"):
			continue
		var cell := Vector2i(((f.p + land.half) / Vector2(820, 760)).floor())
		if taken.has(cell):
			continue
		taken[cell] = true
		var district: int = _district(f.p)
		var key := World.Maps.chunk_at(f.p)
		if not giants.has(key):
			giants[key] = []
		var turn := fposmod(f.p.x * 0.013 + f.p.y * 0.007, 1.2) - 0.6
		giants[key].append([GIANTS[district][0], f.p, GIANTS[district][1] * (0.8 + fposmod(f.p.x * 0.0031, 0.4)), turn])


func _motes() -> void:
	var shader := Shader.new()
	shader.code = DRIFT
	drift.shader = shader
	var quad := QuadMesh.new()
	quad.size = Vector2(0.075, 0.075)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = 45 if per_chunk < 14 else 110
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in mm.instance_count:
		var big := 2.2 if i % 9 == 0 else 1.0  # a leaf or petal among the pollen
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * big),
			Vector3(rng.randf_range(0, 34), rng.randf_range(0, 3.6), rng.randf_range(0, 34))))
	motes = MultiMeshInstance3D.new()
	motes.multimesh = mm
	motes.material_override = drift
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.custom_aabb = AABB(Vector3(-600, -10, -600), Vector3(1200, 20, 1200))
	root.add_child(motes)


func kit(name: String) -> Array:
	if not kits.has(name):
		var out: Array = []
		var piece: Node3D = view._model(name)
		if piece != null:
			var parts: Array = []
			var box := AABB()
			for mesh in piece.find_children("*", "MeshInstance3D", true, false):
				var local := Transform3D.IDENTITY
				var up: Node = mesh
				while up != piece:
					local = up.transform * local
					up = up.get_parent()
				var bounds: AABB = local * mesh.mesh.get_aabb()
				box = bounds if parts.is_empty() else box.merge(bounds)
				var copy: Mesh = mesh.mesh.duplicate()
				for i in copy.get_surface_count():
					copy.surface_set_material(i, mesh.get_active_material(i))
				parts.append([copy, local])
			var k := 1.0 / maxf(box.size.y, 0.001)
			var stand := Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * k)
			for part in parts:
				out.append([part[0], stand * part[1]])
			piece.free()
		kits[name] = out
	return kits[name]


## Where a plant may stand: off the trails, out of the sites and clear of rocks, ledges and logs.
func _free(p: Vector2, trails: Array, room: float) -> bool:
	if absf(p.x) > land.half.x - 30 or absf(p.y) > land.half.y - 30:
		return false
	for path in trails:
		if Geometry2D.get_closest_point_to_segment(p, path[0], path[1]).distance_to(p) < 95:
			return false
	for site in land.sites:
		if Rect2(site.at - site.reach, site.reach * 2).grow(room).has_point(p):
			return false
	if land.get("towns", []).any(func(t): return t.at.distance_to(p) < 360.0 + room * 0.2):
		return false
	return view.meadow.ceiling(p) == INF and Ecology.clear_of(solid, p, 16.0)


func _plan(key: Vector2i) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("wilds %d %d" % [key.x, key.y])
	var trails: Array = view.meadow.trails.get(key, [])
	solid = Ecology.obstacles(land, Rect2(Vector2(key) * World.Maps.CHUNK, World.Maps.CHUNK))
	for i in int(per_chunk * Game.plant_share()):
		var p := (Vector2(key) + Vector2(rng.randf(), rng.randf())) * World.Maps.CHUNK
		var choices: Array = PLANTS[_district(p)]
		var total := 0
		for c in choices:
			total += c[2]
		var roll := rng.randi() % total
		var turn := rng.randf() * TAU
		var size := rng.randf_range(0.75, 1.25)
		if not _free(p, trails, 0.0):
			continue
		for c in choices:
			roll -= c[2]
			if roll < 0:
				out.append([c[0], p, c[1] * size, turn])
				break
	# A hiding place looks like one: taller growth round each patch of leaves.
	for patch in leaves.get(key, []):
		var district: int = _district(patch.p)
		var tall: Array = PLANTS[district][0] if district < 3 else PLANTS[district][2]
		for i in 6:
			var p: Vector2 = patch.p + Vector2.from_angle(TAU * i / 6.0 + patch.p.x) * patch.r * 0.95
			var size := rng.randf_range(0.42, 0.65)
			var turn := rng.randf() * TAU
			if Ecology.clear_of(solid, p):
				out.append([tall[0], p, size, turn])
	# Now and then, a ring of tall stems with one gap: a clearing to find.
	if absi(hash("clearing %d %d" % [key.x, key.y])) % 5 == 0:
		var middle := (Vector2(key) + Vector2(0.5, 0.5)) * World.Maps.CHUNK
		if _free(middle, trails, 220.0):
			var wall: String = RING[_district(middle)]
			for i in 14:
				var p := middle + Vector2.from_angle(TAU * i / 16.0) * 165.0
				if _free(p, trails, 40.0):
					out.append([wall, p, rng.randf_range(1.1, 1.6), rng.randf() * TAU])
			out.append([PLANTS[_district(middle)][1][0], middle, 0.6, rng.randf() * TAU])
	return out


## Giants show from as far as the ground is laid; small growth only round the camera.
func follow(resident: Array, at: Vector2, is_close: bool) -> void:
	if finds:
		finds.follow(at, is_close, view.arena.time)
	if towns:
		towns.follow(at, is_close)
	if quests:
		quests.follow(at, is_close)
	var reach := Vector2(1100, 1000) if is_close else Vector2(750, 550)
	var keys: Array = World.Maps.chunks_in(Rect2(at - reach, reach * 2))
	if resident != far:
		far = resident.duplicate()
		dirty = true
	for key in chunk_plants.keys():
		if not key in keys:
			chunk_plants.erase(key)
			dirty = true
	for key in keys:
		if not chunk_plants.has(key):
			chunk_plants[key] = _plan(key)
			dirty = true
	if is_close != close:
		close = is_close
		dirty = true
	if dirty:
		dirty = false
		_plant()


## One batch to a model, however many chunks are on screen.
func _plant() -> void:
	var places := {}
	var lists: Array = chunk_plants.values()
	lists.append_array(far.map(func(key): return giants.get(key, [])))
	for list in lists:
		for plant in list:
			var p: Vector2 = plant[1]
			var tall: float = plant[2]
			# Seen from above, a giant must not hide the fight beneath it.
			if not close and tall > 1.8:
				tall *= 0.3
			var h: float = view.meadow.height_at(p)
			var at := Vector3(p.x * S, h - 0.02, p.y * S + (0.0 if close else h * view.meadow.SHEAR))
			if not places.has(plant[0]):
				places[plant[0]] = []
			places[plant[0]].append(Transform3D(Basis(Vector3.UP, plant[3]) * Basis.from_scale(Vector3.ONE * tall), at))
	for name in nodes:
		for node in nodes[name]:
			node.visible = false
	for name in places:
		var parts := kit(name)
		if not nodes.has(name):
			nodes[name] = parts.map(func(part):
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = part[0]
				var node := MultiMeshInstance3D.new()
				node.multimesh = mm
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(node)
				return node)
		for i in parts.size():
			var mm: MultiMesh = nodes[name][i].multimesh
			mm.instance_count = places[name].size()
			for k in places[name].size():
				mm.set_instance_transform(k, places[name][k] * parts[i][1])
			nodes[name][i].visible = true


## The colour at a spot, mixing across the borders between districts.
static func blend(colours: Array, p: Vector2) -> Color:
	var east := smoothstep(-450.0, 450.0, p.x)
	var north := smoothstep(450.0, -450.0, p.y)
	return colours[0].lerp(colours[1], east).lerp(colours[2].lerp(colours[3], east), north)


func air(at: Vector2, sky: Environment) -> void:
	var from: int = land.get("base", 0)
	var colour := blend(SKY.slice(from, from + 4), at)
	sky.background_color = colour
	sky.fog_light_color = colour
	drift.set_shader_parameter("centre", Vector3(at.x * S, 0, at.y * S))
	drift.set_shader_parameter("colour", blend(MOTE.slice(from, from + 4), at))
