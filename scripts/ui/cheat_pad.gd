extends Control
## On-screen pad for button codes. The game is paused while it is open.

signal entered(code: String)
signal closed

const UI = preload("res://scripts/ui/ui_kit.gd")
const Cheats = preload("res://scripts/cheats/cheats.gd")
const SHOW = {"U": "▲", "D": "▼", "L": "◄", "R": "►", "A": "LB", "B": "RB"}
const KEYS = {KEY_UP: "U", KEY_W: "U", KEY_DOWN: "D", KEY_S: "D", KEY_LEFT: "L", KEY_A: "L",
	KEY_RIGHT: "R", KEY_D: "R", KEY_Q: "A", KEY_E: "B"}

var presses: Array = []
var _display: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.theme()
	var shade = ColorRect.new()
	shade.color = Color(0, 0, 0, 0.8)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centre = CenterContainer.new()
	add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 50)
	centre.add_child(row)
	var left = VBoxContainer.new()
	row.add_child(left)
	UI.label(left, "CHEAT CODES", 30, UI.ACCENT)
	_display = UI.label(left, "", 26)
	_display.custom_minimum_size = Vector2(330, 36)
	var pad = GridContainer.new()
	pad.columns = 3
	left.add_child(pad)
	for key in ["A", "U", "B", "L", "D", "R"]:
		var b = Button.new()
		b.text = SHOW[key]
		b.custom_minimum_size = Vector2(104, 78)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(press.bind(key))
		pad.add_child(b)
	UI.button(left, "Close", func(): closed.emit())
	UI.label(left, "Keyboard: arrows, Q = LB, E = RB, Esc closes", 14, Color("9aa3b8"))
	var list = VBoxContainer.new()
	row.add_child(list)
	for code in Cheats.CODES:
		var shown = ""
		for part in str(code[0]).split(" "):
			shown += SHOW[part] + " "
		UI.label(list, "%s   %s" % [shown, code[2]], 19)
	visible = false


func open() -> void:
	presses.clear()
	_display.text = ""
	visible = true


func press(key: String) -> void:
	presses.append(key)
	if presses.size() > 8:
		presses.pop_front()
	var shown = ""
	for p in presses:
		shown += SHOW[p] + " "
	_display.text = shown
	var code = Cheats.match_code(presses)
	if code != "":
		presses.clear()
		entered.emit(code)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_ESCAPE:
		closed.emit()
	elif KEYS.has(event.physical_keycode):
		press(KEYS[event.physical_keycode])
	get_viewport().set_input_as_handled()
