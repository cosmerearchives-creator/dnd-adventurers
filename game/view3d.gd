extends Node3D
## The game drawn in 3D, seen from above with a slight tilt. The tilt is chosen so that squashing the 2D
## view by `SQUASH` puts every flat effect (shots, rings, bars) exactly over its place on the 3D ground.
##
## Every map is covered: the arena's own floor drawing is painted onto the 3D ground (`paint`), so lava,
## wind, webs and hazards sit where the rules say. What stands up from the ground is real 3D: rocks,
## walls, high ground, tall grass, boulders and pylons, and the bugs.

const Art = preload("res://art.gd")
const Bugs = preload("res://bugs.gd")
const Data = preload("res://data.gd")
const Works = preload("res://works.gd")
const Shore = preload("res://shore.gd")
const World = preload("res://world.gd")
const Brain = preload("res://brain.gd")
const ModelSkin = preload("res://modelskin.gd")
const Charge = preload("res://charge.gd")
const Cinders = preload("res://cinders.gd")
const Terrain = preload("res://terrain.gd")
const Rig = preload("res://rig.gd")
const Rocks = preload("res://rocks.gd")
const Landmarks = preload("res://landmarks3d.gd")
const Meadow = preload("res://meadow3d.gd")
var meadow: RefCounted
const Under3D = preload("res://under3d.gd")
var under: RefCounted
var sun: DirectionalLight3D
const Ground = preload("res://ground.gd")
const Wells = preload("res://wells3d.gd")
const Scenery = preload("res://scenery3d.gd")

const PITCH := 60.0      # degrees down from level
const SQUASH := 0.8660254  # sin(PITCH)
const S := 0.02          # metres to a map unit
const BUG := Art.BUG_SIZE * S  # metres to a model unit: the same size as the sprites
const ENEMIES := ["imp", "spitter", "brute", "warden"]
const LEVEL := 0.42      # metres for each level of high ground
const DEEP := 2.6        # how far below the ground the scenery beyond it lies
const MARGIN := 48.0     # map units painted past the edge of the view

const GROUND_SHADER := """
shader_type spatial;
render_mode cull_back, specular_disabled;
uniform sampler2D paint : source_color, filter_linear;
uniform vec4 rect;      // where the painting lies: x, z, width, depth in metres
uniform float shade = 0.94;
uniform float cut = 1.0;  // leave holes where nothing is painted
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float grain = 0.0;  // ground painted in flat colour gets its relief here
// Depth without bumps: the floor stays flat, but cracks look sunk into it. `deep` is how far down
// each spot of the ground picture lies (white is the top).
uniform sampler2D deep : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float sunk = 0.0;    // metres the deepest crack seems to go; 0 is off
uniform float deep_tile = 7.68;
uniform float dark = 0.5;    // how much darker the lowest spot is
uniform sampler2D fine : filter_linear_mipmap_anisotropic, repeat_enable;  // grain for close up; grey is none
// Where the floor is left open, for pits, pools and whirlpools (wells3d.gd).
uniform int rounds = 0;
uniform vec4 round_line[32];
uniform float round_wide[32];
uniform int squares = 0;
uniform vec4 square[16];
uniform sampler2D hills : filter_linear, repeat_disable;
uniform bool meadow = false;
uniform float contour = 0.0;  // the test ground: grassed, with a line at every step of height
uniform float shear = 0.0;
uniform float districts = 0.0;  // the First Meadow colours its ground by district
uniform sampler2D turf : filter_linear_mipmap_anisotropic, repeat_enable;  // moss and grit on meadow ground
uniform vec3 tint_a; uniform vec3 tint_b; uniform vec3 tint_c; uniform vec3 tint_d;
varying float hillside;
float hill(vec2 p) {
	return textureLod(hills, p / (0.4 * vec2(textureSize(hills, 0))) + vec2(0.5), 0.0).r;
}
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	hillside = 1.0;
	if (meadow) {
		float h = hill(world.xz);
		vec2 slope = vec2(hill(world.xz+vec2(0.4,0.0)),hill(world.xz+vec2(0.0,0.4))) - h;
		hillside = clamp(1.0 + dot(slope,vec2(1.7,2.4)) + 0.09*h,0.58,1.32);
		VERTEX.y += h;
		// Move uphill vertices along the overhead sightline so rings stay registered.
		VERTEX.z += h * shear / rect.w;
	}
}
void fragment() {
	vec2 at = world.xz;
	float relief = 1.0;
	if (sunk > 0.0) {
		vec2 dx = dFdx(world.xz) / deep_tile;
		vec2 dy = dFdy(world.xz) / deep_tile;
		// Follow the eye down into the floor until it meets the ground of the picture.
		vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec2 step_to = -eye.xz / max(eye.y, 0.22) * sunk / 20.0;
		float down = 0.0;
		float floor_at = 1.0 - textureGrad(deep, at / deep_tile, dx, dy).r;
		float before = floor_at;
		for (int i = 0; i < 20 && down < floor_at; i++) {
			at += step_to;
			down += 0.05;
			before = floor_at - (down - 0.05);
			floor_at = 1.0 - textureGrad(deep, at / deep_tile, dx, dy).r;
		}
		float after = floor_at - down;
		at -= step_to * clamp(after / min(after - before, -0.0001), 0.0, 1.0);
		float here = textureGrad(deep, at / deep_tile, dx, dy).r;
		// Darker down in the cracks, and in the shade of whatever stands between it and the light.
		float shadow = 0.0;
		for (int j = 1; j <= 6; j++) {
			float there = textureGrad(deep, (at + vec2(-0.68, -0.73) * sunk * 0.5 * float(j)) / deep_tile, dx, dy).r;
			shadow = max(shadow, there - here - 0.09 * float(j));
		}
		relief = mix(1.0 - dark, 1.0 + dark * 0.16, smoothstep(0.05, 0.75, here)) * (1.0 - clamp(shadow * 1.6, 0.0, 0.45));
		// Two sizes of grain, one turned, so that the repeat does not show.
		float near_grain = texture(fine, at / 1.3).r - 0.5;
		float wide_grain = texture(fine, vec2(at.y, -at.x) / 3.7).r - 0.5;
		relief *= 1.0 + near_grain * 0.85 + wide_grain * 0.35;
	}
	vec2 spot = (at - rect.xy) / rect.zw;
	vec4 c = texture(paint, spot);
	if (sunk > 0.0) {
		// Crisper edges where the picture is stretched.
		vec2 px = 1.0 / vec2(textureSize(paint, 0));
		vec3 around = (texture(paint, spot + vec2(px.x, 0)).rgb + texture(paint, spot - vec2(px.x, 0)).rgb
			+ texture(paint, spot + vec2(0, px.y)).rgb + texture(paint, spot - vec2(0, px.y)).rgb) * 0.25;
		c.rgb = clamp(c.rgb + (c.rgb - around) * 0.55, 0.0, 1.0);
	}
	// What is off the platform is judged where the floor is, not down in a crack.
	c.a = texture(paint, (world.xz - rect.xy) / rect.zw).a;
	if (c.a < 0.5 && cut > 0.5) {
		discard;
	}
	for (int i = 0; i < squares; i++) {
		if (world.x > square[i].x && world.z > square[i].y && world.x < square[i].z && world.z < square[i].w) {
			discard;
		}
	}
	for (int i = 0; i < rounds; i++) {
		vec2 a = round_line[i].xy;
		vec2 along = round_line[i].zw - a;
		float t = clamp(dot(world.xz - a, along) / max(dot(along, along), 0.0001), 0.0, 1.0);
		if (distance(world.xz, a + along * t) < round_wide[i]) {
			discard;
		}
	}
	float lumps = dot(texture(detail, world.xz / 7.7).rgb, vec3(0.33));
	ALBEDO = c.rgb * shade * relief * hillside * mix(1.0, lumps * 2.9, grain);
	if (grain > 0.0) {
		NORMAL_MAP = texture(bumps, world.xz / 7.7).rgb;
		NORMAL_MAP_DEPTH = grain * 1.6;
	}
	ROUGHNESS = 1.0;
	if (meadow) {
		// Moss at two sizes (one turned, to hide the repeat), and broad warm and cool patches.
		float tuft = texture(turf, world.xz / 1.25).r - 0.5;
		float clump = texture(turf, vec2(world.z, -world.x) / 4.1).r - 0.5;
		float patch_at = texture(turf, world.xz / 23.0).r - 0.5;
		ALBEDO *= 1.0 + tuft * 0.9 + clump * 0.55;
		ALBEDO *= mix(vec3(0.9, 1.0, 1.06), vec3(1.14, 1.03, 0.8), clamp(0.5 + patch_at * 2.6 + clump, 0.0, 1.0));
	}
	if (contour > 0.5) {
		float high = hill(world.xz);
		ALBEDO *= vec3(0.78, 1.08, 0.62);
		float to_line = abs(fract(high / 0.25 + 0.5) - 0.5) * 0.25;
		float line = (1.0 - smoothstep(0.0, max(fwidth(high) * 1.6, 0.0001), to_line)) * step(0.12, abs(high));
		ALBEDO = mix(ALBEDO, high > 0.0 ? vec3(0.95, 0.9, 0.55) : vec3(0.45, 0.75, 0.95), line * 0.7);
	}
	if (districts > 0.5) {
		float east = smoothstep(-9.0, 9.0, world.x);
		float north = smoothstep(9.0, -9.0, world.z);
		ALBEDO *= mix(mix(tint_a, tint_b, east), mix(tint_c, tint_d, east), north);
	}
}
"""

# Standing rainwater: level, so the ground itself draws its shore, with a ring for each drop that lands.
const WATER_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, specular_schlick_ggx;
uniform float held = 1.0;   // 0 dry, 1 full
uniform float rain = 0.0;
uniform float seed = 0.0;
uniform vec3 tint : source_color = vec3(0.0);
varying vec3 world;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// Rings from one layer of drops: a drop to each square, at a fresh place every time round.
vec3 drops(vec2 p, float size, float pace) {
	vec2 cell = floor(p / size);
	vec3 sum = vec3(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			float t = TIME * pace + hash(c);
			float lap = floor(t);
			float age = t - lap;
			vec2 at = (c + 0.2 + 0.6 * vec2(hash(c + lap * 1.37), hash(c.yx + lap * 2.11))) * size;
			vec2 d = p - at;
			float far = length(d);
			float edge = far - age * size * 0.75;
			float ring = sin(edge * 90.0) * exp(-edge * edge * 900.0) * (1.0 - age) * (1.0 - age);
			sum += vec3(d / max(far, 0.001) * ring, abs(ring));
		}
	}
	return sum;
}
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = world.xz;
	float out_from = length(UV - 0.5) * 2.0;
	float shore = 0.82 + (noise(p * 1.9 + seed) - 0.5) * 0.34 + (noise(p * 6.0 + seed) - 0.5) * 0.1;
	float edge = shore * (0.55 + 0.45 * held) - out_from;
	if (edge < 0.0) {
		discard;
	}
	// A slow swell, and the rain on top of it.
	vec2 slope = vec2(noise(p * 2.3 + TIME * 0.35) - noise(p * 2.3 + vec2(0.35, 0.0) + TIME * 0.35),
		noise(p * 2.3 - TIME * 0.28) - noise(p * 2.3 + vec2(0.0, 0.35) - TIME * 0.28)) * 0.22;
	vec3 wet = vec3(0.0);
	if (rain > 0.0) {
		wet = drops(p, 0.42, 1.25) + drops(p + vec2(3.17, 1.73), 0.31, 1.7) * 0.7;
		slope += wet.xy * rain * 0.9;
	}
	vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	float glance = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float deep = smoothstep(0.0, 0.45, edge);
	// Cloud light lying on the surface, broken up by the swell.
	float cloud = smoothstep(0.45, 0.8, noise((p + slope * 6.0) * 0.85 + vec2(TIME * 0.06, 0.0)));
	vec3 water = mix(vec3(0.16, 0.25, 0.2), vec3(0.07, 0.19, 0.25), deep);
	water = mix(water, vec3(0.55, 0.68, 0.76), clamp(glance * 0.75 + cloud * 0.28, 0.0, 0.85));
	float lip = 1.0 - smoothstep(0.0, 0.07, edge);
	ALBEDO = water + vec3(0.35, 0.42, 0.45) * (wet.z * rain * 0.9 + lip * 0.35);
	EMISSION = tint * (0.8 + 0.2 * sin(TIME * 1.6));
	ROUGHNESS = 0.08;
	METALLIC = 0.0;
	ALPHA = clamp(mix(0.55, 0.86, deep) + glance * 0.2 + wet.z * rain * 0.4, 0.0, 0.95) * held * smoothstep(0.0, 0.025, edge);
}
"""

var puddles := {}  # zone key: its water
var springs := {}  # place: a healing spring's water and what stands round it
var shrines := {}  # spot id: the Shrine of Metamorphosis
var water: Shader
var rng := RandomNumberGenerator.new()
var lumps := FastNoiseLite.new()
var arena
var map                  # the map the scenery was built for
var area := ""
var cam: Camera3D
var paint: SubViewport   # the ground, painted by the arena's own floor drawing
var behind: SubViewport  # what lies beyond the platform
var ground_mat: ShaderMaterial
var behind_mat: ShaderMaterial
var top_mat: ShaderMaterial
var floor_plane: MeshInstance3D
var behind_plane: MeshInstance3D
var scenery: Node3D      # rebuilt with each map
var skirt: Node3D        # the platform's sides, which shrink with it
var built_radius := 0.0
var shapes: Array = []
var things := {}         # a map feature's name -> its node
var falling := {}        # where a stone is falling -> its node
var bugs := {}           # actor -> {node, key, legs, wings, claws, flash}
var models := {}
var flash_mat: StandardMaterial3D
var meshes := {}         # shared meshes for scenery
var paint_rect := Rect2()   # what each painting covers, in map units
var behind_rect := Rect2()
var clams: Array = []
var linked := {}          # the links of this area that stand
const RISE := 0.42         # as high as high ground stands
var blocks := {}          # feature index -> a slab of rising ground, or the rim of an opening pit
var runners: Array = []   # the stampede's beetles
var shells := {}          # shed shells lying about
var drops := {}           # heaps of parts to pick up
var shell_mat: StandardMaterial3D
var mossed := {}          # "model theme" -> materials with the moss in the theme's colour
var dim_mat: StandardMaterial3D
var stamped := {}         # "key colour" -> [MultiMeshInstance3D] where the flat game would stamp sprites
var sprites := {}         # key -> {"scene", "low", "mats"}
var husk: Node3D
var ground_eye: Array = []  # [spot, heading]: a look from a bug's height, to judge the stages (--groundshots)
var stage: Node3D          # surroundings and stage objects (scenery3d.gd)
var wells: Node3D         # pits, pools, whirlpools and webs


func setup(the_arena) -> void:
	arena = the_arena
	process_priority = 100  # after the arena has moved everything
	lumps.frequency = 0.35
	lumps.fractal_octaves = 3
	flash_mat = StandardMaterial3D.new()
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_mat.albedo_color = Color(1, 1, 1, 0.55)
	_sky()
	paint = _painter()
	behind = _painter()
	ground_mat = _projection(paint, 0.95, 1.0)
	top_mat = _projection(paint, 1.08, 0.0)
	behind_mat = _projection(behind, 0.9, 0.0)
	dim_mat = StandardMaterial3D.new()
	dim_mat.albedo_color = Color(0.1, 0.1, 0.12, 0.55)
	dim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ground_mat.set_shader_parameter("detail", load("res://models/albedo_ground_grove.png"))
	ground_mat.set_shader_parameter("bumps", load("res://models/normal_ground_grove.png"))
	ground_mat.set_shader_parameter("turf", load("res://art3d/grain_moss.png"))
	floor_plane = _plane(ground_mat, 0.0)
	behind_plane = _plane(behind_mat, -DEEP)
	wells = Wells.new()
	add_child(wells)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.far = 200.0
	add_child(cam)
	cam.current = true


func _painter() -> SubViewport:
	var v := SubViewport.new()
	v.transparent_bg = true
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(v)
	return v


func _projection(from: SubViewport, shade: float, cut: float) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = GROUND_SHADER
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("paint", from.get_texture())
	m.set_shader_parameter("shade", shade)
	m.set_shader_parameter("cut", cut)
	return m


func _plane(mat: Material, height: float) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position.y = height
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _process(_delta: float) -> void:
	if arena.cam != null and arena.map != null and arena.me != null:
		follow(arena.cam, get_viewport().get_visible_rect().size)
		arena.floor_layer.queue_redraw()


var looks := -1  # Game.look_rev as last applied
var plants := -1.0
var reach_t := 0


## Puts the graphics settings into effect, and keeps far loose scenery out of the close views.
func _quality(mode: int) -> void:
	var g: Dictionary = Game.graphics()
	if looks != Game.look_rev:
		looks = Game.look_rev
		get_viewport().msaa_3d = Viewport.MSAA_2X if g.msaa else Viewport.MSAA_DISABLED
		get_viewport().mesh_lod_threshold = g.lod
		var sowing: float = Game.plant_share() + 10.0 * Game.choice("quality")  # grass follows both
		if plants != sowing:
			if plants >= 0.0:
				_build()  # sown again
			plants = sowing
		reach_t = 0
		flash_mat.albedo_color.a = 0.55 if Game.choice("flashes") == 0 else 0.15
		_sync_depth()
	if sun:
		sun.shadow_enabled = g.shadows
	reach_t -= 1
	if reach_t > 0 or scenery == null:
		return
	reach_t = 30
	var reach: float = g.reach if mode != 0 else 0.0
	for node in scenery.find_children("*", "MeshInstance3D", true, false):
		var size: Vector3 = node.get_aabb().size * node.global_transform.basis.get_scale()
		# Spires, walls and the far ground are what you steer by: they stay.
		node.visibility_range_end = 0.0 if size.length() > 5.0 else reach


## Matches the 3D camera and the paintings to the 2D camera, and moves everything that moves.
func follow(eye: Camera2D, view: Vector2) -> void:
	if arena.map != map or arena.area != area:
		_build()
	var mode: int = arena.camera_mode()
	_quality(mode)
	if close_view != (mode != 0):
		close_view = mode != 0
		arena.self_modulate.a = 0.0 if close_view else 1.0
		arena.cover_layer.visible = not close_view
		cam.environment = bloom_env if close_view else null
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.zoom.y = eye.zoom.x * SQUASH
	var zoom: float = eye.zoom.x
	var centre := eye.get_screen_center_position()
	var seen_by = arena.watched()
	if close_view:
		centre = seen_by.pos
	var at := centre * S
	var look := Vector3(at.x, 0, at.y)
	var back := Vector3(0, sin(deg_to_rad(PITCH)), cos(deg_to_rad(PITCH)))
	cam.size = view.y / zoom * S
	cam.look_at_from_position(look + back * 40.0, look)

	var seen := Vector2(view.x / zoom, view.y / (zoom * SQUASH)) + Vector2.ONE * MARGIN * 2.0
	paint_rect = Rect2(centre - seen / 2.0, seen)
	if not ground_eye.is_empty():
		paint_rect = Rect2(-750, -480, 1500, 960)  # the whole stage, not just what the game's camera sees
		zoom = 1.35
	if meadow or map.hills:
		ground_mat.set_shader_parameter("shear", 0.0 if close_view else Meadow.SHEAR)
	if meadow:
		meadow.follow(self, close_view)
		if meadow.wild:
			meadow.wild.air(centre, bloom_env)
		elif close_view:
			bloom_env.background_color = Color("aedbe1")
			bloom_env.fog_light_color = Color("aedbe1")
	elif close_view:
		var air := _air()
		bloom_env.background_color = air
		bloom_env.fog_light_color = air
	_weather()
	_sync_puddles()
	_sync_landmarks()
	if close_view:
		paint_rect = Rect2(centre - Vector2(1200, 1200), Vector2(2400, 2400))
		zoom = 0.75 * float(Game.graphics().paint)
		_follow_bug(mode)
	if close_view and meadow:
		meadow.horizon.set_shader_parameter("center", centre * S)
	if under:
		under.follow(centre, close_view)
	_frame(paint, floor_plane, ground_mat, paint_rect, zoom)
	top_mat.set_shader_parameter("rect", ground_mat.get_shader_parameter("rect"))
	# The lower plane is seen lower on the screen than the ground, so it is centred further back.
	var drop: float = DEEP / S / tan(deg_to_rad(PITCH))
	var wide := seen + Vector2(160, 160)
	behind_plane.visible = not arena.adventure
	if not arena.adventure:
		behind_rect = Rect2(centre - Vector2(0, drop) - wide / 2.0, wide)
		if not ground_eye.is_empty() or close_view:  # seen from the floor, the depths stretch all round
			behind_rect = Rect2(-1700, -1300, 3400, 2600)
		_frame(behind, behind_plane, behind_mat, behind_rect, zoom * 0.6)
	if not ground_eye.is_empty():
		_stand(ground_eye[0], ground_eye[1])

	if skirt != null and built_radius > 0.0:
		var k: float = map.radius / built_radius
		skirt.scale = Vector3(k, 1, k)
	if surround != null:
		surround.follow(arena, centre, close_view)
	_sync_things()
	_sync_links()
	_sync_herd()
	_sync_shifts()
	wells.sync(map, ground_mat, paint_rect)
	_sync_depth()
	if stage != null:
		stage.sync(dim_mat)
	_sync_left_behind()
	_sync_clams()
	_sync_husk()
	_sync_bugs()
	_sync_stamps()
	_sync_projectiles()


## Puts the camera where a bug's eyes would be.
func _stand(spot: Vector2, heading: float) -> void:
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 75.0
	cam.near = 0.05
	var from := Vector3(spot.x * S, 0.55, spot.y * S)
	var way := Vector2.from_angle(heading)
	cam.look_at_from_position(from, from + Vector3(way.x, -0.12, way.y))


func _frame(v: SubViewport, plane: MeshInstance3D, mat: ShaderMaterial, rect: Rect2, zoom: float) -> void:
	var size := Vector2i((rect.size * zoom).ceil()).clamp(Vector2i(64, 64), Vector2i(2048, 2048))
	if v.size != size:
		v.size = size
	var k := Vector2(size) / rect.size
	v.canvas_transform = Transform2D(Vector2(k.x, 0), Vector2(0, k.y), -rect.position * k)
	var metres := rect.size * S
	plane.scale = Vector3(metres.x, 1, metres.y)
	var mid := rect.get_center() * S
	plane.position = Vector3(mid.x, plane.position.y, mid.y)
	mat.set_shader_parameter("rect", Vector4(rect.position.x * S, rect.position.y * S, metres.x, metres.y))


# Pool the meshes across volleys. The coloured body and hot core share depth
# with scenery, unlike a screen-space marker over a wall.
var missiles: Array = []
var orb := SphereMesh.new()

func combat_point(p: Vector2, lift: float) -> Vector3:
	return Vector3(p.x * S, _floor_at(p) + lift, p.y * S)

func _sync_projectiles() -> void:
	var used := 0
	if close_view:
		for shot in arena.shots:
			if not paint_rect.has_point(shot.pos):
				continue
			if used == missiles.size():
				if missiles.is_empty():
					orb.radial_segments = 16
					orb.rings = 8
				var body := Node3D.new()
				add_child(body)
				for i in 3:
					var mat := _mat(Color.WHITE)
					if i != 0:
						mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					var piece := _add(orb, mat, Vector3.ZERO, body)
					piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				missiles.append(body)
			var node: Node3D = missiles[used]
			used += 1
			node.visible = true
			node.position = combat_point(shot.pos, 0.36)
			if map.hills and shot.has("z"):
				node.position.y = shot.z
			node.rotation.y = -shot.vel.angle()
			var r: float = shot.r * S
			var width := 0.24 if shot.get("wave", false) else 1.0
			var hostile: bool = shot.get("team", arena.me.team) != arena.me.team or shot.get("wild", false)
			var tint: Color = shot.color
			for i in 3:
				var part: MeshInstance3D = node.get_child(i)
				part.material_override.albedo_color = [tint, tint.lightened(0.78), Color("ff472c") if hostile else tint.darkened(0.3)][i]
				part.scale = Vector3(width, width, 1) * r * [1.9, 1.35, 0.68][i]
				part.position = Vector3([0.0, -0.12, -1.3][i] * r * width, 0.45 * r * width if i == 1 else 0.0, 0)
				if i == 1:
					part.scale *= 0.84
				if i == 2:
					part.scale.x *= 4.0
	for i in range(used, missiles.size()):
		missiles[i].visible = false

const Surround = preload("res://surround3d.gd")
var surround: RefCounted = null
var bloom_env := Environment.new()
var close_view := false

## The sky or the dark round a stage, for the views that can see it.
## The Great Wilds' sun goes round, and its air takes the hour and the weather.
func _weather() -> void:
	var sky = arena.sky
	if sky == null or sun == null:
		return
	bloom_env.fog_density = 0.037
	bloom_env.ambient_light_energy = 0.72
	bloom_env.ambient_light_color = Color("d8e6ee")
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.rotation_degrees = Vector3(-52, -38, 0)
	if not sky.surface:
		return
	var now: float = sky.clock(arena)
	var dark: float = sky.darkness(now)
	var rosy: float = sky.rosy(now)
	var overcast: float = maxf(sky.of("rain"), sky.of("mist"))
	# East at dawn, high at noon, west at dusk; by night it stands in for the moon.
	var across := clampf(sky.hour(now) / sky.NIGHT_START, 0.0, 1.0)
	sun.rotation_degrees = Vector3(-30.0 - 38.0 * sin(PI * across), -100.0 + 130.0 * across, 0) if dark < 1.0 else Vector3(-55, 40, 0)
	sun.light_color = sun.light_color.lerp(Color(1.0, 0.6, 0.32), rosy).lerp(Color(0.55, 0.66, 1.0), dark)
	var base: float = 0.5 if area == "woodland" else (0.4 if area == "marsh" else 0.75)
	sun.light_energy = base * (1.0 - 0.4 * dark) * (1.0 - 0.45 * overcast)
	bloom_env.ambient_light_color = bloom_env.ambient_light_color.lerp(Color(0.5, 0.6, 0.95), dark)
	bloom_env.ambient_light_energy = 0.72 * (1.0 - 0.1 * dark)
	if close_view:
		var air: Color = bloom_env.background_color
		air = air.lerp(Color(0.95, 0.6, 0.45), rosy * 0.6).lerp(Color(0.05, 0.08, 0.18), dark * 0.75)
		air = air.lerp(Color(0.62, 0.68, 0.74).darkened(dark * 0.7), overcast * 0.75)
		bloom_env.background_color = air
		bloom_env.fog_light_color = air
		bloom_env.fog_density = 0.037 + 0.075 * sky.of("mist") + 0.015 * sky.of("rain")


func _air() -> Color:
	if map.theme in ["sky", "meadow", "grove", "garden"]:
		return Color("aedbe1")
	var floor_tone: Color = load("res://maps.gd").THEMES.get(map.theme, {}).get("floor", Color(0.3, 0.25, 0.3))
	return floor_tone.darkened(0.45)


func _follow_bug(mode: int) -> void:
	var bug = arena.watched()
	var p: Vector2 = bug.pos
	var f: Vector2 = bug.facing.normalized()
	var head := Vector3(p.x * S, _floor_at(p) + bug.lift * S * (0.2 if mode == 2 and Game.choice("headroom") == 1 else 1.0) + 0.56, p.y * S)
	var forward := Vector3(f.x, 0, f.y)
	var eye := head
	var pitch := 0.18
	if mode == 1:
		# Retract the boom before it crosses walls, trunks or a higher terrace.
		var reach := 0.0
		for i in range(1, 27):
			var sample := p - f * (i * 5.0)
			if map.solid_at(sample, 10.0) != null or _floor_at(sample) > head.y + reach * 0.65 - 0.12:
				break
			if meadow and meadow.hits_roof(sample, head.y + 1.25 + i * 0.038):
				break
			reach = i * 5.0 * S
		if meadow:
			reach = meadow.ease_boom(reach, get_process_delta_time())
		eye += Vector3.UP * (1.25 + reach * 0.38) - forward * reach
		if meadow:
			eye.y = minf(eye.y, meadow.ceiling(Vector2(eye.x, eye.z) / S) - 0.2)
		pitch = (eye.y - head.y) / (reach + 1.5) + 0.12
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = Game.FOV[Game.choice("fov")]
	cam.look_at_from_position(eye, eye + forward - Vector3.UP * pitch)

func _sky() -> void:
	bloom_env.background_mode = Environment.BG_COLOR
	bloom_env.background_color = Color("aedbe1")
	bloom_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	bloom_env.ambient_light_color = Color("d8e6ee")
	bloom_env.ambient_light_energy = 0.72
	bloom_env.fog_enabled = true
	bloom_env.fog_light_color = Color("aedbe1")
	bloom_env.fog_density = 0.037
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.04, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.86, 0.9)
	env.ambient_light_energy = 0.72
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 0.75
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)


# ---------------------------------------------------------------- building a map

func _build() -> void:
	map = arena.map
	area = arena.area
	ground_mat.set_shader_parameter("grain", 0.7 if arena.adventure else 0.0)
	rng.seed = 5
	if scenery != null:
		scenery.queue_free()
	scenery = Node3D.new()
	add_child(scenery)
	things.clear()
	falling.clear()
	clams = []
	linked.clear()
	runners.clear()
	blocks.clear()
	wells.clear()
	shells.clear()
	drops.clear()
	stamped.clear()
	husk = null
	shrines.clear()
	for spring in springs.values():
		spring.node.queue_free()
		spring.water.queue_free()
	springs.clear()
	stage = null
	skirt = null
	shapes = []
	built_radius = map.radius
	meadow = null
	var rolling: bool = map.hills or area in ["bloom", "first_meadow", "woodland", "marsh"]
	ground_mat.set_shader_parameter("meadow", rolling)
	ground_mat.set_shader_parameter("contour", 1.0 if map.hills else 0.0)
	if map.hills:
		ground_mat.set_shader_parameter("hills", Terrain.field())
	var plane: PlaneMesh = floor_plane.mesh
	plane.subdivide_width = 119 if rolling else 0
	plane.subdivide_depth = plane.subdivide_width
	floor_plane.extra_cull_margin = 3.0
	if area in ["bloom", "first_meadow", "woodland", "marsh"]:
		meadow = Meadow.new()
		meadow.build(self, World.AREAS[area])
	ground_mat.set_shader_parameter("districts", 1.0 if meadow and meadow.wild else 0.0)
	under = null
	if area == "underroot":
		under = Under3D.new()
		under.build(self)
	if sun:
		sun.light_energy = 0.3 if under else (0.5 if area == "woodland" else (0.4 if area == "marsh" else 0.75))
	if meadow and meadow.wild:
		for i in 4:
			var tint: Color = meadow.Wilds.GROUND[i + meadow.region]
			ground_mat.set_shader_parameter("tint_" + "abcd"[i], Vector3(tint.r, tint.g, tint.b))
	if arena.adventure:
		var cave: bool = not World.large(area) and under == null
		surround = Surround.new()
		var tone: Color = _earth_colour() if not World.EDGE.has(map.theme) else World.EDGE[map.theme].lightened(0.3)
		var open: bool = meadow == null and under == null and not cave
		surround.build(scenery, tone, cave, open)
		if open:
			surround.plant(self, World.AREAS[area])
		return
	surround = null
	var k: float = map.radius / 345.0
	for shape in map.shapes:
		var piece := PackedVector2Array()
		for p in shape:
			piece.append(p * k * S)
		shapes.append(piece)
	stage = Scenery.new()
	scenery.add_child(stage)
	stage.build(self, map)
	if shapes.is_empty() or map.id == "titan":
		return
	_sides()
	if map.theme == "grove" and not (map.nest or map.shore or map.colony or map.glow or map.webbed() or map.deadly()):
		_foliage()
		_litter()
	elif map.theme in ["lava", "earth", "charge", "venom", "swarm"]:
		_rubble()


func _mat(colour: Color, rough := 0.85, both := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.vertex_color_use_as_albedo = true
	if both:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.backlight_enabled = true
		m.backlight = Color(0.25, 0.35, 0.1)
	return m


func _add(mesh: Mesh, mat: Material, at: Vector3, under: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	under.add_child(node)
	return node


func _earth_colour() -> Color:
	match map.theme:
		"lava": return Color(0.3, 0.2, 0.19)
		"trap": return Color(0.18, 0.2, 0.3)
		"sky": return Color(0.3, 0.34, 0.45)
		"silk": return Color(0.25, 0.23, 0.33)
		"tide": return Color(0.45, 0.34, 0.22)
		"glow": return Color(0.1, 0.2, 0.26)
		"swarm": return Color(0.3, 0.18, 0.13)
		_: return Color(0.34, 0.25, 0.15)


## A rough side all the way round under the platform's edge.
func _sides() -> void:
	var side := SurfaceTool.new()
	side.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tone := _earth_colour()
	for s in shapes:
		for i in s.size():
			var a: Vector2 = s[i]
			var b: Vector2 = s[(i + 1) % s.size()]
			var steps := maxi(1, int(a.distance_to(b) / 0.5))
			var out := (b - a).normalized().orthogonal()
			if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.1, s):
				out = -out
			for j in steps:
				var p := a.lerp(b, float(j) / steps)
				var q := a.lerp(b, float(j + 1) / steps)
				var rows := 5
				for r in rows:
					var quad: Array = []
					for c in [[p, r], [q, r], [q, r + 1], [p, r + 1]]:
						var at: Vector2 = c[0]
						var deep: float = float(c[1]) / rows
						var bulge: float = (lumps.get_noise_3d(at.x * 4.0, deep * 14.0, at.y * 4.0) * 0.6 - deep * 0.7) * float(c[1] > 0)
						var w: Vector2 = at + out * (bulge - 0.04)
						quad.append([Vector3(w.x, -0.01 - deep * DEEP, w.y), tone.darkened(deep * 0.75)])
					for n in [0, 1, 2, 0, 2, 3]:
						side.set_color(quad[n][1])
						side.add_vertex(quad[n][0])
	side.generate_normals()
	var earth := _mat(Color.WHITE, 1.0)
	earth.cull_mode = BaseMaterial3D.CULL_DISABLED
	skirt = Node3D.new()
	scenery.add_child(skirt)
	_add(side.commit(), earth, Vector3.ZERO, skirt)


## A curved, pointed blade standing on the origin, one metre tall; also used flat as a leaf.
func _blade(width: float, bend: float, base: Color, tip: Color) -> ArrayMesh:
	var key := "blade%s%s%s%s" % [width, bend, base, tip]
	if meshes.has(key):
		return meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 4
	var pts: Array = []
	for r in rows + 1:
		var t := float(r) / rows
		var w: float = width * sin(PI * (0.12 + 0.88 * t)) * (1.0 - t * 0.15)
		if r == rows:
			w = 0.0
		var mid := Vector3(0, t - bend * t * t * 0.5, bend * t * t)
		pts.append([mid + Vector3(-w, 0, 0), mid + Vector3(0, 0, -w * 0.35), mid + Vector3(w, 0, 0), base.lerp(tip, t)])
	for r in rows:
		var a: Array = pts[r]
		var b: Array = pts[r + 1]
		for i in 2:
			for v in [[a, i], [b, i], [b, i + 1], [a, i], [b, i + 1], [a, i + 1]]:
				var row: Array = v[0]
				st.set_color(row[3] * (1.15 if v[1] == 1 else 1.0))
				st.add_vertex(row[v[1]])
	st.generate_normals()
	meshes[key] = st.commit()
	return meshes[key]


## A lumpy ball: pebbles.
func _pebble() -> ArrayMesh:
	if meshes.has("pebble"):
		return meshes.pebble
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 8
	ball.rings = 4
	var data := ball.get_mesh_arrays()
	var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var colours := PackedColorArray()
	for i in verts.size():
		var v := verts[i]
		var n := lumps.get_noise_3d(v.x * 3.0, v.y * 3.0, v.z * 3.0)
		verts[i] = v * (1.0 + n * 0.35)
		colours.append(Color(0.5, 0.48, 0.44) * (1.0 + n))
	data[Mesh.ARRAY_VERTEX] = verts
	data[Mesh.ARRAY_COLOR] = colours
	var rough := ArrayMesh.new()
	rough.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var st := SurfaceTool.new()
	st.create_from(rough, 0)
	st.generate_normals()
	meshes.pebble = st.commit()
	return meshes.pebble


func _many(mesh: Mesh, mat: Material, places: Array, under: Node3D) -> void:
	if places.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i][0])
		mm.set_instance_color(i, places[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(node)


func _at(p: Vector2, lift: float, turn: float, lean: float, size: Vector3) -> Transform3D:
	var basis := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(size)
	return Transform3D(basis, Vector3(p.x, lift, p.y))


func _tint() -> Color:
	var v := rng.randf_range(0.75, 1.2)
	return Color(v * rng.randf_range(0.9, 1.15), v, v * rng.randf_range(0.8, 1.05))


## A spot just inside the platform's edge, where scatter never hides a hazard.
func _rim_spot(inward: float) -> Vector2:
	var s: PackedVector2Array = shapes[rng.randi() % shapes.size()]
	var i := rng.randi() % s.size()
	var a: Vector2 = s[i]
	var b: Vector2 = s[(i + 1) % s.size()]
	var into := (b - a).normalized().orthogonal()
	var p := a.lerp(b, rng.randf())
	if not Geometry2D.is_point_in_polygon(p + into * 0.05, s):
		into = -into
	return p + into * rng.randf_range(0.04, inward)


## Grass tufts, fallen leaves, pebbles and toadstools round the edge of a grove platform.
func _litter() -> void:
	var blade := _blade(0.07, 0.5, Color(0.12, 0.24, 0.06), Color(0.55, 0.72, 0.22))
	var dead := _blade(0.32, 0.3, Color(0.35, 0.22, 0.08), Color(0.62, 0.45, 0.16))
	var green := _mat(Color.WHITE, 0.8, true)
	var tufts: Array = []
	for i in 220:
		var c := _rim_spot(0.6)
		for j in 5:
			var h := rng.randf_range(0.10, 0.24)
			tufts.append([_at(c + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 0.14, -0.01, rng.randf() * TAU, rng.randf_range(-0.3, 0.3), Vector3.ONE * h), _tint()])
	_many(blade, green, tufts, skirt)
	var leaves: Array = []
	for i in 70:
		var size := rng.randf_range(0.16, 0.36)
		leaves.append([_at(_rim_spot(1.6), 0.02, rng.randf() * TAU, PI / 2.0 - 0.06, Vector3(size, size, size * 0.6)), _tint()])
	_many(dead, green, leaves, skirt)
	_rubble()
	var stalk := CylinderMesh.new()
	stalk.top_radius = 0.6
	stalk.bottom_radius = 1.0
	stalk.height = 1.0
	var cap := SphereMesh.new()
	cap.radius = 1.0
	cap.height = 1.0
	cap.is_hemisphere = true
	var pale := _mat(Color(0.82, 0.76, 0.62))
	var red := _mat(Color(0.72, 0.26, 0.12), 0.35)
	for i in 12:
		var p := _rim_spot(0.35)
		var h := rng.randf_range(0.18, 0.5)
		_add(stalk, pale, Vector3(p.x, h * 0.5, p.y), skirt).scale = Vector3(h * 0.16, h, h * 0.16)
		_add(cap, red, Vector3(p.x, h * 0.96, p.y), skirt).scale = Vector3(h * 0.55, h * 0.45, h * 0.55)


func _rubble() -> void:
	var tone := _earth_colour().lightened(0.35)
	var pebbles: Array = []
	for i in 160:
		var size := pow(rng.randf(), 3.0) * 0.12 + 0.025
		pebbles.append([_at(_rim_spot(0.5), 0.0, rng.randf() * TAU, 0.0, Vector3(size, size * 0.6, size * rng.randf_range(0.7, 1.3))), tone * _tint() * 1.6])
	_many(_pebble(), _mat(Color.WHITE, 0.9), pebbles, skirt)


## Giant grass and broad leaves standing on the forest floor round a grove platform.
func _foliage() -> void:
	var giant := _blade(0.055, 0.45, Color(0.05, 0.12, 0.05), Color(0.32, 0.50, 0.18))
	var broad := _blade(0.30, 0.55, Color(0.07, 0.17, 0.08), Color(0.26, 0.46, 0.20))
	var green := _mat(Color.WHITE, 0.75, true)
	var stems: Array = []
	var fans: Array = []
	var far := 0.0
	for s in shapes:
		for p in s:
			far = maxf(far, p.length())
	for i in 1100:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(far * 0.55, far * 2.2)
		var near := false
		for s in shapes:
			near = near or Geometry2D.is_point_in_polygon(p, s)
			for q in s.size():
				near = near or Geometry2D.get_closest_point_to_segment(p, s[q], s[(q + 1) % s.size()]).distance_to(p) < 1.0
		if near:
			continue
		# Low near the platform, so it never hides the fight; towering further out.
		var h: float = rng.randf_range(1.6, 3.0) + maxf(0.0, p.length() - far * 1.15) * rng.randf_range(0.3, 0.8)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)) * Basis.from_scale(Vector3(h, h, h)), Vector3(p.x, -DEEP, p.y))
		(stems if rng.randf() < 0.75 else fans).append([xf, _tint()])
	_many(giant, green, stems, scenery)
	_many(broad, green, fans, scenery)


# ---------------------------------------------------------------- the map's solid things

func _model(name: String) -> Node3D:
	if not models.has(name):
		var path := "res://models/%s.glb" % name
		models[name] = load(path) if ResourceLoader.exists(path) else null
	if models[name] == null:
		return null
	var piece: Node3D = models[name].instantiate()
	ModelSkin.dress(piece)
	return piece


## A model scaled to `width` metres across and stood on the ground.
func _standing(name: String, width: float, under: Node3D, lift := 1.0) -> Node3D:
	var holder := Node3D.new()
	under.add_child(holder)
	var piece := _model(name)
	if piece == null:
		return holder
	holder.add_child(piece)
	var box := AABB()
	var first := true
	for mesh in piece.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mesh.transform * mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
		if lift != 1.0:
			for i in mesh.mesh.get_surface_count():
				var mat: StandardMaterial3D = mesh.mesh.surface_get_material(i).duplicate()
				mat.albedo_color = Color(lift, lift, lift)
				mesh.set_surface_override_material(i, mat)
	if box.size.x > 0.0:
		var k: float = width / maxf(box.size.x, box.size.z)
		piece.scale = Vector3.ONE * k
		piece.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * k
	return holder


func _sync_things() -> void:
	var live := {}
	for f in map.features:
		var kind: String = f.t
		if not map.built(f):
			continue
		# Simulation includes distant friends. Only this viewer needs models.
		if meadow and not World.Maps._seen(f, paint_rect.grow(140)):
			continue
		# A rolling ball moves, so it goes by its place in the list.
		var key := "ball %d" % map.features.find(f) if kind == "ball" else "%s %s %s" % [kind, f.get("p", f.get("box", f.get("a"))), f.get("b", "")]
		live[key] = true
		if not things.has(key):
			things[key] = _make_thing(f)
		var node: Node3D = things[key]
		if meadow and kind in ["rock", "tree", "leaves"]:
			node.position.y = _hill(f.p) - (0.05 if kind == "rock" else 0.0)
			if kind == "rock":
				node.position.z = f.p.y * S + _shift(f.p)
		if kind == "wall":
			node.visible = map.standing(f)
		elif kind == "stun" or kind == "node":
			_overlay(node, dim_mat if f.wait > 0.0 else null)  # dull while it recharges
		elif kind == "bumper":
			_overlay(node, flash_mat if map.time - f.get("flash", -9.0) < 0.15 else null)
		elif kind == "press":
			var gap: float = Charge.gap(map, f)
			for i in 2:
				node.get_child(i).position = Vector3(f.p.x * S, 0.02, (f.p.y + (gap if i else -gap)) * S)
		elif kind == "slab":
			# Cracking underfoot it shudders; sunk, only the painted shadow is left.
			var age: float = map.time - f.step if f.has("step") else -1.0
			node.visible = age < Cinders.CRACK
			node.position.x = f.box.get_center().x * S + (sin(map.time * 60.0) * 0.03 if age >= 0.0 else 0.0)
		elif kind == "ball":
			node.position = Vector3(f.p.x * S, f.r * S, f.p.y * S)
			var rolled: Vector2 = node.get_meta("was", f.p)
			var step: Vector2 = f.p - rolled
			if step.length() > 0.01:
				node.rotate(Vector3(step.y, 0, -step.x).normalized(), step.length() / f.r)
			node.set_meta("was", f.p)
		elif kind == "roller":
			var at: Vector2 = Works.roller_at(map, f)
			node.visible = at != Vector2.INF
			if node.visible:
				node.position = Vector3(at.x * S, f.r * S, at.y * S)
				var way: Vector2 = (f.b - f.a).normalized()
				node.basis = Basis(Vector3(way.y, 0, -way.x), map.time * Works.ROLL / f.r)
	for key in things.keys():
		if not live.has(key):
			things[key].queue_free()
			things.erase(key)
	_sync_stones()


## The healing springs and the Shrine of Metamorphosis.
func _sync_landmarks() -> void:
	var live := {}
	for f in map.features:
		if f.t != "spring" or (meadow and not paint_rect.grow(f.r + 60.0).has_point(f.p)):
			continue
		var key := "%d %d" % [f.p.x, f.p.y]
		live[key] = true
		if not springs.has(key):
			springs[key] = _make_spring(f)
		var spring: Dictionary = springs[key]
		var level := _hill(f.p)
		var at := Vector3(f.p.x * S, level, f.p.y * S + _shift(f.p))
		spring.node.position = at
		spring.water.position = at + Vector3(0, 0.055, 0)
		spring.water.material_override.set_shader_parameter("rain", maxf(0.16, clampf(arena.sky.of("rain"), 0.0, 1.0) if arena.sky != null else 0.0))
		Landmarks.live_spring(spring, arena.time)
	for key in springs.keys():
		if not live.has(key):
			springs[key].node.queue_free()
			springs[key].water.queue_free()
			springs.erase(key)
	if not arena.adventure or not World.AREAS.has(arena.area):
		return
	for spot in World.AREAS[arena.area].get("spots", []):
		if spot.kind != "shrine":
			continue
		if not shrines.has(spot.id):
			var made: Dictionary
			if ResourceLoader.exists("res://models/shrine.glb"):
				made = {"node": _standing("shrine", 2.7, scenery), "motes": {}, "heart": null, "lamp": null, "title": null}
			else:
				made = Landmarks.shrine(map.theme)
				scenery.add_child(made.node)
			shrines[spot.id] = made
		var parts: Dictionary = shrines[spot.id]
		parts.node.position = Vector3(spot.at.x * S, _hill(spot.at), spot.at.y * S + _shift(spot.at))
		Landmarks.live_shrine(parts, arena.time, arena.world_state().used.has(spot.id))


func _make_spring(f: Dictionary) -> Dictionary:
	var r: float = f.r * S
	var seed_by := int(absf(f.p.x * 3.0 + f.p.y))
	var made: Dictionary
	if ResourceLoader.exists("res://models/spring.glb"):
		var node := Node3D.new()
		add_child(node)
		_standing("spring", r * 2.4, node)
		made = {"node": node, "r": r, "motes": {}}
	else:
		made = Landmarks.spring(map.theme, r, seed_by)
		add_child(made.node)
	if water == null:
		water = Shader.new()
		water.code = WATER_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = water
	mat.set_shader_parameter("seed", fposmod(seed_by * 0.017, 17.0))
	mat.set_shader_parameter("tint", Color(0.02, 0.2, 0.17))
	var sheet := _plane(mat, 0.0)
	sheet.scale = Vector3(r * 2.5, 1.0, r * 2.5)
	made.water = sheet
	return made


## Puddles: a level sheet of water at each, a little above the middle of the hollow it lies in.
func _sync_puddles() -> void:
	var live := {}
	for z in arena.zones:
		if z.get("kind", "") != "puddle" or not z.has("delay"):
			continue
		var key := "%d %d" % [z.pos.x, z.pos.y]
		live[key] = true
		if not puddles.has(key):
			if water == null:
				water = Shader.new()
				water.code = WATER_SHADER
			var mat := ShaderMaterial.new()
			mat.shader = water
			mat.set_shader_parameter("seed", fposmod(z.pos.x * 0.013 + z.pos.y * 0.029, 17.0))
			var sheet := _plane(mat, 0.0)
			sheet.scale = Vector3(z.r * 2.5 * S, 1.0, z.r * 2.5 * S)
			puddles[key] = sheet
		var level: float = _hill(z.pos) + 0.045
		var node: MeshInstance3D = puddles[key]
		node.position = Vector3(z.pos.x * S, level, z.pos.y * S + (0.0 if close_view or meadow == null else level * Meadow.SHEAR))
		var mat: ShaderMaterial = node.material_override
		mat.set_shader_parameter("held", clampf(minf(z.delay / 5.0, (z.max - z.delay) / 1.5), 0.0, 1.0))
		mat.set_shader_parameter("rain", clampf(arena.sky.of("rain"), 0.0, 1.0) if arena.sky != null else 0.0)
	for key in puddles.keys():
		if not live.has(key):
			puddles[key].queue_free()
			puddles.erase(key)


func _make_thing(f: Dictionary) -> Node3D:
	if map.id == "palace" and f.t == "rock":
		var cell := _fitted("obj_cell", Vector3(74.0, 46.0, 66.0) * S, scenery)
		cell.position = Vector3(f.p.x * S, -0.02, f.p.y * S)
		return cell
	match f.t:
		"pit":
			return _rim(f.box)
		"slab":
			var plank := _fitted("slab", Vector3(f.box.size.x * S * 0.98, 0.16, f.box.size.y * S * 0.98), scenery)
			plank.position = Vector3(f.box.get_center().x * S, -0.1, f.box.get_center().y * S)
			return plank
		"tree":
			var stump := _standing("stump", f.r * S * 3.0, scenery)
			stump.position = Vector3(f.p.x * S, -0.03, f.p.y * S)
			return stump
		"bumper":
			var dome := _standing("bumper", f.r * S * 2.3, scenery)
			dome.position = Vector3(f.p.x * S, -0.02, f.p.y * S)
			return dome
		"node":
			var post := _standing("node", 0.7, scenery)
			post.position = Vector3(f.p.x * S, -0.02, f.p.y * S)
			return post
		"stun":
			var pad := _fitted("stun", Vector3(56, 6, 56) * S, scenery)
			pad.position = Vector3(f.p.x * S, -0.04, f.p.y * S)
			return pad
		"vent":
			# Kept low: bugs walk over it between eruptions.
			var cone := _fitted("vent", Vector3(f.r * 0.9, f.r * 0.2, f.r * 0.9) * S, scenery)
			cone.position = Vector3(f.p.x * S, -0.03, f.p.y * S)
			return cone
		"gate":
			var pair := Node3D.new()
			scenery.add_child(pair)
			for end in [f.p, f.q]:
				var ring := _standing("gate", 1.2, pair)
				ring.position = Vector3(end.x * S, 0, (end.y - 26.0) * S)
			return pair
		"press":
			# The jaws lie on their backs, spikes towards each other.
			var both := Node3D.new()
			scenery.add_child(both)
			for i in 2:
				var side := Node3D.new()
				both.add_child(side)
				var turned := Node3D.new()
				side.add_child(turned)
				turned.basis = Basis(Vector3.UP, PI if i else 0.0) * Basis(Vector3.RIGHT, -PI / 2.0)
				var jaw := _fitted("jaw", Vector3(Charge.JAW * 2.0, Charge.JAW * 1.8, 30.0) * S, turned)
				jaw.position = Vector3(0, -Charge.JAW * 0.9 * S, 0)
				turned.position.y = 0.3
			return both
		"rock":
			if f.has("hut"):  # solid, but town3d.gd builds what stands there
				var plot := Node3D.new()
				scenery.add_child(plot)
				return plot
			var seed_by: int = absi(int(f.p.x * 7.0 + f.p.y * 13.0))
			var green: bool = meadow != null or map.theme == "grove"
			var name: String = ["rock_round", "rock_jagged", "rock_slab"][seed_by % 3]
			if green and name == "rock_round":
				name = "rock_mossy"  # it has a painted surface of its own
			var node := _standing(name, f.r * S * 2.3, scenery)
			node.position = Vector3(f.p.x * S, -0.05, f.p.y * S)
			node.rotation.y = seed_by * 0.7
			if meadow:
				if name != "rock_mossy":
					Rocks.clothe(node, "meadow", meadow.tone_at(f.p))
				meadow.bed_rock(self, node, f, seed_by)
			elif name != "rock_mossy":
				Rocks.clothe(node, map.theme)
			return node
		"wall":
			if f.has("cave"):  # the Rootways' rock is built all at once (under3d.gd)
				var none := Node3D.new()
				scenery.add_child(none)
				return none
			var holder := Node3D.new()
			scenery.add_child(holder)
			var a: Vector2 = f.a
			var b: Vector2 = f.b
			var long: float = a.distance_to(b)
			var way: Vector2 = (b - a).normalized()
			var yaw := atan2(-way.y, way.x)
			if f.has("wood") or (map.colony == null and f.get("look", map.theme) == "grove"):
				# Logs, end to end.
				var count := maxi(1, int(round(long / 120.0)))
				for i in count:
					var spot: Vector2 = a.lerp(b, (i + 0.5) / count)
					var trunk := _fitted("log", Vector3(long / count + 6.0, 36.0, 34.0) * S, holder)
					trunk.position = Vector3(spot.x * S, -0.04, spot.y * S)
					trunk.rotation.y = yaw + (PI if i % 2 else 0.0)
				return holder
			if map.colony == null:
				# Barriers, end to end: metal on the metal floors, silk in the webs, stone elsewhere.
				var made: String = "barrier_metal" if map.theme == "trap" else ("barrier_silk" if map.theme == "silk" else "barrier_stone")
				var count := maxi(1, int(round(long / 64.0)))
				for i in count:
					var spot: Vector2 = a.lerp(b, (i + 0.5) / count)
					var length: float = long / count + (10.0 if made == "barrier_stone" else 6.0)
					var section := _fitted(made, Vector3(length, 42.0, 32.0) * S, holder)
					if made == "barrier_stone":
						_moss(section, made)
					section.position = Vector3(spot.x * S, -0.03, spot.y * S)
					section.rotation.y = yaw
				return holder
			var count := maxi(2, int(long / 30.0))
			for i in count + 1:
				var p: Vector2 = a.lerp(b, float(i) / count) * S
				var lump := _standing("nest", 0.72 + 0.1 * (i % 2), holder)
				lump.position = Vector3(p.x, -0.06, p.y)
				lump.rotation.y = i * 2.3
			return holder
		"leaves":
			return _patch(f)
		"high", "ramp":
			return _block(f)
		"roller", "ball":
			# The ball's middle is the holder's middle, so that it can turn as it rolls.
			var ball := Node3D.new()
			scenery.add_child(ball)
			var inner := _standing("boulder", f.r * S * 2.1, ball)
			inner.position.y = -f.r * S
			return ball
		"pylon":
			var tower := _standing("pylon", f.r * S * 2.4, scenery)
			tower.position = Vector3(f.p.x * S, 0, f.p.y * S)
			return tower
	return Node3D.new()


## The tall grass of a hiding patch.
func _patch(f: Dictionary) -> Node3D:
	var holder := Node3D.new()
	scenery.add_child(holder)
	var blade := _blade(0.07, 0.5, Color(0.12, 0.24, 0.06), Color(0.55, 0.72, 0.22))
	var places: Array = []
	for i in int(clampf(f.r * f.r / 16.0, 60.0, 420.0)):
		var p: Vector2 = f.p * S + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * f.r * S
		var h := rng.randf_range(0.4, 0.66)
		places.append([_at(p, -0.02, rng.randf() * TAU, rng.randf_range(-0.25, 0.25), Vector3(h * 1.5, h, h * 1.5)), _tint()])
	_many(blade, _mat(Color.WHITE, 0.8, true), places, holder)
	return holder


## A step of high ground, faced with cliff pieces under the painted floor, or the stairs up to it.
func _block(f: Dictionary) -> Node3D:
	var box: Rect2 = f.box
	var high: float = f.h * LEVEL
	var low: float = (f.h - 1) * LEVEL
	var mid := Vector3(box.get_center().x * S, 0, box.get_center().y * S)
	var holder := Node3D.new()
	scenery.add_child(holder)
	if f.t == "ramp":
		var up: Vector2 = f.up
		var along: float = absf(box.size.x * up.x) + absf(box.size.y * up.y)
		var across: float = absf(box.size.x * up.y) + absf(box.size.y * up.x)
		var flight := _fitted("stairs", Vector3(along * S, high - low + 0.02, across * S), holder)
		_moss(flight, "stairs")
		flight.position = Vector3(mid.x, low, mid.z)
		flight.rotation.y = atan2(-up.y, up.x)
		return holder
	var corners: Array = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [0, 1, 2, 0, 2, 3]:
		top.set_normal(Vector3.UP)
		top.add_vertex(Vector3(corners[i].x * S, high + 0.012, corners[i].y * S))
	_add(top.commit(), top_mat, Vector3.ZERO, holder)
	var thick := 0.34
	for i in 4:
		var a: Vector2 = corners[i] * S
		var b: Vector2 = corners[(i + 1) % 4] * S
		var way := (b - a).normalized()
		var inward := Vector2(-way.y, way.x)
		var yaw := atan2(-way.y, way.x)
		var count := maxi(1, int(round(a.distance_to(b) / 0.8)))
		for k in count:
			var at: Vector2 = a.lerp(b, (k + 0.5) / count) + inward * (thick / 2.0 - 0.05)
			var face := _fitted("ledge", Vector3(a.distance_to(b) / count + 0.03, high + 0.02, thick), holder)
			_moss(face, "ledge")
			face.position = Vector3(at.x, 0, at.y)
			face.rotation.y = yaw + PI  # the carved side outwards
		var corner := _fitted("ledge_corner", Vector3(thick + 0.06, high + 0.03, thick + 0.06), holder)
		_moss(corner, "ledge_corner")
		var tuck: Vector2 = a + (way + inward) * (thick / 2.0 - 0.06)
		corner.position = Vector3(tuck.x, 0, tuck.y)
		corner.rotation.y = yaw
	return holder


## Edge stones round a drop.
func _rim(box: Rect2) -> Node3D:
	var holder := Node3D.new()
	scenery.add_child(holder)
	if map.theme in ["trap", "sky", "silk", "swarm"]:  # these floors keep their painted edges
		return holder
	var out := box.grow(9.0)
	var corners: Array = [out.position, Vector2(out.end.x, out.position.y), out.end, Vector2(out.position.x, out.end.y)]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var way := (b - a).normalized()
		var count := maxi(1, int(round(a.distance_to(b) / 34.0)))
		for k in count:
			var at: Vector2 = a.lerp(b, (k + 0.5) / count)
			var stone := _fitted("pit_stone", Vector3(a.distance_to(b) / count * (0.98 + 0.08 * (k % 2)), 9.0 + 3.0 * (k % 3), 20.0) * Vector3(S, S, S), holder)
			_moss(stone, "pit_stone")
			stone.position = Vector3(at.x * S, -0.05, at.y * S)
			stone.rotation.y = atan2(-way.y, way.x) + (PI if k % 2 else 0.0)
	return holder


## A model stretched to exactly `size` metres, centred, its foot on the holder's origin.
func _fitted(name: String, size: Vector3, under: Node3D) -> Node3D:
	var holder := Node3D.new()
	under.add_child(holder)
	var piece := _model(name)
	if piece == null:
		return holder
	var box := AABB()
	var first := true
	for mesh in piece.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mesh.transform * mesh.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var by := Vector3(size.x / box.size.x, size.y / box.size.y, size.z / box.size.z)
	var stretch := Node3D.new()
	holder.add_child(stretch)
	stretch.scale = by
	stretch.add_child(piece)
	piece.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
	return holder


func _overlay(node: Node, mat: Material) -> void:
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = mat


## The pictures were painted with grass and moss: elsewhere it takes the colour of that world's edges.
func _moss(node: Node, name: String) -> void:
	if not Ground.LIPS.has(map.theme) or map.theme == "grove":
		return
	var key: String = name + " " + map.theme
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var from = mesh.mesh.surface_get_material(i)
			if not (from is StandardMaterial3D) or from.albedo_texture == null:
				continue
			if not mossed.has(key):
				var img: Image = from.albedo_texture.get_image()
				if img.is_compressed():
					img.decompress()
				img.convert(Image.FORMAT_RGBA8)
				var tone: Color = Ground.LIPS[map.theme][1]
				if name.begins_with("barrier"):
					tone = tone.darkened(0.35)
				for y in img.get_height():
					for x in img.get_width():
						var c := img.get_pixel(x, y)
						if c.h > 0.13 and c.h < 0.45 and c.s > 0.4:
							img.set_pixel(x, y, Color.from_hsv(tone.h, tone.s, minf(1.0, c.v * tone.v), c.a))
				img.generate_mipmaps()
				var mat: StandardMaterial3D = from.duplicate()
				mat.albedo_texture = ImageTexture.create_from_image(img)
				mossed[key] = mat
			mesh.set_surface_override_material(i, mossed[key])


## The ways in and out of Adventure's areas: burrow mounds, stairways and the lips of holes.
func _sync_links() -> void:
	if not arena.adventure or not World.AREAS.has(arena.area):
		return
	var links: Array = World.AREAS[arena.area].get("links", [])
	for link in links:
		var box: Rect2 = link.box
		var mid := box.get_center()
		var key := "link %s %s" % [link.kind, box]
		if linked.has(key) or link.kind == "pass":
			continue
		var made: Node3D
		if link.kind == "hole":
			made = _rim(box)
		else:
			made = Node3D.new()
			scenery.add_child(made)
			var burrow: bool = link.kind == "burrow"
			var wide: float = 190.0 if burrow else box.size.x * 1.35
			var deep: float = wide * (0.62 if burrow else 0.7)
			var mound := _fitted("burrow" if burrow else "stairway", Vector3(wide, wide * 0.5, deep) * S, made)
			# The mouth is at the spot you step on; the mound lies behind it.
			mound.position = Vector3(mid.x * S, -0.05, (mid.y - deep * 0.45) * S)
		linked[key] = made


## Ground that rises out of the floor, and the stones round a pit that has opened.
func _sync_shifts() -> void:
	for i in map.features.size():
		var f: Dictionary = map.features[i]
		if f.t != "shift":
			continue
		var live: bool = map.shift_live(f)
		if not live:
			if blocks.has(i):
				blocks[i].visible = false
			continue
		var box: Rect2 = f.box
		if not blocks.has(i):
			blocks[i] = _rise(box) if f.d > 0 else _rim(box)
		if not is_instance_valid(blocks[i]):
			continue
		blocks[i].visible = true
		if f.d > 0:
			var cyc: float = map._cycle(f)
			var rise := clampf(minf(cyc - map.SHIFT_WARN, map.SHIFT_WARN + f.up - cyc) / 0.2, 0.1, 1.0)
			blocks[i].position.y = -RISE * (1.0 - rise)


## A block of the floor itself, standing as high as high ground does.
func _rise(box: Rect2) -> Node3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(box.size.x * S, RISE, box.size.y * S)
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	if Ground.has(map.theme):
		mat.albedo_texture = Ground.FLOORS[map.theme]
		mat.albedo_color = Color(1.12, 1.1, 1.08)
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE / (Ground.TILE * S)
	else:
		mat.albedo_color = map.THEMES[map.theme].floor.lightened(0.08)
	mat.roughness = 0.9
	node.material_override = mat
	var holder := Node3D.new()
	scenery.add_child(holder)
	node.position = Vector3(box.get_center().x * S, RISE / 2.0, box.get_center().y * S)
	holder.add_child(node)
	return holder


## Sunk cracks and close-up grain for the floor of this stage.
func _sync_depth() -> void:
	var how: Array = [] if arena.adventure or map.id == "titan" else Ground.SUNK.get(map.theme, [])
	for mat in [ground_mat, top_mat]:
		mat.set_shader_parameter("sunk", 0.0 if how.is_empty() or not Game.graphics().relief else how[0])
		if how.is_empty():
			continue
		mat.set_shader_parameter("dark", how[1])
		mat.set_shader_parameter("deep", load("res://art3d/ground_%s_deep.png" % map.theme))
		mat.set_shader_parameter("fine", load("res://art3d/grain_%s.png" % how[2]))
		mat.set_shader_parameter("deep_tile", Ground.TILE * S * map.radius / 345.0)


## The stampede's charging beetles.
func _sync_herd() -> void:
	var count := 0
	for f in map.features:
		if f.t != "herd":
			continue
		for b in Charge.herd(map, f):
			if count >= runners.size():
				var made := _build_bug("wizard", "herd", Bugs.build(Data.kit("beetle"), "beetle"))
				made.node.reparent(scenery)
				runners.append(made)
			var bug: Dictionary = runners[count]
			count += 1
			bug.node.visible = true
			bug.node.scale = Vector3.ONE * BUG * 1.06
			bug.node.position = Vector3(b[0].x * S, 0.28, b[0].y * S)
			bug.node.rotation.y = -((0.0 if f.dir > 0 else PI) + PI / 2.0)
			for i in bug.legs.size():
				bug.legs[i].rotation.y = b[1] * 0.16 * (1.0 if i % 2 else -1.0)
	for i in range(count, runners.size()):
		runners[i].node.visible = false


## What bugs leave lying in Adventure: shed shells and dropped parts.
func _sync_left_behind() -> void:
	if not arena.adventure:
		return
	var w: Dictionary = arena.world_state()
	var live := {}
	for h in w.husks:
		if h.area != arena.area or (meadow and not paint_rect.grow(100).has_point(Vector2(h.x,h.y))):
			continue
		var key := "%d %d %.2f" % [h.x, h.y, float(h.a)]
		live[key] = true
		if not shells.has(key):
			if shell_mat == null:
				shell_mat = StandardMaterial3D.new()
				shell_mat.albedo_color = Color(0.86, 0.74, 0.52, 0.55)
				shell_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
				shell_mat.roughness = 0.6
			var shell := _build_bug("wizard", "husk", h.parts)
			shell.node.reparent(scenery)
			for mesh in shell.meshes:
				mesh.material_override = shell_mat
			shell.node.scale = Vector3(BUG, BUG * 0.6, BUG)  # empty, and sagging
			shell.node.position = Vector3(h.x * S, _floor_at(Vector2(h.x, h.y)) + 0.1, h.y * S)
			shell.node.rotation.y = -(float(h.a) + PI / 2.0)
			shells[key] = shell.node
		shells[key].position.z = h.y * S + _shift(Vector2(h.x, h.y))
	for key in shells.keys():
		if not live.has(key):
			shells[key].queue_free()
			shells.erase(key)
	live = {}
	for d in w.drops:
		if d.area != arena.area or int(d.get("who", 0)) != arena.me.net_peer or (meadow and not paint_rect.grow(100).has_point(Vector2(d.x,d.y))):
			continue
		var names: Array = []
		for opt in d.opts:
			var ab: Dictionary = Data.ABILITIES[opt.id]
			var part := "body"  # a defensive is the shell itself
			for p in Bugs.SLOT:
				if Bugs.SLOT[p] == ab.slot:
					part = p
			names.append("%s_%s" % [ab.el if Bugs.PARTS.has(ab.el) else "fire", part])
		var key := "%d %d %s" % [d.x, d.y, names]
		live[key] = true
		if not drops.has(key):
			var heap := Node3D.new()
			scenery.add_child(heap)
			for i in names.size():
				var piece := _sized(names[i], 30.0 * S, heap)
				var way := Vector2.from_angle(TAU * i / 3.0 - PI / 2.0) * 16.0 * S
				piece.position = Vector3(way.x, 0, way.y)
				piece.rotation.y = -TAU * i / 3.0
			heap.position = Vector3(d.x * S, _floor_at(Vector2(d.x, d.y)) + 0.04, d.y * S)
			drops[key] = heap
		drops[key].position.z = d.y * S + _shift(Vector2(d.x, d.y))
		drops[key].rotation.y = map.time * 0.6  # turning, so that it catches the eye
	for key in drops.keys():
		if not live.has(key):
			drops[key].queue_free()
			drops.erase(key)


## A model centred on the holder, its longest side `span` metres.
func _sized(name: String, span: float, under: Node3D) -> Node3D:
	var holder := Node3D.new()
	under.add_child(holder)
	var piece := _model(name)
	if piece == null:
		return holder
	var box := AABB()
	var first := true
	for mesh in piece.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mesh.transform * mesh.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var shrink := Node3D.new()
	holder.add_child(shrink)
	shrink.scale = Vector3.ONE * (span / maxf(box.size.x, box.size.z))
	shrink.add_child(piece)
	piece.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
	return holder


## Stones on their way down from a cave-in.
func _sync_stones() -> void:
	var live := {}
	for z in arena.zones:
		if z.get("kind", "") != "stone" or not z.has("delay"):
			continue
		var key := "%d %d" % [z.pos.x, z.pos.y]
		live[key] = true
		if not falling.has(key):
			falling[key] = _standing("stone", 1.0, scenery)
		var k: float = 1.0 - clampf(z.delay / z.max, 0.0, 1.0)
		falling[key].visible = k > 0.35
		falling[key].position = Vector3(z.pos.x * S, (1.0 - k) * 9.0, z.pos.y * S)
	for key in falling.keys():
		if not live.has(key):
			falling[key].queue_free()
			falling.erase(key)


## The clams of the pearl map: two shells that close on a caught shot, with the pearl between.
func _sync_clams() -> void:
	if map.id != "pearls" or map.shore == null:
		return
	if clams.is_empty():
		for p in Shore.CLAMS:
			var holder := Node3D.new()
			scenery.add_child(holder)
			holder.position = Vector3(p.x * S, 0, p.y * S)
			_standing("clam_shell", 1.45, holder)
			var lid := Node3D.new()
			holder.add_child(lid)
			lid.position = Vector3(0, 0.12, 0.5)
			_standing("clam_shell", 1.45, lid).position = Vector3(0, 0, -0.5)
			var pearl := _standing("clam_pearl", 0.42, holder)
			pearl.position = Vector3(0, 0.12, 0)
			clams.append({"lid": lid, "pearl": pearl})
	for i in clams.size():
		var waiting: bool = map.shore.state.pearls[i] > map.time
		clams[i].lid.rotation.x = 0.35 if waiting else 1.25
		clams[i].pearl.scale = Vector3.ONE * (1.7 if waiting else 1.0)


## The great shed shell of Adventure's Old Husk.
func _sync_husk() -> void:
	if not arena.adventure or not World.AREAS.has(arena.area):
		return
	var at := Vector2.INF
	for spot in World.AREAS[arena.area].get("spots", []):
		if spot.kind == "husk":
			at = spot.at
	if at == Vector2.INF:
		if husk != null:
			husk.visible = false
		return
	if husk == null:
		husk = _standing("husk", 3.6, scenery)
	husk.visible = true
	husk.position = Vector3(at.x * S, 0, at.y * S)
	husk.rotation.y = -0.5


## How high the ground stands under a point.
func _hill(p: Vector2) -> float:
	if map != null and map.hills:
		return Terrain.height(p)
	return meadow.height_at(p) if meadow else 0.0

func _shift(p: Vector2) -> float:
	return _hill(p) * Meadow.SHEAR if (meadow or (map != null and map.hills)) and not close_view else 0.0

func _floor_at(p: Vector2) -> float:
	return _hill(p) + maxf(0.0, float(map.height(p))) * LEVEL


# ---------------------------------------------------------------- the bugs

func _sync_bugs() -> void:
	var seen := {}
	var watcher = arena.me
	for a in arena.actors:
		if not a.alive or not (a.kind == "wizard" or a.kind == "errand" or a.kind in ENEMIES):
			continue
		if meadow and not paint_rect.grow(160).has_point(a.pos):
			continue
		seen[a] = true
		var key: String = a.kind
		var parts := {}
		var chassis := ""  # the thorax every bug is built on; it is none of the six ability parts
		if a.kind == "wizard":
			parts = Bugs.build(a.spells, a.base if a.base != "" else a.element)
			chassis = Bugs._chassis(parts, a.base)
		elif a.kind == "errand":
			parts = Bugs.errand_parts(a.spells[Data.MELEE])
			chassis = "ant"
		if not parts.is_empty():
			key = chassis + str(parts.values())
		if bugs.has(a) and bugs[a].key != key:
			bugs[a].node.queue_free()
			bugs.erase(a)
		if not bugs.has(a):
			bugs[a] = _build_bug(a.kind, key, parts, chassis)
		_pose(a, bugs[a], watcher)
	for a in bugs.keys():
		if not seen.has(a):
			bugs[a].node.queue_free()
			bugs.erase(a)


func _build_bug(kind: String, key: String, parts: Dictionary, chassis := "") -> Dictionary:
	var node := Node3D.new()
	add_child(node)
	var names: Array = [kind]
	if not parts.is_empty():
		names = [Bugs._chassis(parts, chassis) + "_body"]
		for slot in parts:
			names.append(parts[slot] + "_" + slot)
	var b := {"node": node, "key": key, "legs": [], "wings": [], "claws": [], "meshes": [], "flash": false, "limbs": [], "stride": 0.0}
	for name in names:
		var slot: String = name.get_slice("_", name.get_slice_count("_") - 1) if "_" in name else ""
		var piece := _model(name)
		if piece == null:
			continue
		node.add_child(piece)
		for mesh in piece.find_children("*", "MeshInstance3D", true, false):
			b.meshes.append(mesh)
			var label := String(mesh.name)
			if not label.contains("Wing"):
				Rig.limb(b, mesh, slot)
			if label.contains("Wing"):
				b.wings.append(mesh)
			elif label.contains("Leg"):
				b.legs.append(mesh)
			elif label.contains("Claw") or label.contains("Jaw"):
				b.claws.append(mesh)
	return b


func _pose(a, b: Dictionary, watcher) -> void:
	var node: Node3D = b.node
	var size: float = BUG
	if a.kind == "errand":
		size *= 0.5
	elif a.kind in ENEMIES:
		size = a.radius / 20.0 * Bugs.MONSTER_SCALE * S  # as big as its flat sprite
	node.scale = Vector3.ONE * size
	node.position = Vector3(a.pos.x * S, a.lift * S + _floor_at(a.pos) + 0.28, a.pos.y * S + _shift(a.pos))
	node.rotation.y = -(a.look.angle() + PI / 2.0)  # models face -Z
	var concealed: bool = a.team != watcher.team and ((a.cloak_t > 0.0 and a.pos.distance_to(watcher.pos) > 95.0)
		or (map.glow != null and a.hidden and a.pos.distance_to(watcher.pos) > Brain.HIDDEN_SIGHT))
	node.visible = not (a == arena.watched() and arena.camera_mode() == 2) and not concealed and not a.under and not a.buried
	var walking: bool = a.move != Vector2.ZERO
	var t: float = a.anim
	var ride: Vector3 = Rig.pose(a, b, get_process_delta_time())
	node.position.y += ride.x * size / BUG
	node.basis = Basis(Vector3.UP, node.rotation.y) * Basis(Vector3.RIGHT, ride.z) * Basis(Vector3.BACK, ride.y) * Basis.from_scale(Vector3.ONE * size)
	for i in b.wings.size():
		b.wings[i].rotation.z = sin(t * (30.0 if walking else 4.0) + i) * (0.12 if walking else 0.03) * (-1.0 if i % 2 else 1.0)
	var hurt: bool = a.hurt_t > 0.0
	if hurt != b.flash:
		b.flash = hurt
		for mesh in b.meshes:
			mesh.material_overlay = flash_mat if hurt else null


## Borrowed pieces are dyed the creature's own colour, as their flat sprites are: shadow, middle, light.
const DYES := {
	"cricket": [Color8(45, 26, 14), Color8(150, 101, 58), Color8(245, 208, 150)],
	"lacewing": [Color8(20, 60, 45), Color8(106, 200, 138), Color8(232, 255, 240)],
	"clicker": [Color8(14, 18, 44), Color8(66, 78, 132), Color8(205, 214, 255)],
	"tumbler": [Color8(70, 26, 10), Color8(222, 122, 50), Color8(255, 224, 160)],
	"marshal": [Color8(70, 46, 6), Color8(224, 176, 48), Color8(255, 244, 180)],
	"needlewing": [Color8(48, 14, 70), Color8(166, 86, 204), Color8(245, 210, 255)],
	"fiddler": [Color8(66, 12, 10), Color8(226, 66, 44), Color8(255, 196, 150)],
	"hermit": [Color8(70, 24, 16), Color8(214, 92, 62), Color8(255, 214, 170)],
	"trapdoor": [Color8(34, 24, 58), Color8(118, 92, 164), Color8(232, 214, 255)],
	"lure": [Color8(28, 14, 52), Color8(108, 72, 150), Color8(240, 190, 226)],
	"orchid": [Color8(105, 28, 68), Color8(232, 128, 178), Color8(255, 240, 246)],
}


## One picture's model as plain meshes, with its colours changed once, the first time it is wanted.
func _sprite(key: String) -> Dictionary:
	if sprites.has(key):
		return sprites[key]
	var scene: PackedScene = load("res://models/sprites/%s.glb" % key.replace("/", "__"))
	var probe: Node3D = scene.instantiate()
	ModelSkin.dress(probe)
	var low := 0.0
	var foot := 0.0  # how far it reaches towards the bottom of the screen: its feet, stood on end
	var parts: Array = []
	for mesh in probe.find_children("*", "MeshInstance3D", true, false):
		var local := Transform3D.IDENTITY
		var up: Node = mesh
		while up != probe:
			local = up.transform * local
			up = up.get_parent()
		low = minf(low, (local * mesh.mesh.get_aabb()).position.y)
		foot = maxf(foot, (local * mesh.mesh.get_aabb()).end.z)
		var copy: Mesh = mesh.mesh.duplicate()
		for i in copy.get_surface_count():
			var mat := _dyed(key, copy.surface_get_material(i))
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED  # mirrored limbs turn their faces inside out
			copy.surface_set_material(i, mat)
		parts.append([copy, local])
	probe.free()
	sprites[key] = {"low": low, "foot": foot, "parts": parts}
	return sprites[key]


func _dyed(key: String, from: Material) -> StandardMaterial3D:
	var mat: StandardMaterial3D = from.duplicate() if from is StandardMaterial3D else StandardMaterial3D.new()
	mat.roughness = 0.75
	var who := key.split("/")[0]
	var grey := who == "kit" or who == "critter_ant"  # pale grey, to be tinted by the colony's colour
	var gold := who == "emperor" and not key.ends_with("wing")
	if key == "boss_thunder" or who == "thunder":
		mat.albedo_color = Color(0.62, 0.85, 1.12)
	if key == "clicker/ready" or key == "boss_islander/island":
		mat.emission_enabled = true
		mat.emission = Color(0.22, 0.24, 0.3) if who == "clicker" else Color(0.1, 0.16, 0.06)
	if mat.albedo_texture == null or not (DYES.has(who) or grey or gold):
		return mat
	var img: Image = mat.albedo_texture.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var lum := c.get_luminance()
			if grey:
				var v := minf(1.0, lum * 1.6)
				c = Color(v, v, v, c.a)
			elif gold:
				var high := maxf(c.r, maxf(c.g, c.b))
				if high - minf(c.r, minf(c.g, c.b)) < 0.16 and high > 0.16:
					var v := (c.r + c.g + c.b) / 3.0
					c = Color(minf(1.0, v * 1.7), minf(1.0, v * 1.3), v * 0.5, c.a)
			else:
				var shades: Array = DYES[who]
				lum = minf(1.0, lum * 1.2)
				var split := 0.41
				c = shades[0].lerp(shades[1], lum / split) if lum < split else shades[1].lerp(shades[2], (lum - split) / (1.0 - split))
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	return mat


## Stands a model wherever the flat drawing wanted a sprite: every creature, boss, plant and landmark
## keeps the movement its own drawing code gives it. All the copies of one model in one colour are
## drawn together, so that hundreds of ants cost about as much as one.
func _sync_stamps() -> void:
	var placed := {}  # "key colour" -> [key, colour, transforms]
	var order := 0
	for canvas in Bugs.world3d:
		if not is_instance_valid(canvas):
			continue
		var beyond: bool = canvas.get_parent() == behind
		for s in Bugs.world3d[canvas]:
			var key: String = s[0]
			var xf: Transform2D = s[1]
			var light: Color = s[2]
			var id := key + light.to_html(false)
			if not placed.has(id):
				placed[id] = [key, light, []]
			var tall := sqrt(absf(xf.determinant()))
			var ground: float = -DEEP if beyond else _floor_at(xf.origin)
			order += 1
			if close_view and key == "prop_practice_dummy/top":
				# Stood on end and turned to you: flat on its back it reads as a fallen log.
				var toward: Vector2 = arena.watched().pos - xf.origin
				var up := Basis(Vector3.UP, atan2(toward.x, toward.y)) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(xf.x.length(), tall, xf.y.length()) * S)
				placed[id][2].append(Transform3D(up, Vector3(xf.origin.x * S, ground + float(_sprite(key).foot) * xf.y.length() * S, xf.origin.y * S)))
				continue
			placed[id][2].append(Transform3D(Basis(Vector3(xf.x.x, 0, xf.x.y) * S, Vector3(0, tall * S, 0), Vector3(xf.y.x, 0, xf.y.y) * S),
				Vector3(xf.origin.x * S, ground + float(s[3]) - float(_sprite(key).low) * tall * S + 0.01 + order * 0.0004, xf.origin.y * S + _shift(xf.origin))))
	for id in placed:
		if not stamped.has(id):
			stamped[id] = _batch(placed[id][0], placed[id][1])
		var spots: Array = placed[id][2]
		var parts: Array = _sprite(placed[id][0]).parts
		for p in parts.size():
			var many: MultiMesh = stamped[id][p].multimesh
			if many.instance_count < spots.size():
				many.instance_count = spots.size() + 8
			many.visible_instance_count = spots.size()
			for i in spots.size():
				many.set_instance_transform(i, spots[i] * parts[p][1])
			stamped[id][p].visible = true
	for id in stamped:
		if not placed.has(id):
			for node in stamped[id]:
				node.visible = false


func _batch(key: String, light: Color) -> Array:
	var out: Array = []
	for part in _sprite(key).parts:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		var mesh: Mesh = part[0]
		if light != Color.WHITE:
			mesh = mesh.duplicate()
			for i in mesh.get_surface_count():
				var mat: StandardMaterial3D = mesh.surface_get_material(i).duplicate()
				mat.albedo_color = mat.albedo_color * Color(light, 1.0)
				mesh.surface_set_material(i, mat)
		many.mesh = mesh
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		scenery.add_child(node)
		out.append(node)
	return out


## Only its own canvases: a new round's view may already have listed its own.
func _exit_tree() -> void:
	for canvas in Bugs.world3d.keys():
		if not is_instance_valid(canvas) or canvas == arena or canvas.get_parent() == paint or canvas.get_parent() == behind or canvas.get_parent() == arena:
			Bugs.world3d.erase(canvas)
