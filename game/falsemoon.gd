extends RefCounted
const Kit=preload("res://bosskit.gd")
const INK:=Color("0f1128")
const MOON:=Color("fcf6c2")
const SKY:=Color("92f6ff")
const ROSE:=Color("ff7b9c")
const MIST:=Color("a695ff")


static func begin(a,arena) -> void:
	a.mind=Kit.fresh("still",0.0)
	a.mind.merge({"hard":int(arena.adv.stage)==3,"fires":[],"moons":[],"lit":true,"hurt":0.0,"origin":a.pos,"cycles":0,"age":0.0,"flash":0.0})


static func struck(a,_arena) -> float:
	var m:Dictionary=a.mind
	if m.state=="rest":
		return Kit.OPEN
	if m.stage==3:
		return 1.0/(1+0.46*m.moons.size())
	return 1.0


static func finish(a,arena) -> void:
	Kit.quiet(a,arena)
	a.mind.moons.clear()
	a.mind.fires.clear()


static func sheltered(map,p:Vector2,origin:Vector2) -> bool:
	for f in map.features:
		if f.has("cap") and (p-f.p).dot(f.p-origin)>0 and Geometry2D.get_closest_point_to_segment(f.p,origin,p).distance_to(f.p)<f.r+7:
			return true
	return false


static func shatter(arena,p:Vector2,r:float,dir:Vector2,half:float) -> bool:
	var a=arena.boss_ref
	if a==null or not a.alive:
		return false
	for orb in a.mind.moons:
		var center:Vector2=orb.p.lerp(a.pos,clampf(1-a.mind.t/3.4,0,1)) if a.mind.state=="gather" else orb.p
		var v:Vector2=center-p
		if v.length()<r+28 and (v.length()<28 or dir==Vector2.ZERO or absf(dir.angle_to(v))<half+0.25):
			a.mind.moons.erase(orb)
			arena._ring(center,47,SKY)
			Game.sfx("pick",center)
			return true
	return false


static func scatter(a,arena) -> void:
	var m:Dictionary=a.mind
	m.lit=true
	m.fires.clear()
	m.moons.clear()
	a.pos=Vector2.ZERO
	for i in (8 if m.hard else 6):
		var p:=Vector2.from_angle(TAU*i/(8 if m.hard else 6)+(0.39 if m.hard else 0.0))*Vector2(470,309)
		m.moons.append({"p":p,"wait":1.2+i*0.49})
	Kit.go(a,"shards",8.0)
	Kit.tell(arena,"Break the little moons to weaken her!")


static func swarm(i:int,t:float) -> Vector2:
	return Vector2.from_angle(i*TAU/5+t*0.54)*Vector2(267,175)


static func think(a,arena,dt:float,t) -> void:
	if t==null:
		return
	var m:Dictionary=a.mind
	m.age+=dt
	m.t-=dt
	m.hurt-=dt
	m.flash=maxf(m.flash-dt,0)
	a.move=Vector2.ZERO
	a.knock=Vector2.ZERO
	a.facing=a.pos.direction_to(t.pos)
	var phase:=Kit.new_stage(a,arena,t)
	if phase==2:
		m.fires.clear()
		Kit.go(a,"eclipse",2.0)
		Kit.tell(arena,"Watch the fireflies for her silhouette.")
	elif phase==3:
		scatter(a,arena)
	for fire in m.fires.duplicate():
		fire.t-=dt
		if fire.t<=0:
			m.fires.erase(fire)
		elif m.hurt<=0:
			for o in arena.party():
				if o.alive and o.pos.distance_to(fire.p)<49:
					arena.hit(o,6,Vector2.ZERO,a)
					m.hurt=0.62
	match m.state:
		"still":
			if a.pos.distance_to(t.pos)<382 or a.hp<a.max_hp:
				Kit.go(a,"watch",1.2)
		"watch":
			if m.t<=0:
				m.dir=a.facing.rotated(-0.83)
				Kit.go(a,"tell",1.0)
		"tell":
			if m.t<=0:
				m.last=0.0
				Kit.go(a,"beam",2.7)
		"beam":
			m.dir=m.dir.rotated(dt*0.62)
			m.last-=dt
			if m.last<=0:
				m.last=0.24
				m.fires.append({"p":a.pos+m.dir*(214+sin(m.age*2)*87),"t":3.2})
			for o in arena.party():
				var v:Vector2=o.pos-a.pos
				if o.alive and v.dot(m.dir)>0 and absf(v.cross(m.dir))<33 and m.hurt<=0 and not sheltered(arena.map,o.pos,a.pos):
					arena.hit(o,11,m.dir*160,a)
					m.hurt=0.55
			if m.t<=0:
				Kit.go(a,"watch",1.5)
		"eclipse":
			var goal:=swarm(m.cycles%5,m.age)
			a.pos=a.pos.move_toward(goal,dt*212)
			m.lit=false
			for i in 5:
				if swarm(i,m.age).distance_to(a.pos)<106:
					m.lit=true
			if m.t<=0:
				m.mark=t.pos
				m.lit=true
				Kit.go(a,"pounce",0.65 if m.hard else 0.9)
		"pounce":
			if m.t<=0:
				Kit.go(a,"dive",0.9)
		"dive":
			a.pos=a.pos.move_toward(m.mark,dt*823)
			if a.pos==m.mark or m.t<=0:
				for o in arena.party():
					if o.alive and o.pos.distance_to(a.pos)<84 and o.dodge_t<=0:
						arena.hit(o,16,a.facing*230,a)
				m.cycles+=2
				Kit.go(a,"eclipse",2.2)
		"shards":
			for orb in m.moons:
				orb.wait-=dt
				if orb.wait<=0:
					var dir:Vector2=orb.p.direction_to(t.pos)
					arena.spit(a,dir,271,7,147)
					arena.shots[-1].pos=orb.p
					arena.shots[-1].color=MOON
					orb.wait=3.0 if m.hard else 3.8
			if m.t<=0 or m.moons.is_empty():
				Kit.tell(arena,"Flash coming! Hide behind a mushroom.",3.0)
				Kit.go(a,"gather",3.4)
		"gather":
			if m.t<=0:
				for o in arena.party():
					if o.alive and not sheltered(arena.map,o.pos,a.pos):
						arena.hit(o,14+3*m.moons.size(),a.pos.direction_to(o.pos)*365,a)
				m.moons.clear()
				m.flash=0.38
				arena._ring(a.pos,640,MOON)
				Game.sfx("boom",a.pos)
				Kit.go(a,"rest",5.0)
		"rest":
			if m.t<=0:
				scatter(a,arena)


static func dodge(me,a,arena) -> Vector2:
	var m:Dictionary=a.mind
	if m.state=="gather":
		if sheltered(arena.map,me.pos,a.pos):
			return Vector2.ZERO
		var f:Vector2=Vector2(248 if me.pos.x>0 else -248,162 if me.pos.y>0 else -162)
		var dest:=f*1.46
		return arena.map.steer(me,me.pos.direction_to(dest),{"pos":dest})*4
	if m.state in ["beam","tell"]:
		return Kit.sidestep(me,a,m.dir,76)
	if m.state=="pounce":
		return a.facing.orthogonal()*3
	return Vector2.ZERO


static func glow(c,p:Vector2,col:Color,r:float) -> void:
	for j in [3.0,1.85,1.35]:
		c.draw_circle(p,r*j,Color(col,0.09))
	c.draw_circle(p,r,col)
	c.draw_circle(p,r*0.71,Color.WHITE)


static func draw_warning(c:CanvasItem,a) -> void:
	var m:Dictionary=a.mind
	for fire in m.fires:
		c.draw_circle(fire.p,47,Color(ROSE,0.28))
		c.draw_arc(fire.p,45,0,TAU,34,ROSE,3,true)
	if m.state in ["tell","beam"]:
		var end:Vector2=a.pos+m.dir*1620
		c.draw_line(a.pos,end,Color(MOON,0.18),64,true)
		if m.state=="tell":
			c.draw_dashed_line(a.pos,end,MOON,4,15)
		else:
			c.draw_line(a.pos,end,MOON,22,true)
			c.draw_line(a.pos,end,Color.WHITE,8,true)
	if m.stage==2:
		for i in 5:
			var p:=swarm(i,m.age)
			for j in 29:
				glow(c,p+Vector2.from_angle(j*2.4+m.age)*sqrt(j)*14,MOON,2.4)
	if m.state in ["pounce","dive"]:
		c.draw_line(a.pos,m.mark,ROSE,4,true)
		c.draw_arc(m.mark,84,0,TAU,42,ROSE,4,true)
	var pull:=clampf(1-m.t/3.4,0,1) if m.state=="gather" else 0.0
	for orb in m.moons:
		var p:Vector2=orb.p.lerp(a.pos,pull)
		glow(c,p,MOON,24)
		c.draw_circle(p+Vector2(7,-4),17,Color("7865c0"))
		if pull>0:
			c.draw_line(p,a.pos,Color(SKY,0.65),3,true)
		elif orb.wait<0.6:
			c.draw_arc(p,33,0,TAU,24,ROSE,3,true)
	for i in (175 if m.stage==3 else 0):
		var d:=Vector2.from_angle(i*2.4+m.age*0.24)
		c.draw_line(a.pos+d*(82+i%71)*(1-pull),a.pos+d*(86+i%71)*(1-pull),MIST,2,true)
	if m.state=="gather":
		for x in [-1,1]:
			for y in [-1,1]:
				var f:=Vector2(248*x,162*y)
				var side:=f.orthogonal().normalized()*51
				c.draw_colored_polygon(PackedVector2Array([f+side,f-side,(f-side)*3,(f+side)*3]),Color(SKY,0.29))
		glow(c,a.pos,MOON,33+pull*86)
	if m.flash>0:
		c.draw_circle(a.pos,1200,Color(MOON,m.flash))
	if m.state=="rest":
		Kit.stars(c,a)


static func draw(c:CanvasItem,a) -> void:
	var m:Dictionary=a.mind
	if m.is_empty():
		return
	var p:Vector2=a.pos
	if m.state=="still":
		glow(c,p,MOON,75)
		for j in 13:
			var q:=p+Vector2(8*sin(j+m.age),93+j*10)
			var v:=Vector2((13-j)*5,0)
			c.draw_line(q-v,q+v,Color(MOON,0.57-j*0.035),5,true)
		return
	if not m.lit:
		return
	var dim:bool=m.stage==2
	var pen=Kit.Pen.new(c,a,INK)
	var silk:=Color("31446d") if dim else Color("b5abff")
	var trim:=SKY if dim else MOON
	var flap:=0.86+0.13*sin(m.age*6)
	if Kit.has_art():
		# Dimmed to a night blue in the second stage.
		var light: Color = Kit.lit(pen.flash) * (Color(0.45, 0.55, 0.8) if dim else Color.WHITE)
		for side in [1.0, -1.0]:
			# The wings narrow and spread as they beat.
			var beat := Transform2D(Vector2(side * (flap + 0.1), 0), Vector2(0, 1), Vector2.ZERO)
			Kit.art(c, "boss_falsemoon/hindwing", pen.xf * beat, light)
			Kit.art(c, "boss_falsemoon/forewing", pen.xf * beat, light)
			Kit.art(c, "boss_falsemoon/antenna", pen.xf, light, side)
		Kit.art(c, "boss_falsemoon/body", pen.xf, light)
		Kit.art(c, "boss_falsemoon/head", pen.xf, light)
		pen.done()
		return
	pen.pair(Vector2(35,24),Vector2(24*flap,46),-0.57,silk,4)
	pen.pair(Vector2(42*flap,-14),Vector2(29*flap,55),1.1,silk,4)
	pen.pair(Vector2(40*flap,-16),Vector2(22*flap,43),1.1,Color("584f97") if not dim else INK,1)
	pen.pair(Vector2(58*flap,-21),Vector2(14,14),0,trim,2)
	pen.pair(Vector2(63*flap,-24),Vector2(11,11),0,INK,0)
	for i in 5:
		pen.pair(Vector2(24+i*5,13+i*8),Vector2(3,5),-0.4,trim,0)
	pen.limbs([Vector2(5,-14),Vector2(14,-41),Vector2(28,-52)],3,trim)
	pen.part(Vector2(0,7),Vector2(11,34),0,Color("8a76be"))
	pen.part(Vector2(0,-15),Vector2(17,16),0,trim)
	pen.pair(Vector2(8,-18),Vector2(5,7),0,INK,0)
	pen.pair(Vector2(8,-20),Vector2(2,2),0,Color.WHITE,0)
	pen.done()
