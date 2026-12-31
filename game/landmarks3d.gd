extends RefCounted
## Temporary 3D models for the Shrine of Metamorphosis and the healing spring, built in code.
## A finished model takes over as soon as it is in the game: models/shrine.glb and models/spring.glb.

const Rocks = preload("res://rocks.gd")
const S := 0.02


static func _glow(colour: Color, strength := 1.6, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(colour, alpha)
	m.emission_enabled = true
	m.emission = colour
	m.emission_energy_multiplier = strength
	m.roughness = 0.35
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func _put(under: Node3D, mesh: Mesh, mat: Material, at: Vector3, size := Vector3.ONE, turn := Basis.IDENTITY) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.transform = Transform3D(turn * Basis.from_scale(size), at)
	under.add_child(node)
	return node


static func _ball(sides := 10) -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = sides
	ball.rings = maxi(4, sides / 2)
	return ball


static func _drum(top: float, bottom: float, tall: float, sides := 9) -> CylinderMesh:
	var drum := CylinderMesh.new()
	drum.top_radius = top
	drum.bottom_radius = bottom
	drum.height = tall
	drum.radial_segments = sides
	drum.rings = 1
	return drum


## Little lights, drawn together. Each is [its number, its turn, its pace, its place in the climb, size].
static func _motes(under: Node3D, colour: Color, count: int, seed_by: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_by
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _ball(6)
	many.instance_count = count
	var each := []
	for i in count:
		each.append([i, rng.randf() * TAU, rng.randf_range(0.25, 1.0), rng.randf(), rng.randf_range(0.012, 0.028)])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _glow(colour, 2.5)
	under.add_child(node)
	return {"node": node, "each": each}


static func _set_mote(motes: Dictionary, m: Array, at: Vector3, size: float) -> void:
	motes.node.multimesh.set_instance_transform(m[0], Transform3D(Basis.from_scale(Vector3.ONE * m[4] * size), at))


## All the plain meshes under `node` that share a material made into one: a fraction of the draw calls.
static func _merge(node: Node3D) -> void:
	var tools := {}
	for piece in node.get_children():
		if not piece is MeshInstance3D:
			continue
		var mat: Material = piece.material_override
		if not tools.has(mat):
			tools[mat] = SurfaceTool.new()
		tools[mat].append_from(piece.mesh, 0, piece.transform)
		piece.free()
	for mat in tools:
		_put(node, tools[mat].commit(), mat, Vector3.ZERO)


## Weathered stone on everything under `node`. (An override would hide it, so that comes off.)
static func _weather(node: Node3D, theme: String, tone := Color.WHITE) -> void:
	Rocks.clothe(node, theme, tone)
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = null


## A ring of weathered stones, each leaning a little differently.
static func _stones(under: Node3D, radius: float, size: float, count: int, theme: String, seed_by: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_by
	var holder := Node3D.new()
	under.add_child(holder)
	var mesh := _ball(7)
	var base := StandardMaterial3D.new()
	for i in count:
		var way := TAU * i / count + rng.randf_range(-0.08, 0.08)
		var s := size * rng.randf_range(0.75, 1.25)
		_put(holder, mesh, base, Vector3(cos(way) * radius, s * 0.2, sin(way) * radius),
			Vector3(s, s * rng.randf_range(0.55, 0.8), s * 0.8), Basis(Vector3.UP, -way + PI / 2.0 + rng.randf_range(-0.3, 0.3)))
	_merge(holder)
	_weather(holder, theme)


## The shrine: a stone dais, five ribs curling in like a closing bud, and a chrysalis hung between them.
static func shrine(theme: String) -> Dictionary:
	var node := Node3D.new()
	var out := {"node": node, "motes": {}, "heart": null, "lamp": null, "title": null}
	var stone := StandardMaterial3D.new()
	var base := Node3D.new()
	node.add_child(base)
	_put(base, _drum(1.18, 1.3, 0.14), stone, Vector3(0, 0.05, 0))
	_put(base, _drum(0.92, 1.0, 0.1), stone, Vector3(0, 0.15, 0))
	_merge(base)
	_weather(base, theme)
	_stones(node, 1.3, 0.13, 17, theme, 31)
	var rune := _glow(Color("ffce64"), 1.2)
	for r in [0.72, 0.45]:
		var ring := TorusMesh.new()
		ring.inner_radius = r - 0.025
		ring.outer_radius = r
		_put(node, ring, rune, Vector3(0, 0.2, 0), Vector3(1, 0.3, 1))
	var ribs := Node3D.new()
	node.add_child(ribs)
	for i in 5:
		var way := TAU * i / 5.0 + PI / 2.0 + PI / 5.0  # one gap faces the camera
		var out_to := Vector3(cos(way), 0, sin(way))
		var last := out_to * 1.05 + Vector3(0, 0.1, 0)
		for k in 7:
			var u := (k + 1) / 7.0
			var next := out_to * (1.05 - 0.72 * pow(u, 2.2) + 0.22 * sin(u * PI)) + Vector3(0, 0.1 + 2.15 * sin(u * PI * 0.52), 0)
			var along := next - last
			var side := along.cross(out_to).normalized()
			_put(ribs, _drum(0.115 * (1.0 - u * 0.75), 0.115 * (1.0 - (u - 0.143) * 0.75), along.length() * 1.08, 6), stone,
				(last + next) * 0.5, Vector3.ONE, Basis(side, along.normalized(), side.cross(along.normalized())))
			last = next
		_put(node, _ball(6), _glow(Color("ffce64"), 1.8), last, Vector3.ONE * 0.05)
	_merge(ribs)
	_weather(ribs, theme, Color(1.15, 0.95, 1.2))
	# The chrysalis, on its thread.
	var heart := Node3D.new()
	node.add_child(heart)
	heart.position = Vector3(0, 1.45, 0)
	_put(heart, _ball(14), _glow(Color("b98cff"), 0.7, 0.85), Vector3.ZERO, Vector3(0.24, 0.42, 0.24))
	_put(heart, _ball(10), _glow(Color("ffd27a"), 2.2), Vector3.ZERO, Vector3(0.11, 0.2, 0.11))
	var silk := _glow(Color("e8defa"), 0.35)
	for k in 6:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.235
		ring.outer_radius = 0.25
		var y := -0.27 + k * 0.108
		var wide := sqrt(maxf(0.05, 1.0 - pow(y / 0.42, 2.0))) * 0.99
		_put(heart, ring, silk, Vector3(0, y, 0), Vector3(wide, 0.6, wide), Basis(Vector3.FORWARD, sin(k * 2.3) * 0.22))
	_put(node, _drum(0.008, 0.008, 0.55, 4), silk, Vector3(0, 2.1, 0))
	out.heart = heart
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("c9a4ff")
	lamp.omni_range = 3.2
	lamp.position = Vector3(0, 1.3, 0)
	node.add_child(lamp)
	out.lamp = lamp
	out.motes = _motes(node, Color("e6c8ff"), 26, 5)
	var title := Label3D.new()
	title.text = "Shrine of Metamorphosis"
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.font_size = 56
	title.outline_size = 14
	title.pixel_size = 0.0042
	title.modulate = Color("ffe2a0")
	title.no_depth_test = true
	title.position = Vector3(0, 2.75, 0)
	node.add_child(title)
	out.title = title
	return out


static func live_shrine(shrine_parts: Dictionary, t: float, used: bool) -> void:
	var beat := pow(maxf(0.0, sin(t * 2.6)), 6.0)
	if shrine_parts.heart:
		shrine_parts.heart.scale = Vector3.ONE * (1.0 if used else 1.0 + 0.07 * beat)
		shrine_parts.heart.rotation = Vector3(0, t * 0.4, sin(t * 1.1) * 0.06)
		shrine_parts.heart.visible = not used
	if shrine_parts.lamp:
		shrine_parts.lamp.light_energy = 0.0 if used else 0.9 + 1.2 * beat
	if shrine_parts.title:
		shrine_parts.title.visible = not used
	var motes: Dictionary = shrine_parts.motes
	if motes.is_empty():
		return
	motes.node.visible = not used
	for m in motes.each:
		var up := fposmod(t * 0.16 * m[2] + m[3], 1.0)
		var way: float = m[1] + t * 0.5 * m[2]
		var r: float = lerpf(1.15, 0.2, up)
		_set_mote(motes, m, Vector3(cos(way) * r, 0.2 + up * 1.7, sin(way) * r), 1.0)


## Everything round a healing spring but the water, `r` metres across the pool: rim stones, leaves,
## glowing flowers and motes rising off the water.
static func spring(theme: String, r: float, seed_by: int) -> Dictionary:
	var node := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_by
	_stones(node, r * 1.04, r * 0.13, 22, theme, seed_by)
	_stones(node, r * 1.17, r * 0.06, 30, theme, seed_by + 1)
	var leaf := StandardMaterial3D.new()
	leaf.albedo_color = Color("1f5231")
	leaf.roughness = 0.9
	var petal := _glow(Color("8fffe0"), 0.9)
	var heart := _glow(Color("fff2a8"), 2.0)
	for i in 6:
		var way := TAU * i / 6.0 + rng.randf_range(-0.25, 0.25)
		var at := Vector3(cos(way), 0, sin(way)) * r * rng.randf_range(0.62, 0.8)
		_put(node, _drum(r * 0.085, r * 0.085, 0.012, 11), leaf, at + Vector3(0, 0.075, 0), Vector3(1, 1, 0.82), Basis(Vector3.UP, rng.randf() * TAU))
		if i % 2 == 0:
			for k in 6:
				var turn := Basis(Vector3.UP, TAU * k / 6.0) * Basis(Vector3.RIGHT, -0.75)
				_put(node, _ball(7), petal, at + Vector3(0, 0.13, 0) + turn * Vector3(0, 0, -r * 0.05), Vector3(r * 0.028, r * 0.012, r * 0.065), turn)
			_put(node, _ball(7), heart, at + Vector3(0, 0.15, 0), Vector3.ONE * r * 0.028)
	var flora := Node3D.new()
	for piece in node.get_children():
		if piece is MeshInstance3D:
			piece.reparent(flora, false)
	node.add_child(flora)
	_merge(flora)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("7dffd8")
	lamp.omni_range = r * 2.0
	lamp.light_energy = 0.7
	lamp.position = Vector3(0, 0.5, 0)
	node.add_child(lamp)
	return {"node": node, "r": r, "motes": _motes(node, Color("b8fff0"), 22, seed_by)}


static func live_spring(spring_parts: Dictionary, t: float) -> void:
	var r: float = spring_parts.r
	var motes: Dictionary = spring_parts.motes
	if motes.is_empty():
		return
	for m in motes.each:
		var up := fposmod(t * 0.22 * m[2] + m[3], 1.0)
		var far: float = r * 0.75 * sqrt(fposmod(m[3] * 7.31, 1.0))
		_set_mote(motes, m, Vector3(cos(m[1]) * far + 0.05 * sin(t * 2.0 + m[1]), 0.08 + up * 0.95, sin(m[1]) * far), 1.0 - up * up)
