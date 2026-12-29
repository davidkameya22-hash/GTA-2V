extends Node3D
## Composes the world, the player, vehicles, AI, missions and UI.

const District = preload("res://scripts/world/district.gd")
const SkyCycle = preload("res://scripts/world/sky_cycle.gd")
const Player = preload("res://scripts/player/player.gd")
const CameraRig = preload("res://scripts/player/camera_rig.gd")
const Vehicle = preload("res://scripts/vehicles/vehicle.gd")
const Traffic = preload("res://scripts/ai/traffic_car.gd")
const Pedestrian = preload("res://scripts/ai/pedestrian.gd")
const Model = preload("res://scripts/player/character_model.gd")
const Slot = preload("res://scripts/world/model_slot.gd")
const StreetProps = preload("res://scripts/world/street_props.gd")
const Missions = preload("res://scripts/missions/mission_manager.gd")
const Hud = preload("res://scripts/ui/hud.gd")
const Touch = preload("res://scripts/ui/touch_controls.gd")
const PauseMenu = preload("res://scripts/ui/pause_menu.gd")
const Kit = preload("res://scripts/world/mesh_kit.gd")
const Ambient = preload("res://scripts/world/ambient_life.gd")
const Wanted = preload("res://scripts/police/wanted.gd")
const TaxiJob = preload("res://scripts/missions/taxi_job.gd")
const Gore = preload("res://scripts/combat/gore.gd")
const Guns = preload("res://scripts/combat/gun_models.gd")
const Train = preload("res://scripts/world/train.gd")
const StoryCard = preload("res://scripts/ui/story_card.gd")
const PoliceCar = preload("res://scripts/police/police_car.gd")
const Weapons = preload("res://scripts/combat/weapons.gd")
const Effects = preload("res://scripts/combat/effects.gd")
const Cheats = preload("res://scripts/cheats/cheats.gd")
const CheatPad = preload("res://scripts/ui/cheat_pad.gd")
const Tank = preload("res://scripts/vehicles/tank.gd")
const Aircraft = preload("res://scripts/vehicles/aircraft.gd")
const Helicopter = preload("res://scripts/vehicles/helicopter.gd")
const Bike = preload("res://scripts/vehicles/bike.gd")
const Hustles = preload("res://scripts/missions/hustles.gd")
const Turf = preload("res://scripts/missions/turf.gd")
const Shops = preload("res://scripts/world/shops.gd")

const SPAWN = Vector3(34, 0.1, 18)
const GARAGE = Vector3(36, 0, 36)
const PARKING = {"sedan": [Vector3(24, 0.1, 22), 0.0], "pickup": [Vector3(46, 0.1, -36), PI],
	"minibus": [Vector3(-30, 0.1, 26), PI / 2]}
const REPAIR_COST = 100
const PAINT_COST = 150
## Aircraft parked at the airstrip: [id, kind, position, yaw].
const AIRPORT = [["air_plane", "plane", Vector3(50, 0.1, -228), PI], ["air_jet", "jet", Vector3(72, 0.1, -228), PI],
	["air_helicopter", "helicopter", Vector3(94, 0.1, -228), PI]]
const STORY = [["LUSAKA, THREE YEARS LATER", "Kondwani Phiri left Lusaka after one bad night and a worse debt. He sent money home when he could, which was not often. Now the bus has put him down on Cairo Road with one bag and no plan."],
	["THE MAN WHO BOUGHT THE DEBTS", "While he was away, a promoter called Silas Kade came to town. His company, Crownline, buys what people owe. Then the sums grow. Ma M's garage, Mutale's sound system, half the market: all of it is in Kade's book."],
	["YOUR PEOPLE", "Ma M raised you. Mutale plays the music, Temba records everything, and Lubinda is the man who first walked you into Kade's office. Start at the garage."]]

## Vehicles left around town that anyone can take: [id, body, colour, position, yaw, name].
const PARKED = [
	["p_sedan", "sedan", "c9ccd1", Vector3(-24, 0.1, 8.8), PI / 2, "Saloon"],
	["p_hatch", "hatch", "b3262c", Vector3(-52, 0.1, -8.8), PI / 2, "Town hatchback"],
	["p_bike", "motorbike", "c4262e", Vector3(8.8, 0.1, 30), 0.0, "Motorbike"],
	["p_bicycle", "bicycle", "17171a", Vector3(-8.8, 0.1, 56), 0.0, "Bicycle"],
	["p_minibus", "minibus", "7ec8e8", Vector3(60, 0.1, 8.8), PI / 2, "Minibus"],
	["p_pickup", "pickup", "e9e9e4", Vector3(8.8, 0.1, -52), 0.0, "Pickup"],
	["p_taxi", "hatch", "7ec8e8", Vector3(-70, 0.1, 8.8), PI / 2, "Old taxi"],
	["p_lorry", "pickup", "2a5ca8", Vector3(-41, 0.1, 9.2), PI / 2, "Market lorry"],
	["p_police", "police", "f4f4ef", Vector3(18, 0.1, -36), PI, "Police car"],
	["p_bike2", "motorbike", "17171a", Vector3(40, 0.1, -8.8), PI / 2, "Motorbike"],
	["p_matero", "sedan", "2b2f36", Vector3(-40, 0.1, 173.8), PI / 2, "Saloon"],
	["p_kalinga", "hatch", "1b57d6", Vector3(88.8, 0.1, 200), 0.0, "Town hatchback"],
	["p_bike3", "motorbike", "1d8a4e", Vector3(8.8, 0.1, 210), 0.0, "Motorbike"],
	["p_kabulonga", "sedan", "1d8a4e", Vector3(173.8, 0.1, 60), 0.0, "Saloon"],
	["p_bicycle2", "bicycle", "2366c9", Vector3(46, 0.1, 101), 0.0, "Bicycle"],
]
const FLEET = 3

## [kind, position]. All on pavements, so never inside a building.
const PICKUPS = [["health", Vector3(11.5, 0, 24)], ["armor", Vector3(-11.5, 0, -24)],
	["smg", Vector3(-30, 0, 11)], ["shotgun", Vector3(30, 0, -11)],
	["rifle", Vector3(-69.5, 0, 40)], ["rocket", Vector3(69.5, 0, -40)]]
const PAINTS = ["2b2f36", "c4262e", "1b57d6", "e7b416", "1d8a4e", "e9e9e4"]

var characters: Dictionary = {}
var district
var player
var rig
var missions
var hud
var touch
var pause_menu
var cycle
var cars: Dictionary = {}
var car = null
var traffic: Array = []
var peds: Array = []
var friends: Dictionary = {}
var _quest_npcs: Array = []
var _npcs: Array = []
var _speaker: String = ""
var wanted
var ambient
var ammo: int = 12
var weapon: String = "pistol"
var owned: Array = ["pistol"]
var clips: Dictionary = {}
var cheat_armed: bool = false
var spawned: Dictionary = {}
var guards: Array = []
var pickups: Array = []
var cheat_pad
var story
var taxi
var station: int = 1
var _lock_on = null
var places
var train
var drops: Array = []
var corpses: Array = []
var _eating: float = 0.0
var _till_wait: float = 0.0
var _taken: int = 0
var _road_kill_wait: float = 0.0
var boxes: Array = []
var _reload: float = 0.0
var _fire_wait: float = 0.0
var _synced_step: String = ""
var _beacon: MeshInstance3D
var _toolbox: Node3D
var _autosave: float = 60.0
var _interaction: Callable = Callable()
var _resumed_at: int = -10
var loaded: bool = false
var hustles
var turf
var _spray_wait: float = 0.0
var wrecks: Array = []
var _soot: StandardMaterial3D
var _park_wait: float = 8.0
var _loading_label: Label
var _loading_layer: CanvasLayer


func _ready() -> void:
	_show_loading()
	Settings.apply_video(get_viewport())
	characters = JSON.parse_string(FileAccess.get_file_as_string("res://data/characters/characters.json"))
	await _stage("Building the city")
	district = District.new()
	add_child(district)
	await _stage("Street life")
	add_child(StreetProps.new())
	cycle = SkyCycle.new()
	cycle.district = district
	add_child(cycle)
	await _stage("Vehicles")
	_spawn_vehicles()
	await _stage("Your character")
	_spawn_player()
	await _stage("People")
	await _spawn_people()
	await _stage("Traffic")
	_spawn_traffic()
	await _stage("Police and missions")
	ambient = Ambient.new()
	add_child(ambient)
	wanted = Wanted.new()
	wanted.player = player
	wanted.vehicle_data = {"name": "Police", "body": "police_car" if Slot.exists("vehicles", "police_car") else ("police" if Slot.exists("vehicles", "police") else "pickup"), "color": "f4f4ef", "max_speed": 25.0, "accel": 11.0, "turn": 2.1, "health": 80}
	add_child(wanted)
	train = Train.new()
	add_child(train)
	taxi = TaxiJob.new()
	add_child(taxi)
	places = district.places
	hustles = Hustles.new()
	add_child(hustles)
	turf = Turf.new()
	add_child(turf)
	add_child(Shops.new())
	_build_markers()
	_build_ui()
	_park_vehicles()
	missions = Missions.new()
	add_child(missions)
	missions.dialogue.connect(_on_dialogue)
	missions.completed.connect(func(title, money):
		hud.banner("MISSION PASSED!", "K%d   RESPECT +" % money, Color("f2b01e"), Color(0, 0, 0, 0.25))
		hud.toast("MISSION COMPLETE: " + title, 5.0))
	missions.failed.connect(_on_mission_failed)
	missions.checkpoint.connect(autosave)
	wanted.busted.connect(_on_caught.bind("BUSTED. Fine K200.", "You were arrested.", 200))
	wanted.shot.connect(func(from, to): Effects.tracer(self, from, to))
	wanted.shell.connect(_on_shell)
	_build_pickups()
	for id in GameState.decisions.get("weapons", []):
		if Weapons.DATA.has(id) and not owned.has(id):
			owned.append(id)
			cheat_armed = true
	await _stage("Starting the story")
	_hide_loading()
	var resumed = GameState.loading
	_restore()
	turf.refresh()
	cycle.weather = true
	# Saves made after the old finale carry straight on into the new chapter.
	if GameState.mission_id == "" and GameState.completed_missions.has("wings") and not GameState.completed_missions.has("matero_rising"):
		GameState.mission_id = "matero_rising"
		GameState.mission_step = 0
	missions.start(GameState.mission_id, GameState.mission_step)
	if GameState.decisions.has("recovered_notice"):
		GameState.decisions.erase("recovered_notice")
		hud.toast("Your save was damaged. The backup was restored.", 7.0)
	elif not resumed:
		hud.toast("PROLOGUE: BACK ON THE MAP", 5.0)
		_tell(STORY)
	missions.started.connect(func(data):
		if data.has("briefing"):
			_tell([[str(data["title"]).to_upper(), str(data["briefing"])]]))
	Settings.changed.connect(_apply_quality)
	_apply_quality()
	_set_mouse(not get_tree().paused)
	rig.snap()
	loaded = true
	_mark_playing()


func _show_loading() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_loading_layer = CanvasLayer.new()
	_loading_layer.layer = 100
	_loading_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_loading_layer)
	var back = ColorRect.new()
	back.color = Color("10131c")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading_layer.add_child(back)
	_loading_label = Label.new()
	_loading_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading_label.add_theme_font_size_override("font_size", 30)
	back.add_child(_loading_label)
	# Nothing moves until the whole world exists.
	get_tree().paused = true


## Draws a frame between heavy steps, so Android does not think the app has hung.
func _stage(text: String) -> void:
	if _loading_layer == null:
		return
	Settings.boot_mark(text)
	_loading_label.text = "LOADING LUSAKA\n" + text
	await get_tree().process_frame
	await get_tree().process_frame


func _hide_loading() -> void:
	if _loading_layer == null:
		return
	_loading_layer.queue_free()
	_loading_layer = null
	get_tree().paused = false


## A crash in the first half minute of play also counts as a failed start.
func _mark_playing() -> void:
	if DisplayServer.get_name() == "headless":
		return
	Settings.boot_mark("First 30 seconds of play")
	await get_tree().create_timer(30.0).timeout
	Settings.boot_done()


func _data(path: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if d is Dictionary:
		return d
	push_error("Invalid data file: " + path)
	return {}


func _spawn_vehicles() -> void:
	var specs = _data("res://data/vehicles/vehicles.json")
	for id in specs:
		var v = Vehicle.new()
		add_child(v)
		v.setup(id, specs[id])
		v.position = PARKING[id][0]
		v.rotation.y = PARKING[id][1]
		v.crashed.connect(_on_crash.bind(v))
		cars[id] = v


func _spawn_player() -> void:
	if not characters.has(GameState.character_id):
		GameState.character_id = "kondwani"
	player = Player.new()
	add_child(player)
	player.setup(characters[GameState.character_id], GameState.outfit)
	player.position = SPAWN
	rig = CameraRig.new()
	add_child(rig)
	rig.target = player
	player.camera_rig = rig


func _civilian(i: int) -> Dictionary:
	var rng = RandomNumberGenerator.new()
	rng.seed = 900 + i
	var tops = ["e8452f", "f2a91f", "1d8a4e", "2366c9", "e8e4d8", "17171a", "d46a9f", "7a8a99"]
	var legs = ["26303f", "17171a", "7a5a3a", "3b4a63"]
	return {"skin": ["6b4029", "7a4a30", "8a5a3c", "5a3522"][rng.randi() % 4], "hair_color": "15100c",
		"hair": ["short", "cap", "braids"][rng.randi() % 3], "glasses": "", "beard": rng.randf() < 0.25,
		"chain": false, "outfits": [{"name": "casual", "top": tops[rng.randi() % tops.size()],
		"legs": legs[rng.randi() % legs.size()], "shoes": "222222", "stripe": ""}]}


func _spawn_people() -> void:
	# Pavement loops just inside each block's kerb.
	var loops = []
	for bx in [-1.0, 1.0]:
		for bz in [-1.0, 1.0]:
			loops.append([Vector3(bx * 11.0, 0, bz * 11.0), Vector3(bx * 69.5, 0, bz * 11.0),
				Vector3(bx * 69.5, 0, bz * 71.0), Vector3(bx * 11.0, 0, bz * 71.0)])
	var phone = OS.has_feature("mobile")
	for i in (int(Settings.preset()["peds"]) if phone else 26):
		if i % 4 == 3:
			await _stage("People %d" % (i + 1))
		var p = Pedestrian.new()
		add_child(p)
		var loop: Array = loops[i % loops.size()]
		p.setup(_civilian(i), 0, loop, i / 4)
		p.position = p.position.lerp(loop[(i / 4 + 1) % 4], fposmod(i * 0.173, 0.9))
		p.pace = 1.1 + (i % 5) * 0.15
		p.player = player
		peds.append(p)
	# Dance challenge in the mall plaza.
	var middle = Vector3(34, 0, -19)
	for i in (3 if phone else 6):
		var p = Pedestrian.new()
		add_child(p)
		var a = i * TAU / 6.0
		p.setup(_civilian(50 + i), 0, [middle + Vector3(cos(a), 0, sin(a)) * 3.5, middle], 0)
		p.dancer = true
		p.player = player
	# A crowd gathers round the dance challenge.
	for i in (3 if phone else 9):
		var p = Pedestrian.new()
		add_child(p)
		var a = i * TAU / 9.0 + 0.3
		p.setup(_civilian(120 + i), 0, [middle + Vector3(cos(a), 0, sin(a)) * 5.8, middle], 0)
		p.watching = "wave" if i % 3 == 0 else "talk"
		p.player = player
	for id in characters:
		if id == GameState.character_id or characters[id].get("armed", false):
			continue
		var spot: Array = characters[id]["stage_spot"]
		friends[id] = _npc(characters[id], Vector3(float(spot[0]), 0, float(spot[1])), str(characters[id]["name"]))
	var ma_m = _civilian(77)
	ma_m["hair"] = "cap"
	ma_m["outfits"][0]["top"] = "d9822b"
	ma_m["beard"] = false
	_quest_npcs.append(_npc(ma_m, Vector3(36, 0, 28), "Ma M"))
	var chanda = _civilian(78)
	chanda["beard"] = true
	chanda["model"] = "chanda"
	_quest_npcs.append(_npc(chanda, Vector3(-11, 0, -40), "Mr Chanda"))


func _npc(look: Dictionary, pos: Vector3, title: String) -> Node3D:
	var m = Model.new()
	add_child(m)
	m.build(look, 0)
	m.position = pos
	var tag = Kit.label(m, title, Vector3(0, 2.25, 0), 0.0, 0.3, Color("ffd36b"))
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_npcs.append({"model": m, "name": title, "greeted": 0.0, "near": false})
	return m


func _spawn_traffic() -> void:
	var outer = [Vector3(-80, 0, -80), Vector3(80, 0, -80), Vector3(80, 0, 80), Vector3(-80, 0, 80)]
	var reverse = outer.duplicate()
	reverse.reverse()
	var cross = [Vector3(0, 0, -80), Vector3(80, 0, -80), Vector3(80, 0, 0), Vector3(0, 0, 0)]
	var west = [Vector3(-80, 0, 0), Vector3(0, 0, 0), Vector3(0, 0, 80), Vector3(-80, 0, 80)]
	var routes: Array = []
	var ring = [Vector3(-165, 0, -165), Vector3(165, 0, -165), Vector3(165, 0, 165), Vector3(-165, 0, 165)]
	for corners in [outer, reverse, cross, west, ring]:
		routes.append(District.smooth_loop(District.lane_loop(corners)))
	var paints = ["f1f1ee", "c4262e", "1b57d6", "8c9096", "17171a", "1d8a4e"]
	var count = int(Settings.preset()["traffic"]) if OS.has_feature("mobile") else 15
	for i in count:
		var t = Traffic.new()
		add_child(t)
		var body = "minibus" if i % 4 == 0 else ("pickup" if i % 4 == 2 else "sedan")
		var tint = "f1f1ee" if body == "minibus" else paints[i % paints.size()]
		# More kinds of traffic when their models were downloaded.
		var extra = ["saloon", "hatchback", "suv", "bus", "motorbike", "cyclist", "taxi", "sports", "truck", "muscle", "ambulance"][i % 11]
		if i % 2 == 1 and Slot.exists("vehicles", extra):
			body = extra
		# Two-wheelers are always on the road.
		if i % 8 == 3:
			body = "motorbike" if i < 8 else "bicycle"
			tint = "c4262e"
		t.setup(routes[i % routes.size()], (i / 5) / 3.0 + (i % 5) * 0.06 + 0.02, body, Color(tint))
		t.cruise = 4.0 if body == "bicycle" else 8.0 + (i % 3)
		traffic.append(t)


func _build_markers() -> void:
	_beacon = Kit.cylinder(self, 1.2, 1.2, 12.0, Vector3.ZERO, Color(1.0, 0.82, 0.1, 0.22))
	_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_toolbox = Node3D.new()
	_toolbox.position = Vector3(40, 0, 42)
	add_child(_toolbox)
	Kit.box(_toolbox, Vector3(0.8, 0.4, 0.45), Vector3(0, 0.3, 0), Color("c4262e"))
	Kit.box(_toolbox, Vector3(0.5, 0.06, 0.06), Vector3(0, 0.6, 0), Color("b9bcc2"))


func _build_ui() -> void:
	var layer = CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	layer.add_child(hud)
	hud.setup(district)
	touch = Touch.new()
	touch.camera_rig = rig
	touch.visible = Settings.is_touch()
	layer.add_child(touch)
	var top = CanvasLayer.new()
	top.layer = 5
	add_child(top)
	story = StoryCard.new()
	top.add_child(story)
	story.closed.connect(func():
		set_paused(false))
	cheat_pad = CheatPad.new()
	top.add_child(cheat_pad)
	cheat_pad.entered.connect(run_cheat)
	cheat_pad.closed.connect(close_cheats)
	pause_menu = PauseMenu.new()
	top.add_child(pause_menu)
	pause_menu.resume_requested.connect(set_paused.bind(false))
	pause_menu.save_requested.connect(func():
		pause_menu.set_status("Game saved" if save() else "Save failed"))
	pause_menu.load_requested.connect(func():
		if SaveManager.load_game() == "failed":
			pause_menu.set_status("No readable save found")
		else:
			get_tree().paused = false
			get_tree().reload_current_scene())
	pause_menu.menu_requested.connect(func():
		save()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn"))
	process_mode = Node.PROCESS_MODE_PAUSABLE
	pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	cheat_pad.process_mode = Node.PROCESS_MODE_ALWAYS
	story.process_mode = Node.PROCESS_MODE_ALWAYS
	top.process_mode = Node.PROCESS_MODE_ALWAYS


func _restore() -> void:
	if not GameState.loading:
		return
	for id in cars:
		if GameState.vehicles.has(id):
			cars[id].apply_state(GameState.vehicles[id])
	var p = GameState.player_position
	if p.size() == 3:
		player.position = Vector3(float(p[0]), maxf(0.1, float(p[1])), float(p[2]))
	GameState.loading = false


func save() -> bool:
	var pos: Vector3 = player.global_position
	if car != null:
		pos = _exit_spot(car)
	GameState.player_position = [pos.x, pos.y, pos.z]
	GameState.vehicles = {}
	for id in cars:
		if not cars[id].has_meta("burnt"):
			GameState.vehicles[id] = cars[id].to_state()
	return SaveManager.save_game()


func autosave() -> void:
	_autosave = 60.0
	if save():
		hud.toast("Autosaved", 1.5)


func set_paused(value: bool) -> void:
	get_tree().paused = value
	if not value:
		_resumed_at = Engine.get_physics_frames()
	pause_menu.visible = value
	pause_menu.set_status("")
	touch.release_all()
	touch.visible = Settings.is_touch() and not value
	_set_mouse(not value)


func _set_mouse(captured: bool) -> void:
	if captured and not Settings.is_touch():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	if not loaded:
		return
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if story.visible:
			story.advance()
		elif cheat_pad.visible:
			close_cheats()
		else:
			set_paused(not get_tree().paused)
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		Settings.boot_done()
		save()


func _apply_quality() -> void:
	Settings.apply_video(get_viewport())
	var p = Settings.preset()
	rig.camera.far = float(p["far"])
	for i in peds.size():
		peds[i].visible = i < int(p["peds"])
	for i in traffic.size():
		var on = i < int(p["traffic"])
		traffic[i].visible = on
		traffic[i].process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		traffic[i].collision_layer = 8 if on else 0


func _on_crash(impact: float, vehicle) -> void:
	if vehicle != car:
		return
	Sfx.play("crash")
	rig.shake(impact * 0.012)
	var other = vehicle.last_hit
	if _is_outlaw() and is_instance_valid(other) and (other.is_in_group("traffic") or other.is_in_group("police")):
		wanted.crime(1)
	player.hurt(impact - 6.0)
	if vehicle.has_meta("open") and impact > 13.0:
		exit_vehicle(true)
		hud.toast("You came off the bike.", 2.0)
	if player.health <= 0.0:
		exit_vehicle(true)
		player.global_position = SPAWN
		player.health = 100.0
		GameState.add_money(-100)
		hud.toast("You were hurt. Clinic fee K100.")


func _recover(id: String) -> void:
	if not cars.has(id):
		_remove_spawned(id)
		return
	var v = cars[id]
	_unburn(v)
	v.repair()
	v.velocity = Vector3.ZERO
	v.global_position = PARKING[id][0]
	v.rotation.y = PARKING[id][1]


## Anything with no health left blows up, whatever damaged it.
func _tick_wrecks(delta: float) -> void:
	for v in get_tree().get_nodes_in_group("vehicle"):
		if v.health <= 0.0 and not v.has_meta("burnt") and not v.is_queued_for_deletion():
			_detonate(v)
	for t in traffic:
		if t.health <= 0.0 and not t.has_meta("burnt"):
			_detonate_traffic(t)
	for item in wrecks.duplicate():
		item["time"] -= delta
		if item["time"] > 0.0:
			continue
		wrecks.erase(item)
		if not is_instance_valid(item["node"]):
			continue
		var node = item["node"]
		match item["kind"]:
			"traffic":
				node.health = 100.0
				_unburn(node)
				if node.rider:
					node.rider.visible = true
				_bench_traffic(node)
			"car":
				if node.has_meta("burnt"):
					_recover(node.id)
			_:
				if spawned.get(node.id) == node:
					spawned.erase(node.id)
				node.queue_free()


func _boom(at: Vector3, tint: Color) -> void:
	Effects.explosion(self, at + Vector3(0, 1, 0), 5.0)
	Effects.debris(self, at + Vector3(0, 1, 0), tint, 22, 9.0)
	Effects.fire(self, Vector3(at.x, 0.4, at.z), 12.0)
	Sfx.play("crash")
	if at.distance_to(player.global_position) < 45.0:
		rig.shake(0.2)


## Blackens a burnt-out shell, or cleans it again.
func _scorch(node: Node, on: bool) -> void:
	if _soot == null:
		_soot = StandardMaterial3D.new()
		_soot.albedo_color = Color(0.05, 0.04, 0.03, 0.85)
		_soot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_soot.roughness = 1.0
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = _soot if on else null


func _unburn(node) -> void:
	if not node.has_meta("burnt"):
		return
	node.remove_meta("burnt")
	_scorch(node, false)
	node.set_physics_process(true)


func _detonate(v) -> void:
	var at: Vector3 = v.global_position
	var mine = v == car
	v.set_meta("burnt", true)
	_boom(at, v.color)
	if mine:
		exit_vehicle(true)
		player.hurt(55.0)
	_scorch(v, true)
	v.velocity = Vector3.ZERO
	v.set_occupied(false)
	v.set_physics_process(false)
	var kind = "spawned"
	if wanted.cars.has(v):
		wanted.cars.erase(v)
		v.remove_from_group("police")
		kind = "police"
		wanted.crime(1)
	elif cars.has(v.id):
		kind = "car"
	if at.y > 1.0:
		v.create_tween().tween_property(v, "position:y", 0.2, 0.8)
	wrecks.append({"node": v, "kind": kind, "time": 14.0})
	_blast_damage(at, 6.0, 70.0, not mine)
	if mine and not missions.active.is_empty():
		missions.fail("The vehicle is wrecked.")


func _detonate_traffic(t) -> void:
	t.set_meta("burnt", true)
	_boom(t.global_position, Color(t.tint))
	_scorch(t, true)
	t.set_physics_process(false)
	if t.rider:
		# The rider is thrown clear and does not get up.
		t.rider.visible = false
		var body = Model.new()
		add_child(body)
		body.build(_civilian(500 + randi() % 90), 0)
		body.position = t.global_position + t.global_transform.basis.x * 1.6
		body.position.y = 0.0
		body.die(true)
		Gore.pool(self, body.position)
		corpses.append({"node": body, "time": 30.0})
	wrecks.append({"node": t, "kind": "traffic", "time": 14.0})
	wanted.crime(1)
	_blast_damage(t.global_position, 6.0, 70.0, true)


## Everyone who can be shot, hit or blown up and fights back.
func _enemies() -> Array:
	return guards + wanted.officers + hustles.thugs + turf.gang


func _blast_damage(at: Vector3, radius: float, amount: float, hurts_player: bool) -> void:
	for box in boxes.duplicate():
		if box.global_position.distance_to(at) < radius:
			_break_box(box)
	for o in _enemies():
		if o["health"] > 0 and o["model"].global_position.distance_to(at) < radius:
			_harm(o, 9)
	for p in peds:
		if p.visible and not p.dead and p.global_position.distance_to(at) < radius:
			kill_ped(p)
	for d in places.dancers:
		if not d.dead and d.global_position.distance_to(at) < radius:
			kill_ped(d)
	for animal in get_tree().get_nodes_in_group("animal"):
		if not animal.dead and animal.global_position.distance_to(at) < radius:
			_kill_animal(animal)
	for v in get_tree().get_nodes_in_group("vehicle"):
		if not v.has_meta("burnt") and v.global_position.distance_to(at) < radius + 1.0:
			v.shot(amount, at)
	for t in traffic:
		if t.visible and not t.has_meta("burnt") and t.global_position.distance_to(at) < radius + 1.0:
			t.shot(amount, at)
	if ambient.heli_position().distance_to(at) < radius + 4.0:
		ambient.shot(amount)
	if hurts_player and car == null and player.global_position.distance_to(at) < radius:
		player.hurt(minf(50.0, amount * 0.25))


func _kill_animal(animal) -> void:
	animal.kill()
	Gore.spray(self, animal.global_position + Vector3(0, 0.5, 0))
	Gore.pool(self, animal.global_position)


func _park_vehicles() -> void:
	if not spawned.has("job_taxi"):
		var data = {"name": "Taxi", "body": "taxi" if Slot.exists("vehicles", "taxi") else "hatch", "color": "7ec8e8",
			"max_speed": 28.0, "accel": 13.0, "turn": 2.2, "health": 120}
		_make_vehicle("job_taxi", "car", data, Vector3(24, 0.1, 8.8), PI / 2)
	for entry in AIRPORT:
		if not spawned.has(entry[0]):
			var v = _make_vehicle(entry[0], entry[1], Cheats.VEHICLES[entry[1]], entry[2], entry[3])
			v.set_meta("theft", [3, "You stole an aircraft from the airstrip!"])
			v.set_meta("airport", true)
	if not spawned.has("station_police"):
		var data = wanted.vehicle_data.duplicate()
		data["name"] = "Police car"
		data["max_speed"] = 32.0
		var v = _make_vehicle("station_police", "car", data, Vector3(23, 0.1, -36), PI)
		v.set_meta("theft", [2, "That is a police car!"])
	_park_street(true)


## Puts back any street vehicle that has been taken away, out of the player's sight.
func _park_street(anywhere: bool = false) -> void:
	var total = 10 if OS.has_feature("mobile") else PARKED.size()
	for i in total:
		var entry: Array = PARKED[i]
		var id: String = entry[0]
		if spawned.has(id) or (not anywhere and player.global_position.distance_to(entry[3]) < 70.0):
			continue
		var data = _street_data(entry[1], entry[2], entry[5])
		var v = _make_vehicle(id, "car", data, entry[3], entry[4])
		if entry[1] == "police":
			v.set_meta("theft", [2, "That is a police car!"])
		elif id != "p_lorry":
			v.set_meta("theft", [1, "The owner is shouting: thief!"])


func _street_data(body: String, tint: String, title: String) -> Dictionary:
	var shape = body
	if body == "police":
		shape = str(wanted.vehicle_data["body"])
	var two = body in ["motorbike", "bicycle"]
	return {"name": title, "body": shape, "color": tint, "turn": 2.6 if two else 2.2,
		"max_speed": 11.0 if body == "bicycle" else (31.0 if body == "motorbike" else 27.0),
		"accel": 6.0 if body == "bicycle" else (16.0 if body == "motorbike" else 12.0),
		"health": 60 if two else 100}


func _make_vehicle(id: String, kind: String, data: Dictionary, at: Vector3, yaw: float):
	var v
	if str(data["body"]) in ["motorbike", "bicycle"]:
		v = Bike.new()
	elif kind == "tank":
		v = Tank.new()
	elif kind == "helicopter":
		v = Helicopter.new()
	elif data.has("lift"):
		v = Aircraft.new()
	else:
		v = Vehicle.new()
	add_child(v)
	v.setup(id, data)
	v.position = at
	v.rotation.y = yaw
	v.crashed.connect(_on_crash.bind(v))
	spawned[id] = v
	return v


## A traffic or police car within reach that can be dragged away from its driver.
func _jackable():
	var best = null
	var best_d = 4.2
	for t in traffic + wanted.cars:
		var d = t.global_position.distance_to(player.global_position)
		if t.visible and not t.has_meta("burnt") and d < best_d:
			best = t
			best_d = d
	return best


func carjack(target) -> void:
	for id in spawned.keys():
		if id.begins_with("taken_"):
			_remove_spawned(id)
	_taken += 1
	var police = wanted.cars.has(target)
	var data: Dictionary
	var at: Vector3 = target.global_position
	var yaw: float = target.rotation.y
	if police:
		data = target.spec.duplicate()
		data["name"] = "Army vehicle" if wanted.army else "Police car"
		wanted.cars.erase(target)
		target.queue_free()
	else:
		data = {"name": "Stolen %s" % str(target.body).replace("_", " "), "body": target.body, "color": target.tint,
			"max_speed": 27.0, "accel": 12.0, "turn": 2.2, "health": 100}
		if str(target.body) in ["motorbike", "bicycle"]:
			data = _street_data(str(target.body), target.tint, "Stolen %s" % target.body)
		data["health"] = maxf(20.0, target.health)
		_bench_traffic(target)
	at.y = 0.1
	var v = _make_vehicle("taken_%d" % _taken, "tank" if data["body"] == "tank" else "car", data, at, yaw)
	# The driver is left in the road and runs for it.
	var driver = Pedestrian.new()
	add_child(driver)
	var side: Vector3 = v.global_transform.basis.x
	driver.setup(_civilian(300 + _taken), 0, [at - side * 2.2, at - side * 30.0], 0)
	driver.player = player
	driver.scare(at)
	peds.append(driver)
	enter_vehicle(v)
	wanted.crime(2 if police else 1)
	Sfx.play("crash")


## Takes a traffic car off the road for a while.
func _bench_traffic(t) -> void:
	var layer_was = t.collision_layer
	t.visible = false
	t.process_mode = Node.PROCESS_MODE_DISABLED
	t.collision_layer = 0
	t.remove_from_group("road_obstacle")
	get_tree().create_timer(40.0, false).timeout.connect(func():
		if is_instance_valid(t):
			t.visible = true
			t.process_mode = Node.PROCESS_MODE_INHERIT
			t.collision_layer = layer_was
			t.add_to_group("road_obstacle"))


func _remove_spawned(id: String) -> void:
	if spawned.has(id):
		spawned[id].queue_free()
		spawned.erase(id)


func _on_mission_failed(reason: String) -> void:
	hustles.stop()
	turf.stop()
	wanted.set_stars(0)
	player.set_armed(false)
	_synced_step = "failed"
	var wreck: String = "sedan"
	if car != null:
		wreck = car.id
		exit_vehicle(true)
	_recover(wreck)
	if wreck != "sedan":
		_recover("sedan")
	_park_vehicles()
	player.global_position = SPAWN
	rig.snap()
	hud.toast("MISSION FAILED. %s Retrying from checkpoint." % reason, 6.0)


func nearest_car():
	var best = null
	var best_d = INF
	for v in cars.values() + spawned.values():
		if v.has_meta("burnt"):
			continue
		var d = v.global_position.distance_to(player.global_position)
		var reach = maxf(3.8, float(v.spec.get("view", 0.0)) * 0.4)
		if d < reach and d < best_d:
			best = v
			best_d = d
	return best


func enter_vehicle(v) -> void:
	car = v
	if v.has_meta("theft"):
		var theft: Array = v.get_meta("theft")
		v.remove_meta("theft")
		wanted.set_stars(maxi(wanted.stars, int(theft[0])))
		hud.toast(str(theft[1]), 3.0)
	player.set_driving(true)
	player.set_meta("car", v)
	v.set_occupied(true)
	player.remove_from_group("road_obstacle")
	if v.has_meta("open"):
		# On two wheels the rider stays in sight.
		player.visible = true
		player.model.set_riding(true)
	rig.target = v
	rig.yaw = v.rotation.y
	player.set_armed(false)


func exit_vehicle(force: bool = false) -> bool:
	if car == null:
		return false
	if not force and car.global_position.y > 1.5:
		hud.toast("Land before getting out.", 2.0)
		return false
	if not force and absf(car.speed()) > 3.0:
		hud.toast("Slow down before getting out.", 2.0)
		return false
	var spot = _exit_spot(car)
	if car.has_meta("open"):
		player.model.set_riding(false)
		player.model.position = Vector3.ZERO
		player.model.rotation = Vector3(0, car.rotation.y, 0)
	car.set_occupied(false)
	player.global_position = spot
	player.set_driving(false)
	player.remove_meta("car")
	player.add_to_group("road_obstacle")
	car = null
	rig.target = player
	return true


## First free space beside the vehicle. Driver's side (right) is tried first.
func _exit_spot(v) -> Vector3:
	var basis_v: Basis = v.global_transform.basis
	var shape = CapsuleShape3D.new()
	shape.radius = 0.36
	shape.height = 1.7
	var query = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1 | 4 | 8
	for offset in [basis_v.x * 2.0, -basis_v.x * 2.0, basis_v.z * 3.6, -basis_v.z * 3.6]:
		var spot: Vector3 = v.global_position + offset
		spot.y = 0.1
		query.transform = Transform3D(Basis.IDENTITY, spot + Vector3(0, 0.95, 0))
		if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return spot
	return v.global_position + Vector3(0, 2.2, 0)


func _physics_process(delta: float) -> void:
	if not loaded:
		return
	# Polled so the on-screen pause button works too.
	# The guard stops the Esc press that closed the menu from reopening it.
	if Input.is_action_just_pressed("pause") and Engine.get_physics_frames() - _resumed_at > 2:
		set_paused(true)
		return
	var here: Vector3 = car.global_position if car != null else player.global_position
	player.frozen = hud.dialogue_open()
	if car != null:
		player.global_position = car.global_position
		if car.has_meta("open"):
			player.model.position = Vector3(0, -0.08, 0)
			player.model.rotation = Vector3(0, car.rotation.y, 0)
	_park_wait -= delta
	if _park_wait <= 0.0:
		_park_wait = 8.0
		_park_street()
	if hud.dialogue_open():
		if Input.is_action_just_pressed("interact"):
			hud.next_line()
	else:
		_find_interaction()
		if Input.is_action_just_pressed("vehicle"):
			if car != null:
				exit_vehicle()
			elif nearest_car() != null:
				enter_vehicle(nearest_car())
			elif _jackable() != null:
				carjack(_jackable())
		elif Input.is_action_just_pressed("interact") and _interaction.is_valid():
			_interaction.call()
		if Input.is_action_just_pressed("horn") and car != null:
			Sfx.play("horn")
	if Input.is_action_just_pressed("cheats"):
		open_cheats()
		return
	if Input.is_action_just_pressed("camera"):
		rig.view = (rig.view + 1) % rig.VIEWS.size()
	if Input.is_action_just_pressed("map"):
		hud.big_map.visible = not hud.big_map.visible
	_combat(delta)
	_tick_pickups(delta)
	_sync_mission()
	missions.tick(delta, player.global_position, car)
	_animate_npcs(delta)
	_autosave -= delta
	if _autosave <= 0.0:
		autosave()
	_update_hud(here)


func _find_interaction() -> void:
	_interaction = Callable()
	var text = ""
	var pos: Vector3 = player.global_position
	if car == null:
		if missions.can_talk(pos):
			text = "Talk to " + str(missions.step()["speaker"])
			_interaction = missions.talk
		else:
			for id in friends:
				if friends[id].position.distance_to(pos) < 2.8:
					text = "Chat with " + str(characters[id]["name"])
					_interaction = _chat.bind(id)
		if not _interaction.is_valid() and Vector2(pos.x - GARAGE.x, pos.z - GARAGE.z).length() < 6.0:
			var sedan = cars["sedan"]
			if sedan.health < sedan.max_health:
				text = "Repair the sedan (K%d)" % REPAIR_COST
				_interaction = _garage_repair
			elif GameState.completed_missions.has("homecoming"):
				text = "Respray the sedan (K%d)" % PAINT_COST
				_interaction = _garage_paint
	if not _interaction.is_valid() and car == null:
		var wagon = train.wagon_at(pos)
		if wagon >= 0:
			text = "Rob the goods wagon"
			_interaction = rob_wagon.bind(wagon)
		for id in places.counters:
			if places.counters[id].distance_to(pos) < 3.0:
				if id == "burger":
					text = "Buy and eat a burger (K50)"
					_interaction = eat_burger
				elif id == "club":
					text = "Buy a drink (K30)"
					_interaction = buy_drink
				elif player.armed:
					text = "Hold up the till"
					_interaction = hold_up
				else:
					text = "Buy body armour (K300)"
					_interaction = buy_armor
	if not _interaction.is_valid() and car == null:
		var job = hustles.offer_at(pos)
		if job != "":
			text = str(Hustles.JOBS[job][2])
			_interaction = start_hustle.bind(job)
	if not _interaction.is_valid() and car == null:
		var territory = turf.offer_at(pos)
		if territory != "":
			text = "Start a turf war for %s" % territory
			_interaction = start_turf.bind(territory)
		elif pos.distance_to(Shops.ARMOR_COUNTER) < 2.0:
			text = "Buy armour and ammunition (K400)"
			_interaction = buy_supplies
		elif pos.distance_to(Shops.GUN_COUNTER) < 2.0:
			for item in Shops.STOCK:
				if not owned.has(item[0]):
					text = "Buy %s (K%d)" % [Weapons.DATA[item[0]]["name"], item[1]]
					_interaction = buy_weapon.bind(item[0], item[1])
					break
	if car != null and car.id == "job_taxi":
		text = "Stop the taxi job" if taxi.active else "Start the taxi job"
		_interaction = _toggle_taxi
	var prompt = ""
	if text != "":
		prompt = "[%s]  %s" % [_key("interact", "TALK"), text]
	elif car == null and nearest_car() != null:
		prompt = "[%s]  Drive %s" % [_key("vehicle", "CAR"), nearest_car().spec["name"]]
	elif car == null and _jackable() != null:
		prompt = "[%s]  Take this vehicle" % _key("vehicle", "CAR")
	hud.set_prompt(prompt)


func _key(action: String, touch_label: String) -> String:
	return touch_label if Settings.is_touch() else Settings.key_name(action)


func _chat(id: String) -> void:
	_on_dialogue(str(characters[id]["name"]), characters[id]["lines"])
	if not GameState.decisions.has("met_" + id):
		GameState.decisions["met_" + id] = true
		GameState.trust[id] = int(GameState.trust.get(id, 0)) + 5


func _on_dialogue(speaker: String, lines: Array) -> void:
	_speaker = speaker
	hud.show_dialogue(speaker, lines)


## Named characters turn to you, wave once, and gesture while they talk.
func _animate_npcs(delta: float) -> void:
	for n in _npcs:
		var m = n["model"]
		var rel: Vector3 = player.global_position - m.global_position
		var near = car == null and Vector2(rel.x, rel.z).length() < 7.0
		if near and not n["near"]:
			n["greeted"] = 1.6
		n["near"] = near
		n["greeted"] = maxf(0.0, n["greeted"] - delta)
		var state = "move"
		if hud.dialogue_open() and _speaker == n["name"]:
			state = "talk"
		elif n["greeted"] > 0.0:
			state = "wave"
		if near:
			m.rotation.y = lerp_angle(m.rotation.y, atan2(-rel.x, -rel.z), minf(1.0, delta * 5.0))
		m.animate(delta, 0.0, state)


## The lead is armed from the start; others only after a pickup or a cheat.
func _is_outlaw() -> bool:
	return cheat_armed or characters[GameState.character_id].get("armed", false)


func _on_caught(banner: String, reason: String, fee: int) -> void:
	var busted = banner.begins_with("BUSTED")
	hud.banner("BUSTED" if busted else "WASTED", "", Color("9fc4ff") if busted else Color("c81e22"),
		Color(0.05, 0.1, 0.25, 0.6) if busted else Color(0.35, 0.33, 0.33, 0.65))
	taxi.stop()
	hustles.stop()
	turf.stop()
	wanted.set_stars(0)
	GameState.add_money(-fee)
	player.health = 100.0
	if not missions.active.is_empty() and missions.active.get("armed_only", false) and GameState.mission_step > 0:
		missions.fail(reason)
	else:
		if car != null:
			exit_vehicle(true)
		player.set_armed(false)
		player.global_position = SPAWN
		rig.snap()
	hud.toast(banner, 6.0)


func fire() -> void:
	if not player.armed or _reload > 0.0 or _fire_wait > 0.0 or _eating > 0.0:
		return
	var stats: Dictionary = Weapons.DATA[weapon]
	if stats.get("melee", false):
		strike()
		return
	_fire_wait = stats["wait"]
	ammo -= 1
	if ammo <= 0:
		_reload = stats["reload"]
	Sfx.play("shot")
	rig.shake(0.03)
	var from: Vector3 = rig.camera.global_position
	var aim: Vector3 = -rig.camera.global_transform.basis.z
	var target = _find_lock()
	if target != null:
		aim = (target["model"].global_position + Vector3(0, 1.1, 0) - from).normalized()
	var muzzle: Vector3 = player.global_position + Vector3(0, 1.35, 0) + aim * 0.7
	for p in peds:
		p.scare(player.global_position)
	wanted.crime(1)
	for i in int(stats["pellets"]):
		var jitter = float(stats["spread"])
		var dir = (aim + Vector3(randf_range(-jitter, jitter), randf_range(-jitter, jitter), randf_range(-jitter, jitter))).normalized()
		if weapon == "rocket":
			_blast(from, dir, muzzle, 90.0, 6.0)
		else:
			_bullet(from, dir, muzzle, int(stats["damage"]))


func _cast(from: Vector3, dir: Vector3, reach: float) -> Dictionary:
	var query = PhysicsRayQueryParameters3D.create(from, from + dir * reach, 1 | 4 | 8)
	if car != null:
		query.exclude = [car.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)


## One round. People have no physics bodies, so test how close the shot passes.
func _bullet(from: Vector3, dir: Vector3, muzzle: Vector3, damage: int) -> void:
	var hit = _cast(from, dir, 80.0)
	var reach = 80.0 if hit.is_empty() else from.distance_to(hit["position"])
	var end: Vector3 = from + dir * reach
	for box in boxes:
		if _ray_hits(from, dir, reach, box.global_position, 1.0):
			Effects.tracer(self, muzzle, box.global_position)
			_break_box(box)
			return
	for o in _enemies():
		var chest: Vector3 = o["model"].global_position + Vector3(0, 1.1, 0)
		if o["health"] > 0 and _ray_hits(from, dir, reach, chest, 0.6):
			Effects.tracer(self, muzzle, chest)
			_harm(o, damage)
			return
	Effects.tracer(self, muzzle, end)
	for p in peds:
		if p.visible and not p.dead and _ray_hits(from, dir, reach, p.global_position + Vector3(0, 1.1, 0), 0.5):
			kill_ped(p)
			return
	for d in places.dancers:
		if not d.dead and _ray_hits(from, dir, reach, d.global_position + Vector3(0, 1.1, 0), 0.5):
			kill_ped(d)
			return
	for animal in get_tree().get_nodes_in_group("animal"):
		if not animal.dead and _ray_hits(from, dir, reach + 0.5, animal.global_position + Vector3(0, 0.45, 0), 0.6):
			_kill_animal(animal)
			return
	get_tree().call_group("animal", "startle", player.global_position)
	if _ray_hits(from, dir, reach, ambient.heli_position() + Vector3(0, 1.5, 0), 3.5):
		ambient.shot(14.0 * damage)
		return
	if not hit.is_empty() and hit["collider"].has_method("shot"):
		hit["collider"].shot(14.0 * damage, hit["position"])
		wanted.crime(1)


func _break_box(box) -> void:
	boxes.erase(box)
	box.queue_free()
	missions.targets_left = boxes.size()
	Sfx.play("crash")


func _harm(who: Dictionary, damage: int) -> void:
	who["health"] -= damage
	Gore.spray(self, who["model"].global_position + Vector3(0, 1.25, 0))
	if wanted.officers.has(who):
		wanted.crime(1)
	if who["health"] <= 0:
		_fell(who)


## A rocket, shell or missile: flies along the ray and bursts where it lands.
func _blast(from: Vector3, dir: Vector3, muzzle: Vector3, reach: float, radius: float) -> void:
	var hit = _cast(from, dir, reach)
	var at: Vector3 = from + dir * reach if hit.is_empty() else hit["position"]
	# Stop at the first person or target, or at the ground.
	for o in _enemies():
		var chest: Vector3 = o["model"].global_position + Vector3(0, 1.0, 0)
		if o["health"] > 0 and _ray_hits(from, dir, from.distance_to(at), chest, 1.2):
			at = chest
	if dir.y < 0.0 and from.y + dir.y * from.distance_to(at) < 0.0:
		at = from + dir * (from.y / -dir.y)
	Effects.tracer(self, muzzle, at)
	explode(at, radius)


func explode(at: Vector3, radius: float) -> void:
	Effects.explosion(self, at, radius)
	Sfx.play("crash")
	rig.shake(0.15)
	wanted.crime(2)
	_blast_damage(at, radius + 1.0, 220.0, true)


func _ray_hits(from: Vector3, dir: Vector3, reach: float, point: Vector3, radius: float) -> bool:
	var along = (point - from).dot(dir)
	return along > 0.0 and along < reach + radius and (from + dir * along).distance_to(point) < radius


func _combat(delta: float) -> void:
	_fire_wait -= delta
	if _reload > 0.0:
		_reload -= delta
		if _reload <= 0.0:
			ammo = int(Weapons.DATA[weapon]["mag"])
	var has_gun = car != null and car.spec.has("gun")
	if touch.armed != _is_outlaw():
		touch.armed = _is_outlaw()
		touch.queue_redraw()
	touch.set_mode(car != null, car != null and car.spec.has("lift"), has_gun)
	var trigger = Input.is_action_pressed("shoot") and Engine.get_physics_frames() - _resumed_at > 10
	if car == null and _is_outlaw() and not hud.dialogue_open():
		if Input.is_action_just_pressed("weapon"):
			cycle_weapon()
		if trigger:
			fire()
	elif car == null and not hud.dialogue_open() and trigger:
		strike()
	elif has_gun and trigger and _fire_wait <= 0.0:
		_fire_vehicle_gun()
	var at: Vector3 = car.global_position if car != null else player.global_position
	var moving: float = absf(car.speed()) if car != null else player.velocity.length()
	# Nobody can walk up and arrest a tank or an aircraft.
	if has_gun or (car != null and car.spec.has("lift")):
		moving = 99.0
	_take_fire(wanted.tick(delta, at, moving))
	_tick_guards(delta, at)
	_tick_wrecks(delta)
	var word = hustles.tick(delta, self)
	if word == "":
		word = turf.tick(delta, self)
	if word != "":
		hud.toast(word, 3.0)
	_tick_spray(delta)
	if missions.step().get("type", "") == "wreck":
		var standing = 0
		for i in FLEET:
			var id = "fleet_%d" % i
			if spawned.has(id) and not spawned[id].has_meta("burnt"):
				standing += 1
		missions.targets_left = standing
	_tick_drops(delta)
	_tick_radio()
	var note = taxi.tick(delta, car)
	if note != "":
		hud.toast(note, 3.0)
	_lock_on = _find_lock()
	var mark = Vector2.ZERO
	if _lock_on != null:
		var chest: Vector3 = _lock_on["model"].global_position + Vector3(0, 1.1, 0)
		if not rig.camera.is_position_behind(chest):
			mark = rig.camera.unproject_position(chest)
	hud.set_lock(mark)
	_tick_road_kills(delta)
	_eating = maxf(0.0, _eating - delta)
	_till_wait -= delta
	if player.health <= 0.0:
		if car != null:
			exit_vehicle(true)
		_on_caught("TAKEN TO HOSPITAL. Fee K150.", "You were hurt.", 150)
	ambient.chasing = wanted.stars >= 3
	ambient.quarry = at
	if has_gun:
		hud.set_combat(wanted.stars, 99, "ROCKET")
	elif player.armed:
		hud.set_combat(wanted.stars, ammo, Weapons.DATA[weapon]["name"])
	else:
		hud.set_combat(wanted.stars, -1)


## Holstered, then each owned weapon in turn, then holstered again.
func cycle_weapon() -> void:
	if not player.armed:
		player.set_armed(true)
	else:
		var i = owned.find(weapon)
		if i == owned.size() - 1:
			player.set_armed(false)
			_equip(owned[0])
		else:
			_equip(owned[i + 1])
	touch.queue_redraw()


func _equip(id: String) -> void:
	clips[weapon] = ammo
	weapon = id
	player.held = id
	if player.armed:
		player.set_armed(true)
	ammo = int(clips.get(id, Weapons.DATA[id]["mag"]))
	_reload = Weapons.DATA[id]["reload"] if ammo <= 0 else 0.0


func give_weapon(id: String) -> void:
	if not owned.has(id):
		owned.append(id)
		owned.sort_custom(func(a, b): return Weapons.ORDER.find(a) < Weapons.ORDER.find(b))
	clips[id] = Weapons.DATA[id]["mag"]
	if id == weapon:
		ammo = clips[id]
		_reload = 0.0
	cheat_armed = true
	GameState.decisions["weapons"] = owned.duplicate()


func _fire_vehicle_gun() -> void:
	_fire_wait = 0.9
	var dir: Vector3 = car.forward()
	var muzzle: Vector3 = car.global_position + Vector3(0, 2.2, 0) + dir * (float(car.spec.get("view", 12.0)) * 0.4)
	if car.global_position.y > 3.0:
		dir = (dir + Vector3.DOWN * 0.3).normalized()
	Sfx.play("shot")
	_blast(muzzle, dir, muzzle, 150.0, 7.0)


func _take_fire(amount: float) -> void:
	if amount <= 0.0:
		return
	if car == null:
		player.hurt(amount)
	elif str(car.spec["body"]) != "tank":
		# The bodywork takes most of it.
		car.health = maxf(0.0, car.health - amount * 0.7)
		player.hurt(amount * 0.25)


func _tick_guards(delta: float, at: Vector3) -> void:
	for g in guards + turf.gang:
		var m = g["model"]
		if g["health"] <= 0:
			continue
		var rel: Vector3 = at - m.global_position
		rel.y = 0
		var d = rel.length()
		if d > 32.0 or at.y > 8.0 or not wanted._clear_shot(m.global_position, at):
			m.animate(delta, 0.0)
			continue
		m.rotation.y = atan2(-rel.x, -rel.z)
		if d > 11.0:
			m.position += rel / d * 2.6 * delta
			m.animate(delta, 2.6)
		else:
			m.animate(delta, 0.0)
		g["wait"] -= delta
		if g["wait"] <= 0.0 and not hud.dialogue_open():
			g["wait"] = randf_range(1.0, 1.7)
			_take_fire(wanted._police_shot(m.global_position + Vector3(0, 1.4, 0), at, 0.5, 6.0))
	if missions.step().get("type", "") == "fight":
		missions.targets_left = guards.filter(func(x): return x["health"] > 0).size()


func _spawn_guards(centre: Vector3, count: int) -> void:
	for i in count:
		var look = _civilian(200 + i)
		look["outfits"][0]["top"] = "17171a"
		look["outfits"][0]["legs"] = "17171a"
		look["glasses"] = "0a0a0a"
		var m = Model.new()
		add_child(m)
		m.build(look, 0)
		var a = i * TAU / count
		m.position = centre + Vector3(cos(a), 0, sin(a)) * 3.5
		m.show_gun(true)
		var tag = Kit.label(m, "Crownline", Vector3(0, 2.25, 0), 0.0, 0.25, Color("ff6b5a"))
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		guards.append({"model": m, "health": 3, "wait": 1.5})


func _build_pickups() -> void:
	var colours = {"health": "d8262c", "armor": "e8ebf0", "smg": "e7b416", "shotgun": "e8781e", "rifle": "2a7a3a", "rocket": "6a2aa8"}
	for entry in PICKUPS:
		var node = Node3D.new()
		add_child(node)
		node.position = entry[1]
		var box = Kit.box(node, Vector3(0.6, 0.35, 0.35), Vector3(0, 0.9, 0), Color(colours[entry[0]]))
		box.material_override = Kit.material(Color(colours[entry[0]]), 1.2)
		var tag = Kit.label(node, str(entry[0]).to_upper(), Vector3(0, 1.45, 0), 0.0, 0.22, Color.WHITE)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		pickups.append({"kind": entry[0], "node": node, "wait": 0.0})


func _tick_pickups(delta: float) -> void:
	for item in pickups:
		var node = item["node"]
		node.rotation.y += delta * 2.0
		item["wait"] = maxf(0.0, item["wait"] - delta)
		node.visible = item["wait"] == 0.0
		if not node.visible or car != null or node.position.distance_to(player.global_position) > 1.6:
			continue
		var kind: String = item["kind"]
		if kind == "health":
			player.health = 100.0
		elif kind == "armor":
			player.armor = 100.0
		else:
			give_weapon(kind)
		item["wait"] = 45.0
		Sfx.play("pickup")
		hud.toast("Picked up: " + kind, 2.0)


func open_cheats() -> void:
	get_tree().paused = true
	touch.release_all()
	touch.visible = false
	cheat_pad.open()
	_set_mouse(false)


func close_cheats() -> void:
	cheat_pad.visible = false
	set_paused(false)


func run_cheat(code: String) -> void:
	close_cheats()
	var note = ""
	for entry in Cheats.CODES:
		if entry[1] == code:
			note = entry[2]
	match code:
		"weapons":
			for id in Weapons.ORDER:
				give_weapon(id)
			if car == null:
				player.set_armed(true)
		"health":
			player.health = 100.0
			player.armor = 100.0
		"wanted":
			wanted.set_stars(wanted.stars + 1)
		"clear":
			wanted.set_stars(0)
		_:
			spawn_vehicle(code)
	Sfx.play("success")
	hud.toast("CHEAT ACTIVATED: " + note, 3.0)


## Spawns a cheat vehicle and puts you in it. Aircraft start on Cairo Road.
func spawn_vehicle(kind: String) -> void:
	if car != null:
		exit_vehicle(true)
	var data: Dictionary = Cheats.VEHICLES[kind]
	_remove_spawned(kind)
	# Only one aircraft at a time, so the runway stays free.
	if data.has("lift"):
		for id in spawned.keys():
			if Cheats.VEHICLES.has(id) and spawned[id].spec.has("lift"):
				_remove_spawned(id)
	var v
	if kind == "tank":
		v = Tank.new()
	elif kind == "helicopter":
		v = Helicopter.new()
	elif data.has("lift"):
		v = Aircraft.new()
	else:
		v = Vehicle.new()
	# Planes need the road as a runway; everything else appears beside you.
	var needs_runway = data.has("lift") and kind != "helicopter"
	add_child(v)
	v.setup(kind, data)
	var spot = Vector3(3.5, 0.1, 60)
	if not needs_runway:
		var facing = Basis(Vector3.UP, rig.yaw)
		for offset in [facing * Vector3(0, 0, -6), facing * Vector3(5, 0, 0), facing * Vector3(-5, 0, 0), facing * Vector3(0, 0, 6)]:
			var here: Vector3 = player.global_position + offset
			here.y = 0.1
			if _is_clear(here, v):
				spot = here
				break
	v.position = spot
	v.rotation.y = 0.0 if spot.x == 3.5 else rig.yaw
	v.crashed.connect(_on_crash.bind(v))
	spawned[kind] = v
	enter_vehicle(v)
	rig.yaw = v.rotation.y
	rig.snap()


func _is_clear(at: Vector3, v) -> bool:
	var shape = SphereShape3D.new()
	shape.radius = 3.2
	var query = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1 | 4 | 8
	query.exclude = [v.get_rid()]
	query.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 3.6, 0))
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Creates what a new mission step needs, once.
func _sync_mission() -> void:
	var s = missions.step()
	var key = "" if s.is_empty() else "%s:%d" % [missions.active["id"], GameState.mission_step]
	var fresh = key != _synced_step
	_synced_step = key
	var kind = "" if s.is_empty() else str(s["type"])
	if fresh:
		for box in boxes:
			box.queue_free()
		boxes.clear()
		for g in guards:
			g["model"].queue_free()
		guards.clear()
		if kind == "fight":
			var count = int(s.get("count", 4))
			_spawn_guards(missions.target(), count)
			missions.targets_left = count
		elif kind == "shoot":
			for i in 3:
				var box = Node3D.new()
				add_child(box)
				box.position = missions.target() + Vector3(i * 3.0 - 3.0, 0.7, 0)
				Kit.box(box, Vector3(0.9, 1.4, 0.7), Vector3.ZERO, Color("5a2ca0"))
				Kit.label(box, "CL", Vector3(0, 0.2, -0.37), PI, 0.5, Color("ffd36b"))
				boxes.append(box)
			missions.targets_left = 3
		elif kind == "wreck":
			for i in FLEET:
				var id = "fleet_%d" % i
				_remove_spawned(id)
				_make_vehicle(id, "car", _street_data("pickup", "17171a", "Crownline truck"), missions.target() + Vector3(i * 5.0 - 5.0, 0.1, 0), 0.0)
			missions.targets_left = FLEET
		elif kind == "rob_train":
			missions.targets_left = 1
		elif kind == "escape":
			wanted.set_stars(int(s.get("stars", 3)))
	if kind == "escape":
		missions.stars = wanted.stars


func start_turf(id: String) -> void:
	hustles.stop()
	taxi.stop()
	turf.start(id)
	hud.toast("The %s crew is coming. Three waves." % id, 4.0)


## Driving into the bay repairs and repaints, and the police lose the trail.
func _tick_spray(delta: float) -> void:
	_spray_wait -= delta
	if car == null or _spray_wait > 0.0:
		return
	if Vector2(car.global_position.x - Shops.SPRAY.x, car.global_position.z - Shops.SPRAY.z).length() > 3.2:
		return
	if wanted.stars == 0 and car.health >= car.max_health:
		return
	_spray_wait = 8.0
	if not _spend(Shops.SPRAY_COST):
		return
	car.repair()
	car.repaint(Color(PAINTS[randi() % PAINTS.size()]))
	wanted.set_stars(0)
	Sfx.play("success")
	hud.toast("Fresh paint. The police are looking for another car.", 3.5)


func buy_weapon(id: String, price: int) -> void:
	if _spend(price):
		give_weapon(id)
		_equip(id)
		Sfx.play("pickup")


func buy_supplies() -> void:
	if not _spend(400):
		return
	player.armor = 100.0
	for id in owned:
		clips[id] = Weapons.DATA[id]["mag"]
	ammo = int(Weapons.DATA[weapon]["mag"])
	_reload = 0.0
	Sfx.play("pickup")


func start_hustle(id: String) -> void:
	turf.stop()
	taxi.stop()
	if id == "delivery":
		_remove_spawned("job_bicycle")
		_make_vehicle("job_bicycle", "car", _street_data("bicycle", "1d8a4e", "Delivery bicycle"), Vector3(-9.0, 0.1, 72), 0.0)
	hud.toast(hustles.start(id), 4.0)


func _toggle_taxi() -> void:
	if taxi.active:
		taxi.stop()
		hud.toast("Taxi job over.", 2.0)
	else:
		taxi.start(_civilian(400 + randi() % 50), car.global_position)
		hud.toast("Taxi job started. Pick up the fare at the marker.", 3.0)


## The radio plays in vehicles; the club has its own music.
func _tick_radio() -> void:
	if car != null and Input.is_action_just_pressed("radio"):
		station = (station + 1) % Sfx.STATIONS.size()
		hud.toast(Sfx.STATIONS[station], 2.0)
	if car != null:
		Sfx.tune(station)
	elif player.global_position.distance_to(places.PLACES["club"][0]) < 9.0:
		Sfx.tune(2)
	else:
		Sfx.tune(0)


## The nearest armed enemy in front of the camera, for auto-aim.
func _find_lock():
	if car != null or not player.armed or weapon == "whip":
		return null
	var from: Vector3 = rig.camera.global_position
	var ahead: Vector3 = -rig.camera.global_transform.basis.z
	var best = null
	var best_score = 0.9
	for o in _enemies():
		var chest: Vector3 = o["model"].global_position + Vector3(0, 1.1, 0)
		if o["health"] <= 0 or chest.distance_to(player.global_position) > 40.0:
			continue
		var score = ahead.dot((chest - from).normalized())
		if score > best_score and wanted._clear_shot(player.global_position, o["model"].global_position):
			best = o
			best_score = score
	return best


func _spend(amount: int) -> bool:
	if GameState.money < amount:
		hud.toast("Not enough money.")
		return false
	GameState.add_money(-amount)
	Sfx.play("pickup")
	return true


func eat_burger() -> void:
	if _eating > 0.0 or not _spend(50):
		return
	player.set_armed(false)
	_eating = 2.6
	player.model.gesture("eat", 2.6)
	var bun = Node3D.new()
	player.model.add_child(bun)
	bun.position = Vector3(0.12, 1.3, -0.25)
	for layer in [["d9963f", 0.045, 0.0], ["5a2d16", 0.02, -0.03], ["4f8a34", 0.008, -0.045], ["d9963f", 0.025, -0.065]]:
		Kit.cylinder(bun, 0.075, 0.075, layer[1], Vector3(0, layer[2], 0), Color(layer[0]))
	var tween = bun.create_tween()
	tween.tween_interval(2.4)
	tween.tween_callback(bun.queue_free)
	player.health = minf(100.0, player.health + 40.0)
	hud.toast("You ate a burger. Health up.", 2.5)


func buy_drink() -> void:
	if _spend(30):
		player.model.gesture("eat", 1.8)
		player.stamina = 100.0
		player.health = minf(100.0, player.health + 10.0)


func buy_armor() -> void:
	if _spend(300):
		player.armor = 100.0


func hold_up() -> void:
	if _till_wait > 0.0:
		hud.toast("The till is empty.")
		return
	_till_wait = 90.0
	var take = randi_range(20, 60) * 10
	GameState.add_money(take)
	wanted.set_stars(maxi(wanted.stars, 2))
	Sfx.play("pickup")
	hud.toast("You took K%d from the till." % take)


func rob_wagon(i: int) -> void:
	train.looted.append(i)
	var take = randi_range(60, 140) * 10
	GameState.add_money(take)
	wanted.set_stars(maxi(wanted.stars, 3))
	Sfx.play("success")
	hud.toast("Goods wagon cracked: K%d" % take, 4.0)
	if missions.step().get("type", "") == "rob_train":
		missions.targets_left = 0


# Killing, loot and fists.
func kill_ped(p) -> void:
	if p.dead:
		return
	p.kill()
	Gore.spray(self, p.global_position + Vector3(0, 1.2, 0))
	Gore.pool(self, p.global_position)
	_drop("money", p.global_position + Vector3(0.7, 0, 0.3), randi_range(2, 15) * 10)
	wanted.crime(1)


func _fell(who: Dictionary) -> void:
	var m = who["model"]
	var at: Vector3 = m.global_position
	m.die(randf() < 0.6)
	Gore.pool(self, at)
	if wanted.officers.has(who):
		wanted.officers.erase(who)
		corpses.append({"node": m, "time": 30.0})
		_drop("rifle" if who.get("army", false) else "pistol", at + Vector3(0.8, 0, 0.2), 0)
		if not who.get("army", false):
			_drop("whip", at + Vector3(-0.8, 0, -0.2), 0)
	elif not who.has("thug"):
		_drop("smg", at + Vector3(0.8, 0, 0.2), 0)
	_drop("money", at + Vector3(0.1, 0, 0.9), randi_range(5, 30) * 10)


func _drop(kind: String, at: Vector3, value: int) -> void:
	var node = Node3D.new()
	add_child(node)
	node.position = Vector3(at.x, 0.12, at.z)
	if kind == "money":
		for i in 4:
			var note = Kit.box(node, Vector3(0.3, 0.015, 0.15), Vector3(randf_range(-0.12, 0.12), i * 0.018, randf_range(-0.12, 0.12)), Color("3f9a3a"))
			note.rotation.y = randf() * TAU
	else:
		var gun = Guns.build(kind)
		gun.rotation.z = PI / 2
		gun.scale = Vector3.ONE * 1.4
		node.add_child(gun)
	drops.append({"kind": kind, "node": node, "value": value, "time": 45.0})


func _tick_drops(delta: float) -> void:
	for item in drops.duplicate():
		item["time"] -= delta
		var node = item["node"]
		var near = car == null and node.position.distance_to(player.global_position) < 1.3
		if near:
			if item["kind"] == "money":
				GameState.add_money(item["value"])
				hud.toast("+K%d" % item["value"], 1.2)
			else:
				give_weapon(item["kind"])
				hud.toast("Picked up: " + str(item["kind"]), 1.5)
			Sfx.play("pickup")
		if near or item["time"] <= 0.0:
			node.queue_free()
			drops.erase(item)
	for body in corpses.duplicate():
		body["time"] -= delta
		if body["time"] <= 0.0 or not is_instance_valid(body["node"]):
			if is_instance_valid(body["node"]):
				body["node"].queue_free()
			corpses.erase(body)


## Punches and whip cracks reach whoever is just in front.
func strike() -> void:
	if _fire_wait > 0.0 or _eating > 0.0:
		return
	var whip = player.armed and weapon == "whip"
	_fire_wait = 0.55 if whip else 0.45
	player.model.gesture("punch", 0.35)
	var forward: Vector3 = -player.model.global_transform.basis.z
	var reach = 3.4 if whip else 1.6
	var hit = false
	for p in peds:
		var rel: Vector3 = p.global_position - player.global_position
		if p.visible and not p.dead and rel.length() < reach and rel.normalized().dot(forward) > 0.3:
			hit = true
			p.scare(player.global_position)
			p.bruises += 2 if whip else 1
			if p.bruises >= 4:
				kill_ped(p)
			elif p.bruises >= 2:
				p.down = 4.0
				wanted.crime(1)
	for animal in get_tree().get_nodes_in_group("animal"):
		var rel: Vector3 = animal.global_position - player.global_position
		if not animal.dead and rel.length() < reach and rel.normalized().dot(forward) > 0.3:
			hit = true
			animal.startle(player.global_position)
			var bruises = int(animal.get_meta("bruises", 0)) + (2 if whip else 1)
			animal.set_meta("bruises", bruises % 4)
			if bruises >= 4:
				_kill_animal(animal)
	for o in _enemies():
		var rel: Vector3 = o["model"].global_position - player.global_position
		if o["health"] > 0 and rel.length() < reach and rel.normalized().dot(forward) > 0.3:
			hit = true
			_harm(o, 2 if whip else 1)
	if hit:
		Sfx.play("step", 2.0)
		rig.shake(0.05)


## Cars are weapons too.
func _tick_road_kills(delta: float) -> void:
	_road_kill_wait -= delta
	if car == null or absf(car.speed()) < 6.0:
		return
	for p in peds:
		if p.visible and not p.dead and p.global_position.distance_to(car.global_position) < 2.2:
			kill_ped(p)
	for d in places.dancers:
		if not d.dead and d.global_position.distance_to(car.global_position) < 2.2:
			kill_ped(d)
	for animal in get_tree().get_nodes_in_group("animal"):
		if not animal.dead and animal.global_position.distance_to(car.global_position) < 2.0:
			_kill_animal(animal)
	for o in _enemies():
		if o["health"] > 0 and o["model"].global_position.distance_to(car.global_position) < 2.2:
			_harm(o, 9)


func _on_shell(at: Vector3) -> void:
	Effects.explosion(self, at, 4.0)
	Sfx.play("crash")
	rig.shake(0.15)
	var here: Vector3 = car.global_position if car != null else player.global_position
	if here.distance_to(at) < 5.0:
		_take_fire(30.0)


func _tell(pages: Array) -> void:
	if DisplayServer.get_name() == "headless":
		return
	get_tree().paused = true
	touch.release_all()
	touch.visible = false
	_set_mouse(false)
	story.open(pages)


func _garage_repair() -> void:
	if GameState.money < REPAIR_COST:
		hud.toast("Not enough money.")
		return
	GameState.add_money(-REPAIR_COST)
	cars["sedan"].repair()
	Sfx.play("pickup")


func _garage_paint() -> void:
	if GameState.money < PAINT_COST:
		hud.toast("Not enough money.")
		return
	GameState.add_money(-PAINT_COST)
	var sedan = cars["sedan"]
	var i = PAINTS.find(sedan.color.to_html(false))
	sedan.repaint(Color(PAINTS[(i + 1) % PAINTS.size()]))
	Sfx.play("pickup")


func _area_name(p: Vector3) -> String:
	for town in District.TOWNSHIPS:
		if town[1].has_point(Vector2(p.x, p.z)):
			return str(town[0]).capitalize()
	if absf(p.x) < 10.0:
		return "Cairo Road"
	if absf(p.z) < 10.0:
		return "Great East Road"
	if p.x < 0.0:
		return "Central Business District" if p.z < 0.0 else "City Market"
	return "Hill View" if p.z < 0.0 else "Kamwala Compound"


func _update_hud(here: Vector3) -> void:
	var s = missions.step()
	hud.set_objective(missions.objective())
	var jobs: Array = []
	for id in Hustles.JOBS:
		jobs.append([Hustles.JOBS[id][0], "J", Color("9dffa0")])
	hud.set_status(player.health, player.stamina, player.armor)
	var blips = [[GARAGE, "G", Color("7dd0ff")], [Vector3(-11, 0, -40), "C", Color("ffffff")]]
	for id in places.PLACES:
		blips.append([places.counters[id], places.PLACES[id][4], Color("ffb347")])
	blips.append([Vector3(72, 0, -228), "A", Color("b0e0ff")])
	blips.append([Vector3(Train.LINE, 0, Train.HALT), "R", Color("c8c8c8")])
	blips.append_array(jobs)
	for id in Turf.TURFS:
		blips.append([Turf.TURFS[id], "W", Color("5fe08a") if Turf.owns(id) else Color("c87bff")])
	blips.append([Shops.SPRAY, "P", Color("ffe066")])
	blips.append([Shops.GUN_COUNTER, "K", Color("ff8a5c")])
	for id in friends:
		blips.append([friends[id].position, {"mutale": "S", "temba": "T", "lubinda": "L"}.get(id, "?"), Color("ff9ad0")])
	hud.set_area(_area_name(here))
	hud.set_vehicle(car)
	hud.set_speed_lines(absf(car.speed()) if car != null else 0.0)
	_toolbox.visible = not s.is_empty() and str(s["type"]) == "collect"
	_beacon.visible = not s.is_empty()
	var goal = missions.target()
	var marked = not s.is_empty()
	if taxi.active:
		goal = taxi.goal
		marked = true
		_beacon.visible = true
		hud.set_objective(taxi.label())
	if hustles.active != "":
		goal = hustles.goal
		marked = true
		_beacon.visible = true
		hud.set_objective(hustles.label())
	if turf.active != "":
		goal = turf.goal
		marked = true
		_beacon.visible = true
		hud.set_objective(turf.label())
	_beacon.position = goal + Vector3(0, 6, 0)
	for map in [hud.minimap, hud.big_map]:
		map.center = here
		map.blips = blips
		map.heading = rig.yaw
		map.goal = goal
		map.has_goal = marked
		map.queue_redraw()
