extends RefCounted
## Each row lists the hunter, shooter, helper and heavy in that order.
## The Reach uses its Fiddler Crab as the heavy.
const ROSTERS := {
	"woodland": ["bark_skitter", "sap_weevil", "spore_mite", "timber_borer"],
	"meadow": ["leaf_nipper", "thorn_archer", "nectar_bee", "bark_stag"],
	"lava": ["coal_flea", "cinder_mortar", "bellows_beetle", "kiln_scarab"],
	"earth": ["flint_mite", "shale_slinger", "clay_mason", "boulder_weevil"],
	"sky": ["kite_skater", "gust_gnat", "tailwind_midge", "storm_horn"],
	"trap": ["spark_hopper", "arc_cicada", "relay_drone", "thunder_scarab"],
	"depths": ["thread_hunter", "net_caster", "silk_nurse", "loom_widow"],
	"reach": ["sand_flea", "foam_shrimp", "pearl_tender"],
	"fen": ["wick_skipper", "lantern_fly", "dew_mender", "bog_lantern"],
	"stampede": ["spur_beetle", "flint_bomber", "horn_caller", "ram_stag"],
	"colony": ["jaw_ant", "resin_ant", "honey_ant", "gate_soldier"],
	"thorn": ["thorn_mite", "barb_wasp", "balm_wasp", "crown_hornet"],
}

const COLORS := {
	"woodland": Color("b9d26a"),
	"meadow": Color("9cde61"),
	"lava": Color("ff7949"),
	"earth": Color("dfa56e"),
	"sky": Color("78dbff"),
	"trap": Color("ffdf57"),
	"depths": Color("d6a2ff"),
	"reach": Color("5de1d6"),
	"fen": Color("93ffd1"),
	"stampede": Color("ffa653"),
	"colony": Color("ffc952"),
	"thorn": Color("e488ff"),
}
const HUNTER := 0
const SHOOTER := 1
const HELPER := 2
const HEAVY := 3
const WOOD_COATS := [Color("a8713f"), Color("8c9a48"), Color("e6d2b6"), Color("7d4e34")]
static var species := _index()


static func _index() -> Dictionary:
	var index := {}
	for theme in ROSTERS:
		for role in ROSTERS[theme].size():
			index[ROSTERS[theme][role]] = {"theme":theme, "role":role}
	return index


## Keep camp positions, site guard IDs and XP budgets. An escort replaces one
## member of a pack, never its only attacker. Scripted ambushes keep their cast.
static func populate(world: Dictionary) -> void:
	var team: Array = ROSTERS[world.theme]
	var heavy: String = team[HEAVY] if team.size() > HEAVY else "fiddler"
	var seen := {}
	var spare := []
	for camp in world.camps:
		if camp[3].get_slice(" ",0) in ["ash","bridge","tide","mound"]:
			continue
		var pack: Dictionary = camp[2].duplicate()
		var bites := int(pack.get("imp",0))
		var shots := int(pack.get("spitter",0))
		var tanks := int(pack.get("brute",0))
		if bites+shots+tanks == 0:
			continue
		for kind in ["imp","spitter","brute"]:
			pack.erase(kind)
		if tanks > 0:
			pack[heavy] = int(pack.get(heavy,0))+tanks
			if heavy == "fiddler":
				bites += tanks  # a Fiddler and a Sand Flea are worth one Stag
		if shots > 0:
			pack[team[SHOOTER]] = shots
		if bites >= 2 or (bites == 1 and (shots+tanks > 0 or not pack.is_empty()) and not pack.has("novice") and not pack.has("rival")):
			pack[team[HELPER]] = 1
			bites -= 1
		if bites > 0:
			pack[team[HUNTER]] = bites
		camp[2] = pack
		for kind in pack:
			seen[kind] = true
		if camp[3] == "":
			spare.append(camp)
	# Some layouts draw no brute or shooter. Reinforce an outlying camp.
	for kind in team:
		if not seen.has(kind) and not spare.is_empty():
			spare.back()[2][kind] = 1
			spare.pop_back()


static func think(a, arena, dt: float, t) -> void:
	var info: Dictionary = species[a.kind]
	var dir: Vector2 = a.pos.direction_to(t.pos)
	var dist: float = a.pos.distance_to(t.pos)
	var m: Dictionary = a.mind
	if a.rush_t > 0:
		return
	if m.has("aim"):
		m.wait -= dt
		if m.wait <= 0:
			if info.role == HUNTER:
				_bite(a,arena,m.aim,info.theme)
			else:
				_fire(a,arena,m.aim,info.theme,false)
			m.erase("aim")
		return
	a.facing = dir
	match info.role:
		HUNTER:
			var reach := 115.0 if info.theme in ["stampede","trap"] else 63.0
			a.move = dir if dist > reach*0.65 else Vector2.ZERO
			if info.theme in ["meadow","sky","reach"] and dist > 76:
				a.move = dir.rotated(0.64*sin(a.anim*5)*a.strafe)
			if dist < reach and a.attack_t <= 0:
				m.aim = dir
				m.wait = 0.32 if reach > 80 else 0.17
				a.attack_t = 1.65 if reach > 80 else 1.25
				a.move = Vector2.ZERO
		SHOOTER, HELPER:
			var helper: bool = info.role == HELPER
			var gap := 228.0 if helper else 190.0
			a.move = dir if dist > gap+90 else (-dir if dist < gap else dir.orthogonal()*a.strafe*0.55)
			if helper:
				m.aid = m.get("aid",0.7)-dt
				m.glow = maxf(0,m.get("glow",0.0)-dt)
				if m.aid <= 0:
					m.aid = 0.45
					if _aid(a,arena,info.theme):
						m.aid = 4.5
						a.attack_t = maxf(a.attack_t,0.8)
			if dist < 460 and a.attack_t <= 0:
				a.attack_t = 3.2 if helper else 2.45
				if helper:
					_fire(a,arena,dir,info.theme,true)
				else:
					m.aim = dir
					m.wait = 0.44
		HEAVY:
			if a.attack_t > 2.3:
				return
			a.move = dir if dist > 84 else Vector2.ZERO
			if dist < 202 and a.attack_t <= 0:
				_heavy(a,arena,t.pos,dir,info.theme)
				a.attack_t = 3.45
				a.move = Vector2.ZERO


static func _bite(a, arena, dir: Vector2, theme: String) -> void:
	if theme in ["stampede","trap"]:
		arena._dash(a,{"dist":174 if theme=="stampede" else 128,"side":true,
			"ram":{"lo":5,"hi":6,"kb":475 if theme=="stampede" else 235}},dir)
		return
	arena._ring(a.pos+dir*34,32,COLORS[theme])
	for o in arena.actors:
		if not o.alive or o.team == a.team or o.under or o.dodge_t > 0 or o.reborn_t > 0 or o.level > a.level+0.35:
			continue
		if o.pos.distance_to(a.pos+dir*34) > 32+o.radius:
			continue
		var power := 5
		var push := dir*226
		match theme:
			"woodland": power = 8 if o.slow_t > 0 else 5  # it falls on whatever the sap has caught
			"meadow": power = 7 if o.hp < o.max_hp*0.4 else 5
			"lava": power = 3
			"earth": push = dir*425
			"sky": push = dir.orthogonal()*a.strafe*490
			"depths": push = -dir*210
			"fen": power = 4
			"colony":
				for ally in arena.actors:
					if ally != a and ally.alive and ally.team == a.team and ally.awake and ally.pos.distance_to(a.pos)<125:
						power = 7
						break
			"thorn": power = 3
		arena.hit(o,power,push,a)
		match theme:
			"lava": arena.ignite(o,1.6,1.5,a)
			"depths": arena.impair(o,"slow",0.55,a)
			"reach": a.knock -= dir*370
			"fen": arena.heal(a,2)
			"thorn": arena.envenom(o,1,a)
		break


static func _fire(a, arena, dir: Vector2, theme: String, helper: bool) -> void:
	var count := 1
	if not helper:
		match theme:
			"meadow","sky","trap","woodland": count = 2
			"earth","colony": count = 3
	for i in count:
		var offset := i-(count-1)*0.5
		var speed := 290.0 if helper else 350.0
		if theme=="trap":
			speed += offset*195
		var heading := dir.rotated(offset*(0.0 if theme=="trap" else 0.27))
		arena.spit(a,heading,speed,3 if helper else (7 if count==1 else 4),165)
		var p: Dictionary = arena.shots[-1]
		p.color = COLORS[theme]
		if helper:
			continue
		match theme:
			"woodland": p.slow = 0.75
			"lava":
				p.lo = 4
				p.hi = 4
				p.burn = [2.0,1.6]
			"earth": p.kb = 295
			"sky": p.kb = 545
			"depths": p.root = 0.48
			"reach":
				p.r = 18
				p.slow = 0.85
			"fen": p.home = 0.36
			"stampede":
				p.r = 15
				p.kb = 580
			"colony": p.slow = 0.5
			"thorn":
				p.lo = 4
				p.hi = 4
				p.venom = 1


## Only rally active camp members. Store a position, never an actor reference,
## so a helper's pulse can be sent to clients without retaining its patient.
static func _aid(a, arena, theme: String) -> bool:
	var patient = null
	var lowest := 2.0
	for o in arena.actors:
		if o == a or o.team != a.team or not o.awake or not o.alive or o.going_home or o.boss() or o.kind in ["mound","egg","wizard"]:
			continue
		if o.pos.distance_to(a.pos) > 320:
			continue
		var share: float = o.hp/o.max_hp
		if share < lowest:
			patient = o
			lowest = share
	if patient == null:
		return false
	match theme:
		"meadow","fen","colony","woodland":
			if lowest >= 1:
				return false
			arena.heal(patient,5 if theme=="meadow" else 4)
			if theme=="fen":
				patient.burn_t = 0
			if theme=="colony":
				patient.haste_t = 0.85
		"sky","stampede":
			patient.haste_t = 2.1 if theme=="sky" else 1.3
			if theme=="stampede":
				patient.attack_t = minf(patient.attack_t,0.3)
		"trap","lava":
			patient.attack_t = minf(patient.attack_t,0.2)
			if theme=="trap":
				patient.haste_t = 1.25
			else:
				arena.heal(patient,3)
		"earth","depths","reach":
			patient.guard_t = 2.4
			patient.guard_taken = 0.55 if theme=="earth" else 0.72
			patient.guard_shove = 0.25 if theme=="reach" else 0.6
			if theme=="depths":
				patient.slow_t = 0
				patient.root_t = 0
		"thorn":
			patient.venom_t = 0
			patient.venom = 0
			patient.venom_acc = 0
			arena.heal(patient,4)
	a.mind.glow = 0.36
	a.mind.patient = patient.pos
	arena._ring(patient.pos,patient.radius+15,COLORS[theme])
	return true


## Use the standard marked slams so players see the actual danger and delay.
static func _heavy(a, arena, mark: Vector2, dir: Vector2, theme: String) -> void:
	var side := dir.orthogonal()
	match theme:
		"woodland":
			# Roots burst in a ring round where you stand, then where you stood.
			for i in 5:
				arena.slam(a,mark+Vector2.from_angle(i*TAU/5)*88,52,0.95,9,320)
			arena.slam(a,mark,60,1.5,12,420)
		"meadow":
			arena.slam(a,mark,91,0.96,13,385)
			a.guard_t = 0.85
			a.guard_taken = 0.4
			a.guard_shove = 0.3
		"lava":
			arena.slam(a,mark,73,0.78,10,340)
			arena.slam(a,mark,110,1.55,8,270)
		"earth":
			for i in 3:
				arena.slam(a,a.pos+dir*(60+95*i),59,0.68+i*0.24,10,400)
		"sky": arena.slam(a,a.pos+dir*88,142,1.12,8,795)
		"trap":
			for i in [-1,0,1]:
				arena.slam(a,mark+side*105*i,53,0.82+absf(i)*0.3,10,285)
		"depths":
			arena.slam(a,mark,127,0.94,6,-355)
			arena.slam(a,mark,62,1.54,11,380)
		"fen":
			for i in 4:
				arena.slam(a,mark+Vector2.from_angle(i*PI/2)*105,67,1.0,9,350)
			arena.slam(a,mark,68,1.75,11,420)
		"stampede":
			for i in 4:
				arena.slam(a,a.pos+dir*(75+87*i),55,0.7+i*0.15,10,565)
		"colony":
			for i in [-1,1]:
				arena.slam(a,mark+side*i*49,63,0.93,9,330)
		"thorn":
			for i in 3:
				arena.slam(a,mark+Vector2.from_angle(i*TAU/3)*65,71,0.92+i*0.26,8,240)


const Kit = preload("res://bosskit.gd")
const INK := Color("20172c")
const IVORY := Color("fff3ce")


static func draw(c: CanvasItem, a) -> void:
	var info: Dictionary = species[a.kind]
	var col: Color = COLORS[info.theme]
	if info.theme == "woodland":
		col = WOOD_COATS[info.role]
	var dark := col.darkened(0.47)
	var m: Dictionary = a.mind
	var role: int = info.role
	if m.has("aim"):
		if role == SHOOTER:
			c.draw_line(a.pos,a.pos+m.aim*145,Color(col,0.65),2.5)
		elif info.theme in ["stampede","trap"]:
			Kit.draw_path(c,a.pos,m.aim,174 if info.theme=="stampede" else 128,20)
		else:
			c.draw_arc(a.pos+m.aim*34,32,0,TAU,20,Color(col,0.8),2)
	if m.get("glow",0.0)>0:
		c.draw_line(a.pos,m.patient,Color(col,0.7),3)
		c.draw_circle(m.patient,12,Color(col,0.5))
	if load("res://bugs.gd").atlas != null:
		_models(c,a,info,col)
		return
	var pen := Kit.Pen.new(c,a,INK)
	var step: float = sin(a.anim*12)*a.move.length()*6
	var wide := 31 if role == HEAVY else 23
	var length := 26
	match info.theme:
		"sky","thorn": wide -= 6
		"earth","reach": wide += 5
		"lava","fen": length = 30
		"colony": length = 18
	if a.flies():
		pen.xf.origin.y -= 4+2*sin(a.anim*6)
		c.draw_circle(a.pos+Vector2(0,6),a.radius*0.85,Color(INK,0.33))
	for i in (4 if info.theme=="depths" else 3):
		var y := i*13-15
		pen.limbs([Vector2(10,y),Vector2(wide+5,y-6),Vector2(wide+13,y+5+step*(-1 if i==1 else 1))],5 if role==HEAVY else 3,dark)
	if a.flies():
		pen.pair(Vector2(28,8),Vector2(12,24),-0.85+0.2*sin(a.anim*34),col.lerp(Color.WHITE,0.55),2)
	pen.part(Vector2(0,8),Vector2(wide,length),0,dark)
	match role:
		HUNTER:
			pen.pair(Vector2(13,-26),Vector2(6,15),0.48,col)
			pen.pair(Vector2(9,8),Vector2(8,21),0.29,col)
		SHOOTER:
			pen.part(Vector2(0,-26),Vector2(8,18),0,dark)
			pen.part(Vector2(0,-40),Vector2(9,5),0,IVORY if m.has("aim") else col)
			pen.part(Vector2(0,13),Vector2(15,16),0,col)
		HELPER:
			pen.part(Vector2(0,11),Vector2(19,19),0,col)
			pen.pair(Vector2(23,9),Vector2(7,10),0.28,col.lightened(0.45),2)
		HEAVY:
			pen.pair(Vector2(15,7),Vector2(14,24),0.12,col)
			pen.pair(Vector2(24,-21),Vector2(7,20),-0.25,IVORY)
	# Family traits remain visible from above, even at the phone's zoom.
	match info.theme:
		"meadow":
			pen.pair(Vector2(17,25),Vector2(7,15),-0.8,Color("d3f973"),2)
			pen.pair(Vector2(21,-6),Vector2(7,16),0.54,Color("50a062"),2)
		"lava":
			for i in 3:
				pen.part(Vector2((i-1)*12,27),Vector2(4,10),0,Color("ffdd62"),2)
		"earth":
			pen.pair(Vector2(26,-7),Vector2(12,12),0.6,Color("c49b87"))
			for y in [8,21]:
				pen.part(Vector2(0,y),Vector2(wide-3,7),0,Color("b77850"),2)
		"sky":
			pen.pair(Vector2(12,27),Vector2(4,17),-0.35,IVORY,1)
			pen.pair(Vector2(29,-8),Vector2(8,21),1.19,Color("d8f8ff"),2)
		"trap": pen.limbs([Vector2(14,-17),Vector2(27,-24),Vector2(21,-29),Vector2(32,-36)],3,col)
		"depths":
			pen.pair(Vector2(12,29),Vector2(5,8),0.5,IVORY,2)
			pen.limbs([Vector2(15,-11),Vector2(34,-21),Vector2(38,-36)],4,col)
			pen.part(Vector2(0,12),Vector2(6,11),0,Color("ff76ad"),2)
		"reach": pen.pair(Vector2(28,-15),Vector2(10,14),-0.3,Color("ff9270"))
		"fen":
			pen.part(Vector2(0,19),Vector2(17,14),0,Color("e6ff82"),2)
			pen.limbs([Vector2(10,-17),Vector2(24,-35)],3,col)
			pen.pair(Vector2(24,-35),Vector2(7,7),0,Color("fff896"))
		"stampede":
			pen.pair(Vector2(19,-17),Vector2(8,18),-0.72,Color("ad5034"))
			pen.part(Vector2(0,-28),Vector2(6,18),0,IVORY)
		"colony":
			pen.limbs([Vector2(12,-16),Vector2(15,-34),Vector2(26,-39)],3,col)
			pen.part(Vector2(0,24),Vector2(17,14),0,Color("ac5027"))
			pen.part(Vector2(0,26),Vector2(12,3),0,col,0)
		"thorn":
			pen.part(Vector2(0,32),Vector2(6,15),0,Color("a9fc57"))
			pen.pair(Vector2(18,15),Vector2(4,10),0.55,INK,0)
	if role == HELPER:
		pen.part(Vector2(0,11),Vector2(5,13),0,INK,0)
		pen.part(Vector2(0,11),Vector2(13,5),0,INK,0)
	var head := 24 if role == HEAVY else 18
	pen.part(Vector2(0,-13),Vector2(head,14),0,dark)
	pen.pair(Vector2(11,-17),Vector2(5,6),0.22,IVORY,1.5)
	if info.theme == "depths":
		pen.pair(Vector2(4,-23),Vector2(3,3),0,IVORY,1)
	if m.has("aim") and role == SHOOTER:
		pen.part(Vector2(0,-37),Vector2(7,7),0,Color.WHITE,1)
	pen.done()


## The creature drawn from the 3D kit: the same layout, with the grey pieces tinted.
static func _models(c: CanvasItem, a, info: Dictionary, col: Color) -> void:
	var bugs = load("res://bugs.gd")
	var role: int = info.role
	var own: bool = info.theme == "woodland"  # models of their own, in their own colours
	var light := 1.8 if a.hurt_t > 0.0 else 1.0
	var lit := Color(light, light, light)
	var xf := Transform2D(a.look.angle() + PI / 2.0, Vector2.ONE * a.radius / 36.0, 0.0, a.pos)
	var mirror := Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO)
	var step: float = sin(a.anim * 12) * a.move.length() * 6
	var piece := func(key: String, at: Vector2, tone: Color, both: bool):
		bugs._stamp(c, key, xf.translated_local(at), tone * lit)
		if both:
			bugs._stamp(c, key, xf * mirror * Transform2D(0.0, at), tone * lit)
	if a.flies():
		xf.origin.y -= 4 + 2 * sin(a.anim * 6)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		c.draw_circle(a.pos + Vector2(0, 6), a.radius * 0.85, Color(INK, 0.33))
	if own:
		for i in 3:
			var y := i * 13 - 13 + step * (-1 if i % 2 == 1 else 1)
			piece.call(a.kind + "/leg", Vector2(5 if role == HEAVY else 0, y), Color.WHITE, true)
		piece.call(a.kind + "/top", Vector2.ZERO, Color.WHITE, false)
		if role == HEAVY:
			piece.call(a.kind + "/feeler", Vector2.ZERO, Color.WHITE, true)
		if a.mind.has("aim") and role == SHOOTER:
			c.draw_set_transform_matrix(xf)
			c.draw_circle(Vector2(0, -60), 7, Color.WHITE)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var legs := 4 if info.theme == "depths" else 3
	for i in legs:
		var y := i * (10 if legs == 4 else 13) - 13
		piece.call("kit/leg", Vector2(5 if role == HEAVY else 0, y + step * (-1 if i % 2 == 1 else 1)), col.darkened(0.2), true)
	if a.flies():
		piece.call("kit/wing", Vector2(0, 1.5 * sin(a.anim * 34)), col.lerp(Color.WHITE, 0.55), true)
	piece.call("kit/" + ["hunter", "shooter", "helper", "heavy"][role], Vector2.ZERO, col, false)
	match info.theme:
		"meadow":
			piece.call("trim/leaf_tail", Vector2.ZERO, Color.WHITE, true)
			piece.call("trim/leaf_side", Vector2.ZERO, Color.WHITE, true)
		"lava":
			for i in 3:
				piece.call("trim/ember", Vector2((i - 1) * 12, 0), Color.WHITE, false)
		"earth":
			piece.call("trim/rock", Vector2.ZERO, Color.WHITE, true)
			for y in [9, 22]:
				piece.call("trim/band", Vector2(0, y), Color.WHITE, false)
		"sky":
			piece.call("trim/tail_vane", Vector2.ZERO, Color.WHITE, true)
			piece.call("trim/side_vane", Vector2.ZERO, Color.WHITE, true)
		"trap": piece.call("trim/zigzag", Vector2.ZERO, Color.WHITE, true)
		"depths":
			piece.call("trim/spinneret", Vector2.ZERO, Color.WHITE, true)
			piece.call("trim/feeler", Vector2.ZERO, Color.WHITE, true)
		"reach": piece.call("trim/shell", Vector2.ZERO, Color.WHITE, true)
		"fen":
			piece.call("trim/glow", Vector2.ZERO, Color.WHITE, false)
			piece.call("trim/lantern", Vector2.ZERO, Color.WHITE, true)
		"stampede":
			piece.call("trim/spur", Vector2.ZERO, Color.WHITE, true)
			piece.call("trim/horn", Vector2.ZERO, Color.WHITE, false)
		"colony":
			piece.call("trim/elbow", Vector2.ZERO, Color.WHITE, true)
			piece.call("trim/gaster", Vector2.ZERO, Color.WHITE, false)
		"thorn": piece.call("trim/stinger", Vector2.ZERO, Color.WHITE, false)
	if a.mind.has("aim") and role == SHOOTER:
		c.draw_set_transform_matrix(xf)
		c.draw_circle(Vector2(0, -42), 7, Color.WHITE)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
