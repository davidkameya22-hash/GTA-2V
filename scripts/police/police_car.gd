extends "res://scripts/vehicles/vehicle.gd"
## A police pickup that drives the road grid towards the player.

const JUNCTIONS = [-165.0, -80.0, 0.0, 80.0, 165.0, 300.0]

var quarry = Vector3.ZERO
var _waypoint = Vector3.ZERO
var _think: float = 0.0
var _stuck: float = 0.0
var _reverse: float = 0.0
var _beacons: Array = []
var _flash: float = 0.0


var _army: bool = false


func dress(army: bool = false) -> void:
	_army = army
	add_to_group("police")
	if army:
		set_occupied(true)
		_engine.volume_db = -20.0
		return
	var shell = _parts["shell"]
	# Downloaded police models come already painted and lettered.
	var painted = _parts["wheels"].is_empty()
	if not painted:
		Kit.box(shell, Vector3(2.08, 0.2, 3.6), Vector3(0, 0.95, 0), Color("1d6b3a"))
	for side in [-1.0, 1.0]:
		_beacons.append(Kit.box(shell, Vector3(0.45, 0.16, 0.3), Vector3(side * 0.36, 1.75 if painted else 2.04, -0.3), Color("333333")))
		if not painted:
			Kit.label(shell, "POLICE", Vector3(side * 1.07, 0.8, -0.2), side * PI / 2, 0.3, Color("10315c"))
	set_occupied(true)
	_engine.volume_db = -20.0


func sees(point: Vector3) -> bool:
	var query = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.4, 0), point + Vector3(0, 1.4, 0), 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _physics_process(delta: float) -> void:
	_flash += delta
	for i in _beacons.size():
		var lit = i == int(_flash * 5.0) % 2
		var tint = Color("2f6bff") if i == 0 else Color("ff2b2b")
		_beacons[i].material_override = Kit.material(tint if lit else tint.darkened(0.6), 2.5 if lit else 0.0)
	_think -= delta
	if _think <= 0.0:
		_think = 0.4
		_waypoint = _plan()
	var to = _waypoint - global_position
	to.y = 0
	var throttle = 0.0
	var steer = 0.0
	var near = global_position.distance_to(quarry) < 7.0
	if health > 0.0 and not near:
		var angle = forward().signed_angle_to(to.normalized(), Vector3.UP)
		steer = clampf(angle * 2.0, -1.0, 1.0)
		throttle = 0.45 if absf(angle) > 0.7 else 0.85
		if _reverse > 0.0:
			_reverse -= delta
			throttle = -1.0
		else:
			_stuck = _stuck + delta if absf(speed()) < 1.0 else 0.0
			if _stuck > 1.5:
				_stuck = 0.0
				_reverse = 1.2
	drive(delta, throttle, steer, near)


## Straight at the player when visible, otherwise via the best junction in sight.
func _plan() -> Vector3:
	if sees(quarry):
		return quarry
	var best = quarry
	var score = INF
	for x in JUNCTIONS:
		for z in JUNCTIONS:
			var node = Vector3(x, 0, z)
			if global_position.distance_to(node) < 9.0 or not sees(node):
				continue
			var cost = global_position.distance_to(node) + node.distance_to(quarry)
			if cost < score:
				score = cost
				best = node
	return best
