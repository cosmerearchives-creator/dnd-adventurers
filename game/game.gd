extends Node
## Autoload "Game": permanent save data and the shared UI theme.

const Data = preload("res://data.gd")
const SAVE_PATH := "user://save.json"

var data := {}
var theme: Theme
var persist := true  # false during headless balance tests


func _ready() -> void:
	load_save()
	theme = _make_theme()


func _defaults() -> Dictionary:
	return {"gold": 0, "unlocked": 1, "cleared": {}, "perm": {}, "last_class": "swordsman"}


func load_save() -> void:
	data = _defaults()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		for k in parsed:
			data[k] = parsed[k]


func save() -> void:
	if not persist:
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()


func gold() -> int:
	return int(data.gold)


func add_gold(amount: int) -> void:
	data.gold = gold() + maxi(0, amount)
	save()


func unlocked() -> int:
	return clampi(int(data.unlocked), 1, Data.level_count())


func perm_rank(id: String) -> int:
	return int(data.perm.get(id, 0))


func perm_cost(id: String) -> int:
	var u := Data.perm(id)
	return int(round(float(u.cost) * pow(float(u.growth), perm_rank(id))))


func buy_perm(id: String) -> bool:
	var u := Data.perm(id)
	var cost := perm_cost(id)
	if perm_rank(id) >= int(u.max) or gold() < cost:
		return false
	data.gold = gold() - cost
	data.perm[id] = perm_rank(id) + 1
	save()
	return true


func mark_cleared(level: int, class_id: String) -> void:
	var key := str(level)
	var list: Array = data.cleared.get(key, [])
	if not list.has(class_id):
		list.append(class_id)
	data.cleared[key] = list
	data.unlocked = maxi(unlocked(), mini(level + 2, Data.level_count()))
	save()


func cleared_by(level: int) -> Array:
	return data.cleared.get(str(level), [])


func _box(bg: Color, border: Color, radius: int = 16) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(3)
	b.set_corner_radius_all(radius)
	b.content_margin_left = 18
	b.content_margin_right = 18
	b.content_margin_top = 12
	b.content_margin_bottom = 12
	return b


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 28
	var edge := Color(0.42, 0.5, 0.7)
	t.set_stylebox("normal", "Button", _box(Color(0.15, 0.17, 0.24), edge))
	t.set_stylebox("hover", "Button", _box(Color(0.19, 0.22, 0.31), edge))
	t.set_stylebox("pressed", "Button", _box(Color(0.28, 0.33, 0.48), Color(0.75, 0.85, 1.0)))
	t.set_stylebox("disabled", "Button", _box(Color(0.1, 0.1, 0.13), Color(0.22, 0.24, 0.3)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color(0.95, 0.96, 1.0))
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.52, 0.58))
	t.set_stylebox("panel", "PanelContainer", _box(Color(0.12, 0.13, 0.18), Color(0.25, 0.28, 0.38)))
	t.set_color("font_color", "Label", Color(0.93, 0.94, 0.98))
	t.set_constant("separation", "VBoxContainer", 16)
	t.set_constant("separation", "HBoxContainer", 16)
	return t
