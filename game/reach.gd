extends RefCounted
## The overworld and the cay share one tide phase via the adventure save.
const Island = preload("res://islander.gd")
const INK := Color("183345")
const SEA := Color("117889")
const SURF := Color("47c6bc")
const FOAM := Color("e1fff8")
const SAND := Color("f3cd8d")
const PINK := Color("f78083")
const GOLD := Color("ffdc69")
const TIPS := {"vanishing":"Low tide reveals treasure and stranded crabs.", "mangrove":"Currents change direction with the tide.", "shellbed":"Shelter inside a shell. Watch for eyes!", "pearlbeds":"Take open pearls for healing. Clams return shots!"}
var state := {"phase":0.0,"level":0.0,"shells":[],"clams":[],"taken":false,"hard":false}
var sites := {}
var pools := []
var held := {}
var visited := {}
var loaded := false
var ripple := 0.0


func setup(area) -> void:
	for s in area.get("sites",[]):
		var key:String=s.id.get_slice(" ",0)
		if key in TIPS or key in ["caygate","jetty"]:
			sites[key]=s.at
	for path in area.get("paths",[]):
		if path.size()==2:
			pools.append(path[0].lerp(path[1],0.5))
	if sites.is_empty():
		return
	for i in 7:
		state.shells.append({"p":sites.shellbed+Vector2.from_angle(i*TAU/7+0.3+sin(i*7)*0.18)*Vector2(305+cos(i*11)*65,189+sin(i*5)*43),"live":i in [1,4,6],"id":"hermit%d"%i})
	for i in 6:
		state.clams.append({"p":sites.pearlbeds+Vector2.from_angle(i*TAU/6+sin(i*5)*0.13)*Vector2(238+cos(i*7)*31,208+sin(i*8)*32),"wait":0.0,"charge":0.0,"id":"pearl%d"%i})


func label() -> String:
	if state.level<0.24:
		return "Low tide"
	if state.level>0.76:
		return "High tide"
	return "Tide rising" if state.phase<0.5 else "Tide falling"


func unsafe(p:Vector2) -> bool:
	return not sites.is_empty() and state.level>0.55 and absf(p.x-sites.vanishing.x)<118 and absf(p.y-sites.vanishing.y)<300


func blocks(a,source) -> bool:
	if a.kind=="islander" and a.mind.get("state","sleep")=="sleep":
		return true
	if source==null:
		return false
	if a.kind=="fiddler" and a.mind.get("mode","guard")=="guard":
		return a.facing.dot(a.pos.direction_to(source.pos))>0.24
	for shell in state.shells:
		if not shell.live and a.pos.distance_to(shell.p)<52 and source.pos.distance_to(shell.p)>78:
			return true
	return false


func catch_shot(p:Dictionary) -> bool:
	if p.get("brine",false):
		return false
	for i in state.clams.size():
		var clam=state.clams[i]
		if clam.wait<=0 and clam.charge<=0 and p.pos.distance_to(clam.p)<34+p.r:
			held[i]=p
			clam.charge=0.95
			Game.sfx("pick",clam.p)
			return true
	return false


func release(arena,i:int) -> void:
	var clam=state.clams[i]
	var p=held[i]
	held.erase(i)
	p.pos=clam.p
	var dir:Vector2=-p.vel.normalized()
	if p.from!=null and p.from.alive and p.from.pos.distance_to(p.pos)>1:
		dir=p.pos.direction_to(p.from.pos)
	p.vel=dir*p.vel.length()
	p.wild=true
	p.brine=true
	p.steer=false
	p.home=0.0
	p.hit={}
	p.life=1.6
	arena.shots.append(p)
	clam.wait=1.8
	arena._ring(clam.p,52,FOAM)


func current(p:Vector2) -> Vector2:
	var force:float=1.3 if state.hard else 1.0
	var v:Vector2=p-sites.vanishing
	if absf(v.x)<175 and absf(v.y)<315 and (absf(v.y)>74 or state.level>0.28):
		return Vector2(0,1 if state.phase<0.5 else -1)*state.level*force*166
	v=p-sites.mangrove
	if absf(v.x)<442 and absf(v.y)<285:
		var side:=1 if state.phase<0.5 else -1
		var lane:=1 if absf(v.y)<118 else -1
		return Vector2(side*lane,cos(v.x/87.0)*0.52*side)*(50+state.level*84)*force
	for mid in pools:
		if p.distance_squared_to(mid)<pow(40+state.level*85,2):
			return Vector2(0.72,0.45)*state.level*65*force
	return Vector2.ZERO


func tick(arena,dt:float) -> void:
	var w:Dictionary=arena.world_state()
	if not loaded:
		state.hard=int(arena.adv.stage)==3
		state.phase=w.get("sea_phase",0.0)
		state.taken="buried_gold" in w.used
		state.shells=state.shells.filter(func(s):return not s.id in w.used)
		loaded=true
	state.phase=fposmod(state.phase+dt/(21.0 if state.hard else 29.0),1.0)
	state.level=0.5-0.5*cos(TAU*state.phase)
	w.sea_phase=state.phase
	if sites.is_empty():
		return
	ripple-=dt
	for a in arena.actors:
		if not a.alive or a.flies() or a.under or a.rush_t>0 or not a.awake and a.team==1:
			continue
		var v:=current(a.pos)
		var dest:Vector2=a.pos+v*dt
		if not v.is_zero_approx() and arena.map.solid_at(dest,a.radius)==null and arena.map.on_floor(dest):
			a.pos=dest
			if unsafe(a.pos) and ripple<=0:
				arena.terrain(a,4,SEA)
	if ripple<=0:
		ripple=0.78
	for i in state.clams.size():
		var c=state.clams[i]
		c.wait-=dt
		if c.charge>0:
			c.charge-=dt
			if c.charge<=0:
				release(arena,i)
	for a in arena.party():
		if not a.alive:
			continue
		for key in TIPS:
			if not visited.has(key) and a.pos.distance_to(sites[key])<545:
				visited[key]=true
				Island.Kit.tell(arena,TIPS[key],3.2)
		if state.level<0.28 and not "rescued_crabs" in w.used:
			for j in 3:
				if a.pos.distance_to(sites.vanishing+Vector2(-155+j*138,46+sin(j*4)*17))<30:
					w.used.append("rescued_crabs")
					arena._add_xp(20)
					arena.say(a.pos,"Crabs rescued!",FOAM)
					break
		if state.level<0.28 and not state.taken and a.pos.distance_to(sites.vanishing)<49:
			w.used.append("buried_gold")
			state.taken=true
			arena._as(a,func(): arena.adv.jelly+=1)
			arena.say(a.pos,"Royal jelly!",GOLD)
			Game.sfx("win",a.pos)
		for s in state.shells.duplicate():
			if s.live and a.pos.distance_to(s.p)<88:
				state.shells.erase(s)
				w.used.append(s.id)
				arena._ambush({"hermit":1},s.p,23)
			elif not s.live and a.pos.distance_to(s.p)<52:
				if s.get("show",0)<=0:
					arena._ring(s.p,52,FOAM)
				s.show=0.5 if s.get("show",0)<=0 else s.show-dt
		for c in state.clams:
			if c.charge<=0 and c.wait<=0 and a.pos.distance_to(c.p)<49 and not c.id in w.used:
				w.used.append(c.id)
				arena.heal(a,18)
				arena._add_xp(12)
				arena.say(c.p,"Pearl +12 XP",FOAM)
				Game.sfx("pick",c.p)
				c.wait=4
	state.rescued="rescued_crabs" in w.used
	for c in state.clams:
		c.picked=c.id in w.used


static func crab(a,arena,dt:float,target) -> void:
	if target==null:
		return
	var m:Dictionary=a.mind
	if m.is_empty():
		m.merge({"mode":"guard","t":0.0})
	m.t-=dt
	a.move=Vector2.ZERO
	var dir:Vector2=a.pos.direction_to(target.pos)
	var dist:float=a.pos.distance_to(target.pos)
	match m.mode:
		"guard":
			a.facing=a.facing.rotated(clampf(a.facing.angle_to(dir),-dt*2,dt*2))
			if dist>158:
				a.move=arena.map.steer(a,dir,target)
			elif a.facing.dot(dir)>0.6:
				m.mode="warn"
				m.t=0.68 if a.kind=="fiddler" else 0.45
				m.dir=dir
		"warn":
			if m.t<=0:
				m.mode="charge"
				m.t=0.34
		"charge":
			var p:Vector2=a.pos+m.dir*dt*475
			if arena.map.solid_at(p,a.radius)==null:
				a.pos=p
			if dist<56 and target.dodge_t<=0 and target.shield_hp<=0:
				arena.hit(target,9,Vector2.ZERO,a)
				m.mode="hold" if a.kind=="fiddler" else "exposed"
				m.t=0.48 if m.mode=="hold" else 1.3
			elif m.t<=0:
				m.mode="exposed"
				m.t=2.15
		"hold":
			if dist>85 or target.dodge_t>0:
				m.mode="exposed"
				m.t=1.4
			else:
				target.pos=a.pos+m.dir*43
				if m.t<=0:
					arena.shove(target,m.dir*720)
					m.mode="exposed"
					m.t=1.6
		"exposed":
			if m.t<=0:
				m.mode="guard"

static func beach_grass(c,p:Vector2) -> void:
	for j in 7:
		var v:=Vector2.from_angle(-2.9+j*0.42)
		c.draw_line(p,p+v*(16+10*sin(j*4)),Color("718956"),5,true)
		c.draw_line(p,p+v*14,Color("b3ba65"),2,true)


static func tree(c,p:Vector2) -> void:
	for j in 9:
		var v:=Vector2.from_angle(j*2.4)
		var limb:=PackedVector2Array([p,p+v*59+v.orthogonal()*18,p+v*88,p+v*112+v.orthogonal()*19])
		c.draw_polyline(limb,Color("503345"),17,true)
		c.draw_polyline(limb,Color("97553c"),10,true)
		c.draw_polyline(limb,Color("c88147"),3,true)
	for j in 12:
		var q:=p+Vector2.from_angle(j*2.4)*sqrt(j)*16
		c.draw_circle(q,31,Color("104e4d"))
		c.draw_circle(q+Vector2(-3,-5),25,Color("22816a") if j%2 else Color("418d54"))
		for k in 3:
			var v:=Vector2.from_angle(j+k)
			c.draw_line(q,q+v*17,Color("95bc5d"),5,true)


static func pool(c,p:Vector2,size:Vector2,t:float,deep:bool=false) -> void:
	var pts:=PackedVector2Array()
	for i in 64:
		var a:=TAU*i/64
		var d:=Vector2.from_angle(a)
		pts.append(p+size*d*(1+sin(5*a+t)*0.026+cos(9*a-t)*0.022))
	c.draw_colored_polygon(pts,SEA if deep else SURF)
	pts.append(pts[0])
	c.draw_polyline(pts,Color(FOAM,0.84),5,true)
	for i in 12:
		var v:=Vector2(cos(i*4.5)*0.59,sin(i*7)*0.6)
		var q:=p+v*size+Vector2(sin(t+i)*7,0)
		c.draw_line(q,q+Vector2(9+i,0),Color(FOAM,0.38),2,true)


static func star(c,p:Vector2,k:float) -> void:
	for j in 5:
		var v:=Vector2.from_angle(j*TAU/5+0.4)
		c.draw_line(p,p+v*k,Color("df6945"),k*0.44,true)
		c.draw_circle(p+v*k*0.42,k*0.1,GOLD)


static func shell(c,p:Vector2,k:float,live:bool) -> void:
	c.draw_circle(p+Vector2(7,12)*k,48*k,Color(INK,0.2))
	c.draw_circle(p,47*k,INK)
	c.draw_circle(p,43*k,Color("f6ad79"))
	for j in 13:
		var v:=Vector2.from_angle(j*0.55)
		c.draw_line(p+v*26*k,p+v*41*k,Color("be6860"),6*k,true)
	var coil:=PackedVector2Array()
	for i in 53:
		coil.append(p+Vector2.from_angle(i*0.21)*(3+i*0.64)*k)
	c.draw_polyline(coil,Color("fff0be"),6*k,true)
	c.draw_circle(p+Vector2(0,31)*k,19*k,INK)
	if live:
		for side in [-1,1]:
			c.draw_circle(p+Vector2(7*side,31)*k,4*k,GOLD)


static func clam(c,b,t:float) -> void:
	var p:Vector2=b.p
	for j in 7:
		var v:=Vector2.from_angle(-PI+0.4+j*0.39)
		c.draw_line(p,p+v*37,INK,22,true)
		c.draw_line(p,p+v*37,PINK if j%2 else Color("c16591"),15,true)
	c.draw_arc(p,35,0,PI,24,INK,18,true)
	c.draw_arc(p,35,0,PI,24,Color("fd9a93"),10,true)
	if b.wait>0:
		c.draw_line(p-Vector2(36,0),p+Vector2(36,0),INK,6,true)
	elif b.charge>0 or not b.get("picked",false):
		var q:=p+Vector2(0,4*sin(t*3+p.x))
		c.draw_circle(q,19,INK)
		c.draw_circle(q,16,GOLD if b.charge>0 else FOAM)
		c.draw_circle(q-Vector2(5,6),5,Color.WHITE)
		if b.charge>0:
			c.draw_arc(q,55,0,TAU*b.charge,30,GOLD,5,true)


func draw(c:CanvasItem,view:Rect2) -> void:
	var t:float=state.phase*TAU
	var h:float=state.level
	if sites.is_empty():
		c.draw_rect(Rect2(-905,-605,1810,1210),SEA)
		pool(c,Vector2.ZERO,Vector2(820,555),t)
		pool(c,Vector2.ZERO,Vector2(701,466)*(1-h*0.6),t)
		var shore:=PackedVector2Array()
		for j in 64:
			var v:=Vector2.from_angle(j*TAU/64)
			shore.append(v*Vector2(680,442)*(1-h*0.6+0.03*sin(j*PI/4+t)))
		c.draw_colored_polygon(shore,SAND)
		shore.append(shore[0])
		c.draw_polyline(shore,FOAM,6,true)
		for j in 16:
			var p:=Vector2.from_angle(j*2.4)*Vector2(495,327)*(1-h*0.6)*(0.66+0.32*sin(j*7))
			if j%3==0:
				star(c,p,10+j%6)
			else:
				beach_grass(c,p)
		for j in 95:
			var p:=Vector2.from_angle(j*2.4)*Vector2(627,414)*sqrt(j/95.0)*(1-h*0.6)
			c.draw_circle(p,2+j%3,Color("e1b77c"))
		return
	for mid in pools:
		if view.grow(165).has_point(mid):
			pool(c,mid,Vector2(64,40)+Vector2(95,85)*h,t)
	for key in sites:
		var p:Vector2=sites[key]
		if not view.grow(730).has_point(p):
			continue
		for i in 11:
			var q:=p+Vector2.from_angle(i*2.4)*Vector2(461,299)
			if i%3==0:
				star(c,q,14)
			else:
				beach_grass(c,q)
		match key:
			"vanishing":
				for side in [-1,1]:
					pool(c,p+Vector2(0,side*310),Vector2(224+87*h,241+115*h),t)
					pool(c,p+Vector2(0,side*343),Vector2(152+48*h,221+68*h),t,true)
				if h<0.28:
					for j in (0 if state.get("rescued",false) else 3):
						var q:=p+Vector2(-155+j*138,46+sin(j*4)*17)
						for side in [-1,1]:
							c.draw_line(q,q+Vector2(side*18,-8),INK,4)
							c.draw_circle(q+Vector2(side*18,-8),6,Island.RED)
						c.draw_circle(q,13,INK)
						c.draw_circle(q,11,Island.LIGHT)
						for side in [-1,1]:
							c.draw_circle(q+Vector2(side*5,-3),3,INK)
					if not state.taken:
						Island.chest(c,p)
				for j in 16:
					var q:=p+Vector2(sin(j*5)*131,fposmod(j*41-335*cos(t),600)-300)
					if absf(q.y)>118 or h>0.28:
						c.draw_line(q,q+Vector2(4,29),Color(FOAM,0.63),3,true)
			"mangrove":
				pool(c,p,Vector2(518,270+48*h),t)
				for j in 34:
					var y:=sin(j*2.3)*210
					var x:=fposmod(j*53-630*cos(t)*(1 if absf(y)<118 else -1),854)-427
					var q:=p+Vector2(x,y+sin(x/87)*33)
					c.draw_line(q,q+Vector2(26,cos(x/87)*12),Color(FOAM,0.65),3,true)
					c.draw_circle(q,4,Color("bce965"))
			"shellbed":
				for s in state.shells:
					pool(c,s.p,Vector2(57,46)+Vector2(39,36)*h,t)
					shell(c,s.p,1.0+sin(s.p.x)*0.18,s.live)
			"pearlbeds":
				for b in state.clams:
					pool(c,b.p,Vector2(86,73)+Vector2(52,42)*h,t)
					for j in 3:
						var coral:Vector2=b.p+Vector2.from_angle(j*2.6+b.p.x)*60
						for k in 4:
							var v:=Vector2.from_angle(0.5*k-2.4)*19
							c.draw_line(coral,coral+v,Color("2d847e"),5,true)
							c.draw_circle(coral+v,4,Color("fcd58e"))
					clam(c,b,t)
			_:
				for side in [-1,1]:
					pool(c,p+Vector2(side*345,100),Vector2(112,170+40*h),t)
					tree(c,p+Vector2(side*332,-88))
