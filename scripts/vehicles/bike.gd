extends "res://scripts/vehicles/vehicle.gd"
## Two wheels: narrow, leans into corners and throws the rider in a hard crash.


func setup(vehicle_id: String, data: Dictionary) -> void:
	super.setup(vehicle_id, data)
	for child in get_children():
		if child is CollisionShape3D:
			child.shape.size = Vector3(0.7, 1.1, 1.9)
	set_meta("open", true)
	if str(spec["body"]) == "bicycle":
		_engine.volume_db = -80.0


func drive(delta: float, throttle: float, steer: float, handbrake: bool) -> void:
	super.drive(delta, throttle, steer, handbrake)
	var lean = steer * clampf(absf(speed()) / 14.0, 0.0, 1.0) * 0.5
	var shell = _parts["shell"]
	shell.rotation.x = 0.0
	shell.rotation.z = lerpf(shell.rotation.z, lean, minf(1.0, delta * 7.0))
