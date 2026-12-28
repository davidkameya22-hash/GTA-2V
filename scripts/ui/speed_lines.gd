extends Control
## Streaks at the screen edges at speed, a light stand-in for motion blur.

var strength: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if strength <= 0.01:
		return
	var middle = size / 2.0
	for i in 40:
		var dir = Vector2.from_angle(i * TAU / 40.0 + randf() * 0.1)
		var start = middle + dir * size.x * randf_range(0.38, 0.5)
		draw_line(start, start + dir * size.x * 0.12, Color(1, 1, 1, 0.22 * strength), 2.0)
