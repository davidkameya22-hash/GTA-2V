extends Control
## Full-screen story pages. The game waits until they are read.

signal closed

const UI = preload("res://scripts/ui/ui_kit.gd")

var _pages: Array = []
var _title: Label
var _body: Label
var _opened: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.theme()
	var shade = ColorRect.new()
	shade.color = Color(0.02, 0.01, 0.04, 0.93)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centre = CenterContainer.new()
	add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	centre.add_child(box)
	_title = UI.label(box, "", 40, UI.ACCENT)
	_body = UI.label(box, "", 25)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(760, 0)
	UI.button(box, "Continue", advance)
	visible = false


## pages: [[title, text], ...]
func open(pages: Array) -> void:
	_pages = pages.duplicate()
	_opened = Time.get_ticks_msec()
	visible = true
	_show()


func _show() -> void:
	var page = _pages.pop_front()
	_title.text = str(page[0])
	_body.text = str(page[1])
	_body.modulate.a = 0.0
	create_tween().tween_property(_body, "modulate:a", 1.0, 0.8)


func advance() -> void:
	if _pages.is_empty():
		visible = false
		closed.emit()
	else:
		_show()


func _unhandled_input(event: InputEvent) -> void:
	if visible and Time.get_ticks_msec() - _opened > 400 and (event.is_action_pressed("interact") or event.is_action_pressed("jump") or event.is_action_pressed("pause")):
		advance()
		get_viewport().set_input_as_handled()
