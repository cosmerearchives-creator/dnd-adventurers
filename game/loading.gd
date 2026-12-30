extends CanvasLayer
## The screen held up while a place is built. It is drawn first, then the work is done behind it.

const Bugs = preload("res://bugs.gd")

const TIPS := [
	"Every strike a boss makes is marked on the ground first.",
	"Press V, or click the right stick, to change how you see the world.",
	"Graphics and comfort settings are in the pause menu.",
	"Foes thrown against rocks and walls are hurt.",
	"Night brings different creatures out.",
	"You attack the way you face. Hold Ctrl to turn without walking.",
	"A villager's goods are paid for in amber.",
]

static var forced := false  # tests turn this on to see it
static var up := false      # one at a time

var title := ""
var work: Callable
var spells: Array = []
var base := "beetle"
var _face: Control


## Whether there is anyone to show it to. Tests and headless runs load at once.
static func wanted() -> bool:
	return not up and (forced or (Game.persist and DisplayServer.get_name() != "headless"))


## Covers the screen, calls `job`, and lifts again.
static func cover(tree: SceneTree, name: String, job: Callable, kit: Array, chassis: String) -> void:
	var screen = load("res://loading.gd").new()
	screen.title = name
	screen.work = job
	screen.spells = kit.duplicate()
	screen.base = chassis
	up = true
	tree.root.add_child(screen)
	screen._run()


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_face = Control.new()
	_face.theme = Game.theme
	_face.mouse_filter = Control.MOUSE_FILTER_STOP  # nothing under it can be pressed
	_face.draw.connect(_paint)
	add_child(_face)
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tip: String = TIPS[randi() % TIPS.size()]
	for line in [[title, 46, Color(1.0, 0.62, 0.25), -200.0], ["Loading...", 24, Color(0.85, 0.8, 0.8), 130.0], [tip, 22, Color(0.7, 0.66, 0.7), 182.0]]:
		var label := Label.new()
		label.text = line[0]
		label.add_theme_font_size_override("font_size", line[1])
		label.add_theme_color_override("font_color", line[2])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_face.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
		label.offset_top = line[3]
		label.offset_bottom = line[3] + line[1] * 1.4


func _paint() -> void:
	var s := _face.size
	_face.draw_rect(Rect2(Vector2.ZERO, s), Color(0.09, 0.05, 0.07))
	if not spells.is_empty():
		Bugs.draw(_face, Bugs.build(spells, base), s / 2.0 + Vector2(0, -12), -PI / 2.0, 1.7, Color(0.4, 0.75, 1.0), sin(Time.get_ticks_msec() * 0.012))


func _process(_delta: float) -> void:
	_face.queue_redraw()


func _run() -> void:
	var began := Time.get_ticks_msec()
	# Two frames, so that it is really on the screen before the work holds everything still.
	await get_tree().process_frame
	await get_tree().process_frame
	if work.is_valid():
		work.call()
	# The first frames of a new place are slow ones too: they are drawn behind the cover.
	await get_tree().process_frame
	await get_tree().process_frame
	while Time.get_ticks_msec() - began < 350:
		await get_tree().process_frame
	var fade := create_tween()
	fade.tween_property(_face, "modulate:a", 0.0, 0.2)
	await fade.finished
	queue_free()


func _exit_tree() -> void:
	up = false
