extends RefCounted
## The standing shapes of what can be discovered (discovery.gd): landmarks, the walls of secret
## clearings, puzzle stones, caches, burrow mouths and glimmer seeds. None of it is solid.

const Discovery = preload("res://discovery.gd")
const S := 0.02

var view
var kit: Callable  # the scenery's models; holding the scenery itself would leave both unfreed
var finds: Dictionary
var root := Node3D.new()
var things: Array = []  # {node, at, lift, id, kind, reach}


func build(v, w, land: Dictionary) -> void:
	view = v
	kit = w.kit
	finds = land.finds
	v.scenery.add_child(root)
	for one in finds.landmarks:
		var group := Node3D.new()
		for part in one.parts:
			var piece := _model(part[0], part[3])
			piece.position = Vector3(part[1], 0.0, part[2])
			piece.rotation = Vector3(0, part[4], part[5])
			group.add_child(piece)
		_keep(group, one.at, "", "landmark", 2600.0)
	for one in finds.clearings:
		var ring := Node3D.new()
		for i in 13:
			var angle := TAU * (i + 1.5) / 16.0 + PI / 2.0  # a gap to walk in by
			var piece := _model("around_grove" if i % 2 else "around_charge", 1.3 + fposmod(i * 0.37, 0.5))
			piece.position = Vector3(cos(angle), 0, sin(angle)) * 150.0 * S
			piece.rotation.y = i * 2.1
			ring.add_child(piece)
		_keep(ring, one.at, "", "ring", 1100.0)
		var cache := Node3D.new()
		cache.add_child(_model("stump", 0.42))
		cache.add_child(_glow(0.14, Color(1.0, 0.8, 0.3), 0.55))
		_keep(cache, one.at, one.id, "cache", 900.0)
	for one in finds.puzzles:
		for stone in one.stones:
			var node := Node3D.new()
			node.add_child(_model("rock_round", 0.6))
			for k in stone.pips:  # the clue stands on the stone, readable from any view
				var pip := _glow(0.075, Color(0.65, 0.95, 1.0), 0.74)
				pip.position.x = (k - (stone.pips - 1) * 0.5) * 0.2
				node.add_child(pip)
			_keep(node, stone.at, "", "stone", 900.0)
		var heart := Node3D.new()
		heart.add_child(_glow(0.19, Color(0.45, 0.8, 1.0), 0.45))
		_keep(heart, one.at, one.id, "cache", 900.0)
	for one in finds.burrows:
		for p in one.ends:
			var mouth := Node3D.new()
			for i in 7:
				var piece := _model("rock_round", 0.3 + fposmod(i * 0.13, 0.2))
				var angle := PI + i * PI / 6.0
				piece.position = Vector3(cos(angle), 0, sin(angle)) * 0.85
				mouth.add_child(piece)
			_keep(mouth, p, "", "burrow", 900.0)
	for one in finds.seeds:
		var seed_node := Node3D.new()
		seed_node.add_child(_glow(0.1, Color(1.0, 0.94, 0.45), 0.3))
		_keep(seed_node, one.at, one.id, "seed", 900.0)


## A model standing on its base, so many metres tall.
func _model(name: String, tall: float) -> Node3D:
	var holder := Node3D.new()
	for part in kit.call(name):
		var mesh := MeshInstance3D.new()
		mesh.mesh = part[0]
		mesh.transform = Transform3D(Basis.from_scale(Vector3.ONE * tall)) * part[1]
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mesh)
	return holder


func _glow(radius: float, colour: Color, lift: float) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 8
	ball.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh := MeshInstance3D.new()
	mesh.mesh = ball
	mesh.material_override = mat
	mesh.position.y = lift
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh


func _keep(node: Node3D, at: Vector2, id: String, kind: String, reach: float) -> void:
	node.visible = false
	root.add_child(node)
	things.append({"node": node, "at": at, "id": id, "kind": kind, "reach": reach})


## Shows what is near enough and not yet taken. Seen from above, landmarks shrink so as not to hide things.
func follow(at: Vector2, close: bool, time: float) -> void:
	var w: Dictionary = view.arena.world_state()
	for thing in things:
		var node: Node3D = thing.node
		var reach: float = thing.reach if close else minf(thing.reach, 1000.0)
		var seen: bool = absf(thing.at.x - at.x) < reach and absf(thing.at.y - at.y) < reach \
			and (thing.id == "" or not Discovery.found(w, thing.id))
		node.visible = seen
		if not seen:
			continue
		var h: float = view.meadow.height_at(thing.at)
		node.position = Vector3(thing.at.x * S, h - 0.03, thing.at.y * S + (0.0 if close else h * view.meadow.SHEAR))
		if thing.kind == "seed":
			node.position.y += sin(time * 3.0 + thing.at.x) * 0.07
		elif thing.kind == "landmark":
			node.scale = Vector3.ONE * (1.0 if close else 0.35)
