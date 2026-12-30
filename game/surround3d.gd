extends RefCounted
## What stands round you in the close views where the ground would otherwise run out into empty air:
## a wall of boulders round a boss room or cave, and a far skyline round a large Adventure world that
## has no scenery of its own (the meadow lands have theirs in meadow3d.gd). Also the False Moon, who is
## painted flat and so needs a body here. None of it is seen from overhead.
##
## A large world with a skyline also has tall stands of its own country nearby. They are scenery only,
## like the Great Wilds' plants: nothing bumps into them, so they keep clear of paths, sites and features.

const HALF := Vector2(900, 600)  # a small area's half size (World.HALF)
const S := 0.02
const World = preload("res://world.gd")

# For each theme: [model, height in metres, how often].
const STANDS := {
	"lava": [["around_lava", 4.3, 3], ["rock_jagged", 3.2, 1]], "earth": [["around_earth", 4.0, 3], ["rock_jagged", 3.6, 1]],
	"trap": [["around_trap", 5.0, 1]], "sky": [["rock_jagged", 4.7, 1]], "garden": [["around_grove", 4.7, 1]],
	"thorn": [["around_venom", 4.3, 2], ["obj_mushrooms", 2.5, 1]], "colony": [["around_swarm", 4.7, 2], ["around_earth", 3.2, 1]],
	"stampede": [["around_charge", 3.6, 2], ["rock_jagged", 3.6, 1]], "reach": [["around_coral", 3.4, 2], ["around_rock", 4.0, 1]],
	"depths": [["around_silk", 4.7, 2], ["rock_jagged", 4.0, 1]], "fen": [["around_reeds", 4.0, 3], ["obj_mushrooms", 2.3, 1]],
}
const PER_CHUNK := 24  # tries; fewer on a phone
const FADE := Vector2(2.0, 4.5)  # metres from the camera: gone, and fully there
const GAP := 14.0  # map units kept between a stand's footprint and anything that matters

var view: Node3D = null
var land: Dictionary = {}
var theme := ""
var kits := {}  # model -> {"parts": [[mesh, transform]], "half": footprint radius at 1 m tall}
var chunks := {}  # chunk -> [[model, Transform3D]]
var batches := {}  # model -> [MultiMeshInstance3D]
var stands: Node3D = null

var root := Node3D.new()
var skyline: Node3D = null
var moons: Array = []


static func _lump(tone: Color, seed_value: int) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.9
	var ball := SphereMesh.new()
	ball.radial_segments = 9
	ball.rings = 5
	ball.radius = 1.0
	ball.height = 2.0
	var arrays := ball.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in arrays[Mesh.ARRAY_INDEX]:
		var v: Vector3 = verts[i]
		v *= 1.0 + noise.get_noise_3dv(v * 2.0) * 0.55
		st.set_color(tone.darkened(clampf(0.35 - v.y * 0.3, 0.0, 0.6)))
		st.add_vertex(v)
	st.generate_normals()
	return st.commit()


static func _field(mesh: Mesh, places: Array, parent: Node3D) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = mat
	parent.add_child(node)


## The model stood on the ground, a metre tall.
func _kit(name: String) -> Dictionary:
	if not kits.has(name):
		var out := {"parts": [], "half": 0.0}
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
					var mat: Material = mesh.get_active_material(i)
					if mat is BaseMaterial3D:
						# Walked into, a stand dissolves rather than filling the screen.
						mat = mat.duplicate()
						mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
						mat.distance_fade_min_distance = FADE.x
						mat.distance_fade_max_distance = FADE.y
					copy.surface_set_material(i, mat)
				parts.append([copy, local])
			var k := 1.0 / maxf(box.size.y, 0.001)
			var stand := Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * k)
			for part in parts:
				out.parts.append([part[0], stand * part[1]])
			out.half = maxf(box.size.x, box.size.z) * 0.5 * k
			piece.free()
		kits[name] = out
	return kits[name]


static func _clear(world: Dictionary, p: Vector2, room: float) -> bool:
	if absf(p.x) > world.half.x - room or absf(p.y) > world.half.y - room:
		return false
	for site in world.sites:
		if Rect2(site.at - site.reach, site.reach * 2.0).grow(room).has_point(p):
			return false
	for path in world.paths:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, path[0], path[1])) < 60.0 + room:
			return false
	for f in world.f:
		if f.has("box"):
			if f.box.grow(room).has_point(p):
				return false
		elif f.has("a"):
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, f.a, f.b)) < 20.0 + room:
				return false
		elif f.has("p"):
			if p.distance_to(f.p) < float(f.get("r", 40.0)) + room:
				return false
	for chest in world.chests:
		if p.distance_to(chest.at) < 60.0 + room:
			return false
	for spot in world.spots:
		if p.distance_to(spot.at) < 80.0 + room:
			return false
	for link in world.links:
		if link.has("box") and link.box.grow(40.0 + room).has_point(p):
			return false
	for camp in world.camps:
		if p.distance_to(Vector2(camp[0], camp[1])) < 70.0 + room:
			return false
	return p.distance_to(world.start) > 120.0 + room


## The same stands every time: they grow from the chunk's own seed.
func _plan(key: Vector2i) -> Array:
	var out: Array = []
	var choices: Array = STANDS[theme]
	var total := 0
	for c in choices:
		total += c[2]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("stands %s %d %d" % [theme, key.x, key.y])
	var tries := PER_CHUNK / 2 if OS.has_feature("mobile") or OS.has_feature("web") else PER_CHUNK
	for i in int(tries * Game.plant_share()):
		var p: Vector2 = (Vector2(key) + Vector2(rng.randf(), rng.randf())) * World.Maps.CHUNK
		var roll := rng.randi() % total
		var turn := rng.randf() * TAU
		var size := rng.randf_range(0.65, 1.3)
		for c in choices:
			roll -= c[2]
			if roll >= 0:
				continue
			var tall: float = c[1] * size
			# Its footprint in map units; a wide, low model is held to a narrower one.
			var half: float = _kit(c[0]).half * tall / S
			if half > 150.0:
				tall *= 150.0 / half
				half = 150.0
			if _clear(land, p, half + GAP):
				out.append([c[0], Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3.ONE * tall), Vector3(p.x * S, -0.03, p.y * S))])
			break
	return out


## Only the stands round the camera are kept, one batch to a model.
func _grow(centre: Vector2) -> void:
	var reach := Vector2(1300, 1100)
	var keys: Array = World.Maps.chunks_in(Rect2(centre - reach, reach * 2.0))
	var dirty := false
	for key in chunks.keys():
		if not key in keys:
			chunks.erase(key)
			dirty = true
	for key in keys:
		if not chunks.has(key):
			chunks[key] = _plan(key)
			dirty = true
	if not dirty:
		return
	var places := {}
	for list in chunks.values():
		for plant in list:
			if not places.has(plant[0]):
				places[plant[0]] = []
			places[plant[0]].append(plant[1])
	for name in batches:
		for node in batches[name]:
			node.visible = false
	for name in places:
		var parts: Array = _kit(name).parts
		if not batches.has(name):
			batches[name] = parts.map(func(part):
				var many := MultiMesh.new()
				many.transform_format = MultiMesh.TRANSFORM_3D
				many.mesh = part[0]
				var node := MultiMeshInstance3D.new()
				node.multimesh = many
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				stands.add_child(node)
				return node)
		for i in parts.size():
			var many: MultiMesh = batches[name][i].multimesh
			many.instance_count = places[name].size()
			for k in places[name].size():
				many.set_instance_transform(k, places[name][k] * parts[i][1])
			batches[name][i].visible = true


## Stands for a large world that has no scenery of its own.
func plant(the_view: Node3D, world: Dictionary) -> void:
	if not STANDS.has(world.theme) or not world.has("sites"):
		return
	view = the_view
	land = world
	theme = world.theme
	stands = Node3D.new()
	root.add_child(stands)


## `walls`: a small area, hemmed in. `far`: a large world with a skyline to give it.
func build(under: Node3D, tone: Color, walls: bool, far: bool) -> void:
	under.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	if walls:
		var places: Array = []
		var edge := HALF + Vector2(70, 70)
		for side in 4:
			var along: float = edge.x if side < 2 else edge.y
			var at := -along
			while at <= along:
				var p := Vector2(at, edge.y if side == 0 else -edge.y) if side < 2 else Vector2(edge.x if side == 2 else -edge.x, at)
				at += rng.randf_range(75.0, 115.0)
				if side < 2 and absf(p.x) < 150.0:
					continue  # the way in and out
				p += Vector2(rng.randf_range(-25, 25), rng.randf_range(-25, 25))
				var size := Vector3(rng.randf_range(1.1, 1.7), rng.randf_range(1.3, 2.9), rng.randf_range(1.1, 1.7))
				places.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(size), Vector3(p.x * S, size.y * 0.35, p.y * S)))
		_field(_lump(tone, 3), places, root)
	if far:
		skyline = Node3D.new()
		root.add_child(skyline)
		for ring in [[26.0, 40, 1.0], [38.0, 36, 1.9]]:
			var places: Array = []
			for i in ring[1]:
				var way := Vector2.from_angle(TAU * i / float(ring[1]) + rng.randf() * 0.12)
				var size: Vector3 = Vector3(rng.randf_range(1.6, 3.2), rng.randf_range(2.0, 6.5), rng.randf_range(1.6, 3.2)) * float(ring[2])
				places.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(size), Vector3(way.x * ring[0], size.y * 0.2, way.y * ring[0])))
			_field(_lump(tone.darkened(0.15), 5 + int(ring[1])), places, skyline)


func _moon(used: int, at: Vector2, size: float, lift: float) -> int:
	if used == moons.size():
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("fcf6c2")
		var node := MeshInstance3D.new()
		node.mesh = ball
		node.material_override = mat
		root.add_child(node)
		moons.append(node)
	moons[used].visible = true
	moons[used].position = Vector3(at.x * S, lift, at.y * S)
	moons[used].scale = Vector3.ONE * size
	return used + 1


func follow(arena, centre: Vector2, close: bool) -> void:
	root.visible = close
	if not close:
		return
	if stands != null:
		_grow(centre)
	if skyline != null:
		skyline.position = Vector3(centre.x * S, 0.0, centre.y * S)
	var used := 0
	var boss = arena.boss_ref
	if boss != null and boss.alive and boss.kind == "falsemoon" and not boss.mind.is_empty():
		var m: Dictionary = boss.mind
		if m.state == "still":
			used = _moon(used, boss.pos, 1.0, 1.5)
		for orb in m.moons:
			var at: Vector2 = orb.p.lerp(boss.pos, clampf(1 - m.t / 3.4, 0, 1)) if m.state == "gather" else orb.p
			used = _moon(used, at, 0.42, 0.7)
	for i in range(used, moons.size()):
		moons[i].visible = false
