extends RefCounted
## The meadow's grass: tufts of curved leaves that take their colour from the ground they stand on,
## a soft shadow where each meets it, and growth in stands with thin and bare places between.
## meadow3d.gd sows it; view3d.gd feeds it the ground painting every frame.

const BLADES := """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D paint : source_color, filter_linear;
uniform vec4 rect;            // where the ground painting lies: x, z, width, depth in metres
uniform float shear = 0.0;    // the overhead view slides things up a hill along the line of sight
uniform float districts = 0.0;
uniform vec3 tint_a; uniform vec3 tint_b; uniform vec3 tint_c; uniform vec3 tint_d;
uniform sampler2D turf : filter_linear_mipmap, repeat_enable;
varying vec3 root;
void vertex() {
	root = MODEL_MATRIX[3].xyz;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Gusts that travel across the field, with a small quiver of each leaf's own.
	float gust = sin(TIME * 1.6 - at.x * 0.55 - at.z * 0.3) * 0.75 + sin(TIME * 3.4 + at.x * 2.3 + at.z * 1.7) * 0.25;
	float lean = gust * 0.11 * VERTEX.y * VERTEX.y;
	VERTEX.x += lean;
	VERTEX.z += lean * 0.5;
}
void fragment() {
	vec2 at = vec2(root.x, root.z - root.y * shear);
	vec2 spot = (at - rect.xy) / rect.zw;
	vec4 ground = texture(paint, spot);
	vec3 soil = (ground.a > 0.5 && spot == clamp(spot, vec2(0.0), vec2(1.0))) ? ground.rgb : vec3(0.19, 0.27, 0.08);
	// The same moss and patch colours the ground itself wears (view3d.gd's GROUND_SHADER).
	float clump = texture(turf, vec2(at.y, -at.x) / 4.1).r - 0.5;
	float patch_at = texture(turf, at / 23.0).r - 0.5;
	soil *= (1.0 + clump * 0.55) * mix(vec3(0.9, 1.0, 1.06), vec3(1.14, 1.03, 0.8), clamp(0.5 + patch_at * 2.6 + clump, 0.0, 1.0));
	if (districts > 0.5) {
		float east = smoothstep(-9.0, 9.0, at.x);
		float north = smoothstep(9.0, -9.0, at.y);
		soil *= mix(mix(tint_a, tint_b, east), mix(tint_c, tint_d, east), north);
	}
	if (UV.y > 1.5) {
		ALBEDO = COLOR.rgb;  // a flower or a seed head keeps its own colour
	} else {
		// The soil's colour at the root, greening and catching the light toward the tip.
		vec3 tip = soil * vec3(1.18, 1.34, 0.85) + vec3(0.008, 0.02, 0.0);
		float rib = 1.0 - clamp(abs(UV.x - 0.5) * 7.0, 0.0, 1.0);
		float edge = smoothstep(0.55, 1.0, abs(UV.x - 0.5) * 2.0);
		ALBEDO = mix(soil * 0.6, tip * COLOR.rgb, smoothstep(0.0, 0.9, UV.y)) * (1.0 + rib * 0.22 - edge * 0.14);
	}
	// Lit much as the ground is, so that no leaf turns black for facing away.
	NORMAL = normalize(mix((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, NORMAL, 0.3));
	BACKLIGHT = vec3(0.07, 0.11, 0.03);
	ROUGHNESS = 1.0;
}
"""

const SHADE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void fragment() {
	ALBEDO = vec3(0.02, 0.035, 0.01);
	ALPHA = 0.68 * smoothstep(1.0, 0.05, length(UV - 0.5) * 2.0);
}
"""

const TALL := 0
const SEEDED := 1
const FLOWERS := 2
const SHORT := 3
const DRY := 4

var material := ShaderMaterial.new()
var shade := ShaderMaterial.new()
var tufts: Array = []  # the meshes, by the kinds above, each one metre tall
var disc: PlaneMesh


func _init() -> void:
	var blades := Shader.new()
	blades.code = BLADES
	material.shader = blades
	material.set_shader_parameter("turf", load("res://art3d/grain_moss.png"))
	var soft := Shader.new()
	soft.code = SHADE
	shade.shader = soft
	disc = PlaneMesh.new()
	disc.size = Vector2.ONE
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	tufts = [_tuft(rng, 13, 5, 0.34, 0), _tuft(rng, 9, 5, 0.3, 4), _tuft(rng, 8, 5, 0.3, 3, Color("ff9ec4")),
		_tuft(rng, 7, 2, 0.75, 0), _tuft(rng, 9, 4, 0.42, 0, Color.WHITE, Color(1.9, 1.15, 0.75))]


## One clump: `count` leaves round a centre, and `heads` stems with a seed head or a flower.
func _tuft(rng: RandomNumberGenerator, count: int, rows: int, spread: float, heads: int, head := Color("cdb46a"), leaf := Color.WHITE) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var yaw := i * 2.399 + rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(yaw), 0, sin(yaw))
		var side := Vector3(-out.z, 0, out.x)
		var from := out * spread * 0.45 * sqrt((i + 0.5) / count)
		var high := rng.randf_range(0.5, 1.0)
		var bend := rng.randf_range(0.18, 0.75)
		var wide := rng.randf_range(0.04, 0.07)
		var tint := leaf * rng.randf_range(0.85, 1.12)
		var last: Array = []
		for r in rows + 1:
			var t := float(r) / rows
			var w: float = 0.0 if r == rows else wide * sin(PI * (0.2 + 0.8 * t))
			var mid := from + out * bend * t * t * high + Vector3(0, (t - bend * t * t * 0.42) * high, 0)
			var row := [mid - side * w, mid + out * w * 0.45, mid + side * w]
			if r > 0:
				for k in 2:
					for v in [[last, k, t - 1.0 / rows], [row, k, t], [row, k + 1, t], [last, k, t - 1.0 / rows], [row, k + 1, t], [last, k + 1, t - 1.0 / rows]]:
						st.set_color(tint)
						st.set_uv(Vector2(v[1] * 0.5, v[2]))
						st.add_vertex(v[0][v[1]])
			last = row
	for i in heads:
		var yaw := i * 2.1 + 0.7
		var out := Vector3(cos(yaw), 0, sin(yaw))
		var side := Vector3(-out.z, 0, out.x)
		var from := out * spread * 0.15
		var top := from + out * 0.14 + Vector3(0, rng.randf_range(0.85, 1.15), 0)
		for v in [[from - side * 0.008, 0.0], [from + side * 0.008, 0.0], [top, 0.8]]:
			st.set_color(leaf)
			st.set_uv(Vector2(0.5, v[1]))
			st.add_vertex(v[0])
		# The head: two crossed diamonds.
		var up := Vector3(0, 0.075, 0)
		for across in [side * 0.045, out * 0.045]:
			for v in [top - up, top + across, top + up, top - up, top + up, top - across]:
				st.set_color(head)
				st.set_uv(Vector2(0.5, 2.0))
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## The ground painting and district colours, so that each root matches what it grows from.
func follow(ground: ShaderMaterial, shear: float) -> void:
	for name in ["paint", "rect", "districts", "tint_a", "tint_b", "tint_c", "tint_d"]:
		var value = ground.get_shader_parameter(name)
		if value != null:
			material.set_shader_parameter(name, value)
	material.set_shader_parameter("shear", shear)
