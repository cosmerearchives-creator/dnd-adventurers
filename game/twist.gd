extends RefCounted
## Permanent ability modifiers. Each slot stores up to three keys in tier order.

const Data = preload("res://data.gd")

## Display text and effect colors. SETS defines compatibility and rarity.
const ALL := {
	"gale":{"name":"Three Winds","desc":"Unleash two more tornadoes in a fan.","color":Color("ffce64"),"beads":3},
	"tangle":{"name":"Web Garden","desc":"Lay two more webs beside the first.","color":Color("ffce64"),"beads":3},
	"drift":{"name":"Living Current","desc":"The zone grows 40% wider and follows you.","color":Color("ffce64"),"beads":3},
	"canopy":{"name":"High Noon","desc":"Increase the healing and damage radius by 75%.","color":Color("ffce64"),"beads":3},
	"inferno":{"name":"Wildfire","desc":"Double your burning radius.","color":Color("ffce64"),"beads":3},
	"renew":{"name":"Green Heart","desc":"Recover 25% of full health when you vanish.","color":Color("ffce64"),"beads":3},
	"bastion":{"name":"Bedrock","desc":"Take only 20% damage and resist all shove.","color":Color("ffce64"),"beads":3},
	"frenzy":{"name":"Feeding Frenzy","desc":"Launch twice as many ants.","color":Color("ffce64"),"beads":3},
	"brood":{"name":"Royal Brood","desc":"Summon two extra Errand Ants.","color":Color("ffce64"),"beads":3},
	"fault":{"name":"Cross Fault","desc":"Two more shockwaves split off on either side.","color":Color("ffce64"),"beads":3},
	"prism":{"name":"Prism","desc":"Fire two extra beams at half strength.","color":Color("ffce64"),"beads":3},
	"refuge":{"name":"Sanctuary","desc":"Heal nearby allies and repel enemies.","color":Color("ffce64"),"beads":3},
	"sunrise":{"name":"Second Sun","desc":"A third pulse erupts at full strength.","color":Color("ffce64"),"beads":3},
	"comet":{"name":"Comet Trail","desc":"Call down three delayed strikes along your route.","color":Color("ffce64"),"beads":3},
	"harvest":{"name":"Blood Bloom","desc":"Each melee hit restores 6 extra health.","color":Color("ffce64"),"beads":3},
	"mend":{"name":"Mending","desc":"Recover 6% of full health on use.","color":Color("ffce64"),"beads":3},
	"broad":{"name":"Widening","desc":"Strike width grows by 50%.","color":Color("ffce64"),"beads":3},
	"long":{"name":"Lingering","desc":"Lasts 50% longer.","color":Color("ffce64"),"beads":3},
	"quick":{"name":"Quickening","desc":"Cuts cooldown by 20%.","color":Color("ffce64"),"beads":3},
	"split": {"group": "shot", "name": "Splitting", "desc": "Two weaker shots fly out beside it.", "color": Color(1.0, 0.75, 0.3), "beads": 3},
	"bounce": {"group": "shot", "name": "Bouncing", "desc": "After a hit it leaps on to a second foe.", "color": Color(0.5, 0.95, 1.0), "beads": 2},
	"return": {"group": "shot", "name": "Returning", "desc": "It comes back to you, and hits on the way.", "color": Color(0.75, 0.6, 1.0), "beads": 1},
	"round": {"group": "melee", "name": "Sweeping", "desc": "It strikes all the way round you.", "color": Color(1.0, 0.75, 0.3), "beads": 3},
	"twice": {"group": "melee", "name": "Twofold", "desc": "It strikes a second time, a moment later.", "color": Color(0.5, 0.95, 1.0), "beads": 2},
	"double": {"group": "move", "name": "Doubled", "desc": "You can use it twice in a row.", "color": Color(0.5, 0.95, 1.0), "beads": 2},
	"burst": {"group": "move", "name": "Bursting", "desc": "The place you leave bursts behind you.", "color": Color(1.0, 0.5, 0.35), "beads": 1},
	"pull": {"group": "burst", "name": "Gathering", "desc": "It reaches further and drags foes in.", "color": Color(0.75, 0.6, 1.0), "beads": 1},
	"echo": {"group": "burst", "name": "Echoing", "desc": "It goes off again, weaker, a moment later.", "color": Color(0.5, 0.95, 1.0), "beads": 2},
	"rupture": {"group": "shield", "name": "Rupturing", "desc": "It bursts outward when it ends or breaks.", "color": Color(1.0, 0.5, 0.35), "beads": 3},
}
const CHOICES := 3
const SPLIT := 0.5         # strength of each side shot
const BOUNCE := 0.7
const BACK := 0.6          # strength of a shot on its way back
const SECOND := 0.6        # strength of a second strike or an echo
const REACH := 360.0       # how far a shot can leap
const AGAIN := 2.5         # how long you have to use a doubled movement the second time


## Rows are ordered Common, Rare, Legendary.
const LABELS := ["Common","Rare","Legendary"]
const TINT := [Color("96ebc2"),Color("9bbaff"),Color("ffce64")]
const SETS := {
	"shot":["split","bounce","return"],
	"melee":["round","twice","harvest"],
	"move":["burst","double","comet"],
	"burst":["pull","echo","sunrise"],
	"shield":["rupture","mend","refuge"],
	"beam":["quick","broad","prism"],
	"quake":["quick","broad","fault"],
	"errand":["quick","long","brood"],
	"swarm":["quick","long","frenzy"],
	"plate":["quick","long","bastion"],
	"cloak":["quick","long","renew"],
	"aura":["quick","long","inferno"],
	"field":["quick","long","canopy"],
	"cloud":["quick","long","drift"],
	"pool":["quick","long","drift"],
	"web":["quick","long","tangle"],
	"twister":["quick","long","gale"]
}


static func group(id: String) -> String:
	if id == "":
		return ""
	var ab: Dictionary = Data.ABILITIES[id]
	if int(ab.slot) == Data.SHIELD:
		return "shield"
	if ab.kind in ["dash","teleport"]:
		return "move"
	if ab.kind in ["nova","pulse","cocoon","dose"]:
		return "burst"
	return ab.kind


static func fits(twist: String, id: String) -> bool:
	return twist in SETS.get(group(id), [])


## Keep the seven saved string slots. A one-twist save already has this form.
static func stack(value: String) -> PackedStringArray:
	return value.split("+", false)


static func summary(value: String) -> String:
	var lines := PackedStringArray()
	for key in stack(value):
		lines.append("%s %s • %s" % [LABELS[rank(key)], ALL[key].name, ALL[key].desc])
	return "\n".join(lines)


static var RANKS := _ranks()


static func _ranks() -> Dictionary:
	var tiers := {}
	for keys in SETS.values():
		for i in keys.size():
			tiers[keys[i]] = i
	return tiers


static func rank(key: String) -> int:
	return RANKS.get(key,-1)


static func eligible(adv: Dictionary) -> Array:
	var out := []
	for slot in Data.SLOTS:
		var kit: String = adv.kits[0][slot]
		for key in SETS.get(group(kit), []):
			if key in stack(adv.twists[slot]) or (rank(key)==2 and adv.stage<2):
				continue
			out.append([slot,key])
	return out


static func best(cards: Array) -> int:
	var tier := 0
	for card in cards:
		tier = maxi(tier,rank(card[1]))
	return tier


static func _draw(pool: Array, minimum: int, avoid: Array = []) -> Array:
	var cards := []
	var used := []
	while cards.size()<CHOICES and not pool.is_empty():
		var choices := pool.filter(func(o): return rank(o[1]) >= minimum)
		if choices.is_empty():
			choices = pool
		var fresh := choices.filter(func(o): return not o in avoid)
		if not fresh.is_empty():
			choices = fresh
		var other := choices.filter(func(o): return not o[0] in used)
		if not other.is_empty():
			choices = other
		# Weight tiers, then pick a card from that tier. Missing tiers renormalize.
		var tiers := [[],[],[]]
		for o in choices:
			tiers[rank(o[1])].append(o)
		var weights := [6,3,1]
		var total := 0
		for i in 3:
			if not tiers[i].is_empty():
				total += weights[i]
		var roll := randi_range(1,total)
		for i in 3:
			if tiers[i].is_empty():
				continue
			roll -= weights[i]
			if roll <= 0:
				var pick: Array = tiers[i].pick_random()
				cards.append(pick)
				pool.erase(pick)
				used.append(pick[0])
				break
		minimum = 0
	return cards


static func offers(adv: Dictionary, boss := false) -> Array:
	var pool := eligible(adv)
	var old: Array = adv.cocoon
	if (adv.get("boss_offer",false)==boss and old.size()==mini(CHOICES,pool.size())
			and old.all(func(o): return o in pool)
			and (not boss or best(old)>=mini(1,best(pool)))):
		return old
	adv["boss_offer"] = boss
	adv.cocoon = _draw(pool,1 if boss else 0)
	return adv.cocoon


static func can_reroll(adv: Dictionary) -> bool:
	return adv.jelly>0 and eligible(adv).size()>adv.cocoon.size() and not adv.cocoon.is_empty()


static func reroll(adv: Dictionary) -> bool:
	if not can_reroll(adv):
		return false
	var old: Array = adv.cocoon
	adv.cocoon = _draw(eligible(adv),best(old),old)
	adv.jelly -= 1
	return true


static func take(adv: Dictionary, card: Array) -> bool:
	if not card in adv.cocoon or not card in eligible(adv):
		return false
	var slot := int(card[0])
	var keys := stack(adv.twists[slot])
	keys.append(card[1])
	# Apply modifiers in tier order regardless of when they were picked.
	var ordered: Array = SETS[group(adv.kits[0][slot])].filter(func(k): return k in keys)
	adv.twists[slot] = "+".join(ordered)
	adv.cocoon = []
	return true


## The ability as its twist changes it, before it is used.
static func before(ab: Dictionary, twist: String) -> Dictionary:
	if not twist in ["round","twice","pull","long","broad","harvest","brood","frenzy","bastion","inferno","canopy","drift"]:
		return ab
	var out := ab.duplicate()
	match twist:
		"long": out.time *= 1.5
		"broad": out.r *= 1.5
		"harvest": out["siphon"] = 6.0
		"brood": out["extra"] = 2
		"frenzy": out["frenzy"] = true
		"bastion":
			out.taken = 0.2
			out.shove = 0.0
		"inferno": out.range *= 2
		"canopy": out.range *= 1.75
		"drift":
			out.r *= 1.4
			out["drift"] = true
		"round":
			out.half = PI - 0.05
		"twice":
			# The first blow must not knock them out of reach of the second.
			if ab.kb > 0.0:
				out.kb = ab.kb * 0.25
		"pull":
			out.range = ab.range * 1.35
			out.kb = 0.0
	return out


static func after(arena, a, slot: int, ab: Dictionary, twist: String, start: Vector2, first_shot: int) -> void:
	match twist:
		"quick": a.cds[slot] *= 0.8
		"mend": arena.heal(a,a.max_hp*0.06)
		"renew": arena.heal(a,a.max_hp*0.25)
		"refuge":
			arena._ring(a.pos,205,TINT[2])
			for o in arena.actors:
				if o.alive and o.pos.distance_to(a.pos)<205:
					if o.team==a.team:
						arena.heal(o,12)
					else:
						arena.shove(o,a.pos.direction_to(o.pos)*580)
		"comet":
			var route: Vector2 = a.rush_dir*ab.dist if ab.kind=="dash" else a.pos-start
			for i in 3:
				arena.slam(a,start+route*i*0.5,78,0.42+0.18*i,11*arena.cast_pow,300)
		"sunrise":
			a.echoes.append({"t":1.5,"ab":ab,"id":a.spells[slot],"pow":arena.cast_pow,"heal":arena.cast_heal})
		"prism":
			var power: float = arena.cast_pow
			arena.cast_pow *= 0.5
			for side in [-1,1]:
				arena._beam(a,ab,a.facing.rotated(side*0.32))
			arena.cast_pow = power
		"fault":
			for side in [-1,1]:
				for i in 3:
					arena.slam(a,start+a.facing.rotated(side*0.75)*ab.range*(0.3+0.35*i),ab.r,0.55+0.3*i,ab.lo*arena.cast_pow,ab.kb)
		"gale","tangle":
			var original: Dictionary = arena.zones.back()
			for side in [-1,1]:
				var z := original.duplicate()
				if twist=="gale":
					z.vel = z.vel.rotated(side*0.68)
				else:
					z.pos += a.facing.orthogonal()*side*ab.r*1.6
				if arena.map.on_floor(z.pos):
					arena.zones.append(z)
		"split":
			var made: Array = arena.shots.slice(first_shot)
			if made.is_empty():
				return
			for side in [-1.0, 1.0]:
				var p: Dictionary = (made[0] if side < 0.0 else made[-1]).duplicate()
				var off: Vector2 = p.pos - a.pos
				p.pos = a.pos + off.rotated(side * 0.28)
				p.vel = p.vel.rotated(side * 0.28)
				p.hit = {}
				_weaken(p, SPLIT)
				arena.shots.append(p)
		"bounce", "return":
			for p in arena.shots.slice(first_shot):
				p[twist] = true
		"twice":
			a.echoes.append({"t": 0.24, "ab": ab, "id": a.spells[slot], "pow": arena.cast_pow * SECOND, "heal": arena.cast_heal * SECOND})
		"echo":
			a.echoes.append({"t": 0.8, "ab": ab, "id": a.spells[slot], "pow": arena.cast_pow * SECOND, "heal": arena.cast_heal * SECOND})
		"pull":
			_pull(arena, a, ab.range)
		"double":
			if a.again_t > 0.0:
				a.again_t = 0.0
			else:
				a.again_t = AGAIN
				a.again_cd = a.cds[slot]
				a.cds[slot] = 0.25
		"burst":
			arena.zones.append({"kind": "slam", "pos": start, "r": 100.0, "delay": 0.35, "max": 0.35, "team": a.team,
				"dmg": 14.0 * arena.cast_pow, "kb": 420.0, "from": a, "color": Data.element_color(ab.el)})
		"rupture":
			a.rupture = arena.cast_pow


static func _weaken(p: Dictionary, by: float) -> void:
	for key in ["lo", "hi", "heal_self", "pow", "heal"]:
		p[key] *= by
	if not p.burn.is_empty():
		p.burn = [p.burn[0] * by, p.burn[1]]


static func _pull(arena, a, reach: float) -> void:
	for o in arena.actors:
		if o.alive and o.team != a.team and o.kind != "errand" and a.pos.distance_to(o.pos) <= reach + o.radius and not arena.map.blocked(a.pos, o.pos):
			var to: Vector2 = a.pos - o.pos
			# Just enough to bring it to arm's length, whatever the distance.
			o.knock = to.normalized() * maxf(0.0, to.length() - 55.0) * 3.0 * (1.0 - o.resist)


## Second strikes, echoes, the spare use of a movement and shields that have just ended.
static func tick(arena, a, delta: float) -> void:
	if a.again_t > 0.0:
		a.again_t -= delta
		if a.again_t <= 0.0:
			a.cds[Data.MOVEMENT] = maxf(0.0, a.again_cd - AGAIN)
	if not a.echoes.is_empty():
		var due: Array = []
		for e in a.echoes:
			e.t -= delta
			if e.t <= 0.0:
				due.append(e)
		for e in due:
			a.echoes.erase(e)
			arena.cast_id = e.id
			arena.cast_pow = e.pow
			arena.cast_heal = e.heal
			if e.ab.kind == "melee":
				a.act_t = 0.16
				a.act_slot = Data.MELEE
				arena._melee(a, e.ab, a.facing)
			else:
				arena._go_off(a, e.ab)
	if a.rupture > 0.0 and a.shield_t <= 0.0 and a.ring_t <= 0.0 and a.dodge_t <= 0.0 and a.counter_wind <= 0.0 and a.counter_hold <= 0.0:
		var dmg: float = 16.0 * a.rupture
		a.rupture = 0.0
		arena._blast(a.pos, 135.0, a.team, dmg, dmg, 460.0, a, ALL.rupture.color, [], 0.0)


# ---------------------------------------------------------------- shots in flight

## A shot has just struck `o`. True if its twist sends it on instead of ending it.
static func struck(arena, p: Dictionary, o) -> bool:
	if p.get("bounce", false):
		p.erase("bounce")
		var next = null
		var near := REACH
		for other in arena.actors:
			if not other.alive or other.team == p.team or p.hit.has(other) or other.kind == "errand" or other.level > p.h + arena.Maps.STEP:
				continue
			# It must not wake those asleep, nor give away which flower is the Orchid Mantis.
			if (arena.adventure and not other.awake) or other.kind == "falseflower" or arena.Brain.Orchid.hiding(other):
				continue
			var d: float = o.pos.distance_to(other.pos)
			if d < near and not arena.map.blocked(p.pos, other.pos):
				near = d
				next = other
		if next != null:
			p.vel = (next.pos - p.pos).normalized() * p.vel.length()
			p.life = maxf(p.life, 1.0)
			p.steer = false
			_weaken(p, BOUNCE)
			return true
	if p.get("return", false) and not p.get("pierce", false) and not p.get("wild", false):
		_go_back(p, {o: true})
		return true
	return false


## A shot has reached the end of its flight. True if it turns round.
static func spent(p: Dictionary) -> bool:
	if not p.get("return", false) or p.get("wild", false):
		return false
	_go_back(p, {})
	return true


static func _go_back(p: Dictionary, spared: Dictionary) -> void:
	p.erase("return")
	p.back = true
	p.hit = spared
	p.life = 1.8
	p.steer = false
	p.erase("home")
	if p.blast <= 0.0 and p.seed <= 0.0:
		p.pierce = true
	_weaken(p, BACK)


## Steers a returning shot home. True once it has arrived.
static func homing(arena, p: Dictionary) -> bool:
	if not p.get("back", false) or p.get("wild", false):
		return false
	var to: Vector2 = p.from.pos - p.pos
	if not p.from.alive or to.length() < p.r + p.from.radius + 4.0:
		if p.seed > 0.0:
			arena._plant(p)
		arena._ring(p.pos, p.r * 2.0, p.color)
		return true
	p.vel = to.normalized() * p.vel.length()
	return false


# ---------------------------------------------------------------- drawing

const PLACES := {"gun": [Vector2(30, -36)], "melee": [Vector2(-33, -38)], "can": [Vector2(19, 1)], "head": [Vector2(0, -27)],
	"leg": [Vector2(-36, 16), Vector2(36, 16)], "pack": [Vector2(0, 40)], "body": [Vector2(0, 6)]}


## Silk wound round a twisted part, carrying glowing beads. Drawn in the bug's own space.
static func mark(c: CanvasItem, part: String, twist: String) -> void:
	var keys := stack(twist)
	var tier := -1
	for key in keys:
		tier = maxi(tier,rank(key))
	var tint: Color = TINT[tier]
	for at in PLACES[part]:
		for k in 3:
			var tilt := Vector2(13, 0).rotated(0.35 + k * 0.25)
			var off := Vector2(0, -7 + k * 7)
			c.draw_line(at + off - tilt, at + off + tilt, Color(0.15, 0.12, 0.16), 4.6)
			c.draw_line(at + off - tilt, at + off + tilt, Color(0.95, 0.93, 1.0), 2.6)
		if tier==2:
			c.draw_circle(at,16,Color(tint,0.3))
			c.draw_arc(at,14,0,TAU,6,tint,2.6,true)
		var n := keys.size()
		for i in n:
			var p: Vector2 = at + (Vector2.ZERO if n == 1 else Vector2.from_angle(TAU * i / n - PI / 2.0) * 8.0)
			c.draw_circle(p, 6.4, Color(0.15, 0.12, 0.16))
			c.draw_circle(p, 4.6, tint)
			c.draw_circle(p + Vector2(-1.2, -1.2), 1.7, Color(1, 1, 1, 0.9))
