extends Control
## Multi-touch joystick, camera drag and action buttons for phones.

var camera_rig
var driving: bool = false
var armed: bool = false
var flying: bool = false
var gun: bool = false
var _stick_finger: int = -1
var _stick_origin = Vector2.ZERO
var _stick = Vector2.ZERO
var _look_finger: int = -1
var _held: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## action: [icon, centre, radius]. Placed like a phone console port: arrows on the
## left while driving, pedals bottom right, small round buttons up the right side.
func _buttons() -> Dictionary:
	var v = get_viewport_rect().size
	var list = {
		"pause": ["II", Vector2(45, 240), 28.0],
		"map": ["MAP", Vector2(112, 240), 28.0],
		"cheats": ["*", Vector2(179, 240), 28.0],
		"camera": ["camera", Vector2(v.x - 62, 232), 34.0],
	}
	if driving:
		list["move_left"] = ["left", Vector2(100, v.y - 100), 66.0]
		list["move_right"] = ["right", Vector2(250, v.y - 100), 66.0]
		list["move_forward"] = ["gas", Vector2(v.x - 85, v.y - 95), 62.0]
		list["move_back"] = ["brake", Vector2(v.x - 225, v.y - 85), 56.0]
		list["vehicle"] = ["car", Vector2(v.x - 62, v.y - 210), 40.0]
		list["horn"] = ["horn", Vector2(v.x - 62, 312), 34.0]
		list["radio"] = ["FM", Vector2(v.x - 145, 232), 30.0]
		list["interact"] = ["JOB", Vector2(v.x - 145, 312), 30.0]
		if flying:
			list["jump"] = ["up", Vector2(v.x - 200, v.y - 225), 48.0]
			list["sprint"] = ["down", Vector2(v.x - 320, v.y - 150), 48.0]
		else:
			list["jump"] = ["handbrake", Vector2(v.x - 62, v.y - 300), 40.0]
		if gun:
			list["shoot"] = ["FIRE", Vector2(v.x - 350, v.y - 80), 52.0]
	else:
		list["jump"] = ["JUMP", Vector2(v.x - 90, v.y - 90), 60.0]
		list["sprint"] = ["RUN", Vector2(v.x - 225, v.y - 90), 52.0]
		list["vehicle"] = ["car", Vector2(v.x - 62, v.y - 210), 40.0]
		list["interact"] = ["TALK", Vector2(v.x - 200, v.y - 215), 44.0]
		list["dance"] = ["DANCE", Vector2(v.x - 345, v.y - 70), 36.0]
		list["shoot"] = ["FIRE" if armed else "HIT", Vector2(v.x - 350, v.y - 185), 52.0]
		if armed:
			list["weapon"] = ["GUN", Vector2(v.x - 62, v.y - 305), 38.0]
	return list


## Driving replaces the stick with arrows, so let go of whatever was held.
func set_mode(is_driving: bool, is_flying: bool, has_gun: bool) -> void:
	if driving == is_driving and flying == is_flying and gun == has_gun:
		return
	release_all()
	driving = is_driving
	flying = is_flying
	gun = has_gun
	queue_redraw()


func release_all() -> void:
	for finger in _held.keys():
		Input.action_release(_held[finger])
	_held.clear()
	_stick_finger = -1
	_look_finger = -1
	_set_stick(Vector2.ZERO)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		if event.index == _stick_finger:
			_set_stick(((event.position - _stick_origin) / 90.0).limit_length(1.0))
		elif event.index == _look_finger and camera_rig:
			camera_rig.look(event.relative * 1.4)


func _press(finger: int, pos: Vector2) -> void:
	var buttons = _buttons()
	for action in buttons:
		if pos.distance_to(buttons[action][1]) <= buttons[action][2] + 8.0:
			_held[finger] = action
			Input.action_press(action)
			queue_redraw()
			return
	if not driving and pos.x < get_viewport_rect().size.x * 0.42 and pos.y > 275.0 and _stick_finger < 0:
		_stick_finger = finger
		_stick_origin = pos
		queue_redraw()
	elif _look_finger < 0:
		_look_finger = finger


func _release(finger: int) -> void:
	if _held.has(finger):
		Input.action_release(_held[finger])
		_held.erase(finger)
	elif finger == _stick_finger:
		_stick_finger = -1
		_set_stick(Vector2.ZERO)
	elif finger == _look_finger:
		_look_finger = -1
	queue_redraw()


func _set_stick(v: Vector2) -> void:
	_stick = v
	for pair in [["move_right", v.x], ["move_left", -v.x], ["move_back", v.y], ["move_forward", -v.y]]:
		if pair[1] > 0.15:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])
	queue_redraw()


func _draw() -> void:
	var font = get_theme_default_font()
	var v = get_viewport_rect().size
	if not driving:
		var base = _stick_origin if _stick_finger >= 0 else Vector2(150, v.y - 150)
		draw_circle(base, 90, Color(0, 0, 0, 0.25))
		draw_arc(base, 90, 0, TAU, 48, Color(1, 1, 1, 0.8), 4.0, true)
		draw_circle(base + _stick * 70.0, 36, Color(1, 1, 1, 0.6))
	var buttons = _buttons()
	for action in buttons:
		var b = buttons[action]
		var down = _held.values().has(action)
		var at: Vector2 = b[1]
		var r: float = b[2]
		draw_circle(at, r, Color(1.0, 0.75, 0.2, 0.7) if down else Color(0, 0, 0, 0.32))
		draw_arc(at, r, 0, TAU, 48, Color.BLACK, 7.0, true)
		draw_arc(at, r - 1.0, 0, TAU, 48, Color(1, 1, 1, 0.92), 3.5, true)
		_icon(str(b[0]), at, r, font)


func _icon(kind: String, at: Vector2, r: float, font: Font) -> void:
	var white = Color(1, 1, 1, 0.95)
	var k = r * 0.45
	match kind:
		"left", "right", "up", "down":
			var dir: Vector2 = {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP, "down": Vector2.DOWN}[kind]
			var side = dir.orthogonal()
			draw_polyline(PackedVector2Array([at - dir * k * 0.4 + side * k, at + dir * k * 0.7, at - dir * k * 0.4 - side * k]), white, r * 0.16, true)
		"gas", "brake":
			var wide = k * (0.55 if kind == "gas" else 0.95)
			var tall = k * (1.05 if kind == "gas" else 0.6)
			draw_rect(Rect2(at - Vector2(wide, tall), Vector2(wide, tall) * 2.0), white)
			for i in range(-1, 2):
				for j in range(-1, 2):
					draw_circle(at + Vector2(i * wide * 0.55, j * tall * 0.55), 3.0, Color.BLACK)
		"camera":
			draw_rect(Rect2(at + Vector2(-k, -k * 0.5), Vector2(k * 1.4, k)), white)
			draw_colored_polygon(PackedVector2Array([at + Vector2(k * 0.4, 0), at + Vector2(k * 1.1, -k * 0.6), at + Vector2(k * 1.1, k * 0.6)]), white)
		"horn":
			draw_colored_polygon(PackedVector2Array([at + Vector2(-k, -k * 0.2), at + Vector2(k, -k * 0.7), at + Vector2(k, k * 0.7), at + Vector2(-k, k * 0.2)]), white)
		"car":
			draw_rect(Rect2(at + Vector2(-k, -k * 0.1), Vector2(k * 2.0, k * 0.6)), white)
			draw_rect(Rect2(at + Vector2(-k * 0.55, -k * 0.6), Vector2(k * 1.1, k * 0.55)), white)
			for side in [-0.6, 0.6]:
				draw_circle(at + Vector2(k * side, k * 0.55), k * 0.28, white)
		"handbrake":
			draw_arc(at, k, 0, TAU, 24, white, 4.0, true)
			draw_string(font, at + Vector2(-r, 8), "P", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 22, white)
		_:
			draw_string(font, at + Vector2(-r, 6), kind, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 18, white)
