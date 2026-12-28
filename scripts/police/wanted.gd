extends Node3D
## Wanted stars, pursuit, officers on foot, arrest and escape.

signal changed
signal busted
signal shot(from: Vector3, to: Vector3)
signal shell(at: Vector3)

## From this many stars the army takes over.
const ARMY_STARS = 4

const PoliceCar = preload("res://scripts/police/police_car.gd")
const Model = preload("res://scripts/player/character_model.gd")
const Slot = preload("res://scripts/world/model_slot.gd")
const Person = preload("res://scripts/world/person.gd")
const Kit = preload("res://scripts/world/mesh_kit.gd")

const ESCAPE_SECONDS = 12.0

var stars: int = 0
var cars: Array = []
var officers: Array = []
var hidden_time: float = 0.0
var player
var vehicle_data: Dictionary = {}
var _cooldown: float = 0.0
var _spawn: float = 0.0
var _arrest: float = 0.0
var _siren: AudioStreamPlayer
var _car_reload: float = 2.0
var army: bool = false
var _shell_reload: float = 4.0


func _ready() -> void:
	_siren = AudioStreamPlayer.new()
	_siren.stream = Sfx.streams["siren"]
	_siren.bus = "SFX"
	_siren.volume_db = -12.0
	add_child(_siren)


## Raise the level. Repeated offences within a few seconds do not stack.
func crime(amount: int) -> void:
	if stars > 0 and _cooldown > 0.0:
		return
	_cooldown = 4.0
	set_stars(stars + amount)


func set_stars(value: int) -> void:
	stars = clampi(value, 0, 5)
	hidden_time = 0.0
	if stars == 0:
		_clear()
	elif not _siren.playing:
		_siren.play()
	changed.emit()


func _clear() -> void:
	army = false
	_siren.stop()
	_arrest = 0.0
	for c in cars.duplicate():
		if is_instance_valid(c):
			c.queue_free()
	cars.clear()
	for o in officers:
		if o is Dictionary and is_instance_valid(o.get("model")):
			o["model"].queue_free()
	officers.clear()


## Police units withdraw and the army arrives in their place.
func _call_army() -> void:
	army = true
	for c in cars.duplicate():
		if is_instance_valid(c):
			c.queue_free()
	cars.clear()
	for o in officers:
		if o is Dictionary and is_instance_valid(o.get("model")):
			o["model"].queue_free()
	officers.clear()
	_spawn = 1.0
	GameState.notice.emit("THE ARMY HAS BEEN CALLED IN")


## Returns the health the player lost to police fire this frame.
func tick(delta: float, at: Vector3, moving: float) -> float:
	_cooldown -= delta
	if stars == 0:
		return 0.0
	if stars >= ARMY_STARS and not army:
		_call_army()
	elif stars < ARMY_STARS:
		army = false
	_spawn -= delta
	if _spawn <= 0.0 and cars.size() < mini(stars, 4):
		_spawn = 2.5
		_add_car(at)
	var seen = false
	var close = false
	for c in cars.duplicate():
		if not is_instance_valid(c):
			cars.erase(c)
			continue
		c.quarry = at
		var d = c.global_position.distance_to(at)
		if c.health > 0.0 and d < 45.0 and c.sees(at):
			seen = true
		if c.health > 0.0 and d < 8.0:
			close = true
			if absf(c.speed()) < 2.0 and officers.size() < mini(stars, 4):
				_add_officer(c.global_position + c.global_transform.basis.x * 2.0)
	var hurt = 0.0
	for o in officers.duplicate():
		if not (o is Dictionary) or not is_instance_valid(o.get("model")):
			officers.erase(o)
			continue
		var m = o["model"]
		if o["health"] <= 0:
			continue
		var rel: Vector3 = at - m.global_position
		rel.y = 0
		m.rotation.y = atan2(-rel.x, -rel.z)
		var d = rel.length()
		if d < 30.0:
			seen = true
		if d > 9.0:
			m.position += rel / d * 3.2 * delta
			m.animate(delta, 3.2)
		else:
			m.animate(delta, 0.0)
		if d < 2.5:
			close = true
		o["reload"] -= delta
		if stars >= 2 and d < 28.0 and o["reload"] <= 0.0 and at.y < 8.0 and _clear_shot(m.global_position, at):
			o["reload"] = maxf(0.6, 1.6 - stars * 0.2)
			hurt += _police_shot(m.global_position + Vector3(0, 1.4, 0), at, 0.55, 8.0 if army else 5.0)
	# From four stars the crews fire from their vehicles too.
	_car_reload -= delta
	if stars >= 4 and _car_reload <= 0.0 and at.y < 8.0:
		_car_reload = 0.7
		for c in cars.duplicate():
			if not is_instance_valid(c):
				cars.erase(c)
				continue
			if c.health > 0.0 and c.global_position.distance_to(at) < 30.0 and c.sees(at):
				hurt += _police_shot(c.global_position + Vector3(0, 1.6, 0), at, 0.35, 4.0)
				break
	_shell_reload -= delta
	if stars >= 5 and _shell_reload <= 0.0:
		for c in cars.duplicate():
			if not is_instance_valid(c):
				cars.erase(c)
				continue
			if str(c.spec.get("body", "")) == "tank" and c.health > 0.0 and c.global_position.distance_to(at) < 45.0 and c.sees(at):
				_shell_reload = 4.0
				var target = at + Vector3(randf_range(-4, 4), 0.5, randf_range(-4, 4))
				shot.emit(c.global_position + Vector3(0, 2.2, 0), target)
				shell.emit(target)
				break
	hidden_time = 0.0 if seen else hidden_time + delta
	if hidden_time > ESCAPE_SECONDS:
		set_stars(0)
		GameState.notice.emit("You lost the police.")
		return 0.0
	_arrest = _arrest + delta if close and moving < 1.5 else 0.0
	if _arrest > 3.0:
		set_stars(0)
		busted.emit()
	return hurt


func _clear_shot(from: Vector3, to: Vector3) -> bool:
	var up = Vector3(0, 1.3, 0)
	var query = PhysicsRayQueryParameters3D.create(from + up, to + up, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _police_shot(from: Vector3, at: Vector3, odds: float, damage: float) -> float:
	Sfx.play("shot", -8.0)
	var hit = randf() < odds
	var miss = Vector3.ZERO if hit else Vector3(randf_range(-2, 2), randf_range(-0.5, 1.0), randf_range(-2, 2))
	shot.emit(from, at + Vector3(0, 1.1, 0) + miss)
	return damage if hit else 0.0


func _add_car(at: Vector3) -> void:
	var spots = [Vector3(-80, 0.1, -80), Vector3(80, 0.1, -80), Vector3(80, 0.1, 80), Vector3(-80, 0.1, 80), Vector3(0, 0.1, -80), Vector3(0, 0.1, 80),
		Vector3(0, 0.1, -165), Vector3(0, 0.1, 165), Vector3(-165, 0.1, 0), Vector3(165, 0.1, 0)]
	spots.sort_custom(func(a, b): return a.distance_to(at) < b.distance_to(at))
	for spot in spots:
		# Arrive from out of sight, never on top of the player or another unit.
		if spot.distance_to(at) < 35.0 or cars.any(func(c): return is_instance_valid(c) and c.global_position.distance_to(spot) < 8.0):
			continue
		var car = PoliceCar.new()
		add_child(car)
		var data = vehicle_data
		if army:
			var tank = stars >= 5 and not cars.any(func(c): return is_instance_valid(c) and str(c.spec.get("body", "")) == "tank")
			data = {"name": "Army tank" if tank else "Army truck", "body": "tank" if tank else ("army_truck" if Slot.exists("vehicles", "army_truck") else "pickup"),
				"color": "4f5a34", "max_speed": 14.0 if tank else 22.0, "accel": 7.0 if tank else 10.0, "turn": 1.6 if tank else 2.1, "health": 600 if tank else 160}
		car.setup("army" if army else "police", data)
		car.position = spot
		var dir = at - spot
		car.rotation.y = atan2(-dir.x, -dir.z)
		car.dress(army)
		cars.append(car)
		return


func _add_officer(pos: Vector3) -> void:
	var m = Model.new()
	add_child(m)
	m.build({"model": "police", "skin": "6b4029", "hair_color": "0d2a4a", "hair": "cap", "glasses": "", "beard": false, "chain": false,
		"outfits": [{"name": "uniform", "top": "33507a", "legs": "17233d", "shoes": "111111", "stripe": ""}]})
	m.position = Vector3(pos.x, 0, pos.z)
	if army:
		Person.camouflage(m)
		var helmet = Kit.sphere(m, 0.17, Vector3(0, 1.72, 0.01), Color("3f4a2a"))
		helmet.scale = Vector3(1.0, 0.7, 1.1)
	m.show_gun(true, "rifle" if army else "pistol")
	officers.append({"model": m, "health": 5 if army else 3, "reload": 1.5, "army": army})
