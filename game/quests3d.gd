extends RefCounted
## What quests put into the 3D world (quests.gd): the things to walk to, the flowers they become,
## the names of those you are bringing home, and blooms round a village whose story is finished.

const Quests = preload("res://quests.gd")
const Town = preload("res://town.gd")
const S := 0.02

var view
var kit: Callable
var land: Dictionary
var root := Node3D.new()
var shown := ""
var tags: Array = []


func build(v, models: Callable, the_land: Dictionary) -> void:
	view = v
	kit = models
	land = the_land
	v.scenery.add_child(root)


func _at(p: Vector2, close: bool, lift := 0.0) -> Vector3:
	var h: float = view.meadow.height_at(p)
	return Vector3(p.x * S, h + lift, p.y * S + (0.0 if close else h * view.meadow.SHEAR))


func _model(name: String, tall: float, at: Vector3) -> void:
	for part in kit.call(name):
		var node := MeshInstance3D.new()
		node.mesh = part[0]
		node.transform = Transform3D(Basis.from_scale(Vector3.ONE * tall), at) * part[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)


func _glow(colour: Color, radius: float, at: Vector3) -> void:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 8
	ball.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var node := MeshInstance3D.new()
	node.mesh = ball
	node.material_override = mat
	node.position = at
	root.add_child(node)


func follow(focus: Vector2, close: bool) -> void:
	var w: Dictionary = view.arena.world_state()
	var marks: Array = Quests.marks(land, w).filter(func(m): return m.at.distance_to(focus) < 1500.0)
	var blooms: Array = land.towns.filter(func(t): return Quests.restored(w, t.i) and t.at.distance_to(focus) < 1500.0)
	var key := str(marks, blooms.map(func(t): return t.i), close)
	if key != shown:
		shown = key
		tags.clear()
		for child in root.get_children():
			child.queue_free()
		for mark in marks:
			if mark.done:
				_model("obj_bloom", 0.7, _at(mark.at, close))
			else:
				_model("stump", 0.25, _at(mark.at, close))
				for i in 3:  # a column of motes, to be seen from a way off
					_glow(Color(0.7, 1.0, 0.75), 0.11 - i * 0.025, _at(mark.at, close, 0.6 + i * 0.5))
		for village in blooms:
			for i in 12:
				var p: Vector2 = village.at + Vector2.from_angle(TAU * i / 12.0 + 0.2) * (Town.RADIUS - 40.0)
				_model("obj_dandelion" if i % 6 == 0 else "obj_bloom", 1.9 if i % 6 == 0 and close else 0.6, _at(p, close))
	# Names follow whoever is walking.
	var walking: Array = Quests.wanderers(land, w)
	while tags.size() < walking.size():
		var tag := Label3D.new()
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.font_size = 44
		tag.pixel_size = 0.0042
		tag.outline_size = 12
		tag.modulate = Color(0.85, 1.0, 0.85)
		root.add_child(tag)
		tags.append(tag)
	for i in tags.size():
		tags[i].visible = i < walking.size() and walking[i].at.distance_to(focus) < 900.0
		if tags[i].visible:
			tags[i].text = walking[i].name
			tags[i].position = _at(walking[i].at, close, 0.95)
