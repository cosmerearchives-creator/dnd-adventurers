extends Control
## The Great Wilds' full-screen map: only what you have uncovered, your own markers, travel back to
## landmarks you have found, and a place to be guided to. Controller, mouse, touch and keyboard.

const Maps = preload("res://maps.gd")
const World = preload("res://world.gd")
const First = preload("res://firstmeadow.gd")
const Regions = preload("res://regions.gd")
const Discovery = preload("res://discovery.gd")
const Run = preload("res://run.gd")
const Factions = preload("res://factions.gd")

const REACH := 420.0   # how near the cursor must be to pick something
const MARKS := 8
const BUTTONS := ["Marker", "Guide me", "Travel", "Journal", "Close"]

var arena
var cursor := Vector2.ZERO
var land: Dictionary
var note := ""
var fog_pic: ImageTexture


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	land = arena.area_def()
	cursor = arena.me.pos
	var w: Dictionary = arena.world_state()
	var size_in := World.fog_size(arena.area)
	var img := Image.create(size_in.x, size_in.y, false, Image.FORMAT_RGBA8)
	for y in size_in.y:
		for x in size_in.x:
			var seen: bool = w.fog.length() == size_in.x * size_in.y and w.fog[y * size_in.x + x] == "1"
			var at: Vector2 = (Vector2(x, y) + Vector2(0.5, 0.5)) * World.FOG - land.half
			var tint: Color = [Color("7f9a45"), Color("a98f45"), Color("4d7a58"), Color("82689a"),
				Color("4a7038"), Color("7a6038"), Color("6d4a78"), Color("2f6a5c"),
				Color("2c6470"), Color("4a6a50"), Color("2a4868"), Color("4a3f78")][Regions.district(arena.area, at)]
			img.set_pixel(x, y, tint if seen else Color(0.09, 0.11, 0.09))
	fog_pic = ImageTexture.create_from_image(img)


func _process(delta: float) -> void:
	var push := Vector2.ZERO
	for pad in Input.get_connected_joypads():
		var stick := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		if stick.length() > 0.25:
			push += stick
		push += Vector2(float(Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_LEFT)),
			float(Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_DOWN)) - float(Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_UP)))
	for pair in [[KEY_A, Vector2.LEFT], [KEY_D, Vector2.RIGHT], [KEY_W, Vector2.UP], [KEY_S, Vector2.DOWN],
			[KEY_LEFT, Vector2.LEFT], [KEY_RIGHT, Vector2.RIGHT], [KEY_UP, Vector2.UP], [KEY_DOWN, Vector2.DOWN]]:
		if Input.is_physical_key_pressed(pair[0]):
			push += pair[1]
	if push != Vector2.ZERO:
		cursor = (cursor + push.limit_length(1.0) * 3800.0 * delta).clamp(-land.half, land.half)
		note = ""
	queue_redraw()


func _input(event: InputEvent) -> void:
	var act := ""
	if event is InputEventKey and event.pressed and not event.echo:
		act = {KEY_ENTER: "Marker", KEY_SPACE: "Marker", KEY_G: "Guide me", KEY_T: "Travel", KEY_J: "Journal", KEY_M: "Close"}.get(event.physical_keycode, "")
	elif event is InputEventJoypadButton and event.pressed:
		act = {JOY_BUTTON_A: "Marker", JOY_BUTTON_Y: "Guide me", JOY_BUTTON_X: "Travel", JOY_BUTTON_RIGHT_SHOULDER: "Journal", JOY_BUTTON_BACK: "Close"}.get(event.button_index, "")
	if act != "":
		get_viewport().set_input_as_handled()
		do(act)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if frame().has_point(event.position):
			cursor = to_world(event.position)
	elif event is InputEventMouseButton and event.pressed:
		for i in BUTTONS.size():
			if button_rect(i).has_point(event.position):
				do(BUTTONS[i])
				return
		if frame().has_point(event.position):
			cursor = to_world(event.position)
			note = ""
			if event.button_index == MOUSE_BUTTON_RIGHT:
				do("Marker")


func do(act: String) -> void:
	var w: Dictionary = arena.world_state()
	match act:
		"Close":
			arena.toggle_pause()
		"Marker":
			var marks: Array = w.get("marks", [])
			for i in marks.size():
				if Vector2(marks[i][0], marks[i][1]).distance_to(cursor) < REACH * 0.6:
					marks.remove_at(i)
					w.marks = marks
					note = "Marker taken off."
					return
			if marks.size() >= MARKS:
				marks.pop_front()
			marks.append([roundf(cursor.x), roundf(cursor.y)])
			w.marks = marks
			note = "Marker placed."
			Run.save(arena)
		"Journal":
			arena.open_journal()
		"Guide me":
			w.tracked = ""  # your own choice replaces the quest you were following
			var goal = _picked()
			if goal == null:
				goal = {"name": "the spot", "at": cursor}
			var now: Array = w.get("guide", [])
			if not now.is_empty() and Vector2(now[0], now[1]).distance_to(goal.at) < 40.0:
				w.guide = []
				note = "Guide off."
			else:
				w.guide = [goal.at.x, goal.at.y]
				note = "Guiding you to %s." % goal.name
			Run.save(arena)
		"Travel":
			var goal = null
			for one in Discovery.waypoints(land, w):
				if one.at.distance_to(cursor) < REACH and (goal == null or one.at.distance_to(cursor) < goal.at.distance_to(cursor)):
					goal = one
			if goal == null:
				note = "Point at Buttercup Hollow or a landmark you have found."
			elif arena.net == "client":
				note = "Only the host can lead the party there."
			elif not Run.calm(arena):
				note = "You cannot travel with foes upon you."
			else:
				arena.toggle_pause()
				arena.move_party(goal.at)
				arena.banner = goal.name
				arena.banner_t = 2.5


## The marker or travel point under the cursor, or null.
func _picked():
	var w: Dictionary = arena.world_state()
	var choices: Array = Discovery.waypoints(land, w)
	for m in w.get("marks", []):
		choices.append({"name": "your marker", "at": Vector2(m[0], m[1])})
	var best = null
	for one in choices:
		if one.at.distance_to(cursor) < REACH and (best == null or one.at.distance_to(cursor) < best.at.distance_to(cursor)):
			best = one
	return best


func frame() -> Rect2:
	var room := Vector2(size.x - 40.0, size.y - 190.0)
	var k: float = minf(room.x / land.half.x, room.y / land.half.y) / 2.0
	var box: Vector2 = land.half * 2.0 * k
	return Rect2(Vector2((size.x - box.x) / 2.0, 62.0), box)


func to_map(p: Vector2) -> Vector2:
	return frame().position + (p + land.half) / (land.half * 2.0) * frame().size


func to_world(p: Vector2) -> Vector2:
	return (p - frame().position) / frame().size * land.half * 2.0 - land.half


func button_rect(i: int) -> Rect2:
	var wide := 180.0
	return Rect2(Vector2(size.x / 2.0 + (i - 2.5) * (wide + 14.0) + 7.0, size.y - 68.0), Vector2(wide, 56.0))


func _known(w: Dictionary, p: Vector2) -> bool:
	var size_in := World.fog_size(arena.area)
	var c := Vector2i(((p + land.half) / World.FOG).floor()).clamp(Vector2i.ZERO, size_in - Vector2i.ONE)
	return w.fog.length() == size_in.x * size_in.y and w.fog[c.y * size_in.x + c.x] == "1"


func _words(at: Vector2, text: String, px: int, colour: Color, wide: float, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := ThemeDB.fallback_font
	var from := at - Vector2(wide / 2.0, 0) if align == HORIZONTAL_ALIGNMENT_CENTER else at
	draw_string_outline(font, from, text, align, wide, px, 6, Color(0, 0, 0, 0.85))
	draw_string(font, from, text, align, wide, px, colour)


func _draw() -> void:
	var w: Dictionary = arena.world_state()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.03, 0.93))
	var box := frame()
	draw_texture_rect(fog_pic, box, false)
	for path in land.paths:  # a trail shows as far as you have walked it
		for i in 12:
			var a: Vector2 = path[0].lerp(path[1], i / 12.0)
			var b: Vector2 = path[0].lerp(path[1], (i + 1) / 12.0)
			if _known(w, a) and _known(w, b):
				draw_line(to_map(a), to_map(b), Color(0.93, 0.85, 0.6, 0.7), 3.0)
	draw_rect(box, Color(0.7, 0.75, 0.5), false, 2.0)
	_words(Vector2(size.x / 2.0, 42.0), Regions.LANDS[arena.area].name, 34, Color(1.0, 0.9, 0.55), 600.0)
	for district in range(Regions.base(arena.area), Regions.base(arena.area) + 4):
		var middle := Vector2(3600.0 if district % 2 else -3600.0, -3900.0 if district % 4 >= 2 else 4400.0)
		var all: Array = Discovery.wanted(land.finds, district)
		var have: int = all.filter(func(id): return Discovery.found(w, id)).size()
		_words(to_map(middle), "%s  %d/%d" % [Regions.DISTRICTS[district], have, all.size()], 19, Regions.PETALS[district].lightened(0.35), 340.0)
	for site in land.sites:
		if w.seen.has(site.id):
			var p := to_map(site.at)
			draw_circle(p, 5.0, Color(0.1, 0.1, 0.08))
			draw_circle(p, 3.5, Color(0.45, 0.45, 0.4) if w.chests.has(site.id) or w.used.has(site.id) else Color(0.98, 0.94, 0.7))
			if site.at.distance_to(cursor) < REACH:
				_words(p + Vector2(0, -10), site.name, 17, Color.WHITE, 320.0)
		elif site.lair or site.major:  # great places are talked of before they are seen
			arena.hud_draw_petal(self, to_map(site.at), Color(1.0, 0.55, 0.75, 0.55))
	for one in land.finds.burrows:
		if Discovery.found(w, one.id):
			draw_dashed_line(to_map(one.ends[0]), to_map(one.ends[1]), Color(0.55, 0.35, 0.2, 0.8), 2.0, 7.0)
			for p in one.ends:
				draw_circle(to_map(p), 6.0, Color(0.05, 0.03, 0.02))
	for one in land.finds.landmarks:
		if Discovery.found(w, one.id):
			var p := to_map(one.at)
			var shape := PackedVector2Array([p + Vector2(0, -13), p + Vector2(9, 6), p + Vector2(-9, 6)])
			draw_colored_polygon(shape, Regions.PETALS[one.district])
			draw_polyline(PackedVector2Array([shape[0], shape[1], shape[2], shape[0]]), Color.BLACK, 2.0)
			_words(p + Vector2(0, 23), one.name, 15, Color(0.95, 0.95, 0.9), 240.0)
	for village in land.towns:
		if Discovery.found(w, "town %d" % village.i):
			var p := to_map(village.at)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 7), p + Vector2(-8, -2), p + Vector2(0, -10), p + Vector2(8, -2), p + Vector2(8, 7)]), Color(1.0, 0.82, 0.45))
			_words(p + Vector2(0, 24), village.name, 15, Color(1.0, 0.88, 0.6), 240.0)
	for district in range(Regions.base(arena.area), Regions.base(arena.area) + 4):
		var held: String = Factions.holder(w, district)
		if held != "":
			var middle := Vector2(3600.0 if district % 2 else -3600.0, -3900.0 if district % 4 >= 2 else 4400.0)
			_words(to_map(middle) + Vector2(0, 20), Factions.COLONIES[held].name, 15, Factions.COLONIES[held].color, 340.0)
	var raid: Dictionary = Factions.state(w).raid
	if not raid.is_empty() and raid.region == arena.area:
		for village in land.towns:
			if village.i == int(raid.village):
				draw_arc(to_map(village.at), 19.0, 0, TAU, 24, Color(1.0, 0.3, 0.25), 4.0)
				_words(to_map(village.at) + Vector2(0, -24), "Under attack!", 16, Color(1.0, 0.5, 0.4), 240.0)
	if arena.area_def().towns.size() > 1:
		var cart: Vector2 = Factions.caravan_at(arena.area_def().towns, arena.sky.clock(arena))
		if _known(w, cart):
			draw_circle(to_map(cart), 6.0, Color.BLACK)
			draw_circle(to_map(cart), 4.5, Factions.CARAVAN[2])
	var marks: Array = w.get("marks", [])
	for i in marks.size():
		var p := to_map(Vector2(marks[i][0], marks[i][1]))
		draw_line(p, p + Vector2(0, -18), Color.BLACK, 4.0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -20), p + Vector2(15, -15), p + Vector2(0, -9)]), Color(1.0, 0.35, 0.3))
	var guide: Array = w.get("guide", [])
	if not guide.is_empty():
		draw_arc(to_map(Vector2(guide[0], guide[1])), 15.0, 0, TAU, 24, Color(0.5, 1.0, 0.9), 3.0)
	for m in arena.party_view():
		if not m.you:
			draw_circle(to_map(m.p), 5.0, m.c)
	var you := to_map(arena.me.pos)
	var way: Vector2 = arena.me.look
	draw_colored_polygon(PackedVector2Array([you + way * 13.0, you + way.rotated(2.4) * 10.0, you + way.rotated(-2.4) * 10.0]), Color.BLACK)
	draw_colored_polygon(PackedVector2Array([you + way * 10.0, you + way.rotated(2.4) * 7.0, you + way.rotated(-2.4) * 7.0]), Color(0.45, 0.75, 1.0))
	var c := to_map(cursor)
	draw_arc(c, 11.0, 0, TAU, 20, Color.WHITE, 2.0)
	for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + d * 7.0, c + d * 18.0, Color.WHITE, 2.0)
	var hint := "Pad: A marker, Y guide, X travel, RB journal, B close.  Keys: Enter, G, T, J, M."
	_words(Vector2(size.x / 2.0, size.y - 84.0), note if note != "" else hint, 19, Color(1.0, 0.92, 0.7) if note != "" else Color(0.75, 0.78, 0.7), size.x - 40.0)
	for i in BUTTONS.size():
		var r := button_rect(i)
		draw_rect(r, Color(0.16, 0.2, 0.13))
		draw_rect(r, Color(0.7, 0.75, 0.5), false, 2.0)
		_words(r.get_center() + Vector2(0, 9), BUTTONS[i], 26, Color.WHITE, r.size.x)
