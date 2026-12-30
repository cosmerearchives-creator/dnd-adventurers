extends RefCounted
## What stands round you in the close views where the ground would otherwise run out into empty air:
## a wall of boulders round a boss room or cave, and a far skyline round a large Adventure world that
## has no scenery of its own (the meadow lands have theirs in meadow3d.gd). Also the False Moon, who is
## painted flat and so needs a body here. None of it is seen from overhead.

const HALF := Vector2(900, 600)  # a small area's half size (World.HALF)
const S := 0.02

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
