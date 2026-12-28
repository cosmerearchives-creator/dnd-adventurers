extends RefCounted
## Plants and landmarks drawn with sprites of their 3D models. Without them (headless) callers draw the old shapes.

const Art3D = preload("res://art3d.gd")


static func has() -> bool:
	return load("res://bugs.gd").atlas != null


## The model `name` centred on `at`, `size` across and tall before turning. A zero side keeps the
## picture's own shape; a negative width mirrors it.
static func put(c: CanvasItem, name: String, at: Vector2, size: Vector2, angle: float = 0.0, light: Color = Color.WHITE) -> void:
	var key := "prop_%s/top" % name
	var cell: Rect2 = Art3D.CELLS[key]
	var k := Vector2(size.x / cell.size.x, size.y / cell.size.y)
	if size.x == 0.0:
		k = Vector2(k.y, k.y)
	elif size.y == 0.0:
		k = Vector2(k.x, absf(k.x))
	var xf := Transform2D(angle, at) * Transform2D(Vector2(k.x, 0), Vector2(0, k.y), Vector2.ZERO) * Transform2D(0.0, -cell.get_center())
	load("res://bugs.gd")._stamp(c, key, xf, light)
	c.draw_set_transform(Vector2.ZERO)
