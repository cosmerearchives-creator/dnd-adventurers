extends RefCounted
const THEMES := ["stampede","colony","thorn"]
const Foe = preload("res://frontier.gd")
var clock := 0.0
var biome := 0
var sites := []
var cooldown := {}
var visited := {}


func setup(area) -> void:
	biome = THEMES.find(area.theme)
	for site in area.get("sites",[]):
		for i in 4:
			if site.id.get_slice(" ",0) == area.theme+str(i):
				sites.append({"at":site.at,"pattern":i})


## Each site has its own route. Collision and rendering sample the same clock.
func hazards(pattern:int) -> Array:
	var out := []
	for i in 3+pattern:
		var angle := i*TAU/(3+pattern)
		var dir := Vector2.from_angle(angle)
		var phase := fposmod(clock*0.24+i*0.29,1.0)
		var p := Vector2.ZERO
		match pattern:
			0:
				dir = Vector2.RIGHT if i%2 == 0 else Vector2.LEFT
				p = Vector2(0,(i-1)*128)
			1:
				dir = Vector2.from_angle(i*PI/2)
			2:
				dir = Vector2.from_angle(angle+clock*0.54)
				p = dir*217
				dir = dir.orthogonal()
			3:
				p = dir*310
				dir = -dir
		var r := 40.0
		var active := true
		var start := p
		if biome == 0:
			start = p-dir*(0 if pattern == 3 else 360)
			active = phase > 0.42
			p = start+dir*maxf(phase-0.42,0)*1120
		elif biome == 1:
			p += dir*(sin(clock*1.2+i)*302 if pattern != 3 else 170+sin(clock+i)*140)
			for n in [-1,1]:
				out.append({"p":p+dir.orthogonal()*n*52,"dir":dir,"active":true,"r":29.0,"start":p})
			r = 29
		else:
			if pattern < 2:
				p += dir*(185 if pattern == 1 else (i-1)*182)
			active = phase > 0.48
			r = 91
		out.append({"p":p,"dir":dir,"active":active,"r":r,"start":start})
	return out


func tick(arena,dt:float) -> void:
	clock += dt * (1.18 if arena.adv.stage == 3 else 1.0)
	for a in arena.party():
		if not a.alive or a.under or a.reborn_t > 0:
			continue
		var id:int = a.get_instance_id()
		for s in sites:
			if a.pos.distance_squared_to(s.at) > 610*610:
				continue
			var local:Vector2 = a.pos-s.at
			if a == arena.me and not visited.has(s.pattern):
				visited[s.pattern] = true
				Foe.Kit.tell(arena,["Watch the tracks. Sidestep the herd!","Marching ants slow you. Slip through the gaps!","Green flowers clear venom. Look south!"][biome])
			if biome == 2 and local.distance_to(Vector2(0,280)) < 54:
				a.venom = 0
				a.venom_t = 0
				a.venom_acc = 0
				continue
			if cooldown.get(id,0.0) > clock:
				continue
			for h in hazards(s.pattern):
				if h.active and local.distance_to(h.p) < h.r:
					cooldown[id] = clock+1.1
					match biome:
						0: arena.hit(a,8*arena.ground(a),h.dir*610,null)
						1:
							arena.hit(a,5*arena.ground(a),Vector2.ZERO,null)
							a.slow_t = maxf(a.slow_t,0.7)
						2: arena.envenom(a,1,null)
					break


func draw(c:CanvasItem,view:Rect2,time:float) -> void:
	var col:Color = Foe.PALETTE[biome]
	if sites.is_empty():
		for i in 24:
			var at := Vector2.from_angle(i*TAU/24)*Vector2(795,510)
			c.draw_arc(at,43,0,TAU,6,Color(col,0.35),4)
			c.draw_circle(at,12+4*sin(time*2+i),col)
	for s in sites:
		if not view.grow(650).has_point(s.at):
			continue
		c.draw_circle(s.at,432,Color(Foe.INK,0.18))
		for i in 32:
			var offset := Vector2.from_angle(i*TAU/32)
			var at:Vector2 = s.at+offset*430
			c.draw_line(at,at+offset*(26 if i%4==0 else 12),Color(col,0.55),6)
		if biome == 2:
			var well:Vector2 = s.at+Vector2(0,280)
			c.draw_circle(well,54,Color("267874"))
			for i in 5:
				c.draw_circle(well+Vector2.from_angle(i*TAU/5+time)*23,12,Color("83ffca"))
			c.draw_line(well-Vector2(10,0),well+Vector2(10,0),Color.WHITE,5)
			c.draw_line(well-Vector2(0,10),well+Vector2(0,10),Color.WHITE,5)
		for h in hazards(s.pattern):
			var p:Vector2 = s.at+h.p
			var d:Vector2 = h.dir
			if not h.active:
				if biome == 0:
					Foe.Kit.draw_path(c,p,d,650,40)
				else:
					c.draw_arc(p,h.r,0,TAU,44,col,3)
				continue
			match biome:
				0:
					for n in 5:
						c.draw_circle(p-d*n*22,29-n*3,Color(col,0.24))
					c.draw_circle(p,40,Foe.INK)
					c.draw_circle(p,35,col)
					c.draw_line(p-d*35,p+d*35,Foe.INK,5)
					for side in [-1,1]:
						c.draw_line(p+d*19+d.orthogonal()*side*16,p+d*49+d.orthogonal()*side*25,Color("fff0bc"),8)
				1:
					for n in [-1,0,1]:
						var q:Vector2 = p+d*n*15
						var leg:Vector2 = d.orthogonal()*18+d*sin(time*14+n)*6
						c.draw_line(q-leg,q+leg,Foe.INK,4)
						c.draw_circle(q,12,Foe.INK)
						c.draw_circle(q,8,col)
				2:
					c.draw_circle(p,h.r,Color(col,0.42))
					for i in 7:
						c.draw_circle(p+Vector2.from_angle(i*TAU/7)*42,24+3*sin(time*4+i),Color(col,0.55))
					c.draw_circle(p,22,Foe.INK)
					c.draw_circle(p,13,col)


static func scenery(c:CanvasItem,p:Vector2,theme:String,col:Color) -> void:
	match theme:
		"stampede":
			for side in [-1,1]:
				for i in 5:
					var at := p+Vector2(i*24-48,side*17).rotated(p.x)
					c.draw_line(at,at+Vector2(14,0).rotated(p.x),Color(Foe.INK,0.32),8)
			for i in 7:
				var root := p+Vector2(40+i*4,37)
				c.draw_line(root,root+Vector2(i*6-18,-24-14*sin(i)),col,3)
		"colony":
			for i in 7:
				var at := p if i==6 else p+Vector2.from_angle(i*TAU/6+PI/6)*39
				c.draw_arc(at,22,0,TAU,6,Color(col,0.38),3)
				if i%3==0:
					c.draw_circle(at,15,Color(col,0.22))
					c.draw_circle(at-Vector2(5,6),4,Color(col,0.65))
		"thorn":
			for i in 8:
				var dir := Vector2.from_angle(i*TAU/8)
				var side := dir.orthogonal()*12
				c.draw_colored_polygon(PackedVector2Array([p+side,p+dir*(53+14*sin(i)),p-side]),Color("255052"))
				c.draw_line(p,p+dir*43,Color("568179"),2)
				c.draw_circle(p+dir*19,11,col)
			c.draw_circle(p,14,Foe.INK)
