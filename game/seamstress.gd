extends RefCounted
const Kit = preload("res://bosskit.gd")
const THREAD := Color("e7dffc")
const GOLD := Color("ffcc79")
const RED := Color("ff527a")
const INK := Color("19172d")
const NODES := [Vector2(-362,-172),Vector2(344,152),Vector2(315,-214),Vector2(-338,205),Vector2(-38,-268),Vector2(56,259)]


static func begin(a,arena) -> void:
	a.mind = Kit.fresh("weave",1.1)
	a.mind.merge({"lines":[],"dolls":[],"hard":int(arena.adv.stage)==3,"index":0,"air":0.0,"bite":0.0,"ally":0.0,"alert":0.0})


static func struck(a,_arena) -> float:
	if a.mind.state=="rest":
		return Kit.OPEN
	if a.mind.state in ["strings","pull","drop"]:
		return 0.22
	return 1.0


static func finish(a,arena) -> void:
	Kit.quiet(a,arena)
	a.mind.lines.clear()
	a.mind.dolls.clear()


static func within(at:Vector2,p:Vector2,r:float,dir:Vector2,half:float,pad:float) -> bool:
	var v := p-at
	return v.length()<=r+pad and (v.length()<=pad or dir==Vector2.ZERO or absf(dir.angle_to(v))<=half+asin(pad/v.length()))


static func collapse(a,arena) -> void:
	a.mind.air=0.0
	Kit.go(a,"rest",4.5)
	arena._ring(a.pos,112,GOLD)
	Game.sfx("boom",a.pos)
	Kit.tell(arena,"The silk gives way! Strike now!",2.0)


static func cut(arena,at:Vector2,r:float,dir:Vector2,half:float) -> bool:
	var a=arena.boss_ref
	if a==null or not a.alive:
		return false
	var m:Dictionary=a.mind
	for d in m.dolls.duplicate():
		var p := Geometry2D.get_closest_point_to_segment(at,d.p,d.p+Vector2(0,-145))
		if within(at,p,r,dir,half,22) or within(at,d.p,r,dir,half,30):
			m.dolls.erase(d)
			arena._ring(p,31,GOLD)
			m.ally=2.2
			m.friend=d.p
			arena.say(d.p,"Free!",GOLD)
			if m.dolls.is_empty() and m.state in ["strings","drop"]:
				collapse(a,arena)
			return true
	for line in m.lines.duplicate():
		var p := Geometry2D.get_closest_point_to_segment(at,line.a,line.b)
		if within(at,p,r,dir,half,12) or within(at,line.a,r,dir,half,23):
			m.lines.erase(line)
			Game.sfx("hit",p)
			arena._ring(p,24,THREAD)
			if m.lines.is_empty() and m.state=="pull":
				collapse(a,arena)
			return true
	return false


static func puppets(a,arena) -> void:
	var m:Dictionary=a.mind
	m.dolls.clear()
	for i in (3 if m.hard else 2):
		m.dolls.append({"p":a.pos+Vector2.from_angle(i*2.45+0.5)*208,"wait":1.35+0.44*i})
	Kit.go(a,"strings",3.2)
	Kit.tell(arena,"Cut the strings to bring her down!")


static func unravel(a,arena) -> void:
	var m:Dictionary=a.mind
	m.dolls.clear()
	m.air=0
	for line in m.lines:
		line.b=a.pos
	for i in [-1,1]:
		m.lines.append({"a":Vector2(i*158,256),"b":a.pos})
	Kit.go(a,"pull",1.2)
	Kit.tell(arena,"The web tightens! Cut the anchor threads.")


static func think(a,arena,dt:float,t) -> void:
	if t==null:
		return
	var m:Dictionary=a.mind
	a.move=Vector2.ZERO
	a.knock=Vector2.ZERO
	a.facing=a.pos.direction_to(t.pos)
	m.t-=dt
	m.bite-=dt
	m.alert-=dt
	var next := Kit.new_stage(a,arena,t)
	if next==2:
		puppets(a,arena)
	elif next==3:
		unravel(a,arena)
	if m.ally>0:
		m.ally-=dt
		m.friend=m.friend.move_toward(a.pos,dt*290)
		if m.friend.distance_to(a.pos)<45:
			m.ally=0
			arena.dot(a,9,GOLD)
			if not a.alive:
				return
	for o in arena.party():
		if not o.alive:
			continue
		for line in m.lines:
			if o.pos.distance_to(Geometry2D.get_closest_point_to_segment(o.pos,line.a,line.b))<20:
				o.slow_t=maxf(o.slow_t,0.25)
				if m.state=="weave" and m.alert<=0:
					m.mark=o.pos
					m.alert=2.0
					Kit.go(a,"warn",0.73)
		if m.state=="pull" and m.t<=0:
			o.pos=o.pos.move_toward(a.pos,dt*minf(144,50+18*m.lines.size()))
			if o.pos.distance_to(a.pos)<84 and m.bite<=0:
				arena.hit(o,16,a.pos.direction_to(o.pos)*380,a)
				m.bite=1.35
	for d in m.dolls:
		d.wait-=dt
		d.p=d.p.move_toward(t.pos,dt*(112 if m.hard else 88))
		if d.wait<=0 and d.p.distance_to(t.pos)<52:
			arena.hit(t,8,d.p.direction_to(t.pos)*120,a)
			d.wait=1.3 if m.hard else 1.65
	match m.state:
		"weave":
			var goal:Vector2=NODES[m.index%NODES.size()]
			var before:Vector2=a.pos
			if not m.has("start"):
				m.start=before
			a.pos=before.move_toward(goal,dt*236)
			if a.pos==goal:
				m.lines.append({"a":goal,"b":m.start})
				m.erase("start")
				if m.lines.size()>(7 if m.hard else 4):
					m.lines.pop_front()
				m.index+=1
				m.mark=t.pos
				Kit.go(a,"warn",0.78)
		"warn":
			if m.t<=0:
				Kit.go(a,"leap",0.95)
		"leap":
			a.pos=a.pos.move_toward(m.mark,dt*920)
			if a.pos==m.mark or m.t<=0:
				var caught:=false
				for o in arena.party():
					if o.alive and o.pos.distance_to(a.pos)<77 and o.dodge_t<=0:
						arena.hit(o,15,a.facing*270,a)
						caught=true
				m.erase("start")
				Kit.go(a,"rest",0.6 if caught else 1.9)
		"strings":
			m.air=move_toward(m.air,74,dt*114)
			if m.t<=0:
				m.mark=t.pos
				Kit.go(a,"drop",0.88)
		"drop":
			if m.t<=0:
				m.air=0.0
				a.pos=m.mark
				if a.pos.distance_to(t.pos)<87 and t.dodge_t<=0:
					t.root_t=maxf(t.root_t,0.8)
					arena.hit(t,12,Vector2.ZERO,a)
				Kit.go(a,"strings",3.8)
		"rest":
			if m.t<=0:
				if m.stage==1:
					Kit.go(a,"weave",1)
				elif m.stage==2:
					puppets(a,arena)
				else:
					unravel(a,arena)


static func dodge(me,a,_arena) -> Vector2:
	if a.mind.state in ["warn","drop"] and me.pos.distance_to(a.mind.mark)<130:
		return a.facing.orthogonal()*3
	if a.mind.state=="pull":
		return a.pos.direction_to(me.pos)*1.2
	return Vector2.ZERO


static func draw_warning(c:CanvasItem,a) -> void:
	var m:Dictionary=a.mind
	for line in m.lines:
		var hue:Color=RED if m.state=="pull" else THREAD
		c.draw_line(line.a,line.b,Color(hue,0.28),10,true)
		c.draw_line(line.a,line.b,hue,2,true)
		c.draw_circle(line.a,15,INK)
		c.draw_arc(line.a,13,0,TAU,8,GOLD,4,true)
		if m.state=="pull":
			c.draw_circle(line.a.lerp(line.b,fposmod(a.anim*1.5,1)),6,GOLD)
	if m.state=="weave" and m.has("start"):
		c.draw_line(m.start,a.pos,THREAD,2,true)
	if m.state in ["warn","drop"]:
		c.draw_circle(m.mark,85,Color(RED,0.24))
		c.draw_arc(m.mark,85,0,TAU,44,RED,4,true)
		c.draw_line(a.pos,m.mark,RED,2,true)
	if m.ally>0:
		beetle(c,m.friend,GOLD)
	for d in m.dolls:
		for s in [-1,1]:
			c.draw_line(d.p+Vector2(16*s,-8),d.p+Vector2(0,-145),THREAD,2,true)
		c.draw_circle(d.p+Vector2(0,-145),7,GOLD)
		beetle(c,d.p,RED)
	if m.state=="rest":
		Kit.stars(c,a)


static func beetle(c,p:Vector2,col:Color) -> void:
	for i in 3:
		c.draw_line(p+Vector2(-27,i*10-9),p+Vector2(27,i*10-9),INK,5,true)
	c.draw_circle(p+Vector2(0,-16),13,INK)
	c.draw_circle(p,20,INK)
	c.draw_circle(p,16,col)
	c.draw_line(p+Vector2(0,-16),p+Vector2(0,16),INK,3)
	for s in [-1,1]:
		c.draw_circle(p+Vector2(s*6,-21),3,THREAD)


static func draw(c:CanvasItem,a) -> void:
	var pen=Kit.Pen.new(c,a,INK)
	var large:bool=a.kind=="seamstress"
	var bugs = load("res://bugs.gd")
	if not large and bugs.atlas != null:
		bugs._stamp(c, "trapdoor/top", pen.xf, Color(1.8, 1.8, 1.8) if pen.flash else Color.WHITE)
		pen.done()
		return
	var shell:=Color("805598") if large else Color("855f57")
	if large and Kit.has_art():
		var light: Color = Kit.lit(pen.flash)
		for side in [1.0, -1.0]:
			for j in 4:
				Kit.art(c, "boss_seamstress/leg%d" % j, pen.xf.translated_local(Vector2(side * sin(a.anim*5+j) * 3.0, 0)), light, side)
		Kit.art(c, "boss_seamstress/abdomen", pen.xf, light)
		Kit.art(c, "boss_seamstress/thorax", pen.xf, light)
		for side in [1.0, -1.0]:
			Kit.art(c, "boss_seamstress/fang", pen.xf, light, side)
		Kit.art(c, "boss_seamstress/head", pen.xf, light)
		pen.done()
		return
	for j in 4:
		var f:=sin(a.anim*5+j)*4
		var y:=j*13.0-19
		pen.limbs([Vector2(9,y*0.58),Vector2(36+f,y*1.6),Vector2(63+f,y*2.6),Vector2(56+f,y*3.45)],6,shell)
		pen.pair(Vector2(36+f,y*1.6),Vector2(4,4),0,GOLD,1)
	pen.part(Vector2(0,16),Vector2(25,28),0,shell)
	pen.part(Vector2(0,16),Vector2(17,22),0,INK,0)
	for i in 3:
		pen.pair(Vector2(6,8+i*9),Vector2(8,3),-0.55,GOLD if large else THREAD,0)
	pen.part(Vector2(0,-13),Vector2(21,17),0,shell)
	pen.pair(Vector2(9,-30),Vector2(4,10),0.32,THREAD,2)
	pen.pair(Vector2(7,-17),Vector2(6,6),0,RED,2)
	pen.pair(Vector2(16,-11),Vector2(3,3),0,GOLD,1)
	pen.pair(Vector2(6,-19),Vector2(2,2),0,Color.WHITE,0)
	pen.done()
