extends "res://scripts/vehicles/vehicle.gd"
## Hovers. Jump climbs, sprint descends, forward and back move, left and right turn.

var airspeed: float = 0.0
var _rotor: Node3D
var _spin: float = 0.0


func setup(vehicle_id: String, data: Dictionary) -> void:
	super.setup(vehicle_id, data)
	_rotor = _parts.get("rotor")
	if _rotor == null:
		# A downloaded model has a still rotor, so add a turning one above it.
		_rotor = Node3D.new()
		_rotor.position.y = 3.3
		_parts["shell"].add_child(_rotor)
		for i in 2:
			var blade = Kit.box(_rotor, Vector3(9.0, 0.05, 0.28), Vector3.ZERO, Color(0.08, 0.08, 0.09, 0.55))
			blade.rotation.y = i * PI / 2


func _physics_process(delta: float) -> void:
	var throttle = 0.0
	var steer = 0.0
	var climb = 0.0
	if occupied and health > 0.0:
		throttle = Input.get_axis("move_back", "move_forward")
		steer = Input.get_axis("move_right", "move_left")
		climb = float(Input.is_action_pressed("jump")) - float(Input.is_action_pressed("sprint"))
	var grounded = is_on_floor()
	_spin = move_toward(_spin, 24.0 if occupied else 0.0, delta * 10.0)
	_rotor.rotation.y += _spin * delta
	airspeed = move_toward(airspeed, 0.0 if grounded else throttle * float(spec["max_speed"]), float(spec["accel"]) * delta)
	rotation.y += steer * float(spec["turn"]) * delta * (0.0 if grounded else 1.0)
	var rise = climb * 9.0
	if not occupied and not grounded:
		rise = -6.0
	if grounded and rise <= 0.0:
		rise = -0.5
	var out = forward() * airspeed
	velocity = Vector3(out.x, rise, out.z)
	move_and_slide()
	global_position.x = clampf(global_position.x, -360.0, 360.0)
	global_position.z = clampf(global_position.z, -360.0, 360.0)
	global_position.y = minf(global_position.y, 80.0)
	var shell = _parts["shell"]
	shell.rotation.x = lerpf(shell.rotation.x, -airspeed * 0.006, minf(1.0, delta * 3.0))
	shell.rotation.z = lerpf(shell.rotation.z, steer * airspeed * 0.008, minf(1.0, delta * 3.0))
	if _engine.playing:
		_engine.pitch_scale = 2.0 + absf(climb) * 0.4
