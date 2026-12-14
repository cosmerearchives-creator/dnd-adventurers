extends Control
## Round info, spell buttons, the movement stick and banners.

const Data = preload("res://data.gd")

var arena


func _process(_delta: float) -> void:
	queue_redraw()


func pause_rect() -> Rect2:
	return Rect2(get_viewport_rect().size.x - 84, 14, 70, 70)


func button_center(slot: int) -> Vector2:
	var s := get_viewport_rect().size
	if not arena.touch_mode:
		return Vector2(s.x - 82, s.y - 370 + slot * 100)
	var from_corner: Vector2 = [Vector2(115, 115), Vector2(268, 90), Vector2(92, 275), Vector2(240, 230)][slot]
	return s - from_corner


func button_radius(slot: int) -> float:
	if not arena.touch_mode:
		return 40.0
	return 74.0 if slot == 0 else 58.0


func _text(p: Vector2, text: String, size_px: int, color: Color, width: float, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, p, text, align, width, size_px, 6, Color(0, 0, 0, color.a * 0.85))
	draw_string(font, p, text, align, width, size_px, color)


func _draw() -> void:
	var a = arena
	if a == null:
		return
	var s := get_viewport_rect().size
	var def: Dictionary = Data.ROUNDS[a.round_index]
	_text(Vector2(18, 36), "Round %d/%d" % [a.round_index + 1, Data.ROUNDS.size()], 28, Color.WHITE, 260, HORIZONTAL_ALIGNMENT_LEFT)
	_text(Vector2(18, 64), def.name, 21, Color(1.0, 0.85, 0.5), 260, HORIZONTAL_ALIGNMENT_LEFT)
	var y := 90.0
	for i in 3:
		var w = a.actors[i]
		_text(Vector2(18, y + 13), w.title, 17, w.color, 60, HORIZONTAL_ALIGNMENT_LEFT)
		draw_rect(Rect2(80, y, 130, 14), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(80, y, 130 * clampf(w.hp / w.max_hp, 0.0, 1.0), 14), w.color)
		y += 24.0

	var pr := pause_rect()
	draw_rect(pr, Color(0, 0, 0, 0.45))
	draw_rect(Rect2(pr.position + Vector2(22, 18), Vector2(9, 34)), Color.WHITE)
	draw_rect(Rect2(pr.position + Vector2(40, 18), Vector2(9, 34)), Color.WHITE)

	var boss = a.boss_actor()
	if boss != null:
		var bw := 420.0
		var x := (s.x - bw) / 2
		draw_rect(Rect2(x, 12, bw, 16), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(x, 12, bw * clampf(boss.hp / boss.max_hp, 0.0, 1.0), 16), Color(0.9, 0.15, 0.2))
		_text(Vector2(x, 50), boss.title, 20, Color(1.0, 0.7, 0.7), bw)

	var keys := ["LMB / Q", "RMB / E", "Space", "R / F"]
	for slot in 4:
		var id: String = a.me.spells[slot]
		var c := button_center(slot)
		var r := button_radius(slot)
		if id == "":
			draw_arc(c, r, 0, TAU, 40, Color(1, 1, 1, 0.15), 3.0, true)
			continue
		var spell: Dictionary = Data.SPELLS[id]
		var left: float = a.me.cds[slot] / a.cooldown(id, a.me.levels[slot])
		draw_circle(c, r, Color(0, 0, 0, 0.55))
		if left <= 0.0:
			draw_circle(c, r - 6, Color(spell.color.darkened(0.45), 0.85))
			draw_arc(c, r - 2, 0, TAU, 48, spell.color, 4.0, true)
		else:
			draw_arc(c, r - 6, -PI / 2, -PI / 2 + TAU * (1.0 - left), 48, Color(spell.color, 0.8), 7.0, true)
		var words: PackedStringArray = spell.name.split(" ")
		for i in words.size():
			_text(c + Vector2(-r, 5 + (i - (words.size() - 1) * 0.5) * 18), words[i], 17, Color(1, 1, 1, 1.0 if left <= 0.0 else 0.5), r * 2)
		_text(c + Vector2(-r, r - 8), "*".repeat(a.me.levels[slot]), 17, Color(1.0, 0.85, 0.4), r * 2)
		if not a.touch_mode:
			_text(c + Vector2(-r - 120, 6), keys[slot], 17, Color(1, 1, 1, 0.8), 110, HORIZONTAL_ALIGNMENT_RIGHT)

	if a.touch_mode and a.stick_id >= 0:
		draw_circle(a.stick_origin, 80, Color(1, 1, 1, 0.08))
		draw_arc(a.stick_origin, 80, 0, TAU, 40, Color(1, 1, 1, 0.3), 3.0, true)
		draw_circle(a.stick_origin + a.stick_vec * 70.0, 34, Color(1, 1, 1, 0.4))

	var mid := s.y * 0.34
	if a.intro_t > 0.0:
		_text(Vector2(0, mid), def.name, 60, Color(1.0, 0.9, 0.55), s.x)
		var hint := "Left thumb moves. Drag a spell to aim, let go to cast." if a.touch_mode else "WASD moves. Aim with the mouse."
		_text(Vector2(0, mid + 46), hint, 24, Color.WHITE, s.x)
	elif a.end_t >= 0.0:
		_text(Vector2(0, mid), "Round Won!" if a.result == "won" else "Your Circle Fell", 64, Color(1.0, 0.9, 0.55), s.x)
	elif not a.me.alive:
		_text(Vector2(0, s.y - 30), "You're down. Your allies fight on.", 24, Color.WHITE, s.x)
	elif a.time > a.SHRINK_AFTER and a.time < a.SHRINK_AFTER + 2.5:
		_text(Vector2(0, 90), "The circle is shrinking!", 30, Color(1.0, 0.6, 0.3), s.x)
