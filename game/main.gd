extends Control

func _ready() -> void:
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 24)
	center.add_child(menu)
	var title := Label.new()
	title.text = "Stickman Swordsman\nand Sorcerers"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	menu.add_child(title)
	var version := Label.new()
	version.text = "Version 0.1.0"
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(version)
	var button := Button.new()
	button.text = "Check for Updates"
	button.custom_minimum_size.y = 72
	menu.add_child(button)
	button.pressed.connect(func():
		if OS.has_feature("web"):
			JavaScriptBridge.eval("if(window.DnDAndroid) window.DnDAndroid.checkForUpdates();")
		else:
			version.text = "Updates are available in the Android app."
	)
