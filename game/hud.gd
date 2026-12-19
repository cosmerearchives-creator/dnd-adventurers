extends Control
## Round info, spell buttons, the movement stick and banners.

const Data = preload("res://data.gd")
const World = preload("res://world.gd")
const Maps = preload("res://maps.gd")
const Run = preload("res://run.gd")

var arena


var _stick: Control
var _age := 1.0


func _ready() -> void:
	# The movement stick is cheap and must follow the thumb every frame; the rest of the
	# HUD is text-heavy, so it only refreshes about 20 times a second.
	_stick = Control.new()
	_stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick.draw.connect(_draw_stick)
	add_child(_stick)
	_stick.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_age += delta
	if _age > 0.05:
		_age = 0.0
		queue_redraw()
	_stick.queue_redraw()


func _draw_stick() -> void:
	if arena == null or not arena.touch_mode:
		return
	if arena.radial_open():
		_draw_radial()
	if arena.stick_id < 0:
		return
	_stick.draw_circle(arena.stick_origin, 80, Color(1, 1, 1, 0.08))
	_stick.draw_arc(arena.stick_origin, 80, 0, TAU, 40, Color(1, 1, 1, 0.3), 3.0, true)
	_stick.draw_circle(arena.stick_origin + arena.stick_vec * 70.0, 34, Color(1, 1, 1, 0.4))


func pause_rect() -> Rect2:
	var side := 70.0 if arena != null and arena.touch_mode else 44.0
	return Rect2(get_viewport_rect().size.x - side - 14, 14, side, side)


const MAIN_RADIUS := 78.0
const SMALL_RADIUS := 52.0
const PETAL_RADIUS := 38.0
const PETAL_DIST := 118.0
const KEYS := ["LMB", "E", "RMB", "Space", "Q", "F", "Shift"]
const PAD_KEYS := ["A", "X", "B", "LB", "D-Up", "Y", "RB"]
const BAR_RADIUS := 24.0
const BAR_STEP := 56.0


## The big attack button on a touch screen.
func main_center() -> Vector2:
	return get_viewport_rect().size - Vector2(190, 190)


## Movement and shield buttons on a touch screen.
func small_center(slot: int) -> Vector2:
	var s := get_viewport_rect().size
	if slot == Data.MOVEMENT:
		return s - Vector2(335, 70)
	return s - Vector2(60, 330)


## Where a swipe petal sits around the big button.
func petal_center(slot: int) -> Vector2:
	var dir := Vector2.RIGHT
	match slot:
		Data.MELEE: dir = Vector2.DOWN
		Data.UTILITY: dir = Vector2.LEFT
		Data.ULTIMATE: dir = Vector2.UP
	return main_center() + dir * PETAL_DIST


## What to do until you have won your first part.
func _first_goal(a) -> String:
	if not Run.drops_here(a).is_empty():
		return "Walk onto the parts the rival left and choose one."
	return "Beat the rival bug in the south of the meadow to win a new part." if a.area == "0,1" else "Head south to Low Meadow."


func molt_ready() -> bool:
	return arena.adventure and arena.me.alive and not arena.paused and Run.can_molt(arena.adv)


## The button that appears when your shell is ready to split.
func molt_rect() -> Rect2:
	var s := get_viewport_rect().size
	return Rect2(s.x / 2 - 110, s.y - 150, 220, 66)


## Desktop and controller: a small bar of all seven abilities along the bottom.
func bar_center(slot: int) -> Vector2:
	var s := get_viewport_rect().size
	return Vector2(s.x / 2 + (slot - (Data.SLOTS - 1) * 0.5) * BAR_STEP, s.y - 46)


func _text(p: Vector2, text: String, size_px: int, color: Color, width: float, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, p, text, align, width, size_px, 6, Color(0, 0, 0, color.a * 0.85))
	draw_string(font, p, text, align, width, size_px, color)


func _draw() -> void:
	var a = arena
	if a == null:
		return
	var s := get_viewport_rect().size
	var def: Dictionary = {"name": "Try every ability"} if a.practice else ({"name": "Instar %d  ·  %s" % [Run.instar(a.adv), a.map.title]} if a.adventure else ({"name": "You %d, Rival %d" % [a.duel_score[0], a.duel_score[1]]} if a.duel else Data.ROUNDS[a.round_index]))
	var heading := "Practice Range" if a.practice else ("Adventure" if a.adventure else ("Duel round %d" % (a.duel_round + 1) if a.duel else "Round %d/%d" % [a.round_index + 1, Data.ROUNDS.size()]))
	_text(Vector2(18, 36), heading, 28, Color.WHITE, 260, HORIZONTAL_ALIGNMENT_LEFT)
	_text(Vector2(18, 64), def.name if a.map.title == "" or a.adventure else "%s  ·  %s" % [def.name, a.map.title], 21, Color(1.0, 0.85, 0.5), 420, HORIZONTAL_ALIGNMENT_LEFT)
	var y := 90.0
	for w in a.actors:
		if w.team != 0:
			continue
		_text(Vector2(18, y + 13), w.title, 17, w.color, 60, HORIZONTAL_ALIGNMENT_LEFT)
		draw_rect(Rect2(80, y, 130, 14), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(80, y, 130 * clampf(w.hp / w.max_hp, 0.0, 1.0), 14), w.color)
		y += 24.0

	_text(Vector2(18, s.y - 14), "%d fps" % Engine.get_frames_per_second(), 16, Color(1, 1, 1, 0.5), 120, HORIZONTAL_ALIGNMENT_LEFT)

	var pr := pause_rect()
	draw_rect(pr, Color(0, 0, 0, 0.45))
	var unit: float = pr.size.x / 70.0
	draw_rect(Rect2(pr.position + Vector2(22, 18) * unit, Vector2(9, 34) * unit), Color.WHITE)
	draw_rect(Rect2(pr.position + Vector2(40, 18) * unit, Vector2(9, 34) * unit), Color.WHITE)

	if a.adventure:
		var need: int = Data.xp_to_next(int(a.adv.level))
		draw_rect(Rect2(18, y + 4, 192, 8), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(18, y + 4, 192 * clampf(float(a.adv.xp) / need, 0.0, 1.0), 8), Color(0.6, 0.85, 1.0))
		# Spare shells: each one is a second chance.
		for i in int(a.adv.shells):
			var c := Vector2(228 + i * 26, 97)
			draw_circle(c, 10.0, Color(0.1, 0.07, 0.05))
			draw_circle(c, 8.0, Color(0.85, 0.72, 0.48))
			draw_line(c + Vector2(0, -8), c + Vector2(0, 8), Color(0.35, 0.24, 0.12), 2.0)
		if Run.owned(a.adv) < 2:
			_text(Vector2(18, y + 36), _first_goal(a), 17, Color(0.95, 0.9, 0.8), 560, HORIZONTAL_ALIGNMENT_LEFT)
		if molt_ready():
			var calm: bool = Run.calm(a)
			var mr := molt_rect()
			if a.touch_mode:
				draw_rect(mr, Color(0.25, 0.13, 0.04, 0.85))
				draw_rect(mr, Color(1.0, 0.75, 0.35, 1.0 if calm else 0.4), false, 4.0)
			_text(Vector2(mr.position.x, mr.get_center().y + 9), "Molt" if a.touch_mode else "Press %s to molt" % ("D-pad down" if a.pad_mode else "R"), 26, Color(1.0, 0.85, 0.5, 1.0 if calm else 0.45), mr.size.x)
		_minimap(a, Vector2(s.x - 190, pr.end.y + 14))
		if a.banner_t > 0.0:
			_text(Vector2(0, 118), a.banner, 34, Color(1.0, 0.9, 0.55, minf(1.0, a.banner_t * 2.0)), s.x)
		if a.fade > 0.0:
			draw_rect(Rect2(Vector2.ZERO, s), Color(0.04, 0.02, 0.03, a.fade))
	var boss = a.boss_actor()
	if boss != null and (not a.adventure or boss.awake):
		var bw := 420.0
		var x := (s.x - bw) / 2
		draw_rect(Rect2(x, 12, bw, 16), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(x, 12, bw * clampf(boss.hp / boss.max_hp, 0.0, 1.0), 16), Color(0.9, 0.15, 0.2))
		_text(Vector2(x, 50), boss.title, 20, Color(1.0, 0.7, 0.7), bw)

	var me = a.me
	if a.touch_mode:
		_ability_button(self, main_center(), MAIN_RADIUS, Data.PRIMARY, "")
		# Four dots show whether the swipe attacks are ready.
		for slot in [Data.SECONDARY, Data.MELEE, Data.UTILITY, Data.ULTIMATE]:
			var dir: Vector2 = (petal_center(slot) - main_center()).normalized()
			var id: String = me.spells[slot]
			if id != "":
				var ready: bool = me.cds[slot] <= 0.0
				var dc: Vector2 = main_center() + dir * (MAIN_RADIUS + 14.0)
				draw_circle(dc, 8.0, Color(0, 0, 0, 0.6))
				draw_circle(dc, 6.0, _kit_color(id) if ready else Color(0.35, 0.35, 0.38))
		for slot in [Data.MOVEMENT, Data.SHIELD]:
			_ability_button(self, small_center(slot), SMALL_RADIUS, slot, "")
	else:
		var keys: Array = PAD_KEYS if a.pad_mode else KEYS
		for slot in Data.SLOTS:
			_ability_button(self, bar_center(slot), BAR_RADIUS, slot, keys[slot])

	var mid := s.y * 0.34
	if a.intro_t > 0.0:
		_text(Vector2(0, mid), def.name, 60, Color(1.0, 0.9, 0.55), s.x)
		var hint := "Left thumb walks. You attack the way you walk. Tap to attack, hold and swipe for more." if a.touch_mode else ("Left stick walks, and you attack the way you face. Hold a trigger to bend your shots." if a.pad_mode else "WASD walks, and you attack the way you face. Hold Z or C to bend your shots.")
		_text(Vector2(0, mid + 46), hint, 24, Color.WHITE, s.x)
		if a.map.title != "" and not a.adventure:
			_text(Vector2(0, mid + 86), "%s: %s" % [a.map.title, a.map.hint], 26, Color(0.75, 1.0, 0.8), s.x)
	elif a.end_t >= 0.0:
		_text(Vector2(0, mid), ("The Scorpion Falls!" if a.adventure else "Round Won!") if a.result == "won" else ("The Rival Takes It" if a.duel else ("Your Shell Is Empty" if a.adventure else "Your Circle Fell")), 64, Color(1.0, 0.9, 0.55), s.x)
	elif not a.me.alive:
		_text(Vector2(0, s.y - 90), "You're down. Your allies fight on.", 24, Color.WHITE, s.x)
	elif a.time > a.SHRINK_AFTER and a.time < a.SHRINK_AFTER + 2.5:
		_text(Vector2(0, 90), ("The circle is shrinking!" if a.map.shapes.is_empty() else "The floor is crumbling!"), 30, Color(1.0, 0.6, 0.3), s.x)


func _kit_color(id: String) -> Color:
	var ab: Dictionary = Data.ABILITIES[id]
	return Data.element_color(ab.el) if ab.el != "" else Color(0.8, 0.95, 1.0)


func _ctext(canvas: CanvasItem, p: Vector2, text: String, size_px: int, color: Color, width: float) -> void:
	var font := ThemeDB.fallback_font
	canvas.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_CENTER, width, size_px, 6, Color(0, 0, 0, color.a * 0.85))
	canvas.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_CENTER, width, size_px, color)


## One round ability button with its recharge ring. `hint` is a key or controller label.
func _ability_button(canvas: CanvasItem, c: Vector2, r: float, slot: int, hint: String) -> void:
	var id: String = arena.me.spells[slot]
	if id == "":
		canvas.draw_arc(c, r, 0, TAU, 40, Color(1, 1, 1, 0.15), 3.0, true)
		return
	var ab: Dictionary = Data.ABILITIES[id]
	var col := _kit_color(id)
	var left: float = arena.me.cds[slot] / arena.cooldown(id, arena.me.levels[slot])
	canvas.draw_circle(c, r, Color(0, 0, 0, 0.55))
	if left <= 0.0:
		canvas.draw_circle(c, r - 6, Color(col.darkened(0.45), 0.85))
		canvas.draw_arc(c, r - 2, 0, TAU, 48, col, 4.0, true)
	else:
		canvas.draw_arc(c, r - 6, -PI / 2, -PI / 2 + TAU * (1.0 - left), 48, Color(col, 0.8), 7.0, true)
	var level: int = arena.me.levels[slot]
	if level > 1:
		_ctext(canvas, c + Vector2(-r, r - 1 if r < 30.0 else r - 10), "*".repeat(level), 15, Color(1.0, 0.85, 0.4), r * 2)
	var words: PackedStringArray = ab.name.split(" ")
	var size_px := 17 if r > 45.0 else (13 if r > 30.0 else 11)
	for i in words.size():
		_ctext(canvas, c + Vector2(-r, 5 + (i - (words.size() - 1) * 0.5) * (size_px + 1)), words[i], size_px, Color(1, 1, 1, 1.0 if left <= 0.0 else 0.5), r * 2)
	if hint != "":
		_ctext(canvas, c + Vector2(-r - 4, r + 16), hint, 12, Color(1, 1, 1, 0.8), r * 2 + 8)


## The swipe menu that opens while the big button is held.
func _draw_radial() -> void:
	var me = arena.me
	for slot in [Data.SECONDARY, Data.MELEE, Data.UTILITY, Data.ULTIMATE]:
		var c := petal_center(slot)
		var id: String = me.spells[slot]
		var chosen: bool = arena.radial_sel == slot
		_stick.draw_circle(c, PETAL_RADIUS + (6.0 if chosen else 0.0), Color(0, 0, 0, 0.6))
		if id == "":
			continue
		var col := _kit_color(id)
		var left: float = me.cds[slot] / arena.cooldown(id, me.levels[slot])
		if chosen:
			_stick.draw_circle(c, PETAL_RADIUS + 4.0, Color(col, 0.55))
		_stick.draw_arc(c, PETAL_RADIUS, -PI / 2, -PI / 2 + TAU * (1.0 - left), 40, col if left <= 0.0 else Color(col, 0.5), 5.0, true)
		var words: PackedStringArray = Data.ABILITIES[id].name.split(" ")
		for i in words.size():
			_ctext(_stick, c + Vector2(-PETAL_RADIUS, 4 + (i - (words.size() - 1) * 0.5) * 14), words[i], 12, Color(1, 1, 1, 1.0 if left <= 0.0 else 0.5), PETAL_RADIUS * 2)


## The areas you have been to, with their neighbours dimly, and the keys you carry.
func _minimap(a, at: Vector2) -> void:
	var w: Dictionary = a.world_state()
	var cell := Vector2(54, 34)
	for key in World.AREAS:
		if World.AREAS[key].has("over"):
			continue
		var seen: bool = w.seen.has(key)
		var near := false
		for other in w.seen:
			for side in World.AREAS[other].exits:
				if World.neighbour(other, side) == key:
					near = true
		if not seen and not near:
			continue
		var c: Vector2i = World.coords(key)
		var r := Rect2(at + Vector2(c.x + 1, c.y + 2) * (cell + Vector2(4, 4)), cell)
		var floor_color: Color = Maps.THEMES[World.AREAS[key].theme].floor
		draw_rect(r, floor_color.lightened(0.15) if seen else Color(0.15, 0.13, 0.15, 0.8))
		if key == a.area or World.AREAS[a.area].get("over", "") == key:
			draw_rect(r, Color.WHITE, false, 3.0)
			draw_circle(r.get_center(), 5.0, Color(0.3, 0.6, 1.0))
		elif World.AREAS[key].has("chest") and seen and not w.chests.has(key):
			draw_rect(Rect2(r.get_center() - Vector2(6, 4), Vector2(12, 9)), Color(1.0, 0.8, 0.3))
		# Parts you left behind.
		if w.drops.any(func(d): return d.area == key or World.AREAS[d.area].get("over", "") == key):
			draw_circle(r.position + Vector2(9, 9), 5.0, Color(0.6, 1.0, 0.6))
	_text(at + Vector2(0, 4 * 38 + 18), "Ember keys %d/%d" % [w.keys, World.KEYS_NEEDED], 17, Color(1.0, 0.75, 0.4), 170)
