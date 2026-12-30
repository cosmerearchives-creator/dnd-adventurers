extends RefCounted
## The Rootways in 3D (underground.gd): rock walls in one mesh per block so only what is near is drawn,
## glowing crystals and mushroom caps, hanging roots, a roof for the close views, and its own dark air.

const Under = preload("res://underground.gd")
const S := 0.02
const BLOCK := 1200.0
const WALL_HIGH := 1.7
const ROOF := 4.2

var view
var root := Node3D.new()
var air := Environment.new()
var roof := Node3D.new()
var lamp := OmniLight3D.new()
var gates := {}
var blocks := {}


func _mat(colour: Color, glow := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 1.0
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


static func _height(p: Vector2) -> float:  # ragged, and the same every time
	return WALL_HIGH * (0.75 + 0.45 * fposmod(sin(p.x * 0.031 + p.y * 0.047) * 43.7, 1.0))


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
	st.set_color(colour)
	st.set_normal((c - a).cross(b - a).normalized())
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


## A face of rock from a wall segment: up, then leaning out into the dark.
func _rock(st: SurfaceTool, a: Vector2, b: Vector2) -> void:
	var out := (b - a).orthogonal().normalized()
	if Under.field((a + b) * 0.5 + out * 20.0) < Under.field((a + b) * 0.5):
		out = -out
	var base_a := Vector3(a.x * S, -0.05, a.y * S)
	var base_b := Vector3(b.x * S, -0.05, b.y * S)
	var top_a := base_a + Vector3(out.x * 0.35, _height(a), out.y * 0.35)
	var top_b := base_b + Vector3(out.x * 0.35, _height(b), out.y * 0.35)
	var back_a := top_a + Vector3(out.x, -0.25, out.y) * 1.3
	var back_b := top_b + Vector3(out.x, -0.25, out.y) * 1.3
	var shade := 0.85 + 0.3 * fposmod(sin(a.x * 0.017 + a.y * 0.029) * 91.3, 1.0)
	var rock := Color(0.34, 0.25, 0.19) * shade
	rock.a = 1.0
	_tri(st, base_a, base_b, top_b, rock)
	_tri(st, base_a, top_b, top_a, rock)
	var lip := rock.darkened(0.45)
	_tri(st, top_a, top_b, back_b, lip)
	_tri(st, top_a, back_b, back_a, lip)


func _mesh(mesh: Mesh, mat: Material, at: Transform3D, under: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.transform = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(node)
	return node


func build(v) -> void:
	view = v
	v.scenery.add_child(root)
	var tools := {}
	for f in Under._walls:
		var key := Vector2i(((f.a + f.b) * 0.5 / BLOCK).floor())
		if not tools.has(key):
			tools[key] = SurfaceTool.new()
			tools[key].begin(Mesh.PRIMITIVE_TRIANGLES)
		_rock(tools[key], f.a, f.b)
	var stone := _mat(Color.WHITE)
	for key in tools:
		var block := Node3D.new()
		root.add_child(block)
		_mesh(tools[key].commit(), stone, Transform3D.IDENTITY, block)
		blocks[key] = block
	_decorate()
	for id in Under.GATES:
		var line := Under.gate_line(id)
		var holder := Node3D.new()
		root.add_child(holder)
		var wood := _mat(Color(0.45, 0.3, 0.17))
		var bar := CylinderMesh.new()
		bar.top_radius = 0.1
		bar.bottom_radius = 0.19
		bar.height = 1.9
		bar.radial_segments = 6
		for k in 9:
			var p: Vector2 = line[0].lerp(line[1], k / 8.0)
			_mesh(bar, wood, Transform3D(Basis(Vector3.FORWARD, 0.16 * sin(k * 2.3)), Vector3(p.x * S, 0.9, p.y * S)), holder)
		gates[id] = holder
	_roof()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.035, 0.028, 0.04)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.62, 0.66, 0.85)
	air.ambient_light_energy = 0.62
	air.fog_enabled = true
	air.fog_light_color = Color(0.06, 0.05, 0.08)
	lamp.light_color = Color(1.0, 0.83, 0.55)
	lamp.light_energy = 1.5
	lamp.omni_range = 9.0
	root.add_child(lamp)


## Crystals and toadstools along the walls, and the glowcaps themselves.
func _decorate() -> void:
	var shard := CylinderMesh.new()
	shard.top_radius = 0.0
	shard.bottom_radius = 0.16
	shard.height = 0.85
	shard.radial_segments = 5
	shard.rings = 1
	var cap := SphereMesh.new()
	cap.radius = 0.3
	cap.height = 0.3
	cap.is_hemisphere = true
	cap.radial_segments = 8
	cap.rings = 3
	var stalk := CylinderMesh.new()
	stalk.top_radius = 0.07
	stalk.bottom_radius = 0.1
	stalk.height = 0.5
	stalk.radial_segments = 6
	stalk.rings = 1
	var colours := [Color(0.35, 0.95, 0.8), Color(0.72, 0.55, 1.0), Color(1.0, 0.82, 0.38)]
	var mats: Array = colours.map(func(c): return _mat(c, true))
	var pale := _mat(Color(0.8, 0.75, 0.65))
	for i in range(0, Under._walls.size(), 9):
		var f: Dictionary = Under._walls[i]
		var p: Vector2 = (f.a + f.b) * 0.5
		var inward: Vector2 = (f.b - f.a).orthogonal().normalized()
		if Under.field(p + inward * 30.0) > Under.field(p):
			inward = -inward
		p += inward * 28.0
		var block: Node3D = blocks.get(Vector2i((p / BLOCK).floor()), root)
		var tint: Material = mats[(i / 9) % 3]
		if (i / 9) % 2:
			for k in 3:
				var at := p + Vector2.from_angle(k * 2.2 + i) * 22.0
				var tall := 1.0 - k * 0.22
				_mesh(shard, tint, Transform3D(Basis(Vector3.FORWARD, (k - 1) * 0.4) * Basis.from_scale(Vector3.ONE * tall), Vector3(at.x * S, 0.35 * tall, at.y * S)), block)
		else:
			for k in 2:
				var at := p + Vector2(k * 30.0 - 12.0, k * 14.0)
				var tall := 1.0 - k * 0.35
				_mesh(stalk, pale, Transform3D(Basis.from_scale(Vector3.ONE * tall), Vector3(at.x * S, 0.25 * tall, at.y * S)), block)
				_mesh(cap, tint, Transform3D(Basis.from_scale(Vector3.ONE * tall), Vector3(at.x * S, 0.5 * tall, at.y * S)), block)
	for c in Under.CAPS:
		var grow: float = 0.8 + c.pips * 0.3
		var p: Vector2 = c.at + Vector2(0, -46)
		_mesh(stalk, pale, Transform3D(Basis.from_scale(Vector3.ONE * grow), Vector3(p.x * S, 0.25 * grow, p.y * S)), root)
		_mesh(cap, mats[0], Transform3D(Basis.from_scale(Vector3.ONE * grow * 1.5), Vector3(p.x * S, 0.5 * grow, p.y * S)), root)


## Only the close views have a roof: hanging rock and roots that follow you about.
func _roof() -> void:
	root.add_child(roof)
	var spike := CylinderMesh.new()
	spike.top_radius = 0.42
	spike.bottom_radius = 0.02
	spike.height = 1.8
	spike.radial_segments = 6
	spike.rings = 1
	var rock := _mat(Color(0.3, 0.23, 0.18))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 70:
		var at := Vector2(rng.randf_range(-20, 20), rng.randf_range(-20, 20))
		var tall := rng.randf_range(0.5, 1.4)
		_mesh(spike, rock, Transform3D(Basis.from_scale(Vector3(tall, tall, tall)), Vector3(at.x, ROOF - 0.9 * tall, at.y)), roof)


func follow(focus: Vector2, close: bool) -> void:
	var w: Dictionary = view.arena.world_state()
	for key in blocks:
		blocks[key].visible = ((Vector2(key) + Vector2(0.5, 0.5)) * BLOCK).distance_to(focus) < (2100.0 if close else 2300.0)
	for id in gates:
		gates[id].visible = not Under.opened(w, id)
	air.fog_density = 0.055 if close else 0.0
	roof.visible = close
	# Stepped, so the hanging rock stays put as you walk beneath it.
	roof.position = Vector3(snappedf(focus.x * S, 10.0), 0.0, snappedf(focus.y * S, 10.0))
	var me: Vector2 = view.arena.watched().pos
	lamp.position = Vector3(me.x * S, 1.6, me.y * S)
	view.cam.environment = air
