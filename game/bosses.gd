extends RefCounted
## Which script runs which boss. Everything outside asks here, so a new boss is one more line.

const Orchid = preload("res://orchid.gd")
const SCRIPTS := {"thousandfoot":preload("res://thousandfoot.gd"), "widowqueen":preload("res://frontier.gd"), "regent":preload("res://frontier.gd"), "ironhorn":preload("res://frontier.gd"), "falsemoon":preload("res://falsemoon.gd"), "islander":preload("res://islander.gd"), "seamstress": preload("res://seamstress.gd"), "orchid": Orchid, "warden": preload("res://scorpion.gd"), "antlion": preload("res://antlion.gd"),
	"matriarch": preload("res://matriarch.gd"), "emperor": preload("res://emperor.gd"), "cicada": preload("res://cicada.gd")}


## The boss's script, or null for other bugs and for the Arena's simpler scorpion.
static func of(a):
	return SCRIPTS.get(a.kind) if a != null and not a.mind.is_empty() else null


static func begin(a, arena) -> void:
	SCRIPTS[a.kind].begin(a, arena)


## Called for every blow that lands: how much harder (or softer) it hits.
static func struck(a, arena) -> float:
	var s = of(a)
	return s.struck(a, arena) if s != null else 1.0


static func finish(a, arena) -> void:
	var s = of(a)
	if s != null:
		s.finish(a, arena)


## Which way a computer player should go to deal with what the boss is up to.
static func dodge(me, boss, arena) -> Vector2:
	var s = of(boss)
	if s == null or not boss.alive or not boss.awake:
		return Vector2.ZERO
	return s.dodge(me, boss) if s == Orchid else s.dodge(me, boss, arena)


static func draw_warning(c: CanvasItem, a, map) -> void:
	var s = of(a)
	if s == null or not a.alive:
		return
	s.draw_warning(c, a)
	if a.kind == "cicada":
		s.draw_feed(c, a, map)
