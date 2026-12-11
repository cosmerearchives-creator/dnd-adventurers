extends RefCounted
## Shared stick-figure drawing. pos is the hip; s=1 is about 48 px tall.


static func draw(ci: CanvasItem, pos: Vector2, s: float, col: Color, phase: float, moving: bool,
		aim: Vector2, weapon: String, swing: float = 0.0, accent: Color = Color.WHITE) -> void:
	var w := 3.2 * s
	var dir := aim.normalized() if aim.length() > 0.01 else Vector2.RIGHT
	var face := 1.0 if dir.x >= 0.0 else -1.0
	ci.draw_circle(pos + Vector2(0, 19 * s), 11 * s, Color(0, 0, 0, 0.25))
	var neck := pos + Vector2(0, -19 * s)
	var head := pos + Vector2(0, -28 * s)
	var shoulder := pos + Vector2(0, -15 * s)
	var stride := sin(phase) * 7.0 * s if moving else 0.0
	ci.draw_line(pos, pos + Vector2(-5 * s + stride, 18 * s), col, w, true)
	ci.draw_line(pos, pos + Vector2(5 * s - stride, 18 * s), col, w, true)
	ci.draw_line(pos, neck, col, w, true)
	var hand := shoulder + dir * 13.0 * s
	var bob := cos(phase) * 3.0 * s if moving else 0.0
	ci.draw_line(shoulder, shoulder + Vector2(-face * 8 * s, 9 * s + bob), col, w, true)
	ci.draw_line(shoulder, hand, col, w, true)
	ci.draw_circle(head, 8 * s, col)
	ci.draw_circle(head + Vector2(face * 3.2 * s, -1 * s), 1.6 * s, Color(0, 0, 0, 0.85))
	match weapon:
		"sword":
			var bd := dir.rotated(swing)
			ci.draw_line(hand, hand + bd * 30.0 * s, Color(0.92, 0.95, 1.0), 3.0 * s, true)
			var guard := hand + bd * 4.0 * s
			ci.draw_line(guard - bd.orthogonal() * 5 * s, guard + bd.orthogonal() * 5 * s, accent, 2.5 * s, true)
		"longbow":
			# Bow held out toward the target; the string pulls back while drawing (swing > 0).
			var wood := Color(0.62, 0.42, 0.2)
			var bow_c := hand + dir * 4.0 * s
			var tip_a := bow_c + dir.rotated(-1.9) * 15.0 * s
			var tip_b := bow_c + dir.rotated(1.9) * 15.0 * s
			ci.draw_arc(bow_c - dir * 6.0 * s, 15.0 * s, dir.angle() - 1.1, dir.angle() + 1.1, 12, wood, 3.0 * s, true)
			var pull := bow_c - dir * (4.0 + 7.0 * clampf(swing, 0.0, 1.0)) * s
			ci.draw_line(tip_a - dir * 4.0 * s, pull, Color(0.9, 0.9, 0.85), 1.2 * s, true)
			ci.draw_line(tip_b - dir * 4.0 * s, pull, Color(0.9, 0.9, 0.85), 1.2 * s, true)
			ci.draw_line(pull, bow_c + dir * 10.0 * s, accent, 1.6 * s, true)
		"staff":
			var top := hand + Vector2(0, -24 * s)
			ci.draw_line(hand + Vector2(0, 12 * s), top, Color(0.55, 0.38, 0.2), 3.0 * s, true)
			ci.draw_circle(top, 8 * s, Color(accent, 0.3))
			ci.draw_circle(top, 4.5 * s, accent)
		"club":
			var cd := dir.rotated(-0.7 + swing)
			ci.draw_line(hand, hand + cd * 22 * s, Color(0.45, 0.3, 0.18), 6.0 * s, true)
		"spear":
			var sd := dir.rotated(-0.9 + swing * 0.5)
			ci.draw_line(hand - sd * 10 * s, hand + sd * 20 * s, Color(0.55, 0.4, 0.22), 2.4 * s, true)
			ci.draw_colored_polygon(PackedVector2Array([hand + sd * 26 * s, hand + sd * 19 * s + sd.orthogonal() * 3 * s,
				hand + sd * 19 * s - sd.orthogonal() * 3 * s]), Color(0.8, 0.82, 0.85))
		"bomb":
			ci.draw_circle(hand, 6 * s, Color(0.15, 0.15, 0.15))
			ci.draw_circle(hand + Vector2(3, -6) * s, 2.2 * s, Color(1.0, 0.6, 0.1))
		"boss":
			var bd2 := dir.rotated(-0.7 + swing)
			ci.draw_line(hand, hand + bd2 * 26 * s, Color(0.35, 0.25, 0.2), 6.0 * s, true)
			var c := head + Vector2(0, -8 * s)
			var crown := PackedVector2Array([
				c + Vector2(-7, 2) * s, c + Vector2(-7, -6) * s, c + Vector2(-3.5, -2) * s, c + Vector2(0, -8) * s,
				c + Vector2(3.5, -2) * s, c + Vector2(7, -6) * s, c + Vector2(7, 2) * s])
			ci.draw_colored_polygon(crown, Color(1.0, 0.82, 0.2))
