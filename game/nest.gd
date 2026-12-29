extends RefCounted

const Ground = preload("res://ground.gd")
const Critters = preload("res://critters.gd")
const GOLD := Color("ffca44")
const INK := Color("291e32")
const TOX := Color("c6fa54")
const PLUM := Color("ab50ca")
const PAPER := Color("e2ad72")
const FRUIT := [Vector2.ZERO, Vector2(-210,-149), Vector2(210,149), Vector2(-210,149), Vector2(210,-149)]
const BUD := [Vector2(-220,70), Vector2(220,-70), Vector2(0,184), Vector2(0,-184)]
const POST := [Vector2(-310,-270), Vector2(310,270), Vector2(310,-270), Vector2(-310,270)]
var state := {"broken":[], "guards":[], "drops":[-10.0,-10.0,-10.0,-10.0,-10.0],
	"fans":[], "line":{}, "heat":0.0, "until":-10.0, "scout":Vector2.ZERO, "mark":null}
var marked = null
var hidden := 0.0
var ready := 1.5
var quiet := 0.0
var buzz := 0.0
var doses := {}


static func active(a) -> bool:
	return a.alive and not a.under and a.kind != "dummy"


static func nearest(arena, p: Vector2, sight = false):
	var best = null
	var distance := INF
	for a in arena.actors:
		if active(a) and a.pos.distance_to(p) < distance and (not sight or not arena.map.blocked(p,a.pos)):
			best = a
			distance = a.pos.distance_to(p)
	return best


func sync_cells(map) -> void:
	if map.id == "palace":
		for i in map.features.size():
			map.features[i].t = "husk" if i in state.broken else "rock"


func noise(t: float, amount: float) -> void:
	if t >= state.until + 2:
		state.heat = minf(100, state.heat + amount)
		quiet = t + 0.8


func guard(at: Vector2, end: float) -> void:
	state.guards.append({"p":at,"home":at,"end":end,"dir":0.0})


func blooms() -> void:
	if state.fans.is_empty():
		for i in 4:
			state.fans.append({"fire":2.2+i*1.2, "dir":BUD[i].direction_to(Vector2.ZERO), "spent":false})


func hit(map, arena, at: Vector2, reach: float, dir: Vector2, half: float, heavy: bool) -> bool:
	var t: float = map.time
	if map.id == "disturb":
		if heavy:
			noise(t, 17)
		return false
	var sites: Array
	match map.id:
		"palace": sites = map.features.map(func(f): return f.p)
		"orchard": sites = FRUIT
		"bitter":
			blooms()
			sites = BUD
		_: return false
	var touched := false
	for i in sites.size():
		var v: Vector2 = sites[i] - at
		var r := 36.0 if map.id == "palace" else 26.0
		if v.length() > reach + r or (v.length() > r and absf(dir.angle_to(v)) > half + asin(r/v.length())):
			continue
		match map.id:
			"palace":
				if i in state.broken:
					continue
				state.broken.append(i)
				sync_cells(map)
				guard(sites[i],t+5)
			"orchard":
				if t < state.drops[i]+7:
					continue
				state.drops[i] = t
			"bitter":
				var fan = state.fans[i]
				if fan.spent or fan.fire-t > 5.0 and fan.fire > 6:
					continue
				fan.dir = v.normalized() if heavy and v.length() > 1 else dir.normalized()
				if fan.dir == Vector2.ZERO:
					fan.dir = Vector2.RIGHT
				fan.fire = t
		arena._ring(sites[i],34,GOLD)
		touched = true
		if not heavy:
			break
	return touched


static func inside(p: Vector2, i: int, fan) -> bool:
	var v: Vector2 = p-BUD[i]
	return v.length() < 234 and absf(fan.dir.angle_to(v)) < 0.56


static func lined(p: Vector2, line) -> bool:
	var v: Vector2 = p-line.p
	return v.dot(line.dir) > 0 and absf(v.cross(line.dir)) < 23


func danger(map, p: Vector2) -> bool:
	if not state.line.is_empty() and lined(p,state.line):
		return true
	for i in state.fans.size():
		if absf(state.fans[i].fire-map.time) < 0.85 and inside(p,i,state.fans[i]):
			return true
	for i in 3:
		if map.time-state.drops[i] < 3.6 and p.distance_to(FRUIT[i]) < 76:
			return true
	return false


func sting(arena,a,damage:float) -> void:
	if a.shield_hp <= 0 and a.dodge_t <= 0:
		arena.envenom(a,1.0,null)
		arena.terrain(a,damage,TOX)


func update(map, arena, dt: float) -> void:
	var t: float = map.time
	match map.id:
		"bitter":
			blooms()
			for i in 4:
				var fan = state.fans[i]
				if fan.spent and t > fan.fire+0.42:
					fan.spent = false
					fan.fire += 6
					fan.dir = BUD[i].direction_to(Vector2.ZERO).rotated(sin(t)*0.6)
				if not fan.spent and t >= fan.fire:
					fan.spent = true
					for a in arena.actors:
						if active(a) and inside(a.pos,i,fan):
							sting(arena,a,8)
		"gallery":
			if t >= ready:
				var origin: Vector2 = POST[floori(t/2.35)%4]
				var target = nearest(arena,origin)
				if target != null:
					state.line = {"p":origin, "dir":origin.direction_to(target.pos), "fire":t+1.1, "spent":false}
					ready = t+2.35
			var line = state.line
			if not line.is_empty() and t >= line.fire:
				if not line.spent:
					line.spent = true
					Game.sfx("cast",line.p)
					for a in arena.actors:
						if active(a) and lined(a.pos,line):
							sting(arena,a,17)
				if t > line.fire+0.28:
					state.line = {}
		"orchard":
			for i in FRUIT.size():
				var age: float = t-state.drops[i]
				if age < 0.35 or age >= 3.6:
					continue
				for a in arena.actors:
					if active(a) and not a.flies() and a.pos.distance_to(FRUIT[i]) < 76 and t >= doses.get(a,0):
						doses[a] = t+0.9
						if i >= 3:
							arena.heal(a,8)
						else:
							sting(arena,a,3)
		"intruder":
			state.scout = Vector2(cos(t*0.85)*270,sin(t*1.7)*172)
			if marked == null and t >= ready:
				marked = nearest(arena,state.scout,true)
				if marked != null:
					hidden = 0
					ready = t+6
					arena.say(marked.pos,"Hide!",GOLD)
					for i in 3:
						guard(state.scout+Vector2.from_angle(i*TAU/3)*42,ready)
			if marked != null:
				hidden = hidden+dt if map.blocked(state.scout,marked.pos) else 0.0
				state.mark = marked.pos
				if hidden > 0.65 or not active(marked) or t >= ready:
					ready = t+2.5
					marked = null
					state.mark = null
					state.guards.clear()
		"disturb":
			if state.heat >= 100:
				state.until = t+5
				state.heat = 0.0
				Game.sfx("boom",Vector2.ZERO)
				for i in 16:
					guard(Vector2.from_angle(i*TAU/16)*Vector2(426,218),state.until)
			if t > quiet:
				state.heat = maxf(0,state.heat-dt*9)
			if t >= buzz and (state.heat > 15 or t < state.until):
				Game.sfx("buzz" if state.heat > 60 or t < state.until else "rustle")
				buzz = t+1.3-state.heat*0.009
	for g in state.guards.duplicate():
		var target = marked if marked != null else nearest(arena,g.p)
		if t >= g.end or target == null:
			g.p = g.p.move_toward(g.home,480*dt)
			if g.p == g.home:
				state.guards.erase(g)
			continue
		g.dir = g.p.angle_to_point(target.pos)
		g.p = g.p.move_toward(target.pos,dt*(198 if marked != null else 148))
		if g.p.distance_to(target.pos) < target.radius+9:
			sting(arena,target,5)
			g.end = t

static func hex(c,p:Vector2,r:float,col:Color) -> void:
	var pts := PackedVector2Array()
	for j in 6:
		pts.append(p+Vector2.from_angle(j*PI/3)*r)
	c.draw_colored_polygon(pts,col)


static func forest(c,center:Vector2,half:Vector2) -> void:
	c.draw_rect(Rect2(center-half,half*2),Color("142d32"))
	for i in 40:
		var p := Vector2.from_angle(i*2.4)*Vector2(587+i%6*23,330+i%5*20)
		c.draw_circle(p,42+i%7*5,Color("21443b") if i%2 else Color("183b39"))
		c.draw_line(p,p+Vector2(60,-83),Color("392931"),14,true)
		for j in 3:
			var d := Vector2.from_angle(i+j*0.7)*38
			c.draw_line(p+d*0.5,p+d,Color("507042"),13,true)
		if i%3 == 0:
			for j in 5:
				c.draw_circle(p+Vector2.from_angle(j*TAU/5)*7,5,GOLD)
			c.draw_circle(p,5,INK)


static func wasp(c,p:Vector2,ang:float,t:float,k:float=1.0) -> void:
	if Critters.has():
		Critters.wasp(c,p,ang,0.52*k,t)
		return
	c.draw_set_transform(p,ang,Vector2.ONE*k)
	c.draw_line(Vector2(-23,0),Vector2.ZERO,INK,4,true)
	c.draw_circle(Vector2(-6,0),12,INK)
	c.draw_circle(Vector2(-6,0),10,GOLD)
	c.draw_line(Vector2(-9,-10),Vector2(-9,10),INK,5)
	for side in [-1,1]:
		var v := Vector2(-9,side*(17+sin(t*40)*4))
		c.draw_line(Vector2.ZERO,v,Color("beeceecc"),9,true)
		c.draw_circle(v,5,Color("dcfff4"))
		c.draw_circle(Vector2(8,side*4),6,INK)
		c.draw_circle(Vector2(10,side*4),2,GOLD)
	c.draw_set_transform(Vector2.ZERO)


func platform(c,map) -> void:
	var k: float = map.radius/345.0
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*k)
	var shape = map.shapes[0]
	var rim: PackedVector2Array = shape.duplicate()
	rim.append(shape[0])
	c.draw_polyline(rim,INK,45,true)
	c.draw_polyline(rim,Color("bf8950"),23,true)
	c.draw_polyline(rim,Color("644034"),11,true)
	Ground.fill(c,shape,Ground.FLOORS["venom"],Color(0.84,0.76,0.8) if map.id in ["disturb","palace"] else Color(0.72,0.72,0.76))
	var outlines := PackedVector2Array()
	var asleep := PackedVector2Array()
	var awake := PackedVector2Array()
	var grain := PackedVector2Array()
	for y in range(-5,6):
		for x in range(-9,10):
			var p := Vector2(x*47,y*54.27+abs(x%2)*27.13)
			if not Geometry2D.is_point_in_polygon(p*1.13,shape):
				continue
			var seed_id := absi(x*41+y*17)
			if map.id in ["disturb","palace"]:
				var wake: bool = map.id=="disturb" and seed_id%100 < state.heat
				if wake:
					p.y += sin(map.time*34+seed_id)*2
					hex(c,p,24,Color("472933"))
				for j in 6:
					outlines.append(p+Vector2.from_angle(j*PI/3)*27)
					outlines.append(p+Vector2.from_angle((j+1)*PI/3)*27)
				if map.id=="disturb" and map.time >= state.until:
					var dots := awake if wake else asleep
					for side in [-1,1]:
						dots.append(p+Vector2(side*8,-3))
						dots.append(p+Vector2(side*3,0))
					if wake and state.heat > 67 and seed_id%9==0:
						wasp(c,p,seed_id,map.time,0.67)
			else:
				p += Vector2(17*sin(seed_id),13*cos(seed_id*3))
				var mid := p+Vector2(12+seed_id%16,sin(x)*5)
				grain.append_array(PackedVector2Array([p,mid,mid,mid+Vector2(seed_id%23,cos(y)*4)]))
				if seed_id%8 == 0:
					c.draw_circle(p,3,Color("a5885a"))
	if not outlines.is_empty():
		c.draw_multiline(outlines,Color("99694c"),3)
	if not asleep.is_empty():
		c.draw_multiline(asleep,Color("ad7856"),3)
	if not awake.is_empty():
		c.draw_multiline(awake,GOLD,3)
	if not grain.is_empty():
		c.draw_multiline(grain,Color("755c4d"),3)
	c.draw_set_transform(Vector2.ZERO)


func draw(c,map) -> void:
	var t: float = map.time
	match map.id:
		"palace":
			for i in map.features.size():
				var p: Vector2 = map.features[i].p
				if i in state.broken:
					c.draw_arc(p,31,0.6,4.2,12,PAPER,3)
					continue
				if c.get_viewport().disable_3d:
					continue  # the 3D view stands a paper cell here
				hex(c,p,42,INK)
				hex(c,p,39,PAPER)
				hex(c,p,32,Color("aa6441"))
				hex(c,p,25,INK)
				wasp(c,p,i*2,t,0.93)
		"bitter":
			for i in state.fans.size():
				var p: Vector2 = BUD[i]
				var f = state.fans[i]
				var left: float = f.fire-t
				if left < 1.3:
					var fan := PackedVector2Array([p])
					for j in 21:
						fan.append(p+f.dir.rotated(-0.56+j*0.056)*234)
					c.draw_colored_polygon(fan,Color(TOX,0.48 if f.spent else 0.15))
					c.draw_polyline(fan,TOX,2,true)
					if f.spent:
						for j in 29:
							c.draw_circle(p+f.dir.rotated(sin(j*7)*0.5)*minf(230,-left*(270+j*16)),4,TOX)
				if c.get_viewport().disable_3d:
					continue  # the 3D view stands its flower here
				for j in 8:
					var v := Vector2.from_angle(j*PI/4+t*0.2)
					var at := p+v*(20+clampf(1-left,0,1)*8)
					c.draw_circle(at,15,INK)
					c.draw_circle(at,12,PLUM if j%2 else Color("ed7caa"))
				c.draw_circle(p,21,INK)
				c.draw_circle(p,14,TOX)
				c.draw_circle(p+f.dir*10,7,INK)
		"gallery":
			for p in POST:
				wasp(c,p,p.angle_to_point(Vector2.ZERO),t,1.65)
			var line = state.line
			if not line.is_empty():
				var end: Vector2 = line.p+line.dir*1300
				c.draw_line(line.p,end,Color(GOLD,0.19),43,true)
				c.draw_dashed_line(line.p,end,GOLD,3,13)
				if line.spent:
					c.draw_line(line.p,end,Color.WHITE,9,true)
		"orchard":
			for i in FRUIT.size():
				var p: Vector2 = FRUIT[i]
				var age: float = t-state.drops[i]
				var col := GOLD if i>=3 else PLUM
				if age >= 0.35 and age < 3.6:
					c.draw_circle(p,76,Color(col,0.52))
					c.draw_arc(p,76,0,TAU,48,col,3,true)
					for j in 12:
						c.draw_circle(p+Vector2.from_angle(j*2.4)*sqrt(j)*19,3+sin(t*5+j)*2,col)
				elif (age < 0.35 or age >= 7) and not c.get_viewport().disable_3d:
					var at := p+Vector2(0,-26+clampf(age*80,0,26) if age<0.35 else -26)
					c.draw_circle(p,26,Color(INK,0.45))
					c.draw_line(at+Vector2(-32,-52),at,INK,6,true)
					c.draw_line(at+Vector2(-12,-26),at+Vector2(13,-39),Color("83bc50"),12,true)
					c.draw_circle(at,26,INK)
					c.draw_circle(at,22,col)
					c.draw_circle(at+Vector2(-8,-8),6,Color.WHITE)
		"intruder":
			if state.mark != null:
				c.draw_dashed_line(state.scout,state.mark,GOLD,2,9)
				c.draw_arc(state.mark,39,t*3,t*3+5.6,36,GOLD,4,true)
			wasp(c,state.scout,t*0.85,t,1.5)
		"disturb":
			var p := Vector2(-116,-261)
			c.draw_rect(Rect2(p-Vector2(5,5),Vector2(242,22)),INK)
			c.draw_rect(Rect2(p,Vector2(232*state.heat/100,12)),GOLD)
			if t < state.until:
				c.draw_rect(Rect2(p,Vector2(232*(state.until-t)/5,12)),Color("f45838"))
	for g in state.guards:
		wasp(c,g.p,g.dir,t)
