extends RefCounted
const Moon=preload("res://falsemoon.gd")
const INK:=Color("0c142f")
const JADE:=Color("68ffe0")
const GOLD:=Color("fff095")
const ROSE:=Color("ff7596")
const BLUE:=Color("84baff")
const TIPS:={"lanterns":"Walk with the fireflies. Attacks scatter them.","cathedral":"Strike a cap. Mint spores heal, pink spores burn.","mirrorpool":"Reflections repeat attacks. Step out of their path!","festival":"Follow the gold lights in order. Keep the swarm calm."}
var sites:={}
var state:={"guides":[],"scatter":0.0,"caps":[],"ghosts":[],"step":0,"rest":0.0,"done":false,"hard":false,"stars":[]}
var visited:={}
var history:=[]
var echoes:=[]
var sample:=0.0
var active_pads:={}
var pulse:=0.0
var order:=[0,2,1,3]


func setup(area) -> void:
	for s in area.get("sites",[]):
		var key:String=s.id.get_slice(" ",0)
		if key in TIPS or key in ["reedgate","moongate"]:
			sites[key]=s.at
	if sites.is_empty():
		return
	for i in 6:
		var v:=Vector2.from_angle(i*TAU/6+0.15)*Vector2(343,219)
		state.caps.append({"p":sites.cathedral+v,"cool":0.0,"age":-1.0,"good":i%2==0})
	for i in 5:
		state.stars.append({"p":path_point(sites.lanterns,i/4.0),"id":"marsh%d"%i,"used":false})


static func path_point(p:Vector2,u:float) -> Vector2:
	return p+Vector2(u*644-322,103*sin(u*TAU)-60*u)


static func pad(mid:Vector2,i:int) -> Vector2:
	return mid+Vector2.from_angle(i*PI/2+0.66)*Vector2(297,204)


func disturb(arena,p:Vector2) -> void:
	if p.distance_to(sites.festival)>399 or state.done or state.rest>0:
		return
	state.rest=5.0
	state.step=0
	for hunter in arena._ambush({"lure":2 if state.hard else 1},p,134):
		hunter.mind["hunting"]=true
	Moon.Kit.tell(arena,"The lights scatter. Something followed them!",2.0)


func attack(arena,a,dir:Vector2,slot:int) -> void:
	if sites.is_empty():
		return
	if a.team==0:
		if a.pos.distance_to(sites.lanterns)<475:
			state.scatter=2.6
		disturb(arena,a.pos)
	if a.pos.distance_to(sites.mirrorpool)<360:
		echoes.append({"at":arena.map.time+delay(),"owner":a,"p":a.pos,"dir":dir,"melee":slot==2})


func delay() -> float:
	return 1.05 if state.hard else 1.55


func hit(arena,source,p:Vector2,r:float,dir:Vector2,half:float) -> bool:
	if sites.is_empty():
		return Moon.shatter(arena,p,r,dir,half) if source.team==0 else false
	for cap_data in state.caps:
		var v:Vector2=cap_data.p-p
		if cap_data.cool<=0 and v.length()<r+49 and (dir==Vector2.ZERO or absf(dir.angle_to(v))<=half+0.2):
			cap_data.cool=5.0
			cap_data.age=0.0
			Game.sfx("cast",cap_data.p)
			return true
	return false


func festival(arena,a) -> void:
	if state.done or state.rest>0:
		return
	var index:=-1
	for i in 4:
		if a.pos.distance_to(pad(sites.festival,i))<51:
			index=i
	if index>=0 and index!=active_pads.get(a,-1):
		if index==order[state.step%4]:
			state.step+=1
			Game.sfx("pick",a.pos)
			if state.step>=(6 if state.hard else 4):
				state.done=true
				arena.world_state().used.append("festival_song")
				arena._as(a,func():arena.adv.jelly+=1)
				Moon.Kit.tell(arena,"Festival complete! Royal jelly.")
		else:
			disturb(arena,a.pos)
	active_pads[a]=index


func tick(arena,dt:float) -> void:
	if sites.is_empty():
		return
	var used:Array=arena.world_state().used
	state.done="festival_song" in used
	state.hard=int(arena.adv.stage)==3
	state.scatter-=dt
	state.rest-=dt
	state.guides.clear()
	pulse-=dt
	for a in arena.party():
		if not a.alive:
			continue
		for key in TIPS:
			if not visited.has(key) and a.pos.distance_to(sites[key])<501:
				visited[key]=true
				Moon.Kit.tell(arena,TIPS[key])
		if a.pos.distance_to(sites.lanterns)<525:
			state.guides.append(a.pos)
			for star in state.stars:
				star.used=star.id in used
				if not star.used and state.scatter<=0 and a.pos.distance_to(star.p)<35:
					star.used=true
					used.append(star.id)
					arena._add_xp(10)
					Game.sfx("pick",star.p)
		if a.pos.distance_to(sites.festival)<470:
			festival(arena,a)
		else:
			active_pads.erase(a)
	for cap_data in state.caps:
		cap_data.cool-=dt
		if cap_data.age<0:
			continue
		cap_data.age+=dt
		if cap_data.age>3.4:
			cap_data.age=-1.0
			continue
		if pulse<=0:
			for a in arena.actors:
				if a.alive and a.pos.distance_to(cap_data.p)<164:
					a.reveal_t=1.2
					if a.kind=="lure":
						a.mind["lit"]=2.0
					if cap_data.good:
						arena.heal(a,4)
					else:
						arena.terrain(a,5,ROSE)
	if pulse<=0:
		pulse=0.62
	for a in arena.actors:
		if a.kind=="lure":
			a.mind["lit"]=maxf(0,a.mind.get("lit",0.0)-dt)
			for p in state.guides:
				if state.scatter<=0 and a.pos.distance_to(p)<202:
					a.mind.lit=0.55
	var now:float=arena.map.time
	sample-=dt
	if sample<=0:
		sample=0.052
		var frame:=[]
		for a in arena.actors:
			if a.alive and a.pos.distance_to(sites.mirrorpool)<360:
				frame.append({"p":a.pos,"dir":a.facing,"r":a.radius})
		history.append({"at":now+delay(),"frame":frame})
	while not history.is_empty() and history[0].at<=now:
		state.ghosts=history.pop_front().frame
	while not echoes.is_empty() and echoes[0].at<=now:
		var e=echoes.pop_front()
		arena._ring(e.p,78 if e.melee else 33,BLUE)
		if e.melee:
			for a in arena.actors:
				if a.alive and a.pos.distance_to(e.p)<87 and e.dir.dot(e.p.direction_to(a.pos))>0:
					arena.terrain(a,10,BLUE)
		else:
			arena.spit(e.owner,e.dir,342,8,133,true)
			var shot=arena.shots[-1]
			shot.pos=e.p+e.dir*30
			shot.wild=true
			shot.color=BLUE


static func hunt(a,arena,dt:float,target) -> void:
	a.move=Vector2.ZERO
	if target==null:
		return
	var m:Dictionary=a.mind
	if not m.has("mode"):
		m.merge({"mode":"bait","t":0.0})
	m.t-=dt
	var v:Vector2=target.pos-a.pos
	a.facing=v.normalized()
	match m.mode:
		"bait":
			if m.get("hunting",false) and v.length()>=145:
				a.move=arena.map.steer(a,v.normalized(),target)
			if v.length()<145 or a.hp<a.max_hp:
				m.mode="open"
				m.t=0.6 if int(arena.adv.stage)==2 else 0.45
				m.mark=target.pos
		"open":
			if m.t<=0:
				m.mode="snap"
				m.t=0.45
		"snap":
			var dest:Vector2=a.pos.move_toward(m.mark,dt*585)
			if arena.map.solid_at(dest,a.radius)==null:
				a.pos=dest
			if v.length()<55 or m.t<=0 or a.pos==m.mark:
				if target.pos.distance_to(a.pos)<60 and target.dodge_t<=0:
					arena.hit(target,14,a.facing*285,a)
				m.mode="rest"
				m.t=1.35
		"rest":
			if m.t<=0:
				m.mode="bait"


static func reeds(c,p:Vector2) -> void:
	var stems:=PackedVector2Array()
	for i in 7:
		var d:=Vector2.from_angle(-2.8+i*0.41)*(22+sin(i*7)*10)
		stems.append_array([p,p+d])
	c.draw_multiline(stems,Color("398080"),4)  # one call for the clump
	var world = load("res://world.gd")
	for i in 7:
		world._blob(c,stems[i*2+1],2.5,JADE)


static func dot_light(c,p:Vector2,col:Color,r:float) -> void:
	var world = load("res://world.gd")  # its discs batch into one draw, as there are hundreds of these
	world._blob(c,p,r*3.7,Color(col,0.08))
	world._blob(c,p,r*1.9,Color(col,0.19))
	world._blob(c,p,r,col)
	world._blob(c,p,r*0.55,Color.WHITE)


static func cap(c,p:Vector2,col:Color,t:float) -> void:
	c.draw_circle(p,76,Color(col,0.09))
	c.draw_line(p+Vector2(0,39),p-Vector2(0,17),INK,35,true)
	c.draw_line(p+Vector2(0,37),p-Vector2(0,17),Color("aab3de"),24,true)
	for i in 8:
		c.draw_line(p+Vector2(0,14),p+Vector2.from_angle(PI+i*PI/7)*Vector2(54,37),col,4,true)
	var arc:=PackedVector2Array()
	for j in 25:
		arc.append(p+Vector2.from_angle(PI+j*PI/24)*Vector2(62,61))
	c.draw_colored_polygon(arc,Color("297f94") if col==JADE else Color("9a4078"))
	c.draw_polyline(arc,col,5,true)
	c.draw_line(arc[0],arc[-1],col,6,true)
	for j in 6:
		dot_light(c,p+Vector2(j*17-43,-16-absf(sin(j*2.1))*19),col,3.5+sin(j+t))


static func draw_lure(c,a) -> void:
	var m:Dictionary=a.mind
	var p:Vector2=a.pos
	var mode:String=m.get("mode","bait")
	if mode=="bait" and m.get("lit",0)<=0:
		dot_light(c,p,GOLD,8+4*pow(absf(sin(a.anim*5)),6))
		return
	if mode=="open":
		c.draw_circle(m.mark,58,Color(ROSE,0.22))
		c.draw_arc(m.mark,58,0,TAU,32,ROSE,3,true)
	var bugs = load("res://bugs.gd")
	if bugs.atlas != null:
		var light: Color = Color(1.8, 1.8, 1.8) if a.hurt_t > 0.0 else Color.WHITE
		bugs._stamp(c, "lure/open" if mode=="open" else "lure/shut", Transform2D(a.facing.angle() + PI / 2.0, p), light)
		c.draw_set_transform(p,a.facing.angle())
		dot_light(c,Vector2(-17,0),GOLD,8)
		c.draw_set_transform(Vector2.ZERO)
		return
	c.draw_set_transform(p,a.facing.angle())
	for side in [-1,1]:
		for j in 3:
			c.draw_line(Vector2(j*10-12,0),Vector2(j*18-23,side*29),INK,6,true)
		var jaw:=PackedVector2Array([Vector2(4,side*12),Vector2(31,side*25),Vector2(45,side*(19 if mode=="open" else 3))])
		c.draw_polyline(jaw,INK,12,true)
		c.draw_polyline(jaw,ROSE,6,true)
	c.draw_circle(Vector2.ZERO,23,INK)
	c.draw_circle(Vector2.ZERO,16,Color("674492"))
	for side in [-1,1]:
		c.draw_circle(Vector2(12,side*7),4,ROSE)
	dot_light(c,Vector2(-17,0),GOLD,8)
	c.draw_set_transform(Vector2.ZERO)

static func pond(c,p:Vector2,rx:float,ry:float,t:float) -> void:
	var rim:=PackedVector2Array()
	for i in 72:
		var a:=TAU*i/72
		rim.append(p+Vector2.from_angle(a)*Vector2(rx,ry)*(1+sin(5*a+t*0.4)*0.041+cos(9*a)*0.025))
	c.draw_colored_polygon(rim,Color("101c3c"))
	rim.append(rim[0])
	c.draw_polyline(rim,Color("346984"),6,true)
	for i in 29:
		var q:=p+Vector2(cos(i*8.3)*rx*0.7+sin(t+i)*8,sin(i*2.42)*ry*0.63)
		c.draw_line(q,q+Vector2(12+i%21,0),Color("234265"),3,true)


static func lily(c,p:Vector2,k:float,flower:bool) -> void:
	c.draw_set_transform(p,p.y,Vector2(k,k*0.8))
	var leaf:=PackedVector2Array([Vector2.ZERO])
	for i in 25:
		leaf.append(Vector2.from_angle(0.47+i*0.24)*36)
	c.draw_colored_polygon(leaf,Color("246466"))
	c.draw_polyline(leaf,Color("39968c"),2,true)
	if flower:
		for j in 8:
			var v:=Vector2.from_angle(j*TAU/8)*14
			c.draw_line(Vector2.ZERO,v,Color("d7a0ff"),7,true)
		dot_light(c,Vector2.ZERO,GOLD,5)
	c.draw_set_transform(Vector2.ZERO)


func draw(c:CanvasItem,view:Rect2,t:float) -> void:
	if sites.is_empty():
		pond(c,Vector2.ZERO,837,562,t)
		for i in 23:
			lily(c,Vector2.from_angle(i*2.4)*Vector2(540,300)*(1+0.22*sin(i)),0.61+0.3*sin(i),i%4==0)
		return
	for key in sites:
		var p:Vector2=sites[key]
		if not view.grow(640).has_point(p):
			continue
		pond(c,p,493,292,t)
		for i in 21:
			var a:=i*2.4
			var q:=p+Vector2.from_angle(a)*Vector2(420,249)*(1+sin(i*7)*0.15)
			if view.grow(60).has_point(q):
				lily(c,q,0.76+0.32*cos(a),i%4==0)
			var bank:=p+Vector2.from_angle(a)*Vector2(514,309)
			if view.grow(40).has_point(bank):
				reeds(c,bank)
		match key:
			"lanterns":
				for i in 19:
					var q:=path_point(p,i/18.0)
					for at in state.guides:
						if state.scatter<=0 and q.distance_to(at)<209:
							lily(c,q,1.05,false)
							break
				for s in state.stars:
					if not s.used:
						dot_light(c,s.p,GOLD,7+sin(t*2))
				for at in state.guides:
					var dist:=205.0 if state.scatter>0 else 89.0
					for j in 38:
						var q:Vector2=at+Vector2.from_angle(j*2.4+t*0.53)*(dist+sin(t*1.7+j)*37)
						dot_light(c,q,GOLD,2+sin(j+t))
			"cathedral":
				for f in state.caps:
					var hue:=JADE if f.good else ROSE
					if f.age>=0:
						c.draw_circle(f.p,164,Color(hue,0.12))
						for i in 51:
							var d:=Vector2.from_angle(i*2.4+t*0.42)
							dot_light(c,f.p+d*fposmod(i*41+f.age*55,164),hue,2.1+sin(i))
					cap(c,f.p,hue,t)
			"mirrorpool":
				for i in 3:
					c.draw_arc(p,122+i*76+sin(t+i)*12,0,TAU,90,Color(BLUE,0.3),2,true)
				for g in state.ghosts:
					c.draw_set_transform(g.p,g.dir.angle(),Vector2.ONE*g.r/22.0)
					for j in 3:
						c.draw_line(Vector2(j*13-14,-28),Vector2(j*13-14,28),BLUE,4,true)
					c.draw_circle(Vector2.ZERO,23,Color(BLUE,0.55))
					c.draw_arc(Vector2.ZERO,23,0,TAU,24,JADE,3,true)
					c.draw_circle(Vector2(19,0),11,BLUE)
					c.draw_line(Vector2(-19,0),Vector2(14,0),INK,2,true)
					c.draw_set_transform(Vector2.ZERO)
			"festival":
				for i in 4:
					var q:=pad(p,i)
					var chosen:bool=i==order[state.step%4] and not state.done
					var hue:=ROSE if state.rest>0 else (GOLD if chosen else JADE)
					lily(c,q,1.42,true)
					for j in 56:
						var a:=TAU*j/56
						var r:=64+sin(a*(i+3)+t)*17 if state.rest<=0 else 107+sin(j*2+t*6)*65
						dot_light(c,q+Vector2.from_angle(a+t*0.22)*r,hue,2.8 if chosen else 1.9)
					if chosen and state.rest<=0:
						c.draw_arc(q,93+sin(t*4)*5,0,TAU,48,GOLD,3,true)
			_:
				for i in 12:
					dot_light(c,p+Vector2.from_angle(i*2.4+t*0.2)*Vector2(202,109),GOLD,3)
