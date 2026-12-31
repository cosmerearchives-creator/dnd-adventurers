extends SubViewportContainer
## The stage behind a Metamorphosis choice: silk winds round the bug until it is shut in, the cocoon
## beats and stirs, then splits open. Set `wrap`, `burst`, `tint` and `eager` and it does the rest.
## A finished creature model takes the bug's place inside as soon as models/cocoon_creature.glb exists.

const Bugs = preload("res://bugs.gd")
const ModelSkin = preload("res://modelskin.gd")

const TALL := 1.75   # half height and half width of the cocoon
const WIDE := 1.12
const STRANDS := 190

const SILK := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform float wrap = 0.0;     // how much of the winding is done
uniform float loose = 0.0;    // flying apart
uniform float beat = 0.0;
uniform vec3 glow : source_color;
void vertex() {
	// UV2.x: when in the winding this point is laid; UV2.y: a number of the strand's own.
	vec3 out_to = normalize(vec3(VERTEX.x, VERTEX.y * 0.4, VERTEX.z) + vec3(0.001));
	VERTEX += out_to * loose * loose * (1.4 + UV2.y * 2.6);
	VERTEX.y -= loose * loose * (0.4 + UV2.y);
	// Fresh thread stands off the body and draws tight.
	float fresh = clamp(1.0 - (wrap - UV2.x) * 9.0, 0.0, 1.0);
	VERTEX += out_to * fresh * 0.55;
}
void fragment() {
	if (UV2.x > wrap) {
		discard;
	}
	float fresh = clamp(1.0 - (wrap - UV2.x) * 14.0, 0.0, 1.0);
	ALBEDO = mix(vec3(0.82, 0.79, 0.9), vec3(1.0, 0.98, 0.93), UV2.y) * (0.82 + 0.18 * sin(UV.x * 90.0 + UV2.y * 40.0));
	ROUGHNESS = 0.55;
	EMISSION = glow * (beat * 0.35 + fresh * 0.9);
	ALPHA = 1.0 - smoothstep(0.55, 1.0, loose);
}
"""

const SHELL := """
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, diffuse_lambert_wrap;
uniform float wrap = 0.0;
uniform float open = 0.0;
uniform float beat = 0.0;
uniform float side = 1.0;
uniform vec3 glow : source_color;
varying vec3 at;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() {
	at = VERTEX;
	// Lumps, and something moving underneath.
	VERTEX += NORMAL * ((noise(VERTEX * 3.0) - 0.5) * 0.16
		+ pow(noise(VERTEX * 1.7 + vec3(0.0, TIME * 1.3, TIME * 0.7)), 4.0) * 0.34 * wrap);
}
void fragment() {
	// Opens along a ragged seam down the front.
	float seam = at.x + (noise(at * 4.0) - 0.5) * 0.5;
	if (seam * side < 0.0) {
		discard;
	}
	float fibre = noise(vec3(at.x * 14.0 + at.y * 9.0, at.y * 3.0, at.z * 14.0)) * 0.6 + noise(at * 24.0) * 0.4;
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	float crack = (1.0 - smoothstep(0.0, 0.04 + 0.1 * open, abs(seam))) * step(0.01, open);
	ALBEDO = mix(vec3(0.5, 0.46, 0.62), vec3(0.95, 0.92, 0.98), fibre);
	ROUGHNESS = 0.75;
	EMISSION = glow * (rim * (0.35 + 0.5 * beat) + beat * 0.18 + crack * 4.0);
	// Grows from the foot up, and stays thin enough for a shadow to show through.
	float grown = smoothstep(0.0, 0.3, wrap * 1.25 - (at.y / 3.5 + 0.5));
	ALPHA = grown * clamp(0.62 + 0.34 * fibre + rim * 0.3 - beat * 0.07, 0.0, 0.96);
}
"""

var wrap := 0.0    # 0 bare, 1 shut in
var burst := 0.0   # 0 shut, 1 open and gone
var eager := 0.0   # quickens the heart once a choice is made
var tint := Color("b98cff")
var parts := {}    # the bug's parts by slot, and its chassis
var chassis := ""

var world: SubViewport
var cam: Camera3D
var silk: ShaderMaterial
var halves: Array = []
var creature: Node3D
var lamp: OmniLight3D
var backdrop: ShaderMaterial
var motes: Array = []
var clock := 0.0
var beat_at := 0.0


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	world = SubViewport.new()
	world.own_world_3d = true
	world.msaa_3d = Viewport.MSAA_4X if Game.graphics().msaa else Viewport.MSAA_DISABLED
	world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(world)
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("0d0915")
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("7b6a9c")
	air.ambient_light_energy = 0.7
	air.glow_enabled = true
	air.glow_intensity = 0.55
	air.glow_bloom = 0.08
	var sky := WorldEnvironment.new()
	sky.environment = air
	world.add_child(sky)
	cam = Camera3D.new()
	cam.fov = 40.0
	world.add_child(cam)
	for spec in [[Vector3(-40, 35, 0), Color("fff0d8"), 1.0], [Vector3(-10, -150, 0), Color("9a7bff"), 1.3]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = spec[0]
		sun.light_color = spec[1]
		sun.light_energy = spec[2]
		world.add_child(sun)
	lamp = OmniLight3D.new()
	lamp.omni_range = 4.5
	world.add_child(lamp)
	_backdrop()
	_creature()
	_shell()
	_strands()
	_motes()
	_step(0.0)


func _backdrop() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform vec3 glow : source_color;
uniform float beat = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(22.0, 13.0);
	float halo = exp(-dot(p, p) * 0.12);
	float a = atan(p.y, p.x);
	float rays = pow(0.5 + 0.5 * sin(a * 14.0 + TIME * 0.15) * sin(a * 5.0 - TIME * 0.22), 3.0);
	ALBEDO = vec3(0.035, 0.022, 0.06) + glow * (halo * (0.2 + 0.12 * beat) + rays * halo * 0.16);
}
"""
	backdrop = ShaderMaterial.new()
	backdrop.shader = shader
	var wall := QuadMesh.new()
	wall.size = Vector2(22, 13)
	var node := MeshInstance3D.new()
	node.mesh = wall
	node.material_override = backdrop
	node.position = Vector3(0, 0, -4.0)
	world.add_child(node)


## The bug itself, head up and belly to the back wall, as one picture seen from above.
func _creature() -> void:
	creature = Node3D.new()
	world.add_child(creature)
	var holder := Node3D.new()
	creature.add_child(holder)
	var names: Array = ["cocoon_creature"]
	if not ResourceLoader.exists("res://models/cocoon_creature.glb"):
		names = [Bugs._chassis(parts, chassis) + "_body"]
		for slot in parts:
			names.append(parts[slot] + "_" + slot)
	var box := AABB()
	var first := true
	for name in names:
		var path := "res://models/%s.glb" % name
		if not ResourceLoader.exists(path):
			continue
		var piece: Node3D = load(path).instantiate()
		ModelSkin.dress(piece)
		holder.add_child(piece)
		for mesh in piece.find_children("*", "MeshInstance3D", true, false):
			var local := Transform3D.IDENTITY
			var up: Node = mesh
			while up != piece:
				local = up.transform * local
				up = up.get_parent()
			var b: AABB = local * mesh.get_aabb()
			box = b if first else box.merge(b)
			first = false
	if box.size.length() > 0.0:
		var k: float = TALL * 1.3 / maxf(box.size.x, maxf(box.size.y, box.size.z))
		holder.scale = Vector3.ONE * k
		holder.position = -box.get_center() * k
	creature.rotation = Vector3(PI / 2.0, 0, 0)


## An egg, a little fuller below than above.
func _surface(u: float, v: float, out: float) -> Vector3:
	var y := cos(v * PI)  # 1 at the top
	var r := sin(v * PI) * (1.0 - 0.14 * y)
	return Vector3(cos(u) * r * (WIDE + out), y * (TALL + out), sin(u) * r * (WIDE + out))


func _shell() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 56
	var down := 40
	for j in down + 1:
		for i in around + 1:
			var p := _surface(TAU * i / around, float(j) / down, 0.0)
			tool.set_normal((p / Vector3(WIDE * WIDE, TALL * TALL, WIDE * WIDE)).normalized())
			tool.add_vertex(p)
	for j in down:
		for i in around:
			var a := j * (around + 1) + i
			for index in [a, a + 1, a + around + 1, a + 1, a + around + 2, a + around + 1]:
				tool.add_index(index)
	var egg := tool.commit()
	var shader := Shader.new()
	shader.code = SHELL
	for side in [-1.0, 1.0]:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("side", side)
		var node := MeshInstance3D.new()
		node.mesh = egg
		node.material_override = mat
		world.add_child(node)
		halves.append([node, side])


## Every thread in one mesh. They are laid from the feet upward, in the order given in UV2.x.
func _strands() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for s in STRANDS:
		var order := float(s) / STRANDS
		var mid := clampf(lerpf(0.97, 0.03, order) + rng.randf_range(-0.14, 0.14), 0.02, 0.98)
		var start := rng.randf() * TAU
		var sweep := rng.randf_range(2.2, 5.5) * (1.0 if s % 2 else -1.0)
		var tilt := rng.randf_range(-0.22, 0.22)
		var out := rng.randf_range(0.0, 0.09)
		var thick := rng.randf_range(0.007, 0.02) * (2.2 if s % 17 == 0 else 1.0)
		var own := rng.randf()
		var steps := 22
		var pts: Array = []
		for k in steps + 1:
			var f := float(k) / steps
			var v := clampf(mid + tilt * (f - 0.5) * 1.6 + 0.03 * sin(f * 9.0 + own * 20.0), 0.01, 0.99)
			pts.append(_surface(start + sweep * f, v, out + 0.02))
		count = _ribbon(tool, pts, thick, order * 0.9, 0.1, own, count)
	# Guy threads holding it between roof and floor.
	for s in 14:
		var top := s % 2 == 0
		var from := _surface(rng.randf() * TAU, rng.randf_range(0.04, 0.2) if top else rng.randf_range(0.8, 0.96), 0.0)
		var to := Vector3(from.x * rng.randf_range(1.6, 4.0), 5.0 if top else -4.2, from.z - rng.randf_range(0.0, 2.0))
		var pts: Array = []
		for k in 9:
			pts.append(from.lerp(to, k / 8.0) + Vector3(0, -0.2 * sin(k / 8.0 * PI), 0))
		count = _ribbon(tool, pts, 0.008, rng.randf_range(0.2, 0.9), 0.08, rng.randf(), count)
	tool.generate_normals()
	var shader := Shader.new()
	shader.code = SILK
	silk = ShaderMaterial.new()
	silk.shader = shader
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = silk
	node.extra_cull_margin = 6.0
	world.add_child(node)


## A flat thread along `pts`, three corners round so that it shows from every side.
func _ribbon(tool: SurfaceTool, pts: Array, thick: float, born: float, takes: float, own: float, count: int) -> int:
	var sides := 3
	for k in pts.size():
		var along: Vector3 = (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized()
		var a := along.cross(Vector3(0.0, 0.0, 1.0) if absf(along.z) < 0.9 else Vector3.UP).normalized()
		var b := along.cross(a)
		var f := float(k) / (pts.size() - 1)
		for i in sides:
			var turn := TAU * i / sides
			tool.set_uv(Vector2(f, 0))
			tool.set_uv2(Vector2(born + takes * f, own))
			tool.add_vertex(pts[k] + (a * cos(turn) + b * sin(turn)) * thick * (0.4 + 0.6 * sin(clampf(f, 0.04, 0.96) * PI)))
	for k in pts.size() - 1:
		for i in sides:
			var p := count + k * sides + i
			var q := count + k * sides + (i + 1) % sides
			for index in [p, q, p + sides, q, q + sides, p + sides]:
				tool.add_index(index)
	return count + pts.size() * sides


func _motes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 6
	ball.rings = 3
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	mat.emission = Color("ffe2a0")
	mat.emission_energy_multiplier = 2.5
	for i in 70:
		var node := MeshInstance3D.new()
		node.mesh = ball
		node.material_override = mat
		node.scale = Vector3.ONE * rng.randf_range(0.008, 0.028)
		world.add_child(node)
		motes.append([node, rng.randf() * TAU, rng.randf_range(1.5, 3.6), rng.randf(), rng.randf_range(0.3, 1.0)])


func _process(delta: float) -> void:
	_step(delta)


func _step(delta: float) -> void:
	clock += delta
	beat_at += delta * lerpf(1.0, 2.6, eager)
	# Two knocks and a rest, as a heart does.
	var lap := fposmod(beat_at * 0.85, 1.0)
	var beat := (exp(-pow((lap - 0.1) * 16.0, 2.0)) + 0.6 * exp(-pow((lap - 0.32) * 16.0, 2.0))) * smoothstep(0.7, 1.0, wrap)
	var gone := smoothstep(0.25, 1.0, burst)
	silk.set_shader_parameter("wrap", wrap * 1.02)
	silk.set_shader_parameter("loose", gone)
	silk.set_shader_parameter("beat", beat)
	silk.set_shader_parameter("glow", tint)
	backdrop.set_shader_parameter("glow", tint)
	backdrop.set_shader_parameter("beat", beat)
	for half in halves:
		var node: MeshInstance3D = half[0]
		var side: float = half[1]
		node.scale = Vector3.ONE * (1.0 + 0.035 * beat + 0.015 * sin(clock * 1.7))
		node.position = Vector3(side * gone * gone * 3.4, -gone * gone * 1.2, 0)
		node.rotation.z = -side * gone * 1.1
		node.visible = gone < 0.98
		var mat: ShaderMaterial = node.material_override
		mat.set_shader_parameter("wrap", wrap)
		mat.set_shader_parameter("open", smoothstep(0.0, 0.25, burst))
		mat.set_shader_parameter("beat", beat)
		mat.set_shader_parameter("glow", tint)
	# Stirring inside; then it comes forward, stretching.
	var still := 1.0 - burst
	creature.rotation = Vector3(PI / 2.0, sin(clock * 2.3) * 0.07 * still, sin(clock * 3.1) * 0.05 * still + beat * 0.05)
	creature.position = Vector3(0, sin(clock * 1.4) * 0.05, gone * 0.7)
	creature.scale = Vector3.ONE * (lerpf(1.0, 0.86, wrap * still) + gone * 0.1 * sin(minf(gone * PI, PI)))
	lamp.light_color = tint.lightened(0.4)
	lamp.light_energy = 0.4 + beat * 1.6 + smoothstep(0.0, 0.3, burst) * (1.0 - burst) * 7.0
	lamp.position = Vector3(0, 0, lerpf(2.2, 0.0, wrap * still))
	for m in motes:
		var up := fposmod(clock * 0.07 * m[4] + m[3], 1.0)
		var way: float = m[1] + clock * (0.3 + eager) * m[4]
		var far: float = m[2] * lerpf(1.0, 0.62, eager * still) + burst * 2.5
		m[0].position = Vector3(cos(way) * far, lerpf(-2.6, 2.8, up), sin(way) * far * 0.6)
	# Drawn in toward it as it closes. The view sits low, so the cards below are clear of it.
	var close := lerpf(10.4, 9.4, smoothstep(0.0, 1.0, wrap)) - 0.4 * eager + gone * 0.8
	cam.position = Vector3(sin(clock * 0.23) * 0.35, -0.55, close)
	cam.look_at_from_position(cam.position, Vector3(0, -0.62, 0))
