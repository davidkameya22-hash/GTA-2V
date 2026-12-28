extends CharacterBody3D
## Arcade vehicle physics: acceleration, braking, reverse, handbrake and damage.

signal crashed(impact: float)

const CarModel = preload("res://scripts/vehicles/car_model.gd")
const Kit = preload("res://scripts/world/mesh_kit.gd")
const Damage = preload("res://scripts/vehicles/damage.gd")
const Effects = preload("res://scripts/combat/effects.gd")

var id: String = ""
var spec: Dictionary = {}
var health: float = 100.0
var destroyed: bool = false
var max_health: float = 100.0
var color = Color.WHITE
var occupied: bool = false
var _parts: Dictionary = {}
var _smoke: CPUParticles3D
var _engine: AudioStreamPlayer
var _damage_cooldown: float = 0.0
var _tyre_smoke: CPUParticles3D
var _skid_wait: float = 0.0
var _braking: bool = false
var _night: bool = false
## What the last damaging collision was with.
var last_hit
var last_point = Vector3.ZERO
var _originals: Dictionary = {}
var _spring = Vector2.ZERO
var _spring_speed = Vector2.ZERO


func setup(vehicle_id: String, data: Dictionary) -> void:
	id = vehicle_id
	spec = data
	max_health = float(spec["health"])
	health = max_health
	color = Color(str(spec["color"]))
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 8
	add_to_group("vehicle")
	add_to_group("road_obstacle")
	var holder = Node3D.new()
	add_child(holder)
	_parts = CarModel.build(holder, str(spec["body"]), color)
	var shape = BoxShape3D.new()
	var body_id = str(spec.get("body", "sedan"))
	var width = 0.92 if body_id == "motorbike" else (2.55 if body_id in ["bus", "truck", "army_truck"] else 2.0)
	var height = 1.55 if body_id == "motorbike" else 1.3
	shape.size = Vector3(width, height, float(_parts["length"]))
	var col = CollisionShape3D.new()
	col.shape = shape
	col.position.y = 0.65
	add_child(col)
	_smoke = CPUParticles3D.new()
	var puff = SphereMesh.new()
	puff.radius = 0.2
	puff.height = 0.4
	puff.radial_segments = 6
	puff.rings = 3
	puff.material = Kit.material(Color(0.2, 0.2, 0.2, 0.6))
	_smoke.mesh = puff
	_smoke.amount = 16
	_smoke.gravity = Vector3(0, 2.0, 0)
	_smoke.position = Vector3(0, 1.2, -1.8)
	_smoke.emitting = false
	add_child(_smoke)
	_tyre_smoke = CPUParticles3D.new()
	var dust = SphereMesh.new()
	dust.radius = 0.25
	dust.height = 0.5
	dust.radial_segments = 6
	dust.rings = 3
	dust.material = Kit.material(Color(0.82, 0.76, 0.68, 0.4))
	_tyre_smoke.mesh = dust
	_tyre_smoke.amount = 24
	_tyre_smoke.lifetime = 0.8
	_tyre_smoke.local_coords = false
	_tyre_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_tyre_smoke.emission_box_extents = Vector3(1.0, 0.1, 0.2)
	_tyre_smoke.gravity = Vector3(0, 0.8, 0)
	_tyre_smoke.position = Vector3(0, 0.2, float(_parts["length"]) / 2.0 - 0.6)
	_tyre_smoke.emitting = false
	add_child(_tyre_smoke)
	_engine = AudioStreamPlayer.new()
	_engine.stream = Sfx.streams["engine"]
	_engine.bus = "SFX"
	_engine.volume_db = -12.0
	add_child(_engine)


func forward() -> Vector3:
	return -global_transform.basis.z


func speed() -> float:
	return velocity.dot(forward())


func set_occupied(value: bool) -> void:
	occupied = value
	if value:
		_engine.play()
	else:
		_engine.stop()


func repair() -> void:
	health = max_health
	destroyed = false
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 8
	set_physics_process(true)
	_smoke.emitting = false
	Damage.restore(_originals)


func repaint(new_color: Color) -> void:
	color = new_color
	for mesh in _parts["paint"]:
		mesh.material_override = Kit.paint(new_color)


func apply_damage(impact: float) -> void:
	if destroyed or health <= 0.0:
		return
	health = maxf(0.0, health - maxf(0.0, impact - 6.0) * 2.0)
	_spring_speed += Vector2(impact * 0.05, impact * 0.03)
	_smoke.emitting = health < max_health * 0.4
	if last_point != Vector3.ZERO and is_inside_tree():
		Damage.dent(_parts["shell"], last_point, clampf(impact * 0.014, 0.08, 0.3), _originals)
		Effects.debris(get_parent(), last_point, color, clampi(int(impact / 3.0), 2, 7), impact * 0.35)
	crashed.emit(impact)


## Direct weapon damage uses hit points rather than collision-impact units.
func damage_direct(amount: float) -> void:
	if destroyed or health <= 0.0:
		return
	health = maxf(0.0, health - maxf(0.0, amount))
	_smoke.emitting = health < max_health * 0.55
	_spring_speed += Vector2(0.025, 0.04)
	crashed.emit(amount)


## Converts an unoccupied vehicle into a persistent, non-drivable wreck.
func destroy() -> void:
	if destroyed:
		return
	destroyed = true
	health = 0.0
	occupied = false
	if is_instance_valid(_engine):
		_engine.stop()
	if is_instance_valid(_smoke):
		_smoke.emitting = true
	if is_instance_valid(_tyre_smoke):
		_tyre_smoke.emitting = false
	collision_layer = 0
	collision_mask = 0
	set_physics_process(false)
	var shell = _parts.get("shell")
	if is_instance_valid(shell):
		for mesh in shell.find_children("*", "MeshInstance3D", true, false):
			if not is_instance_valid(mesh):
				continue
			var material = mesh.material_override
			if material is StandardMaterial3D:
				var charred = material.duplicate()
				charred.albedo_color = charred.albedo_color.darkened(0.68)
				charred.emission_enabled = false
				mesh.material_override = charred


func _physics_process(delta: float) -> void:
	if destroyed:
		return
	var throttle = 0.0
	var steer = 0.0
	var handbrake = false
	if occupied and health > 0.0:
		throttle = Input.get_axis("move_back", "move_forward")
		steer = Input.get_axis("move_right", "move_left")
		handbrake = Input.is_action_pressed("jump")
	drive(delta, throttle, steer, handbrake)


## How far the body is leaning and pitching, for tests.
func body_tilt() -> float:
	var shell = _parts["shell"]
	return absf(shell.rotation.x) + absf(shell.rotation.z)


func _animate(delta: float, throttle: float, steer: float, handbrake: bool, old_speed: float) -> void:
	var fs = speed()
	var top: float = spec["max_speed"]
	var shell = _parts["shell"]
	var push = (fs - old_speed) / maxf(delta, 0.001)
	var lateral = steer * clampf(absf(fs) / 6.0, 0.0, 1.0) * fs
	# Damped spring: the body overshoots a little and settles.
	var bike = str(spec.get("body", "")) == "motorbike"
	var lean = Vector2(clampf(push * 0.0035, -0.06, 0.05), clampf(-lateral * (0.008 if bike else 0.004), -0.36 if bike else -0.08, 0.36 if bike else 0.08))
	var step = minf(delta, 0.033)
	_spring_speed += ((lean - _spring) * 90.0 - _spring_speed * 9.0) * step
	_spring = (_spring + _spring_speed * step).limit_length(0.38 if str(spec.get("body", "")) == "motorbike" else 0.14)
	shell.rotation.x = _spring.x
	shell.rotation.z = _spring.y
	for pivot in _parts["steering"]:
		pivot.rotation.y = lerpf(pivot.rotation.y, steer * 0.5, minf(1.0, delta * 10.0))
	var braking = occupied and (handbrake or (throttle < -0.05 and fs > 0.5))
	var night = occupied and (GameState.time_of_day < 6.3 or GameState.time_of_day > 17.8)
	if braking != _braking or night != _night:
		_braking = braking
		_night = night
		CarModel.set_lights(_parts, braking, night)
	var side = velocity - forward() * fs
	side.y = 0.0
	var sliding = occupied and ((handbrake and absf(fs) > 5.0) or side.length() > 3.0 or (throttle > 0.8 and absf(fs) < top * 0.15 and absf(fs) > 0.3))
	_tyre_smoke.emitting = sliding and Settings.layer("effects")
	_skid_wait -= delta
	if sliding and handbrake and _skid_wait <= 0.0:
		_skid_wait = 0.25
		Sfx.play("skid", -10.0)


func drive(delta: float, throttle: float, steer: float, handbrake: bool) -> void:
	var fwd = forward()
	var old_speed = speed()
	var flat = Vector3(velocity.x, 0, velocity.z)
	var fs: float = flat.dot(fwd)
	var side = flat - fwd * fs
	var top: float = spec["max_speed"]
	var accel: float = spec["accel"]
	if handbrake:
		fs = move_toward(fs, 0.0, 16.0 * delta)
	elif throttle > 0.05:
		if fs < -0.5:
			fs = move_toward(fs, 0.0, 30.0 * delta)
		else:
			fs = move_toward(fs, top * throttle, accel * delta * (1.0 - clampf(fs / top, 0.0, 0.8)))
	elif throttle < -0.05:
		if fs > 0.5:
			fs = move_toward(fs, 0.0, 30.0 * delta)
		else:
			fs = move_toward(fs, -top * 0.3, accel * 0.7 * delta)
	else:
		fs = move_toward(fs, 0.0, 5.0 * delta)
	var authority = clampf(absf(fs) / 6.0, 0.0, 1.0)
	var turn: float = spec["turn"]
	var bike = str(spec.get("body", "")) == "motorbike"
	turn *= lerpf(1.22 if bike else 1.0, 0.72 if bike else 0.55, clampf(absf(fs) / top, 0.0, 1.0))
	if handbrake:
		turn *= 1.6
	rotation.y += steer * turn * authority * signf(fs) * delta
	side = side.move_toward(Vector3.ZERO, (5.0 if handbrake else (28.0 if bike else 40.0)) * delta)
	var out = forward() * fs + side
	velocity.x = out.x
	velocity.z = out.z
	velocity.y = -0.5 if is_on_floor() else velocity.y - 20.0 * delta
	var before = velocity
	move_and_slide()
	_damage_cooldown -= delta
	for i in get_slide_collision_count():
		var normal = get_slide_collision(i).get_normal()
		var impact = -before.dot(normal)
		if normal.y < 0.6 and impact > 7.0 and _damage_cooldown <= 0.0:
			_damage_cooldown = 0.5
			last_hit = get_slide_collision(i).get_collider()
			last_point = get_slide_collision(i).get_position()
			apply_damage(impact)
	var spin = speed() * delta / 0.42
	var wheels: Array = _parts["wheels"]
	for i in wheels.size():
		wheels[i].rotate_object_local(Vector3.RIGHT, -spin)
	_animate(delta, throttle, steer, handbrake, old_speed)
	if _engine.playing:
		_engine.pitch_scale = 0.8 + absf(fs) / top * 2.2


func to_state() -> Dictionary:
	return {"pos": [global_position.x, global_position.y, global_position.z], "yaw": rotation.y,
		"health": health, "color": color.to_html(false)}


func apply_state(s: Dictionary) -> void:
	var p = s.get("pos")
	if p is Array and p.size() == 3:
		global_position = Vector3(float(p[0]), maxf(0.0, float(p[1])), float(p[2]))
	rotation.y = float(s.get("yaw", 0.0))
	health = clampf(float(s.get("health", max_health)), 0.0, max_health)
	_smoke.emitting = health < max_health * 0.4
	repaint(Color(str(s.get("color", color.to_html(false)))))
