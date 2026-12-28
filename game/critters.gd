extends RefCounted
## The small wild ants, wasps and spiders, stamped from sprites of the 3D models. Without them
## (headless) callers draw the old shapes. Sizes are per drawing unit of the model, about 135 long.


static func has() -> bool:
	return load("res://bugs.gd").atlas != null


## Legs under, the rest over. `walk` rocks the legs; `light` tints the whole creature.
static func _xf(p: Vector2, angle: float, k: float, middle: float) -> Transform2D:
	return Transform2D(angle + PI / 2.0, Vector2(k, k), 0.0, p) * Transform2D(0.0, Vector2(0, -middle))


static func _put(c: CanvasItem, key: String, xf: Transform2D, light: Color) -> void:
	load("res://bugs.gd")._stamp(c, key, xf, light)


static func ant(c: CanvasItem, p: Vector2, angle: float, color: Color, k: float, walk: float, jaws: bool = false) -> void:
	var xf := _xf(p, angle, k, 8.0)
	_put(c, "critter_ant/legs", xf * Transform2D(sin(walk) * 0.12, Vector2.ZERO), color)
	if jaws:
		_put(c, "critter_ant/jaws", xf, Color.WHITE)
	_put(c, "critter_ant/top", xf, color)
	c.draw_set_transform(Vector2.ZERO)


static func wasp(c: CanvasItem, p: Vector2, angle: float, k: float, time: float) -> void:
	var xf := _xf(p, angle, k, -2.0)
	_put(c, "critter_wasp/legs", xf * Transform2D(sin(time * 9.0) * 0.08, Vector2.ZERO), Color.WHITE)
	_put(c, "critter_wasp/top", xf, Color.WHITE)
	var beat: float = 0.78 + 0.22 * sin(time * 40.0)
	_put(c, "critter_wasp/wings", xf * Transform2D(0.0, Vector2(beat, 1.0), 0.0, Vector2.ZERO), Color(1, 1, 1, 0.8))
	c.draw_set_transform(Vector2.ZERO)


static func spider(c: CanvasItem, p: Vector2, angle: float, k: float, walk: float, light: Color = Color.WHITE) -> void:
	var xf := _xf(p, angle, k, 2.0)
	_put(c, "critter_spider/legs", xf * Transform2D(sin(walk) * 0.1, Vector2.ZERO), light)
	_put(c, "critter_spider/top", xf, light)
	c.draw_set_transform(Vector2.ZERO)
