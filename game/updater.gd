extends Node
## Keeps the Windows game up to date from the GitHub releases, the way the Android app does.
## It asks for update.json, and if a newer version is out, downloads the Windows zip, swaps the
## running exe for the new one (Windows lets you rename an exe that is running) and starts it.

signal changed

const REPO := "cosmerearchives-creator/dnd-adventurers"
const BASE := "https://github.com/" + REPO + "/releases/latest/download/"

var state := "idle"   # idle, checking, current, found, downloading, installed, failed
var found_version := ""
var message := ""
var current_version := ""
var install_exe := ""        # the exe to replace; the running one unless a test says otherwise
var relaunch := true
var meta: Dictionary = {}
var _http: HTTPRequest
var _zip_path := "user://update.zip"


func _init() -> void:
	current_version = str(ProjectSettings.get_setting("application/config/version", "0"))
	install_exe = OS.get_executable_path()


## Only an exported Windows build updates itself; the editor and the browser never do.
static func supported() -> bool:
	return OS.has_feature("windows") and OS.has_feature("template")


## Leftovers of the last update: the old exe is out of the way once the new one is running.
static func tidy() -> void:
	var old := OS.get_executable_path() + ".old"
	if FileAccess.file_exists(old):
		DirAccess.remove_absolute(old)


static func parts(v: String) -> Array:
	var out: Array = []
	for bit in v.split("."):
		out.append(int(bit))
	while out.size() < 3:
		out.append(0)
	return out


static func is_newer(candidate: String, current: String) -> bool:
	var a := parts(candidate)
	var b := parts(current)
	for i in 3:
		if a[i] != b[i]:
			return a[i] > b[i]
	return false


func check() -> void:
	if state == "checking" or state == "downloading":
		return
	state = "checking"
	_http = HTTPRequest.new()
	add_child(_http)
	_http.request_completed.connect(_checked)
	if _http.request(BASE + "update.json") != OK:
		_fail("Could not reach GitHub.")


func _checked(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_http.queue_free()
	var data = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
	if typeof(data) != TYPE_DICTIONARY:
		_fail("Could not read the latest release.")
		return
	meta = data
	var latest: String = str(meta.get("versionName", ""))
	if latest == "" and meta.has("versionCode"):
		# Releases before this one only told the phone a number, like 170 for 1.7.0.
		var n := int(meta.versionCode)
		latest = "%d.%d.%d" % [n / 100, (n / 10) % 10, n % 10]
	if latest != "" and is_newer(latest, current_version):
		found_version = latest
		state = "found"
		message = "Update available: %s" % latest
	else:
		state = "current"
		message = "Up to date."
	changed.emit()


func install() -> void:
	if state != "found":
		return
	state = "downloading"
	message = "Downloading %s..." % found_version
	changed.emit()
	_http = HTTPRequest.new()
	_http.download_file = _zip_path
	add_child(_http)
	_http.request_completed.connect(_downloaded)
	if _http.request(BASE + "CinderCircle-Windows.zip") != OK:
		_fail("Could not start the download.")


func _process(_delta: float) -> void:
	if state == "downloading" and is_instance_valid(_http):
		var mb := _http.get_downloaded_bytes() / 1048576.0
		var total := _http.get_body_size()
		var text := "Downloading %s... %.0f MB" % [found_version, mb]
		if total > 0:
			text = "Downloading %s... %d%%" % [found_version, int(100.0 * _http.get_downloaded_bytes() / total)]
		if text != message:
			message = text
			changed.emit()


func _downloaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_http.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail("The download did not finish.")
		return
	state = "installing"
	message = "Installing..."
	changed.emit()
	var path := ProjectSettings.globalize_path(_zip_path)
	var want: String = str(meta.get("windows_sha256", ""))
	if want != "" and FileAccess.get_sha256(path) != want:
		_fail("The download was damaged. Try again.")
		return
	var zip := ZIPReader.new()
	if zip.open(path) != OK:
		_fail("Could not open the download.")
		return
	var inside := ""
	for f in zip.get_files():
		if f.to_lower().ends_with(".exe"):
			inside = f
			break
	if inside == "":
		zip.close()
		_fail("The download had no game in it.")
		return
	var bytes := zip.read_file(inside)
	zip.close()
	DirAccess.remove_absolute(path)
	var fresh := install_exe + ".new"
	var out := FileAccess.open(fresh, FileAccess.WRITE)
	if out == null:
		_fail("The game's folder cannot be written to. Move the game out of Program Files.")
		return
	out.store_buffer(bytes)
	out.close()
	var old := install_exe + ".old"
	if FileAccess.file_exists(old):
		DirAccess.remove_absolute(old)
	if FileAccess.file_exists(install_exe) and DirAccess.rename_absolute(install_exe, old) != OK:
		DirAccess.remove_absolute(fresh)
		_fail("Could not replace the running game.")
		return
	if DirAccess.rename_absolute(fresh, install_exe) != OK:
		DirAccess.rename_absolute(old, install_exe)
		_fail("Could not put the new game in place.")
		return
	state = "installed"
	message = "Updated to %s. Restarting..." % found_version
	changed.emit()
	if relaunch:
		OS.create_process(install_exe, [])
		get_tree().quit()


func _fail(text: String) -> void:
	state = "failed"
	message = text
	if is_instance_valid(_http):
		_http.queue_free()
	changed.emit()
