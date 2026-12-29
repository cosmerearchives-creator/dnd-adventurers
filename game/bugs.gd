extends RefCounted
## The bug bodies. Every part comes in one version per element, drawn facing up, and a bug
## is put together from whichever element owns each of its ability slots.
## The shape data is generated from the approved drawings; a new family (water, air) is
## one more entry in PARTS with the same six parts.

const Twist = preload("res://twist.gd")
const Data = preload("res://data.gd")
const Art3D = preload("res://art3d.gd")

const OUTLINE := Color("#1c1a20")
const CHASSIS := Color("#757a89")
## Parts from the bottom of the stack to the top; "body" is the chassis every bug shares.
const ORDER := ["leg", "pack", "gun", "melee", "body", "can", "head"]
const SLOT := {"leg": Data.MOVEMENT, "pack": Data.UTILITY, "gun": Data.PRIMARY,
	"melee": Data.MELEE, "can": Data.SECONDARY, "head": Data.ULTIMATE}

static var PARTS := {
	"fire": {
		"leg": [
			["line", PackedVector2Array([Vector2(10, -8), Vector2(26, -16), Vector2(34, -30)]), 7, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(12, 6), Vector2(32, 10), Vector2(42, 22)]), 7, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(10, 18), Vector2(24, 30), Vector2(28, 46)]), 7, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-10, -8), Vector2(-26, -16), Vector2(-34, -30)]), 7, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-12, 6), Vector2(-32, 10), Vector2(-42, 22)]), 7, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-10, 18), Vector2(-24, 30), Vector2(-28, 46)]), 7, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(10, -8), Vector2(26, -16), Vector2(34, -30)]), 3.5, Color("#8a3a14")],
			["line", PackedVector2Array([Vector2(12, 6), Vector2(32, 10), Vector2(42, 22)]), 3.5, Color("#8a3a14")],
			["line", PackedVector2Array([Vector2(10, 18), Vector2(24, 30), Vector2(28, 46)]), 3.5, Color("#8a3a14")],
			["line", PackedVector2Array([Vector2(-10, -8), Vector2(-26, -16), Vector2(-34, -30)]), 3.5, Color("#8a3a14")],
			["line", PackedVector2Array([Vector2(-12, 6), Vector2(-32, 10), Vector2(-42, 22)]), 3.5, Color("#8a3a14")],
			["line", PackedVector2Array([Vector2(-10, 18), Vector2(-24, 30), Vector2(-28, 46)]), 3.5, Color("#8a3a14")],
		],
		"pack": [
			["poly", PackedVector2Array([Vector2(-10, 8), Vector2(-46, -6), Vector2(-74, 14), Vector2(-70, 46), Vector2(-44, 60), Vector2(-14, 40)]), Color("#e8742c")],
			["poly", PackedVector2Array([Vector2(10, 8), Vector2(46, -6), Vector2(74, 14), Vector2(70, 46), Vector2(44, 60), Vector2(14, 40)]), Color("#e8742c")],
			["poly", PackedVector2Array([Vector2(-12, 14), Vector2(-40, 12), Vector2(-60, 30), Vector2(-54, 50), Vector2(-38, 54), Vector2(-12, 36)]), Color("#b4551c")],
			["poly", PackedVector2Array([Vector2(12, 14), Vector2(40, 12), Vector2(60, 30), Vector2(54, 50), Vector2(38, 54), Vector2(12, 36)]), Color("#b4551c")],
			["circ", Vector2(-52, 30), 9, Color("#ffe08a")],
			["circ", Vector2(-52, 30), 4, Color("#8a3a14")],
			["circ", Vector2(52, 30), 9, Color("#ffe08a")],
			["circ", Vector2(52, 30), 4, Color("#8a3a14")],
			["poly", PackedVector2Array([Vector2(13, 34), Vector2(12.5, 41.3), Vector2(10.9, 48.1), Vector2(8.5, 53.6), Vector2(5.4, 57.7), Vector2(1.9, 59.7), Vector2(-1.9, 59.7), Vector2(-5.4, 57.7), Vector2(-8.5, 53.6), Vector2(-10.9, 48.1), Vector2(-12.5, 41.3), Vector2(-13, 34), Vector2(-12.5, 26.7), Vector2(-10.9, 19.9), Vector2(-8.5, 14.4), Vector2(-5.4, 10.3), Vector2(-1.9, 8.3), Vector2(1.9, 8.3), Vector2(5.4, 10.3), Vector2(8.5, 14.4), Vector2(10.9, 19.9), Vector2(12.5, 26.7)]), Color("#8a3a14")],
			["poly", PackedVector2Array([Vector2(8, 34), Vector2(7.7, 39.6), Vector2(6.7, 44.8), Vector2(5.2, 49.1), Vector2(3.3, 52.2), Vector2(1.1, 53.8), Vector2(-1.1, 53.8), Vector2(-3.3, 52.2), Vector2(-5.2, 49.1), Vector2(-6.7, 44.8), Vector2(-7.7, 39.6), Vector2(-8, 34), Vector2(-7.7, 28.4), Vector2(-6.7, 23.2), Vector2(-5.2, 18.9), Vector2(-3.3, 15.8), Vector2(-1.1, 14.2), Vector2(1.1, 14.2), Vector2(3.3, 15.8), Vector2(5.2, 18.9), Vector2(6.7, 23.2), Vector2(7.7, 28.4)]), Color("#b4551c")],
		],
		"gun": [
			["poly", PackedVector2Array([Vector2(10, -8), Vector2(24, -18), Vector2(30, -32), Vector2(25, -34), Vector2(20, -24), Vector2(8, -14)]), Color("#b4551c")],
		],
		"melee": [
			["poly", PackedVector2Array([Vector2(-10, -8), Vector2(-24, -18), Vector2(-30, -32), Vector2(-25, -34), Vector2(-20, -24), Vector2(-8, -14)]), Color("#b4551c")],
		],
		"can": [
			["circ", Vector2(0, 24), 9, Color("#ffb347")],
			["circ", Vector2(0, 24), 4, Color("#fff0b0")],
		],
		"head": [
			["line", PackedVector2Array([Vector2(5, -26), Vector2(12, -44), Vector2(22, -58)]), 3, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(12, -44), Vector2(19, -47)]), 2, Color("#b4551c")],
			["line", PackedVector2Array([Vector2(12, -44), Vector2(19, -40)]), 2, Color("#b4551c")],
			["line", PackedVector2Array([Vector2(17, -51), Vector2(24, -54)]), 2, Color("#b4551c")],
			["line", PackedVector2Array([Vector2(17, -51), Vector2(24, -47)]), 2, Color("#b4551c")],
			["line", PackedVector2Array([Vector2(22, -58), Vector2(29, -61)]), 2, Color("#b4551c")],
			["line", PackedVector2Array([Vector2(22, -58), Vector2(29, -54)]), 2, Color("#b4551c")],
			["line", PackedVector2Array([Vector2(-5, -26), Vector2(-12, -44), Vector2(-22, -58)]), 3, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-12, -44), Vector2(-19, -47)]), 2, Color("#b4551c")],
			["line", PackedVector2Array([Vector2(-12, -44), Vector2(-19, -40)]), 2, Color("#b4551c")],
			["line", PackedVector2Array([Vector2(-17, -51), Vector2(-24, -54)]), 2, Color("#b4551c")],
			["line", PackedVector2Array([Vector2(-17, -51), Vector2(-24, -47)]), 2, Color("#b4551c")],
			["line", PackedVector2Array([Vector2(-22, -58), Vector2(-29, -61)]), 2, Color("#b4551c")],
			["line", PackedVector2Array([Vector2(-22, -58), Vector2(-29, -54)]), 2, Color("#b4551c")],
			["poly", PackedVector2Array([Vector2(14, -18), Vector2(13.4, -14.3), Vector2(11.8, -11), Vector2(9.2, -8.2), Vector2(5.8, -6.2), Vector2(2, -5.1), Vector2(-2, -5.1), Vector2(-5.8, -6.2), Vector2(-9.2, -8.2), Vector2(-11.8, -11), Vector2(-13.4, -14.3), Vector2(-14, -18), Vector2(-13.4, -21.7), Vector2(-11.8, -25), Vector2(-9.2, -27.8), Vector2(-5.8, -29.8), Vector2(-2, -30.9), Vector2(2, -30.9), Vector2(5.8, -29.8), Vector2(9.2, -27.8), Vector2(11.8, -25), Vector2(13.4, -21.7)]), Color("#8a3a14")],
			["poly", PackedVector2Array([Vector2(9, -14), Vector2(8.6, -11.7), Vector2(7.6, -9.7), Vector2(5.9, -8), Vector2(3.7, -6.7), Vector2(1.3, -6.1), Vector2(-1.3, -6.1), Vector2(-3.7, -6.7), Vector2(-5.9, -8), Vector2(-7.6, -9.7), Vector2(-8.6, -11.7), Vector2(-9, -14), Vector2(-8.6, -16.3), Vector2(-7.6, -18.3), Vector2(-5.9, -20), Vector2(-3.7, -21.3), Vector2(-1.3, -21.9), Vector2(1.3, -21.9), Vector2(3.7, -21.3), Vector2(5.9, -20), Vector2(7.6, -18.3), Vector2(8.6, -16.3)]), Color("#b4551c")],
			["circ", Vector2(-7, -22), 3.2, Color("#ffe08a")],
			["circ", Vector2(7, -22), 3.2, Color("#ffe08a")],
		],
	},
	"plasma": {
		"leg": [
			["line", PackedVector2Array([Vector2(12, -6), Vector2(32, -18), Vector2(42, -34)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(14, 6), Vector2(38, 8), Vector2(50, 22)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(12, 16), Vector2(28, 30), Vector2(32, 48)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-12, -6), Vector2(-32, -18), Vector2(-42, -34)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, 6), Vector2(-38, 8), Vector2(-50, 22)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-12, 16), Vector2(-28, 30), Vector2(-32, 48)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(12, -6), Vector2(32, -18), Vector2(42, -34)]), 4, Color("#4a2f8f")],
			["line", PackedVector2Array([Vector2(14, 6), Vector2(38, 8), Vector2(50, 22)]), 4, Color("#4a2f8f")],
			["line", PackedVector2Array([Vector2(12, 16), Vector2(28, 30), Vector2(32, 48)]), 4, Color("#4a2f8f")],
			["line", PackedVector2Array([Vector2(-12, -6), Vector2(-32, -18), Vector2(-42, -34)]), 4, Color("#4a2f8f")],
			["line", PackedVector2Array([Vector2(-14, 6), Vector2(-38, 8), Vector2(-50, 22)]), 4, Color("#4a2f8f")],
			["line", PackedVector2Array([Vector2(-12, 16), Vector2(-28, 30), Vector2(-32, 48)]), 4, Color("#4a2f8f")],
		],
		"pack": [
			["poly", PackedVector2Array([Vector2(-8, 10), Vector2(-34, 0), Vector2(-50, 30), Vector2(-46, 70), Vector2(-30, 86), Vector2(-10, 60)]), Color("#cfd8ffb0")],
			["poly", PackedVector2Array([Vector2(8, 10), Vector2(34, 0), Vector2(50, 30), Vector2(46, 70), Vector2(30, 86), Vector2(10, 60)]), Color("#cfd8ffb0")],
			["line", PackedVector2Array([Vector2(-10, 14), Vector2(-36, 24), Vector2(-42, 70)]), 1.5, Color("#9b6cff")],
			["line", PackedVector2Array([Vector2(10, 14), Vector2(36, 24), Vector2(42, 70)]), 1.5, Color("#9b6cff")],
			["line", PackedVector2Array([Vector2(-10, 24), Vector2(-26, 40), Vector2(-30, 76)]), 1.5, Color("#9b6cff")],
			["line", PackedVector2Array([Vector2(10, 24), Vector2(26, 40), Vector2(30, 76)]), 1.5, Color("#9b6cff")],
			["poly", PackedVector2Array([Vector2(15, 38), Vector2(14.4, 45.9), Vector2(12.6, 53.1), Vector2(9.8, 59.2), Vector2(6.2, 63.5), Vector2(2.1, 65.7), Vector2(-2.1, 65.7), Vector2(-6.2, 63.5), Vector2(-9.8, 59.2), Vector2(-12.6, 53.1), Vector2(-14.4, 45.9), Vector2(-15, 38), Vector2(-14.4, 30.1), Vector2(-12.6, 22.9), Vector2(-9.8, 16.8), Vector2(-6.2, 12.5), Vector2(-2.1, 10.3), Vector2(2.1, 10.3), Vector2(6.2, 12.5), Vector2(9.8, 16.8), Vector2(12.6, 22.9), Vector2(14.4, 30.1)]), Color("#2c2060")],
			["poly", PackedVector2Array([Vector2(-14, 32), Vector2(14, 32), Vector2(15, 38), Vector2(-15, 38)]), Color("#9b6cff")],
			["poly", PackedVector2Array([Vector2(-13, 46), Vector2(13, 46), Vector2(12, 52), Vector2(-12, 52)]), Color("#9b6cff")],
			["poly", PackedVector2Array([Vector2(-10, 60), Vector2(10, 60), Vector2(7, 66), Vector2(-7, 66)]), Color("#9b6cff")],
		],
		"gun": [
			["poly", PackedVector2Array([Vector2(12, -8), Vector2(30, -18), Vector2(38, -34), Vector2(32, -38), Vector2(26, -26), Vector2(16, -18), Vector2(9, -14)]), Color("#4a2f8f")],
			["circ", Vector2(34, -36), 4, Color("#e6dcff")],
		],
		"melee": [
			["poly", PackedVector2Array([Vector2(-12, -8), Vector2(-30, -18), Vector2(-38, -34), Vector2(-32, -38), Vector2(-26, -26), Vector2(-16, -18), Vector2(-9, -14)]), Color("#4a2f8f")],
			["circ", Vector2(-34, -36), 4, Color("#e6dcff")],
		],
		"can": [
			["circ", Vector2(0, 22), 10, Color("#9b6cff")],
			["circ", Vector2(0, 22), 6, Color("#4a2f8f")],
			["circ", Vector2(0, 22), 2.5, Color("#e6dcff")],
		],
		"head": [
			["poly", PackedVector2Array([Vector2(18, -16), Vector2(17.3, -12.6), Vector2(15.1, -9.5), Vector2(11.8, -6.9), Vector2(7.5, -5.1), Vector2(2.6, -4.1), Vector2(-2.6, -4.1), Vector2(-7.5, -5.1), Vector2(-11.8, -6.9), Vector2(-15.1, -9.5), Vector2(-17.3, -12.6), Vector2(-18, -16), Vector2(-17.3, -19.4), Vector2(-15.1, -22.5), Vector2(-11.8, -25.1), Vector2(-7.5, -26.9), Vector2(-2.6, -27.9), Vector2(2.6, -27.9), Vector2(7.5, -26.9), Vector2(11.8, -25.1), Vector2(15.1, -22.5), Vector2(17.3, -19.4)]), Color("#4a2f8f")],
			["circ", Vector2(-15, -18), 8, Color("#ff4a5a")],
			["circ", Vector2(15, -18), 8, Color("#ff4a5a")],
			["circ", Vector2(-17, -20), 2.5, Color("#ffffff")],
			["circ", Vector2(17, -20), 2.5, Color("#ffffff")],
			["poly", PackedVector2Array([Vector2(7, -14), Vector2(6.7, -12), Vector2(5.9, -10.2), Vector2(4.6, -8.7), Vector2(2.9, -7.6), Vector2(1, -7.1), Vector2(-1, -7.1), Vector2(-2.9, -7.6), Vector2(-4.6, -8.7), Vector2(-5.9, -10.2), Vector2(-6.7, -12), Vector2(-7, -14), Vector2(-6.7, -16), Vector2(-5.9, -17.8), Vector2(-4.6, -19.3), Vector2(-2.9, -20.4), Vector2(-1, -20.9), Vector2(1, -20.9), Vector2(2.9, -20.4), Vector2(4.6, -19.3), Vector2(5.9, -17.8), Vector2(6.7, -16)]), Color("#9b6cff")],
			["line", PackedVector2Array([Vector2(-4, -28), Vector2(-6, -40)]), 2.5, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(4, -28), Vector2(6, -40)]), 2.5, Color("#1c1a20")],
		],
	},
	"beetle": {
		"leg": [
			["line", PackedVector2Array([Vector2(16, -10), Vector2(36, -18), Vector2(44, -34)]), 13, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(18, 6), Vector2(42, 8), Vector2(52, 20)]), 13, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(16, 20), Vector2(34, 34), Vector2(38, 50)]), 13, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-16, -10), Vector2(-36, -18), Vector2(-44, -34)]), 13, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-18, 6), Vector2(-42, 8), Vector2(-52, 20)]), 13, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-16, 20), Vector2(-34, 34), Vector2(-38, 50)]), 13, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(16, -10), Vector2(36, -18), Vector2(44, -34)]), 8, Color("#5c4524")],
			["line", PackedVector2Array([Vector2(18, 6), Vector2(42, 8), Vector2(52, 20)]), 8, Color("#5c4524")],
			["line", PackedVector2Array([Vector2(16, 20), Vector2(34, 34), Vector2(38, 50)]), 8, Color("#5c4524")],
			["line", PackedVector2Array([Vector2(-16, -10), Vector2(-36, -18), Vector2(-44, -34)]), 8, Color("#5c4524")],
			["line", PackedVector2Array([Vector2(-18, 6), Vector2(-42, 8), Vector2(-52, 20)]), 8, Color("#5c4524")],
			["line", PackedVector2Array([Vector2(-16, 20), Vector2(-34, 34), Vector2(-38, 50)]), 8, Color("#5c4524")],
		],
		"pack": [
			["poly", PackedVector2Array([Vector2(-2, 6), Vector2(-12.6, 7.9), Vector2(-20.3, 13), Vector2(-25, 20.3), Vector2(-26.8, 29), Vector2(-25.4, 38), Vector2(-20.8, 46.5), Vector2(-13.1, 53.5), Vector2(-2, 58)]), Color("#8a6a34")],
			["poly", PackedVector2Array([Vector2(2, 6), Vector2(12.6, 7.9), Vector2(20.3, 13), Vector2(25, 20.3), Vector2(26.8, 29), Vector2(25.4, 38), Vector2(20.8, 46.5), Vector2(13.1, 53.5), Vector2(2, 58)]), Color("#8a6a34")],
			["circ", Vector2(-15, 28), 4, Color("#3a2c18")],
			["circ", Vector2(15, 28), 4, Color("#3a2c18")],
			["circ", Vector2(-11, 43), 3, Color("#3a2c18")],
			["circ", Vector2(11, 43), 3, Color("#3a2c18")],
		],
		"gun": [
			["poly", PackedVector2Array([Vector2(14, -10), Vector2(34, -22), Vector2(40, -52), Vector2(30, -62), Vector2(32, -46), Vector2(22, -28), Vector2(10, -18)]), Color("#8a6a34")],
		],
		"melee": [
			["poly", PackedVector2Array([Vector2(-14, -10), Vector2(-36, -20), Vector2(-40.3, -27.6), Vector2(-42.9, -35.1), Vector2(-43.8, -42.3), Vector2(-43.2, -49), Vector2(-41.3, -55), Vector2(-38, -59.9), Vector2(-33.5, -63.7), Vector2(-28, -66), Vector2(-31.2, -60.9), Vector2(-33.3, -56.3), Vector2(-34.5, -52), Vector2(-34.8, -48.2), Vector2(-34.2, -44.9), Vector2(-32.8, -42.1), Vector2(-30.7, -39.8), Vector2(-28, -38), Vector2(-34, -54), Vector2(-29.3, -51.4), Vector2(-25.7, -48.2), Vector2(-23, -44.6), Vector2(-21.2, -40.8), Vector2(-20.3, -36.8), Vector2(-20.2, -32.9), Vector2(-20.8, -29.3), Vector2(-22, -26), Vector2(-10, -18)]), Color("#5c4524")],
		],
		"can": [
			["poly", PackedVector2Array([Vector2(8, 2), Vector2(14, -18), Vector2(24, -18), Vector2(30, 2)]), Color("#3a2c18")],
			["circ", Vector2(19, 6), 11, Color("#8a6a34")],
			["circ", Vector2(19, -18), 5, Color("#ffe08a")],
		],
		"head": [
			["poly", PackedVector2Array([Vector2(17, -18), Vector2(16.4, -14.4), Vector2(14.7, -11), Vector2(12, -8.1), Vector2(8.5, -5.9), Vector2(4.4, -4.5), Vector2(0, -4), Vector2(-4.4, -4.5), Vector2(-8.5, -5.9), Vector2(-12, -8.1), Vector2(-14.7, -11), Vector2(-16.4, -14.4), Vector2(-17, -18), Vector2(-16.4, -21.6), Vector2(-14.7, -25), Vector2(-12, -27.9), Vector2(-8.5, -30.1), Vector2(-4.4, -31.5), Vector2(-0, -32), Vector2(4.4, -31.5), Vector2(8.5, -30.1), Vector2(12, -27.9), Vector2(14.7, -25), Vector2(16.4, -21.6)]), Color("#8a6a34")],
			["poly", PackedVector2Array([Vector2(-5, -28), Vector2(0, -54), Vector2(5, -28)]), Color("#3a2c18")],
			["circ", Vector2(-10, -22), 4, Color("#ffe08a")],
			["circ", Vector2(10, -22), 4, Color("#ffe08a")],
		],
	},
	"spider": {
		"leg": [
			["line", PackedVector2Array([Vector2(14, -8), Vector2(34, -34), Vector2(44, -54)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(16, -2), Vector2(46, -18), Vector2(62, -12)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(16, 6), Vector2(46, 14), Vector2(58, 34)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(14, 12), Vector2(30, 34), Vector2(34, 56)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, -8), Vector2(-34, -34), Vector2(-44, -54)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-16, -2), Vector2(-46, -18), Vector2(-62, -12)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-16, 6), Vector2(-46, 14), Vector2(-58, 34)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, 12), Vector2(-30, 34), Vector2(-34, 56)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(14, -8), Vector2(34, -34), Vector2(44, -54)]), 5, Color("#7a8196")],
			["line", PackedVector2Array([Vector2(16, -2), Vector2(46, -18), Vector2(62, -12)]), 5, Color("#7a8196")],
			["line", PackedVector2Array([Vector2(16, 6), Vector2(46, 14), Vector2(58, 34)]), 5, Color("#7a8196")],
			["line", PackedVector2Array([Vector2(14, 12), Vector2(30, 34), Vector2(34, 56)]), 5, Color("#7a8196")],
			["line", PackedVector2Array([Vector2(-14, -8), Vector2(-34, -34), Vector2(-44, -54)]), 5, Color("#7a8196")],
			["line", PackedVector2Array([Vector2(-16, -2), Vector2(-46, -18), Vector2(-62, -12)]), 5, Color("#7a8196")],
			["line", PackedVector2Array([Vector2(-16, 6), Vector2(-46, 14), Vector2(-58, 34)]), 5, Color("#7a8196")],
			["line", PackedVector2Array([Vector2(-14, 12), Vector2(-30, 34), Vector2(-34, 56)]), 5, Color("#7a8196")],
		],
		"pack": [
			["poly", PackedVector2Array([Vector2(26, 35), Vector2(25.1, 42), Vector2(22.5, 48.5), Vector2(18.4, 54.1), Vector2(13, 58.4), Vector2(6.7, 61.1), Vector2(0, 62), Vector2(-6.7, 61.1), Vector2(-13, 58.4), Vector2(-18.4, 54.1), Vector2(-22.5, 48.5), Vector2(-25.1, 42), Vector2(-26, 35), Vector2(-25.1, 28), Vector2(-22.5, 21.5), Vector2(-18.4, 15.9), Vector2(-13, 11.6), Vector2(-6.7, 8.9), Vector2(-0, 8), Vector2(6.7, 8.9), Vector2(13, 11.6), Vector2(18.4, 15.9), Vector2(22.5, 21.5), Vector2(25.1, 28)]), Color("#434858")],
			["poly", PackedVector2Array([Vector2(-9, 22), Vector2(9, 22), Vector2(2, 34), Vector2(9, 48), Vector2(-9, 48), Vector2(-2, 34)]), Color("#f4f7ff")],
		],
		"gun": [
			["poly", PackedVector2Array([Vector2(12, -14), Vector2(28, -30), Vector2(32, -48), Vector2(24, -60), Vector2(42, -46), Vector2(40, -28), Vector2(20, -8)]), Color("#aeb6c8")],
			["circ", Vector2(24, -60), 5, Color("#f4f7ff")],
		],
		"melee": [
			["poly", PackedVector2Array([Vector2(-12, -14), Vector2(-30, -26), Vector2(-44, -48), Vector2(-40, -28), Vector2(-54, -36), Vector2(-36, -14), Vector2(-20, -8)]), Color("#7a8196")],
		],
		"can": [
			["circ", Vector2(19, 4), 13, Color("#aeb6c8")],
			["line", PackedVector2Array([Vector2(7, 4), Vector2(31, 4)]), 1.5, Color("#f4f7ff")],
			["line", PackedVector2Array([Vector2(19, -8), Vector2(19, 16)]), 1.5, Color("#f4f7ff")],
			["line", PackedVector2Array([Vector2(11, -4), Vector2(27, 12)]), 1.5, Color("#f4f7ff")],
			["line", PackedVector2Array([Vector2(27, -4), Vector2(11, 12)]), 1.5, Color("#f4f7ff")],
		],
		"head": [
			["circ", Vector2(0, -16), 16, Color("#aeb6c8")],
			["circ", Vector2(-7, -24), 4, Color("#f4f7ff")],
			["circ", Vector2(7, -24), 4, Color("#f4f7ff")],
			["circ", Vector2(-12, -16), 2.5, Color("#f4f7ff")],
			["circ", Vector2(12, -16), 2.5, Color("#f4f7ff")],
			["circ", Vector2(-4, -30), 2, Color("#f4f7ff")],
			["circ", Vector2(4, -30), 2, Color("#f4f7ff")],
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
	"air": {
		"leg": [
			["poly", PackedVector2Array([Vector2(12, -6), Vector2(30, -22), Vector2(52, -34), Vector2(70, -34), Vector2(74, -26), Vector2(64, -16), Vector2(40, -4), Vector2(14, 2)]), Color("#bfeef5")],
			["poly", PackedVector2Array([Vector2(14, 8), Vector2(40, 8), Vector2(62, 18), Vector2(68, 30), Vector2(58, 36), Vector2(38, 30), Vector2(20, 20), Vector2(12, 14)]), Color("#bfeef5")],
			["line", PackedVector2Array([Vector2(14, -3), Vector2(44, -22), Vector2(66, -29)]), 1.5, Color("#1b7682")],
			["line", PackedVector2Array([Vector2(15, 11), Vector2(40, 18), Vector2(61, 29)]), 1.5, Color("#1b7682")],
			["poly", PackedVector2Array([Vector2(-12, -6), Vector2(-30, -22), Vector2(-52, -34), Vector2(-70, -34), Vector2(-74, -26), Vector2(-64, -16), Vector2(-40, -4), Vector2(-14, 2)]), Color("#bfeef5")],
			["poly", PackedVector2Array([Vector2(-14, 8), Vector2(-40, 8), Vector2(-62, 18), Vector2(-68, 30), Vector2(-58, 36), Vector2(-38, 30), Vector2(-20, 20), Vector2(-12, 14)]), Color("#bfeef5")],
			["line", PackedVector2Array([Vector2(-14, -3), Vector2(-44, -22), Vector2(-66, -29)]), 1.5, Color("#1b7682")],
			["line", PackedVector2Array([Vector2(-15, 11), Vector2(-40, 18), Vector2(-61, 29)]), 1.5, Color("#1b7682")],
			["line", PackedVector2Array([Vector2(14, -10), Vector2(26, -28), Vector2(22, -40)]), 6, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(16, 0), Vector2(34, -4), Vector2(44, -14)]), 6, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, -10), Vector2(-26, -28), Vector2(-22, -40)]), 6, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-16, 0), Vector2(-34, -4), Vector2(-44, -14)]), 6, Color("#1c1a20")],
		],
		"pack": [
			["line", PackedVector2Array([Vector2(0, 22), Vector2(0, 64)]), 9, Color("#1c1a20")],
			["circ", Vector2(0, 28), 10, Color("#2fbac4")],
			["circ", Vector2(0, 36.2), 8.6, Color("#1b7682")],
			["circ", Vector2(0, 44.5), 7.2, Color("#2fbac4")],
			["circ", Vector2(0, 52.8), 5.8, Color("#1b7682")],
			["circ", Vector2(0, 60.2), 5, Color("#e2fdff")],
			["poly", PackedVector2Array([Vector2(-2, 62.5), Vector2(-12, 73), Vector2(-4, 68.5), Vector2(0, 65.5), Vector2(4, 68.5), Vector2(12, 73), Vector2(2, 62.5)]), Color("#2fbac4")],
		],
		"gun": [
			["poly", PackedVector2Array([Vector2(12, -12), Vector2(26, -30), Vector2(27, -66), Vector2(34, -40), Vector2(36, -24), Vector2(22, -6)]), Color("#2fbac4")],
			["line", PackedVector2Array([Vector2(27, -34), Vector2(27, -60)]), 2, Color("#e2fdff")],
		],
		"melee": [
			["poly", PackedVector2Array([Vector2(-12, -12), Vector2(-28, -24), Vector2(-40, -46), Vector2(-58, -52), Vector2(-52, -34), Vector2(-40, -22), Vector2(-36, -30), Vector2(-32, -14), Vector2(-16, -8)]), Color("#1b7682")],
			["line", PackedVector2Array([Vector2(-28, -26), Vector2(-42, -44), Vector2(-54, -49)]), 2, Color("#e2fdff")],
		],
		"can": [
			["circ", Vector2(19, 4), 13, Color("#2fbac4")],
			["line", PackedVector2Array([Vector2(19, 4), Vector2(24, 1), Vector2(26, 6), Vector2(21, 12), Vector2(13, 10), Vector2(11, 3), Vector2(15, -4), Vector2(23, -6), Vector2(29, -1)]), 2, Color("#e2fdff")],
		],
		"head": [
			["circ", Vector2(0, -18), 11, Color("#1b7682")],
			["circ", Vector2(-11, -23), 12, Color("#2fbac4")],
			["circ", Vector2(11, -23), 12, Color("#2fbac4")],
			["circ", Vector2(-14, -27), 4, Color("#e2fdff")],
			["circ", Vector2(14, -27), 4, Color("#e2fdff")],
			["line", PackedVector2Array([Vector2(-4, -30), Vector2(-9, -44)]), 2, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(4, -30), Vector2(9, -44)]), 2, Color("#1c1a20")],
		],
	},
	"earth": {
		"leg": [
			["line", PackedVector2Array([Vector2(14, -6), Vector2(30, -1)]), 7, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(14, -6), Vector2(30, -1)]), 3.5, Color("#a08a6c")],
			["line", PackedVector2Array([Vector2(14, 4), Vector2(33, 9)]), 7, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(14, 4), Vector2(33, 9)]), 3.5, Color("#a08a6c")],
			["line", PackedVector2Array([Vector2(14, 14), Vector2(30, 19)]), 7, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(14, 14), Vector2(30, 19)]), 3.5, Color("#a08a6c")],
			["line", PackedVector2Array([Vector2(14, 24), Vector2(33, 29)]), 7, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(14, 24), Vector2(33, 29)]), 3.5, Color("#a08a6c")],
			["line", PackedVector2Array([Vector2(14, 34), Vector2(30, 39)]), 7, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(14, 34), Vector2(30, 39)]), 3.5, Color("#a08a6c")],
			["line", PackedVector2Array([Vector2(-14, -6), Vector2(-30, -1)]), 7, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, -6), Vector2(-30, -1)]), 3.5, Color("#a08a6c")],
			["line", PackedVector2Array([Vector2(-14, 4), Vector2(-33, 9)]), 7, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, 4), Vector2(-33, 9)]), 3.5, Color("#a08a6c")],
			["line", PackedVector2Array([Vector2(-14, 14), Vector2(-30, 19)]), 7, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, 14), Vector2(-30, 19)]), 3.5, Color("#a08a6c")],
			["line", PackedVector2Array([Vector2(-14, 24), Vector2(-33, 29)]), 7, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, 24), Vector2(-33, 29)]), 3.5, Color("#a08a6c")],
			["line", PackedVector2Array([Vector2(-14, 34), Vector2(-30, 39)]), 7, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, 34), Vector2(-30, 39)]), 3.5, Color("#a08a6c")],
		],
		"pack": [
			["poly", PackedVector2Array([Vector2(26, 22), Vector2(24.7, 24.8), Vector2(21, 27.3), Vector2(15.3, 29.3), Vector2(8, 30.6), Vector2(0, 31), Vector2(-8, 30.6), Vector2(-15.3, 29.3), Vector2(-21, 27.3), Vector2(-24.7, 24.8), Vector2(-26, 22), Vector2(-24.7, 19.2), Vector2(-21, 16.7), Vector2(-15.3, 14.7), Vector2(-8, 13.4), Vector2(-0, 13), Vector2(8, 13.4), Vector2(15.3, 14.7), Vector2(21, 16.7), Vector2(24.7, 19.2)]), Color("#7b6a55")],
			["line", PackedVector2Array([Vector2(-15.6, 19), Vector2(15.6, 19)]), 2, Color("#e1d3b8")],
			["poly", PackedVector2Array([Vector2(28, 34), Vector2(26.6, 36.8), Vector2(22.7, 39.3), Vector2(16.5, 41.3), Vector2(8.7, 42.6), Vector2(0, 43), Vector2(-8.7, 42.6), Vector2(-16.5, 41.3), Vector2(-22.7, 39.3), Vector2(-26.6, 36.8), Vector2(-28, 34), Vector2(-26.6, 31.2), Vector2(-22.7, 28.7), Vector2(-16.5, 26.7), Vector2(-8.7, 25.4), Vector2(-0, 25), Vector2(8.7, 25.4), Vector2(16.5, 26.7), Vector2(22.7, 28.7), Vector2(26.6, 31.2)]), Color("#a08a6c")],
			["line", PackedVector2Array([Vector2(-16.8, 31), Vector2(16.8, 31)]), 2, Color("#e1d3b8")],
			["poly", PackedVector2Array([Vector2(27, 46), Vector2(25.7, 48.8), Vector2(21.8, 51.3), Vector2(15.9, 53.3), Vector2(8.3, 54.6), Vector2(0, 55), Vector2(-8.3, 54.6), Vector2(-15.9, 53.3), Vector2(-21.8, 51.3), Vector2(-25.7, 48.8), Vector2(-27, 46), Vector2(-25.7, 43.2), Vector2(-21.8, 40.7), Vector2(-15.9, 38.7), Vector2(-8.3, 37.4), Vector2(-0, 37), Vector2(8.3, 37.4), Vector2(15.9, 38.7), Vector2(21.8, 40.7), Vector2(25.7, 43.2)]), Color("#7b6a55")],
			["line", PackedVector2Array([Vector2(-16.2, 43), Vector2(16.2, 43)]), 2, Color("#e1d3b8")],
			["poly", PackedVector2Array([Vector2(24, 58), Vector2(22.8, 60.8), Vector2(19.4, 63.3), Vector2(14.1, 65.3), Vector2(7.4, 66.6), Vector2(0, 67), Vector2(-7.4, 66.6), Vector2(-14.1, 65.3), Vector2(-19.4, 63.3), Vector2(-22.8, 60.8), Vector2(-24, 58), Vector2(-22.8, 55.2), Vector2(-19.4, 52.7), Vector2(-14.1, 50.7), Vector2(-7.4, 49.4), Vector2(-0, 49), Vector2(7.4, 49.4), Vector2(14.1, 50.7), Vector2(19.4, 52.7), Vector2(22.8, 55.2)]), Color("#a08a6c")],
			["line", PackedVector2Array([Vector2(-14.4, 55), Vector2(14.4, 55)]), 2, Color("#e1d3b8")],
			["poly", PackedVector2Array([Vector2(19, 69), Vector2(18.1, 72.7), Vector2(15.4, 76.1), Vector2(11.2, 78.7), Vector2(5.9, 80.4), Vector2(0, 81), Vector2(-5.9, 80.4), Vector2(-11.2, 78.7), Vector2(-15.4, 76.1), Vector2(-18.1, 72.7), Vector2(-19, 69), Vector2(-18.1, 65.3), Vector2(-15.4, 61.9), Vector2(-11.2, 59.3), Vector2(-5.9, 57.6), Vector2(-0, 57), Vector2(5.9, 57.6), Vector2(11.2, 59.3), Vector2(15.4, 61.9), Vector2(18.1, 65.3)]), Color("#7b6a55")],
			["line", PackedVector2Array([Vector2(-11.4, 66), Vector2(11.4, 66)]), 2, Color("#e1d3b8")],
		],
		"gun": [
			["line", PackedVector2Array([Vector2(14, -10), Vector2(28, -30)]), 11, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(14, -10), Vector2(28, -30)]), 7, Color("#a08a6c")],
			["circ", Vector2(30, -38), 12, Color("#8c8f99")],
			["circ", Vector2(27, -41), 4, Color("#e1d3b8")],
		],
		"melee": [
			["line", PackedVector2Array([Vector2(-14, -10), Vector2(-32, -32)]), 14, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, -10), Vector2(-32, -32)]), 9, Color("#a08a6c")],
			["poly", PackedVector2Array([Vector2(-18, -42), Vector2(-18.9, -37.4), Vector2(-21.4, -33.2), Vector2(-25.4, -29.9), Vector2(-30.4, -27.7), Vector2(-36, -27), Vector2(-41.6, -27.7), Vector2(-46.6, -29.9), Vector2(-50.6, -33.2), Vector2(-53.1, -37.4), Vector2(-54, -42), Vector2(-53.1, -46.6), Vector2(-50.6, -50.8), Vector2(-46.6, -54.1), Vector2(-41.6, -56.3), Vector2(-36, -57), Vector2(-30.4, -56.3), Vector2(-25.4, -54.1), Vector2(-21.4, -50.8), Vector2(-18.9, -46.6)]), Color("#8c8f99")],
			["poly", PackedVector2Array([Vector2(-46, -52), Vector2(-40, -62), Vector2(-34, -52)]), Color("#e1d3b8")],
			["poly", PackedVector2Array([Vector2(-36, -54), Vector2(-30, -64), Vector2(-24, -54)]), Color("#e1d3b8")],
		],
		"can": [
			["circ", Vector2(19, 4), 11, Color("#8c8f99")],
			["circ", Vector2(28, -3), 7, Color("#7b6a55")],
			["circ", Vector2(11, -4), 7, Color("#a08a6c")],
			["circ", Vector2(19, 4), 4, Color("#e1d3b8")],
		],
		"head": [
			["circ", Vector2(0, -18), 12, Color("#a08a6c")],
			["poly", PackedVector2Array([Vector2(-14, -22), Vector2(-8, -34), Vector2(8, -34), Vector2(14, -22), Vector2(0, -26)]), Color("#7b6a55")],
			["circ", Vector2(-6, -20), 3, Color("#e1d3b8")],
			["circ", Vector2(6, -20), 3, Color("#e1d3b8")],
			["line", PackedVector2Array([Vector2(-5, -32), Vector2(-12, -46)]), 2.5, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(5, -32), Vector2(12, -46)]), 2.5, Color("#1c1a20")],
		],
	},
	"crab": {
		"leg": [
			["line", PackedVector2Array([Vector2(17, -6), Vector2(40, -14), Vector2(54, -4)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(18, 6), Vector2(44, 12), Vector2(58, 26)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(16, 18), Vector2(36, 34), Vector2(44, 50)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-17, -6), Vector2(-40, -14), Vector2(-54, -4)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-18, 6), Vector2(-44, 12), Vector2(-58, 26)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-16, 18), Vector2(-36, 34), Vector2(-44, 50)]), 10, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(17, -6), Vector2(40, -14), Vector2(54, -4)]), 6, Color("#1f4a96")],
			["line", PackedVector2Array([Vector2(18, 6), Vector2(44, 12), Vector2(58, 26)]), 6, Color("#1f4a96")],
			["line", PackedVector2Array([Vector2(16, 18), Vector2(36, 34), Vector2(44, 50)]), 6, Color("#1f4a96")],
			["line", PackedVector2Array([Vector2(-17, -6), Vector2(-40, -14), Vector2(-54, -4)]), 6, Color("#1f4a96")],
			["line", PackedVector2Array([Vector2(-18, 6), Vector2(-44, 12), Vector2(-58, 26)]), 6, Color("#1f4a96")],
			["line", PackedVector2Array([Vector2(-16, 18), Vector2(-36, 34), Vector2(-44, 50)]), 6, Color("#1f4a96")],
		],
		"pack": [
			["poly", PackedVector2Array([Vector2(26, 30), Vector2(24.9, 36.8), Vector2(21.9, 43), Vector2(17, 48.1), Vector2(10.8, 51.8), Vector2(3.7, 53.8), Vector2(-3.7, 53.8), Vector2(-10.8, 51.8), Vector2(-17, 48.1), Vector2(-21.9, 43), Vector2(-24.9, 36.8), Vector2(-26, 30), Vector2(-24.9, 23.2), Vector2(-21.9, 17), Vector2(-17, 11.9), Vector2(-10.8, 8.2), Vector2(-3.7, 6.2), Vector2(3.7, 6.2), Vector2(10.8, 8.2), Vector2(17, 11.9), Vector2(21.9, 17), Vector2(24.9, 23.2)]), Color("#3f7fd6")],
			["poly", PackedVector2Array([Vector2(15, 26), Vector2(14.4, 29.4), Vector2(12.6, 32.5), Vector2(9.8, 35.1), Vector2(6.2, 36.9), Vector2(2.1, 37.9), Vector2(-2.1, 37.9), Vector2(-6.2, 36.9), Vector2(-9.8, 35.1), Vector2(-12.6, 32.5), Vector2(-14.4, 29.4), Vector2(-15, 26), Vector2(-14.4, 22.6), Vector2(-12.6, 19.5), Vector2(-9.8, 16.9), Vector2(-6.2, 15.1), Vector2(-2.1, 14.1), Vector2(2.1, 14.1), Vector2(6.2, 15.1), Vector2(9.8, 16.9), Vector2(12.6, 19.5), Vector2(14.4, 22.6)]), Color("#5b9be8")],
			["circ", Vector2(-12, 38), 3, Color("#1f4a96")],
			["circ", Vector2(12, 38), 3, Color("#1f4a96")],
		],
		"gun": [
			["poly", PackedVector2Array([Vector2(14, -10), Vector2(34, -20), Vector2(46, -40), Vector2(44, -56), Vector2(36, -62), Vector2(30, -52), Vector2(26, -44), Vector2(20, -48), Vector2(22, -60), Vector2(14, -64), Vector2(8, -52), Vector2(12, -30)]), Color("#e8663c")],
		],
		"melee": [
			["poly", PackedVector2Array([Vector2(-14, -10), Vector2(-34, -20), Vector2(-46, -40), Vector2(-44, -56), Vector2(-36, -62), Vector2(-30, -52), Vector2(-26, -44), Vector2(-20, -48), Vector2(-22, -60), Vector2(-14, -64), Vector2(-8, -52), Vector2(-12, -30)]), Color("#e8663c")],
		],
		"can": [
			["circ", Vector2(21, 6), 9, Color("#9ad0ff")],
			["circ", Vector2(21, 6), 4, Color("#3f7fd6")],
			["circ", Vector2(30, 14), 4, Color("#9ad0ff")],
		],
		"head": [
			["line", PackedVector2Array([Vector2(-7, -22), Vector2(-8, -38)]), 5, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(7, -22), Vector2(8, -38)]), 5, Color("#1c1a20")],
			["circ", Vector2(-8, -40), 6, Color("#9ad0ff")],
			["circ", Vector2(8, -40), 6, Color("#9ad0ff")],
			["circ", Vector2(-8, -41), 2.5, Color("#1c1a20")],
			["circ", Vector2(8, -41), 2.5, Color("#1c1a20")],
			["poly", PackedVector2Array([Vector2(14, -16), Vector2(13.4, -12.9), Vector2(11.8, -10.1), Vector2(9.2, -7.7), Vector2(5.8, -6), Vector2(2, -5.1), Vector2(-2, -5.1), Vector2(-5.8, -6), Vector2(-9.2, -7.7), Vector2(-11.8, -10.1), Vector2(-13.4, -12.9), Vector2(-14, -16), Vector2(-13.4, -19.1), Vector2(-11.8, -21.9), Vector2(-9.2, -24.3), Vector2(-5.8, -26), Vector2(-2, -26.9), Vector2(2, -26.9), Vector2(5.8, -26), Vector2(9.2, -24.3), Vector2(11.8, -21.9), Vector2(13.4, -19.1)]), Color("#3f7fd6")],
		],
	},
	"wasp": {
		"leg": [
			["line", PackedVector2Array([Vector2(14, -8), Vector2(30, -20), Vector2(38, -38)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(16, 6), Vector2(36, 8), Vector2(46, 22)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(14, 18), Vector2(28, 34), Vector2(32, 50)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, -8), Vector2(-30, -20), Vector2(-38, -38)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-16, 6), Vector2(-36, 8), Vector2(-46, 22)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, 18), Vector2(-28, 34), Vector2(-32, 50)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(14, -8), Vector2(30, -20), Vector2(38, -38)]), 4, Color("#2a2216")],
			["line", PackedVector2Array([Vector2(16, 6), Vector2(36, 8), Vector2(46, 22)]), 4, Color("#2a2216")],
			["line", PackedVector2Array([Vector2(14, 18), Vector2(28, 34), Vector2(32, 50)]), 4, Color("#2a2216")],
			["line", PackedVector2Array([Vector2(-14, -8), Vector2(-30, -20), Vector2(-38, -38)]), 4, Color("#2a2216")],
			["line", PackedVector2Array([Vector2(-16, 6), Vector2(-36, 8), Vector2(-46, 22)]), 4, Color("#2a2216")],
			["line", PackedVector2Array([Vector2(-14, 18), Vector2(-28, 34), Vector2(-32, 50)]), 4, Color("#2a2216")],
		],
		"pack": [
			["poly", PackedVector2Array([Vector2(-12, 12), Vector2(-44, 2), Vector2(-52, 26), Vector2(-30, 40), Vector2(-10, 28)]), Color("#cfe8ffd0")],
			["poly", PackedVector2Array([Vector2(12, 12), Vector2(44, 2), Vector2(52, 26), Vector2(30, 40), Vector2(10, 28)]), Color("#cfe8ffd0")],
			["poly", PackedVector2Array([Vector2(19, 44), Vector2(18.2, 52.5), Vector2(16, 60.2), Vector2(12.4, 66.7), Vector2(7.9, 71.3), Vector2(2.7, 73.7), Vector2(-2.7, 73.7), Vector2(-7.9, 71.3), Vector2(-12.4, 66.7), Vector2(-16, 60.2), Vector2(-18.2, 52.5), Vector2(-19, 44), Vector2(-18.2, 35.5), Vector2(-16, 27.8), Vector2(-12.4, 21.3), Vector2(-7.9, 16.7), Vector2(-2.7, 14.3), Vector2(2.7, 14.3), Vector2(7.9, 16.7), Vector2(12.4, 21.3), Vector2(16, 27.8), Vector2(18.2, 35.5)]), Color("#f2c230")],
			["poly", PackedVector2Array([Vector2(-17, 34), Vector2(17, 34), Vector2(18, 42), Vector2(-18, 42)]), Color("#2a2216")],
			["poly", PackedVector2Array([Vector2(-14, 50), Vector2(14, 50), Vector2(11, 58), Vector2(-11, 58)]), Color("#2a2216")],
			["poly", PackedVector2Array([Vector2(-3, 72), Vector2(0, 86), Vector2(3, 72)]), Color("#2a2216")],
		],
		"gun": [
			["poly", PackedVector2Array([Vector2(12, -10), Vector2(32, -22), Vector2(40, -42), Vector2(34, -48), Vector2(28, -34), Vector2(18, -24), Vector2(9, -18)]), Color("#2a2216")],
			["poly", PackedVector2Array([Vector2(34, -48), Vector2(38, -60), Vector2(30, -52)]), Color("#ffe58a")],
		],
		"melee": [
			["poly", PackedVector2Array([Vector2(-12, -10), Vector2(-32, -22), Vector2(-40, -42), Vector2(-34, -48), Vector2(-28, -34), Vector2(-18, -24), Vector2(-9, -18)]), Color("#2a2216")],
			["poly", PackedVector2Array([Vector2(-34, -48), Vector2(-38, -60), Vector2(-30, -52)]), Color("#ffe58a")],
		],
		"can": [
			["circ", Vector2(22, 8), 9, Color("#f2c230")],
			["circ", Vector2(22, 8), 4, Color("#2a2216")],
		],
		"head": [
			["line", PackedVector2Array([Vector2(-6, -30), Vector2(-14, -50), Vector2(-24, -58)]), 5, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(6, -30), Vector2(14, -50), Vector2(24, -58)]), 5, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-6, -30), Vector2(-14, -50), Vector2(-24, -58)]), 2.5, Color("#2a2216")],
			["line", PackedVector2Array([Vector2(6, -30), Vector2(14, -50), Vector2(24, -58)]), 2.5, Color("#2a2216")],
			["poly", PackedVector2Array([Vector2(15, -20), Vector2(14.4, -16.1), Vector2(12.6, -12.4), Vector2(9.8, -9.4), Vector2(6.2, -7.3), Vector2(2.1, -6.1), Vector2(-2.1, -6.1), Vector2(-6.2, -7.3), Vector2(-9.8, -9.4), Vector2(-12.6, -12.4), Vector2(-14.4, -16.1), Vector2(-15, -20), Vector2(-14.4, -23.9), Vector2(-12.6, -27.6), Vector2(-9.8, -30.6), Vector2(-6.2, -32.7), Vector2(-2.1, -33.9), Vector2(2.1, -33.9), Vector2(6.2, -32.7), Vector2(9.8, -30.6), Vector2(12.6, -27.6), Vector2(14.4, -23.9)]), Color("#f2c230")],
			["poly", PackedVector2Array([Vector2(-2, -24), Vector2(-2.2, -22), Vector2(-3, -20.2), Vector2(-4.1, -18.7), Vector2(-5.5, -17.6), Vector2(-7.1, -17.1), Vector2(-8.9, -17.1), Vector2(-10.5, -17.6), Vector2(-11.9, -18.7), Vector2(-13, -20.2), Vector2(-13.8, -22), Vector2(-14, -24), Vector2(-13.8, -26), Vector2(-13, -27.8), Vector2(-11.9, -29.3), Vector2(-10.5, -30.4), Vector2(-8.9, -30.9), Vector2(-7.1, -30.9), Vector2(-5.5, -30.4), Vector2(-4.1, -29.3), Vector2(-3, -27.8), Vector2(-2.2, -26)]), Color("#2a2216")],
			["poly", PackedVector2Array([Vector2(14, -24), Vector2(13.8, -22), Vector2(13, -20.2), Vector2(11.9, -18.7), Vector2(10.5, -17.6), Vector2(8.9, -17.1), Vector2(7.1, -17.1), Vector2(5.5, -17.6), Vector2(4.1, -18.7), Vector2(3, -20.2), Vector2(2.2, -22), Vector2(2, -24), Vector2(2.2, -26), Vector2(3, -27.8), Vector2(4.1, -29.3), Vector2(5.5, -30.4), Vector2(7.1, -30.9), Vector2(8.9, -30.9), Vector2(10.5, -30.4), Vector2(11.9, -29.3), Vector2(13, -27.8), Vector2(13.8, -26)]), Color("#2a2216")],
			["circ", Vector2(-9, -26), 2, Color("#ffe58a")],
			["circ", Vector2(9, -26), 2, Color("#ffe58a")],
			["poly", PackedVector2Array([Vector2(-5, -8), Vector2(0, -1), Vector2(5, -8)]), Color("#2a2216")],
		],
	},
	"firefly": {
		"leg": [
			["line", PackedVector2Array([Vector2(12, -6), Vector2(30, -14), Vector2(40, -26)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(14, 6), Vector2(34, 10), Vector2(44, 24)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(12, 18), Vector2(26, 32), Vector2(30, 48)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-12, -6), Vector2(-30, -14), Vector2(-40, -26)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-14, 6), Vector2(-34, 10), Vector2(-44, 24)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-12, 18), Vector2(-26, 32), Vector2(-30, 48)]), 8, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(12, -6), Vector2(30, -14), Vector2(40, -26)]), 4, Color("#3a2a22")],
			["line", PackedVector2Array([Vector2(14, 6), Vector2(34, 10), Vector2(44, 24)]), 4, Color("#3a2a22")],
			["line", PackedVector2Array([Vector2(12, 18), Vector2(26, 32), Vector2(30, 48)]), 4, Color("#3a2a22")],
			["line", PackedVector2Array([Vector2(-12, -6), Vector2(-30, -14), Vector2(-40, -26)]), 4, Color("#3a2a22")],
			["line", PackedVector2Array([Vector2(-14, 6), Vector2(-34, 10), Vector2(-44, 24)]), 4, Color("#3a2a22")],
			["line", PackedVector2Array([Vector2(-12, 18), Vector2(-26, 32), Vector2(-30, 48)]), 4, Color("#3a2a22")],
		],
		"pack": [
			["poly", PackedVector2Array([Vector2(-12, 16), Vector2(-40, 10), Vector2(-46, 40), Vector2(-22, 50), Vector2(-10, 34)]), Color("#d8e6f0b0")],
			["poly", PackedVector2Array([Vector2(12, 16), Vector2(40, 10), Vector2(46, 40), Vector2(22, 50), Vector2(10, 34)]), Color("#d8e6f0b0")],
			["poly", PackedVector2Array([Vector2(17, 40), Vector2(16.3, 47.3), Vector2(14.3, 54.1), Vector2(11.1, 59.6), Vector2(7.1, 63.7), Vector2(2.4, 65.7), Vector2(-2.4, 65.7), Vector2(-7.1, 63.7), Vector2(-11.1, 59.6), Vector2(-14.3, 54.1), Vector2(-16.3, 47.3), Vector2(-17, 40), Vector2(-16.3, 32.7), Vector2(-14.3, 25.9), Vector2(-11.1, 20.4), Vector2(-7.1, 16.3), Vector2(-2.4, 14.3), Vector2(2.4, 14.3), Vector2(7.1, 16.3), Vector2(11.1, 20.4), Vector2(14.3, 25.9), Vector2(16.3, 32.7)]), Color("#3a2a22")],
			["poly", PackedVector2Array([Vector2(13, 58), Vector2(12.5, 61.7), Vector2(10.9, 65), Vector2(8.5, 67.8), Vector2(5.4, 69.8), Vector2(1.9, 70.9), Vector2(-1.9, 70.9), Vector2(-5.4, 69.8), Vector2(-8.5, 67.8), Vector2(-10.9, 65), Vector2(-12.5, 61.7), Vector2(-13, 58), Vector2(-12.5, 54.3), Vector2(-10.9, 51), Vector2(-8.5, 48.2), Vector2(-5.4, 46.2), Vector2(-1.9, 45.1), Vector2(1.9, 45.1), Vector2(5.4, 46.2), Vector2(8.5, 48.2), Vector2(10.9, 51), Vector2(12.5, 54.3)]), Color("#e8f56a")],
			["circ", Vector2(0, 58), 19, Color("#e8f56a55")],
			["poly", PackedVector2Array([Vector2(8, 58), Vector2(7.7, 60.3), Vector2(6.7, 62.3), Vector2(5.2, 64), Vector2(3.3, 65.3), Vector2(1.1, 65.9), Vector2(-1.1, 65.9), Vector2(-3.3, 65.3), Vector2(-5.2, 64), Vector2(-6.7, 62.3), Vector2(-7.7, 60.3), Vector2(-8, 58), Vector2(-7.7, 55.7), Vector2(-6.7, 53.7), Vector2(-5.2, 52), Vector2(-3.3, 50.7), Vector2(-1.1, 50.1), Vector2(1.1, 50.1), Vector2(3.3, 50.7), Vector2(5.2, 52), Vector2(6.7, 53.7), Vector2(7.7, 55.7)]), Color("#f9ffb0")],
			["poly", PackedVector2Array([Vector2(-17, 30), Vector2(17, 30), Vector2(16, 36), Vector2(-16, 36)]), Color("#1c1a20")],
		],
		"gun": [
			["poly", PackedVector2Array([Vector2(12, -10), Vector2(30, -20), Vector2(36, -38), Vector2(30, -42), Vector2(26, -30), Vector2(17, -22), Vector2(9, -16)]), Color("#3a2a22")],
			["poly", PackedVector2Array([Vector2(30, -42), Vector2(33, -52), Vector2(27, -46)]), Color("#e8f56a")],
		],
		"melee": [
			["poly", PackedVector2Array([Vector2(-12, -10), Vector2(-30, -20), Vector2(-36, -38), Vector2(-30, -42), Vector2(-26, -30), Vector2(-17, -22), Vector2(-9, -16)]), Color("#3a2a22")],
			["poly", PackedVector2Array([Vector2(-30, -42), Vector2(-33, -52), Vector2(-27, -46)]), Color("#e8f56a")],
		],
		"can": [
			["circ", Vector2(0, 24), 9, Color("#c9e83a")],
			["circ", Vector2(0, 24), 4, Color("#f9ffb0")],
		],
		"head": [
			["line", PackedVector2Array([Vector2(-5, -30), Vector2(-12, -46), Vector2(-20, -52)]), 4, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(5, -30), Vector2(12, -46), Vector2(20, -52)]), 4, Color("#1c1a20")],
			["poly", PackedVector2Array([Vector2(16, -14), Vector2(15.4, -10.1), Vector2(13.5, -6.4), Vector2(10.5, -3.4), Vector2(6.6, -1.3), Vector2(2.3, -0.1), Vector2(-2.3, -0.1), Vector2(-6.6, -1.3), Vector2(-10.5, -3.4), Vector2(-13.5, -6.4), Vector2(-15.4, -10.1), Vector2(-16, -14), Vector2(-15.4, -17.9), Vector2(-13.5, -21.6), Vector2(-10.5, -24.6), Vector2(-6.6, -26.7), Vector2(-2.3, -27.9), Vector2(2.3, -27.9), Vector2(6.6, -26.7), Vector2(10.5, -24.6), Vector2(13.5, -21.6), Vector2(15.4, -17.9)]), Color("#e0502f")],
			["poly", PackedVector2Array([Vector2(-5, -14), Vector2(0, -26), Vector2(5, -14), Vector2(0, -6)]), Color("#3a2a22")],
			["poly", PackedVector2Array([Vector2(10, -28), Vector2(9.6, -25.5), Vector2(8.4, -23.1), Vector2(6.5, -21.2), Vector2(4.2, -19.8), Vector2(1.4, -19.1), Vector2(-1.4, -19.1), Vector2(-4.2, -19.8), Vector2(-6.5, -21.2), Vector2(-8.4, -23.1), Vector2(-9.6, -25.5), Vector2(-10, -28), Vector2(-9.6, -30.5), Vector2(-8.4, -32.9), Vector2(-6.5, -34.8), Vector2(-4.2, -36.2), Vector2(-1.4, -36.9), Vector2(1.4, -36.9), Vector2(4.2, -36.2), Vector2(6.5, -34.8), Vector2(8.4, -32.9), Vector2(9.6, -30.5)]), Color("#3a2a22")],
			["circ", Vector2(-5, -30), 3, Color("#f9ffb0")],
			["circ", Vector2(5, -30), 3, Color("#f9ffb0")],
		],
	},
	"ant": {
		"leg": [
			["line", PackedVector2Array([Vector2(16, -8), Vector2(34, -24), Vector2(46, -40)]), 9, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(18, 4), Vector2(44, 4), Vector2(56, 18)]), 9, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(16, 16), Vector2(32, 34), Vector2(36, 52)]), 9, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-16, -8), Vector2(-34, -24), Vector2(-46, -40)]), 9, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-18, 4), Vector2(-44, 4), Vector2(-56, 18)]), 9, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-16, 16), Vector2(-32, 34), Vector2(-36, 52)]), 9, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(16, -8), Vector2(34, -24), Vector2(46, -40)]), 5, Color("#6e2218")],
			["line", PackedVector2Array([Vector2(18, 4), Vector2(44, 4), Vector2(56, 18)]), 5, Color("#6e2218")],
			["line", PackedVector2Array([Vector2(16, 16), Vector2(32, 34), Vector2(36, 52)]), 5, Color("#6e2218")],
			["line", PackedVector2Array([Vector2(-16, -8), Vector2(-34, -24), Vector2(-46, -40)]), 5, Color("#6e2218")],
			["line", PackedVector2Array([Vector2(-18, 4), Vector2(-44, 4), Vector2(-56, 18)]), 5, Color("#6e2218")],
			["line", PackedVector2Array([Vector2(-16, 16), Vector2(-32, 34), Vector2(-36, 52)]), 5, Color("#6e2218")],
		],
		"pack": [
			["poly", PackedVector2Array([Vector2(24, 42), Vector2(22.8, 50.7), Vector2(19.4, 58.5), Vector2(14.1, 64.7), Vector2(7.4, 68.6), Vector2(0, 70), Vector2(-7.4, 68.6), Vector2(-14.1, 64.7), Vector2(-19.4, 58.5), Vector2(-22.8, 50.7), Vector2(-24, 42), Vector2(-22.8, 33.3), Vector2(-19.4, 25.5), Vector2(-14.1, 19.3), Vector2(-7.4, 15.4), Vector2(-0, 14), Vector2(7.4, 15.4), Vector2(14.1, 19.3), Vector2(19.4, 25.5), Vector2(22.8, 33.3)]), Color("#b23a2a")],
			["poly", PackedVector2Array([Vector2(14, 38), Vector2(13.3, 43.6), Vector2(11.3, 48.6), Vector2(8.2, 52.6), Vector2(4.3, 55.1), Vector2(0, 56), Vector2(-4.3, 55.1), Vector2(-8.2, 52.6), Vector2(-11.3, 48.6), Vector2(-13.3, 43.6), Vector2(-14, 38), Vector2(-13.3, 32.4), Vector2(-11.3, 27.4), Vector2(-8.2, 23.4), Vector2(-4.3, 20.9), Vector2(-0, 20), Vector2(4.3, 20.9), Vector2(8.2, 23.4), Vector2(11.3, 27.4), Vector2(13.3, 32.4)]), Color("#c9503a")],
			["circ", Vector2(0, 24), 5, Color("#6e2218")],
		],
		"gun": [
			["poly", PackedVector2Array([Vector2(14, -10), Vector2(30, -22), Vector2(38, -46), Vector2(30, -52), Vector2(27, -38), Vector2(18, -26), Vector2(10, -18)]), Color("#6e2218")],
		],
		"melee": [
			["poly", PackedVector2Array([Vector2(-14, -10), Vector2(-30, -22), Vector2(-38, -46), Vector2(-30, -52), Vector2(-27, -38), Vector2(-18, -26), Vector2(-10, -18)]), Color("#6e2218")],
		],
		"can": [
			["circ", Vector2(21, 8), 10, Color("#b23a2a")],
			["circ", Vector2(21, 8), 4, Color("#e8a15c")],
		],
		"head": [
			["line", PackedVector2Array([Vector2(-6, -30), Vector2(-14, -48), Vector2(-26, -58)]), 6, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(6, -30), Vector2(14, -48), Vector2(26, -58)]), 6, Color("#1c1a20")],
			["line", PackedVector2Array([Vector2(-6, -30), Vector2(-14, -48), Vector2(-26, -58)]), 3, Color("#6e2218")],
			["line", PackedVector2Array([Vector2(6, -30), Vector2(14, -48), Vector2(26, -58)]), 3, Color("#6e2218")],
			["poly", PackedVector2Array([Vector2(17, -20), Vector2(16.2, -15.4), Vector2(13.8, -11.2), Vector2(10, -7.9), Vector2(5.3, -5.7), Vector2(0, -5), Vector2(-5.3, -5.7), Vector2(-10, -7.9), Vector2(-13.8, -11.2), Vector2(-16.2, -15.4), Vector2(-17, -20), Vector2(-16.2, -24.6), Vector2(-13.8, -28.8), Vector2(-10, -32.1), Vector2(-5.3, -34.3), Vector2(-0, -35), Vector2(5.3, -34.3), Vector2(10, -32.1), Vector2(13.8, -28.8), Vector2(16.2, -24.6)]), Color("#b23a2a")],
			["circ", Vector2(-9, -24), 4, Color("#e8a15c")],
			["circ", Vector2(9, -24), 4, Color("#e8a15c")],
			["poly", PackedVector2Array([Vector2(-8, -8), Vector2(-2, -2), Vector2(0, -8)]), Color("#6e2218")],
			["poly", PackedVector2Array([Vector2(8, -8), Vector2(2, -2), Vector2(0, -8)]), Color("#6e2218")],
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


## HP, speed and damage of the bug with these abilities.
## The summoned errand ant: all ant except the claw, which is the summoner's melee part.
static func errand_parts(melee_id: String) -> Dictionary:
	var el: String = Data.ABILITIES[melee_id].el if melee_id != "" else ""
	var parts := {}
	for part in SLOT:
		parts[part] = "ant"
	if PARTS.has(el):
		parts["melee"] = el
	return parts


static func stats(spells: Array, base: String) -> Dictionary:
	var parts := build(spells, base)
	var out := {"hp": 0.0, "speed": 0.0, "damage": 0.0}
	for part in parts:
		for key in out:
			out[key] += Data.STATS[parts[part]][key] / parts.size()
	return out


## Draws a bug at `center` facing `angle`. `walk` swings the legs, `acting` is the slot
## being used right now (its part jabs forward), `flash` paints it white when hit.
static func draw(c: CanvasItem, parts: Dictionary, center: Vector2, angle: float, size: float,
		team: Color, walk: float = 0.0, acting: int = -1, flash: bool = false, growth: Dictionary = {}, chassis: String = "") -> void:
	var turn := angle + PI / 2.0
	var forward := Vector2.from_angle(angle)
	var body := _chassis(parts, chassis)
	for part in _order(parts):
		var at := center
		var rot := turn
		if part == "leg":
			rot += walk * 0.13
		elif SLOT.has(part) and SLOT[part] == acting:
			at += forward * 9.0 * size
		# Parts that have grown in a molt are bigger.
		var big: float = size * (1.0 + 0.06 * int(growth.get(part, 0)))
		var xform := Transform2D(rot, Vector2(big, big), 0.0, at)
		if atlas != null:
			# Phone build: the parts were painted once, so each one is a single quad.
			var light := FLASH_LIGHT if flash else Color.WHITE
			if part == "body":
				_stamp(c, body + "/body", xform, light)
			elif part == "stripe":
				_stamp(c, body + "/stripe" if cells.has(body + "/stripe") else "stripe", xform, team)
			else:
				_stamp(c, parts[part] + "/" + part, xform, light)
			continue
		c.draw_set_transform_matrix(xform)
		if part == "body":
			_body(c, flash)
			_stripe(c, team)
		elif part != "stripe":
			for op in PARTS[parts[part]][part]:
				_shape(c, op, flash)
	for part in growth:
		if SPIKES.has(part) and int(growth[part]) >= 2:
			c.draw_set_transform_matrix(Transform2D(turn, Vector2(size, size), 0.0, center))
			_spikes(c, part, int(growth[part]), Color("#c9c3b4") if part == "body" else Data.element_color(parts[part]))
	var silk: Dictionary = growth.get("silk", {})
	for part in silk:
		c.draw_set_transform_matrix(Transform2D(turn, Vector2(size, size), 0.0, center))
		Twist.mark(c, part, silk[part])
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## The thorax is the one the bug started as; without being told, its most common family.
static func _chassis(parts: Dictionary, chassis: String) -> String:
	if PARTS.has(chassis):
		return chassis
	var best: String = parts["head"]
	var most := 0
	for part in SLOT:
		var n: int = parts.values().count(parts[part])
		if n > most:
			best = parts[part]
			most = n
	return best


## Bottom to top. Wings lie over the thorax, abdomens tuck under it; the team's band
## goes on after either so it is never hidden.
static func _order(parts: Dictionary) -> Array:
	if atlas == null or not Art3D.OVER.has(parts["pack"]):
		return ["leg", "pack", "gun", "melee", "body", "stripe", "can", "head"]
	return ["leg", "gun", "melee", "body", "pack", "stripe", "can", "head"]


## Where a much-grown part sprouts spikes: [root, direction] pairs. Two at level 3, all at level 5.
const SPIKES := {
	"gun": [[Vector2(38, -36), Vector2(1, -0.2)], [Vector2(34, -22), Vector2(1, 0.4)], [Vector2(40, -48), Vector2(1, -0.6)]],
	"melee": [[Vector2(-42, -40), Vector2(-1, -0.2)], [Vector2(-36, -26), Vector2(-1, 0.4)], [Vector2(-42, -54), Vector2(-1, -0.6)]],
	"can": [[Vector2(28, 0), Vector2(1, 0)], [Vector2(26, 11), Vector2(1, 0.7)], [Vector2(26, -10), Vector2(1, -0.7)]],
	"head": [[Vector2(-10, -30), Vector2(-0.6, -1)], [Vector2(10, -30), Vector2(0.6, -1)], [Vector2(0, -34), Vector2(0, -1)]],
	"pack": [[Vector2(-20, 46), Vector2(-1, 0.6)], [Vector2(20, 46), Vector2(1, 0.6)], [Vector2(0, 56), Vector2(0, 1)]],
	"leg": [[Vector2(-40, 10), Vector2(-0.6, -1)], [Vector2(40, 10), Vector2(0.6, -1)], [Vector2(-34, 34), Vector2(-1, 0.2)], [Vector2(34, 34), Vector2(1, 0.2)]],
	"body": [[Vector2(-18, 2), Vector2(-1, 0)], [Vector2(18, 2), Vector2(1, 0)], [Vector2(-15, 18), Vector2(-1, 0.6)], [Vector2(15, 18), Vector2(1, 0.6)]],
}


static func _spikes(c: CanvasItem, part: String, grown: int, color: Color) -> void:
	var list: Array = SPIKES[part]
	for i in (list.size() if grown >= 4 else 2):
		var root: Vector2 = list[i][0]
		var dir: Vector2 = list[i][1].normalized()
		var side := dir.orthogonal() * 4.5
		var pts := PackedVector2Array([root - side, root + dir * 13.0, root + side])
		c.draw_colored_polygon(pts, color.lightened(0.35))
		pts.append(pts[0])
		c.draw_polyline(pts, OUTLINE, 2.0, true)


## A shed shell: the bug it came from, dry, pale and empty.
static func draw_husk(c: CanvasItem, parts: Dictionary, center: Vector2, angle: float, size: float, alpha: float = 0.5, bleached: bool = false) -> void:
	var xform := Transform2D(angle + PI / 2.0, Vector2(size, size), 0.0, center)
	# Stamps keep the bug's own colours; a very old shell has none left, so it is drawn by hand.
	if atlas != null and not bleached:
		var body := _chassis(parts, "")
		for part in _order(parts):
			if part != "stripe":
				_stamp(c, body + "/body" if part == "body" else parts[part] + "/" + part, xform, Color(0.9, 0.8, 0.6, alpha))
	else:
		c.draw_set_transform_matrix(xform)
		for part in ORDER:
			if part == "body":
				continue
			for op in PARTS[parts[part]][part]:
				var pale: Array = op.duplicate()
				pale[op.size() - 1] = Color(0.72, 0.62, 0.45, alpha)
				if op[0] == "poly":
					c.draw_colored_polygon(op[1], pale[2])
				elif op[0] == "circ":
					c.draw_circle(op[1], op[2], pale[3])
				else:
					c.draw_polyline(op[1], pale[3], op[2], true)
		c.draw_circle(Vector2(0, 4), 20.0, Color(0.6, 0.52, 0.4, alpha))
	c.draw_set_transform_matrix(xform)
	c.draw_line(Vector2(0, -18), Vector2(0, 26), Color(0.12, 0.08, 0.06, alpha), 3.0)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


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


static func _body(c: CanvasItem, flash: bool) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		pts.append(Vector2(0, 4) + Vector2(cos(TAU * i / 28.0) * 19.0, sin(TAU * i / 28.0) * 26.0))
	c.draw_colored_polygon(pts, _lit(CHASSIS, flash))
	pts.append(pts[0])
	c.draw_polyline(pts, OUTLINE, 3.0, true)


## The stripe says whose side the bug is on.
static func _stripe(c: CanvasItem, team: Color) -> void:
	c.draw_line(Vector2(-13, 16), Vector2(13, 16), team, 5.0, true)


# ---------------------------------------------------------------- wild bugs (the monsters)
# Drawn facing up for a body radius of 20 and scaled to the monster's own size. They have
# no grey chassis or team stripe, so they never look like a player's bug.

const MONSTER_SCALE := 1.15


static func draw_monster(c: CanvasItem, kind: String, center: Vector2, angle: float, radius: float,
		color: Color, walk: float, windup: bool, spitting: bool, flash: bool = false) -> void:
	var size := radius / 20.0 * MONSTER_SCALE
	var turn := angle + PI / 2.0
	# Legs swing on their own layer under the body.
	var legs := Transform2D(turn + walk * 0.14, Vector2(size, size), 0.0, center)
	if kind == "emoth" or kind == "lacewing":
		legs = Transform2D(turn, Vector2(size * (0.8 + 0.2 * walk), size), 0.0, center)  # wings, beating
	var body := Transform2D(turn, Vector2(size, size), 0.0, center)
	if atlas != null:
		var light := FLASH_LIGHT if flash else Color.WHITE
		var pose := "ready" if (kind == "spitter" and spitting) or (kind != "spitter" and windup) else "calm"
		_stamp(c, kind + "/legs", legs, light)
		_stamp(c, kind + "/" + pose, body, light)
	else:
		var paint := color.lerp(Color.WHITE, 0.4) if flash else color
		c.draw_set_transform_matrix(legs)
		_monster_legs(c, kind, paint)
		c.draw_set_transform_matrix(body)
		_monster_body(c, kind, body, paint, windup, spitting)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _monster_legs(c: CanvasItem, kind: String, color: Color) -> void:
	var dark := color.darkened(0.3)
	match kind:
		"emoth":
			_moth_wings(c, color)
		"lacewing":
			# Long clear wings, veined in green.
			_both(c, [4, 2, 20, 10, 27, 30, 18, 38, 8, 26], Color(0.8, 1.0, 0.92, 0.8))
			_both(c, [4, -8, 22, -24, 46, -26, 47, -16, 28, -2, 6, 3], Color(0.86, 1.0, 0.95, 0.85))
			for s in [-1.0, 1.0]:
				c.draw_line(Vector2(s * 6, -4), Vector2(s * 44, -21), color, 2.0, true)
				c.draw_line(Vector2(s * 6, 5), Vector2(s * 20, 32), color, 2.0, true)
		"cricket":
			_legs(c, [[11, 2, 24, 0, 30, 8], [10, 10, 25, 14, 22, 34]], 5.0, dark)
		"clicker":
			_legs(c, [[10, -8, 21, -14, 25, -23], [11, 3, 24, 4, 28, 13], [9, 14, 19, 22, 20, 32]], 3.5, dark)
		"imp":
			_legs(c, [[10, -4, 22, -12, 26, -22], [11, 3, 24, 4, 29, 12], [9, 10, 18, 18, 20, 29]], 3.0, dark)
		"spitter":
			_legs(c, [[12, -6, 23, -10, 26, -20], [13, 4, 26, 6, 29, 16], [10, 12, 18, 22, 18, 31]], 4.0, dark)
		"brute":
			_legs(c, [[14, -8, 27, -14, 31, -26], [15, 4, 30, 5, 34, 16], [13, 14, 25, 22, 27, 33]], 6.0, dark)
		"warden":
			_legs(c, [[13, -5, 27, -13, 33, -22], [14, 2, 30, 0, 37, 7], [14, 9, 29, 13, 34, 23], [11, 15, 22, 24, 23, 34]], 4.0, dark)


## `base` is the transform in use, which the swinging jaws and claws build on.
static func _monster_body(c: CanvasItem, kind: String, base: Transform2D, color: Color,
		windup: bool, spitting: bool) -> void:
	c.set_meta("base", base)
	match kind:
		"imp":
			_tick(c, color)
		"spitter":
			_spitter(c, color, spitting)
		"brute":
			_stag(c, color, windup)
		"warden":
			_scorpion(c, color, windup)
		"emoth":
			_moth_body(c, windup)
		"lacewing":
			_disc(c, Vector2(0, 14), 5.0, 18.0, color)
			_disc(c, Vector2(0, -6), 7.0, 9.0, color.lightened(0.1))
			_disc(c, Vector2(0, -17), 7.0, 5.5, color.darkened(0.1))
			for s in [-1.0, 1.0]:
				_disc(c, Vector2(s * 6, -18), 4.0, 4.0, Color(1.0, 0.85, 0.3))
				c.draw_polyline(PackedVector2Array([Vector2(s * 3, -21), Vector2(s * 10, -32), Vector2(s * 20, -36)]), OUTLINE, 2.0, true)
		"cricket":
			_disc(c, Vector2(0, 15), 12.0, 20.0, color)
			for y in [8, 16, 24]:
				c.draw_line(Vector2(-10, y), Vector2(10, y), OUTLINE, 2.0)
			_disc(c, Vector2(0, -8), 14.0, 12.0, color.lightened(0.1))
			# Shovels for hands.
			_both(c, [8, -14, 20, -18, 27, -28, 24, -36, 18, -30, 14, -37, 11, -29, 6, -33, 5, -22], color.lightened(0.2))
			_disc(c, Vector2(0, -21), 8.0, 7.0, color.darkened(0.1))
			for s in [-1.0, 1.0]:
				c.draw_circle(Vector2(s * 4.0, -23), 2.4, Color(1.0, 0.8, 0.35))
		"clicker":
			_disc(c, Vector2(0, 12), 12.0, 24.0, color)
			c.draw_line(Vector2(0, -8), Vector2(0, 35), OUTLINE, 2.0, true)
			for s in [-1.0, 1.0]:
				for y in [4, 14, 24]:
					c.draw_line(Vector2(s * 4, y), Vector2(s * 8, y + 5), Color(1.0, 0.9, 0.35), 2.5, true)
			_poly(c, _pts([-12, -10, -11, -22, 11, -22, 12, -10, 15, -4, -15, -4]), color.lightened(0.12))
			for s in [-1.0, 1.0]:
				# Two false eyes that light up before it clicks.
				_disc(c, Vector2(s * 5.5, -14), 3.8, 3.8, Color(1.0, 1.0, 0.75) if windup else Color(1.0, 0.8, 0.2))
			_disc(c, Vector2(0, -26), 7.5, 5.5, color.darkened(0.15))


## The Ember Moth's wings: broad, scorched at the edges, each with an eye that glows like a coal.
static func _moth_wings(c: CanvasItem, color: Color) -> void:
	_both(c, [5, 4, 26, 8, 33, 22, 24, 35, 12, 27], color.darkened(0.28))
	_both(c, [4, -6, 22, -27, 43, -25, 45, -10, 31, 8, 6, 8], color)
	_both(c, [34, -25, 43, -25, 45, -10, 37, 0], color.darkened(0.55))
	for s in [-1.0, 1.0]:
		for spot in [[Vector2(s * 27, -11), 6.5], [Vector2(s * 22, 20), 5.0]]:
			c.draw_circle(spot[0], spot[1] + 2.0, OUTLINE)
			c.draw_circle(spot[0], spot[1], Color(1.0, 0.72, 0.2))
			c.draw_circle(spot[0], spot[1] * 0.45, Color(0.35, 0.08, 0.05))


## Its furry body. The abdomen glows while it is about to shake its wings.
static func _moth_body(c: CanvasItem, glowing: bool) -> void:
	var fur := Color(0.5, 0.42, 0.4)
	_disc(c, Vector2(0, 14), 7.5, 15.0, Color(1.0, 0.75, 0.25) if glowing else fur.darkened(0.2))
	for y in [8, 15, 22]:
		c.draw_line(Vector2(-6, y), Vector2(6, y), OUTLINE, 2.0)
	_disc(c, Vector2(0, -4), 10.0, 10.0, fur)
	_disc(c, Vector2(0, -15), 7.0, 6.0, fur.lightened(0.15))
	for s in [-1.0, 1.0]:
		# Feathered feelers.
		c.draw_polyline(PackedVector2Array([Vector2(s * 3, -19), Vector2(s * 9, -29), Vector2(s * 17, -34)]), OUTLINE, 3.0, true)
		for k in 3:
			var at := Vector2(s * 3, -19).lerp(Vector2(s * 17, -34), 0.4 + k * 0.27)
			c.draw_line(at, at + Vector2(s * 1, 6), OUTLINE, 2.0)
		c.draw_circle(Vector2(s * 4.5, -17), 2.8, Color(1.0, 0.85, 0.3))


## A tick: small, round and biting.
static func _tick(c: CanvasItem, color: Color) -> void:
	_disc(c, Vector2(0, 4), 15.0, 17.0, color)
	c.draw_line(Vector2(0, -6), Vector2(0, 19), OUTLINE, 2.0, true)
	_both(c, [6, -2, 10, 6, 5, 9], color.darkened(0.3))
	_both(c, [3, -18, 12, -28, 7, -16], color.darkened(0.2))
	_disc(c, Vector2(0, -13), 8.0, 7.0, color.darkened(0.25))
	for s in [-1.0, 1.0]:
		c.draw_circle(Vector2(s * 4.0, -15), 2.8, Color(1.0, 0.9, 0.3))


## A bile bug: a fat swollen sac behind, and a snout it spits from.
static func _spitter(c: CanvasItem, color: Color, spitting: bool) -> void:
	_disc(c, Vector2(0, 12), 18.0, 19.0, color.lightened(0.15))
	for p in [Vector2(-8, 8), Vector2(7, 6), Vector2(1, 20), Vector2(-5, 23), Vector2(10, 17)]:
		c.draw_circle(p, 3.2, Color(0.82, 0.95, 0.35))
	_disc(c, Vector2(0, -8), 12.0, 10.0, color.darkened(0.15))
	_both(c, [3, -15, 7, -15, 5, -27], color.darkened(0.35))
	var glob := 7.5 if spitting else 4.5
	_disc(c, Vector2(0, -23), glob, glob, Color(0.75, 1.0, 0.3))
	for s in [-1.0, 1.0]:
		_disc(c, Vector2(s * 8.0, -12), 4.0, 4.0, Color(0.9, 1.0, 0.6))


## A stag beetle: heavy armour and huge jaws, thrown wide open before it slams.
static func _stag(c: CanvasItem, color: Color, windup: bool) -> void:
	for s in [-1.0, 1.0]:
		c.draw_set_transform_matrix(c.get_meta("base") * Transform2D(s * (0.55 if windup else 0.0), Vector2(s * 7.0, -17)))
		var jaw := PackedVector2Array([Vector2(-s * 3, 0), Vector2(s * 9, -9), Vector2(s * 8, -22), Vector2(-s * 4, -30),
			Vector2(s * 1, -21), Vector2(-s * 3, -17), Vector2(s * 1, -13), Vector2(-s * 4, -6)])
		_poly(c, jaw, color.lightened(0.25))
	c.draw_set_transform_matrix(c.get_meta("base"))
	_disc(c, Vector2(0, 11), 18.0, 19.0, color)
	c.draw_line(Vector2(0, 0), Vector2(0, 29), OUTLINE, 2.0, true)
	_both(c, [7, 6, 12, 13, 7, 20], Color(1.0, 0.55, 0.15))
	_poly(c, _pts([-15, -10, -8, -16, 8, -16, 15, -10, 13, 1, -13, 1]), color.darkened(0.15))
	_disc(c, Vector2(0, -16), 10.0, 8.0, color.lightened(0.1))
	for s in [-1.0, 1.0]:
		c.draw_circle(Vector2(s * 6.0, -18), 2.4, Color(1.0, 0.7, 0.2))


## The magma scorpion: the island's keeper. Claws spread and tail lifts before it slams.
static func _scorpion(c: CanvasItem, color: Color, windup: bool) -> void:
	var glow := Color(1.0, 0.55, 0.12)
	for s in [-1.0, 1.0]:
		c.draw_set_transform_matrix(c.get_meta("base") * Transform2D(s * (0.5 if windup else 0.0), Vector2(s * 10.0, -10)))
		_poly(c, PackedVector2Array([Vector2(0, -3), Vector2(s * 14, -12), Vector2(s * 16, -6), Vector2(s * 3, 5)]), color)
		_poly(c, PackedVector2Array([Vector2(s * 9, -10), Vector2(s * 21, -17), Vector2(s * 21, -30), Vector2(s * 15, -38),
			Vector2(s * 15, -26), Vector2(s * 9, -36), Vector2(s * 5, -23)]), color.lightened(0.15))
		c.draw_line(Vector2(s * 13, -14), Vector2(s * 15, -24), glow, 2.0, true)
	c.draw_set_transform_matrix(c.get_meta("base"))
	_disc(c, Vector2(0, 3), 15.0, 17.0, color)
	c.draw_polyline(_pts([-9, -3, -2, 4, -7, 12]), glow, 2.5, true)
	c.draw_polyline(_pts([9, 1, 3, 9, 7, 15]), glow, 2.5, true)
	_disc(c, Vector2(0, -12), 11.0, 9.0, color.lightened(0.08))
	for s in [-1.0, 1.0]:
		c.draw_circle(Vector2(s * 4.0, -16), 2.4, Color(1.0, 0.9, 0.35))
	# The tail curls up over the back towards the front.
	var tail := [Vector2(0, 19), Vector2(0, 28), Vector2(9, 32), Vector2(17, 27), Vector2(18, 17)]
	if windup:
		tail = [Vector2(0, 19), Vector2(8, 25), Vector2(17, 17), Vector2(17, 3), Vector2(9, -5)]
	for i in tail.size():
		_disc(c, tail[i], 7.0 - i * 0.6, 7.0 - i * 0.6, color.lightened(0.04 * i))
	var tip: Vector2 = tail[tail.size() - 1]
	var aim: Vector2 = (tip - tail[tail.size() - 2]).normalized()
	_poly(c, PackedVector2Array([tip + aim.orthogonal() * 4.0, tip + aim * 12.0, tip - aim.orthogonal() * 4.0]), glow)


static func _pts(xy: Array, mirror: float = 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		out.append(Vector2(xy[i] * mirror, xy[i + 1]))
	return out


static func _poly(c: CanvasItem, pts: PackedVector2Array, color: Color) -> void:
	c.draw_colored_polygon(pts, color)
	var edge := pts.duplicate()
	edge.append(pts[0])
	c.draw_polyline(edge, OUTLINE, 2.0, true)


## A shape and its mirror image.
static func _both(c: CanvasItem, xy: Array, color: Color) -> void:
	_poly(c, _pts(xy), color)
	_poly(c, _pts(xy, -1.0), color)


static func _disc(c: CanvasItem, p: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		pts.append(p + Vector2(cos(TAU * i / 24.0) * rx, sin(TAU * i / 24.0) * ry))
	_poly(c, pts, color)


static func _legs(c: CanvasItem, legs: Array, width: float, color: Color) -> void:
	for side in [1.0, -1.0]:
		for leg in legs:
			var line := _pts(leg, side)
			c.draw_polyline(line, OUTLINE, width + 3.0, true)
			c.draw_polyline(line, color, width, true)
			for p in line:
				c.draw_circle(p, width * 0.5, color)


# ---------------------------------------------------------------- the phone build's atlas
# Drawing a bug shape by shape costs about a hundred draw calls, too many for a phone. There,
# every part is painted once into one shared image at startup and then stamped from it, so
# the renderer can batch a whole bug. The PC keeps drawing the shapes themselves.

const MONSTER_COLORS := {"imp": Color(0.8, 0.2, 0.2), "spitter": Color(0.68, 0.62, 0.18),
	"brute": Color(0.45, 0.28, 0.2), "warden": Color(0.42, 0.15, 0.14), "emoth": Color(0.82, 0.4, 0.18),
	"cricket": Color(0.5, 0.34, 0.2), "lacewing": Color(0.45, 0.8, 0.55), "clicker": Color(0.25, 0.3, 0.5)}
const FLASH_LIGHT := Color(1.8, 1.8, 1.8)
const PART_RES := 2.5  # image pixels per drawing unit
const ATLAS_WIDTH := 2048
const PAD := 6

static var atlas: Texture2D = null
static var cells := {}  # key -> {"src": pixels in the atlas, "dst": the same area in drawing units}


## The 3D view's canvases: what would be stamped on them is listed here, for it to stand a model there.
static var world3d := {}  # CanvasItem -> [[key, transform, light, metres off the ground]]
static var air := 0.0      # height given to the next stamps, for things on the wing
static var models := {}   # key -> whether there is a model of it


static func has_model(key: String) -> bool:
	if not models.has(key):
		# The Titan Beetle is the floor itself, so it stays painted.
		models[key] = not key.begins_with("boss_titan/") and ResourceLoader.exists("res://models/sprites/%s.glb" % key.replace("/", "__"))
	return models[key]


## Starts a canvas's list over, at the top of its drawing.
static func fresh(c: CanvasItem) -> void:
	if world3d.has(c):
		world3d[c].clear()


static func _stamp(c: CanvasItem, key: String, xform: Transform2D, light: Color) -> void:
	if light.a > 0.75 and world3d.has(c) and has_model(key):  # faint ones stay flat; wasp wings are 0.8
		world3d[c].append([key, xform, light, air])
		return
	c.draw_set_transform_matrix(xform)
	if not cells.has(key):
		c.draw_texture_rect(_loose(key), Art3D.CELLS[key], false, light)
		return
	var cell: Dictionary = cells[key]
	c.draw_texture_rect_region(atlas, cell.dst, cell.src, light)


static var loose := {}


## A sprite kept out of the sheet, with its own smaller sizes for drawing small.
static func _loose(key: String) -> Texture2D:
	if not loose.has(key):
		var img := Art3D.picture(key).get_image()
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps()
		loose[key] = ImageTexture.create_from_image(img)
	return loose[key]


## The area a player's part covers, in drawing units.
static func _bounds(ops: Array) -> Rect2:
	var box := Rect2()
	var first := true
	for op in ops:
		var pts: Array = [op[1]] if op[0] == "circ" else Array(op[1])
		var spread: float = op[2] if op[0] == "circ" else (op[2] * 0.5 if op[0] == "line" else 0.0)
		for p in pts:
			var around := Rect2(p, Vector2.ZERO).grow(spread + 3.0)
			box = around if first else box.merge(around)
			first = false
	return box


## Paints every part into one image. `host` only holds the temporary viewport.
static func bake(host: Node) -> void:
	if atlas != null or DisplayServer.get_name() == "headless":
		return
	# A PC has room for twice the detail, so bugs stay sharp on a big monitor.
	var phone := OS.has_feature("mobile") or OS.has_feature("web")
	var sharp := 1.0 if phone else 1.8
	var wide: int = ATLAS_WIDTH if phone else ATLAS_WIDTH * 2
	var list: Array = []  # [key, area in drawing units, pixels per unit, painter]
	# Sprites rendered from the 3D models: every bug part and the Arena's monsters.
	for key in Art3D.CELLS:
		if key.begins_with("boss_") or key.begins_with("prop_"):
			continue  # one boss or prop at a time: loaded on their own, so the sheet stays phone-sized
		var picture := Art3D.picture(key)
		var area: Rect2 = Art3D.CELLS[key]
		list.append([key, area, PART_RES, func(c: CanvasItem, _xf: Transform2D):
			c.draw_texture_rect(picture, area, false)])
	list.append(["stripe", Rect2(-17, 11, 34, 10), PART_RES, func(c: CanvasItem, _xf: Transform2D): _stripe(c, Color.WHITE)])
	for kind in MONSTER_COLORS:
		if Art3D.CELLS.has(kind + "/legs"):
			continue
		var res := PART_RES
		var area := Rect2(-50, -54, 100, 108)
		var color: Color = MONSTER_COLORS[kind]
		list.append([kind + "/legs", area, res, func(c: CanvasItem, _xf: Transform2D): _monster_legs(c, kind, color)])
		for pose in ["calm", "ready"]:
			var ready: bool = pose == "ready"
			list.append([kind + "/" + pose, area, res, func(c: CanvasItem, xf: Transform2D):
				_monster_body(c, kind, xf, color, ready, ready)])

	var maps = load("res://maps.gd")
	list.append(["leaves", Rect2(-72, -72, 144, 144), PART_RES, func(c: CanvasItem, _xf: Transform2D): maps.paint_leaves(c, 1.0)])

	# Pack the cells into rows.
	var at := Vector2i(PAD, PAD)
	var row := 0
	var made := {}
	for item in list:
		var area: Rect2 = item[1]
		var res: float = item[2] * sharp
		var size := Vector2i((area.size * res).ceil())
		if at.x + size.x + PAD > wide:
			at = Vector2i(PAD, at.y + row + PAD)
			row = 0
		var src := Rect2(Vector2(at), Vector2(size))
		made[item[0]] = {"src": src, "dst": Rect2(area.position, Vector2(size) / res),
			"xform": Transform2D(0.0, Vector2(res, res), 0.0, Vector2(at) - area.position * res), "paint": item[3]}
		at.x += size.x + PAD
		row = maxi(row, size.y)

	var port := SubViewport.new()
	port.size = Vector2i(wide, at.y + row + PAD)
	port.transparent_bg = true
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	var sheet := Node2D.new()
	sheet.draw.connect(func():
		for key in made:
			var cell: Dictionary = made[key]
			sheet.draw_set_transform_matrix(cell.xform)
			cell.paint.call(sheet, cell.xform))
	port.add_child(sheet)
	host.add_child.call_deferred(port)
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := port.get_texture().get_image()
	port.queue_free()
	# Should the picture come back missing or blank, keep drawing the shapes.
	if img == null or img.is_empty() or img.get_pixelv(Vector2i(made["fire/body"].src.get_center())).a < 0.5:
		print("BUGATLAS failed, drawing shapes")
		return
	img.fix_alpha_edges()
	img.generate_mipmaps()
	cells = made
	atlas = ImageTexture.create_from_image(img)
	print("BUGATLAS ready %dx%d" % [img.get_width(), img.get_height()])
