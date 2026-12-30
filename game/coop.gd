extends RefCounted
## Great Wilds co-op, on the host (Phase 16): friends speak to villagers from their own screens, and
## a fallen player can be helped up by another.

const Town = preload("res://town.gd")
const Talk = preload("res://talk.gd")
const Legacy = preload("res://legacy.gd")

const HELP_REACH := 70.0
const HELP_TIME := 3.0
const HELP_HEALTH := 0.4


## Whether anyone stands near enough to someone who will talk. Asked for each friend, each frame.
static func friends_talk(arena) -> void:
	if not arena.land_finds():
		return
	for a in arena.friends.values():
		if not a.alive:
			continue
		var found = _nearby(arena, a)
		if found == null:
			a.remove_meta("spoke")
		elif not a.has_meta("spoke") and not arena.prompts.has(a.net_peer):
			a.set_meta("spoke", true)  # once each time they walk up
			arena._as(a, func():
				if arena.Run.calm(arena):
					open(arena, found[0], found[1]))


## [village, person] within a few words of `a`, or null.
static func _nearby(arena, a):
	var w: Dictionary = arena.world_state()
	var towns: Array = arena.area_def().towns
	for village in towns:
		if a.pos.distance_to(village.at) < Town.RADIUS:
			for one in Town.people(village, w):
				if a.pos.distance_to(one.at) < Town.TALK:
					return [village, one]
	if arena.factions != null and towns.size() > 1:
		var at: Vector2 = arena.factions.caravan_at(towns, arena.sky.clock(arena))
		if a.pos.distance_to(at) < Town.TALK:
			var near: Dictionary = towns[0]
			for t in towns:
				if t.at.distance_to(at) < near.at.distance_to(at):
					near = t
			return [near, {"village": near.i, "role": "trader", "name": arena.factions.CARAVAN[0], "at": at}]
	return null


## Called as the friend: the host's own conversation screen is built out of sight and its words and
## buttons sent to them, so a friend can do everything the host can.
static func open(arena, _village: Dictionary, one: Dictionary) -> void:
	var talk = Talk.new()
	talk.arena = arena
	talk.body = VBoxContainer.new()
	talk.add_child(talk.body)
	arena.talk_ref = one
	arena.prompts[arena.me.net_peer] = {"kind": "talk", "node": talk, "one": one}
	talk._fill()
	_send(arena, talk)


static func _buttons(talk) -> Array:
	return talk.body.get_children().filter(func(c): return c is Button)


static func _send(arena, talk) -> void:
	var lines: Array = talk.body.get_children().filter(func(c): return c is Label).map(func(c): return c.text)
	var buttons := _buttons(talk)
	buttons.pop_back()  # "Goodbye" is the leave button on their screen
	arena.online.send_prompt(arena.me.net_peer, {"kind": "talk", "title": lines[0], "sub": "\n".join(lines.slice(1)), "cards": [],
		"list": buttons.map(func(b): return [b.text, not b.disabled]), "leave": true, "leave_text": "Goodbye"})


## Called as the friend: what they pressed.
static func reply(arena, pr: Dictionary, choice: int) -> void:
	var talk = pr.node
	arena.talk_ref = pr.one
	var buttons := _buttons(talk)
	if choice < 0 or choice >= buttons.size() - 1 or buttons[choice].disabled or not arena.me.alive:
		talk.queue_free()
		return
	talk.t = 1.0
	buttons[choice].pressed.emit()
	arena.prompts[arena.me.net_peer] = pr
	_send(arena, talk)


static func forget(pr) -> void:
	if pr != null and pr.has("node"):
		pr.node.queue_free()


## A fallen player gets up once someone has stood by them long enough. With everyone down the
## expedition ends as it always has.
static func revive(arena, delta: float) -> void:
	var party: Array = arena.party()
	for p in party:
		if p.alive:
			p.revive_t = 0.0
			continue
		var helped: bool = party.any(func(o): return o.alive and o.pos.distance_to(p.pos) < HELP_REACH)
		p.revive_t = p.revive_t + delta if helped else maxf(0.0, p.revive_t - delta)
		if p.revive_t < HELP_TIME:
			continue
		p.revive_t = 0.0
		p.alive = true
		p.hp = p.max_hp * HELP_HEALTH
		p.reborn_t = 2.0
		for k in ["burn_t", "venom", "venom_t", "root_t", "slow_t", "stun_t", "wrap_t"]:
			p.set(k, 0.0 if k != "venom" else 0)
		arena._ring(p.pos, 90.0, Color(0.6, 1.0, 0.7))
		arena.banner = "Back on their feet!"
		arena.banner_t = 2.0
		Game.sfx("win", p.pos)


## The ring under a fallen player, on every screen: stand in it to help them up.
static func draw_fallen(c: CanvasItem, actors: Array, time: float) -> void:
	for a in actors:
		if a.alive or a.kind != "wizard" or a.team != 0:
			continue
		var pulse := 0.6 + 0.4 * sin(time * 4.0)
		c.draw_circle(a.pos, HELP_REACH, Color(0.5, 1.0, 0.65, 0.1))
		c.draw_arc(a.pos, HELP_REACH, 0, TAU, 40, Color(0.5, 1.0, 0.65, pulse), 3.0)
		c.draw_arc(a.pos, 26.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(a.revive_t / HELP_TIME, 0.0, 1.0), 32, Color.WHITE, 7.0)
