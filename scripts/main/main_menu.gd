extends Node3D
## Main menu over a slow flight around the district.

const UI = preload("res://scripts/ui/ui_kit.gd")
const District = preload("res://scripts/world/district.gd")
const SkyCycle = preload("res://scripts/world/sky_cycle.gd")
const SettingsPanel = preload("res://scripts/ui/settings_panel.gd")
const Model = preload("res://scripts/player/character_model.gd")

const GAME_SCENE = "res://scenes/main/game.tscn"

var characters: Dictionary = {}
var _camera: Camera3D
var _ui: Control
var _angle: float = 0.6
var _choice: String = "kondwani"
var _outfit: int = 0
var _preview_model


func _ready() -> void:
	get_tree().paused = false
	Settings.boot_done()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Settings.apply_video(get_viewport())
	characters = JSON.parse_string(FileAccess.get_file_as_string("res://data/characters/characters.json"))
	var district = District.new()
	add_child(district)
	var cycle = SkyCycle.new()
	cycle.district = district
	cycle.running = false
	GameState.time_of_day = 17.3
	add_child(cycle)
	_camera = Camera3D.new()
	add_child(_camera)
	_camera.make_current()
	var layer = CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.theme = UI.theme()
	layer.add_child(_ui)
	_show_main()


func _process(delta: float) -> void:
	_angle += delta * 0.045
	_camera.position = Vector3(sin(_angle) * 95.0, 42.0, cos(_angle) * 95.0)
	_camera.look_at(Vector3(-12, 10, -12), Vector3.UP)
	# The chosen character shows off while you pick.
	if is_instance_valid(_preview_model):
		_preview_model.animate(delta, 0.0, "move" if _preview_model.clip() != "" else "dance")


func _clear() -> void:
	for c in _ui.get_children():
		_ui.remove_child(c)
		c.queue_free()


func _show_main() -> void:
	_clear()
	var list = UI.dialog(_ui, "GRAND THEFT LUSAKA")
	var cont = UI.button(list, "Continue", _continue)
	cont.disabled = not SaveManager.has_save()
	if Settings.safe_mode:
		if Settings.last_stop != "":
			UI.label(list, "Last time the game stopped at: %s" % Settings.last_stop, 16, Color("ff8a6a"))
		UI.button(list, "Safe mode is on. Turn it off", func():
			Settings.safe_mode = false
			Settings.last_stop = ""
			Settings.save_settings()
			_show_main())
	UI.button(list, "New game", _show_characters)
	UI.button(list, "Settings", _show_settings)
	UI.button(list, "Quit", func(): get_tree().quit())
	UI.label(list, "v%s development build" % ProjectSettings.get_setting("application/config/version"), 14, Color("8b93a8"))
	UI.label(list, "People: Microsoft Rocketbox (MIT). Sedan: Car Concept, Khronos (CC BY 4.0), modified.", 12, Color("8b93a8"))


func _show_settings() -> void:
	_clear()
	var panel = SettingsPanel.new()
	panel.closed.connect(_show_main)
	_ui.add_child(panel)


func _show_characters() -> void:
	_clear()
	var list = UI.dialog(_ui, "CHOOSE YOUR CHARACTER")
	UI.label(list, "Generic stand-ins, not likenesses", 14, Color("8b93a8"))
	var look: Dictionary = characters[_choice]
	list.add_child(_preview(look))
	var row = HBoxContainer.new()
	list.add_child(row)
	for id in characters:
		var b = UI.button(row, str(characters[id]["name"]), func():
			_choice = id
			_outfit = 0
			_show_characters())
		b.custom_minimum_size = Vector2(140, 48)
		b.disabled = id == _choice
	UI.label(list, str(look["role"]), 18)
	# Scanned-style bodies wear their own clothes; only the fallback body changes outfit.
	if _preview_model.clip() == "":
		UI.button(list, "Outfit: " + str(look["outfits"][_outfit]["name"]), func():
			_outfit = (_outfit + 1) % look["outfits"].size()
			_show_characters())
	var warn = "Start (replaces your save)" if SaveManager.has_save() else "Start"
	UI.button(list, warn, _start_new)
	UI.button(list, "Back", _show_main)


func _preview(look: Dictionary) -> SubViewportContainer:
	var holder = SubViewportContainer.new()
	var vp = SubViewport.new()
	vp.size = Vector2i(480, 220)
	vp.own_world_3d = true
	vp.transparent_bg = true
	holder.add_child(vp)
	var model = Model.new()
	vp.add_child(model)
	_preview_model = model
	model.build(look, _outfit)
	model.rotation.y = PI - 0.4
	var cam = Camera3D.new()
	cam.position = Vector3(0, 1.05, 2.9)
	cam.fov = 40.0
	vp.add_child(cam)
	var light = DirectionalLight3D.new()
	light.rotation = Vector3(-0.7, 0.5, 0)
	vp.add_child(light)
	return holder


func _start_new() -> void:
	GameState.new_game(_choice, _outfit)
	_load_game_scene()


func _continue() -> void:
	var result = SaveManager.load_game()
	if result == "failed":
		_clear()
		var list = UI.dialog(_ui, "SAVE DAMAGED")
		UI.label(list, "Neither the save nor its backup could be read.\nStart a new game to continue.", 20)
		UI.button(list, "Back", _show_main)
		return
	if result == "recovered":
		GameState.decisions["recovered_notice"] = true
	_load_game_scene()


func _load_game_scene() -> void:
	_clear()
	var list = UI.dialog(_ui, "LOADING LUSAKA...")
	UI.label(list, "Traffic keeps left. Watch the minibuses.", 18)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(GAME_SCENE)
