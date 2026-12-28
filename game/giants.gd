extends RefCounted
## The giant map creatures (ant queen, weaver, king crab, titan beetle), put together from sprites of
## their models. Without them (headless) callers draw the old shapes.

const Art3D = preload("res://art3d.gd")


static func has() -> bool:
	return load("res://bugs.gd").atlas != null


static func _stamp(c: CanvasItem, key: String, xf: Transform2D, light: Color) -> void:
	load("res://bugs.gd")._stamp(c, key, xf, light)


## A solid part, centred at `at` in `base`'s space. `size` is measured before turning; a zero side
## keeps the picture's own shape and a negative width mirrors it.
static func part(c: CanvasItem, base: Transform2D, key: String, at: Vector2, size: Vector2,
		angle: float = 0.0, light: Color = Color.WHITE) -> void:
	var cell: Rect2 = Art3D.CELLS["boss_" + key]
	var k := Vector2(size.x / cell.size.x, size.y / cell.size.y)
	if size.x == 0.0:
		k = Vector2(k.y, k.y)
	elif size.y == 0.0:
		k = Vector2(k.x, absf(k.x))
	var xf := base * Transform2D(angle, at) * Transform2D(Vector2(k.x, 0), Vector2(0, k.y), Vector2.ZERO)
	_stamp(c, "boss_" + key, xf * Transform2D(0.0, -cell.get_center()), light)


## A limb from `root` to `tip`, bent towards `bend`. `rest` is the length it was made for: it sets the
## thickness, so a stretched arm gets longer without getting fatter.
static func limb(c: CanvasItem, base: Transform2D, key: String, root: Vector2, tip: Vector2, bend: Vector2,
		rest: float = 0.0, light: Color = Color.WHITE) -> void:
	var run := tip - root
	var long := run.length()
	var thick: float = (rest if rest > 0.0 else long) / 100.0
	# The sprite bends towards -y.
	if run.cross(bend - root) > 0.0:
		thick = -thick
	var xf := base * Transform2D(run.angle(), (root + tip) / 2.0) * Transform2D(Vector2(long / 100.0, 0), Vector2(0, thick), Vector2.ZERO)
	_stamp(c, "boss_" + key, xf, light)
