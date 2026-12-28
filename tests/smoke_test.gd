extends Node
## Headless gameplay smoke test. Prints SMOKE_TEST_PASSED only if every check holds.

var failures: Array = []
var checks: int = 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if ok:
		print("  ok    ", what)
	else:
		print("  FAIL  ", what)
		failures.append(what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func wait_for_ready(game: Node, max_frames: int = 600) -> bool:
	for i in max_frames:
		if is_instance_valid(game) and bool(game.get("_game_ready")) and is_instance_valid(game.get("hud")):
			return true
		await get_tree().physics_frame
	return false


func _ready() -> void:
	# Never touch a real save.
	SaveManager.path = "user://smoke_save.json"
	_remove_saves()
	_load_all("res://scripts")
	_load_all("res://scenes")
	for f in ["characters/characters", "vehicles/vehicles", "missions/homecoming", "missions/repossession",
			"missions/speakers", "missions/tape", "missions/paper_trail",
			"missions/night_train", "missions/wings"]:
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % f))
		check(d is Dictionary and not d.is_empty(), "data file " + f)
	for slot in ["finance_tower", "office_bank", "office_unity", "office_long"]:
		check(load("res://assets/models/buildings/%s.glb" % slot) is PackedScene, "building model " + slot)
	var Person = load("res://scripts/world/person.gd")
	for slot in ["kondwani", "chanda", "police", "mutale", "temba", "lubinda", "ped_1", "ped_2", "ped_3", "ped_4"]:
		var person = Person.create(slot)
		check(not person.is_empty(), "person " + slot)
		if not person.is_empty():
			check(person["player"].get_animation("walk").get_track_count() > 20, "walk clip fits " + slot)
			person["node"].free()
	var cached_animation_count = Person._animation_cache.size()
	var repeated_person = Person.create("ped_1")
	check(not repeated_person.is_empty() and Person._animation_cache.size() == cached_animation_count,
		"character animation clips are reused")
	if not repeated_person.is_empty():
		repeated_person["node"].free()
	var holder = Node3D.new()
	var car: Dictionary = load("res://scripts/vehicles/car_model.gd").build(holder, "sedan", Color.RED)
	check(car["wheels"].size() == 4 and car["steering"].size() == 2 and car["paint"].size() == 1, "detailed sedan parts")
	holder.free()
	for kind in ["dog", "goat_brown", "goat_white", "chicken", "rooster", "cow"]:
		var animal = load("res://scripts/world/animal.gd").new()
		check(animal.setup(kind), "animal " + kind)
		animal.free()
	check(ResourceLoader.exists(str(ProjectSettings.get_setting("application/run/main_scene"))), "main scene exists")
	for job in ["market_hustle", "kanyama_watch", "northmead_courier"]:
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/missions/%s.json" % job))
		check(data is Dictionary and data.get("kind", "") == "side", "side hustle data " + job)
	var courier = JSON.parse_string(FileAccess.get_file_as_string("res://data/missions/northmead_courier.json"))
	check(courier.steps[1].get("vehicle_id", "") == "job_delivery", "courier mission requires its delivery minibus")
	var vehicle_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/vehicles/vehicles.json"))
	check(vehicle_data is Dictionary and vehicle_data.get("motorbike", {}).get("body", "") == "motorbike", "Zambian commuter motorbike spec")
	check(vehicle_data is Dictionary and vehicle_data.size() >= 8, "locally styled vehicle roster is present")
	var market_job = JSON.parse_string(FileAccess.get_file_as_string("res://data/missions/market_hustle.json"))
	check(market_job.steps[0].target[0] > 180 and absf(float(market_job.steps[0].target[1])) < 100, "market hustle contact is in Kalingalinga")
	if failures.is_empty():
		await _gameplay()
		await _crime()
	_remove_saves()
	if failures.is_empty():
		print("SMOKE_TEST_PASSED (%d checks)" % checks)
		get_tree().quit(0)
	else:
		print("SMOKE_TEST_FAILED: ", failures)
		get_tree().quit(1)


func _crime() -> void:
	GameState.new_game("kondwani", 0)
	var game = load("res://scenes/main/game.tscn").instantiate()
	add_child(game)
	var ready = await wait_for_ready(game, 600)
	check(ready, "crime test waits for game initialization")
	if not ready:
		game.queue_free()
		await frames(2)
		return
	game.player.set_armed(true)
	game.fire()
	check(game.ammo == 11, "gun fires")
	check(game.wanted.stars >= 1, "gunfire earns a wanted star")
	game.wanted.set_stars(3)
	await frames(60)
	check(game.wanted.cars.size() >= 1, "police respond")
	game.wanted.set_stars(0)
	check(game.wanted.cars.is_empty(), "police stand down")
	var Cheats = load("res://scripts/cheats/cheats.gd")
	check(Cheats.match_code(["L", "U", "U", "D", "D", "A", "B"]) == "weapons", "cheat code is read")
	check(Cheats.match_code(["U", "D"]) == "", "half a code does nothing")
	game.run_cheat("weapons")
	check(game.owned.size() == 6, "weapons cheat")
	var victim = game.peds[0]
	game.kill_ped(victim)
	check(victim.dead and game.drops.size() >= 1, "a killed pedestrian drops money")
	var cash: int = GameState.money
	game.player.global_position = game.drops[0]["node"].position
	await frames(3)
	check(GameState.money > cash, "money can be picked up")
	check(game.places.counters.size() == 3, "shops can be entered")
	check(game.spawned.has("air_jet") and game.spawned.has("station_police"), "vehicles wait to be taken")
	check(game.spawned.has("job_taxi"), "a taxi is waiting")
	game.enter_vehicle(game.spawned["job_taxi"])
	game.taxi.start(game._civilian(1), game.car.global_position)
	await frames(3)
	check(game.taxi.active, "taxi job starts")
	game.exit_vehicle(true)
	await frames(3)
	check(not game.taxi.active, "leaving the taxi ends the job")
	game.carjack(game.traffic[0])
	check(game.car != null and game.car.id.begins_with("taken_"), "traffic car can be taken")
	game.exit_vehicle(true)
	game.wanted.set_stars(4)
	await frames(10)
	check(game.wanted.army, "army takes over at four stars")
	game.wanted.set_stars(0)
	for kind in ["car", "tank", "jet", "plane", "helicopter"]:
		game.run_cheat(kind)
		await frames(5)
		check(game.car != null and game.car.id == kind, "cheat spawns " + kind)
		game.exit_vehicle(true)
		await frames(2)
	game.queue_free()
	await frames(2)


func _load_all(dir: String) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_load_all(dir + "/" + sub)
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gd") or file.ends_with(".tscn"):
			var res = load(dir + "/" + file)
			var ok = res != null
			if ok and res is GDScript:
				ok = res.can_instantiate()
			check(ok, "loads " + dir + "/" + file)


func _remove_saves() -> void:
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SaveManager.path + suffix):
			DirAccess.remove_absolute(SaveManager.path + suffix)


func _gameplay() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.new_game("mutale", 0)
	var game = load("res://scenes/main/game.tscn").instantiate()
	add_child(game)
	# The scene's _ready() yields during world construction; this direct early tick must be safe.
	game._physics_process(1.0 / 60.0)
	check(not game._game_ready, "gameplay processing waits for async initialization")
	var ready = await wait_for_ready(game, 600)
	check(ready and is_instance_valid(game.hud), "gameplay becomes ready with HUD bound")
	if not ready:
		game.queue_free()
		await frames(2)
		return
	var player = game.player
	var missions = game.missions
	# Keep AI traffic out of the way so driving checks are repeatable.
	for t in game.traffic:
		t.process_mode = Node.PROCESS_MODE_DISABLED
		t.collision_layer = 0
		t.remove_from_group("road_obstacle")
		t.visible = false
	check(game.district.road_rects.size() >= 22, "expanded Lusaka road network built")
	check(game._ambient_peds.size() == int(Settings.preset()["peds"]), "pedestrian count follows quality preset")
	check(game.traffic.size() == int(Settings.preset()["traffic"]), "traffic count follows quality preset")
	var damaged_traffic = game.traffic[0]
	damaged_traffic.apply_damage(200.0)
	if damaged_traffic.destroyed:
		game._destroy_traffic(damaged_traffic)
	check(damaged_traffic.destroyed and not damaged_traffic.is_in_group("traffic"), "traffic can be destroyed into an explosive wreck")
	check(game._plaza_dancers.size() <= 6 and game._plaza_watchers.size() <= 9, "plaza crowd is quality-scaled")
	var landscape = game.district.get_node("Landscape")
	check(landscape.trees_built == int(Settings.preset()["trees"]), "forest density follows quality preset")
	check(landscape.tree_colliders_built < landscape.trees_built, "forest physics colliders stay within a reduced budget")
	check(player.is_on_floor(), "player stands on the ground")
	game.district.set_night(true)
	check(game.district.get_node("NightLights").visible, "night lights switch on")
	Settings.layers["light"] = false
	Settings.changed.emit()
	check(not game.district.get_node("NightLights").visible, "light layer switches off")
	Settings.layers["light"] = true
	Settings.changed.emit()

	var start: Vector3 = player.global_position
	var still: Vector2 = player.model.pose_sample()
	var deepest: float = 0.0
	Input.action_press("move_forward")
	for i in 30:
		await frames(1)
		deepest = minf(deepest, player.model.pose_sample().x)
	Input.action_release("move_forward")
	check(deepest < still.x - 0.3, "knees bend while running")
	player.dancing = true
	await frames(30)
	if player.model.clip() == "":
		check(player.model.pose_sample().y < 0.93, "dance animation plays")
	else:
		check(player.model.clip() in ["dance", "wave"], "dance animation plays")
	player.dancing = false
	check(player.global_position.distance_to(start) > 1.0, "player walks")

	check(missions.step().get("type") == "talk", "intro mission started")
	player.global_position = Vector3(36, 0.1, 28)
	await frames(3)
	missions.talk()
	check(game.hud.dialogue_open(), "dialogue opens")
	while game.hud.dialogue_open():
		game.hud.next_line()
	player.global_position = Vector3(40, 0.1, 42)
	await frames(5)
	check(missions.step().get("type") == "enter_vehicle", "spanner set collected")

	var sedan = game.cars["sedan"]
	player.global_position = sedan.global_position + Vector3(2.2, 0, 0)
	await frames(3)
	check(game.nearest_car() == sedan, "sedan is in reach")
	game.enter_vehicle(sedan)
	await frames(3)
	check(game.car == sedan and missions.step().get("type") == "drive_to", "entered the vehicle")

	# Drive on the open road.
	sedan.global_position = Vector3(-3.5, 0.1, 60)
	sedan.rotation.y = 0.0
	sedan.velocity = Vector3.ZERO
	await frames(5)
	var from: Vector3 = sedan.global_position
	Input.action_press("move_forward")
	await frames(60)
	Input.action_release("move_forward")
	check(from.z - sedan.global_position.z > 3.0, "vehicle accelerates forwards")
	var fast: float = sedan.speed()
	check(sedan.body_tilt() > 0.005, "car body leans under acceleration")
	Input.action_press("jump")
	await frames(40)
	Input.action_release("jump")
	check(sedan.speed() < fast * 0.5, "handbrake slows the vehicle")
	Input.action_press("move_back")
	await frames(90)
	Input.action_release("move_back")
	check(sedan.speed() < -1.0, "vehicle reverses")

	sedan.velocity = Vector3.ZERO
	sedan.global_position = Vector3(-3.5, 0.1, -40)
	await frames(8)
	check(missions.step().get("speaker") == "Mr Chanda", "drive objective completes")
	check(game.exit_vehicle(), "leaves the vehicle")
	await frames(3)
	check(game.car == null and player.visible, "player back on foot")

	player.global_position = Vector3(-11, 0.1, -40)
	await frames(3)
	missions.talk()
	while game.hud.dialogue_open():
		game.hud.next_line()

	# Failure and retry: wreck the car during the return trip.
	game.enter_vehicle(sedan)
	sedan.health = 0.0
	await frames(5)
	check(game.car == null and sedan.health == sedan.max_health, "failure resets to checkpoint")
	check(missions.step().get("type") == "drive_to", "mission can be retried")

	var before: int = GameState.money
	game.enter_vehicle(sedan)
	sedan.velocity = Vector3.ZERO
	sedan.global_position = Vector3(24, 0.1, 22)
	await frames(8)
	game.exit_vehicle(true)
	player.global_position = Vector3(36, 0.1, 28)
	await frames(3)
	missions.talk()
	check(GameState.completed_missions.has("homecoming"), "mission completes")
	check(GameState.money >= before + 500, "mission reward paid")

	# Local transport and vehicle damage: parked bikes are enterable and shot vehicles become wrecks.
	var bike = game.cars["motorbike"]
	player.global_position = bike.global_position + Vector3(2.0, 0.0, 0.0)
	await frames(2)
	game.enter_vehicle(bike)
	check(game.car == bike and bike.spec.get("body", "") == "motorbike", "parked commuter bike can be taken")
	game.exit_vehicle(true)
	var parked_hatch = game.cars["hatchback"]
	parked_hatch.damage_direct(parked_hatch.max_health + 20.0)
	check(parked_hatch.destroyed and parked_hatch.health == 0.0, "weapon damage destroys a parked vehicle")
	var parked_plane = game.spawned["air_plane"]
	parked_plane.damage_direct(parked_plane.max_health + 20.0)
	check(parked_plane.destroyed and parked_plane.collision_layer == 0, "parked aircraft can be shot down into a wreck")
	check(game.missions.start("market_hustle"), "Kalingalinga market hustle can start")
	check(game.missions.step().get("type", "") == "talk" and game.missions.target().distance_to(Vector3(228, 0, 36)) < 0.1,
		"market hustle starts at the correct district location")

	# Save, reload and recover from corruption.
	var money: int = GameState.money
	check(game.save(), "game saves")
	check(game.save(), "second save writes a backup")
	GameState.money = 0
	check(SaveManager.load_game() == "ok" and GameState.money == money, "save loads")
	var f = FileAccess.open(SaveManager.path, FileAccess.WRITE)
	f.store_string("{ not a save")
	f.close()
	GameState.money = 0
	check(SaveManager.load_game() == "recovered" and GameState.money == money, "corrupt save recovers from backup")
	GameState.loading = false

	game.set_paused(true)
	check(get_tree().paused, "game pauses")
	game.set_paused(false)
	game.queue_free()
	await frames(2)
