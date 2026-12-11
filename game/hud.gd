extends Control
## In-level HUD: bars, wave info, pause and ability buttons, joystick and banners.

var arena


func pause_rect() -> Rect2:
	var s := get_viewport_rect().size
	return Rect2(s.x - 96, 14, 80, 80)


func ability_center() -> Vector2:
	var s := get_viewport_rect().size
	return Vector2(s.x - 120, s.y - 190)


func _draw() -> void:
	var a = arena
	if a == null:
		return
	var s := get_viewport_rect().size
	var font := ThemeDB.fallback_font
	var col: Color = a.cls.color
	if a.hurt_flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, s), Color(1, 0, 0, a.hurt_flash))

	draw_rect(Rect2(0, 0, s.x, 112), Color(0, 0, 0, 0.5))
	var bw := s.x - 136
	var max_hp: float = a.st.max_hp
	draw_rect(Rect2(20, 16, bw, 32), Color(0.3, 0.06, 0.08))
	draw_rect(Rect2(20, 16, bw * clampf(a.hp / max_hp, 0.0, 1.0), 32), Color(0.9, 0.22, 0.27))
	draw_string(font, Vector2(30, 41), "HP %d / %d" % [int(ceil(a.hp)), int(max_hp)], HORIZONTAL_ALIGNMENT_LEFT, -1, 23)
	draw_rect(Rect2(20, 56, bw, 20), Color(0.08, 0.14, 0.3))
	draw_rect(Rect2(20, 56, bw * clampf(a.xp / a.xp_needed(), 0.0, 1.0), 20), Color(0.35, 0.7, 1.0))
	draw_string(font, Vector2(30, 73), "Lv %d" % a.char_level, HORIZONTAL_ALIGNMENT_LEFT, -1, 19)
	draw_string(font, Vector2(20, 102), "Wave %d/%d" % [a.wave + 1, a.waves.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 23)
	draw_string(font, Vector2(0, 102), "Gold %d" % int(a.gold), HORIZONTAL_ALIGNMENT_CENTER, bw, 23, Color(1.0, 0.85, 0.3))
	draw_string(font, Vector2(20, 102), "Kills %d" % a.kills, HORIZONTAL_ALIGNMENT_RIGHT, bw - 20, 23)

	var pr := pause_rect()
	draw_rect(pr, Color(1, 1, 1, 0.14))
	draw_rect(Rect2(pr.position + Vector2(26, 22), Vector2(10, 36)), Color.WHITE)
	draw_rect(Rect2(pr.position + Vector2(44, 22), Vector2(10, 36)), Color.WHITE)

	var boss = a.boss_enemy()
	if boss != null:
		draw_rect(Rect2(40, 124, s.x - 80, 18), Color(0.2, 0.03, 0.05, 0.85))
		draw_rect(Rect2(40, 124, (s.x - 80) * clampf(boss.hp / boss.max_hp, 0.0, 1.0), 18), Color(0.9, 0.15, 0.2))
		draw_string(font, Vector2(0, 165), "BOSS", HORIZONTAL_ALIGNMENT_CENTER, s.x, 22, Color(1.0, 0.5, 0.5))

	var c := ability_center()
	var cd: float = a.st.ability_cd
	var ready_f: float = 1.0 - a.ability_t / cd
	draw_circle(c, 74, Color(0, 0, 0, 0.5))
	if ready_f >= 1.0:
		draw_circle(c, 66, Color(col, 0.6))
		draw_arc(c, 70, 0, TAU, 48, Color.WHITE, 3.0, true)
	else:
		draw_arc(c, 64, -PI / 2, -PI / 2 + TAU * ready_f, 48, Color(col, 0.8), 9.0, true)
		draw_string(font, c + Vector2(-60, 40), "%d" % int(ceil(a.ability_t)), HORIZONTAL_ALIGNMENT_CENTER, 120, 26)
	draw_string(font, c + Vector2(-80, 6), a.cls.ability, HORIZONTAL_ALIGNMENT_CENTER, 160, 19)

	if a.move_touch >= 0:
		draw_circle(a.joy_origin, 90, Color(1, 1, 1, 0.07))
		draw_arc(a.joy_origin, 90, 0, TAU, 40, Color(1, 1, 1, 0.25), 3.0, true)
		draw_circle(a.joy_origin + a.joy_vec * 90.0, 38, Color(1, 1, 1, 0.3))
	elif a.time < 7.0:
		draw_string(font, Vector2(0, s.y - 60), "Drag anywhere to move - attacks are automatic", HORIZONTAL_ALIGNMENT_CENTER, s.x, 24, Color(1, 1, 1, 0.6))

	if a.banner_t > 0.0:
		var alpha: float = clampf(a.banner_t / 0.4, 0.0, 1.0)
		var y := s.y * 0.36
		draw_string_outline(font, Vector2(0, y), a.banner, HORIZONTAL_ALIGNMENT_CENTER, s.x, 64, 10, Color(0, 0, 0, alpha))
		draw_string(font, Vector2(0, y), a.banner, HORIZONTAL_ALIGNMENT_CENTER, s.x, 64, Color(1.0, 0.92, 0.6, alpha))
