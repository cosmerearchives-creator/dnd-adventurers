extends Control
## The Trader Snail's offers and the Molting Stone's: both change your bug for the rest of the run.

const Data = preload("res://data.gd")
const Bugs = preload("res://bugs.gd")
const UI = preload("res://ui.gd")
const Run = preload("res://run.gd")

const WAIT := 0.6  # a held or hammered attack button must not choose for you

var arena
var t := 0.0
var done := false
var body: VBoxContainer


func _ready() -> void:
	theme = Game.theme
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.03, 0.78)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body = VBoxContainer.new()
	body.custom_minimum_size.x = 1100
	center.add_child(body)
	if arena.overlay == "snail":
		_snail()
	else:
		_stone()


func _process(delta: float) -> void:
	t += delta


func _heading(title: String, line: String) -> HBoxContainer:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	body.add_child(UI.label(title, 44, Color(1.0, 0.62, 0.25), true))
	body.add_child(UI.label(line, 24, Color(0.9, 0.82, 0.8), true))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(row)
	return row


func _last(text: String, callback: Callable) -> void:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 460
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(box)
	box.add_child(UI.button(text, callback, 64))


func _snail() -> void:
	var row := _heading("The Trader Snail", "One trade. Pay 2 Royal Jelly for a twist or %d%% of max health for anything else." % roundi(Run.TOLL * 100.0))
	var full: bool = Run.open_slots(arena.adv).is_empty()
	var part := UI.card("Parts", "It has none you could use now." if full else "Three to choose from, for a place you have not filled.", Color(0.6, 1.0, 0.6), 240, _trade.bind("part"))
	part.disabled = full
	var grow := UI.card("Growth", "Your shell cracks at once: one more molt.", Color(1.0, 0.8, 0.45), 240, _trade.bind("growth"))
	var jelly := UI.card("Royal jelly", "%d helpings. Spend one to reroll a molt or twist." % Run.JELLY, Color(1.0, 0.95, 0.7), 240, _trade.bind("jelly"))
	var twist := UI.card("Twist", "Spend 2 Royal Jelly instead of health. Choose a permanent twist when safe.", Color("ffce64"),240,_trade.bind("twist"))
	twist.disabled = arena.adv.jelly < 2
	for card in [part, grow, jelly, twist]:
		card.custom_minimum_size.x = 280
		row.add_child(card)
	_last("Keep your shell", _close)


func _trade(what: String) -> void:
	if t < WAIT or done:
		return
	Run.trade(arena, what, arena.spot_ref.at + Vector2(0, 150))
	_used()


func _stone() -> void:
	var row := _heading("The Molting Stone", "It can change one part you carry into another bug's. Twisted parts are locked. Growth stays. It works once.")
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 620
	column.add_theme_constant_override("separation", 5)  # all seven must fit
	row.add_child(column)
	for slot in Data.SLOTS:
		var id: String = arena.adv.kits[0][slot]
		if id == "" or arena.adv.twists[slot] != "":
			continue
		var b := UI.button("%s: %s%s" % [Data.SLOT_NAMES[slot], Data.ABILITIES[id].name, "  (upgraded)" if int(arena.adv.levels[0][slot]) > 1 else ""], _choose.bind(slot), 46)
		b.add_theme_font_size_override("font_size", 26)
		b.add_theme_color_override("font_color", Data.element_color(Data.ABILITIES[id].el) if Data.ABILITIES[id].el != "" else Color(0.8, 0.95, 1.0))
		column.add_child(b)
	_last("Leave it", _close)


func _choose(slot: int) -> void:
	if t < WAIT or done:
		return
	t = 0.0
	var row := _heading("Change %s into" % Data.ABILITIES[arena.adv.kits[0][slot]].name, "Upgraded, as it is now." if int(arena.adv.levels[0][slot]) > 1 else "It works once.")
	var choices: Array = Run.swaps(arena.adv, slot)
	var many: bool = choices.size() > 4  # with bugs unlocked there can be ten
	var grid := GridContainer.new()
	grid.columns = 4
	if many:
		row.add_child(grid)
	for id in choices:
		var ab: Dictionary = Data.ABILITIES[id]
		var card := UI.card(ab.name, "%s part\n%s" % [Data.BUGS[ab.el], ab.desc], Data.element_color(ab.el), 160 if many else 380, _swap.bind(slot, id))
		card.custom_minimum_size.x = 272 if many else 355
		if many:
			grid.add_child(card)
			continue
		var spells: Array = arena.adv.kits[0].duplicate()
		spells[slot] = id
		var demo := Control.new()
		demo.set_script(preload("res://abilitydemo.gd"))
		demo.setup(id, Bugs.build(spells, arena.me.base))
		var column: VBoxContainer = card.get_meta("content").get_child(0)
		column.add_child(demo)
		column.move_child(demo, 1)
		row.add_child(card)
	_last("Back", func():
		_stone()
		UI.focus_first(self))
	UI.focus_first(self)


func _swap(slot: int, id: String) -> void:
	if t < WAIT or done:
		return
	Run.swap(arena, slot, id)
	_used()


func _used() -> void:
	arena.use_spot(arena.spot_ref)
	_close()


func _close() -> void:
	if not done and t >= WAIT:
		done = true
		arena.toggle_pause()
