extends Control
## Animated stickman used on menu screens.

const Stick = preload("res://stickman.gd")

var color := Color(0.95, 0.95, 1.0)
var accent := Color.WHITE
var weapon := "sword"
var figure_scale := 2.2
var phase := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	phase = randf() * TAU


func _process(delta: float) -> void:
	phase += delta * 5.0
	queue_redraw()


func _draw() -> void:
	var hip := Vector2(size.x * 0.5, size.y * 0.55 + sin(phase * 2.0) * 2.0)
	Stick.draw(self, hip, figure_scale, color, phase, false, Vector2(1, -0.25), weapon, sin(phase) * 0.35, accent)
