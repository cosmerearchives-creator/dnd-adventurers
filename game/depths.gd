extends RefCounted
## One simulation per loaded world. Only plain visual state travels to clients.
const Court = preload("res://seamstress.gd")
const Critters = preload("res://critters.gd")
const INK := Color("141429")
const THREAD := Color("cbe2ef")
const LILAC := Color("9983dd")
const PINK := Color("fd7390")
const GOLD := Color("ffcf82")
const TIPS := {"whisper":"Walk softly. Attack or dash to lure the hunter.", "bundles":"Cut the cocoons. Watch what stirs inside.", "brood":"Fighting wakes the eggs. Breaking them alerts the guards.", "crossing":"Watch the strands stretch. Strike a knot to cut a bridge."}
var sites := {}
var state := {"pods":[], "bridges":[], "pals":[],"lings":[], "pulse":0.0,"at":Vector2.ZERO,"jaw":0.0,"noise":0.0,"echo":Vector2.ZERO}
var visited := {}
var cooldown := 0.0
var hard := false
var restored := false


func setup(area) -> void:
	for site in area.get("sites",[]):
		var key: String = site.id.get_slice(" ",0)
		if key in TIPS or key in ["veil","courtgate"]:
			sites[key] = site.at
	if sites.is_empty():
		return
	for i in 3:
		state.bridges.append({"p":sites.crossing+Vector2(0,(i-1)*190),"load":0.0,"repair":0.0})
	for i in 8:
		var at: Vector2 = sites.bundles + Vector2.from_angle(i*TAU/8+0.37)*Vector2(360,202)
		state.pods.append({"p":at,"kind":["pal","ticks","xp","foe","pal","jelly","foe","ticks"][i],"warm":0.0,"id":"bundle%d"%i})
	for i in 4:
		var at: Vector2 = sites.brood+Vector2.from_angle(i*PI/2+0.78)*Vector2(303,212)
		state.pods.append({"p":at,"kind":"egg","warm":0.0,"id":"brood%d"%i})


func restore(arena) -> void:
	if restored:
		return
	restored = true
	hard = int(arena.adv.stage)==3
	var used: Array = arena.world_state().used
	state.pods = state.pods.filter(func(p): return not used.has(p.id))


func unsafe(p:Vector2) -> bool:
	if sites.is_empty() or not Rect2(-194,-315,388,630).has_point(p-sites.crossing):
		return false
	for b in state.bridges:
		if absf(p.y-b.p.y)<54 and b.repair<=0:
			return false
	return true


func sound(p:Vector2, loud:bool) -> void:
	if sites.is_empty():
		return
	if p.distance_to(sites.brood)<495:
		state.noise = 1.7
	if cooldown<=0 and p.distance_to(sites.whisper)<(490 if hard else 365):
		state.at = p
		state.echo = sites.whisper-(p-sites.whisper)*0.72 if hard else p
		state.pulse = 1.25
		state.jaw = 0.94 if loud else 1.15
		cooldown = 2.3


func open(arena,item,user,hatch=false) -> void:
	state.pods.erase(item)
	arena.world_state().used.append(item.id)
	arena._ring(item.p,54,THREAD)
	Game.sfx("hit",item.p)
	match item.kind:
		"pal":
			state.pals.append({"p":item.p,"life":18.0,"wait":0.0})
			arena.say(item.p,"Free!",GOLD)
		"jelly":
			arena._as(user,func(): arena.adv.jelly += 1)
			arena.say(item.p,"Royal jelly",GOLD)
		"xp":
			arena._add_xp(40)
			arena.say(item.p,"+40 XP",GOLD)
		"foe": arena._ambush({"spitter":1},item.p,38)
		"egg","ticks":
			if hatch or item.kind=="ticks":
				for i in (4 if hard else 3):
					state.lings.append({"p":item.p+Vector2.from_angle(i*2.4)*32,"life":8.0,"wait":0.65})
			if not hatch:
				var sentry := false
				for a in arena.actors:
					if a.kind=="trapdoor" and a.alive and a.pos.distance_to(item.p)<780:
						arena.wake(a)
						a.mind = {"mode":"hunt","timer":4.0}
						sentry = true
				if not sentry and item.kind=="egg":
					arena._ambush({"trapdoor":1},item.p,90)


func hit(arena,user,at:Vector2,r:float,dir:Vector2,half:float,shot=false) -> bool:
	if not shot:
		sound(at,true)
	if user.team!=0:
		return false
	if sites.is_empty():
		return Court.cut(arena,at,r,dir,half)
	restore(arena)
	for pod in state.pods:
		if Court.within(at,pod.p,r,dir,half,32):
			open(arena,pod,user)
			return true
	for b in state.bridges:
		if b.repair<=0:
			for side in [-1,1]:
				if Court.within(at,b.p+Vector2(side*203,-51),r,dir,half,19):
					b.repair = 5.0
					Game.sfx("hit",b.p)
					return true
	return false


func tick(arena,dt:float) -> void:
	if sites.is_empty():
		return
	restore(arena)
	cooldown -= dt
	state.noise -= dt
	state.pulse -= dt
	for a in arena.party():
		if not a.alive:
			continue
		for key in TIPS:
			if not visited.has(key) and a.pos.distance_to(sites[key])<515:
				visited[key]=true
				Court.Kit.tell(arena,TIPS[key],3.8)
		if a.rush_t>0 or a.knock.length()>220 or a.wrap_t>0 or a.move.length()>0.85 and a.pos.distance_to(sites.whisper)<300:
			sound(a.pos,a.rush_t>0)
	if state.jaw>0:
		state.jaw -= dt
		if state.jaw<=0:
			Game.sfx("boom",state.at)
			arena._ring(state.at,83,PINK)
			for a in arena.actors:
				if a.alive and minf(a.pos.distance_to(state.at),a.pos.distance_to(state.echo))<83 and a.dodge_t<=0:
					arena.terrain(a,22,PINK)
					a.slow_t = maxf(a.slow_t,1.2)
	for b in state.bridges:
		if b.repair>0:
			b.repair -= dt
			b.load = 0.0
			continue
		var weight := 0
		for a in arena.actors:
			if a.alive and not a.flies() and absf(a.pos.x-b.p.x)<194 and absf(a.pos.y-b.p.y)<54:
				weight += 2 if a.kind=="brute" else 1
		b.load = clampf(b.load+dt*(weight-1 if weight>=2 else -0.9)*(1.5 if hard else 1.0),0,1)
		if b.load>=1:
			b.repair=5.0
	for a in arena.actors:
		if a.alive and not a.flies() and a.rush_t<=0 and unsafe(a.pos):
			a.safe = Vector2(sites.crossing.x+(-226 if a.pos.x<sites.crossing.x else 226),a.pos.y)
			arena._fall(a)
	for pod in state.pods.duplicate():
		if pod.kind=="egg" and state.noise>0:
			pod.warm += dt/(5.0 if hard else 7.0)
			if pod.warm>=1:
				open(arena,pod,arena.me,true)
			if not hard:
				break
	# Hatchlings strike the nearest moving prey, even another enemy.
	for bug in state.lings.duplicate():
		bug.life -= dt
		bug.wait -= dt
		if bug.life<=0:
			state.lings.erase(bug)
			continue
		var prey = null
		var near := 460.0
		for a in arena.actors:
			if a.alive and not a.under and a.kind!="trapdoor" and a.pos.distance_to(bug.p)<near:
				prey=a
				near=a.pos.distance_to(bug.p)
		if prey!=null:
			bug.ang=bug.p.angle_to_point(prey.pos)
			bug.p=bug.p.move_toward(prey.pos,dt*166)
			if near<35 and bug.wait<=0:
				arena.terrain(prey,4,PINK)
				bug.wait=1.2
	for pal in state.pals.duplicate():
		pal.life -= dt
		pal.wait -= dt
		if pal.life<=0:
			state.pals.erase(pal)
			continue
		var target = arena.me
		var best := 420.0
		for a in arena.actors:
			if a.alive and a.team==1 and a.pos.distance_to(pal.p)<best:
				target=a
				best=a.pos.distance_to(pal.p)
		pal.p=pal.p.move_toward(target.pos,dt*205)
		if target.team==1 and best<45 and pal.wait<=0:
			arena.terrain(target,8,GOLD)
			pal.wait=0.9


static func ambush(a,arena,dt:float,t) -> void:
	if t==null:
		return
	var m:Dictionary=a.mind
	if m.is_empty():
		m.merge({"mode":"lid","timer":0.0})
	m.timer-=dt
	a.move=Vector2.ZERO
	a.facing=a.pos.direction_to(t.pos)
	match m.mode:
		"lid","hunt":
			if m.mode=="hunt" and m.timer>0:
				a.move=a.facing
			if a.pos.distance_to(t.pos)<(280 if int(arena.adv.stage)==3 else 216):
				m.mode="warn"
				m.timer=0.62
				m.at=t.pos
				m.hole=a.pos
		"warn":
			if m.timer<=0:
				m.mode="leap"
				m.timer=0.46
		"leap":
			a.pos=a.pos.move_toward(m.at,800*dt)
			if a.pos.distance_to(t.pos)<48 and t.dodge_t<=0 and t.shield_hp<=0:
				arena.hit(t,11,Vector2.ZERO,a)
				m.mode="drag"
				m.timer=0.86
			elif a.pos==m.at or m.timer<=0:
				m.mode="rest"
				m.timer=1.65
		"drag":
			a.pos=a.pos.move_toward(m.hole,dt*255)
			if t.pos.distance_to(a.pos)<65 and t.rush_t<=0 and t.dodge_t<=0:
				t.pos=a.pos-a.facing*28
			if m.timer<=0 or t.pos.distance_to(a.pos)>65:
				m.mode="rest"
				m.timer=1.1
		"rest":
			if m.timer<=0:
				m.mode="return"
		"return":
			a.move=arena.map.steer(a,a.pos.direction_to(m.hole),{"pos":m.hole})
			if a.pos.distance_to(m.hole)<24:
				m.mode="lid"

static func draw_trap(c,a) -> void:
	var mode:String=a.mind.get("mode","lid")
	var pit:Vector2=a.mind.get("hole",a.pos)
	c.draw_circle(pit,29,INK)
	if mode=="lid":
		c.draw_circle(a.pos,28,Color("403b58"))
		c.draw_arc(a.pos,27,0.4,5.7,20,Color("8d7ca1"),2,true)
		for i in [-1,1]:
			c.draw_circle(a.pos+Vector2(i*6,14),2,PINK)
		return
	if mode=="warn":
		c.draw_line(a.pos,a.mind.at,PINK,3,true)
		c.draw_arc(a.mind.at,44,0,TAU,24,PINK,3,true)
	if mode=="rest":
		Court.Kit.stars(c,a)
	Court.draw(c,a)


static func web(c,p:Vector2,r:float,n:int,t:float) -> void:
	var threads:=PackedVector2Array()
	for i in n:
		var angle:=TAU*i/n
		var ray:=Vector2.from_angle(angle)*Vector2(1,0.74)
		threads.append(p)
		threads.append(p+ray*r)
		for j in range(1,8):
			var k:=r*(j*0.125+sin(i*4+j)*0.016)
			var q:=p+ray*k
			var z:=p+Vector2.from_angle(angle+TAU/n)*Vector2(1,0.74)*k
			var mid:Vector2=p.lerp((q+z)*0.5,0.94+0.012*sin(t+j))
			threads.append_array(PackedVector2Array([q,mid,mid,z]))
	c.draw_multiline(threads,Color(THREAD,0.38),1.6,true)


static func trunk(c,p:Vector2,t:float) -> void:
	for j in 5:
		var d:=Vector2.from_angle(j*2.4+p.y)
		c.draw_line(p,p+d*71,INK,17,true)
		c.draw_line(p,p+d*62,Color("493349"),9,true)
	for j in 8:
		var d:=Vector2.from_angle(j*2.4+p.x)
		c.draw_circle(p+d*29,24,Color("162538"))
		c.draw_circle(p+d*30,18,Color("264351") if j%2 else Color("304f5c"))
	c.draw_circle(p,29,INK)
	c.draw_circle(p,22,Color("614455"))
	c.draw_arc(p,15,0,5,14,Color("916778"),3,true)
	for j in 3:
		c.draw_circle(p+Vector2.from_angle(j+t*0.3)*46,3,Color("86ffcf"))


static func small_spider(c,p:Vector2,t:float,ang:float=PI/2) -> void:
	if Critters.has():
		Critters.spider(c,p,ang,0.35,t*11.0,Color(1.55,1.4,1.8))
		return
	for j in 4:
		var y:=j*4-6
		var v:=Vector2(15+sin(j+t*11)*3,y*1.7)
		c.draw_polyline(PackedVector2Array([p+v,p,p+Vector2(-v.x,v.y)]),INK,3,true)
	c.draw_circle(p,10,INK)
	c.draw_circle(p,6,LILAC)
	c.draw_circle(p+Vector2(0,5),3,PINK)


static func bundle(c,p:Vector2,kind:String,t:float) -> void:
	var top:=p-Vector2(0,97)
	for s in [-1,1]:
		c.draw_line(top,top+Vector2(46*s,-55),Color(THREAD,0.55),1.5,true)
	c.draw_circle(top,5,THREAD)
	c.draw_line(top,p,THREAD,2,true)
	var at:=p+Vector2(sin(t*(7 if kind=="ticks" else 2))*4,-7)
	c.draw_set_transform(at,0.1*sin(t),Vector2(0.78,1.15))
	c.draw_circle(Vector2.ZERO,31,INK)
	c.draw_circle(Vector2.ZERO,28,Color("aca9cd"))
	c.draw_circle(Vector2.ZERO,20,Color("514465"))
	var hue:=GOLD if kind in ["jelly","xp"] else (Color("84ebce") if kind=="pal" else PINK)
	for s in [-1,1]:
		c.draw_circle(Vector2(s*7,-3),4,hue)
	for j in 6:
		var y:=j*8-19
		var w:=sqrt(729-y*y)
		c.draw_line(Vector2(-w,y-4),Vector2(w,y+4),Color(THREAD,0.8),4,true)
	c.draw_set_transform(Vector2.ZERO)


func draw(c:CanvasItem,view:Rect2,t:float) -> void:
	if sites.is_empty():
		for side in [-1,1]:
			web(c,Vector2(side*560,-335),290,12,t)
			for i in 3:
				bundle(c,Vector2(side*(490+i*120),-232+sin(i)*79),"foe",t+i)
		return
	for key in sites:
		var p:Vector2=sites[key]
		if not view.grow(650).has_point(p):
			continue
		for side in [-1,1]:
			for j in 3:
				var at:=p+Vector2(side*(430+sin(j*4)*60),j*265-264)
				web(c,at,115,7,t)
				trunk(c,at,t)
		match key:
			"veil","courtgate":
				web(c,p+Vector2(0,-178),241,14,t)
			"whisper":
				web(c,p,478,17,t)
				for j in 5:
					bundle(c,p+Vector2.from_angle(j*TAU/5)*Vector2(396,238),"foe",t+j)
				if state.pulse>0:
					c.draw_arc(state.at,20+(1.25-state.pulse)*222,0,TAU,50,Color(THREAD,state.pulse/1.25),4,true)
				if state.jaw>0:
					if state.echo!=state.at:
						c.draw_line(state.at,state.echo,Color(PINK,0.65),3,true)
						c.draw_circle(state.echo,83,Color(PINK,0.22))
						c.draw_arc(state.echo,83,0,TAU,40,PINK,3,true)
					c.draw_circle(state.at,83,Color(PINK,0.22))
					c.draw_arc(state.at,83,0,TAU,40,PINK,3,true)
				var lurk:=p+Vector2(cos(t)*215,sin(t)*123)
				if state.pulse>0:
					lurk=lurk.lerp(state.at,clampf((1.25-state.pulse)*1.5,0,1))
				if Critters.has():
					Critters.spider(c,lurk,PI/2,0.95,t*(9.0 if state.pulse>0 else 2.0),Color(0.62,0.55,0.8))
				else:
					for j in 4:
						for side in [-1,1]:
							c.draw_polyline(PackedVector2Array([lurk,lurk+Vector2(side*36,(j-1.5)*18),lurk+Vector2(side*59,(j-1.5)*32)]),INK,6,true)
					c.draw_circle(lurk,29,INK)
					for side in [-1,1]:
						c.draw_circle(lurk+Vector2(side*8,14),4,PINK)
			"crossing":
				c.draw_rect(Rect2(p-Vector2(194,315),Vector2(388,630)),Color("0d1124"))
				for side in [-1,1]:
					for j in 19:
						c.draw_circle(p+Vector2(side*(197+sin(j)*8),j*32-289),19,Color("594468"))
				for b in state.bridges:
					var y:Vector2=b.p
					var strain:Color=THREAD.lerp(PINK,b.load)
					var progress:float=1-clampf(b.repair/5,0,1)
					var last:=Vector2.ZERO
					for j in 29:
						var u:=minf(progress,j/28.0)
						var sag:float=sin(PI*u)*(10+20*b.load+2*sin(t*2))
						var point:Vector2=y+Vector2(408*u-204,sag)
						if j>0:
							for band in range(-3,4):
								var w:=band*16
								var a:=last+Vector2(0,w+3*sin(band*3+j-1))
								var z:=point+Vector2(0,w+3*sin(band*3+j))
								c.draw_line(a,z,strain,2.5 if absi(band)==3 else 1.2,true)
								if band<3:
									c.draw_line(a,z+Vector2(0,16),Color(LILAC,0.72),1.5,true)
									c.draw_line(z,a+Vector2(0,16),Color(THREAD,0.55),1.2,true)
						last=point
						if u>=progress:
							break
					for side in [-1,1]:
						var knot:Vector2=y+Vector2(side*203,-51)
						c.draw_circle(knot,16,INK)
						c.draw_circle(knot,12,GOLD)
						c.draw_arc(knot,7,0,TAU,7,INK,3,true)
					if b.repair>0:
						small_spider(c,y+Vector2(408*progress-204,0),t,0.0)
			"brood","bundles":
				if key=="bundles":
					for side in [-1,1]:
						var limb:=PackedVector2Array([p+Vector2(side*430,-267),p+Vector2(side*265,-224),p+Vector2(side*170,-266),p+Vector2(0,-242)])
						c.draw_polyline(limb,INK,19,true)
						c.draw_polyline(limb,Color("674b62"),11,true)
						for j in 4:
							var x:=p+Vector2(side*(70+j*88),-244)
							c.draw_line(x,x+Vector2(31*side,-35),INK,7,true)
							c.draw_circle(x+Vector2(31*side,-35),16,Color("254456"))
				for item in state.pods:
					if item.p.distance_to(p)>445:
						continue
					if item.kind!="egg":
						var root:Vector2=p+Vector2(signf(item.p.x-p.x)*413,-264 if item.p.y<p.y else 0)
						var top:Vector2=item.p-Vector2(0,97)
						var crook:Vector2=root.lerp(top,0.54)+Vector2(0,-31)
						var limb:=PackedVector2Array([root,crook,top])
						c.draw_polyline(limb,INK,10,true)
						c.draw_polyline(limb,Color("61455e"),5,true)
						c.draw_line(crook,top+Vector2(0,37),Color(THREAD,0.48),2,true)
						bundle(c,item.p,item.kind,t+item.p.x)
						continue
					web(c,item.p,120,9,t)
					for i in 8:
						var v:Vector2=item.p+Vector2.from_angle(i*2.4)*sqrt(i)*15
						c.draw_circle(v,17,INK)
						c.draw_circle(v,14,THREAD.lerp(PINK,item.warm))
						c.draw_circle(v+Vector2(3,-4),6,LILAC)
					c.draw_arc(item.p,61,-PI/2,-PI/2+TAU*maxf(item.warm,0.001),40,PINK,4,true)
	for bug in state.lings:
		small_spider(c,bug.p,t,bug.get("ang",PI/2))
	for pal in state.pals:
		Court.beetle(c,pal.p,Color("86ebce"))
