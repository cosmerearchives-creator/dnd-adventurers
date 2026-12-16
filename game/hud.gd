extends Control
## Round info, spell buttons, the movement stick and banners.

const Data = preload("res://data.gd")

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
const KEYS := ["LMB", "RMB", "E", "Space", "Q", "F", "Shift"]
const PAD_KEYS := ["A", "X", "B", "RB", "D-Up", "Y", "LB"]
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
	var def: Dictionary = {"name": "Try every ability"} if a.practice else ({"name": "Level %d" % int(a.adv.level)} if a.adventure else ({"name": "You %d, Rival %d" % [a.duel_score[0], a.duel_score[1]]} if a.duel else Data.ROUNDS[a.round_index]))
	var heading := "Practice Range" if a.practice else ("Adventure" if a.adventure else ("Duel round %d" % (a.duel_round + 1) if a.duel else "Round %d/%d" % [a.round_index + 1, Data.ROUNDS.size()]))
	_text(Vector2(18, 36), heading, 28, Color.WHITE, 260, HORIZONTAL_ALIGNMENT_LEFT)
	_text(Vector2(18, 64), def.name if a.map.title == "" else "%s  ·  %s" % [def.name, a.map.title], 21, Color(1.0, 0.85, 0.5), 420, HORIZONTAL_ALIGNMENT_LEFT)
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
		if int(a.adv.points) > 0:
			_text(Vector2(18, y + 34), "%d ability point(s): open the pause menu" % int(a.adv.points), 16, Color(1.0, 0.9, 0.55), 330, HORIZONTAL_ALIGNMENT_LEFT)
		# An arrow points toward the boss, once you are far from it.
		if a.boss_ref != null and a.boss_ref.alive and a.me.alive:
			var to: Vector2 = a.boss_ref.pos - a.me.pos
			if to.length() > 420.0:
				var c := Vector2(s.x / 2, 96.0)
				var d := to.normalized()
				draw_colored_polygon(PackedVector2Array([c + d * 26.0, c + d.rotated(2.5) * 18.0, c + d.rotated(-2.5) * 18.0]), Color(1.0, 0.45, 0.3, 0.85))
				_text(c + Vector2(-60, 50), "Boss  %dm" % int(to.length() / 10.0), 17, Color(1.0, 0.75, 0.6), 120)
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
		if a.map.title != "":
			_text(Vector2(0, mid + 86), "%s: %s" % [a.map.title, a.map.hint], 26, Color(0.75, 1.0, 0.8), s.x)
	elif a.end_t >= 0.0:
		_text(Vector2(0, mid), "Round Won!" if a.result == "won" else ("The Rival Takes It" if a.duel else "Your Circle Fell"), 64, Color(1.0, 0.9, 0.55), s.x)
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
