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

const SPAWN = Vector3(34, 0.1, 18)
const GARAGE = Vector3(36, 0, 36)
const PARKING = {"sedan": [Vector3(24, 0.1, 22), 0.0], "pickup": [Vector3(46, 0.1, -36), PI],
	"minibus": [Vector3(-30, 0.1, 26), PI / 2], "motorbike": [Vector3(48, 0.1, 30), PI / 2],
	"saloon": [Vector3(-48, 0.1, -34), PI / 2], "hatchback": [Vector3(50, 0.1, -50), PI],
	"suv": [Vector3(-48, 0.1, 50), PI / 2], "bus": [Vector3(0, 0.1, -68), 0.0]}
const REPAIR_COST = 100
const PAINT_COST = 150
## Aircraft parked at the airstrip: [id, kind, position, yaw].
const AIRPORT = [["air_plane", "plane", Vector3(50, 0.1, -228), PI], ["air_jet", "jet", Vector3(72, 0.1, -228), PI],
	["air_helicopter", "helicopter", Vector3(94, 0.1, -228), PI]]
const STORY = [["LUSAKA, THREE YEARS LATER", "Kondwani Phiri left Lusaka after one bad night and a worse debt. He sent money home when he could, which was not often. Now the bus has put him down on Cairo Road with one bag and no plan."],
	["THE MAN WHO BOUGHT THE DEBTS", "While he was away, a promoter called Silas Kade came to town. His company, Crownline, buys what people owe. Then the sums grow. Ma M's garage, Mutale's sound system, half the market: all of it is in Kade's book."],
	["YOUR PEOPLE", "Ma M raised you. Mutale plays the music, Temba records everything, and Lubinda is the man who first walked you into Kade's office. Start at the garage."]]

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
var _traffic_routes: Array = []
var peds: Array = []
var _ambient_peds: Array = []
var _plaza_dancers: Array = []
var _plaza_watchers: Array = []
var _pedestrian_loops: Array = []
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
var _loading_overlay: CanvasLayer
var _loading_label: Label
var _game_ready: bool = false
var _side_job_npcs: Array = []
var _carry_prop: Node3D
var _carry_source_node: Node3D


func _ready() -> void:
	_show_loading_overlay()
	await get_tree().process_frame
	Settings.apply_video(get_viewport())
	characters = _data("res://data/characters/characters.json")
	district = District.new()
	add_child(district)
	await district.build_completed
	_set_loading_message("Populating the streets...")
	add_child(StreetProps.new())
	cycle = SkyCycle.new()
	cycle.district = district
	add_child(cycle)
	_spawn_vehicles()
	_spawn_player()
	await get_tree().process_frame
	await _spawn_people()
	await _spawn_traffic()
	ambient = Ambient.new()
	add_child(ambient)
	for spot in [Vector3(18, 0, -36), Vector3(23, 0, -36)]:
		ambient.add_police(spot, PI)
	wanted = Wanted.new()
	wanted.player = player
	wanted.vehicle_data = {"name": "Police", "body": "police_car" if Slot.exists("vehicles", "police_car") else ("police" if Slot.exists("vehicles", "police") else "pickup"), "color": "f4f4ef", "max_speed": 25.0, "accel": 11.0, "turn": 2.1, "health": 80}
	add_child(wanted)
	train = Train.new()
	add_child(train)
	taxi = TaxiJob.new()
	add_child(taxi)
	places = district.places
	_build_markers()
	_set_loading_message("Preparing missions and controls...")
	_build_ui()
	_park_vehicles()
	missions = Missions.new()
	add_child(missions)
	missions.carry_changed.connect(_set_carry_visual)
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
	var resumed = GameState.loading
	_restore()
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
	_game_ready = true
	if is_instance_valid(_loading_overlay):
		_loading_overlay.queue_free()


func _show_loading_overlay() -> void:
	_loading_overlay = CanvasLayer.new()
	_loading_overlay.layer = 100
	_loading_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_loading_overlay)
	var background = ColorRect.new()
	background.color = Color("10131c")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading_overlay.add_child(background)
	var centre = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading_overlay.add_child(centre)
	var stack = VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 12)
	centre.add_child(stack)
	var title = Label.new()
	title.text = "GRAND THEFT LUSAKA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("f3f0e8"))
	stack.add_child(title)
	_loading_label = Label.new()
	_loading_label.text = "Building the city..."
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_label.add_theme_font_size_override("font_size", 18)
	_loading_label.add_theme_color_override("font_color", Color("e7b416"))
	stack.add_child(_loading_label)


func _set_loading_message(message: String) -> void:
	if is_instance_valid(_loading_label):
		_loading_label.text = message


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
	_pedestrian_loops.clear()
	for bx in [-1.0, 1.0]:
		for bz in [-1.0, 1.0]:
			_pedestrian_loops.append([Vector3(bx * 11.0, 0, bz * 11.0), Vector3(bx * 69.5, 0, bz * 11.0),
				Vector3(bx * 69.5, 0, bz * 71.0), Vector3(bx * 11.0, 0, bz * 71.0)])
	var desired = int(Settings.preset()["peds"])
	for i in desired:
		_spawn_ambient_ped(i)
		if i % 4 == 3:
			await get_tree().process_frame
	_sync_plaza_population(desired)
	# Friends and mission characters are few and remain present at every quality.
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
	var auntie = _civilian(79)
	auntie["hair"] = "braids"
	auntie["outfits"][0]["top"] = "e7b416"
	_side_job_npcs.append({"id": "market_hustle", "model": _npc(auntie, Vector3(228, 0, 36), "Auntie Loveness"), "title": "Market Hustle"})
	var coach = _civilian(80)
	coach["beard"] = true
	coach["outfits"][0]["top"] = "1d6b43"
	_side_job_npcs.append({"id": "kanyama_watch", "model": _npc(coach, Vector3(-228, 0, 236), "Coach Bwalya"), "title": "Keep the Pitch Safe"})
	var chola = _civilian(81)
	chola["hair"] = "cap"
	chola["outfits"][0]["top"] = "2366c9"
	_side_job_npcs.append({"id": "northmead_courier", "model": _npc(chola, Vector3(228, 0, -236), "Chola"), "title": "Northmead Night Run"})


func _spawn_ambient_ped(i: int) -> void:
	if _pedestrian_loops.is_empty():
		return
	var p = Pedestrian.new()
	add_child(p)
	var loop: Array = _pedestrian_loops[i % _pedestrian_loops.size()]
	p.setup(_civilian(i), 0, loop, i / 4)
	p.position = p.position.lerp(loop[(i / 4 + 1) % 4], fposmod(i * 0.173, 0.9))
	p.pace = 1.1 + (i % 5) * 0.15
	p.player = player
	_ambient_peds.append(p)
	peds.append(p)


func _sync_people_population(desired: int) -> void:
	desired = clampi(desired, 1, 26)
	while _ambient_peds.size() < desired:
		_spawn_ambient_ped(_ambient_peds.size())
	while _ambient_peds.size() > desired:
		var p = _ambient_peds.pop_back()
		peds.erase(p)
		if is_instance_valid(p):
			p.queue_free()


func _sync_plaza_population(desired: int) -> void:
	var ratio = clampf(float(desired) / 26.0, 0.0, 1.0)
	var dancer_count = clampi(roundi(6.0 * ratio), 2, 6)
	var watcher_count = clampi(roundi(9.0 * ratio), 3, 9)
	var middle = Vector3(34, 0, -19)
	while _plaza_dancers.size() < dancer_count:
		var i = _plaza_dancers.size()
		var p = Pedestrian.new()
		add_child(p)
		var a = i * TAU / 6.0
		p.setup(_civilian(50 + i), 0, [middle + Vector3(cos(a), 0, sin(a)) * 3.5, middle], 0)
		p.dancer = true
		p.player = player
		_plaza_dancers.append(p)
	while _plaza_dancers.size() > dancer_count:
		_plaza_dancers.pop_back().queue_free()
	while _plaza_watchers.size() < watcher_count:
		var i = _plaza_watchers.size()
		var p = Pedestrian.new()
		add_child(p)
		var a = i * TAU / 9.0 + 0.3
		p.setup(_civilian(120 + i), 0, [middle + Vector3(cos(a), 0, sin(a)) * 5.8, middle], 0)
		p.watching = "wave" if i % 3 == 0 else "talk"
		p.player = player
		_plaza_watchers.append(p)
	while _plaza_watchers.size() > watcher_count:
		_plaza_watchers.pop_back().queue_free()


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
	var ring = [Vector3(-265, 0, -265), Vector3(265, 0, -265), Vector3(265, 0, 265), Vector3(-265, 0, 265)]
	var north_mead = [Vector3(200, 0, -265), Vector3(265, 0, -265), Vector3(265, 0, -200), Vector3(200, 0, -200)]
	var west_link = [Vector3(-265, 0, -200), Vector3(-200, 0, -200), Vector3(-200, 0, 200), Vector3(-265, 0, 200)]
	_traffic_routes.clear()
	for corners in [outer, reverse, cross, west, ring, north_mead, west_link]:
		_traffic_routes.append(District.smooth_loop(District.lane_loop(corners)))
	var desired = int(Settings.preset()["traffic"])
	for i in desired:
		_spawn_traffic_car(i)
		if i % 5 == 4:
			await get_tree().process_frame


func _spawn_traffic_car(i: int) -> void:
	if _traffic_routes.is_empty():
		return
	var t = Traffic.new()
	add_child(t)
	var body = "motorbike" if i % 7 == 0 else ("minibus" if i % 4 == 0 else ("pickup" if i % 4 == 2 else "sedan"))
	var paints = ["f1f1ee", "c4262e", "1b57d6", "8c9096", "17171a", "1d8a4e", "e7b416"]
	var tint = "f1f1ee" if body == "minibus" else paints[i % paints.size()]
	# More kinds of traffic when their models were downloaded.
	var extra = ["saloon", "hatchback", "suv", "bus", "motorbike", "cyclist", "taxi", "sports", "truck", "muscle", "ambulance"][i % 11]
	if i % 2 == 1 and Slot.exists("vehicles", extra):
		body = extra
	t.setup(_traffic_routes[i % _traffic_routes.size()], (i / 5) / 3.0 + (i % 5) * 0.06 + 0.02, body, Color(tint))
	t.cruise = 8.0 + (i % 3)
	traffic.append(t)


func _sync_traffic_population(desired: int) -> void:
	desired = clampi(desired, 1, 15)
	# Keep visible wrecks in the world, but remove them from the active traffic budget.
	var active_traffic: Array = []
	for t in traffic:
		if is_instance_valid(t) and not t.destroyed:
			active_traffic.append(t)
	traffic = active_traffic
	while traffic.size() < desired:
		_spawn_traffic_car(traffic.size())
	while traffic.size() > desired:
		var t = traffic.pop_back()
		if is_instance_valid(t):
			t.queue_free()
	for t in traffic:
		if not is_instance_valid(t) or t.destroyed:
			continue
		t.process_mode = Node.PROCESS_MODE_INHERIT
		t.collision_layer = 8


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
	if is_instance_valid(car):
		pos = _exit_spot(car)
	GameState.player_position = [pos.x, pos.y, pos.z]
	GameState.vehicles = {}
	for id in cars:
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
	if player == null or pause_menu == null:
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if story.visible:
			story.advance()
		elif cheat_pad.visible:
			close_cheats()
		else:
			set_paused(not get_tree().paused)
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


func _apply_quality() -> void:
	Settings.apply_video(get_viewport())
	var p = Settings.preset()
	rig.camera.far = float(p["far"])
	if not _pedestrian_loops.is_empty():
		_sync_people_population(int(p["peds"]))
		_sync_plaza_population(int(p["peds"]))
	if not _traffic_routes.is_empty():
		_sync_traffic_population(int(p["traffic"]))


func _on_crash(impact: float, vehicle) -> void:
	if not is_instance_valid(vehicle):
		return
	if vehicle != car:
		if vehicle.health <= 0.0:
			_destroy_parked_vehicle(vehicle)
		return
	if vehicle.health <= 0.0:
		if not missions.active.is_empty():
			missions.fail("Your vehicle was destroyed.")
		else:
			_wreck(vehicle)
		return
	Sfx.play("crash")
	rig.shake(impact * 0.012)
	var other = vehicle.last_hit
	if _is_outlaw() and is_instance_valid(other) and (other.is_in_group("traffic") or other.is_in_group("police")):
		wanted.crime(1)
	if not is_instance_valid(player):
		return
	player.hurt(impact - 6.0)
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
	v.repair()
	v.velocity = Vector3.ZERO
	v.global_position = PARKING[id][0]
	v.rotation.y = PARKING[id][1]


func _wreck(v) -> void:
	if not is_instance_valid(v):
		return
	var at: Vector3 = v.global_position
	Effects.explosion(self, at + Vector3(0, 1, 0), 5.0)
	Effects.debris(self, at + Vector3(0, 1, 0), v.color, 24, 9.0)
	Effects.fire(self, Vector3(at.x, 0.4, at.z), 12.0)
	exit_vehicle(true)
	if cars.has(v.id):
		_recover(v.id)
		player.global_position = SPAWN
		rig.snap()
		GameState.add_money(-REPAIR_COST)
		hud.toast("Vehicle wrecked. Towed and repaired for K%d." % REPAIR_COST)
	else:
		_remove_spawned(v.id)
		hud.toast("Vehicle destroyed.")


## Vehicles that stand waiting to be taken.
func _park_vehicles() -> void:
	if not spawned.has("job_taxi"):
		var data = {"name": "Taxi", "body": "taxi" if Slot.exists("vehicles", "taxi") else "sedan", "color": "f2c230",
			"max_speed": 28.0, "accel": 13.0, "turn": 2.2, "health": 120}
		_make_vehicle("job_taxi", "car", data, Vector3(24, 0.1, 8.8), PI / 2)
	for entry in AIRPORT:
		if not spawned.has(entry[0]):
			var v = _make_vehicle(entry[0], entry[1], Cheats.VEHICLES[entry[1]], entry[2], entry[3])
			v.set_meta("theft", [3, "You stole an aircraft from the airstrip!"])
			v.set_meta("airport", true)
	if not spawned.has("job_delivery"):
		var delivery = {"name": "Blue Line Delivery Minibus", "body": "minibus", "color": "2366c9",
			"max_speed": 24.0, "accel": 9.0, "turn": 1.6, "health": 170}
		_make_vehicle("job_delivery", "car", delivery, Vector3(238, 0.1, -226), PI / 2.0)
	if not spawned.has("station_police"):
		var data = wanted.vehicle_data.duplicate()
		data["name"] = "Police car"
		data["max_speed"] = 32.0
		var v = _make_vehicle("station_police", "car", data, Vector3(23, 0.1, -36), PI)
		v.set_meta("theft", [2, "That is a police car!"])


func _make_vehicle(id: String, kind: String, data: Dictionary, at: Vector3, yaw: float):
	var v
	if kind == "tank":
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
		if not is_instance_valid(t):
			continue
		var d = t.global_position.distance_to(player.global_position)
		if t.visible and d < best_d:
			best = t
			best_d = d
	return best


func carjack(target) -> void:
	if not is_instance_valid(target) or (target.has_method("get") and bool(target.get("destroyed"))):
		return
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
	wanted.set_stars(0)
	player.set_armed(false)
	_synced_step = "failed"
	var wreck: String = "sedan"
	if is_instance_valid(car):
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
		if not is_instance_valid(v):
			continue
		var d = v.global_position.distance_to(player.global_position)
		var reach = maxf(3.8, float(v.spec.get("view", 0.0)) * 0.4)
		if d < reach and d < best_d:
			best = v
			best_d = d
	return best


func enter_vehicle(v) -> void:
	if not is_instance_valid(v) or v.destroyed or v.health <= 0.0:
		return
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
	rig.target = v
	rig.yaw = v.rotation.y
	player.set_armed(false)


func exit_vehicle(force: bool = false) -> bool:
	if not is_instance_valid(car):
		return false
	if not force and car.global_position.y > 1.5:
		hud.toast("Land before getting out.", 2.0)
		return false
	if not force and absf(car.speed()) > 3.0:
		hud.toast("Slow down before getting out.", 2.0)
		return false
	var spot = _exit_spot(car)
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
	# _ready() yields while the district, crowds and UI are built in batches.
	# Do not process gameplay until every dependency has been created.
	if not _game_ready or not is_instance_valid(player) or not is_instance_valid(hud) or not is_instance_valid(rig):
		return
	# Polled so the on-screen pause button works too.
	# The guard stops the Esc press that closed the menu from reopening it.
	if Input.is_action_just_pressed("pause") and Engine.get_physics_frames() - _resumed_at > 2:
		set_paused(true)
		return
	var here: Vector3 = car.global_position if is_instance_valid(car) else player.global_position
	player.frozen = hud.dialogue_open()
	if is_instance_valid(car):
		player.global_position = car.global_position
	if hud.dialogue_open():
		if Input.is_action_just_pressed("interact"):
			hud.next_line()
	else:
		_find_interaction()
		if Input.is_action_just_pressed("vehicle"):
			if is_instance_valid(car):
				exit_vehicle()
			elif nearest_car() != null:
				enter_vehicle(nearest_car())
			elif _jackable() != null:
				carjack(_jackable())
		elif Input.is_action_just_pressed("interact") and _interaction.is_valid():
			_interaction.call()
		if Input.is_action_just_pressed("horn") and is_instance_valid(car):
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
	missions.tick(delta, player.global_position, car if is_instance_valid(car) else null)
	_animate_npcs(delta)
	_autosave -= delta
	if _autosave <= 0.0:
		autosave()
	_update_hud(here)


func _set_carry_visual(active: bool) -> void:
	if is_instance_valid(player):
		player.carrying = active
	if active:
		if is_instance_valid(_carry_source_node):
			_carry_source_node.visible = false
		if not is_instance_valid(_carry_prop) and is_instance_valid(player.model):
			_carry_prop = Node3D.new()
			_carry_prop.name = "HeavyMarketLoad"
			player.model.add_child(_carry_prop)
			_carry_prop.position = Vector3(0, 1.15, -0.48)
			Kit.box(_carry_prop, Vector3(0.95, 0.72, 0.72), Vector3(0, 0, 0), Color("b78a4f"))
			Kit.box(_carry_prop, Vector3(1.0, 0.08, 0.74), Vector3(0, 0.2, 0), Color("8b6239"))
			Kit.box(_carry_prop, Vector3(0.08, 0.8, 0.78), Vector3(0, 0, 0), Color("6c4a2e"))
	else:
		if is_instance_valid(_carry_prop):
			_carry_prop.queue_free()
		_carry_prop = null
		if is_instance_valid(_carry_source_node):
			_carry_source_node.queue_free()
		_carry_source_node = null


func _start_side_job(id: String) -> void:
	if not missions.active.is_empty():
		hud.toast("Finish your current mission before taking another job.", 3.0)
		return
	if missions.start(id, 0):
		_synced_step = ""
	else:
		hud.toast("That side job is not available yet.", 2.5)


func _find_interaction() -> void:
	_interaction = Callable()
	var text = ""
	var pos: Vector3 = player.global_position
	if not is_instance_valid(car):
		if missions.can_talk(pos):
			text = "Talk to " + str(missions.step()["speaker"])
			_interaction = missions.talk
		else:
			for id in friends:
				if is_instance_valid(friends[id]) and friends[id].position.distance_to(pos) < 2.8:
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
	if not _interaction.is_valid() and not is_instance_valid(car):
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
	if is_instance_valid(car) and car.id == "job_taxi":
		text = "Stop the taxi job" if taxi.active else "Start the taxi job"
		_interaction = _toggle_taxi
	if not is_instance_valid(car) and missions.active.is_empty():
		for job in _side_job_npcs:
			var model = job["model"]
			if is_instance_valid(model) and model.global_position.distance_to(pos) < 3.5:
				if missions.can_start(str(job["id"])):
					text = "Start side hustle: " + str(job["title"])
					_interaction = _start_side_job.bind(str(job["id"]))
				else:
					text = "Side hustle completed"
				break
	if not is_instance_valid(car) and missions.step().get("type", "") == "carry":
		var step = missions.step()
		var target = _point2(step.get("target", [0, 0]))
		var source = _point2(step.get("source", [0, 0]))
		if not missions.carrying and pos.distance_to(source) <= float(step.get("pickup_radius", 3.0)) + 1.0:
			text = "Pick up the heavy load"
		elif missions.carrying and pos.distance_to(target) <= float(step.get("drop_radius", 3.0)) + 1.0:
			text = "Put down the heavy load"
		elif missions.carrying:
			text = "Carry the load to the marked stall"
	var prompt = ""
	if text != "":
		prompt = "[%s]  %s" % [_key("interact", "TALK"), text]
	elif not is_instance_valid(car) and nearest_car() != null:
		prompt = "[%s]  Drive %s" % [_key("vehicle", "CAR"), nearest_car().spec["name"]]
	elif not is_instance_valid(car) and _jackable() != null:
		prompt = "[%s]  Take this vehicle" % _key("vehicle", "CAR")
	hud.set_prompt(prompt)


func _point2(value) -> Vector3:
	if value is Array and value.size() >= 2:
		return Vector3(float(value[0]), 0.0, float(value[1]))
	return Vector3.ZERO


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
	for n in _npcs.duplicate():
		if not (n is Dictionary) or not is_instance_valid(n.get("model")):
			_npcs.erase(n)
			continue
		var m = n["model"]
		var rel: Vector3 = player.global_position - m.global_position
		var near = not is_instance_valid(car) and Vector2(rel.x, rel.z).length() < 7.0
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
	wanted.set_stars(0)
	GameState.add_money(-fee)
	player.health = 100.0
	if not missions.active.is_empty() and missions.active.get("armed_only", false) and GameState.mission_step > 0:
		missions.fail(reason)
	else:
		if is_instance_valid(car):
			exit_vehicle(true)
		player.set_armed(false)
		player.global_position = SPAWN
		rig.snap()
	hud.toast(banner, 6.0)


func fire() -> void:
	if not is_instance_valid(player) or not is_instance_valid(rig) or not is_instance_valid(rig.camera):
		return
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
	if target is Dictionary and is_instance_valid(target.get("model")):
		aim = (target["model"].global_position + Vector3(0, 1.1, 0) - from).normalized()
	var muzzle: Vector3 = player.global_position + Vector3(0, 1.35, 0) + aim * 0.7
	for p in peds:
		if is_instance_valid(p):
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
	if is_instance_valid(car):
		query.exclude = [car.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)


## One round. People have no physics bodies, so test how close the shot passes.
func _bullet(from: Vector3, dir: Vector3, muzzle: Vector3, damage: int) -> void:
	var hit = _cast(from, dir, 80.0)
	var reach = 80.0 if hit.is_empty() else from.distance_to(hit["position"])
	var end: Vector3 = from + dir * reach
	for box in boxes.duplicate():
		if not is_instance_valid(box):
			boxes.erase(box)
			continue
		if _ray_hits(from, dir, reach, box.global_position, 1.0):
			Effects.tracer(self, muzzle, box.global_position)
			_break_box(box)
			return
	for o in guards + wanted.officers:
		if not (o is Dictionary) or not is_instance_valid(o.get("model")):
			continue
		var chest: Vector3 = o["model"].global_position + Vector3(0, 1.1, 0)
		if o["health"] > 0 and _ray_hits(from, dir, reach, chest, 0.6):
			Effects.tracer(self, muzzle, chest)
			_harm(o, damage)
			return
	Effects.tracer(self, muzzle, end)
	for p in peds:
		if is_instance_valid(p) and p.visible and not p.dead and _ray_hits(from, dir, reach, p.global_position + Vector3(0, 1.1, 0), 0.5):
			kill_ped(p)
			return
	for animal in get_tree().get_nodes_in_group("animal"):
		if is_instance_valid(animal) and animal.visible and animal.health > 0.0 and _ray_hits(from, dir, reach, animal.global_position + Vector3(0, 0.55, 0), 0.7):
			Effects.tracer(self, muzzle, animal.global_position + Vector3(0, 0.55, 0))
			animal.hurt(float(damage) * 14.0, player.global_position)
			return
	get_tree().call_group("animal", "startle", player.global_position)
	if not hit.is_empty():
		var thing = hit["collider"]
		if is_instance_valid(thing):
			if thing.is_in_group("police") and thing.has_method("apply_damage"):
				thing.apply_damage(16.0 * damage)
			elif thing.is_in_group("traffic") and thing.has_method("apply_damage"):
				var was_destroyed = bool(thing.destroyed)
				thing.apply_damage(maxf(12.0, float(damage) * 22.0))
				if not was_destroyed and thing.destroyed:
					_destroy_traffic(thing)
			elif thing.is_in_group("vehicle") and thing.has_method("damage_direct"):
				thing.damage_direct(maxf(12.0, float(damage) * 16.0))


func _destroy_traffic(thing) -> void:
	if not is_instance_valid(thing):
		return
	var at: Vector3 = thing.global_position
	Effects.explosion(self, at + Vector3(0, 0.8, 0), 4.5)
	Effects.debris(self, at + Vector3(0, 0.8, 0), Color(str(thing.tint)), 16, 7.0)
	Effects.fire(self, at + Vector3(0, 0.45, 0), 10.0)
	Sfx.play("crash")
	rig.shake(0.1)


func _destroy_parked_vehicle(vehicle) -> void:
	if not is_instance_valid(vehicle) or vehicle.destroyed:
		return
	var at: Vector3 = vehicle.global_position
	Effects.explosion(self, at + Vector3(0, 0.9, 0), 5.0)
	Effects.debris(self, at + Vector3(0, 0.9, 0), vehicle.color, 22, 8.0)
	Effects.fire(self, at + Vector3(0, 0.45, 0), 12.0)
	vehicle.destroy()
	Sfx.play("crash")
	rig.shake(0.12)


func _break_box(box) -> void:
	boxes.erase(box)
	if is_instance_valid(box):
		box.queue_free()
	missions.targets_left = boxes.size()
	Sfx.play("crash")


func _harm(who: Dictionary, damage: int) -> void:
	if not is_instance_valid(who.get("model")) or who.get("health", 0) <= 0:
		return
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
	for o in guards + wanted.officers:
		if not (o is Dictionary) or not is_instance_valid(o.get("model")):
			continue
		var chest: Vector3 = o["model"].global_position + Vector3(0, 1.0, 0)
		if o.get("health", 0.0) > 0 and _ray_hits(from, dir, from.distance_to(at), chest, 1.2):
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
	for box in boxes.duplicate():
		if is_instance_valid(box) and box.global_position.distance_to(at) < radius:
			_break_box(box)
	for o in guards + wanted.officers:
		if not (o is Dictionary) or not is_instance_valid(o.get("model")):
			continue
		if o.get("health", 0) > 0 and o["model"].global_position.distance_to(at) < radius:
			_harm(o, 9)
	for p in peds:
		if is_instance_valid(p) and p.visible and p.global_position.distance_to(at) < radius:
			kill_ped(p)
	for thing in get_tree().get_nodes_in_group("police"):
		if is_instance_valid(thing) and thing.global_position.distance_to(at) < radius and thing.has_method("apply_damage"):
			thing.apply_damage(80.0)
	for thing in traffic:
		if is_instance_valid(thing) and thing.global_position.distance_to(at) < radius:
			var distance = thing.global_position.distance_to(at)
			var was_destroyed = bool(thing.destroyed)
			thing.apply_damage(maxf(10.0, (radius - distance) * 35.0))
			if not was_destroyed and thing.destroyed:
				_destroy_traffic(thing)
	for vehicle in get_tree().get_nodes_in_group("vehicle"):
		if is_instance_valid(vehicle) and vehicle != car and vehicle.global_position.distance_to(at) < radius:
			var distance = vehicle.global_position.distance_to(at)
			vehicle.damage_direct(maxf(10.0, (radius - distance) * 28.0))


func _ray_hits(from: Vector3, dir: Vector3, reach: float, point: Vector3, radius: float) -> bool:
	var along = (point - from).dot(dir)
	return along > 0.0 and along < reach + radius and (from + dir * along).distance_to(point) < radius


func _combat(delta: float) -> void:
	_fire_wait -= delta
	if _reload > 0.0:
		_reload -= delta
		if _reload <= 0.0:
			ammo = int(Weapons.DATA[weapon]["mag"])
	var has_gun = is_instance_valid(car) and car.spec.has("gun")
	if touch.armed != _is_outlaw():
		touch.armed = _is_outlaw()
		touch.queue_redraw()
	touch.set_mode(is_instance_valid(car), is_instance_valid(car) and car.spec.has("lift"), has_gun)
	var trigger = Input.is_action_pressed("shoot") and Engine.get_physics_frames() - _resumed_at > 10
	if not is_instance_valid(car) and _is_outlaw() and not hud.dialogue_open():
		if Input.is_action_just_pressed("weapon"):
			cycle_weapon()
		if trigger:
			fire()
	elif not is_instance_valid(car) and not hud.dialogue_open() and trigger:
		strike()
	elif has_gun and trigger and _fire_wait <= 0.0:
		_fire_vehicle_gun()
	var at: Vector3 = car.global_position if is_instance_valid(car) else player.global_position
	var moving: float = absf(car.speed()) if is_instance_valid(car) else player.velocity.length()
	# Nobody can walk up and arrest a tank or an aircraft.
	if has_gun or (is_instance_valid(car) and car.spec.has("lift")):
		moving = 99.0
	_take_fire(wanted.tick(delta, at, moving))
	_tick_guards(delta, at)
	_tick_drops(delta)
	_tick_radio()
	var note = taxi.tick(delta, car)
	if note != "":
		hud.toast(note, 3.0)
	_lock_on = _find_lock()
	var mark = Vector2.ZERO
	if _lock_on is Dictionary and is_instance_valid(_lock_on.get("model")):
		var chest: Vector3 = _lock_on["model"].global_position + Vector3(0, 1.1, 0)
		if not rig.camera.is_position_behind(chest):
			mark = rig.camera.unproject_position(chest)
	hud.set_lock(mark)
	_tick_road_kills(delta)
	_eating = maxf(0.0, _eating - delta)
	_till_wait -= delta
	if is_instance_valid(car) and car.health <= 0.0 and missions.active.is_empty():
		_wreck(car)
	if player.health <= 0.0:
		if is_instance_valid(car):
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
	if not is_instance_valid(car) or car.destroyed:
		return
	_fire_wait = 0.9
	var dir: Vector3 = car.forward()
	var muzzle: Vector3 = car.global_position + Vector3(0, 2.2, 0) + dir * (float(car.spec.get("view", 12.0)) * 0.4)
	if car.global_position.y > 3.0:
		dir = (dir + Vector3.DOWN * 0.3).normalized()
	Sfx.play("shot")
	_blast(muzzle, dir, muzzle, 150.0, 7.0)


func _take_fire(amount: float) -> void:
	if amount <= 0.0 or not is_instance_valid(player):
		return
	if not is_instance_valid(car):
		player.hurt(amount)
	elif str(car.spec["body"]) != "tank":
		# The bodywork takes most of it.
		car.health = maxf(0.0, car.health - amount * 0.7)
		player.hurt(amount * 0.25)


func _tick_guards(delta: float, at: Vector3) -> void:
	for g in guards:
		if not (g is Dictionary) or not is_instance_valid(g.get("model")):
			continue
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
		missions.targets_left = guards.filter(func(x): return x is Dictionary and is_instance_valid(x.get("model")) and x["health"] > 0).size()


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
		if not is_instance_valid(node):
			continue
		node.rotation.y += delta * 2.0
		item["wait"] = maxf(0.0, item["wait"] - delta)
		node.visible = item["wait"] == 0.0
		if not node.visible or is_instance_valid(car) or node.position.distance_to(player.global_position) > 1.6:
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
			if not is_instance_valid(car):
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
	if is_instance_valid(car):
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
		if is_instance_valid(_carry_source_node):
			_carry_source_node.queue_free()
			_carry_source_node = null
		if is_instance_valid(_carry_prop):
			_carry_prop.queue_free()
			_carry_prop = null
		if is_instance_valid(player):
			player.carrying = missions.carrying
		for box in boxes:
			if is_instance_valid(box):
				box.queue_free()
		boxes.clear()
		for g in guards:
			if g is Dictionary and is_instance_valid(g.get("model")):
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
		elif kind == "rob_train":
			missions.targets_left = 1
		elif kind == "carry":
			var source = _point2(s.get("source", [0, 0]))
			_carry_source_node = Node3D.new()
			_carry_source_node.name = "MarketLoadPickup"
			_carry_source_node.position = source
			add_child(_carry_source_node)
			Kit.box(_carry_source_node, Vector3(1.0, 0.7, 0.8), Vector3(0, 0.35, 0), Color("b78a4f"))
			Kit.box(_carry_source_node, Vector3(1.05, 0.08, 0.84), Vector3(0, 0.55, 0), Color("8b6239"))
		elif kind == "escape":
			wanted.set_stars(int(s.get("stars", 3)))
	if kind == "escape":
		missions.stars = wanted.stars


func _toggle_taxi() -> void:
	if taxi.active:
		taxi.stop()
		hud.toast("Taxi job over.", 2.0)
	else:
		taxi.start(_civilian(400 + randi() % 50), car.global_position)
		hud.toast("Taxi job started. Pick up the fare at the marker.", 3.0)


## The radio plays in vehicles; the club has its own music.
func _tick_radio() -> void:
	if is_instance_valid(car) and Input.is_action_just_pressed("radio"):
		station = (station + 1) % Sfx.STATIONS.size()
		hud.toast(Sfx.STATIONS[station], 2.0)
	if is_instance_valid(car):
		Sfx.tune(station)
	elif player.global_position.distance_to(places.PLACES["club"][0]) < 9.0:
		Sfx.tune(2)
	else:
		Sfx.tune(0)


## The nearest armed enemy in front of the camera, for auto-aim.
func _find_lock():
	if not is_instance_valid(player) or not is_instance_valid(rig) or not is_instance_valid(rig.camera):
		return null
	if is_instance_valid(car) or not player.armed or weapon == "whip":
		return null
	var from: Vector3 = rig.camera.global_position
	var ahead: Vector3 = -rig.camera.global_transform.basis.z
	var best = null
	var best_score = 0.9
	for o in guards + wanted.officers:
		if not (o is Dictionary) or not is_instance_valid(o.get("model")):
			continue
		var chest: Vector3 = o["model"].global_position + Vector3(0, 1.1, 0)
		if o.get("health", 0) <= 0 or chest.distance_to(player.global_position) > 40.0:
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
	if not is_instance_valid(p) or p.dead:
		return
	p.kill()
	Gore.spray(self, p.global_position + Vector3(0, 1.2, 0))
	Gore.pool(self, p.global_position)
	_drop("money", p.global_position + Vector3(0.7, 0, 0.3), randi_range(2, 15) * 10)
	wanted.crime(1)


func _fell(who: Dictionary) -> void:
	if not (who is Dictionary) or not is_instance_valid(who.get("model")):
		return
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
	else:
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
		if not is_instance_valid(node):
			drops.erase(item)
			continue
		var near = not is_instance_valid(car) and node.position.distance_to(player.global_position) < 1.3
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
		if not is_instance_valid(p):
			peds.erase(p)
			continue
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
	for o in guards + wanted.officers:
		if not (o is Dictionary) or not is_instance_valid(o.get("model")):
			continue
		var rel: Vector3 = o["model"].global_position - player.global_position
		if o.get("health", 0.0) > 0 and rel.length() < reach and rel.normalized().dot(forward) > 0.3:
			hit = true
			_harm(o, 2 if whip else 1)
	if hit:
		Sfx.play("step", 2.0)
		rig.shake(0.05)


## Cars are weapons too.
func _tick_road_kills(delta: float) -> void:
	_road_kill_wait -= delta
	if not is_instance_valid(car) or absf(car.speed()) < 6.0:
		return
	for p in peds:
		if is_instance_valid(p) and p.visible and not p.dead and p.global_position.distance_to(car.global_position) < 2.2:
			kill_ped(p)
	for o in guards + wanted.officers:
		if o is Dictionary and is_instance_valid(o.get("model")) and o.get("health", 0) > 0 and o["model"].global_position.distance_to(car.global_position) < 2.2:
			_harm(o, 9)


func _on_shell(at: Vector3) -> void:
	Effects.explosion(self, at, 4.0)
	Sfx.play("crash")
	if is_instance_valid(rig):
		rig.shake(0.15)
	if not is_instance_valid(player):
		return
	var here: Vector3 = car.global_position if is_instance_valid(car) else player.global_position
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
	if p.x < -180.0 and p.z < -180.0:
		return "Matero"
	if p.x > 180.0 and p.z < -180.0:
		return "Northmead"
	if p.x < -180.0 and absf(p.z) <= 180.0:
		return "Industrial Area"
	if p.x > 180.0 and absf(p.z) <= 180.0:
		return "Kalingalinga"
	if p.x < -180.0 and p.z > 180.0:
		return "Kanyama"
	if p.x > 180.0 and p.z > 180.0:
		return "Chilenje"
	if absf(p.x) <= 100.0 and p.z > 180.0:
		return "Kamwala Extension"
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
	hud.set_status(player.health, player.stamina, player.armor)
	var blips = [[GARAGE, "G", Color("7dd0ff")], [Vector3(-11, 0, -40), "C", Color("ffffff")]]
	for id in places.PLACES:
		blips.append([places.counters[id], places.PLACES[id][4], Color("ffb347")])
	blips.append([Vector3(72, 0, -228), "A", Color("b0e0ff")])
	blips.append([Vector3(Train.LINE, 0, Train.HALT), "R", Color("c8c8c8")])
	for id in friends:
		if is_instance_valid(friends[id]):
			blips.append([friends[id].position, {"mutale": "S", "temba": "T", "lubinda": "L"}.get(id, "?"), Color("ff9ad0")])
	for job in _side_job_npcs:
		if missions.can_start(str(job["id"])) and is_instance_valid(job["model"]):
			blips.append([job["model"].position, "H", Color("ffd36b")])
	hud.set_area(_area_name(here))
	hud.set_vehicle(car)
	hud.set_speed_lines(absf(car.speed()) if is_instance_valid(car) else 0.0)
	_toolbox.visible = not s.is_empty() and str(s["type"]) == "collect"
	_beacon.visible = not s.is_empty()
	var goal = missions.target()
	var marked = not s.is_empty()
	if taxi.active:
		goal = taxi.goal
		marked = true
		_beacon.visible = true
		hud.set_objective(taxi.label())
	_beacon.position = goal + Vector3(0, 6, 0)
	for map in [hud.minimap, hud.big_map]:
		map.center = here
		map.blips = blips
		map.heading = rig.yaw
		map.goal = goal
		map.has_goal = marked
		map.queue_redraw()
