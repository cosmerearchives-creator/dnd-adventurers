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


## What each graphics quality draws. High is everything; `reach` is how far (metres) loose scenery shows in the close views, 0 for all of it.
const QUALITY := [
	{"name": "Low", "msaa": false, "shadows": false, "paint": 0.6, "relief": false, "lod": 4.0, "reach": 34.0},
	{"name": "Medium", "msaa": false, "shadows": true, "paint": 0.8, "relief": true, "lod": 2.0, "reach": 50.0},
	{"name": "High", "msaa": true, "shadows": true, "paint": 1.0, "relief": true, "lod": 1.0, "reach": 0.0},
]
const PLANT_SHARE := [1.0, 0.6, 0.3]
const FOV := [62.0, 72.0, 84.0]

var look_rev := 0  # goes up when a setting changes what is drawn


## Where a setting stands, as the number of the choice in settings.gd.
func choice(key: String) -> int:
	var usual := 0
	if key == "quality":
		usual = 1 if OS.has_feature("mobile") or OS.has_feature("web") else 2
	elif key == "fov":
		usual = 1
	var most := 3 if key in ["quality", "plants", "fov"] else 2
	return clampi(int(data.get(key, usual)), 0, most - 1)


func choose(key: String, value: int) -> void:
	data[key] = value
	look_rev += 1
	save()


func graphics() -> Dictionary:
	return QUALITY[choice("quality")]


func plant_share() -> float:
	return PLANT_SHARE[choice("plants")]


# ------------------------------------------------- the sounds of a place
var mix := {"wind": 0.0, "cricket": 0.0, "rain": 0.0, "drip": 0.0}  # how loud each should be, 0..1
var _beds := {}
var _mix_age := 1.0


## Called every frame by whoever has a place to be heard; it dies away when the calls stop.
func ambience(levels: Dictionary) -> void:
	_mix_age = 0.0
	for k in mix:
		mix[k] = float(levels.get(k, 0.0))


func _process(delta: float) -> void:
	_mix_age += delta
	var on: bool = data.sound and choice("ambience") == 0 and persist
	for k in mix:
		var want: float = mix[k] if on and _mix_age < 0.3 else 0.0
		if not _beds.has(k):
			if want <= 0.0:
				continue
			var p := AudioStreamPlayer.new()
			p.stream = _bed(k)
			p.volume_db = -60.0
			add_child(p)
			p.play()
			_beds[k] = [p, 0.0]
		var bed: Array = _beds[k]
		bed[1] = move_toward(bed[1], want, delta * 0.6)
		var player: AudioStreamPlayer = bed[0]
		player.volume_db = linear_to_db(maxf(bed[1], 0.001))
		if bed[1] <= 0.0 and want <= 0.0:
			player.queue_free()
			_beds.erase(k)


## Four seconds of a place, made here and looped.
func _bed(kind: String) -> AudioStreamWAV:
	var rate := 22050
	var count := rate * 4
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var low := 0.0
	var drop := 0.0
	var pitch := 0.0
	for i in count:
		var t := float(i) / rate
		var v := 0.0
		match kind:
			"wind":
				low += (rng.randf_range(-1.0, 1.0) - low) * 0.03
				v = low * (0.55 + 0.35 * sin(TAU * t / 4.0) + 0.1 * sin(TAU * t * 1.25)) * 0.55
			"rain":
				low += (rng.randf_range(-1.0, 1.0) - low) * 0.45
				v = low * 0.16 + (rng.randf_range(-0.35, 0.35) if rng.randf() < 0.002 else 0.0)
			"cricket":
				var chirp := 1.0 if fposmod(t, 0.8) < 0.36 and fposmod(t, 0.06) < 0.035 else 0.0
				var other := 1.0 if fposmod(t + 0.45, 1.3333333) < 0.22 and fposmod(t, 0.05) < 0.03 else 0.0
				v = sin(TAU * 4200.0 * t) * chirp * 0.07 + sin(TAU * 3550.0 * t) * other * 0.04
			"drip":
				if i % (rate * 4 / 5) == rate / 3:
					drop = 1.0
					pitch = rng.randf_range(700.0, 1300.0)
				drop *= 0.9985
				v = sin(TAU * pitch * t) * drop * 0.14
		# The ends are faded a little so that the loop does not click.
		v *= minf(1.0, mini(i, count - 1 - i) / 600.0)
		bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	return wav


func load_save() -> void:
	# The save itself, else the one before it, else one that was never put in place.
	for path in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".pending"]:
		var parsed = read_save(path)
		if parsed is Dictionary:
			for k in parsed:
				data[k] = parsed[k]
			return
		if path == SAVE_PATH and FileAccess.file_exists(path):
			# Keep what could not be read: the next save would otherwise write over it.
			DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".broken"))
			push_warning("The save could not be read; using the one before it.")


func read_save(path: String):
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	return json.data if json.parse(FileAccess.get_file_as_string(path)) == OK else null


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
	# The save that was good until now stays beside the new one.
	if complete and read_save(path) != null:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak"))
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
