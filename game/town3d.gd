extends RefCounted
## The villages' buildings in 3D (town.gd): stem huts under leaf roofs, market stalls, a leaf bed,
## lanterns, names over heads, and whatever solving a village's trouble has added.

const Town = preload("res://town.gd")
const S := 0.02

var view
var kit: Callable
var towns: Array
var root := Node3D.new()
var built := {}  # village -> {base, after, names}
var paints := {}


func build(v, models: Callable, land: Dictionary) -> void:
	view = v
	kit = models
	towns = land.towns
	v.scenery.add_child(root)


func _paint(colour: Color, glow := false) -> StandardMaterial3D:
	var key := "%s %s" % [colour.to_html(), glow]
	if not paints.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colour
		mat.roughness = 0.9
		if glow:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paints[key] = mat
	return paints[key]


func _mesh(mesh: Mesh, colour: Color, at: Vector3, under: Node3D, glow := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _paint(colour, glow)
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(node)
	return node


func _pole(bottom: float, top: float, tall: float, sides := 9) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = tall
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh


func _ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	return mesh


## A position in a village, in metres from its middle.
func _off(p: Vector2, lift := 0.0) -> Vector3:
	return Vector3(p.x * S, lift, p.y * S)


func _lantern(under: Node3D, p: Vector2) -> void:
	_mesh(_pole(0.04, 0.025, 1.3, 5), Color(0.34, 0.25, 0.13), _off(p, 0.65), under)
	_mesh(_ball(0.13), Color(1.0, 0.86, 0.4), _off(p, 1.38), under, true)


func _flower(under: Node3D, p: Vector2, tall: float, name := "obj_bloom") -> void:
	for part in kit.call(name):
		var node := MeshInstance3D.new()
		node.mesh = part[0]
		node.transform = Transform3D(Basis.from_scale(Vector3.ONE * tall), _off(p)) * part[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		under.add_child(node)


func _village(village: Dictionary) -> Dictionary:
	var base := Node3D.new()
	var after := Node3D.new()
	var names := Node3D.new()
	root.add_child(base)
	base.add_child(after)
	base.add_child(names)
	var leaf: Color = [Color(0.36, 0.58, 0.2), Color(0.8, 0.55, 0.16), Color(0.22, 0.45, 0.36), Color(0.72, 0.36, 0.55), Color(0.16, 0.4, 0.24), Color(0.48, 0.3, 0.16), Color(0.14, 0.34, 0.46), Color(0.3, 0.26, 0.52)][Town.slot(village.i)]
	var reed := Color(0.66, 0.55, 0.3)
	for i in Town.HUTS.size():
		var hut: Vector2 = Town.HUTS[i]
		_mesh(_pole(0.62, 0.52, 0.95), reed, _off(hut, 0.47), base)
		for ring in [0.18, 0.7]:
			_mesh(_pole(0.64, 0.62, 0.07), reed.darkened(0.25), _off(hut, ring), base)
		# Two tiers of leaf with a dark hem, and a curled stem on top.
		_mesh(_pole(1.14, 1.08, 0.07, 9), leaf.darkened(0.45), _off(hut, 0.98), base).rotation.y = i * 1.7
		_mesh(_pole(1.08, 0.45, 0.45, 9), leaf, _off(hut, 1.22), base).rotation.y = i * 1.7
		_mesh(_pole(0.66, 0.02, 0.62, 7), leaf.lightened(0.18), _off(hut, 1.66), base).rotation.y = i * 2.3
		_mesh(_pole(0.04, 0.02, 0.34, 5), leaf.darkened(0.3), _off(hut, 2.1), base).rotation.z = 0.4
		var door := _mesh(_ball(0.27), Color(0.1, 0.06, 0.03), _off(hut + Vector2(0, 27), 0.24), base)
		door.scale = Vector3(1.0, 1.35, 0.45)
	# The merchant's stall: a leaf slung on two stems, and wares.
	var stall: Vector2 = Town.PLACES.merchant + Vector2(62, -12)
	for side in [-1, 1]:
		_mesh(_pole(0.05, 0.04, 1.15, 5), reed.darkened(0.3), _off(stall + Vector2(0, side * 36), 0.57), base)
	var canopy := _mesh(_pole(0.8, 0.8, 0.05, 7), leaf.lightened(0.15), _off(stall, 1.17), base)
	canopy.scale = Vector3(0.75, 1.0, 1.15)
	canopy.rotation.z = 0.18
	for i in 5:
		_mesh(_ball(0.11), [Color(0.95, 0.75, 0.25), Color(0.85, 0.35, 0.35), Color(0.6, 0.8, 0.95)][i % 3], _off(stall + Vector2(sin(i * 2.4) * 16, i * 13 - 26), 0.12), base)
	# The bed: a curled leaf and a seed-fluff pillow.
	var bed := _mesh(_ball(0.8), leaf.darkened(0.1), _off(Town.BED, 0.02), base)
	bed.scale = Vector3(1.0, 0.13, 0.75)
	var pillow := _mesh(_ball(0.3), Color(0.94, 0.93, 0.82), _off(Town.BED + Vector2(-22, -8), 0.14), base)
	pillow.scale = Vector3(1.0, 0.55, 0.8)
	# Gate posts where the guards stand.
	for side in [-1, 1]:
		for z in [-52, 52]:
			_mesh(_pole(0.1, 0.06, 1.5, 6), reed.darkened(0.2), _off(Vector2(side * 315, z), 0.75), base)
			_mesh(_ball(0.13), leaf, _off(Vector2(side * 315, z), 1.55), base)
	# What solving its trouble brings.
	for p in [Vector2(-70, -110), Vector2(90, 80), Vector2(-175, 60), Vector2(180, -90)]:
		if village.i == 2:
			_lantern(after, p)
		else:
			_flower(after, p, 0.75 if village.i != 1 else 0.6, "obj_bloom" if village.i != 1 else "obj_lamp")
	return {"base": base, "after": after, "names": names, "who": ""}


## The floating names follow who is here: the trader comes and goes.
func _name_tags(entry: Dictionary, village: Dictionary, w: Dictionary) -> void:
	var list: Array = Town.people(village, w)
	var who := str(list.map(func(one): return one.name))
	if who == entry.who:
		return
	entry.who = who
	for child in entry.names.get_children():
		child.queue_free()
	for one in list:
		var tag := Label3D.new()
		tag.text = one.name
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.font_size = 44
		tag.pixel_size = 0.0042
		tag.outline_size = 12
		tag.modulate = Color(1.0, 0.97, 0.85)
		tag.position = _off(one.at - village.at, 0.95)
		entry.names.add_child(tag)


func follow(at: Vector2, close: bool) -> void:
	var w: Dictionary = view.arena.world_state()
	for village in towns:
		var near: bool = village.at.distance_to(at) < (2400.0 if close else 1300.0)
		if not near:
			if built.has(village.i):
				built[village.i].base.visible = false
			continue
		if not built.has(village.i):
			built[village.i] = _village(village)
		var entry: Dictionary = built[village.i]
		var h: float = view.meadow.height_at(village.at)
		entry.base.visible = true
		entry.base.position = Vector3(village.at.x * S, h - 0.04, village.at.y * S + (0.0 if close else h * view.meadow.SHEAR))
		entry.after.visible = Town.state(w, village.i) >= 2
		entry.names.visible = village.at.distance_to(at) < 900.0
		if entry.names.visible:
			_name_tags(entry, village, w)
