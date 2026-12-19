extends Control
## A looping picture of an ability: the bug that would use it, and a training dummy it hits.
## Drawn from the ability's own data (its kind, element, reach, burn, blast) so a new ability
## gets a sensible demonstration without any extra work.

const Data = preload("res://data.gd")
const Bugs = preload("res://bugs.gd")
const Art = preload("res://art.gd")

const LOOP := 3.4
const INK := Color(0.1, 0.06, 0.05)

var id := ""
var parts := {}
var time := 0.0
var frozen := false   # for screenshots
var ab := {}
var col := Color.WHITE


func setup(ability_id: String, bug_parts: Dictionary) -> void:
	id = ability_id
	parts = bug_parts
	ab = Data.ABILITIES[id]
	col = Data.element_color(ab.el) if ab.el != "" else Color(0.7, 0.9, 1.0)
	custom_minimum_size = Vector2(0, 138)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if frozen:
		return
	time += delta
	queue_redraw()


func _gap() -> float:
	match ab.kind:
		"shot":
			return 176.0
		"melee":
			return clampf(60.0 + (float(ab.range) - 70.0) * 0.5, 62.0, 98.0)
		"pulse", "nova", "aura", "dose", "cocoon":
			return clampf(float(ab.get("range", 100.0)) * 0.42, 62.0, 112.0)
		"beam":
			return 200.0
		"twister":
			return 175.0
		"errand":
			return 185.0
		"swarm":
			return 190.0
		"dash":
			return 205.0
		"teleport":
			return 205.0
		"field":
			return 150.0
		"quake":
			return 165.0
	return 150.0


func _draw() -> void:
	var t: float = fposmod(time, LOOP)
	var origin := Vector2(size.x * 0.17, size.y * 0.54)
	var gap := minf(_gap(), size.x - origin.x - 46.0)
	var spot := origin + Vector2(gap, 0)
	var hit := 99.0       # when the dummy is struck
	var push := 0.0       # how far it is shoved
	var caster := origin  # moves for dashes and blinks
	var caster_alpha := 1.0
	var acting := -1
	var kb: float = float(ab.get("kb", 0.0))
	push = (-1.0 if kb < 0.0 else 1.0) * clampf(absf(kb) / 11.0, 10.0, 64.0)
	var fade: float = 1.0 - clampf((t - (LOOP - 0.5)) / 0.4, 0.0, 1.0)  # everything softens before the loop restarts
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_line(Vector2(8, origin.y + 26), Vector2(size.x - 8, origin.y + 26), Color(1, 1, 1, 0.07), 2.0)

	match ab.kind:
		"shot":
			var launch := 0.55
			var speed: float = float(ab.get("speed", 450.0)) * 0.5
			var fly: float = clampf((gap - 26.0) / speed, 0.3, 1.1)
			hit = launch + fly
			acting = int(ab.slot) if t > launch - 0.12 and t < launch + 0.12 else -1
			if t >= launch and t < hit:
				var k: float = (t - launch) / fly
				var at := origin + Vector2(26.0 + (gap - 26.0) * k, 0)
				var rr: float = clampf(float(ab.get("r", 10.0)) * 0.6, 4.0, 10.0)
				if ab.has("ants"):
					var n: int = ab.ants
					for i in n:
						var lined: bool = ab.get("column", false)
						var off := Vector2(-float(i) * 14.0, 0.0) if lined else Vector2(-6.0 * absf(i - (n - 1) * 0.5), (i - (n - 1) * 0.5) * 12.0 * (1.0 - k))
						Art.ant_glyph(self, at + off, Vector2.RIGHT, 6.0, time + i)
					rr = 0.0
				if ab.has("fan"):
					for i in int(ab.fan):
						var spread: float = (i - (int(ab.fan) - 1) * 0.5) * 16.0 * k
						draw_circle(at + Vector2(0, spread), 4.5, INK)
						draw_circle(at + Vector2(0, spread), 3.2, col.lightened(0.3))
					rr = 0.0
				if ab.get("wave", false):
					for i in 3:
						draw_arc(at - Vector2(i * 12.0, 0), 40.0 * (1.0 - i * 0.12), -1.1, 1.1, 18, Color(0.7, 0.9, 1.0, 0.9 - i * 0.25), 7.0 - i * 2.0, true)
					rr = 0.0
				for i in 6 if rr > 0.0 else 0:
					var back: float = clampf(k - i * 0.035, 0.0, 1.0)
					draw_circle(origin + Vector2(26.0 + (gap - 26.0) * back, 0), rr * (1.0 - i * 0.14), Color(col, 0.5 - i * 0.07))
				draw_circle(at, rr + 2.0, INK)
				draw_circle(at, rr, col.lightened(0.15))
				draw_circle(at + Vector2(-1.5, -1.5), rr * 0.4, Color(1, 1, 1, 0.8))
			if t >= hit and ab.has("blast"):
				var k: float = clampf((t - hit) / 0.35, 0.0, 1.0)
				var r: float = float(ab.blast) * 0.55 * k
				draw_circle(spot, r, Color(col, 0.22 * (1.0 - k)))
				draw_arc(spot, r, 0, TAU, 32, Color(col, 0.9 * (1.0 - k)), 4.0, true)
		"melee":
			var swing := 0.6
			hit = swing + 0.1
			acting = int(ab.slot) if t > swing - 0.15 and t < swing + 0.15 else -1
			if t >= swing and t < swing + 0.3:
				var k: float = (t - swing) / 0.3
				var reach: float = gap + 22.0
				for w in 3:
					draw_arc(origin, reach - w * 9.0, -0.95 + 1.9 * k - 0.5, -0.95 + 1.9 * k + 0.1, 14, Color(col.lightened(0.3 - w * 0.1), 0.85 - w * 0.25), 7.0 - w * 2.0, true)
		"dash":
			if ab.has("side"):
				# A crab scuttles across, keeping its face to the dummy.
				var go2 := 0.5
				var kk: float = clampf((t - go2) / 0.3, 0.0, 1.0)
				var home: float = clampf((t - 1.6) / 0.5, 0.0, 1.0)
				caster = origin + Vector2(0, -52.0 * kk * kk * (3.0 - 2.0 * kk) * (1.0 - home))
				if kk > 0.0 and kk < 1.0:
					for sl in 4:
						draw_line(origin + Vector2(-8.0 + sl * 6.0, 0), origin + Vector2(-8.0 + sl * 6.0, -52.0 * kk * 0.8), Color(col, 0.5 - sl * 0.1), 3.0, true)
			else:
				var go := 0.5
				var run := 0.32
				var k: float = clampf((t - go) / run, 0.0, 1.0)
				var stop: float = gap - 30.0 if ab.has("ram") else gap - 42.0
				caster = origin + Vector2(stop * k * k * (3.0 - 2.0 * k), 0)
				if t > go + run + 0.5:
					caster = origin + Vector2(stop, 0).lerp(Vector2.ZERO, clampf((t - go - run - 0.5) / 0.5, 0.0, 1.0))
				if ab.has("ram"):
					hit = go + run
				if k > 0.0 and k < 1.0 or t < go + run + 0.4 and t > go:
					var tail_end: float = stop * k
					for s in 5:
						var y: float = -12.0 + s * 6.0
						draw_line(origin + Vector2(maxf(tail_end - 70.0, 0.0), y), origin + Vector2(tail_end - 18.0, y), Color(col, 0.5 * (1.0 - s * 0.1)), 3.0, true)
				if ab.has("leave") and t > go:
					for i in int(ab.leave):
						var kk: float = clampf((t - go) / 1.1, 0.0, 1.0)
						var lane: float = (i - (int(ab.leave) - 1) * 0.5) * 16.0
						if kk < 1.0:
							Art.ant_glyph(self, origin + Vector2(kk * (gap - 20.0), lane * (1.0 - kk)), Vector2.RIGHT, 6.0, time + i)
					hit = go + 1.1
				if ab.get("trail", "") != "" and t > go:
					for s in 6:
						var x: float = stop * float(s) / 6.0 * k
						draw_circle(origin + Vector2(x, 14.0 + sin(time * 9.0 + s) * 2.0), 7.0 * (1.0 - clampf((t - go) / 1.8, 0.0, 0.8)), Color(1.0, 0.5, 0.15, 0.8))
		"teleport":
			var out := 0.5
			caster_alpha = 1.0 - clampf((t - out) / 0.15, 0.0, 1.0)
			if t > out + 0.25:
				caster = origin + Vector2(gap - 52.0, 0)
				caster_alpha = clampf((t - out - 0.25) / 0.15, 0.0, 1.0)
				hit = out + 0.4
			if t > out and t < out + 0.5:
				var k: float = (t - out) / 0.5
				draw_arc(origin, 14.0 + 26.0 * k, 0, TAU, 24, Color(col, 1.0 - k), 3.0, true)
				draw_arc(origin + Vector2(gap - 52.0, 0), 40.0 * (1.0 - k) + 6.0, 0, TAU, 24, Color(col, k), 3.0, true)
		"errand":
			# An ant wearing your melee claw runs to the dummy, strikes once and burrows away.
			var go := 0.5
			var arrive := 1.3
			var k: float = clampf((t - go) / (arrive - go), 0.0, 1.0)
			var ant_at: Vector2 = origin + Vector2(30.0 + (gap - 62.0) * k, 0)
			var shrink: float = 1.0 - clampf((t - 1.8) / 0.5, 0.0, 1.0)
			var swing := 1.35
			hit = swing + 0.05
			if t > go - 0.15:
				var ant_parts: Dictionary = {}
				for part in parts:
					ant_parts[part] = "ant"
				ant_parts["melee"] = parts["melee"]
				var jab: int = Data.MELEE if t > swing - 0.1 and t < swing + 0.15 else -1
				if shrink > 0.0:
					Bugs.draw(self, ant_parts, ant_at + Vector2(0, (1.0 - shrink) * 6.0), 0.0, 0.38 * (0.4 + 0.6 * shrink), Color(0.4, 0.65, 1.0, fade), time * 18.0 if k < 1.0 else 0.0, jab, false)
				if t > 1.8 and t < 2.4:
					draw_circle(ant_at + Vector2(0, 6), 8.0 + (1.0 - shrink) * 8.0, Color(0.45, 0.33, 0.22, 0.6 * shrink))
			if t >= swing and t < swing + 0.25:
				var k2: float = (t - swing) / 0.25
				draw_arc(ant_at, 40.0, -0.9 + 1.8 * k2 - 0.5, -0.9 + 1.8 * k2 + 0.1, 12, Color(col.lightened(0.3), 0.9 * (1.0 - k2)), 5.0, true)
			caster_alpha = 1.0
		"cloud":
			var cloud_r: float = clampf(float(ab.get("r", 80.0)) * 0.6, 40.0, 62.0)
			if t > 0.5 and t < 2.9:
				var kc: float = clampf((t - 0.5) / 0.3, 0.0, 1.0)
				draw_circle(spot, cloud_r * kc, Color(0.4, 0.75, 0.15, 0.25))
				for i in 6:
					var dr: float = time * 0.7 + i * 0.9
					draw_circle(spot + Vector2(cos(dr * 1.3 + i), sin(dr + i * 2.0)) * cloud_r * 0.5 * kc, cloud_r * 0.28, Color(0.55, 0.85, 0.2, 0.22))
				draw_arc(spot, cloud_r * kc, 0, TAU, 36, Color(0.6, 0.9, 0.25, 0.75), 2.5, true)
			hit = 0.9
			push = 0.0
		"web":
			var web_r: float = clampf(float(ab.get("r", 80.0)) * 0.6, 40.0, 62.0)
			if t > 0.5 and t < 2.9:
				var kw: float = clampf((t - 0.5) / 0.3, 0.0, 1.0)
				for k in 8:
					draw_line(spot, spot + Vector2(cos(k * TAU / 8.0), sin(k * TAU / 8.0)) * web_r * kw, Color(0.9, 0.93, 1.0, 0.8), 1.6, true)
				for ring in [0.35, 0.65, 1.0]:
					draw_arc(spot, web_r * ring * kw, 0, TAU, 28, Color(0.9, 0.93, 1.0, 0.8), 1.6, true)
			hit = 0.9
			push = 0.0
		"cloak":
			# The bug turns into a leaf, then strikes the dummy out of hiding.
			var hidden_on: bool = t > 0.5 and t < 1.8
			if hidden_on:
				caster_alpha = 0.3
				draw_arc(origin, 24.0, 0, TAU, 24, Color(0.5, 0.9, 0.4, 0.6), 2.0, true)
			hit = 2.0
			push = 0.0
		"dodge":
			# The dummy's pebble flies straight through a blurring bug.
			var throw2 := 0.7
			var blur_on: bool = t > 0.9 and t < 1.7
			if t > throw2 and t < throw2 + 1.0:
				var kd: float = (t - throw2) / 1.0
				draw_circle(spot.lerp(origin - Vector2(60, 0), kd), 5.0, Color(0.55, 0.45, 0.35))
			if blur_on:
				for i in 3:
					draw_arc(origin, 26.0 + i * 8.0, time * 14.0 + i, time * 14.0 + i + 1.8, 10, Color(1.0, 0.95, 0.6, 0.55 - i * 0.15), 3.0, true)
				caster_alpha = 0.55
			hit = 99.0
		"pool":
			var spot_r: float = clampf(float(ab.get("r", 80.0)) * 0.6, 40.0, 70.0)
			if t > 0.5 and t < 2.9:
				var kp: float = clampf((t - 0.5) / 0.3, 0.0, 1.0)
				draw_circle(spot, spot_r * kp, Color(0.2, 0.45, 0.85, 0.3))
				for i in 3:
					var ripple: float = fposmod(time * 0.8 + i / 3.0, 1.0)
					draw_arc(spot, spot_r * kp * (0.3 + 0.7 * ripple), 0, TAU, 32, Color(0.7, 0.9, 1.0, 0.6 * (1.0 - ripple)), 2.5, true)
				draw_arc(spot, spot_r * kp, 0, TAU, 40, Color(0.5, 0.8, 1.0, 0.85), 3.0, true)
			hit = 99.0
		"counter":
			# Claws up, then the dummy's pebble lands just inside the gold window and is thrown straight back.
			var raise := 0.4
			var gold_from := raise + 0.25
			var gold_to := gold_from + 0.17
			var arrive := 0.72
			var catch_at: Vector2 = origin + Vector2(38, 0)
			if t > raise and t < 1.3:
				var face := 0.0
				var up: float = clampf((t - raise) / 0.25, 0.0, 1.0)
				var golden: bool = t >= gold_from and t < gold_to
				var tone := Color(1.0, 0.9, 0.3, 0.95) if golden else Color(0.55, 0.85, 1.0, 0.85 * up)
				draw_arc(origin, 34.0, face - 0.9, face + 0.9, 18, tone, 5.0 if golden else 3.5, true)
				draw_arc(origin, 42.0, face - 0.6, face + 0.6, 14, Color(tone, tone.a * 0.6), 3.0, true)
			var throw_at := 0.45
			if t > throw_at and t < arrive:
				draw_circle(spot.lerp(catch_at, (t - throw_at) / (arrive - throw_at)), 5.0, Color(0.55, 0.45, 0.35))
			if t >= arrive and t < arrive + 0.4:
				draw_circle(catch_at.lerp(spot, (t - arrive) / 0.4), 6.0, Color(1.0, 0.9, 0.3))
			if t > arrive and t < arrive + 0.9:
				var fl: float = (t - arrive) / 0.9
				draw_string(ThemeDB.fallback_font, origin + Vector2(-26, -44.0 - fl * 14.0), "PERFECT", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.9, 0.3, 1.0 - fl))
			hit = arrive + 0.4
		"swarm":
			var start := 0.5
			if t > start and t < 2.6:
				for i in 14:
					var kk: float = fposmod((t - start) * 0.9 + float(i) / 14.0, 1.0)
					var wob: float = sin(i * 2.3 + t * 5.0) * 26.0 * (1.0 - kk * 0.5)
					Art.ant_glyph(self, origin + Vector2(20.0 + kk * (gap - 24.0), wob), Vector2.RIGHT, 5.0, time + i)
				draw_arc(origin, 30.0, 0, TAU, 24, Color(col, 0.35), 2.0, true)
			hit = 0.9
			push = 14.0
		"ringguard":
			# Ants circle you; the dummy's pebbles knock them out on its side, leaving gaps.
			var throws := [0.9, 1.5, 2.0]
			var fallen: Array = []
			for ts in throws:
				if t >= ts + 0.4:
					var pick := -1
					var gapmin := 99.0
					for i in 8:
						if fallen.has(i):
							continue
						var gp: float = absf(angle_difference(ts * 2.2 + TAU * i / 8.0, 0.0))
						if gp < gapmin:
							gapmin = gp
							pick = i
					fallen.append(pick)
			if t > 0.4 and t < 2.9:
				var grow: float = clampf((t - 0.4) / 0.25, 0.0, 1.0)
				for i in 8:
					if not fallen.has(i):
						var ang: float = t * 2.2 + TAU * i / 8.0
						Art.ant_glyph(self, origin + Vector2.from_angle(ang) * 38.0 * grow, Vector2.from_angle(ang + PI / 2.0), 6.0, time + i)
			for ts in throws:
				if t > ts and t < ts + 0.4:
					var kp: float = (t - ts) / 0.4
					draw_circle(spot.lerp(origin + Vector2(40, 0), kp), 5.0, Color(0.55, 0.45, 0.35))
			hit = 99.0
		"aura":
			var r: float = clampf(float(ab.get("range", 90.0)) * 0.55, 42.0, 70.0)
			if t > 0.5 and t < 2.6:
				var pulse: float = 0.5 + 0.5 * sin((t - 0.5) * 6.0)
				draw_circle(origin, r, Color(col, 0.1 + 0.08 * pulse))
				draw_arc(origin, r, 0, TAU, 40, Color(col, 0.7), 3.0, true)
			hit = 0.8
			push = 0.0
		"pulse", "nova", "dose", "cocoon":
			var maxr: float = clampf(float(ab.get("range", 120.0)) * 0.7, 70.0, 150.0)
			var begin := 0.55
			var k: float = clampf((t - begin) / 0.65, 0.0, 1.0)
			acting = int(ab.slot) if t > begin - 0.1 and t < begin + 0.1 else -1
			if t >= begin and k < 1.0:
				draw_circle(origin, maxr * k, Color(col, 0.16 * (1.0 - k)))
				for w in 2:
					draw_arc(origin, maxr * k - w * 6.0, 0, TAU, 44, Color(col.lightened(0.2), 0.95 * (1.0 - k) - w * 0.3), 5.0 - w * 2.0, true)
			hit = begin + gap / maxr * 0.65
		"beam":
			var charge := 0.45
			var fire := 1.0
			hit = fire + 0.05
			acting = int(ab.slot) if t > charge and t < fire else -1
			if t > charge and t < fire:
				var k: float = (t - charge) / (fire - charge)
				draw_circle(origin + Vector2(30, 0), 4.0 + 10.0 * k, Color(col, 0.5 + 0.4 * k))
			if t >= fire and t < fire + 0.4:
				var k: float = (t - fire) / 0.4
				var w: float = 16.0 * (1.0 - k) + 3.0
				draw_line(origin + Vector2(26, 0), Vector2(size.x - 6.0, origin.y), Color(col, 0.35 * (1.0 - k)), w * 2.2, true)
				draw_line(origin + Vector2(26, 0), Vector2(size.x - 6.0, origin.y), Color(col.lightened(0.5), 1.0 - k * 0.6), w, true)
		"twister":
			var start := 0.5
			var travel := 1.1
			var k: float = clampf((t - start) / travel, 0.0, 1.0)
			hit = start + travel
			if t > start and t < start + travel + 1.0:
				var at: Vector2 = origin + Vector2(30.0 + (gap - 30.0) * k, 0)
				if t > hit:
					at = spot + Vector2(sin((t - hit) * 2.0) * 10.0, 0)
				for i in 9:
					var f: float = float(i) / 8.0
					var width: float = 8.0 + 22.0 * f
					draw_arc(at + Vector2(0, 28.0 - f * 56.0), width, time * 8.0 + i, time * 8.0 + i + 3.6, 12, Color(col.lightened(0.3), 0.8 - f * 0.4), 3.0, true)
			push = 0.0
		"field":
			var r: float = clampf(float(ab.get("range", 200.0)) * 0.34, 50.0, 80.0)
			hit = 0.7
			push = 0.0
			if t > 0.5 and t < 2.7:
				var k: float = clampf((t - 0.5) / 0.3, 0.0, 1.0) * (1.0 - clampf((t - 2.4) / 0.3, 0.0, 1.0))
				draw_circle(spot, r * k, Color(col, 0.16))
				draw_arc(spot, r * k, 0, TAU, 40, Color(col, 0.8), 3.0, true)
				for i in 10:
					var a: float = time * 1.4 + TAU * i / 10.0
					var p: Vector2 = spot + Vector2.from_angle(a) * r * 0.8 * k * (0.5 + 0.5 * fposmod(time * 0.4 + i * 0.13, 1.0))
					draw_circle(p, 2.5, Color(col.lightened(0.4), 0.8))
				if ab.has("hps"):
					for i in 3:
						var rise: float = fposmod(time * 0.8 + i / 3.0, 1.0)
						_plus(spot + Vector2((i - 1) * 24.0, 20.0 - rise * 50.0), Color(0.6, 1.0, 0.6, 1.0 - rise))
		"quake":
			var slams := [0.6, 0.85, 1.1]
			var spots := [spot + Vector2(-46, -20), spot + Vector2(8, 12), spot + Vector2(-8, -34)]
			for i in 3:
				var k: float = clampf((t - slams[i]) / 0.45, 0.0, 1.0)
				if t >= slams[i] and k < 1.0:
					draw_circle(spots[i], 34.0 * k, Color(col, 0.3 * (1.0 - k)))
					draw_arc(spots[i], 34.0 * k, 0, TAU, 24, Color(col.lightened(0.3), 1.0 - k), 4.0, true)
					for d in 5:
						draw_circle(spots[i] + Vector2.from_angle(TAU * d / 5.0 + i) * 30.0 * k, 3.0, Color(0.7, 0.55, 0.4, 1.0 - k))
				elif t < slams[i] and t > slams[i] - 0.35:
					draw_arc(spots[i], 14.0, 0, TAU, 16, Color(col, 0.6), 2.0, true)
			hit = 0.85
			push = 18.0
		"plate", "shield":
			var up := 0.4
			var r: float = 40.0
			if t > up and t < 2.7:
				var k: float = clampf((t - up) / 0.25, 0.0, 1.0)
				var rr: float = r * k
				if ab.kind == "plate":
					for i in 6:
						var a: float = TAU * i / 6.0 + 0.3
						var p: Vector2 = origin + Vector2.from_angle(a) * rr
						draw_circle(p, 8.0, INK)
						draw_circle(p, 6.0, Color(col.lightened(0.15), 0.95))
					draw_arc(origin, rr, 0, TAU, 36, Color(col, 0.8), 3.0, true)
				else:
					draw_circle(origin, rr, Color(col, 0.14))
					draw_arc(origin, rr, 0, TAU, 36, Color(col.lightened(0.3), 0.9), 3.0, true)
			if ab.has("push") and t > up and t < up + 0.5:
				var k2: float = (t - up) / 0.5
				draw_arc(origin, 20.0 + 70.0 * k2, 0, TAU, 36, Color(col, 1.0 - k2), 4.0, true)
			if ab.has("heal") and t > up and t < up + 1.0:
				for i in 3:
					var rise: float = clampf((t - up) / 1.0 + i * 0.08, 0.0, 1.0)
					_plus(origin + Vector2((i - 1) * 14.0, -34.0 - rise * 24.0), Color(0.6, 1.0, 0.6, 1.0 - rise))
			# The dummy throws a pebble; it bounces off.
			var throw := 1.0
			if t > throw and t < throw + 0.9:
				var k: float = (t - throw) / 0.45
				var from := spot + Vector2(-16, 0)
				var to := origin + Vector2(r, 0)
				if k < 1.0:
					draw_circle(from.lerp(to, k), 5.0, Color(0.55, 0.45, 0.35))
				else:
					var b: float = k - 1.0
					draw_circle(to + Vector2(b * 40.0, -sin(b * PI) * 26.0), 5.0, Color(0.55, 0.45, 0.35, 1.0 - b))
					draw_arc(to, 8.0 + b * 12.0, 0, TAU, 12, Color(1, 1, 0.8, 1.0 - b), 2.0, true)
			hit = throw + 0.45 if ab.has("thorns") else 99.0

	# The dummy, shoved and flashing when hit.
	var since: float = t - hit
	var shove: float = 0.0
	var tilt: float = 0.0
	var flash := false
	if since > 0.0:
		shove = push * clampf(since / 0.14, 0.0, 1.0) * (1.0 - clampf((since - 0.35) / 1.0, 0.0, 1.0))
		tilt = sin(since * 24.0) * 0.28 * exp(-since * 3.2) + shove / 140.0
		flash = since < 0.12
		if (ab.has("venom") or ab.has("ram") and ab.ram.has("venom") or ab.kind == "dose") and since < 2.2:
			for i in 3:
				var drip: float = fposmod(time * 1.2 + i * 0.33, 1.0)
				draw_circle(spot + Vector2(shove + (i - 1) * 9.0, -22.0 + drip * 34.0), 3.2 * (1.0 - drip * 0.5), Color(0.55, 0.9, 0.25, 0.95 - drip * 0.6))
		if ab.has("burn") and since < 1.5:
			for i in 4:
				var rise: float = fposmod(time * 1.6 + i * 0.27, 1.0)
				draw_circle(spot + Vector2(shove + (i - 1.5) * 7.0, -8.0 - rise * 34.0), 5.0 * (1.0 - rise), Color(1.0, 0.55 - rise * 0.3, 0.12, 0.9 - rise))
		if (ab.has("heal") or ab.has("heal_self")) and since < 1.2:
			for i in 3:
				var rise: float = clampf(since / 1.2 + i * 0.1, 0.0, 1.0)
				_plus(origin + Vector2((i - 1) * 16.0, -30.0 - rise * 26.0), Color(0.6, 1.0, 0.6, 1.0 - rise))
	_dummy(spot + Vector2(shove, 0), tilt, flash, fade)
	if since > 0.0 and since < 0.22 and push > 0.0:
		var k: float = since / 0.22
		for i in 4:
			var a: float = -0.9 + 0.6 * i
			draw_line(spot + Vector2(cos(a), sin(a)) * (14.0 + 10.0 * k), spot + Vector2(cos(a), sin(a)) * (24.0 + 14.0 * k), Color(1, 1, 0.85, 1.0 - k), 3.0, true)

	# The bug that uses it.
	var shown: float = caster_alpha * fade
	if shown > 0.01:
		Bugs.draw(self, parts, caster, 0.0, 0.62, Color(0.4, 0.65, 1.0, shown), time * 5.0 if ab.kind == "dash" and t > 0.5 and t < 1.0 else 0.0, acting, false)


func _plus(at: Vector2, color: Color) -> void:
	draw_line(at + Vector2(-5, 0), at + Vector2(5, 0), color, 3.0, true)
	draw_line(at + Vector2(0, -5), at + Vector2(0, 5), color, 3.0, true)


## A straw training dummy: a post, a round body with a target on it.
func _dummy(at: Vector2, tilt: float, flash: bool, alpha: float) -> void:
	draw_set_transform(at + Vector2(0, 26), tilt, Vector2.ONE)
	var wood := Color(0.55, 0.4, 0.24, alpha)
	var body := Color(0.8, 0.66, 0.4, alpha) if not flash else Color(1, 1, 1, alpha)
	draw_circle(Vector2(0, 2), 15.0, Color(0, 0, 0, 0.25 * alpha))
	draw_rect(Rect2(-4, -34, 8, 36), INK.lerp(wood, 0.0))
	draw_rect(Rect2(-3, -33, 6, 34), wood)
	draw_circle(Vector2(0, -36), 19.0, INK)
	draw_circle(Vector2(0, -36), 17.0, body)
	draw_arc(Vector2(0, -36), 12.0, 0, TAU, 24, Color(0.8, 0.22, 0.2, alpha), 3.0, true)
	draw_circle(Vector2(0, -36), 5.0, Color(0.8, 0.22, 0.2, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
