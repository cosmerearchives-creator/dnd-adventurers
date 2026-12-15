extends Node2D
## A canvas layer drawn by a callable. Godot keeps what it draws until `queue_redraw()`, so
## things that change rarely (lava, the platform) live in their own layer instead of being
## rebuilt every frame with the fast-moving parts.

var painter: Callable


func _draw() -> void:
	if painter.is_valid():
		painter.call(self)
