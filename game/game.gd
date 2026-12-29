extends Node
## Autoload "Game": saved records, the UI theme and the sound effects.

const SAVE_PATH := "user://kickin_save.json"

const Bugs = preload("res://bugs.gd")

var data := {"best_round": 0, "wins": 0, "sound": true, "adventure": {}, "great_wilds": {}, "ai": 1, "gyro": false, "race": true}
var theme: Theme
var persist := true  # false during automated tests
var _sounds := {}
var _players: Array = []
var _last := {}
var _next := 0


func _ready() -> void:
	load_save()
	_add_pad_menu_buttons()
	# Paint the bug parts once, so each is a single quad from then on. See bugs.gd.
	Bugs.bake(self)
	theme = _make_theme()
	_sounds = {
		"rustle": _tone(185.0, 212.0, 0.36, 0.18, 0.08),
		"buzz": _tone(208.0, 268.0, 0.48, 0.24, 0.19),
		"cast": _tone(520.0, 880.0, 0.09, 0.0, 0.16),
		"hit": _tone(220.0, 90.0, 0.10, 0.5, 0.25),
		"boom": _tone(120.0, 40.0, 0.35, 0.7, 0.35),
		"die": _tone(360.0, 70.0, 0.30, 0.2, 0.25),
		"pick": _tone(660.0, 990.0, 0.14, 0.0, 0.22),
		"win": _tone(440.0, 880.0, 0.45, 0.0, 0.25),
		"lose": _tone(300.0, 110.0, 0.6, 0.0, 0.25),
	}
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


## Godot's menu actions, with the controller's buttons added where they are missing.
func _add_pad_menu_buttons() -> void:
	var buttons := {"ui_accept": JOY_BUTTON_A, "ui_cancel": JOY_BUTTON_B, "ui_up": JOY_BUTTON_DPAD_UP,
		"ui_down": JOY_BUTTON_DPAD_DOWN, "ui_left": JOY_BUTTON_DPAD_LEFT, "ui_right": JOY_BUTTON_DPAD_RIGHT}
	for action in buttons:
		var e := InputEventJoypadButton.new()
		e.button_index = buttons[action]
		e.device = -1
		if not InputMap.action_has_event(action, e):
			InputMap.action_add_event(action, e)
	var sticks := {"ui_up": [JOY_AXIS_LEFT_Y, -1.0], "ui_down": [JOY_AXIS_LEFT_Y, 1.0],
		"ui_left": [JOY_AXIS_LEFT_X, -1.0], "ui_right": [JOY_AXIS_LEFT_X, 1.0]}
	for action in sticks:
		var m := InputEventJoypadMotion.new()
		m.axis = sticks[action][0]
		m.axis_value = sticks[action][1]
		m.device = -1
		if not InputMap.action_has_event(action, m):
			InputMap.action_add_event(action, m)


## A short synthesised sound: a pitch sweep mixed with noise.
func _tone(from: float, to: float, length: float, noise: float, volume: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * length)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(from)
	for i in count:
		var k := float(i) / count
		phase += TAU * lerpf(from, to, k) / rate
		var v := sin(phase) * (1.0 - noise) + rng.randf_range(-1.0, 1.0) * noise
		v *= (1.0 - k) * minf(1.0, i / 150.0) * volume
		bytes.encode_s16(i * 2, int(v * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	return wav


var ear := Vector2.ZERO  # where the listener is: sounds fade with distance from here
var tapping := false
var tap: Array = []


const SOUND_RANGE := 1500.0  # farther than this from the listener, a sound is not heard


## `at` is where it happened (Vector2.INF: everywhere, such as a menu sound). It fades with distance from `ear`.
func sfx(sound: String, at: Vector2 = Vector2.INF) -> void:
	if tapping and tap.size() < 40 and not tap.any(func(e): return e[0] == sound and (e[1] as Vector2).distance_to(at) < 60.0 if at != Vector2.INF and e[1] != Vector2.INF else e[0] == sound and e[1] == at):
		tap.append([sound, at])  # an online host passes what it plays on to its friends
	if not data.sound or not persist:
		return
	var gain := 1.0
	if at != Vector2.INF:
		gain = pow(clampf(1.0 - at.distance_to(ear) / SOUND_RANGE, 0.0, 1.0), 1.5)
		if gain < 0.04:
			return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(sound, 0)) < 60:
		return
	_last[sound] = now
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sounds[sound]
	p.volume_db = linear_to_db(gain)
	p.play()


func load_save() -> void:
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
	if not _store(SAVE_PATH, data):
		push_warning("Could not save progress.")


# Frequent exploration checkpoints should never truncate the previous save
# when a write fails (for example when a phone runs out of space).
func _store(path: String, state: Dictionary) -> bool:
	var pending := path + ".pending"
	var f := FileAccess.open(pending, FileAccess.WRITE)
	if f == null:
		return false
	var bytes := JSON.stringify(state).to_utf8_buffer()
	f.store_buffer(bytes)
	f.flush()
	var complete := f.get_error() == OK and f.get_length() == bytes.size()
	f.close()
	return complete and DirAccess.rename_absolute(ProjectSettings.globalize_path(pending), ProjectSettings.globalize_path(path)) == OK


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
	var edge := Color(0.75, 0.45, 0.3)
	t.set_stylebox("normal", "Button", _box(Color(0.19, 0.13, 0.15), edge))
	t.set_stylebox("hover", "Button", _box(Color(0.27, 0.17, 0.17), Color(1.0, 0.65, 0.35)))
	t.set_stylebox("pressed", "Button", _box(Color(0.42, 0.24, 0.18), Color(1.0, 0.8, 0.5)))
	var ring := _box(Color(0, 0, 0, 0), Color(1.0, 0.95, 0.6))
	ring.draw_center = false
	ring.set_border_width_all(6)
	ring.set_expand_margin_all(3)
	t.set_stylebox("focus", "Button", ring)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_color", "Button", Color(1.0, 0.95, 0.9))
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_constant("separation", "VBoxContainer", 16)
	t.set_constant("separation", "HBoxContainer", 16)
	return t
