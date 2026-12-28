extends Control
## Pause screen: resume, manual save, load, settings and quit to menu.

signal resume_requested
signal save_requested
signal load_requested
signal menu_requested

const UI = preload("res://scripts/ui/ui_kit.gd")
const SettingsPanel = preload("res://scripts/ui/settings_panel.gd")

var _root: Control
var _status: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.theme()
	var shade = ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var list = UI.dialog(_root, "PAUSED")
	UI.button(list, "Resume", func(): resume_requested.emit())
	UI.button(list, "Save game", func(): save_requested.emit())
	UI.button(list, "Load last save", func(): load_requested.emit())
	UI.button(list, "Settings", _open_settings)
	UI.button(list, "Main menu", func(): menu_requested.emit())
	_status = UI.label(list, "", 18, UI.MONEY)
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and _root.visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		resume_requested.emit()


func set_status(text: String) -> void:
	_status.text = text


func _open_settings() -> void:
	_root.visible = false
	var panel = SettingsPanel.new()
	add_child(panel)
	panel.closed.connect(func():
		panel.queue_free()
		_root.visible = true)
