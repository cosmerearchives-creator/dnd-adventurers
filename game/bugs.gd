extends RefCounted
## The bug bodies. Every part comes in one version per element, drawn facing up, and a bug
## is put together from whichever element owns each of its ability slots.
## The shape data is generated from the approved drawings; a new family (water, air) is
## one more entry in PARTS with the same six parts.

const Data = preload("res://data.gd")

const OUTLINE := Color("#1c1a20")
const CHASSIS := Color("#757a89")
## Parts from the bottom of the stack to the top; "body" is the chassis every bug shares.
const ORDER := ["leg", "pack", "gun", "melee", "body", "can", "head"]
const SLOT := {"leg": Data.MOVEMENT, "pack": Data.UTILITY, "gun": Data.PRIMARY,
	"melee": Data.MELEE, "can": Data.SECONDARY, "head": Data.ULTIMATE}

static var PARTS := {
	"fire": {
		"leg": [
			["line", PackedVector2Array([Vector2(16, -10), Vector2(36, -18), Vector2(44, -34)]), 13, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(18, 6), Vector2(42, 8), Vector2(52, 20)]), 13, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(16, 20), Vector2(34, 34), Vector2(38, 50)]), 13, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-16, -10), Vector2(-36, -18), Vector2(-44, -34)]), 13, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-18, 6), Vector2(-42, 8), Vector2(-52, 20)]), 13, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-16, 20), Vector2(-34, 34), Vector2(-38, 50)]), 13, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(16, -10), Vector2(36, -18), Vector2(44, -34)]), 8, Color("#b4551c")],
			["line", PackedVector2Array([Vector2(18, 6), Vector2(42, 8), Vector2(52, 20)]), 8, Color("#b4551c")],
			["line", PackedVector2Array([Vector2(16, 20), Vector2(34, 34), Vector2(38, 50)]), 8, Color("#b4551c")],
			["line", PackedVector2Array([Vector2(-16, -10), Vector2(-36, -18), Vector2(-44, -34)]), 8, Color("#b4551c")],
			["line", PackedVector2Array([Vector2(-18, 6), Vector2(-42, 8), Vector2(-52, 20)]), 8, Color("#b4551c")],
			["line", PackedVector2Array([Vector2(-16, 20), Vector2(-34, 34), Vector2(-38, 50)]), 8, Color("#b4551c")],
		],
		"pack": [
			["poly", PackedVector2Array([Vector2(-2, 6), Vector2(-12.6, 7.9), Vector2(-20.3, 13), Vector2(-25, 20.3), Vector2(-26.8, 29), Vector2(-25.4, 38), Vector2(-20.8, 46.5), Vector2(-13.1, 53.5), Vector2(-2, 58)]), Color("#e8742c")],
			["poly", PackedVector2Array([Vector2(2, 6), Vector2(12.6, 7.9), Vector2(20.3, 13), Vector2(25, 20.3), Vector2(26.8, 29), Vector2(25.4, 38), Vector2(20.8, 46.5), Vector2(13.1, 53.5), Vector2(2, 58)]), Color("#e8742c")],
			["circ", Vector2(-15, 28), 4, Color("#8a3a14")],
			["circ", Vector2(15, 28), 4, Color("#8a3a14")],
			["circ", Vector2(-11, 43), 3, Color("#8a3a14")],
			["circ", Vector2(11, 43), 3, Color("#8a3a14")],
		],
		"gun": [
			["poly", PackedVector2Array([Vector2(14, -10), Vector2(34, -22), Vector2(40, -52), Vector2(30, -62), Vector2(32, -46), Vector2(22, -28), Vector2(10, -18)]), Color("#e8742c")],
		],
		"melee": [
			["poly", PackedVector2Array([Vector2(-14, -10), Vector2(-36, -20), Vector2(-40.3, -27.6), Vector2(-42.9, -35.1), Vector2(-43.8, -42.3), Vector2(-43.2, -49), Vector2(-41.3, -55), Vector2(-38, -59.9), Vector2(-33.5, -63.7), Vector2(-28, -66), Vector2(-31.2, -60.9), Vector2(-33.3, -56.3), Vector2(-34.5, -52), Vector2(-34.8, -48.2), Vector2(-34.2, -44.9), Vector2(-32.8, -42.1), Vector2(-30.7, -39.8), Vector2(-28, -38), Vector2(-34, -54), Vector2(-29.3, -51.4), Vector2(-25.7, -48.2), Vector2(-23, -44.6), Vector2(-21.2, -40.8), Vector2(-20.3, -36.8), Vector2(-20.2, -32.9), Vector2(-20.8, -29.3), Vector2(-22, -26), Vector2(-10, -18)]), Color("#b4551c")],
		],
		"can": [
			["poly", PackedVector2Array([Vector2(8, 2), Vector2(14, -18), Vector2(24, -18), Vector2(30, 2)]), Color("#8a3a14")],
			["circ", Vector2(19, 6), 11, Color("#e8742c")],
			["circ", Vector2(19, -18), 5, Color("#ffe08a")],
		],
		"head": [
			["poly", PackedVector2Array([Vector2(17, -18), Vector2(16.4, -14.4), Vector2(14.7, -11), Vector2(12, -8.1), Vector2(8.5, -5.9), Vector2(4.4, -4.5), Vector2(0, -4), Vector2(-4.4, -4.5), Vector2(-8.5, -5.9), Vector2(-12, -8.1), Vector2(-14.7, -11), Vector2(-16.4, -14.4), Vector2(-17, -18), Vector2(-16.4, -21.6), Vector2(-14.7, -25), Vector2(-12, -27.9), Vector2(-8.5, -30.1), Vector2(-4.4, -31.5), Vector2(-0, -32), Vector2(4.4, -31.5), Vector2(8.5, -30.1), Vector2(12, -27.9), Vector2(14.7, -25), Vector2(16.4, -21.6)]), Color("#e8742c")],
			["poly", PackedVector2Array([Vector2(-5, -28), Vector2(0, -54), Vector2(5, -28)]), Color("#8a3a14")],
			["circ", Vector2(-10, -22), 4, Color("#ffe08a")],
			["circ", Vector2(10, -22), 4, Color("#ffe08a")],
		],
	},
	"plasma": {
		"leg": [
			["line", PackedVector2Array([Vector2(14, -8), Vector2(34, -34), Vector2(44, -54)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(16, -2), Vector2(46, -18), Vector2(62, -12)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(16, 6), Vector2(46, 14), Vector2(58, 34)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(14, 12), Vector2(30, 34), Vector2(34, 56)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, -8), Vector2(-34, -34), Vector2(-44, -54)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-16, -2), Vector2(-46, -18), Vector2(-62, -12)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-16, 6), Vector2(-46, 14), Vector2(-58, 34)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, 12), Vector2(-30, 34), Vector2(-34, 56)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(14, -8), Vector2(34, -34), Vector2(44, -54)]), 5, Color("#7d52d6")],
			["line", PackedVector2Array([Vector2(16, -2), Vector2(46, -18), Vector2(62, -12)]), 5, Color("#7d52d6")],
			["line", PackedVector2Array([Vector2(16, 6), Vector2(46, 14), Vector2(58, 34)]), 5, Color("#7d52d6")],
			["line", PackedVector2Array([Vector2(14, 12), Vector2(30, 34), Vector2(34, 56)]), 5, Color("#7d52d6")],
			["line", PackedVector2Array([Vector2(-14, -8), Vector2(-34, -34), Vector2(-44, -54)]), 5, Color("#7d52d6")],
			["line", PackedVector2Array([Vector2(-16, -2), Vector2(-46, -18), Vector2(-62, -12)]), 5, Color("#7d52d6")],
			["line", PackedVector2Array([Vector2(-16, 6), Vector2(-46, 14), Vector2(-58, 34)]), 5, Color("#7d52d6")],
			["line", PackedVector2Array([Vector2(-14, 12), Vector2(-30, 34), Vector2(-34, 56)]), 5, Color("#7d52d6")],
		],
		"pack": [
			["poly", PackedVector2Array([Vector2(26, 35), Vector2(25.1, 42), Vector2(22.5, 48.5), Vector2(18.4, 54.1), Vector2(13, 58.4), Vector2(6.7, 61.1), Vector2(0, 62), Vector2(-6.7, 61.1), Vector2(-13, 58.4), Vector2(-18.4, 54.1), Vector2(-22.5, 48.5), Vector2(-25.1, 42), Vector2(-26, 35), Vector2(-25.1, 28), Vector2(-22.5, 21.5), Vector2(-18.4, 15.9), Vector2(-13, 11.6), Vector2(-6.7, 8.9), Vector2(-0, 8), Vector2(6.7, 8.9), Vector2(13, 11.6), Vector2(18.4, 15.9), Vector2(22.5, 21.5), Vector2(25.1, 28)]), Color("#4a2f8f")],
			["poly", PackedVector2Array([Vector2(-9, 22), Vector2(9, 22), Vector2(2, 34), Vector2(9, 48), Vector2(-9, 48), Vector2(-2, 34)]), Color("#e6dcff")],
		],
		"gun": [
			["poly", PackedVector2Array([Vector2(12, -14), Vector2(28, -30), Vector2(32, -48), Vector2(24, -60), Vector2(42, -46), Vector2(40, -28), Vector2(20, -8)]), Color("#9b6cff")],
			["circ", Vector2(24, -60), 5, Color("#e6dcff")],
		],
		"melee": [
			["poly", PackedVector2Array([Vector2(-12, -14), Vector2(-30, -26), Vector2(-44, -48), Vector2(-40, -28), Vector2(-54, -36), Vector2(-36, -14), Vector2(-20, -8)]), Color("#7d52d6")],
		],
		"can": [
			["circ", Vector2(19, 4), 13, Color("#9b6cff")],
			["line", PackedVector2Array([Vector2(7, 4), Vector2(31, 4)]), 1.5, Color("#e6dcff")],
			["line", PackedVector2Array([Vector2(19, -8), Vector2(19, 16)]), 1.5, Color("#e6dcff")],
			["line", PackedVector2Array([Vector2(11, -4), Vector2(27, 12)]), 1.5, Color("#e6dcff")],
			["line", PackedVector2Array([Vector2(27, -4), Vector2(11, 12)]), 1.5, Color("#e6dcff")],
		],
		"head": [
			["circ", Vector2(0, -16), 16, Color("#9b6cff")],
			["circ", Vector2(-7, -24), 4, Color("#e6dcff")],
			["circ", Vector2(7, -24), 4, Color("#e6dcff")],
			["circ", Vector2(-12, -16), 2.5, Color("#e6dcff")],
			["circ", Vector2(12, -16), 2.5, Color("#e6dcff")],
			["circ", Vector2(-4, -30), 2, Color("#e6dcff")],
			["circ", Vector2(4, -30), 2, Color("#e6dcff")],
		],
	},
	"grass": {
		"leg": [
			["line", PackedVector2Array([Vector2(14, 2), Vector2(44, -10), Vector2(56, 14)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(14, 16), Vector2(40, 34), Vector2(42, 62)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, 2), Vector2(-44, -10), Vector2(-56, 14)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, 16), Vector2(-40, 34), Vector2(-42, 62)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(14, 2), Vector2(44, -10), Vector2(56, 14)]), 5, Color("#3f8a34")],
			["line", PackedVector2Array([Vector2(14, 16), Vector2(40, 34), Vector2(42, 62)]), 5, Color("#3f8a34")],
			["line", PackedVector2Array([Vector2(-14, 2), Vector2(-44, -10), Vector2(-56, 14)]), 5, Color("#3f8a34")],
			["line", PackedVector2Array([Vector2(-14, 16), Vector2(-40, 34), Vector2(-42, 62)]), 5, Color("#3f8a34")],
		],
		"pack": [
			["poly", PackedVector2Array([Vector2(-3, 8), Vector2(-11.3, 14.5), Vector2(-17.5, 21.9), Vector2(-21.8, 29.9), Vector2(-24.1, 38.2), Vector2(-24.6, 46.7), Vector2(-23.4, 55), Vector2(-20.5, 62.8), Vector2(-16, 70), Vector2(-12, 62.5), Vector2(-8.8, 55), Vector2(-6.3, 47.4), Vector2(-4.6, 39.8), Vector2(-3.5, 32), Vector2(-2.9, 24.2), Vector2(-2.8, 16.2)]), Color("#8fd873")],
			["poly", PackedVector2Array([Vector2(3, 8), Vector2(11.3, 14.5), Vector2(17.5, 21.9), Vector2(21.8, 29.9), Vector2(24.1, 38.2), Vector2(24.6, 46.7), Vector2(23.4, 55), Vector2(20.5, 62.8), Vector2(16, 70), Vector2(12, 62.5), Vector2(8.8, 55), Vector2(6.3, 47.4), Vector2(4.6, 39.8), Vector2(3.5, 32), Vector2(2.9, 24.2), Vector2(2.8, 16.2)]), Color("#8fd873")],
			["poly", PackedVector2Array([Vector2(9, 30), Vector2(8.7, 35.7), Vector2(7.8, 41), Vector2(6.4, 45.6), Vector2(4.5, 49.1), Vector2(2.3, 51.3), Vector2(0, 52), Vector2(-2.3, 51.3), Vector2(-4.5, 49.1), Vector2(-6.4, 45.6), Vector2(-7.8, 41), Vector2(-8.7, 35.7), Vector2(-9, 30), Vector2(-8.7, 24.3), Vector2(-7.8, 19), Vector2(-6.4, 14.4), Vector2(-4.5, 10.9), Vector2(-2.3, 8.7), Vector2(-0, 8), Vector2(2.3, 8.7), Vector2(4.5, 10.9), Vector2(6.4, 14.4), Vector2(7.8, 19), Vector2(8.7, 24.3)]), Color("#3f8a34")],
		],
		"gun": [
			["poly", PackedVector2Array([Vector2(12, -12), Vector2(38, -26), Vector2(44, -34), Vector2(32, -66), Vector2(52, -38), Vector2(48, -20), Vector2(22, -4)]), Color("#5cbf4a")],
		],
		"melee": [
			["poly", PackedVector2Array([Vector2(-12, -12), Vector2(-40, -18), Vector2(-52, -44), Vector2(-36, -70), Vector2(-44, -48), Vector2(-34, -52), Vector2(-38, -38), Vector2(-28, -40), Vector2(-32, -28), Vector2(-12, -20)]), Color("#3f8a34")],
		],
		"can": [
			["poly", PackedVector2Array([Vector2(29, 3), Vector2(28.7, 6.9), Vector2(27.7, 10.5), Vector2(26.1, 13.6), Vector2(24, 16), Vector2(21.6, 17.5), Vector2(19, 18), Vector2(16.4, 17.5), Vector2(14, 16), Vector2(11.9, 13.6), Vector2(10.3, 10.5), Vector2(9.3, 6.9), Vector2(9, 3), Vector2(9.3, -0.9), Vector2(10.3, -4.5), Vector2(11.9, -7.6), Vector2(14, -10), Vector2(16.4, -11.5), Vector2(19, -12), Vector2(21.6, -11.5), Vector2(24, -10), Vector2(26.1, -7.6), Vector2(27.7, -4.5), Vector2(28.7, -0.9)]), Color("#5cbf4a")],
			["poly", PackedVector2Array([Vector2(19, -24), Vector2(24, -10), Vector2(14, -10)]), Color("#c9f27a")],
		],
		"head": [
			["poly", PackedVector2Array([Vector2(-22, -30), Vector2(0, -38), Vector2(22, -30), Vector2(0, -6)]), Color("#5cbf4a")],
			["circ", Vector2(-17, -29), 7, Color("#f4ffcf")],
			["circ", Vector2(17, -29), 7, Color("#f4ffcf")],
			["line", PackedVector2Array([Vector2(-6, -36), Vector2(-16, -56)]), 2.5, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(6, -36), Vector2(16, -56)]), 2.5, Color("#1c1a20")],
		],
	},
}


## Which element each part comes from: the ability's, else the bug the player started as.
static func build(spells: Array, base: String) -> Dictionary:
	var fallback: String = base if PARTS.has(base) else "fire"
	var parts := {}
	for part in SLOT:
		var id: String = spells[SLOT[part]]
		var el: String = Data.ABILITIES[id].el if id != "" else ""
		parts[part] = el if PARTS.has(el) else fallback
	return parts


## Draws a bug at `center` facing `angle`. `walk` swings the legs, `acting` is the slot
## being used right now (its part jabs forward), `flash` paints it white when hit.
static func draw(c: CanvasItem, parts: Dictionary, center: Vector2, angle: float, size: float,
		team: Color, walk: float = 0.0, acting: int = -1, flash: bool = false) -> void:
	var turn := angle + PI / 2.0
	var forward := Vector2.from_angle(angle)
	for part in ORDER:
		var at := center
		var rot := turn
		if part == "leg":
			rot += walk * 0.13
		elif part != "body" and SLOT[part] == acting:
			at += forward * 9.0 * size
		c.draw_set_transform(at, rot, Vector2(size, size))
		if part == "body":
			_body(c, team, flash)
		else:
			for op in PARTS[parts[part]][part]:
				_shape(c, op, flash)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A hit brightens the bug without hiding which parts it has.
static func _lit(color: Color, flash: bool) -> Color:
	return color.lerp(Color.WHITE, 0.6) if flash else color


static func _shape(c: CanvasItem, op: Array, flash: bool) -> void:
	match op[0]:
		"poly":
			var pts: PackedVector2Array = op[1]
			c.draw_colored_polygon(pts, _lit(op[2], flash))
			var edge := pts.duplicate()
			edge.append(pts[0])
			c.draw_polyline(edge, OUTLINE, 2.5, true)
		"circ":
			c.draw_circle(op[1], op[2], _lit(op[3], flash))
			c.draw_arc(op[1], op[2], 0.0, TAU, 20, OUTLINE, 2.0, true)
		"line":
			var line: PackedVector2Array = op[1]
			var col: Color = _lit(op[3], flash and op[3] != OUTLINE)
			c.draw_polyline(line, col, op[2], true)
			# Round off the ends and knees of thick limbs.
			if op[2] >= 5.0:
				for p in line:
					c.draw_circle(p, op[2] * 0.5, col)


static func _body(c: CanvasItem, team: Color, flash: bool) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		pts.append(Vector2(0, 4) + Vector2(cos(TAU * i / 28.0) * 19.0, sin(TAU * i / 28.0) * 26.0))
	c.draw_colored_polygon(pts, _lit(CHASSIS, flash))
	pts.append(pts[0])
	c.draw_polyline(pts, OUTLINE, 3.0, true)
	# The stripe says whose side the bug is on.
	c.draw_line(Vector2(-13, 16), Vector2(13, 16), team, 5.0, true)
