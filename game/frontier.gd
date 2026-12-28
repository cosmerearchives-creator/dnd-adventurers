extends RefCounted
## Both native hunters and den bosses use the same silhouettes and attack cues.
const Kit = preload("res://bosskit.gd")
const KINDS := {"tumbler":0,"ironhorn":0,"marshal":1,"regent":1,"needlewing":2,"widowqueen":2}
const PALETTE := [Color("ffab59"),Color("ffd952"),Color("da92ff")]
const INK := Color("21162c")


static func begin(a, arena) -> void:
	a.mind = Kit.fresh("pursue", 1.1)
	a.mind.merge({"hard":arena.adv.stage == 3, "round":0, "left":0, "pools":[], "pulse":0.0})


static func struck(a, _arena) -> float:
	if a.mind.state == "rest":
		return Kit.OPEN
	return 0.55 if a.kind == "ironhorn" and a.rush_t > 0 else 1.0


static func finish(a, arena) -> void:
	Kit.quiet(a, arena)
	a.mind.pools.clear()
	if a.kind == "regent":
		for ant in arena.actors:
			if ant.bred:
				ant.alive = false
		arena.shots = arena.shots.filter(func(p): return p.from == null or not p.from.bred)
	a.rush_t = 0


static func rush(a, arena, dir:Vector2, big:bool) -> void:
	var damage := 18 if big else 9
	arena._dash(a, {"dist":720.0 if big else 350.0, "steady":true, "side":true,
		"ram":{"lo":damage, "hi":damage+2, "kb":650 if big else 345}}, dir)


static func hunt(a, arena, dt:float, t) -> void:
	if t == null or a.rush_t > 0:
		return
	var k:int = KINDS[a.kind]
	var dist:float = a.pos.distance_to(t.pos)
	a.attack_t -= dt
	if a.mind.has("aim"):
		if a.attack_t <= 0:
			rush(a,arena,a.mind.aim,false)
			a.mind.clear()
			a.attack_t = 3.2
		return
	a.facing = a.pos.direction_to(t.pos)
	var ideal:float = [82,210,280][k]
	var dir:Vector2 = a.facing if dist > ideal else a.facing.orthogonal()
	if k == 2 and dist < 180:
		dir = -a.facing
	a.move = arena.map.steer(a,dir,t)
	if a.attack_t > 0 or dist > (315 if k == 0 else 485):
		return
	match k:
		0:
			a.mind.aim = a.facing
			a.attack_t = 0.65
		1:
			Kit.fan(a,arena,a.facing,3,0.73,305,4,PALETTE[k])
			a.attack_t = 2.6
		2:
			arena.spit(a,a.facing,395,4,95)
			arena.shots[-1].venom = 1
			arena.shots[-1].color = PALETTE[k]
			a.attack_t = 2.9


static func think(a, arena, dt:float, t) -> void:
	if t == null:
		return
	var m:Dictionary = a.mind
	var k:int = KINDS[a.kind]
	m.t -= dt
	a.move = Vector2.ZERO
	m.pulse -= dt
	for pool in m.pools.duplicate():
		pool.life -= dt
		if pool.life <= 0:
			m.pools.erase(pool)
		elif m.pulse <= 0:
			for o in arena.party():
				if o.alive and o.reborn_t <= 0 and not o.under and o.pos.distance_to(pool.p) < 85:
					arena.envenom(o,1,a)
	if m.pulse <= 0:
		m.pulse = 0.8
	if a.rush_t > 0:
		return
	if Kit.new_stage(a,arena,t) > 0:
		Kit.tell(arena,["Dodge the horns. Strike while he rests!","Slip between the ranks!","Keep moving. The blooms leave venom!"][k])
		Kit.go(a,"pursue",0.6)
	match m.state:
		"pursue","chain":
			a.facing = a.pos.direction_to(t.pos)
			if m.t > 0:
				if a.pos.distance_to(t.pos) > 280:
					a.move = a.facing
				return
			if m.state == "pursue":
				m.left = m.stage + int(m.hard)
				m.round += 1
				if k == 1:
					for side in [-1,1]:
						if arena.actors.filter(func(o): return o.alive and o.bred).size() >= m.stage:
							break
						var ant = arena._make_foe("marshal")
						arena._place_sleeper(ant,arena.map.safe_spot(a.pos+Vector2(side*145,95)),500)
						ant.awake = true
						ant.bred = true
			m.dir = a.facing
			m.mark = t.pos
			Kit.go(a,"tell",0.86 if k != 1 else 0.53)
		"tell":
			if m.t > 0:
				return
			m.left -= 1
			match k:
				0:
					rush(a,arena,m.dir,true)
				1:
					# Each parallel rank has a different missing file.
					for i in range(-4,5):
						if i == (m.round+m.left)%5-2:
							continue
						arena.spit(a,m.dir,325,7,155)
						arena.shots[-1].pos += m.dir.orthogonal()*i*75
						arena.shots[-1].color = PALETTE[k]
					if m.stage >= 2:
						Kit.fan(a,arena,-m.dir,7,PI,245,5,PALETTE[k])
				2:
					m.pools.append({"p":m.mark,"life":5.2})
					for o in arena.party():
						if o.alive and o.pos.distance_to(m.mark) < 85:
							arena.hit(o,10+o.venom*2,m.mark.direction_to(o.pos)*210,a)
					Kit.fan(a,arena,m.dir,2+m.stage,1.6,300,6,PALETTE[k])
			if m.left > 0:
				Kit.go(a,"chain",0.32)
			else:
				Kit.go(a,"rest",2.25)
		"rest":
			if m.t <= 0:
				if k == 0 and m.stage > 1:
					Kit.fan(a,arena,m.dir,14,TAU,250,6,PALETTE[k])
				Kit.go(a,"pursue",1.15)


static func dodge(me,a,_arena) -> Vector2:
	var m:Dictionary = a.mind
	for pool in m.pools:
		if me.pos.distance_to(pool.p) < 110:
			return pool.p.direction_to(me.pos)*3
	if m.state == "tell":
		if a.kind == "widowqueen":
			return (m.mark.direction_to(me.pos) if me.pos != m.mark else m.dir.orthogonal())*3
		return Kit.sidestep(me,a,m.dir,90 if a.kind == "ironhorn" else 340)
	return Vector2.ZERO


static func draw_warning(c:CanvasItem,a) -> void:
	var m:Dictionary = a.mind
	for pool in m.pools:
		c.draw_circle(pool.p,85,Color(PALETTE[2],0.38))
		for i in 6:
			c.draw_arc(pool.p+Vector2.from_angle(i*2.4)*51,8+4*sin(pool.life*4+i),0,TAU,16,PALETTE[2],2)
	if m.state != "tell":
		return
	match a.kind:
		"ironhorn":
			Kit.draw_path(c,a.pos,m.dir,720,65)
		"regent":
			for i in range(-4,5):
				if i != (m.round+m.left-1)%5-2:
					var p:Vector2 = a.pos+m.dir.orthogonal()*75*i
					c.draw_line(p,p+m.dir*720,Color(PALETTE[1],0.36),18)
		"widowqueen":
			c.draw_circle(m.mark,85*(1-m.t/0.86),Color(PALETTE[2],0.45))
			c.draw_arc(m.mark,85,0,TAU,48,Color.WHITE,3)


static func draw(c:CanvasItem,a) -> void:
	var k:int = KINDS[a.kind]
	var col:Color = PALETTE[k]
	if a.mind.has("aim"):
		Kit.draw_path(c,a.pos,a.mind.aim,350,28)
	var pen = Kit.Pen.new(c,a,INK)
	var bugs = load("res://bugs.gd")
	if bugs.atlas != null and not a.boss():
		var light: Color = Color(1.8, 1.8, 1.8) if pen.flash else Color.WHITE
		if k == 2:  # its wings blur as it hovers
			var flutter: float = 0.16 * sin(a.anim * 40.0)
			for s in [1.0, -1.0]:
				bugs._stamp(c, "needlewing/wing", pen.xf * Transform2D(Vector2(s, 0), Vector2(0, 1), Vector2.ZERO) * Transform2D(flutter, Vector2.ZERO), light)
		bugs._stamp(c, a.kind + "/top", pen.xf, light)
		pen.done()
		if a.mind.get("state","") == "rest" and a.rush_t <= 0:
			Kit.stars(c,a)
		return
	if Kit.has_art():
		_models(c, a, pen)
		return
	for i in 3:
		var y := i*14-12
		pen.limbs([Vector2(12,y),Vector2(31,y-5),Vector2(39,y+7+sin(a.anim*9+i*3)*4)],4,col.darkened(0.4))
	if k == 2:
		pen.part(Vector2(0,33),Vector2(4,19),0,INK)
		pen.pair(Vector2(31,3),Vector2(13,30),-0.9+0.16*sin(a.anim*40),Color("a4f8ee"))
	pen.part(Vector2(0,13),Vector2(26 if k==0 else 18,24),0,col.darkened(0.48))
	if k == 0:
		pen.pair(Vector2(13,10),Vector2(12,23),0.12,col)
		pen.part(Vector2(0,-36),Vector2(7,26),0,Color("ffe3aa"))
	elif k == 1:
		pen.limbs([Vector2(8,-24),Vector2(14,-42),Vector2(27,-46)],3,col)
		pen.pair(Vector2(8,17),Vector2(4,7),0.4,col)
	else:
		for y in [12,24]:
			pen.part(Vector2(0,y),Vector2(16,4),0,col,1)
	pen.part(Vector2(0,-14),Vector2(23,16),0,col)
	pen.pair(Vector2(13,-20),Vector2(5,7),0.35,Color("fff7d3"))
	if a.boss():
		pen.pair(Vector2(17,-32),Vector2(5,15),0.43,Color("ffdc65"))
		pen.part(Vector2(0,-17),Vector2(5,8),0,Color("db304a"))
	pen.done()
	if a.mind.get("state","") == "rest" and a.rush_t <= 0:
		Kit.stars(c,a)


## The three court bosses, each from its own models.
static func _models(c: CanvasItem, a, pen) -> void:
	var light: Color = Kit.lit(pen.flash)
	var key: String = "boss_" + a.kind + "/"
	for side in [1.0, -1.0]:
		for i in 3:
			Kit.art(c, key + "leg%d" % i, pen.xf.translated_local(Vector2(0, sin(a.anim * 9 + i * 3) * 2.5)), light, side)
	if a.kind == "widowqueen":
		var flutter: float = 0.16 * sin(a.anim * 40.0)
		for side in [1.0, -1.0]:
			var mirror := Transform2D(Vector2(side, 0), Vector2(0, 1), Vector2.ZERO)
			Kit.art(c, key + "wing", pen.xf * mirror * Kit.swing(Vector2(12, -10), flutter), light)
	if a.kind == "ironhorn":
		for part in ["cases", "thorax", "head", "horn"]:
			Kit.art(c, key + part, pen.xf, light)
	else:
		Kit.art(c, key + "abdomen", pen.xf, light)
		if a.kind == "regent":
			for side in [1.0, -1.0]:
				Kit.art(c, key + "antenna", pen.xf, light, side)
		Kit.art(c, key + "thorax", pen.xf, light)
		Kit.art(c, key + "head", pen.xf, light)
	pen.done()
	if a.mind.get("state","") == "rest" and a.rush_t <= 0:
		Kit.stars(c,a)

