extends Control
## Startup screen.

const UI = preload("res://scripts/ui/ui_kit.gd")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg = ColorRect.new()
	bg.color = UI.INK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var list = VBoxContainer.new()
	center.add_child(list)
	UI.label(list, "GRAND THEFT", 56)
	UI.label(list, "LUSAKA", 120, UI.ACCENT)
	UI.label(list, "An original story of music, streets and ambition", 20)
	UI.label(list, "Development build %s" % ProjectSettings.get_setting("application/config/version"), 16, Color("8b93a8"))
	list.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(list, "modulate:a", 1.0, 0.7)
	tween.tween_interval(1.2)
	tween.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn"))
