extends Control
## Radar, clock, armour, health, money, stars, weapon, help box, prompts and dialogue.

const UI = preload("res://scripts/ui/ui_kit.gd")
const Minimap = preload("res://scripts/ui/minimap.gd")
const SpeedLines = preload("res://scripts/ui/speed_lines.gd")

var minimap
var big_map
var _clock: String = ""
var _health: float = 100.0
var _stamina: float = 100.0
var _armor: float = 0.0
var _weapon: String = ""
var _heavy: SystemFont
var _objective: Label
var _prompt: Label
var _toast: Label
var _area: Label
var _vehicle: Label
var _dialogue: PanelContainer
var _speaker: Label
var _line: Label
var _lines: Array = []
var _toast_time: float = 0.0
var _lines_fx
var _area_tween: Tween
var _combat: Control
var _stars: int = 0
var _ammo: int = -1
var _wash: ColorRect
var _verdict: Label
var _verdict_tween: Tween
var _lock = Vector2.ZERO


func setup(district) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UI.theme()
	_heavy = SystemFont.new()
	_heavy.font_names = PackedStringArray(["Impact", "Arial Black", "sans-serif"])
	_heavy.font_weight = 900
	_lines_fx = SpeedLines.new()
	add_child(_lines_fx)
	var ring = Control.new()
	ring.position = Vector2(20, 20)
	ring.size = Vector2(180, 180)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	ring.draw.connect(func(): ring.draw_circle(Vector2(90, 90), 90, Color.WHITE))
	add_child(ring)
	minimap = Minimap.new()
	minimap.size = Vector2(180, 180)
	minimap.district = district
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_child(minimap)
	var rim = Control.new()
	rim.position = ring.position
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.draw.connect(func(): rim.draw_arc(Vector2(90, 90), 91, 0, TAU, 64, Color("15151a"), 7.0, true))
	add_child(rim)

	_combat = Control.new()
	add_child(_combat)
	_combat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_combat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combat.draw.connect(_draw_combat)

	var help = PanelContainer.new()
	help.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.72), Color.BLACK, 0))
	_anchor(help, 0.0, 0.0, Rect2(222, 20, 400, 0))
	_objective = UI.label(help, "", 21)
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_objective.custom_minimum_size = Vector2(380, 0)

	_toast = UI.label(self, "", 26)
	_place(_toast, 0.5, 0.0, Rect2(-400, 110, 800, 80))
	_prompt = UI.label(self, "", 24)
	_place(_prompt, 0.5, 1.0, Rect2(-300, -250, 600, 40))
	_vehicle = UI.label(self, "", 20)
	_place(_vehicle, 0.5, 1.0, Rect2(-250, -46, 500, 34))
	_area = UI.label(self, "", 40)
	var serif = SystemFont.new()
	serif.font_names = PackedStringArray(["Old English Text MT", "serif"])
	serif.font_italic = true
	_area.add_theme_font_override("font", serif)
	_place(_area, 1.0, 1.0, Rect2(-420, -320, 400, 44))
	_area.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_dialogue = PanelContainer.new()
	_anchor(_dialogue, 0.5, 1.0, Rect2(-380, -200, 760, 140))
	var box = VBoxContainer.new()
	_dialogue.add_child(box)
	_speaker = UI.label(box, "", 22, UI.ACCENT)
	_line = UI.label(box, "", 22)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(720, 0)
	UI.label(box, "press Interact to continue", 14, Color("9aa3b8"))
	_dialogue.visible = false

	big_map = Minimap.new()
	big_map.district = district
	big_map.full = true
	big_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(big_map, 0.5, 0.5, Rect2(-320, -320, 640, 640))
	big_map.clip_contents = true
	big_map.visible = false
	_wash = ColorRect.new()
	add_child(_wash)
	_wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wash.visible = false
	_verdict = UI.label(self, "", 72)
	_verdict.add_theme_font_override("font", _heavy)
	_verdict.add_theme_color_override("font_outline_color", Color.BLACK)
	_verdict.add_theme_constant_override("outline_size", 16)
	_place(_verdict, 0.5, 0.5, Rect2(-500, -90, 1000, 180))
	_verdict.visible = false
	GameState.notice.connect(toast)
	GameState.money_changed.connect(refresh_money)
	refresh_money()


func _anchor(node: Control, ax: float, ay: float, rect: Rect2) -> void:
	add_child(node)
	_place(node, ax, ay, rect)


func _place(node: Control, ax: float, ay: float, rect: Rect2) -> void:
	node.anchor_left = ax
	node.anchor_right = ax
	node.anchor_top = ay
	node.anchor_bottom = ay
	node.offset_left = rect.position.x
	node.offset_top = rect.position.y
	node.offset_right = rect.end.x
	node.offset_bottom = rect.end.y
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE


## GTA-era lettering: heavy, outlined in black.
func _bold(text: String, pos: Vector2, size: int, color: Color) -> void:
	_combat.draw_string_outline(_heavy, pos, text, HORIZONTAL_ALIGNMENT_RIGHT, 220.0, size, 9, Color.BLACK)
	_combat.draw_string(_heavy, pos, text, HORIZONTAL_ALIGNMENT_RIGHT, 220.0, size, color)


func _meter(rect: Rect2, value: float, color: Color) -> void:
	_combat.draw_rect(rect.grow(4.0), Color.BLACK)
	_combat.draw_rect(rect, color.darkened(0.65))
	_combat.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(value / 100.0, 0.0, 1.0), rect.size.y)), color)


func refresh_money() -> void:
	_combat.queue_redraw()


func set_objective(text: String) -> void:
	_objective.text = text


func set_prompt(text: String) -> void:
	_prompt.text = text if not _dialogue.visible else ""


func set_combat(stars: int, ammo: int, weapon: String = "") -> void:
	_stars = stars
	_ammo = ammo
	_weapon = weapon
	_combat.queue_redraw()


func _draw_combat() -> void:
	var w = _combat.size.x
	_draw_weapon(Rect2(w - 110, 18, 92, 92))
	var right = w - 345
	_bold(_clock, Vector2(right, 44), 34, Color("f2f2ee"))
	if _armor > 0.0:
		_meter(Rect2(w - 290, 56, 162, 11), _armor, Color("dfe3e8"))
	_meter(Rect2(w - 290, 78, 162, 13), _health, Color("c81e22"))
	if _stamina < 99.0:
		_meter(Rect2(w - 290, 99, 162, 5), _stamina, Color("3d9be9"))
	_bold("K" + str(GameState.money).pad_zeros(8), Vector2(w - 345, 138), 34, Color("5f9a1f"))
	for i in 5:
		var centre = Vector2(w - 262 + i * 34, 166)
		var points = PackedVector2Array()
		for k in 10:
			points.append(centre + Vector2.from_angle(-PI / 2 + k * PI / 5) * (17.0 if k % 2 == 0 else 7.5))
		var outline = points.duplicate()
		outline.append(points[0])
		_combat.draw_colored_polygon(points, Color("f5c918") if i < _stars else Color(0, 0, 0, 0.3))
		_combat.draw_polyline(outline, Color.BLACK, 3.0, true)
	if _ammo < 0:
		return
	if _lock != Vector2.ZERO:
		var diamond = PackedVector2Array([_lock + Vector2(0, -20), _lock + Vector2(14, 0), _lock + Vector2(0, 20), _lock + Vector2(-14, 0), _lock + Vector2(0, -20)])
		_combat.draw_polyline(diamond, Color("ff3226"), 3.0, true)
	var mid = _combat.size / 2.0
	for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_combat.draw_line(mid + dir * 5.0, mid + dir * 13.0, Color.WHITE, 2.0)


## The box beside the clock shows what is in your hands.
func _draw_weapon(box: Rect2) -> void:
	_combat.draw_rect(box, Color(0.92, 0.92, 0.88))
	_combat.draw_rect(box, Color.BLACK, false, 6.0)
	var o = box.position
	var ink = Color("17171a")
	var bars: Array = {
		"": [Rect2(22, 26, 48, 34), Rect2(30, 60, 26, 16)],
		"WHIP": [Rect2(14, 58, 26, 9), Rect2(40, 54, 8, 8), Rect2(48, 44, 8, 10), Rect2(56, 30, 8, 14), Rect2(44, 22, 14, 8), Rect2(30, 28, 14, 7)],
		"PISTOL": [Rect2(16, 30, 58, 14), Rect2(52, 44, 15, 24)],
		"SMG": [Rect2(14, 28, 62, 17), Rect2(56, 45, 13, 22), Rect2(36, 45, 9, 28)],
		"SHOTGUN": [Rect2(8, 34, 76, 8), Rect2(30, 44, 28, 7), Rect2(66, 42, 18, 15)],
		"RIFLE": [Rect2(6, 34, 62, 9), Rect2(54, 28, 30, 18), Rect2(46, 45, 10, 24)],
		"ROCKET": [Rect2(8, 28, 68, 20), Rect2(74, 24, 10, 28), Rect2(44, 48, 10, 20)],
	}.get(_weapon, [])
	for r in bars:
		_combat.draw_rect(Rect2(o + r.position, r.size), ink)
	if _weapon == "":
		for i in 3:
			_combat.draw_line(o + Vector2(34 + i * 12, 28), o + Vector2(34 + i * 12, 46), Color(0.92, 0.92, 0.88), 3.0)
	else:
		_combat.draw_string(_heavy, o + Vector2(0, 86), "" if _weapon == "WHIP" else str(_ammo), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 17, ink)


## The big screen-filling verdict: wasted, busted or mission passed.
func banner(title: String, detail: String, color: Color, wash: Color) -> void:
	_verdict.text = title if detail == "" else title + "\n" + detail
	_verdict.add_theme_color_override("font_color", color)
	_wash.color = wash
	_wash.modulate.a = 0.0
	_verdict.modulate.a = 0.0
	_wash.visible = true
	_verdict.visible = true
	if _verdict_tween:
		_verdict_tween.kill()
	_verdict_tween = create_tween()
	_verdict_tween.tween_property(_wash, "modulate:a", 1.0, 0.35)
	_verdict_tween.parallel().tween_property(_verdict, "modulate:a", 1.0, 0.35)
	_verdict_tween.tween_interval(2.6)
	_verdict_tween.tween_property(_wash, "modulate:a", 0.0, 0.7)
	_verdict_tween.parallel().tween_property(_verdict, "modulate:a", 0.0, 0.7)


## Screen position of the auto-aim target, or zero for none.
func set_lock(at: Vector2) -> void:
	_lock = at


## The place name appears when you arrive, then fades.
func set_area(text: String) -> void:
	if _area.text == text:
		return
	_area.text = text
	_area.modulate.a = 1.0
	if _area_tween:
		_area_tween.kill()
	_area_tween = _area.create_tween()
	_area_tween.tween_interval(3.5)
	_area_tween.tween_property(_area, "modulate:a", 0.0, 1.0)


func set_speed_lines(speed: float) -> void:
	_lines_fx.strength = clampf((speed - 17.0) / 10.0, 0.0, 1.0) if Settings.layer("motion") else 0.0
	_lines_fx.queue_redraw()


func set_vehicle(car) -> void:
	if car == null:
		_vehicle.text = ""
		return
	_vehicle.text = "%s   %d km/h   condition %d%%" % [car.spec["name"], int(absf(car.speed()) * 3.6),
		int(car.health / car.max_health * 100.0)]


func set_status(health: float, stamina: float, armor: float = 0.0) -> void:
	_health = health
	_stamina = stamina
	_armor = armor
	var h = int(GameState.time_of_day)
	_clock = "%02d:%02d" % [h, int((GameState.time_of_day - h) * 60.0)]


func toast(text: String, seconds: float = 4.0) -> void:
	_toast.text = text
	_toast_time = seconds


func show_dialogue(speaker: String, lines: Array) -> void:
	_speaker.text = speaker
	_lines = lines.duplicate()
	_dialogue.visible = true
	_prompt.text = ""
	next_line()


func dialogue_open() -> bool:
	return _dialogue.visible


func next_line() -> void:
	if _lines.is_empty():
		_dialogue.visible = false
	else:
		_line.text = str(_lines.pop_front())


func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			_toast.text = ""
