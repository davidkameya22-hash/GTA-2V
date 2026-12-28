extends Control
## Graphics, audio and controls. Used by the main menu and the pause menu.

signal closed

const UI = preload("res://scripts/ui/ui_kit.gd")

var _waiting: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.theme()
	_show_main()


func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()


func _show_main() -> void:
	_clear()
	_waiting = ""
	var list = UI.dialog(self, "SETTINGS")
	var quality: Button = UI.button(list, "", func(): pass)
	quality.text = "Graphics: " + str(Settings.preset()["name"])
	quality.pressed.connect(func():
		Settings.quality = (Settings.quality + 1) % Settings.PRESETS.size()
		quality.text = "Graphics: " + str(Settings.preset()["name"])
		Settings.save_settings())
	_slider(list, "Master volume", 0.0, 1.0, Settings.master_volume, func(v): Settings.master_volume = v)
	_slider(list, "Effects volume", 0.0, 1.0, Settings.sfx_volume, func(v): Settings.sfx_volume = v)
	_slider(list, "Camera sensitivity", 0.2, 3.0, Settings.mouse_sensitivity, func(v): Settings.mouse_sensitivity = v)
	UI.button(list, "Art layers", _show_layers)
	UI.button(list, "Controls", _show_controls)
	UI.button(list, "Back", func(): closed.emit())


func _slider(list: VBoxContainer, text: String, low: float, high: float, value: float, apply: Callable) -> void:
	UI.label(list, text, 18)
	var s = HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(340, 30)
	s.value_changed.connect(func(v):
		apply.call(v)
		Settings.save_settings())
	list.add_child(s)


func _show_layers() -> void:
	_clear()
	var list = UI.dialog(self, "ART LAYERS")
	for key in Settings.layers:
		var b = UI.button(list, "", func(): pass)
		b.text = "%s: %s" % [key.capitalize(), "On" if Settings.layers[key] else "Off"]
		b.pressed.connect(func():
			Settings.layers[key] = not Settings.layers[key]
			b.text = "%s: %s" % [key.capitalize(), "On" if Settings.layers[key] else "Off"]
			Settings.save_settings())
	UI.button(list, "Back", _show_main)


func _show_controls() -> void:
	_clear()
	var list = UI.dialog(self, "CONTROLS")
	UI.label(list, "Select an action, then press a key. Gamepad is also supported.", 16)
	var grid = GridContainer.new()
	grid.columns = 2
	list.add_child(grid)
	for action in Settings.ACTIONS:
		var b = UI.button(grid, "%s: %s" % [Settings.ACTIONS[action][0], Settings.key_name(action)], _wait_for.bind(action))
		b.custom_minimum_size = Vector2(380, 40)
		b.add_theme_font_size_override("font_size", 18)
	UI.button(list, "Reset to defaults", func():
		Settings.reset_bindings()
		_show_controls())
	UI.button(list, "Back", _show_main)


func _wait_for(action: String) -> void:
	_waiting = action
	get_viewport().gui_release_focus()


func _input(event: InputEvent) -> void:
	if _waiting != "" and event is InputEventKey and event.pressed and not event.echo:
		var action = _waiting
		_waiting = ""
		get_viewport().set_input_as_handled()
		if event.physical_keycode != KEY_ESCAPE or action == "pause":
			Settings.rebind(action, event.physical_keycode)
		_show_controls()
