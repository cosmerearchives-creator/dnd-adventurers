extends Node3D
## What is sunk into the floor or stretched just over it, in real shape so that it holds up seen from
## the ground: pits, lava pools and rivers, whirlpools and cobwebs. The floor plane is cut open over
## each hole and the inside is built underneath.

const Ground = preload("res://ground.gd")

const S := 0.02          # metres to a map unit, as in view3d.gd
const PIT := 1.6         # how deep a pit goes
const BASIN := 0.14      # how far lava lies below the floor
const FUNNEL := 0.34     # how deep a whirlpool dips
const DRAIN := 96.0      # how wide its mouth is, in map units
const MOST_ROUND := 32   # as many openings as the floor's shader takes
const MOST_BOX := 16

const LAVA := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 uv = world.xz / 4.6;
	vec3 slow = texture(picture, uv + vec2(TIME * 0.018, TIME * 0.007)).rgb;
	vec3 fast = texture(picture, uv * 1.7 - vec2(TIME * 0.011, TIME * 0.026)).rgb;
	float beat = 1.0 + 0.1 * sin(TIME * 1.7 + world.x * 1.3 + world.z);
	ALBEDO = max(slow, fast * 0.85) * vec3(1.35, 1.18, 1.0) * beat;
}
"""

const WHIRL := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float turn = 1.0;
void fragment() {
	vec2 p = UV;
	float r = length(p);
	float a = atan(p.y, p.x);
	float arm = sin(a * 3.0 + r * 13.0 - TIME * 4.0 * turn);
	vec3 sea = mix(vec3(0.01, 0.07, 0.13), vec3(0.06, 0.45, 0.56), smoothstep(0.05, 0.8, r));
	float foam = smoothstep(0.7, 0.98, arm) * smoothstep(0.08, 0.4, r);
	ALBEDO = mix(sea, vec3(0.8, 0.98, 1.0), max(foam, smoothstep(0.9, 1.0, r) * 0.8));
}
"""

var map
var made := {}            # a hole's key -> its node
var stone_mat: StandardMaterial3D
var silk_mat: StandardMaterial3D
var twig_mat: StandardMaterial3D
var lava_mat: ShaderMaterial


func _init() -> void:
	stone_mat = StandardMaterial3D.new()
	stone_mat.vertex_color_use_as_albedo = true
	stone_mat.vertex_color_is_srgb = true
	stone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	silk_mat = StandardMaterial3D.new()
	silk_mat.albedo_color = Color(0.95, 0.96, 1.0, 0.85)
	silk_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	silk_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	silk_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	twig_mat = StandardMaterial3D.new()
	twig_mat.albedo_color = Color(0.36, 0.24, 0.18)
	lava_mat = _shader(LAVA)
	lava_mat.set_shader_parameter("picture", Ground.AROUND["lava"])


func clear() -> void:
	for key in made:
		made[key].queue_free()
	made.clear()


## Builds what is new, shows what is open and tells the floor where to leave holes.
func sync(the_map, floor_mat: ShaderMaterial, seen: Rect2) -> void:
	map = the_map
	var live := {}
	var segs: Array = []
	var radii := PackedFloat32Array()
	var boxes: Array = []
	var near := seen.grow(80.0)
	for f in map.features:
		var kind: String = f.t
		if kind == "cobweb":
			var key := "web %s" % f.p
			live[key] = true
			if not made.has(key):
				made[key] = _web(f.p, f.r)
		elif kind == "pool":
			if near.grow(f.r).has_point(f.p) and segs.size() < MOST_ROUND:
				_open_round(segs, radii, f.p, f.p, f.r)
				var key := "pool %s %s" % [f.p, f.r]
				live[key] = true
				if not made.has(key):
					made[key] = _basin(f.p, f.p, f.r)
		elif kind == "river":
			if segs.size() < MOST_ROUND:
				_open_round(segs, radii, f.a, f.b, f.w)
				var key := "river %s %s" % [f.a, f.b]
				live[key] = true
				if not made.has(key):
					made[key] = _basin(f.a, f.b, f.w)
		elif kind == "pit" or (kind == "shift" and f.d < 0 and map.shift_live(f)):
			var box: Rect2 = f.box
			if near.intersects(box) and boxes.size() < MOST_BOX:
				boxes.append(Vector4(box.position.x * S, box.position.y * S, box.end.x * S, box.end.y * S))
				var key := "pit %s" % box
				live[key] = true
				if not made.has(key):
					made[key] = _shaft(box)
	if map.shore and map.id == "drains":
		for i in 2:
			var at: Vector2 = map.shore.DRAINS[i]
			_open_round(segs, radii, at, at, DRAIN)
			var key := "drain %d" % i
			live[key] = true
			if not made.has(key):
				made[key] = _funnel(at, -1.0 if i == 0 else 1.0)
	for key in made:
		made[key].visible = live.has(key)
	var count := segs.size()
	var box_count := boxes.size()
	while segs.size() < MOST_ROUND:
		segs.append(Vector4.ZERO)
		radii.append(0.0)
	while boxes.size() < MOST_BOX:
		boxes.append(Vector4.ZERO)
	floor_mat.set_shader_parameter("rounds", count)
	floor_mat.set_shader_parameter("round_line", segs)
	floor_mat.set_shader_parameter("round_wide", radii)
	floor_mat.set_shader_parameter("squares", box_count)
	floor_mat.set_shader_parameter("square", boxes)


func _open_round(segs: Array, radii: PackedFloat32Array, a: Vector2, b: Vector2, r: float) -> void:
	segs.append(Vector4(a.x * S, a.y * S, b.x * S, b.y * S))
	radii.append(r * S)


func _shader(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var m := ShaderMaterial.new()
	m.shader = shader
	return m


func _mesh(st: SurfaceTool, mat: Material, under: Node3D) -> void:
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(node)


func _holder() -> Node3D:
	var node := Node3D.new()
	add_child(node)
	return node


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, top: Color, low: Color) -> void:
	var points := [a, b, c, a, c, d]
	var tones := [top, top, low, top, low, low]
	for i in 6:
		st.set_color(tones[i])
		st.add_vertex(points[i])


func _earth() -> Color:
	var lip: Array = Ground.LIPS.get(map.theme, [Color("4a3626"), Color("c49a6c")])
	return lip[0]


## The inside of a pit: walls in layers of earth, darker the further down, and a black floor.
func _shaft(box: Rect2) -> Node3D:
	var holder := _holder()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(box.position.x * 31.0 + box.position.y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var earth := _earth().lerp(Color(0.62, 0.42, 0.26), 0.6)
	var dark := Color(0.02, 0.012, 0.025)
	var corners := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	var levels := [0.0, 0.16, 0.42, 0.8, 1.2, PIT]
	for i in 4:
		var a: Vector2 = corners[i] * S
		var b: Vector2 = corners[(i + 1) % 4] * S
		for k in levels.size() - 1:
			var from: float = levels[k]
			var to: float = levels[k + 1]
			var tone := earth.lerp(dark, pow(from / PIT, 1.7))
			if k % 2 == 1:
				tone = tone.lightened(0.07)
			_quad(st, Vector3(a.x, -from, a.y), Vector3(b.x, -from, b.y), Vector3(b.x, -to, b.y), Vector3(a.x, -to, a.y),
				tone, earth.lerp(dark, pow(to / PIT, 1.7)))
		# Stones sticking out of the wall.
		var into := (b - a).normalized().orthogonal()
		for k in int(a.distance_to(b) / 0.5):
			var at := a.lerp(b, rng.randf())
			var deep := rng.randf_range(0.15, 1.0)
			var w := rng.randf_range(0.08, 0.2)
			var along := (b - a).normalized() * w
			var out := at + into * rng.randf_range(0.04, 0.11)
			var tone := earth.lightened(0.16).lerp(dark, pow(deep / PIT, 1.7))
			_quad(st, Vector3(at.x - along.x, -deep, at.y - along.y), Vector3(at.x + along.x, -deep, at.y + along.y),
				Vector3(out.x + along.x * 0.5, -deep - w, out.y + along.y * 0.5), Vector3(out.x - along.x * 0.5, -deep - w, out.y - along.y * 0.5),
				tone, tone.darkened(0.45))
	_quad(st, Vector3(box.position.x * S, -PIT, box.position.y * S), Vector3(box.end.x * S, -PIT, box.position.y * S),
		Vector3(box.end.x * S, -PIT, box.end.y * S), Vector3(box.position.x * S, -PIT, box.end.y * S), dark, dark)
	_mesh(st, stone_mat, holder)
	return holder


## The line round everything within `r` of the segment a-b.
func _round(a: Vector2, b: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var along := (b - a).angle() if a != b else 0.0
	for end in 2:
		var centre := b if end == 0 else a
		var start := along - PI / 2.0 + PI * end
		for i in 25:
			out.append(centre + Vector2.from_angle(start + PI * i / 24.0) * r)
	return out


## Lava lying a little below the floor, inside a broken lip of dark rock.
func _basin(a: Vector2, b: Vector2, r: float) -> Node3D:
	var holder := _holder()
	var line := _round(a, b, r)
	var lake := SurfaceTool.new()
	lake.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle := (a + b) / 2.0
	for i in line.size():
		for p in [middle, line[i], line[(i + 1) % line.size()]]:
			lake.add_vertex(Vector3(p.x * S, -BASIN, p.y * S))
	_mesh(lake, lava_mat, holder)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a.x * 13.0 + a.y * 7.0 + r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rock := Color(0.2, 0.12, 0.12)
	var outer := _round(a, b, r + 11.0)
	var heights: Array = []
	for i in line.size():
		heights.append(rng.randf_range(0.03, 0.13))
	for i in line.size():
		var j := (i + 1) % line.size()
		var inner_a := Vector3(line[i].x * S, heights[i], line[i].y * S)
		var inner_b := Vector3(line[j].x * S, heights[j], line[j].y * S)
		var low_a := Vector3(inner_a.x, -BASIN, inner_a.z)
		var low_b := Vector3(inner_b.x, -BASIN, inner_b.z)
		var glow := Color(0.75, 0.26, 0.07)
		_quad(st, inner_a, inner_b, low_b, low_a, rock, glow)
		var shade := rock.lightened(0.05 + 0.09 * (i % 3))
		_quad(st, inner_a, inner_b, Vector3(outer[j].x * S, 0.004, outer[j].y * S), Vector3(outer[i].x * S, 0.004, outer[i].y * S),
			shade.lightened(0.08), shade.darkened(0.25))
	_mesh(st, stone_mat, holder)
	return holder


func _funnel(at: Vector2, turn: float) -> Node3D:
	var holder := _holder()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 10
	var around := 48
	for k in rings:
		for i in around:
			var corners: Array = []
			for step in [[k, i], [k + 1, i], [k + 1, i + 1], [k, i + 1]]:
				var t: float = float(step[0]) / rings
				var d := Vector2.from_angle(TAU * step[1] / around) * t
				corners.append([d, Vector3((at.x + d.x * DRAIN) * S, -FUNNEL * pow(1.0 - t, 1.7) - 0.01, (at.y + d.y * DRAIN) * S)])
			for n in [0, 1, 2, 0, 2, 3]:
				st.set_uv(corners[n][0])
				st.add_vertex(corners[n][1])
	var mat := _shader(WHIRL)
	mat.set_shader_parameter("turn", turn)
	_mesh(st, mat, holder)
	return holder


## A strand of silk: a flat ribbon with another standing on edge, so it shows from any side.
func _strand(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var side := Vector3(a.z - b.z, 0, b.x - a.x).normalized() * 0.022
	for lift in [side, Vector3(0, 0.022, 0)]:
		for p in [a - lift, b - lift, b + lift, a - lift, b + lift, a + lift]:
			st.add_vertex(p)


## A web slung between eight twigs: high at the rim, sagging almost to the floor in the middle.
func _web(centre: Vector2, r: float) -> Node3D:
	var holder := _holder()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var point := func(k: float, part: float) -> Vector3:
		var p := centre + Vector2.from_angle(k) * r * part
		return Vector3(p.x * S, 0.04 + 0.22 * part * part, p.y * S)
	for i in 8:
		var k := TAU * i / 8.0
		for n in 4:
			_strand(st, point.call(k, n / 4.0), point.call(k, (n + 1) / 4.0))
		for ring in [0.4, 0.7, 1.0]:
			var next := TAU * (i + 1) / 8.0
			var mid: float = (k + next) / 2.0
			_strand(st, point.call(k, ring), point.call(mid, ring * 0.86))
			_strand(st, point.call(mid, ring * 0.86), point.call(next, ring))
		var twig := MeshInstance3D.new()
		var stick := CylinderMesh.new()
		stick.top_radius = 0.02
		stick.bottom_radius = 0.05
		stick.height = 0.34
		twig.mesh = stick
		twig.material_override = twig_mat
		var end := centre + Vector2.from_angle(k) * r
		twig.position = Vector3(end.x * S, 0.15, end.y * S)
		holder.add_child(twig)
	_mesh(st, silk_mat, holder)
	return holder
