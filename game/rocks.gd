extends RefCounted
## Stone for the 3D rocks: grain and weathering laid on in the world, so it stays sharp up close,
## moss on what faces the sky and shade where the rock meets the ground. It replaces the models' own
## small pictures, whose outlines and moss were painted on.

const CODE := """
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D own : source_color, filter_linear_mipmap;   // the model's picture, only for broad shade
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D growth : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 stone : source_color;
uniform vec3 moss : source_color;
uniform float mossy = 0.0;
uniform float low = -1.0;
uniform float high = 1.0;
varying vec3 at;
varying vec3 facing;
varying float up;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	up = clamp((VERTEX.y - low) / max(high - low, 0.001), 0.0, 1.0);
}
float around(sampler2D map, vec3 p, vec3 share) {
	return texture(map, p.zy).r * share.x + texture(map, p.xz).r * share.y + texture(map, p.xy).r * share.z;
}
// Soft blotches, sized in metres.
float spot(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = vec4(0.0, 1.0, 57.0, 58.0) + dot(i, vec3(1.0, 57.0, 113.0));
	vec4 a = fract(sin(h) * 43758.5453);
	vec4 b = fract(sin(h + 113.0) * 43758.5453);
	vec2 x = mix(mix(a.xz, a.yw, f.x), mix(b.xz, b.yw, f.x), f.z);
	return mix(x.x, x.y, f.y);
}
void fragment() {
	vec3 share = pow(abs(facing), vec3(4.0));
	share /= share.x + share.y + share.z;
	float broad = (spot(at * 1.9) * 0.65 + spot(at * 4.7) * 0.35) - 0.5;
	float fine = around(grain, at / 2.8, share) - 0.5;
	float spots = (spot(at * 3.1 + vec3(7.0)) - 0.5) * 0.7 + (around(growth, at / 2.3, share) - 0.5) * 0.5;
	// Old bedding lines, bent by the grain so that no two run straight.
	float band = sin(at.y * 11.0 + broad * 9.0 + at.x * 1.3);
	float shape = dot(textureLod(own, UV, 3.0).rgb, vec3(0.33));
	vec3 col = stone * (1.0 + broad * 0.75 + fine * 0.5 + band * 0.09) * mix(0.82, 1.18, smoothstep(0.02, 0.45, shape));
	col *= mix(vec3(1.0), vec3(1.14, 1.02, 0.85), clamp(spots * 2.4, 0.0, 1.0));  // warm lichen staining
	col = mix(col, col * 1.45 + 0.02, smoothstep(0.2, 0.34, spots + fine * 0.4));  // pale lichen
	// Cracks where the grain crosses its middle, only here and there.
	float cross_at = spot(at * 2.3 + vec3(3.0)) - 0.5 + fine * 0.12;
	float crack = smoothstep(0.022, 0.0, abs(cross_at)) * smoothstep(-0.02, 0.2, spots);
	col *= 1.0 - crack * 0.55;
	float green = mossy * smoothstep(0.5, 0.78, facing.y * 0.62 + spots * 2.2 + broad * 0.9);
	green = max(green, mossy * smoothstep(0.3, 0.05, up + spots * 0.5));
	col = mix(col, moss * (1.0 + spots * 1.1 + fine * 0.8), green);
	col *= mix(0.42, 1.0, smoothstep(0.0, 0.34, up));
	ALBEDO = col;
	ROUGHNESS = 1.0;
	// The grain stands out from the surface.
	float height = (broad * 0.07 + fine * 0.022 - crack * 0.018) + green * spots * 0.05;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(height) * r1 + dFdy(height) * r2));
}
"""

## Stone colour and how much moss, by the kind of country.
const LOOKS := {"meadow": [Color("5a574e"), 1.0], "grove": [Color("524f48"), 1.0], "lava": [Color("4b4040"), 0.0],
	"earth": [Color("8a7058"), 0.15], "sky": [Color("a9acb4"), 0.25], "trap": [Color("767a82"), 0.0]}
const MOSS := Color("4c6426")

static var shader: Shader


static func clothe(node: Node, theme: String, tone := Color.WHITE) -> void:
	if shader == null:
		shader = Shader.new()
		shader.code = CODE
	var look: Array = LOOKS.get(theme, LOOKS.meadow)
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = mesh.mesh.get_aabb()
		for i in mesh.mesh.get_surface_count():
			var was = mesh.get_active_material(i)
			var mat := ShaderMaterial.new()
			mat.shader = shader
			if was is StandardMaterial3D:
				mat.set_shader_parameter("own", was.albedo_texture)
			mat.set_shader_parameter("grain", load("res://art3d/grain_stone.png"))
			mat.set_shader_parameter("growth", load("res://art3d/grain_moss.png"))
			mat.set_shader_parameter("stone", look[0])
			mat.set_shader_parameter("moss", MOSS * tone)
			mat.set_shader_parameter("mossy", look[1])
			mat.set_shader_parameter("low", box.position.y)
			mat.set_shader_parameter("high", box.end.y)
			mesh.set_surface_override_material(i, mat)
