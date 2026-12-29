extends Node3D
## The things that stand round each Arena platform, and the plants, lamps and cells on it.
## A child of the 3D view's scenery, so it is rebuilt with each map.

const Glow = preload("res://glow.gd")
const Nest = preload("res://nest.gd")
const Maps = preload("res://maps.gd")

const S := 0.02     # metres to a map unit, as in view3d.gd
const DEEP := 2.6   # how far below the floor the surroundings lie

## The surroundings stay quieter than the fighting ground.
const QUIET := {"grove": 0.7, "lava": 0.75, "tide": 0.6, "glow": 0.5, "venom": 0.52, "sky": 0.75, "trap": 0.6}
## Each theme's surroundings: [model, metres tall].
const AROUND := {
	"grove": [["around_grove", 2.6]], "lava": [["around_lava", 3.2]], "earth": [["around_earth", 3.0]],
	"charge": [["around_charge", 2.2]], "trap": [["around_trap", 3.4]], "sky": [["around_sky", 1.6]],
	"silk": [["around_silk", 3.0]], "glow": [["around_lily", 0.9], ["around_reeds", 2.8]],
	"tide": [["around_coral", 2.0], ["around_rock", 3.0]], "swarm": [["around_swarm", 3.4]], "venom": [["around_venom", 2.6]],
}

var view            # the 3D view, which holds the models
var map
var caps: Array = []
var lamps: Array = []
var flowers: Array = []
var buds: Array = []
var fruit: Array = []
var clock: Node3D
var gold_mats := {}
var quiet_mats := {}


func build(the_view, the_map) -> void:
	view = the_view
	map = the_map
	if map.id != "titan" and not map.shapes.is_empty():
		_surround()
	if map.glow:
		match map.id:
			"lantern":
				for p in Glow.CAPS:
					caps.append(_thing("obj_mushrooms", p, 1.15))
			"lightsout":
				for i in 16:
					lamps.append(_thing("obj_lamp", Vector2.from_angle(i * TAU / 16) * Vector2(506, 285) * (map.radius / 345.0), 0.85))
			"moonflower":
				for p in Glow.FLOWERS:
					flowers.append(_thing("obj_moonflower", p, 0.75))
	if map.nest:
		if map.id == "bitter":
			for p in Nest.BUD:
				buds.append(_thing("obj_bloom", p, 1.2))
		elif map.id == "orchard":
			for i in Nest.FRUIT.size():
				var node := _thing("obj_fruit", Nest.FRUIT[i], 1.25)
				if i >= 3:
					_gild(node)
				fruit.append(node)
	if map.id == "dandelion":
		clock = _thing("obj_dandelion", Vector2(0, -38), 3.1)  # just behind the healing bloom


func sync(dim: Material) -> void:
	for i in caps.size():
		view._overlay(caps[i], dim if map.glow.fuel[i] <= 0.5 else null)
	if not lamps.is_empty():
		var u := fposmod(map.time, 9.0)
		var out: bool = u > 3.5 and u < 8.75
		for lamp in lamps:
			view._overlay(lamp, dim if out else null)
	for i in flowers.size():
		var u: float = map.glow.flower_time(map.time, i)
		var open := 1.0 - smoothstep(4.0, 5.0, u) + smoothstep(6.6, 8.0, u)
		flowers[i].scale = Vector3.ONE * (0.8 + 0.3 * open)
	for i in mini(buds.size(), map.nest.state.fans.size() if map.nest else 0):
		var fan = map.nest.state.fans[i]
		var swell := clampf(1.0 - (fan.fire - map.time), 0.0, 1.0)
		buds[i].scale = Vector3.ONE * (1.0 + 0.18 * swell)
		buds[i].rotation.y = atan2(fan.dir.x, fan.dir.y)
	for i in fruit.size():
		var age: float = map.time - map.nest.state.drops[i]
		fruit[i].visible = age < 0.35 or age >= 7.0
		fruit[i].position.y = 0.45 * (1.0 - clampf(age / 0.35, 0.0, 1.0)) if age < 0.35 else 0.45
	if clock != null:
		var cycle := fposmod(map.time, Maps.CLOCK_PERIOD)
		var growth := 1.0
		if Maps.clock_rest(map.time):
			growth = 0.35 + 0.65 * smoothstep(0.49, 1.0, cycle / Maps.CLOCK_REST)
		clock.scale = Vector3.ONE * growth


## A model `tall` metres high, standing on its middle. `by_width` sizes it across instead.
func _thing(name: String, at: Vector2, tall: float, base := 0.0) -> Node3D:
	var holder := Node3D.new()
	add_child(holder)
	holder.position = Vector3(at.x * S, base, at.y * S)
	var piece: Node3D = view._model(name)
	if piece == null:
		return holder
	var box := _bounds(piece)
	var sized := Node3D.new()
	holder.add_child(sized)
	sized.scale = Vector3.ONE * (tall / maxf(box.size.y, 0.001))
	sized.add_child(piece)
	piece.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
	holder.set_meta("half", maxf(box.size.x, box.size.z) * sized.scale.x / 2.0)
	return holder


func _bounds(piece: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mesh in piece.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mesh.transform * mesh.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## Turns the plum's purple to gold, leaving its leaves alone: the two colours act differently.
func _gild(node: Node3D) -> void:
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var was: StandardMaterial3D = mesh.get_active_material(i)
			if not gold_mats.has(was):
				var shader := Shader.new()
				shader.code = """
shader_type spatial;
uniform sampler2D skin : source_color, filter_linear_mipmap;
void fragment() {
	vec3 c = texture(skin, UV).rgb;
	float purple = smoothstep(0.0, 0.08, c.b - c.g);
	float light = max(c.r, c.b);
	ALBEDO = mix(c, vec3(light * 1.5, light * 0.95, light * 0.08), purple);
	ROUGHNESS = 0.8;
}
"""
				var mat := ShaderMaterial.new()
				mat.shader = shader
				mat.set_shader_parameter("skin", was.albedo_texture)
				gold_mats[was] = mat
			mesh.set_surface_override_material(i, gold_mats[was])


## Scattered round the platform, clear of its edge. Those between it and the camera stay below the
## floor so that they never hide the fight; the far ones may rise past it, for a skyline.
func _surround() -> void:
	var kinds: Array = AROUND.get(map.theme, [])
	if kinds.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(map.id)
	var k: float = map.radius / 345.0
	var box := Rect2(map.shapes[0][0] * k, Vector2.ZERO)
	for shape in map.shapes:
		for p in shape:
			box = box.expand(p * k)
	var placed: Array = []  # [spot, half width in map units]
	for attempt in 700:
		if placed.size() >= 46:
			break
		var at := Vector2(rng.randf_range(box.position.x - 330.0, box.end.x + 330.0),
			rng.randf_range(box.position.y - 330.0, box.end.y + 260.0))
		var kind: Array = kinds[rng.randi() % kinds.size()]
		var size := rng.randf_range(0.75, 1.25)
		var tall: float = kind[1] * size
		var south := at.y > box.get_center().y
		if south:
			tall = minf(tall, DEEP - 0.35)
		elif at.y < box.position.y:
			tall *= 1.25
		var base := -DEEP
		if map.theme == "sky":
			base = rng.randf_range(-DEEP, -DEEP + (0.4 if south else 1.6))
		var node := _thing(kind[0], at, tall, base)
		var half: float = float(node.get_meta("half", 0.5)) / S
		if not _clear(at, half, k, placed):
			node.queue_free()
			continue
		node.rotation.y = rng.randf_range(-0.6, 0.6)
		placed.append([at, half])
		for mesh in node.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_hush(mesh, QUIET.get(map.theme, 0.65))


func _hush(mesh: MeshInstance3D, by: float) -> void:
	for i in mesh.mesh.get_surface_count():
		var was := mesh.get_active_material(i) as StandardMaterial3D
		if was == null:
			continue
		if not quiet_mats.has(was):
			var mat: StandardMaterial3D = was.duplicate()
			mat.albedo_color = was.albedo_color * Color(by, by, by * 1.04)
			quiet_mats[was] = mat
		mesh.set_surface_override_material(i, quiet_mats[was])


func _clear(at: Vector2, half: float, k: float, placed: Array) -> bool:
	for shape in map.shapes:
		var grown := PackedVector2Array()
		for p in shape:
			grown.append(p * k)
		if Geometry2D.is_point_in_polygon(at, grown):
			return false
		for i in grown.size():
			if Geometry2D.get_closest_point_to_segment(at, grown[i], grown[(i + 1) % grown.size()]).distance_to(at) < half + 22.0:
				return false
	for other in placed:
		if other[0].distance_to(at) < (other[1] + half) * 0.8:
			return false
	return true
