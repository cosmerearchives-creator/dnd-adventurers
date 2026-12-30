extends ColorRect
## The Great Wilds' sky over the screen, under the HUD: evening colour, night, mist and rain. One quad
## and one shader, so it costs the same however hard it rains, and it works in every view.

const Weather = preload("res://weather.gd")

const CODE := """
shader_type canvas_item;
uniform vec4 glow = vec4(0.0);
uniform float dark = 0.0;
uniform float mist = 0.0;
uniform float rain = 0.0;
uniform float slant = 0.0;
uniform float blow = 0.0;
uniform vec2 way = vec2(1.0, 0.0);
uniform vec2 screen = vec2(1280.0, 720.0);

vec4 over(vec4 under, vec3 colour, float amount) {
	float a = amount + under.a * (1.0 - amount);
	return vec4(mix(under.rgb, colour, amount / max(a, 0.001)), a);
}

void fragment() {
	vec2 px = UV * screen;
	float away = smoothstep(0.15, 0.8, length(px - screen * 0.5) / screen.y);
	vec4 out_colour = vec4(glow.rgb, glow.a);
	// Night closes in further from you, never so far that a fight is lost in it.
	out_colour = over(out_colour, vec3(0.02, 0.03, 0.11), dark * (0.1 + 0.34 * away));
	out_colour = over(out_colour, vec3(0.74, 0.8, 0.85), mist * (0.1 + 0.42 * away));
	if (rain > 0.0) {
		out_colour = over(out_colour, vec3(0.1, 0.15, 0.25), rain * 0.14);
		vec2 q = vec2(px.x - px.y * slant, px.y - TIME * 1100.0) / vec2(24.0, 150.0);
		vec2 cell = floor(q);
		vec2 f = fract(q);
		float h = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		float line = step(0.64, h) * step(abs(f.x - 0.2 - 0.6 * fract(h * 7.0)), 0.05) * smoothstep(0.0, 0.5, f.y) * step(f.y, 0.55);
		out_colour = over(out_colour, vec3(0.8, 0.9, 1.0), rain * line * 0.45);
	}
	if (blow > 0.0) {
		// Streaks of blown pollen, running the way the wind does.
		vec2 r = vec2(dot(px, way) - TIME * 620.0, dot(px, vec2(-way.y, way.x)));
		r.y += 7.0 * sin(r.x * 0.014);
		vec2 q = r / vec2(330.0, 46.0);
		vec2 cell = floor(q);
		vec2 f = fract(q);
		float h = fract(sin(dot(cell, vec2(41.3, 17.9))) * 43758.5453);
		float line = step(0.72, h) * step(abs(f.y - 0.5), 0.035) * smoothstep(0.1, 0.55, f.x) * (1.0 - smoothstep(0.55, 0.9, f.x));
		out_colour = over(out_colour, vec3(1.0, 0.98, 0.86), blow * line * 0.55);
	}
	COLOR = out_colour;
}
"""

var arena = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = CODE
	material = ShaderMaterial.new()
	material.shader = shader


func _process(_delta: float) -> void:
	var sky = arena.sky
	visible = sky != null and sky.surface
	if not visible:
		return
	var now: float = sky.clock(arena)
	var rosy: float = Weather.rosy(now)
	material.set_shader_parameter("screen", size)
	material.set_shader_parameter("glow", Color(1.0, 0.5, 0.25, 0.17 * rosy))
	material.set_shader_parameter("dark", Weather.darkness(now))
	material.set_shader_parameter("mist", sky.of("mist"))
	material.set_shader_parameter("rain", sky.of("rain"))
	# In the close views the top of the screen is the way you face.
	var blowing: Vector2 = sky.wind(arena)
	if arena.camera_mode() != 0:
		blowing = blowing.rotated(-arena.watched().facing.angle() - PI / 2.0)
	material.set_shader_parameter("slant", clampf(blowing.x / 200.0, -0.4, 0.4) + 0.12)
	material.set_shader_parameter("way", blowing.normalized() if blowing != Vector2.ZERO else Vector2.RIGHT)
	material.set_shader_parameter("blow", sky.of("wind") * (1.0 if sky.gusting(arena) else 0.6))
