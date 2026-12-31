extends RefCounted
## The Bloom's visual relief never changes a spell's level or the navigation grid.
const World = preload("res://world.gd")
const Regions = preload("res://regions.gd")
const Wilds = preload("res://wilds3d.gd")
const Town = preload("res://town.gd")
var towns: Array = []  # villages: level, trodden ground
var pools: Array = []  # springs and shrines: nothing grows there
const Grass = preload("res://grass.gd")
## Grass by district: colour and how tall it grows.
const GRASS := [[Color(1.0, 1.0, 0.9), 1.0], [Color(1.3, 1.05, 0.6), 1.15], [Color(0.65, 0.85, 0.75), 1.45], [Color(1.05, 0.85, 1.15), 0.9],
	[Color(0.55, 0.8, 0.45), 1.1], [Color(0.85, 0.65, 0.4), 0.8], [Color(0.75, 0.55, 0.85), 0.7], [Color(0.45, 0.8, 0.65), 1.3],
	[Color(0.4, 0.75, 0.7), 1.5], [Color(0.55, 0.8, 0.6), 1.35], [Color(0.35, 0.6, 0.62), 1.2], [Color(0.45, 0.55, 0.85), 1.25]]
var wild: RefCounted
const S := 0.02
const SHEAR := 0.577350269 # cotangent of the overhead camera pitch
var horizon := ShaderMaterial.new()
var far_plane: MeshInstance3D
var half_size: Vector2
var region := 0  # the region's first district
var grid_size: Vector2i
var field: Image
var logs: Array
const BARK := """
shader_type spatial;
uniform vec3 wood : source_color;
varying vec3 local;
void vertex(){ local = VERTEX; }
void fragment(){
	float x = local.x * 6.4;
	float y = local.z + 0.08*sin(x*3.1+local.z*4.0) + 0.035*sin(x*7.0);
	float grain = sin(y*32.0+x*1.5)*0.09 + sin(y*109.0+x*2.0)*0.05;
	float split = smoothstep(0.88,1.0,sin(23.0*y+x)) * smoothstep(0.1,0.8,cos(x*3.0));
	ALBEDO = wood * (0.8+grain-0.36*split);
	ROUGHNESS = 0.95;
}
"""
var roofs := Node3D.new()
var beds := {}
var towers := []
var boom := 2.6
var trails := {}
var grass: RefCounted
var perspective := -1


func build(v, land: Dictionary) -> void:
	# Keep cliffs, shafts, entrance lips and log walls on their authored datum.
	half_size = land.half
	region = int(land.get("base", 0))
	grid_size = Vector2i(half_size / 10) + Vector2i.ONE
	field = Image.create(grid_size.x, grid_size.y, false, Image.FORMAT_RF)
	logs = land.logs
	field.fill(Color.WHITE)
	for f in land.f + land.links:
		if f.has("box"):
			_level(f.box)
		elif f.has("a"):
			_level(Rect2(f.a, Vector2.ZERO).expand(f.b).grow(22))
		elif f.t in ["leaves", "tree"]:
			_level(Rect2(f.p, Vector2.ZERO).grow(f.r))
		elif f.t == "spring":
			# Water lies level: the ground round a spring is flat.
			_level(Rect2(f.p, Vector2.ZERO).grow(f.r * 1.1))
			pools.append(f)
	for spot in land.get("spots", []):
		if spot.kind == "shrine":
			_level(Rect2(spot.at, Vector2.ZERO).grow(75))
			pools.append({"p": spot.at, "r": 68.0})
	for mid in logs:
		_level(Rect2(mid - Vector2(180, 135), Vector2(360,270)))
	towns = land.get("towns", [])
	for village in towns:
		_level(Rect2(village.at, Vector2.ZERO).grow(Town.RADIUS))
	for y in grid_size.y:
		for x in grid_size.x:
			var h := rise(Vector2(x,y) * 20.0 - half_size)
			field.set_pixel(x,y,Color(h * field.get_pixel(x,y).r, 0, 0))
	v.ground_mat.set_shader_parameter("hills", ImageTexture.create_from_image(field))
	_distant_ground(v)
	v.scenery.add_child(roofs)
	for mid in logs:
		_tunnel(v, mid)
	grass = Grass.new()
	for path in land.paths:
		for key in World.Maps.chunks_in(Rect2(path[0],Vector2.ZERO).expand(path[1]).grow(74)):
			if not trails.has(key):
				trails[key] = []
			trails[key].append(path)
	# Each spire grows out of a solid boulder. Pick one per region.
	var occupied := {}
	for f in land.f:
		if f.t != "rock" or f.r < 38:
			continue
		var cell := Vector2i(((f.p + half_size) / Vector2(1550,1350)).floor())
		if occupied.has(cell):
			continue
		occupied[cell] = true
		_spire(v, f.p, cell.x + 2 * cell.y)
	if half_size == World.First.HALF:
		wild = Wilds.new()
		wild.build(v, land)


# Beyond the moving paint viewport only the silhouette and a muted base
# colour are needed. Use the same height samples so the junction stays closed.
func _distant_ground(v) -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform sampler2D terrain : filter_linear, repeat_disable;
uniform vec2 center;
varying vec2 at;
void vertex() {
	at = VERTEX.xz;
	VERTEX.y = textureLod(terrain, at / (0.4 * vec2(textureSize(terrain, 0))) + vec2(0.5), 0.0).r - 0.045;
}
void fragment() {
	vec2 gap = abs(at - center);
	if (max(gap.x,gap.y) < 23.7) { discard; }
	ALBEDO = vec3(0.22,0.36,0.12);
}
"""
	horizon.shader = shader
	horizon.set_shader_parameter("terrain",v.ground_mat.get_shader_parameter("hills"))
	var plane := PlaneMesh.new()
	plane.size = half_size * 2 * S
	plane.subdivide_width = int(half_size.x / 20) - 1
	plane.subdivide_depth = int(half_size.y / 20) - 1
	far_plane = v._add(plane,horizon,Vector3.ZERO,v.scenery)
	far_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far_plane.extra_cull_margin = 2


func _level(box: Rect2) -> void:
	var lo := Vector2i(((box.position + half_size) / 20).floor()) - Vector2i(12,12)
	var hi := Vector2i(((box.end + half_size) / 20).ceil()) + Vector2i(12,12)
	for y in range(maxi(lo.y,0), mini(hi.y,grid_size.y)):
		for x in range(maxi(lo.x,0), mini(hi.x,grid_size.x)):
			var d := ((Vector2(x,y) * 20 - half_size - box.get_center()).abs() - box.size * 0.5).max(Vector2.ZERO)
			field.set_pixel(x,y,Color(minf(field.get_pixel(x,y).r, smoothstep(38,225,d.length())),0,0))


## The lie of the meadow's hills at a map point, before cliffs and buildings level it. The weather
## asks this too, to find the hollows that rain collects in.
static func rise(p: Vector2) -> float:
	var m := p * S
	return 1.12 * sin(m.x * 0.23 + sin(m.y * 0.27)) * cos(m.y * 0.32) + 0.48 * sin(m.x * 0.48 + m.y * 0.19)


func height_at(p: Vector2) -> float:
	var uv := ((p + half_size) / 20).clamp(Vector2.ZERO, Vector2(grid_size) - Vector2(1.001,1.001))
	var x := int(uv.x)
	var y := int(uv.y)
	return lerpf(lerpf(field.get_pixel(x,y).r, field.get_pixel(x+1,y).r, uv.x-x),
		lerpf(field.get_pixel(x,y+1).r, field.get_pixel(x+1,y+1).r, uv.x-x), uv.y-y)


func ceiling(p: Vector2) -> float:
	for mid in logs:
		var d: Vector2 = (p-mid).abs()
		if d.x <= World.LOG_LENGTH * 0.5 + 8 and d.y < 115:
			return 0.58 + 3.07 * sqrt(maxf(0, 1.0 - pow(d.y / World.LOG_RADIUS, 2)))
	return INF


func hits_roof(p: Vector2, y: float) -> bool:
	return y > ceiling(p) - 0.25


func ease_boom(limit: float, dt: float) -> float:
	boom = minf(limit, boom + dt * 5)
	return boom


func follow(v, close: bool) -> void:
	# Ground painting and the grass above it share the same residency window.
	for key in beds.keys():
		if not v.arena.ground_tiles.has(key):
			beds[key].queue_free()
			beds.erase(key)
	for key in v.arena.ground_tiles:
		if not beds.has(key):
			_flora(v, key, close)
	if wild:
		wild.follow(v.arena.ground_tiles.keys(), v.arena.watched().pos if close else v.arena.cam.position, close)
	grass.follow(v.ground_mat, 0.0 if close else SHEAR)
	if perspective == int(close):
		return
	perspective = int(close)
	roofs.visible = close
	far_plane.visible = close
	for bed in beds.values():
		for child in bed.get_children():
			# A second node of one name is renamed by the engine, so ask how the name starts.
			child.visible = ("Hills" in child.name) if close else ("Overhead" in child.name)
	for entry in towers:
		var node: Node3D = entry[0]
		var pos: Vector2 = entry[1]
		node.position.y = height_at(pos)
		node.position.z = pos.y*S + (0.0 if close else node.position.y*SHEAR)
		node.scale = Vector3.ONE * (1.0 if close else 0.18)


func _tunnel(v, mid: Vector2) -> void:
	# Longitudinal bark staves with a thick exposed end grain at both mouths.
	var root := Node3D.new()
	roofs.add_child(root)
	root.position = Vector3(mid.x*S,0,mid.y*S)
	var mesh := BoxMesh.new()
	var surface := Shader.new()
	surface.code = BARK
	var fronds := []
	var count := 21
	for i in count:
		var angle := PI * (i + 0.5) / count
		var normal := Vector3(0,sin(angle)/3.07,cos(angle)/2.1).normalized()
		var at := Vector3(0,0.55 + 3.07*sin(angle),2.1*cos(angle))
		var col := Color("62351e").lerp(Color("ad6d38"), fposmod(i*0.618,1.0))
		var bark := ShaderMaterial.new()
		bark.shader = surface
		bark.set_shader_parameter("wood", col)
		var plank: Node3D = v._add(mesh,bark,at,root)
		plank.rotation.x = atan2(normal.z,normal.y)
		plank.scale = Vector3(World.LOG_LENGTH*S,0.24,0.52)
		if i == 0 or i == count-1:
			# Seat both lower edges in the soil, including the seams between logs.
			var foot: Node3D = v._add(mesh,bark,Vector3(0,0.39,at.z),root)
			foot.scale = Vector3(World.LOG_LENGTH*S,0.82,0.38)
		for side in [-1,1]:
			var end: Node3D = v._add(mesh,v._mat(col.lightened(0.27)),at + Vector3.RIGHT * side * 3.2,root)
			end.rotation.x = plank.rotation.x
			end.scale = Vector3(0.09 + 0.003*(i%2),0.31,0.52)
			if i < 3 or i > 17 or i % 5 == 0:
				continue
			for k in 4:
				var h := 0.23 + 0.36 * absf(sin(i*5.7+k))
				var xf: Transform3D = v._at(Vector2(side*3.28,at.z+0.11*k),at.y+0.15, k*2.4, PI + 0.3*sin(i), Vector3(h,h,h))
				fronds.append([xf,Color.WHITE])
	v._many(v._blade(0.15,0.42,Color("30521d"),Color("accf42")),v._mat(Color.WHITE,0.8,true),fronds,root)


func _flora(v, key: Vector2i, close: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("bloom grass %d %d" % [key.x,key.y])
	var root := Node3D.new()
	v.scenery.add_child(root)
	beds[key] = root
	# Where grass does well: the same field for every bed, so that stands run across their edges.
	var rich := FastNoiseLite.new()
	rich.seed = 1207
	rich.frequency = 0.0042
	var near := []  # by kind: [transform, colour] for the close views
	var far := []   # and, slid along the line of sight, for the overhead one
	for k in 5:
		near.append([])
		far.append([])
	var shadows := [[],[]]
	var share: float = Game.plant_share() * [0.35, 0.65, 1.0][Game.choice("quality")]  # lusher the better the setting
	for i in int(4200 * share):
		var p := (Vector2(key) + Vector2(rng.randf(),rng.randf())) * World.Maps.CHUNK
		var tall := i % 6 == 0
		var thick := rich.get_noise_2dv(p)
		# Tall tufts keep to the stands; short turf spreads further and thins out into bare soil.
		if rng.randf() > (smoothstep(0.0, 0.35, thick) if tall else smoothstep(-0.32, 0.12, thick)):
			continue
		if trails.get(key, []).any(func(t): return Geometry2D.get_closest_point_to_segment(p,t[0],t[1]).distance_to(p) < 74):
			continue
		if ceiling(p) < INF or v.map.solid_at(p,12) != null or v.map.height(p) != 0 or towns.any(func(t): return t.at.distance_to(p) < Town.RADIUS):
			continue
		if pools.any(func(q): return q.p.distance_to(p) < q.r * 1.15):
			continue
		var tone := Color.WHITE
		var stretch := 1.0
		var petals := Color("ffd0e4")
		if wild:
			var here: Array = GRASS[World.First.district(p) + region]
			tone = Color.WHITE.lerp(here[0], 0.55)
			stretch = here[1]
			petals = Wilds.PETALS_HERE[World.First.district(p) + region]
		var kind := Grass.SHORT
		var h := rng.randf_range(0.1,0.18)
		if tall:
			var roll := rng.randf()
			kind = Grass.SEEDED if roll < 0.13 else Grass.FLOWERS if roll < 0.19 else Grass.DRY if roll < 0.25 else Grass.TALL
			# Highest in the middle of a stand, shorter toward its edge.
			h = rng.randf_range(0.2,0.34) * (0.7 + smoothstep(0.1, 0.55, thick)) * stretch
		var h0 := height_at(p)
		var turn := rng.randf() * TAU
		var xf := Transform3D(Basis(Vector3.UP,turn) * Basis.from_scale(Vector3(h,h,h) * (1.0 if tall else 1.25)), Vector3(p.x*S, h0-0.015, p.y*S))
		near[kind].append([xf,tone])
		if tall:
			var over := xf
			over.origin.z += h0*SHEAR
			far[kind].append([over,tone])
		# Its shadow lies along the slope it grows on.
		var east := Vector3(0.4, height_at(p+Vector2(10,0)) - height_at(p-Vector2(10,0)), 0)
		var south := Vector3(0, height_at(p+Vector2(0,10)) - height_at(p-Vector2(0,10)), 0.4)
		var wide := h * (1.15 if tall else 1.6)
		var lie := Basis(east.normalized()*wide, south.cross(east).normalized(), south.normalized()*wide)
		var shadow := Transform3D(lie, Vector3(p.x*S, h0+0.012, p.y*S))
		shadows[1].append([shadow,Color.WHITE])
		if tall:
			shadow.origin.z += h0*SHEAR
			shadows[0].append([shadow,Color.WHITE])
	for layer in 2:
		var sown := [[grass.disc, grass.shade, shadows[layer]]]
		for k in 5:
			sown.append([grass.tufts[k], grass.material, (near if layer else far)[k]])
		for one in sown:
			if one[2].is_empty():
				continue
			v._many(one[0],one[1],one[2],root)
			var made: Node = root.get_child(root.get_child_count()-1)
			made.name = "Hills" if layer else "Overhead"
			made.visible = layer == int(close)


## The district's cast, for moss that belongs to the grass around it.
func tone_at(p: Vector2) -> Color:
	return Color.WHITE.lerp(GRASS[World.First.district(p) + region][0], 0.55) if wild else Color.WHITE


## Earth gathered round the foot of a rock: its shadow, short grass pushing up and a few fallen stones.
func bed_rock(v, rock: Node3D, f: Dictionary, seed_by: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_by
	var wide: float = f.r * S
	var h0 := height_at(f.p)
	var back := Basis(Vector3.UP, -rock.rotation.y)  # laid out in the world, then carried by the rock
	var under := func(off: Vector2) -> Vector3:
		return back * Vector3(off.x * S, height_at(f.p + off) - h0 + 0.05, off.y * S)
	var tufts := []
	var stones := []
	for i in 26:
		var off: Vector2 = Vector2.from_angle(i * 2.399 + rng.randf()) * f.r * rng.randf_range(0.92, 1.45)
		var turn := Basis(Vector3.UP, rng.randf() * TAU)
		if i % 4 == 0:
			var size: float = wide * rng.randf_range(0.07, 0.17)
			stones.append([Transform3D(turn * Basis.from_scale(Vector3(size, size * 0.65, size)), under.call(off)), Color(0.42, 0.41, 0.37)])
		else:
			var size: float = rng.randf_range(0.16, 0.34)
			tufts.append([Transform3D(turn * Basis.from_scale(Vector3.ONE * size), under.call(off) - Vector3(0, 0.02, 0)), tone_at(f.p)])
	v._many(grass.tufts[Grass.TALL], grass.material, tufts, rock)
	v._many(v._pebble(), v._mat(Color.WHITE, 1.0), stones, rock)
	var east := Vector3(0.4, height_at(f.p + Vector2(10, 0)) - height_at(f.p - Vector2(10, 0)), 0).normalized()
	var south := Vector3(0, height_at(f.p + Vector2(0, 10)) - height_at(f.p - Vector2(0, 10)), 0.4).normalized()
	var shadow := MeshInstance3D.new()
	shadow.mesh = grass.disc
	shadow.material_override = grass.shade
	shadow.transform = Transform3D(back * Basis(east * wide * 3.4, south.cross(east).normalized(), south * wide * 3.4), Vector3(0, 0.07, 0))
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rock.add_child(shadow)


func _spire(v, p: Vector2, index: int) -> void:
	var root := Node3D.new()
	v.scenery.add_child(root)
	root.position = Vector3(p.x*S,0,p.y*S)
	towers.append([root,p])
	var woods := region == 4
	var reeds := region == 8
	var h := (11.0 if woods or reeds else 8.0) + (index%4)*1.6
	var stalk := CylinderMesh.new()
	stalk.top_radius = 0.55 if woods else 0.13  # a woodland spire is a trunk
	stalk.bottom_radius = 0.95 if woods else 0.29
	stalk.height = h
	stalk.radial_segments = 10
	var green: Material = v._mat(Color("5a3f2a") if woods else Color("2c6a66") if reeds else Color("608336"))
	v._add(stalk,green,Vector3.UP*h*0.5,root)
	var leaf: Mesh = v._blade(0.19,0.45,Color("325d26"),Color("97c94e"))
	var leaves := []
	for i in 5:
		leaves.append([v._at(Vector2.ZERO,h*(0.24+i*0.115),2.4*i,0.82,Vector3.ONE*2.6), Color.WHITE])
	v._many(leaf,v._mat(Color.WHITE,0.9,true),leaves,root)
	var head := Node3D.new()
	root.add_child(head)
	head.position.y = h
	head.rotation = Vector3(0.83,index*2.4,0)
	var ball := SphereMesh.new()
	ball.radial_segments = 14
	ball.rings = 7
	var tint: Color = [Color("ffe05a"), Color("ff779e"), Color("ede8ff")][index%3]
	if half_size == World.First.HALF:
		tint = Regions.PETALS[World.First.district(p) + region]
	var petals: Material = v._mat(tint)
	var ring := []
	for i in 13:
		var angle := TAU*i/13
		var basis := Basis(Vector3.UP,-angle) * Basis(Vector3.BACK,0.15)
		var xf := Transform3D(basis * Basis.from_scale(Vector3(2.7,0.44,0.96)),Vector3(cos(angle),0,sin(angle))*1.55)
		ring.append([xf,Color.WHITE])
	v._many(ball,petals,ring,head)
	v._add(ball,v._mat(Color("c87119")),Vector3.UP*0.19,head).scale = Vector3(2.15,1.0,2.15)
