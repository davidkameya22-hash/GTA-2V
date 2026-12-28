extends "res://scripts/vehicles/vehicle.gd"
## Arcade flight. Build up speed, then hold climb. Jump climbs, sprint descends.

const CEILING = 70.0
const EDGE = 260.0

var airspeed: float = 0.0


func _physics_process(delta: float) -> void:
	var throttle = 0.0
	var steer = 0.0
	var climb = 0.0
	if occupied and health > 0.0:
		throttle = Input.get_axis("move_back", "move_forward")
		steer = Input.get_axis("move_right", "move_left")
		climb = float(Input.is_action_pressed("jump")) - float(Input.is_action_pressed("sprint"))
	var top: float = spec["max_speed"]
	var lift: float = spec["lift"]
	var grounded = is_on_floor()
	if throttle > 0.05:
		airspeed = move_toward(airspeed, top, float(spec["accel"]) * delta)
	elif throttle < -0.05:
		airspeed = move_toward(airspeed, 0.0 if grounded else lift, 20.0 * delta)
	elif grounded or not occupied:
		airspeed = move_toward(airspeed, 0.0, 8.0 * delta)
	var turn_authority = clampf(airspeed / 8.0, 0.0, 1.0)
	rotation.y += steer * float(spec["turn"]) * turn_authority * delta
	var rise = 0.0
	if airspeed >= lift * 0.95:
		rise = climb * 12.0
	elif not grounded:
		rise = -10.0
	if grounded and rise <= 0.0:
		rise = -0.5
	var out = forward() * airspeed
	velocity = Vector3(out.x, rise, out.z)
	var before = velocity
	move_and_slide()
	_damage_cooldown -= delta
	for i in get_slide_collision_count():
		var impact = -before.dot(get_slide_collision(i).get_normal())
		if get_slide_collision(i).get_normal().y < 0.6 and impact > 9.0 and _damage_cooldown <= 0.0:
			_damage_cooldown = 0.5
			last_hit = get_slide_collision(i).get_collider()
			airspeed *= 0.3
			last_point = get_slide_collision(i).get_position()
			apply_damage(impact)
	global_position.x = clampf(global_position.x, -EDGE, EDGE)
	global_position.z = clampf(global_position.z, -EDGE, EDGE)
	global_position.y = minf(global_position.y, CEILING)
	var shell = _parts["shell"]
	var airborne = global_position.y > 0.6
	shell.rotation.z = lerpf(shell.rotation.z, steer * 0.55 if airborne else 0.0, minf(1.0, delta * 3.0))
	shell.rotation.x = lerpf(shell.rotation.x, climb * 0.25 if airborne else 0.0, minf(1.0, delta * 3.0))
	if _engine.playing:
		_engine.pitch_scale = 1.0 + airspeed / top * 2.0
