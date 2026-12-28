extends RefCounted
const Kit=preload("res://bosskit.gd")
const INK:=Color("302335")
const RED:=Color("e65039")
const LIGHT:=Color("ff9362")
const FOAM:=Color("e3fffa")
const GOLD:=Color("ffcf58")


static func begin(a,arena) -> void:
	a.mind=Kit.fresh("sleep",0)
	a.mind.merge({"wet":false,"rise":0.0,"hard":int(arena.adv.stage)==3,"count":0,"wave":0.0,"open":false})


static func struck(a,_arena) -> float:
	match a.mind.state:
		"sleep","rise": return 0.0
		"rest": return Kit.OPEN
	return 0.48


static func finish(a,arena) -> void:
	Kit.quiet(a,arena)
	a.mind.wave=0.0


static func think(a,arena,dt:float,target) -> void:
	if target==null:
		return
	var m:Dictionary=a.mind
	m.t-=dt
	a.move=Vector2.ZERO
	a.knock=Vector2.ZERO
	var dir:Vector2=a.pos.direction_to(target.pos)
	var wet:bool=arena.map.coast.state.level>0.5
	if m.state=="sleep":
		if a.pos.distance_to(target.pos)<248:
			Kit.go(a,"rise",1.65)
			Kit.tell(arena,"The island is moving!",1.8)
			arena.shake=14
			Game.sfx("boom",a.pos)
		return
	if m.state=="rise":
		m.rise=clampf(1-m.t/1.65,0,1)
		if m.t<=0:
			Kit.go(a,"hunt",1.25)
		return
	var phase:=Kit.new_stage(a,arena,target)
	if phase>0:
		arena._ambush({"hermit":phase-1},a.pos,169)
		Kit.tell(arena,"Hermits tumble from her shell!",2.0)
	var speed:float=1+0.16*(m.stage-1)+(0.12 if m.hard else 0.0)
	match m.state:
		"hunt":
			m.wet=wet
			a.facing=dir
			if a.pos.distance_to(target.pos)>204:
				a.move=dir*speed
			if m.t<=0:
				m.dir=dir
				m.mark=target.pos
				m.count+=1
				Kit.go(a,"surge" if wet else "windup",1.25/speed)
		"surge":
			if m.t<=0:
				Kit.fan(a,arena,m.dir,5+2*(m.stage-1),1.58,295,9,FOAM)
				m.wave=93.0
				Kit.go(a,"wave",1.3)
		"wave":
			var old:float=m.wave
			m.wave+=dt*330
			for o in arena.party():
				var r:float=o.pos.distance_to(a.pos)
				if o.alive and old<=r and m.wave>r and o.dodge_t<=0:
					arena.hit(o,9,a.pos.direction_to(o.pos)*420,a)
			if m.t<=0:
				m.wave=0.0
				Kit.go(a,"rest",2.9)
				Kit.tell(arena,"Her back is exposed! Get behind her.",2.0)
		"windup":
			if m.t<=0:
				m.hit=false
				Kit.go(a,"rush",0.81)
		"rush":
			a.pos=(a.pos+m.dir*dt*580*speed).clamp(Vector2(-768,-466),Vector2(768,466))
			for o in arena.party():
				if o.alive and not m.hit and o.pos.distance_to(a.pos)<137 and o.dodge_t<=0:
					arena.hit(o,19,m.dir*590,a)
					m.hit=true
			if m.t<=0:
				Kit.go(a,"rest",2.6)
				Kit.tell(arena,"Strike the exposed face!",1.8)
		"rest":
			if m.t<=0:
				Kit.go(a,"hunt",1.0)


static func dodge(me,a,_arena) -> Vector2:
	var m:Dictionary=a.mind
	if m.state=="sleep":
		return me.pos.direction_to(a.pos)*4
	if m.state in ["windup","rush"]:
		return Kit.sidestep(me,a,m.dir,165)
	if m.state=="rest":
		var spot:Vector2=a.pos+m.dir*(-172 if m.wet else 172)
		return me.pos.direction_to(spot)*1.5
	return Vector2.ZERO


static func draw_warning(c:CanvasItem,a) -> void:
	var m:Dictionary=a.mind
	if m.state=="windup":
		Kit.draw_path(c,a.pos,m.dir,574,124)
	elif m.state=="surge":
		for i in 5:
			var v:Vector2=m.dir.rotated((i-2)*0.32)
			c.draw_dashed_line(a.pos,a.pos+v*460,FOAM,3,15)
	elif m.state=="wave":
		c.draw_arc(a.pos,m.wave,0,TAU,78,FOAM,11,true)
	elif m.state=="rest":
		var angle:float=m.dir.angle()+(PI if m.wet else 0)
		c.draw_arc(a.pos,156,angle-PI/2,angle+PI/2,45,GOLD,8,true)


static func chest(c,p:Vector2) -> void:
	c.draw_rect(Rect2(p-Vector2(28,22),Vector2(56,44)),INK)
	c.draw_rect(Rect2(p-Vector2(24,18),Vector2(48,36)),Color("a85b30"))
	c.draw_line(p-Vector2(25,1),p+Vector2(25,-1),GOLD,5)
	for i in [-1,1]:
		c.draw_line(p+Vector2(17*i,-18),p+Vector2(17*i,18),GOLD,4)
	c.draw_circle(p,7,INK)
	c.draw_circle(p,4,GOLD)


static func palm(c,p:Vector2,lean:float) -> void:
	var tip:=p+Vector2(lean*34,-59)
	var bend:=p+Vector2(lean*9,-32)
	var trunk:=PackedVector2Array([p,bend,tip])
	c.draw_polyline(trunk,INK,14,true)
	c.draw_polyline(trunk,Color("996340"),9,true)
	for j in 8:
		var d:=Vector2.from_angle(j*TAU/8)*Vector2(46,33)
		var v:=d.orthogonal().normalized()*9
		var leaf:=PackedVector2Array([tip,tip+d*0.53-v,tip+d,tip+d*0.53+v])
		c.draw_colored_polygon(leaf,Color("328050") if j%2 else Color("77b944"))
	c.draw_circle(tip,8,Color("523534"))


static func island(c,p:Vector2,t:float) -> void:
	for j in 4:
		var coast:=PackedVector2Array()
		for i in 48:
			var a:=TAU*i/48
			coast.append(p+Vector2.from_angle(a)*Vector2(137-j*10,106-j*9)*(1+sin(a*5)*0.045+sin(a*9)*0.04))
		c.draw_colored_polygon(coast,[Color("194751"),Color("bb804e"),Color("f9d489"),Color("75a447")][j])
	for j in 13:
		var at:=p+Vector2.from_angle(j*2.4)*Vector2(78,53)
		c.draw_circle(at,11+sin(j)*6,Color("528940"))
		c.draw_circle(at-Vector2(4,3),7,Color("98c748"))
	for j in 7:
		var q:=p+Vector2.from_angle(j*0.9)*Vector2(91,69)
		for k in 3:
			var v:=q+Vector2.from_angle(k*2.1)*9
			c.draw_circle(v,8,Color("ffe6b9"))
			c.draw_circle(v,4,Color("977161"))
	for j in 2:
		var q:=p+Vector2(50*cos(t+j*3),37+sin(t*1.8+j)*5)
		for side in [-1,1]:
			c.draw_line(q,q+Vector2(12*side,-6),INK,3)
			c.draw_circle(q+Vector2(12*side,-6),3,LIGHT)
		c.draw_circle(q,7,RED)
	palm(c,p+Vector2(-40,-8),-0.7)
	palm(c,p+Vector2(48,-24),1.1)
	chest(c,p+Vector2(1,8))


static func claw(c,p:Vector2,angle:float,k:float) -> void:
	c.draw_set_transform(p,angle,Vector2.ONE*k)
	c.draw_circle(Vector2.ZERO,24,INK)
	c.draw_circle(Vector2.ZERO,20,RED)
	for s in [-1,1]:
		var shape:=PackedVector2Array([Vector2(-7,17*s),Vector2(20,29*s),Vector2(43,20*s),Vector2(53,4*s),Vector2(22,12*s),Vector2(5,4*s)])
		c.draw_colored_polygon(shape,LIGHT if s==1 else RED)
		c.draw_polyline(shape,INK,3,true)
	c.draw_set_transform(Vector2.ZERO)


static func draw(c:CanvasItem,a, preview_scale:float=1.0) -> void:
	var big:bool=a.kind=="islander"
	var m:Dictionary=a.mind
	var p:Vector2=a.pos
	var mode:String=m.get("mode",m.get("state","guard"))
	if big and mode=="sleep":
		if Kit.has_art():
			Kit.art(c, "boss_islander/island", Transform2D(0.0, Vector2.ONE * 2.45, 0.0, p), Color.WHITE)
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
		else:
			island(c,p,a.anim)
		return
	var k:float=(2.45*m.get("rise",1.0) if big else 0.82*preview_scale)
	var d:Vector2=m.get("dir",a.facing) if mode in ["charge","hold","warn","rush","rest","surge","windup","wave"] else a.facing
	if mode=="warn":
		c.draw_line(p,p+d*175,Color(RED,0.6),24,true)
	var bugs = load("res://bugs.gd")
	if not big and bugs.atlas != null:
		var light: Color = Color(1.8, 1.8, 1.8) if a.hurt_t > 0.0 else Color.WHITE
		bugs._stamp(c, a.kind + "/top", Transform2D(d.angle() + PI / 2.0, Vector2.ONE * k, 0.0, p), light)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		if mode=="exposed":
			Kit.stars(c,a)
		return
	if big and Kit.has_art():
		_models(c, a, p, d, k, mode)
		if mode=="exposed":
			Kit.stars(c,a)
		return
	if k>0.02:
		c.draw_set_transform(p,d.angle(),Vector2.ONE*k)
		for s in [-1,1]:
			for j in 4:
				var x:=j*13-21
				var leg:=PackedVector2Array([Vector2(x,14*s),Vector2(x*1.6,46*s),Vector2(x*2+sin(a.anim*7+j)*6,62*s),Vector2(x*2+9,67*s)])
				c.draw_polyline(leg,INK,10,true)
				c.draw_polyline(leg,LIGHT,6,true)
		c.draw_circle(Vector2.ZERO,34,INK)
		c.draw_circle(Vector2.ZERO,30,Color.WHITE if a.hurt_t>0 else RED)
		for s in [-1,1]:
			var q:=Vector2(26,14*s)
			c.draw_circle(q,11,INK)
			c.draw_circle(q,8,FOAM)
			c.draw_circle(q+Vector2(3,0),5,INK)
		c.draw_set_transform(Vector2.ZERO)
		for s in [-1,1]:
			var v:Vector2=p+(d*(12 if mode=="exposed" else 33)+d.orthogonal()*s*(53 if big else 34))*k
			c.draw_line(p+d.orthogonal()*s*21*k,v,INK,16*k,true)
			c.draw_line(p+d.orthogonal()*s*21*k,v,RED,12*k,true)
			claw(c,v,d.angle()+s*(0.34 if big else 0.18),k*(0.85 if big else (1.05 if s==1 and a.kind=="fiddler" else 0.42)))
	if big:
		island(c,p-d*k*25-Vector2(0,k*12),a.anim)
	elif a.kind=="hermit":
		c.draw_circle(p-d*12,18,INK)
		c.draw_circle(p-d*12,15,Color("f1bc80"))
		c.draw_arc(p-d*12,9,0,5,16,RED,4,true)
	if mode=="exposed":
		Kit.stars(c,a)


static func _models(c: CanvasItem, a, p: Vector2, d: Vector2, k: float, mode: String) -> void:
	var light: Color = Kit.lit(a.hurt_t > 0.0)
	if k > 0.02:
		var xf := Transform2D(d.angle() + PI / 2.0, Vector2.ONE * k, 0.0, p)
		for side in [1.0, -1.0]:
			for j in 4:
				Kit.art(c, "boss_islander/leg%d" % j, xf.translated_local(Vector2(side * sin(a.anim * 7 + j) * 4.0, 0)), light, side)
		Kit.art(c, "boss_islander/shell", xf, light)
		for side in [1.0, -1.0]:
			# Claws held out in front, drawn in when the crab is laid open.
			var at := Vector2(side * 53.0, -12.0 if mode == "exposed" else -33.0)
			Kit.art(c, "boss_islander/eye", xf.translated_local(Vector2(side * 14.0, -32.0)), light, side)
			Kit.art(c, "boss_islander/claw", xf.translated_local(at) * Transform2D(side * 0.34, Vector2.ZERO), light, side)
	Kit.art(c, "boss_islander/island", Transform2D(0.0, Vector2.ONE * k, 0.0, p - d * k * 25 - Vector2(0, k * 12)), Color.WHITE)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

