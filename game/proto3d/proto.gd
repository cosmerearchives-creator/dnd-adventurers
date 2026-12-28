extends Node3D
## A test of the arena drawn in real 3D. Nothing here plays: it builds one map from the game's own
## layout, stands bugs on it and photographs it from above and from a bug's eye.

const Maps = preload("res://maps.gd")
const S := 0.02          # metres to a map unit
const BUG := 0.015       # metres to a model unit

var rng := RandomNumberGenerator.new()
var lumps := FastNoiseLite.new()
var shapes: Array = []
var map


func _ready() -> void:
	rng.seed = 5
	lumps.frequency = 0.35
	lumps.fractal_octaves = 3
	map = Maps.make("grass")
	var k: float = map.radius / 345.0
	for shape in map.shapes:
		var piece := PackedVector2Array()
		for p in shape:
			piece.append(p * k * S)
		shapes.append(piece)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_sky()
	_floor()
	_dressing(k)
	_surroundings()
	_bugs()
	await _photograph()
	get_tree().quit()


func _sky() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.20, 0.36, 0.40)
	sky_mat.sky_horizon_color = Color(0.62, 0.74, 0.52)
	sky_mat.ground_horizon_color = Color(0.30, 0.42, 0.28)
	sky_mat.ground_bottom_color = Color(0.04, 0.08, 0.05)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.fog_enabled = true
	env.fog_light_color = Color(0.33, 0.47, 0.34)
	env.fog_density = 0.016
	env.fog_sky_affect = 0.3
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.93, 0.78)
	sun.light_energy = 1.35
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)


func _inside(p: Vector2) -> bool:
	for s in shapes:
		if Geometry2D.is_point_in_polygon(p, s):
			return true
	return false


func _height(p: Vector2) -> float:
	return lumps.get_noise_2d(p.x * 2.0, p.y * 2.0) * 0.09


func _mat(colour: Color, rough := 0.85, both := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.vertex_color_use_as_albedo = true
	if both:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.backlight_enabled = true
		m.backlight = Color(0.25, 0.35, 0.1)
	return m


func _add(mesh: Mesh, mat: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	add_child(node)
	return node


## The platform: a fine grid cut to the map's outline, with a rough earth side under its edge.
func _floor() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := Rect2(shapes[0][0], Vector2.ZERO)
	for s in shapes:
		for p in s:
			box = box.expand(p)
	var step := 0.25
	for s in shapes:
		var square := PackedVector2Array()
		var x := box.position.x
		while x < box.end.x:
			var y := box.position.y
			while y < box.end.y:
				square = PackedVector2Array([Vector2(x, y), Vector2(x + step, y), Vector2(x + step, y + step), Vector2(x, y + step)])
				for cut in Geometry2D.intersect_polygons(square, s):
					var tris := Geometry2D.triangulate_polygon(cut)
					for t in range(0, tris.size(), 3):
						var three := [cut[tris[t]], cut[tris[t + 1]], cut[tris[t + 2]]]
						if (three[1] - three[0]).cross(three[2] - three[0]) < 0.0:
							three.reverse()
						for p in three:
							st.set_uv(p / 7.0)
							st.set_color(Color.WHITE)
							st.add_vertex(Vector3(p.x, _height(p), p.y))
				y += step
			x += step
	st.generate_normals()
	st.generate_tangents()
	var ground := _mat(Color(1.1, 1.1, 1.05), 0.95)
	ground.albedo_texture = load("res://proto3d/albedo_ground_grove.png")
	ground.normal_enabled = true
	ground.normal_texture = load("res://proto3d/normal_ground_grove.png")
	ground.normal_scale = 1.6
	ground.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_add(st.commit(), ground)

	var side := SurfaceTool.new()
	side.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in shapes:
		for i in s.size():
			var a: Vector2 = s[i]
			var b: Vector2 = s[(i + 1) % s.size()]
			var steps := maxi(1, int(a.distance_to(b) / 0.4))
			var out := (b - a).normalized().orthogonal()
			if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.1, s):
				out = -out
			for j in steps:
				var p := a.lerp(b, float(j) / steps)
				var q := a.lerp(b, float(j + 1) / steps)
				var rows := 6
				for r in rows:
					var quad: Array = []
					for c in [[p, r], [q, r], [q, r + 1], [p, r + 1]]:
						var at: Vector2 = c[0]
						var deep: float = float(c[1]) / rows
						var bulge: float = lumps.get_noise_3d(at.x * 4.0, deep * 14.0, at.y * 4.0) * 0.7 * float(c[1] > 0) - deep * deep * 0.9
						var w: Vector2 = at + out * bulge
						quad.append([Vector3(w.x, _height(at) - deep * 2.6, w.y), Color(0.32, 0.23, 0.14).lerp(Color(0.09, 0.07, 0.06), deep)])
					for n in [0, 1, 2, 0, 2, 3]:
						side.set_color(quad[n][1])
						side.add_vertex(quad[n][0])
	side.generate_normals()
	var earth := _mat(Color.WHITE, 1.0)
	earth.cull_mode = BaseMaterial3D.CULL_DISABLED
	_add(side.commit(), earth)


## A curved, pointed blade standing on the origin, one metre tall; also used flat as a leaf.
func _blade(width: float, bend: float, base: Color, tip: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 7
	var pts: Array = []
	for r in rows + 1:
		var t := float(r) / rows
		var w: float = width * sin(PI * (0.12 + 0.88 * t)) * (1.0 - t * 0.15)
		if r == rows:
			w = 0.0
		var mid := Vector3(0, t - bend * t * t * 0.5, bend * t * t)
		pts.append([mid + Vector3(-w, 0, 0), mid + Vector3(0, 0, -w * 0.35), mid + Vector3(w, 0, 0), base.lerp(tip, t)])
	for r in rows:
		var a: Array = pts[r]
		var b: Array = pts[r + 1]
		for i in 2:
			for v in [[a, i], [b, i], [b, i + 1], [a, i], [b, i + 1], [a, i + 1]]:
				var row: Array = v[0]
				st.set_color(row[3] * (1.15 if v[1] == 1 else 1.0))
				st.add_vertex(row[v[1]])
	st.generate_normals()
	return st.commit()


## A lumpy ball: rocks and pebbles.
func _stone(seed_by: float, rough: float, detail: int) -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = detail * 2
	ball.rings = detail
	var data := ball.get_mesh_arrays()
	var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var colours := PackedColorArray()
	for i in verts.size():
		var v := verts[i]
		var n := lumps.get_noise_3d(v.x * 3.0 + seed_by, v.y * 3.0, v.z * 3.0)
		var fine := lumps.get_noise_3d(v.x * 11.0, v.y * 11.0 + seed_by, v.z * 11.0)
		verts[i] = v * (1.0 + n * rough + fine * rough * 0.35)
		var moss := clampf(v.y * 1.4 + fine * 2.0 - 0.5, 0.0, 1.0)
		colours.append(Color(0.46, 0.45, 0.42).lerp(Color(0.30, 0.44, 0.16), moss) * (1.0 + fine * 0.5))
	data[Mesh.ARRAY_VERTEX] = verts
	data[Mesh.ARRAY_COLOR] = colours
	var st := SurfaceTool.new()
	var rough_mesh := ArrayMesh.new()
	rough_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	st.create_from(rough_mesh, 0)
	st.generate_normals()
	return st.commit()


func _many(mesh: Mesh, mat: Material, places: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i][0])
		mm.set_instance_color(i, places[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	add_child(node)


func _at(p: Vector2, lift: float, turn: float, lean: float, size: Vector3) -> Transform3D:
	var basis := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(size)
	return Transform3D(basis, Vector3(p.x, _height(p) + lift, p.y))


func _somewhere(box: Rect2) -> Vector2:
	for tries in 40:
		var p := box.position + Vector2(rng.randf(), rng.randf()) * box.size
		if _inside(p):
			return p
	return Vector2.ZERO


func _tint() -> Color:
	var v := rng.randf_range(0.75, 1.2)
	return Color(v * rng.randf_range(0.9, 1.15), v, v * rng.randf_range(0.8, 1.05))


func _dressing(k: float) -> void:
	var box := Rect2(shapes[0][0], Vector2.ZERO)
	for s in shapes:
		for p in s:
			box = box.expand(p)
	var blade := _blade(0.07, 0.5, Color(0.12, 0.24, 0.06), Color(0.55, 0.72, 0.22))
	var leafy := _blade(0.34, 0.25, Color(0.24, 0.34, 0.10), Color(0.46, 0.58, 0.20))
	var dead := _blade(0.32, 0.3, Color(0.35, 0.22, 0.08), Color(0.62, 0.45, 0.16))
	var green := _mat(Color.WHITE, 0.8, true)
	var tufts: Array = []
	for i in 420:  # short tufts all over, thick at the rim
		var c := _somewhere(box)
		for j in 7:
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 0.18
			if _inside(p):
				var h := rng.randf_range(0.10, 0.26)
				tufts.append([_at(p, -0.01, rng.randf() * TAU, rng.randf_range(-0.3, 0.3), Vector3(h, h, h) * 1.1), _tint()])
	var tall: Array = []
	for f in map.features:  # the game's hiding grass
		if f.t == "leaves":
			for i in 520:
				var p: Vector2 = f.p * S + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * f.r * S
				var h := rng.randf_range(0.34, 0.66)
				tall.append([_at(p, -0.02, rng.randf() * TAU, rng.randf_range(-0.25, 0.25), Vector3(h * 0.9, h, h * 0.9)), _tint()])
	_many(blade, green, tufts + tall)
	for pair in [[leafy, 90], [dead, 130]]:
		var litter: Array = []
		for i in pair[1]:
			var size := rng.randf_range(0.18, 0.5)
			litter.append([_at(_somewhere(box), 0.04, rng.randf() * TAU, PI / 2.0 - 0.06, Vector3(size, size, size * 0.6)), _tint()])
		_many(pair[0], green, litter)
	var pebbles: Array = []
	for i in 520:
		var size := pow(rng.randf(), 3.0) * 0.12 + 0.025
		pebbles.append([_at(_somewhere(box), 0.0, rng.randf() * TAU, 0.0, Vector3(size, size * 0.6, size * rng.randf_range(0.7, 1.3))), _tint()])
	var stone_mat := _mat(Color.WHITE, 0.9)
	_many(_stone(3.0, 0.35, 8), stone_mat, pebbles)
	var n := 0
	for f in map.features:
		if f.t == "rock":
			n += 1
			var r: float = f.r * S
			var node := _add(_stone(float(n) * 9.0, 0.45, 28), stone_mat, Vector3(f.p.x * S, r * 0.35, f.p.y * S))
			node.scale = Vector3(r, r * 0.85, r)
	# Toadstools and clover near the rim.
	var stalk := CylinderMesh.new()
	stalk.top_radius = 0.6
	stalk.bottom_radius = 1.0
	stalk.height = 1.0
	var cap := SphereMesh.new()
	cap.radius = 1.0
	cap.height = 1.0
	cap.is_hemisphere = true
	for i in 14:
		var s: PackedVector2Array = shapes[0]
		var e := rng.randi() % s.size()
		var p: Vector2 = s[e].lerp(s[(e + 1) % s.size()], rng.randf()) * rng.randf_range(0.92, 0.97)
		if not _inside(p):
			continue
		var h := rng.randf_range(0.18, 0.55)
		var foot := _add(stalk, _mat(Color(0.82, 0.76, 0.62)), Vector3(p.x, h * 0.5, p.y))
		foot.scale = Vector3(h * 0.16, h, h * 0.16)
		var top := _add(cap, _mat(Color(0.72, 0.26, 0.12), 0.35), Vector3(p.x, h * 0.96, p.y))
		top.scale = Vector3(h * 0.55, h * 0.45, h * 0.55)


## Below and around: the forest floor, giant grass, broad leaves and drifting motes.
func _surroundings() -> void:
	var below := PlaneMesh.new()
	below.size = Vector2(120, 120)
	var dark := _mat(Color(0.55, 0.65, 0.55), 1.0)
	dark.vertex_color_use_as_albedo = false
	dark.albedo_texture = load("res://art3d/ground_grove_around.png")
	dark.uv1_scale = Vector3(16, 16, 16)
	_add(below, dark, Vector3(0, -2.7, 0))
	var giant := _blade(0.055, 0.45, Color(0.05, 0.12, 0.05), Color(0.32, 0.50, 0.18))
	var broad := _blade(0.30, 0.55, Color(0.07, 0.17, 0.08), Color(0.26, 0.46, 0.20))
	var green := _mat(Color.WHITE, 0.75, true)
	var stems: Array = []
	var fans: Array = []
	var far := 0.0
	for s in shapes:
		for p in s:
			far = maxf(far, p.length())
	for i in 2600:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(far * 0.55, far * 2.4)
		var near := false
		for s in shapes:
			for q in s.size():
				near = near or Geometry2D.get_closest_point_to_segment(p, s[q], s[(q + 1) % s.size()]).distance_to(p) < 1.0
		if near or _inside(p):
			continue
		# Low near the platform, so it never hides the fight; towering further out.
		var h: float = rng.randf_range(1.6, 3.2) + maxf(0.0, p.length() - far * 1.15) * rng.randf_range(0.3, 0.9)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)) * Basis.from_scale(Vector3(h, h, h)), Vector3(p.x, -2.7, p.y))
		(stems if rng.randf() < 0.75 else fans).append([xf, _tint()])
	_many(giant, green, stems)
	_many(broad, green, fans)
	var mote := SphereMesh.new()
	mote.radius = 0.018
	mote.height = 0.036
	mote.radial_segments = 6
	mote.rings = 3
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.95, 0.6)
	var motes: Array = []
	for i in 260:
		var at := Vector3(rng.randf_range(-far, far), rng.randf_range(0.3, 3.0), rng.randf_range(-far, far))
		motes.append([Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.4, 1.3)), at), Color.WHITE])
	_many(mote, glow, motes)
	(get_child(get_child_count() - 1) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _bug(kind: String, p: Vector2, look: Vector2) -> void:
	var node: Node3D = load("res://proto3d/%s.glb" % kind).instantiate()
	add_child(node)
	node.scale = Vector3.ONE * BUG
	node.position = Vector3(p.x, _height(p) + 0.01, p.y)
	var d := look - p
	node.rotation.y = atan2(-d.x, -d.y)  # models face -Z


func _bugs() -> void:
	var me := Vector2(-3.4, 1.15)
	var foe := Vector2(0.3, 1.05)
	_bug("beetle", me, foe)
	_bug("mantis", Vector2(-2.4, -2.1), foe)
	_bug("moth", Vector2(-2.2, 2.2), foe)
	_bug("spitter", foe, me)
	_bug("imp", Vector2(-0.7, 1.5), me)
	_bug("imp", Vector2(1.8, -0.8), me)
	_bug("spitter", Vector2(3.6, 0.5), me)


func _photograph() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var shots := [
		["top", Vector3(0, 13.6, 7.2), Vector3(0, 0, 0.5), 46.0],
		["chase", Vector3(-6.1, 2.0, 2.2), Vector3(0, 0.2, 0.4), 55.0],
		["first", Vector3(-2.85, 0.62, 1.14), Vector3(1.5, 0.25, 1.0), 78.0],
	]
	for s in shots:
		cam.fov = s[3]
		cam.look_at_from_position(s[1], s[2])
		for i in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://proto3d_%s.png" % s[0])
		print("SHOT %s draws %d tris %d" % [s[0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
