extends Control
## A conversation with someone in a village, and what they can do for you. Plain buttons, so
## controller, keyboard, mouse and touch all work as on the other screens.

const UI = preload("res://ui.gd")
const Town = preload("res://town.gd")
const Run = preload("res://run.gd")
const First = preload("res://firstmeadow.gd")
const Regions = preload("res://regions.gd")
const Discovery = preload("res://discovery.gd")
const Quests = preload("res://quests.gd")
const Legacy = preload("res://legacy.gd")
const Factions = preload("res://factions.gd")
const Data = preload("res://data.gd")

const WAIT := 0.4  # a hammered attack button must not buy anything

var arena
var t := 0.0
var body: VBoxContainer
var said := ""     # what they say after the last thing you did


func _ready() -> void:
	theme = Game.theme
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.02, 0.74)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body = VBoxContainer.new()
	body.custom_minimum_size.x = 760
	body.add_theme_constant_override("separation", 8)
	center.add_child(body)
	_fill()


func _process(delta: float) -> void:
	t += delta


func repair() -> void:
	if t < WAIT or not Factions.repair(arena.world_state(), arena.talk_ref.village):
		return
	said = "Hammers already. You are a good sort."
	Run.save(arena)
	_fill()


func _village() -> Dictionary:
	return Town.of(arena.area_def(), arena.talk_ref.village)


func _button(text: String, callback: Callable, enabled := true) -> void:
	var b := UI.button(text, callback, 58)
	b.add_theme_font_size_override("font_size", 27)
	b.disabled = not enabled
	body.add_child(b)


## A service on sale: greyed out when the purse is short.
func _offer(what: String, label: String) -> void:
	var w: Dictionary = arena.world_state()
	var cost: int = Town.price(arena.talk_ref.village, w, what)
	_button("%s   (%d amber)" % [label, cost], buy.bind(what), int(w.get("amber", 0)) >= cost)


func _fill() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var w: Dictionary = arena.world_state()
	var one: Dictionary = arena.talk_ref
	var village := _village()
	var def: Dictionary = Town.def_of(village.i)
	var solved: bool = Town.state(w, village.i) >= 2
	var title: String = one.name
	var line := ""
	var roles := {"elder": "of " + village.name, "healer": "healer", "merchant": "merchant", "trader": "travelling trader",
		"guard": "guard", "forager": "forager", "villager": "of " + village.name, "bed": village.name, "home": "of " + village.name}
	match one.role:
		"elder":
			line = def.after if solved else (def.ask if Town.state(w, village.i) == 0 else def.wait)
		"healer":
			line = "Let me look at you. Hold still, all of you."
		"merchant":
			line = "Amber buys, friend. Have a look."
		"trader":
			line = "Here today, gone soon. That is the whole charm of me."
		"guard":
			line = "Nothing with teeth gets past us. Be at ease." if not solved else "Quieter since you came. We noticed."
		"forager":
			line = "I wasn't lost. I was taking the long way. Cake?"
		"villager":
			line = def.chat_after if solved else def.chat
		"bed":
			line = "Soft, and out of the wind."
		"home":
			line = "Good to be home. I won't wander again. Probably."
	var sacked: bool = Factions.damaged(w, village.i)
	if sacked and one.role == "elder":
		line = "They broke through while we had no help. %d amber would set us right." % Factions.REPAIR
	elif sacked and one.role == "healer":
		line = "My stores are trampled. I can do nothing until the village is put right."
	var quest := _quest_here()
	if quest != "" and not Quests.done(w, quest):
		var stage: Dictionary = Quests.LIST[quest].stages[Quests.chapter(w, quest)]
		if not Quests.of(w, quest).get("on", false):
			line = stage.ask
		elif Quests.met(arena.area_def(), w, arena.area, quest):
			line = "You're back. Tell me."
		else:
			line = stage.wait
	body.add_child(UI.label("%s, %s" % [title, roles[one.role]], 36, Color(1.0, 0.8, 0.4), true))
	body.add_child(UI.label(said if said != "" else line, 24, Color(0.93, 0.92, 0.86), true))
	body.add_child(UI.label("Amber: %d    Royal jelly: %d" % [int(w.get("amber", 0)), int(arena.adv.jelly)], 20, Color(1.0, 0.85, 0.45), true))
	match one.role:
		"elder":
			if sacked:
				_button("Rebuild   (%d amber)" % Factions.REPAIR, repair, int(w.get("amber", 0)) >= Factions.REPAIR)
			if not solved:
				if Town.ready(village, w, arena.area):
					_button("It is done", finish)
				elif Town.state(w, village.i) == 0:
					_button("I will help", accept)
				else:
					_button("Guide me there", guide)
		"healer":
			var wait := Town.heal_wait(village.i, w)
			if not sacked:
				_button("Mend us" if wait <= 0.0 else "Ready again in %d s" % ceili(wait), heal, wait <= 0.0)
		"merchant":
			_offer("jelly", "A helping of royal jelly")
			_offer("twist", "A twist for an ability")
			_offer("rumour", "A rumour: guide me to something unfound")
			_offer("chart", "A chart of " + Regions.DISTRICTS[village.i])
		"forager":
			_offer("cake", "Honey cake: heals the party")
		"trader":
			_offer("bundle", "A bundle of lore: 60 experience")
			_offer("pair", "Two helpings of royal jelly")
		"bed":
			_button("Rest a while", rest)
	if quest != "" and not Quests.done(w, quest):
		if not Quests.of(w, quest).get("on", false):
			_button("Take it on: " + Quests.LIST[quest].stages[Quests.chapter(w, quest)].goal, take_quest)
		elif Quests.met(arena.area_def(), w, arena.area, quest):
			_button("It is done", finish_quest)
		else:
			_button("Follow this quest", follow_quest)
	if arena.talk_ref.role == "merchant":
		for slot in Legacy.TEMPER[Town.slot(arena.talk_ref.village)]:
			var cost := Legacy.temper_price(arena.adv, slot, arena.talk_ref.village)
			if cost > 0:
				_button("Temper %s to level %d  (%d amber)" % [Data.ABILITIES[arena.adv.kits[0][slot]].name, int(arena.adv.levels[0][slot]) + 1, cost], temper.bind(slot), int(w.get("amber", 0)) >= cost)
	_button("Goodbye", close)
	UI.focus_first.call_deferred(self)


func _ok() -> bool:
	return t >= WAIT


func _after(words: String) -> void:
	said = words
	t = 0.0
	Run.save(arena)
	_fill()


func accept() -> void:
	if not _ok():
		return
	var w: Dictionary = arena.world_state()
	var town: Dictionary = w.get("town", {})
	town[str(arena.talk_ref.village)] = 1
	w.town = town
	guide_to()
	_after("Thank you. Follow the arrow, or look for it on your map.")


func guide_to() -> void:
	var w: Dictionary = arena.world_state()
	var village := _village()
	var goal: Vector2 = village.goal
	for k in village.get("bundles", []).size():
		if not float(k) in w.get("silk", []) and not k in w.get("silk", []):
			goal = village.bundles[k]
			break
	w.tracked = ""  # a fresh lead replaces the quest you were following
	w.guide = [goal.x, goal.y]


func guide() -> void:
	if not _ok():
		return
	guide_to()
	_after("The arrow will take you there.")


func finish() -> void:
	var w: Dictionary = arena.world_state()
	var village := _village()
	if not _ok() or Town.state(w, village.i) >= 2 or not Town.ready(village, w, arena.area):
		return
	var town: Dictionary = w.get("town", {})
	town[str(village.i)] = 2
	w.town = town
	w.amber = int(w.get("amber", 0)) + 30
	arena.reward(45, 1)
	var def: Dictionary = Town.def_of(village.i)
	_after("%s\n(%s  +30 amber, +45 experience, +1 royal jelly.)" % [def.thanks, def.perk])


func heal() -> void:
	var w: Dictionary = arena.world_state()
	var i: int = arena.talk_ref.village
	if not _ok() or Town.heal_wait(i, w) > 0.0:
		return
	var healed: Dictionary = w.get("healed", {})
	healed[str(i)] = float(w.get("clock", 0.0))
	w.healed = healed
	arena.mend(1.0)
	_after("There. Good as a fresh molt.")


func rest() -> void:
	if not _ok():
		return
	var w: Dictionary = arena.world_state()
	arena.mend(0.6)
	for a in arena.actors:
		if a.team == 0:
			a.cds.fill(0.0)
	# Time passes while you sleep: the trader moves on, the healers are ready.
	w.clock = (floorf(float(w.get("clock", 0.0)) / Town.TRADER_STAY) + 1.0) * Town.TRADER_STAY
	_after("You wake rested. The wandering trader has moved on to %s." % Town.def_of(Town.trader_village(w)).name)


func buy(what: String) -> void:
	var w: Dictionary = arena.world_state()
	var i: int = arena.talk_ref.village
	var cost: int = Town.price(i, w, what)
	if not _ok() or int(w.get("amber", 0)) < cost:
		return
	var words := "A pleasure."
	match what:
		"jelly":
			arena.reward(0, 1)
		"pair":
			arena.reward(0, 2)
		"bundle":
			arena.reward(60, 0)
		"cake":
			arena.mend(1.0)
		"twist":
			arena.reward_twist()
			words = "Choose it when there is nothing about to bite you."
		"chart":
			arena.chart(i)
			words = "Every fold and hollow. Look at your map."
		"rumour":
			var found = _unfound()
			if found == null:
				_after("You know this country better than I do.")
				return
			w.tracked = ""  # a fresh lead replaces the quest you were following
			w.guide = [found.x, found.y]
			words = "I heard something lies that way. Follow your arrow."
	w.amber = int(w.get("amber", 0)) - cost
	_after(words)


## A part you wear, made stronger: a fifth more damage and healing, and a quicker recharge.
func temper(slot: int) -> void:
	var w: Dictionary = arena.world_state()
	var cost := Legacy.temper_price(arena.adv, slot, arena.talk_ref.village)
	if not _ok() or cost <= 0 or int(w.get("amber", 0)) < cost:
		return
	w.amber = int(w.amber) - cost
	arena.adv.levels[0][slot] = int(arena.adv.levels[0][slot]) + 1
	Run.apply(arena)
	Run.save(arena)
	_after("There. Feel the edge on that.")


## The quest this person has for you just now, or "".
func _quest_here() -> String:
	var w: Dictionary = arena.world_state()
	for id in Quests.given_by(arena.talk_ref.village, arena.talk_ref.role):
		if Quests.open(w, id):
			return id
	return ""


func take_quest() -> void:
	var w: Dictionary = arena.world_state()
	var id := _quest_here()
	if not _ok() or id == "" or Quests.done(w, id):
		return
	Quests.accept(w, id)
	follow_quest()
	_after("Thank you. It is in your journal, and the arrow knows the way.")


func follow_quest() -> void:
	var w: Dictionary = arena.world_state()
	var id := _quest_here()
	w.tracked = id
	var to: Vector2 = Quests.target(arena.area_def(), w, arena.area, id)
	w.guide = [to.x, to.y]
	Run.save(arena)


func finish_quest() -> void:
	var w: Dictionary = arena.world_state()
	var id := _quest_here()
	if not _ok() or id == "":
		return
	var stage: Dictionary = Quests.LIST[id].stages[Quests.chapter(w, id)]
	var reward: Array = Quests.finish(arena.area_def(), w, arena.area, id)
	if reward.is_empty():
		return
	w.amber = int(w.get("amber", 0)) + int(reward[2])
	arena.reward(reward[0], reward[1])
	var words: String = "%s\n(+%d experience, +%d royal jelly, +%d amber.)" % [stage.thanks, reward[0], reward[1], reward[2]]
	if Quests.done(w, id) and Quests.LIST[id].get("main", false):
		var district: int = Quests.LIST[id].district
		arena.reward_twist()
		arena.banner = "%s blooms again!" % Regions.DISTRICTS[district]
		if district < 4 and range(4).all(func(d): return Quests.restored(w, d)):
			arena.reward_twist()
			arena.reward(0, 3)
			arena.banner = "The whole meadow blooms again!"
		arena.banner_t = 5.0
		words += "\nThe district blooms: its creatures return and its enemies lose heart. A twist is yours."
	_after(words)


## The nearest landmark, clearing or puzzle still to be found.
func _unfound():
	var w: Dictionary = arena.world_state()
	var best = null
	for kind in ["landmarks", "clearings", "puzzles"]:
		for one in arena.area_def().finds[kind]:
			if not Discovery.found(w, one.id) and (best == null or one.at.distance_to(arena.me.pos) < best.distance_to(arena.me.pos)):
				best = one.at
	return best


func close() -> void:
	if _ok():
		arena.toggle_pause()
