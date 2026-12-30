extends Control
## The quest journal: what you have taken on, what is waiting and what is done. Press one to follow it.

const UI = preload("res://ui.gd")
const Quests = preload("res://quests.gd")
const Town = preload("res://town.gd")
const Run = preload("res://run.gd")
const Legacy = preload("res://legacy.gd")
const Factions = preload("res://factions.gd")
const Endgame = preload("res://endgame.gd")
const Data = preload("res://data.gd")

var arena


func _ready() -> void:
	theme = Game.theme
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.02, 0.9)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 150)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	column.add_child(UI.label("Quest Journal", 40, Color(1.0, 0.85, 0.45), true))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	_fill(list)
	column.add_child(UI.button("Close", close, 56))
	UI.focus_first.call_deferred(self)


## The long objective, and the rare abilities won along it.
func _road(list: VBoxContainer, w: Dictionary) -> void:
	list.add_child(UI.label("The Withering", 24, Color(0.85, 0.7, 1.0)))
	for step in Endgame.road(w):
		list.add_child(UI.label("  %s  %s" % ["[done]" if step[1] else "[ ]", step[0]], 20, Color(0.65, 0.75, 0.6) if step[1] else Color(0.92, 0.9, 0.85)))
	var rares: Array = Endgame.rares(arena.adv)
	if rares.is_empty():
		return
	list.add_child(UI.label("Rare abilities (press to put on, when nothing is hunting you)", 24, Color(0.85, 0.7, 1.0)))
	for id in rares:
		var ab: Dictionary = Data.ABILITIES[id]
		var on: bool = arena.adv.kits[0][ab.slot] == id
		var b := UI.button("%s%s  (%s)" % ["[on] " if on else "", ab.name, Data.SLOT_NAMES[ab.slot]], func(): pass, 56)
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(func():
			if arena.net == "client":
				arena.online.send_act("equip:" + id)
				b.text = "[asked] " + ab.name
			elif Endgame.equip(arena, id):
				b.text = "[on] %s  (%s)" % [ab.name, Data.SLOT_NAMES[ab.slot]]
			else:
				b.text = "Not now (a fight, or that place is twisted): " + ab.name)
		list.add_child(b)


func _fill(list: VBoxContainer) -> void:
	var w: Dictionary = arena.world_state()
	var land: Dictionary = arena.area_def()
	var known: Array = Quests.journal(w)
	# The other region's stories are listed when you are there, or once they are finished.
	known = known.filter(func(id): return land.get("quests", {}).has(id) or Quests.done(w, id))
	_road(list, w)
	var finished: Array = known.filter(func(id): return Quests.done(w, id))
	for village in land.get("towns", []):  # first chapters are the villages' own troubles
		var i: int = village.i
		if Town.state(w, i) == 1:
			_entry(list, "town %d" % i, "%s's trouble" % village.name, "Help the elder. (Guide: the arrow leads to it.)", village.goal)
	for main in [true, false]:
		var heading := false
		for id in known:
			var def: Dictionary = Quests.LIST[id]
			if def.get("main", false) != main or Quests.done(w, id):
				continue
			if not heading:
				heading = true
				list.add_child(UI.label("Stories of the bloom" if main else "Requests and rumours", 24, Color(0.75, 0.9, 0.6)))
			var title: String = def.name
			if def.stages.size() > 1:
				title += "  (part %d of %d)" % [Quests.chapter(w, id) + (2 if main else 1), def.stages.size() + (1 if main else 0)]
			_entry(list, id, title, Quests.goal_line(land, w, arena.area, id), Quests.target(land, w, arena.area, id))
	if not finished.is_empty():
		list.add_child(UI.label("Finished", 24, Color(0.7, 0.7, 0.65)))
		for id in finished:
			list.add_child(UI.label("  " + Quests.LIST[id].name, 20, Color(0.6, 0.65, 0.55)))
	var f: Dictionary = Factions.state(w)
	list.add_child(UI.label("Factions", 24, Color(0.75, 0.9, 0.6)))
	for who in ["hearth", "column", "swarm"]:
		var value: int = Factions.rep(w, who)
		var held: int = f.holds.values().filter(func(v): return v == who).size()
		var title: String = Factions.HEARTH if who == "hearth" else Factions.COLONIES[who].name
		var line := "  %s: %s (%d)" % [title, Factions.standing(value), value]
		if who != "hearth":
			line += "  ·  holds %d district%s" % [held, "" if held == 1 else "s"]
		list.add_child(UI.label(line, 20, Color(0.9, 0.9, 0.82)))
	if not f.news.is_empty():
		list.add_child(UI.label("Word on the wind", 24, Color(0.75, 0.9, 0.6)))
		for line in f.news:
			list.add_child(UI.label("  " + line, 18, Color(0.75, 0.78, 0.7)))
	var relics: Array = arena.adv.get("relics", [])
	if not relics.is_empty():
		list.add_child(UI.label("Relics (wear two)", 24, Color(0.75, 0.9, 0.6)))
		for id in relics:
			var b := UI.button("", func(): pass, 56)
			b.add_theme_font_size_override("font_size", 22)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.set_meta("relic", id)
			b.pressed.connect(func():
				if arena.net == "client":
					arena.online.send_act("wear:" + id)
				Legacy.wear(arena, id)
				for other in list.get_children():
					if other.has_meta("relic"):
						_name_relic(other))
			_name_relic(b)
			list.add_child(b)
	if list.get_child_count() == 0:
		list.add_child(UI.label("Nothing yet. Visit a village and talk to its people.", 24, Color(0.9, 0.9, 0.85), true))


func _entry(list: VBoxContainer, id: String, title: String, line: String, to: Vector2) -> void:
	var w: Dictionary = arena.world_state()
	var following: bool = w.get("tracked", "") == id
	var b := UI.button("%s%s\n%s" % ["> " if following else "", title, line], follow_quest.bind(id, to), 76)
	b.add_theme_font_size_override("font_size", 22)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	list.add_child(b)


func _name_relic(b: Button) -> void:
	var id: String = b.get_meta("relic")
	var relic: Dictionary = Legacy.RELICS[id]
	b.text = "%s%s: %s" % ["[worn] " if arena.adv.get("worn", []).has(id) else "", relic.name, relic.desc]


## Follows a quest (or stops), and points the arrow at it.
func follow_quest(id: String, to: Vector2) -> void:
	var w: Dictionary = arena.world_state()
	if w.get("tracked", "") == id:
		w.tracked = ""
		w.guide = []
	else:
		w.tracked = id
		w.guide = [to.x, to.y]
	Run.save(arena)
	arena.toggle_pause()


func close() -> void:
	arena.toggle_pause()
