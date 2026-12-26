extends Control
## A bug's stats as bars. Given what the bug is now as well as what it would be, each bar shows the
## difference: green for what a pick adds, red for what it costs. Numbers come from Data.STATS
## through Bugs.stats, so balance changes show up here by themselves.

const Bugs := preload("res://bugs.gd")
const Data := preload("res://data.gd")
## [label, key, the value a full bar stands for]. Footing is the Dragonfly's, shown only when held.
const ROWS := [["HP", "hp", 140.0], ["Speed", "speed", 135.0], ["Damage", "damage", 125.0], ["Footing", "footing", 100.0]]
const FILL := Color(1.0, 0.82, 0.35)
const GAIN := Color(0.4, 0.9, 0.45)
const LOSS := Color(0.95, 0.35, 0.3)
const ROW := 21.0

var now := {}
var was := {}
var across := false  # side by side in one line, for tight screens


func setup(spells: Array, base: String, before: Array = [], before_base: String = "") -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	now = values(spells, base)
	was = values(before, before_base if before_base != "" else base) if not before.is_empty() else now
	var rows := _shown().size()
	custom_minimum_size = Vector2(230.0 * rows, ROW) if across else Vector2(300.0, ROW * rows)
	queue_redraw()


static func values(spells: Array, base: String) -> Dictionary:
	var s := Bugs.stats(spells, base)
	var parts := Bugs.build(spells, base)
	return {"hp": roundf(s.hp), "speed": roundf(s.speed / Data.BASE_SPEED * 100.0),
		"damage": roundf(s.damage * 100.0), "footing": roundf(100.0 * parts.values().count("air") / parts.size())}


## On a card, the description gives up a little size to make room for the bars.
func _ready() -> void:
	for other in get_parent().get_children():
		if other is Label and other.get_theme_font_size("font_size") == 23:
			other.add_theme_font_size_override("font_size", 20)


func _shown() -> Array:
	return ROWS.filter(func(r): return r[1] != "footing" or now.footing > 0.0 or was.footing > 0.0)


func _draw() -> void:
	var font := get_theme_default_font()
	var rows := _shown()
	var width: float = size.x / rows.size() if across else size.x
	for i in rows.size():
		var key: String = rows[i][1]
		var full: float = rows[i][2]
		var at := Vector2(i * width, 0.0) if across else Vector2(0.0, i * ROW)
		var left := at.x + 68.0
		var long := width - 68.0 - 88.0
		var here: float = long * clampf(now[key] / full, 0.0, 1.0)
		var then: float = long * clampf(was[key] / full, 0.0, 1.0)
		var change := int(now[key] - was[key])
		var y := at.y + 6.0
		draw_string(font, Vector2(at.x, at.y + 16.0), rows[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.78, 0.8, 0.86))
		draw_rect(Rect2(left, y, long, 10.0), Color(1, 1, 1, 0.1))
		draw_rect(Rect2(left, y, minf(here, then), 10.0), FILL)
		if change != 0:
			draw_rect(Rect2(left + minf(here, then), y, maxf(absf(here - then), 3.0), 10.0), GAIN if change > 0 else LOSS)
		var text := str(int(now[key])) + ("" if key == "hp" else "%")
		if change != 0:
			text += " %+d" % change
		draw_string(font, Vector2(left + long + 6.0, at.y + 16.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
			Color(1.0, 0.9, 0.55) if change == 0 else (GAIN if change > 0 else LOSS))
