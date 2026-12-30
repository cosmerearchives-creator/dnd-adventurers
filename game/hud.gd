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
	if _age > 0.05 or (arena != null and arena.camera_mode() != 0):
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


func camera_rect() -> Rect2:
	var pr := pause_rect()
	return Rect2(pr.position - Vector2(158, 0), Vector2(150, pr.size.y))

func _camera_hud(a) -> void:
	var box := camera_rect()
	var mode: int = a.camera_mode()
	var key := "" if a.touch_mode else ("R3  " if a.pad_mode else "V  ")
	draw_rect(box, Color("183035da"))
	_text(box.position + Vector2(0, box.size.y * 0.5 + 6), key + ["Overhead", "Third person", "First person"][mode], 17, Color.WHITE, box.size.x)
	# A restored perspective can draw before the 3D view builds its first map.
	if mode == 0 or a.view3d.map != a.map:
		return
	_combat(a)


# Trace the primary along its actual heading, including bend. This is a sight,
# never a lock: turning the bug is still the only way to aim.
func _sight(a, candidates: Array) -> Dictionary:
	var me = a.me
	var id: String = me.spells[Data.PRIMARY]
	var ab: Dictionary = Data.ABILITIES.get(id, {})
	var r: float = ab.get("r", 0.0)
	var heading: Vector2 = me.facing
	var start: Vector2 = me.pos + heading * (me.radius + r)
	var p := start
	var step: float = ab.get("range", 160.0) / 48.0
	var turn: float = a.bend_of(me, id) * step / ab.get("speed", 500.0)
	var path := PackedVector2Array([p])
	for i in 48:
		heading = heading.rotated(turn)
		p += heading * step
		if a.map.solid_at(p, r) != null or a.map.height(p) > me.level + Maps.STEP or a.map.sundew_at(p) != null:
			break
		if i % 4 == 0:
			path.append(p)
		for bug in candidates:
			if bug.team != me.team and bug.dodge_t <= 0 and bug.level <= me.level + Maps.STEP and p.distance_to(bug.pos) <= r + bug.radius:
				return {"target": bug, "point": p, "path": path}
	return {"target": null, "point": p, "path": path}


func _threat(a, origin: Vector2, center: Vector2) -> void:
	var dir: Vector2 = (origin - a.me.pos).normalized().rotated(-a.me.facing.angle() - PI / 2)
	var side := dir.orthogonal() * 10
	var tip := center + dir * 112
	draw_colored_polygon(PackedVector2Array([tip, tip - dir * 17 + side, tip - dir * 11, tip - dir * 17 - side]), Color("ff5533"))


func _combat(a) -> void:
	var camera: Camera3D = a.view3d.cam
	var eyes = a.watched()  # a teammate, while you are out: no sight or warnings of your own then
	var center := get_viewport_rect().size * 0.5
	var candidates := []
	var warning := ""
	for bug in a.actors:
		if bug == eyes or not bug.alive or bug.under or bug.buried or bug.kind == "errand":
			continue
		var gap: float = bug.pos.distance_to(eyes.pos)
		if gap > 750 or (bug.team != a.me.team and bug.cloak_t > 0 and gap > 95):
			continue
		if bug.team != a.me.team and gap < 480 and (bug.casting >= 0 or bug.mind.has("aim") or bug.windup > 0 or bug.rush_t > 0):
			_threat(a, bug.pos, center)
			if bug.kind == "leaf_nipper" and gap < 90:
				warning = "BITE"
		if not a.map.blocked(eyes.pos, bug.pos):
			candidates.append(bug)
	var sight := _sight(a, candidates) if a.me.alive else {"target": null, "point": eyes.pos, "path": []}
	for bug in candidates:
		var head: Vector3 = a.view3d.combat_point(bug.pos, (bug.lift + bug.radius * 1.7 + 14) * a.view3d.S)
		if camera.is_position_behind(head):
			continue
		var at := camera.unproject_position(head)
		at.y = maxf(76, at.y)
		var focus: bool = bug == sight.target
		var width := 86.0 if focus else 54.0
		var bar := Rect2(at - Vector2(width * 0.5, 0), Vector2(width, 6))
		draw_rect(bar.grow(2), Color.GOLD if focus else Color.BLACK)
		draw_rect(bar, Color("27191d"))
		bar.size.x *= clampf(bug.hp / maxf(1, bug.max_hp), 0, 1)
		draw_rect(bar, Color("ff564c") if bug.team != a.me.team else Color.SKY_BLUE)
		if bug.shield_hp > 0 or bug.guard_t > 0:
			draw_line(at + Vector2(-width/2, 10), at + Vector2(width/2, 10), Color.CYAN, 3)
		var label: String = bug.title if focus else ""
		if focus and label != "":
			label += "  %d/%d" % [ceili(bug.hp), ceili(bug.max_hp)]
		if bug.casting >= 0 and bug.spells[bug.casting] != "":
			label = "%s  %.1f" % [Data.ABILITIES[bug.spells[bug.casting]].name, bug.cast_left]
		elif bug.mind.has("aim") or bug.windup > 0:
			label = "Bite!" if bug.kind == "leaf_nipper" else ("Volley!" if bug.kind == "thorn_archer" else "Attack!")
		if label != "":
			_text(at - Vector2(100, 6), label, 16, Color.GOLD, 200)
	for mark in sight.path:
		var dot: Vector3 = a.view3d.combat_point(mark, 0.36)
		if camera.is_position_in_frustum(dot):
			draw_circle(camera.unproject_position(dot), 2, Color(1,1,1,0.65))
	var point: Vector3 = a.view3d.combat_point(sight.point, 0.36)
	if a.me.alive and not camera.is_position_behind(point):
		var cross := camera.unproject_position(point)
		for i in 4:
			var axis := Vector2.RIGHT.rotated(i * PI / 2)
			draw_line(cross + axis * 5, cross + axis * 14, Color.BLACK, 5)
			draw_line(cross + axis * 5, cross + axis * 14, Color.GOLD if sight.target != null else Color.WHITE, 3)
	for shot in a.shots:
		if shot.get("team", a.me.team) == a.me.team and not shot.get("wild", false):
			continue
		var near := Geometry2D.get_closest_point_to_segment(a.me.pos, shot.pos, shot.pos + shot.vel * minf(0.8, shot.get("life", 0.8)))
		if near.distance_to(a.me.pos) <= a.me.radius + shot.r + 8:
			_threat(a, shot.pos, center)
	for z in a.zones:
		if (z.kind == "slam" or z.kind == "raindrop") and z.team != a.me.team and z.pos.distance_to(a.me.pos) <= z.r + a.me.radius and not a.map.blocked(z.pos, a.me.pos):
			warning = "DODGE  %.1f" % z.delay
	for n in a.nums:
		var pos: Vector3 = a.view3d.combat_point(n.pos, 0.88)
		if camera.is_position_in_frustum(pos):
			_text(camera.unproject_position(pos) - Vector2(65, 0), n.text, 20, n.color, 130)
	if a.me.casting >= 0 and a.me.spells[a.me.casting] != "":
		var id: String = a.me.spells[a.me.casting]
		var progress := 1.0 - clampf(a.me.cast_left / maxf(Data.cast_time(id), 0.01), 0, 1)
		draw_rect(Rect2(center + Vector2(-52, 100), Vector2(104, 6)), Color.BLACK)
		draw_rect(Rect2(center + Vector2(-50, 101), Vector2(progress * 100, 4)), Color.GOLD)
	if a.me.hurt_t > 0:
		var calm: bool = Game.choice("flashes") == 1
		draw_rect(get_viewport_rect(), Color(1, 0.12, 0.04, 0.25 if calm else 0.65), false, 6 if calm else 14)
	if warning != "":
		_text(center + Vector2(-120, 78), warning, 24, Color("ff7953"), 240)


func pause_rect() -> Rect2:
	var side := 70.0 if arena != null and arena.touch_mode else 44.0
	return Rect2(get_viewport_rect().size.x - side - 14, 14, side, side)


var MAIN_RADIUS := 78.0
var SMALL_RADIUS := 52.0
var PETAL_RADIUS := 38.0
var PETAL_DIST := 118.0
var grow := 1.0  # the touch controls, larger if asked
const KEYS := ["LMB", "E", "RMB", "Space", "Q", "F", "Shift"]
const PAD_KEYS := ["A", "X", "B", "LB", "D-Up", "Y", "RB"]
const BAR_RADIUS := 24.0
const BAR_STEP := 56.0


## The big attack button on a touch screen.
func main_center() -> Vector2:
	return get_viewport_rect().size - Vector2(190, 190) * grow


## Movement and shield buttons on a touch screen.
func small_center(slot: int) -> Vector2:
	var s := get_viewport_rect().size
	if slot == Data.MOVEMENT:
		return s - Vector2(335, 70) * grow
	return s - Vector2(60, 330) * grow


var BEND_RADIUS := 34.0


func _size_touch() -> void:
	grow = 1.2 if Game.choice("touch") == 1 else 1.0
	MAIN_RADIUS = 78.0 * grow
	SMALL_RADIUS = 52.0 * grow
	PETAL_RADIUS = 38.0 * grow
	PETAL_DIST = 118.0 * grow
	BEND_RADIUS = 34.0 * grow


## The two bend buttons on a touch screen: left turns what you attack with counterclockwise, right clockwise.
func bend_center(side: int) -> Vector2:
	return get_viewport_rect().size - Vector2(430.0 - side * 44.0, 175.0) * grow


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
	return "Beat the rival bug in the south of the meadow to win a new part." if a.place == "Low Meadow" else "Follow the path east to Low Meadow."


func molt_ready() -> bool:
	return arena.adventure and arena.me.alive and not arena.paused and (arena.net_mine.get("molt", false) if arena.net == "client" else Run.can_molt(arena.adv))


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
	_size_touch()
	var a = arena
	if a == null:
		return
	var s := get_viewport_rect().size
	var def: Dictionary = {"name": "Try every ability"} if a.practice else ({"name": "Instar %d  ·  %s" % [Run.instar(a.adv), a.place if a.place != "" else a.map.title]} if a.adventure else ({"name": "You %d, Rival %d" % [a.duel_score[0], a.duel_score[1]]} if a.duel else Data.ROUNDS[a.round_index]))
	var heading := "Practice Range" if a.practice else (("Great Wilds" if a.adv.get("worlds", []).has("first_meadow") else "Adventure") if a.adventure else ("Duel round %d" % (a.duel_round + 1) if a.duel else "Round %d/%d" % [a.round_index + 1, Data.ROUNDS.size()]))
	_text(Vector2(18, 36), heading, 28, Color.WHITE, 260, HORIZONTAL_ALIGNMENT_LEFT)
	if a.factions != null:
		var news: String = a.factions.label(a)
		if news != "":
			_text(Vector2(s.x / 2.0 - 250, 30), news, 19, Color(1.0, 0.55, 0.45) if "attack" in news else Color(0.95, 0.85, 0.6), 500)
	if a.sky != null:
		_text(Vector2(210, 34), a.sky.label(a), 17, Color(0.75, 0.88, 1.0), 320, HORIZONTAL_ALIGNMENT_LEFT)
	_text(Vector2(18, 64), def.name if a.map.title == "" or a.adventure else "%s  ·  %s" % [def.name, a.map.title], 21, Color(1.0, 0.85, 0.5), 420, HORIZONTAL_ALIGNMENT_LEFT)
	var y := 90.0
	var team: Array = a.party_view()
	var many: bool = team.size() > 1
	for w in team:
		var up: bool = w.al
		var tint: Color = w.c if up else w.c.darkened(0.55)
		var label: String = w.n
		_text(Vector2(18, y + 13), label, 17, tint, 90, HORIZONTAL_ALIGNMENT_LEFT)
		draw_rect(Rect2(112, y, 130, 14), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(112, y, 130 * clampf(w.hp / w.mx, 0.0, 1.0) if up else 0.0, 14), tint)
		if not up:
			_text(Vector2(112, y + 13), "down", 14, Color(1, 1, 1, 0.7), 130)
		elif a.adventure and many and int(w.sh) >= 0:
			# Instar and spare shells of each friend, small, at the end of the bar.
			_text(Vector2(250, y + 13), "%d" % int(w.lv) + ("  " + "o".repeat(mini(int(w.sh), 4)) if int(w.sh) > 0 else ""), 14, Color(0.85, 0.8, 0.65), 70, HORIZONTAL_ALIGNMENT_LEFT)
		y += 24.0
	if a.adventure and many:
		_teammate_arrows(a, team, s)
		if a.factions != null and team.any(func(w): return not w.al):
			_text(Vector2(s.x / 2.0 - 300, 56), "Stand in a fallen teammate's ring to help them up", 18, Color(0.65, 1.0, 0.75), 600)

	_text(Vector2(18, s.y - 14), "%d fps" % Engine.get_frames_per_second(), 16, Color(1, 1, 1, 0.5), 120, HORIZONTAL_ALIGNMENT_LEFT)

	if a.can_switch_camera():
		_camera_hud(a)
	var pr := pause_rect()
	draw_rect(pr, Color(0, 0, 0, 0.45))
	var unit: float = pr.size.x / 70.0
	draw_rect(Rect2(pr.position + Vector2(22, 18) * unit, Vector2(9, 34) * unit), Color.WHITE)
	draw_rect(Rect2(pr.position + Vector2(40, 18) * unit, Vector2(9, 34) * unit), Color.WHITE)

	if a.adventure:
		var need: int = Run.need(a.adv)
		draw_rect(Rect2(18, y + 4, 192, 8), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(18, y + 4, 192 * clampf(float(a.adv.xp) / need, 0.0, 1.0), 8), Color(0.6, 0.85, 1.0))
		# Spare shells: each one is a second chance.
		for i in int(a.adv.shells):
			var c := Vector2(228 + i * 26, 97)
			draw_circle(c, 10.0, Color(0.1, 0.07, 0.05))
			draw_circle(c, 8.0, Color(0.85, 0.72, 0.48))
			draw_line(c + Vector2(0, -8), c + Vector2(0, 8), Color(0.35, 0.24, 0.12), 2.0)
		if Run.owned(a.adv) < 2 and int(a.adv.get("stage", 1)) == 1 and not a.area in ["woodland", "rotheart", "marsh", "drownedmoon", "underroot", "crown", "cellar", "hollowcrown"] and not a.world_state().boss:
			_text(Vector2(18, y + 36), _first_goal(a), 17, Color(0.95, 0.9, 0.8), 560, HORIZONTAL_ALIGNMENT_LEFT)
		if molt_ready():
			var calm: bool = a.net_mine.get("calm", true) if a.net == "client" else Run.calm(a)
			var mr := molt_rect()
			if a.touch_mode:
				draw_rect(mr, Color(0.25, 0.13, 0.04, 0.85))
				draw_rect(mr, Color(1.0, 0.75, 0.35, 1.0 if calm else 0.4), false, 4.0)
			_text(Vector2(mr.position.x, mr.get_center().y + 9), "Molt" if a.touch_mode else "Press %s to molt" % ("D-pad down" if a.pad_mode else "R"), 26, Color(1.0, 0.85, 0.5, 1.0 if calm else 0.45), mr.size.x)
		_minimap(a, Vector2(s.x - MAP_SIZE.x - 14, pr.end.y + 10))
		if a.land_finds():
			_guide(a, s)
			var tracked: String = a.world_state().get("tracked", "")
			if tracked != "" and a.land_finds() and a.Quests.LIST.has(tracked) and not a.Quests.done(a.world_state(), tracked):
				_text(Vector2(18, y + 60), a.Quests.goal_line(a.area_def(), a.world_state(), a.area, tracked), 17, Color(0.8, 1.0, 0.8), 620, HORIZONTAL_ALIGNMENT_LEFT)
			var mr := map_rect()
			_text(Vector2(mr.position.x, mr.end.y + 40), "Amber %d" % int(a.world_state().get("amber", 0)), 17, Color(1.0, 0.82, 0.4), mr.size.x)
		if a.banner_t > 0.0:
			_text(Vector2(0, 118), a.banner, 34, Color(1.0, 0.9, 0.55, minf(1.0, a.banner_t * 2.0)), s.x)
		if a.fade > 0.0:
			draw_rect(Rect2(Vector2.ZERO, s), Color(0.04, 0.02, 0.03, a.fade))
	var boss = a.boss_actor()
	if a.adventure and a.map.coast:
		var sea=a.map.coast
		_text(Vector2((s.x-250)/2,80),sea.label(),18,Color.WHITE,250)
	if boss != null and (not a.adventure or boss.awake) and not (boss.kind=="falsemoon" and boss.mind.get("state","still")=="still") and not (boss.kind=="islander" and boss.mind.get("state","sleep")=="sleep"):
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
		for side in [-1, 1]:
			var on: bool = a.touch_bend == side
			var at: Vector2 = bend_center(side)
			draw_circle(at, BEND_RADIUS, Color(0.15, 0.2, 0.3, 0.75) if not on else Color(0.35, 0.65, 1.0, 0.85))
			# An arc over the top with its arrowhead: right turns clockwise, left counterclockwise.
			var end_angle: float = 6.0 if side > 0 else 3.6
			draw_arc(at + Vector2(0, 6), 16.0, 3.6, 6.0, 14, Color.WHITE, 4.0, true)
			var radial := Vector2.from_angle(end_angle)
			var along: Vector2 = radial.orthogonal() * (1.0 if side > 0 else -1.0)
			var tip: Vector2 = at + Vector2(0, 6) + radial * 16.0
			draw_colored_polygon(PackedVector2Array([tip + along * 11.0, tip - along * 2.0 + radial * 8.0, tip - along * 2.0 - radial * 8.0]), Color.WHITE)
	else:
		var keys: Array = PAD_KEYS if a.pad_mode else KEYS
		for slot in Data.SLOTS:
			_ability_button(self, bar_center(slot), BAR_RADIUS, slot, keys[slot])

	var mid := s.y * 0.34
	if a.intro_t > 0.0:
		_text(Vector2(0, mid), def.name, 60, Color(1.0, 0.9, 0.55), s.x)
		var hint := "Left thumb walks. You attack the way you walk. Tap to attack, hold and swipe for more. The two round buttons bend your attacks." if a.touch_mode else ("Left stick walks, and you attack the way you face. Hold a trigger as you attack to bend it." if a.pad_mode else "WASD walks, and you attack the way you face. Hold Z or C as you attack to bend it.")
		_text(Vector2(0, mid + 46), hint, 24, Color.WHITE, s.x)
		if a.map.title != "" and not a.adventure:
			_text(Vector2(0, mid + 86), "%s: %s" % [a.map.title, a.map.hint], 26, Color(0.75, 1.0, 0.8), s.x)
	elif a.end_t >= 0.0:
		_text(Vector2(0, mid), ("The Scorpion Falls!" if a.adventure else "Round Won!") if a.result == "won" else ("The Rival Takes It" if a.duel else ("Your Shell Is Empty" if a.adventure else "Your Circle Fell")), 64, Color(1.0, 0.9, 0.55), s.x)
	elif not a.me.alive:
		_text(Vector2(0, s.y - 90), "You're down. Your allies fight on.", 24, Color.WHITE, s.x)
	elif not a.adventure and a.time > a.SHRINK_AFTER and a.time < a.SHRINK_AFTER + 2.5:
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
	var left: float = arena.me.cds[slot] / arena.recharge(arena.me, slot)
	canvas.draw_circle(c, r, Color(0, 0, 0, 0.55))
	if left <= 0.0:
		canvas.draw_circle(c, r - 6, Color(col.darkened(0.45), 0.85))
		canvas.draw_arc(c, r - 2, 0, TAU, 48, col, 4.0, true)
	else:
		canvas.draw_arc(c, r - 6, -PI / 2, -PI / 2 + TAU * (1.0 - left), 48, Color(col, 0.8), 7.0, true)
	if slot == Data.ULTIMATE and arena.me.spare:
		# A second charge is waiting.
		canvas.draw_circle(c + Vector2(r * 0.72, -r * 0.72), 9.0, Color(0.1, 0.07, 0.05))
		canvas.draw_circle(c + Vector2(r * 0.72, -r * 0.72), 6.5, Color(1.0, 0.9, 0.4))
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
		var left: float = me.cds[slot] / arena.recharge(me, slot)
		if chosen:
			_stick.draw_circle(c, PETAL_RADIUS + 4.0, Color(col, 0.55))
		_stick.draw_arc(c, PETAL_RADIUS, -PI / 2, -PI / 2 + TAU * (1.0 - left), 40, col if left <= 0.0 else Color(col, 0.5), 5.0, true)
		var words: PackedStringArray = Data.ABILITIES[id].name.split(" ")
		for i in words.size():
			_ctext(_stick, c + Vector2(-PETAL_RADIUS, 4 + (i - (words.size() - 1) * 0.5) * 14), words[i], 12, Color(1, 1, 1, 1.0 if left <= 0.0 else 0.5), PETAL_RADIUS * 2)


const MAP_SIZE := Vector2(216, 144)


## Where the minimap is: in the Great Wilds, tap or click it for the whole map.
func map_rect() -> Rect2:
	var pr := pause_rect()
	return Rect2(Vector2(get_viewport_rect().size.x - MAP_SIZE.x - 14, pr.end.y + 10), MAP_SIZE)


## An arrow towards the place you asked to be guided to. In the close views "up" is straight ahead.
func _guide(a, s: Vector2) -> void:
	var w: Dictionary = a.world_state()
	var goal: Array = w.get("guide", [])
	if goal.is_empty() or a.area == "underroot":  # it points at places up above
		return
	var to: Vector2 = Vector2(goal[0], goal[1]) - a.me.pos
	if to.length() < 150.0:
		w.guide = []
		return
	var way: Vector2 = to.normalized()
	if a.camera_mode() != 0:
		way = way.rotated(-a.me.look.angle() - PI / 2.0)
	var at := Vector2(s.x / 2.0, 172.0)
	draw_circle(at, 30.0, Color(0, 0, 0, 0.45))
	draw_colored_polygon(PackedVector2Array([at + way * 25.0, at + way.rotated(2.5) * 17.0, at + way * -5.0, at + way.rotated(-2.5) * 17.0]), Color(0.5, 1.0, 0.9))
	_text(at + Vector2(-60, 52), "%d m" % int(to.length() * 0.02), 17, Color(0.8, 1.0, 0.95), 120)

var _fog_seen := ""
var _fog_pic: ImageTexture


## The world you are in, uncovered where you have been: sites, chests still to open, parts left
## behind and you. Major sites and the den show from the start, so you know which way to explore.
## Arrows at the screen's edge towards teammates who are off screen.
func _teammate_arrows(a, team: Array, s: Vector2) -> void:
	var centre: Vector2 = s / 2.0
	var margin := 46.0
	var zoom: float = a.cam.zoom.x
	for w in team:
		if w.you:
			continue
		var screen: Vector2 = (w.p - a.cam.position) * zoom + centre
		var inside := Rect2(Vector2(margin, margin), s - Vector2(margin, margin) * 2.0).has_point(screen)
		if inside:
			continue
		var off: Vector2 = screen - centre
		var scale: float = minf((s.x / 2.0 - margin) / maxf(absf(off.x), 1.0), (s.y / 2.0 - margin) / maxf(absf(off.y), 1.0))
		var at: Vector2 = centre + off * scale
		var way: Vector2 = off.normalized()
		var col: Color = w.c if w.al else w.c.darkened(0.55)
		draw_colored_polygon(PackedVector2Array([at + way * 17.0, at + way.rotated(2.5) * 13.0, at + way.rotated(-2.5) * 13.0]), Color(0, 0, 0, 0.7))
		draw_colored_polygon(PackedVector2Array([at + way * 13.0, at + way.rotated(2.5) * 9.0, at + way.rotated(-2.5) * 9.0]), col)
		_text(at - way * 22.0 + Vector2(-40, 5), w.n, 14, col, 80)


func _minimap(a, at: Vector2) -> void:
	var w: Dictionary = a.world_state()
	var key: String = "underroot" if a.area == "underroot" else a.goal_key()
	var half := World.half(key)
	var size := World.fog_size(key)
	if w.fog.length() != size.x * size.y:
		return
	if _fog_seen != w.fog:
		_fog_seen = w.fog
		var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
		var ground: Color = Maps.THEMES[World.AREAS[key].theme].floor.lightened(0.12)
		for y in size.y:
			for x in size.x:
				img.set_pixel(x, y, ground if _fog_seen[y * size.x + x] == "1" else Color(0.08, 0.1, 0.08, 0.8))
		_fog_pic = ImageTexture.create_from_image(img)
	var box := Rect2(at, MAP_SIZE)
	draw_texture_rect(_fog_pic, box, false)
	draw_rect(box, Color(0, 0, 0, 0.8), false, 3.0)
	var on_map := func(p: Vector2) -> Vector2: return at + (p + half) / (half * 2.0) * MAP_SIZE
	var known := func(p: Vector2) -> bool:
		var c := Vector2i(((p + half) / World.FOG).floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
		return _fog_seen[c.y * size.x + c.x] == "1"
	var you: Vector2 = a.me.pos
	for site in World.AREAS[key].sites:
		var p: Vector2 = on_map.call(site.at)
		if site.get("to", "") == a.area or (a.area == "under" and site.get("to", "") == "warren"):
			you = site.at
		if site.lair:
			World._blob(self, p, 7.0, Color(0.1, 0.05, 0.05))
			World._blob(self, p, 5.0, Color(1.0, 0.35, 0.2) if a.goal_count() >= World.PETALS_NEEDED else Color(0.6, 0.35, 0.3))
			continue
		var chest_id: String = site.get("to", site.id)
		var done: bool = w.chests.has(chest_id) or w.used.has(site.id)
		if site.major:
			_draw_goal(p, key, Color(0.5, 0.5, 0.45) if done else Color(GOAL_COLOR[key], 1.0 if known.call(site.at) else 0.6))
		elif known.call(site.at):
			World._blob(self, p, 4.0, Color(0.1, 0.1, 0.08))
			World._blob(self, p, 2.6, Color(0.45, 0.45, 0.4) if done else (Color(1.0, 0.45, 0.35) if site.id.begins_with("nest") else (Color(0.4, 0.95, 1.0) if site.id.begins_with("pond") or site.id.begins_with("well") else Color(0.95, 0.9, 0.6))))
	for d in w.drops:
		if d.area == key and int(d.get("who", 0)) == a.me.net_peer:
			World._blob(self, on_map.call(Vector2(d.x, d.y)), 4.0, Color(0.6, 1.0, 0.6))
	if a.area == key:
		for m in a.party_view():
			if not m.you:
				World._blob(self, on_map.call(m.p), 4.5, Color(0, 0, 0, 0.8))
				World._blob(self, on_map.call(m.p), 3.2, m.c if m.al else m.c.darkened(0.55))
	if a.land_finds():
		for village in World.AREAS[key].get("towns", []):
			if w.get("found", []).has("town %d" % village.i):
				draw_rect(Rect2(on_map.call(village.at) - Vector2(4, 4), Vector2(8, 8)), Color(1.0, 0.82, 0.45))
		for m in w.get("marks", []):
			World._blob(self, on_map.call(Vector2(m[0], m[1])), 4.0, Color(1.0, 0.35, 0.3))
		var guide: Array = w.get("guide", [])
		if not guide.is_empty():
			draw_arc(on_map.call(Vector2(guide[0], guide[1])), 7.0, 0, TAU, 16, Color(0.5, 1.0, 0.9), 2.0)
	var me_at: Vector2 = on_map.call(you)
	var way: Vector2 = a.me.look
	draw_colored_polygon(PackedVector2Array([me_at + way * 10.0, me_at + way.rotated(2.4) * 8.0, me_at + way.rotated(-2.4) * 8.0]), Color.BLACK)
	draw_colored_polygon(PackedVector2Array([me_at + way * 7.5, me_at + way.rotated(2.4) * 5.5, me_at + way.rotated(-2.4) * 5.5]), Color(0.45, 0.75, 1.0))
	var goal: String = a.goal_key()
	if a.area == "crown":
		var hearts: int = a.Endgame.HEARTS.filter(func(id): return id in a.world_state().chests).size()
		_text(at + Vector2(0, MAP_SIZE.y + 20), "Sap hearts %d/3" % hearts, 17, Color(0.85, 0.7, 1.0), MAP_SIZE.x)
	else:
		_text(at + Vector2(0, MAP_SIZE.y + 20), "%s%s %d/%d" % [World.GOAL[goal][0].capitalize(), "" if goal == "woodland" else "s", a.goal_count(), World.PETALS_NEEDED], 17, GOAL_COLOR[goal].lightened(0.3), MAP_SIZE.x)


const GOAL_COLOR := {"woodland": Color("8fe0a0"), "marsh": Color("68ffe0"), "underroot": Color(0.45, 0.95, 0.8), "first_meadow": Color("ff94bb"), "bloom": Color(1.0, 0.55, 0.75), "ember": Color(1.0, 0.6, 0.25), "hollows": Color(0.45, 0.9, 0.8),
	"windshelf": Color(0.8, 0.95, 1.0), "stampede":Color("ffab59"), "colony":Color("ffd952"), "thorn":Color("da92ff"), "fen":Color("b9fff2"), "reach": Color("7dfbe0"), "depths": Color("e9c3ff"), "yard": Color(1.0, 0.95, 0.4)}


## What marks a great site on the map: a flower in the Bloom, a cut gem in its world's colour elsewhere.
func _draw_goal(p: Vector2, key: String, color: Color) -> void:
	if key in ["bloom","first_meadow"]:
		_draw_petal(p, color)
		return
	for k in 2:
		var r := 7.5 - k * 2.2
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.8, 0), p + Vector2(0, r), p + Vector2(-r * 0.8, 0)]), Color(0.1, 0.05, 0.08, color.a) if k == 0 else color)


func _draw_petal(p: Vector2, color: Color) -> void:
	for i in 5:
		World._blob(self, p + Vector2.from_angle(TAU * i / 5.0 - PI / 2.0) * 3.6, 3.4, Color(0.1, 0.05, 0.08, color.a))
	for i in 5:
		World._blob(self, p + Vector2.from_angle(TAU * i / 5.0 - PI / 2.0) * 3.6, 2.4, color)
