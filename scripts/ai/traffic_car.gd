extends AnimatableBody3D
## Follows a lane loop and brakes for anything in front.

const CarModel = preload("res://scripts/vehicles/car_model.gd")
const Kit = preload("res://scripts/world/mesh_kit.gd")
const Model = preload("res://scripts/player/character_model.gd")

var path: Array = []
var cruise: float = 9.0
var current: float = 0.0
var _next: int = 0
var _blocked_time: float = 0.0
var _parts: Dictionary = {}
var _braking: bool = false
var stalled: float = 0.0
var body: String = "sedan"
var tint: String = "ffffff"
var health: float = 100.0
var rider = null


func setup(waypoints: Array, start_fraction: float, model_name: String, color: Color) -> void:
	path = waypoints
	body = model_name
	tint = color.to_html(false)
	collision_layer = 8
	collision_mask = 0
	sync_to_physics = false
	add_to_group("road_obstacle")
	add_to_group("traffic")
	var holder = Node3D.new()
	add_child(holder)
	var parts = CarModel.build(holder, model_name, color)
	_parts = parts
	var two_wheels = model_name in ["motorbike", "bicycle"]
	if two_wheels:
		rider = Model.new()
		holder.add_child(rider)
		rider.build({"skin": "6b4029", "hair_color": "15100c", "hair": "cap", "glasses": "", "beard": false, "chain": false,
			"outfits": [{"name": "rider", "top": "2366c9", "legs": "26303f", "shoes": "111111", "stripe": ""}]})
		rider.set_riding(true)
	elif model_name == "minibus":
		for side in [-1.0, 1.0]:
			Kit.label(holder, ["TOWN - MATERO", "TOWN - CHILENJE", "TOWN - CHELSTON"][randi() % 3], Vector3(side * 1.09, 1.0, 0), side * PI / 2, 0.22, Color("10315c"))
	var shape = BoxShape3D.new()
	shape.size = Vector3(0.8 if two_wheels else 2.0, 1.3, float(parts["length"]))
	var col = CollisionShape3D.new()
	col.shape = shape
	col.position.y = 0.75
	add_child(col)
	var total = 0.0
	for i in path.size():
		total += path[i].distance_to(path[(i + 1) % path.size()])
	var walk = total * start_fraction
	for i in path.size():
		var a: Vector3 = path[i]
		var b: Vector3 = path[(i + 1) % path.size()]
		var seg = a.distance_to(b)
		if walk <= seg:
			position = a.lerp(b, walk / seg)
			_next = (i + 1) % path.size()
			rotation.y = atan2(-(b.x - a.x), -(b.z - a.z))
			break
		walk -= seg


func _physics_process(delta: float) -> void:
	if path.is_empty():
		return
	var goal: Vector3 = path[_next]
	var to = goal - position
	to.y = 0
	if to.length() < 1.0:
		_next = (_next + 1) % path.size()
		return
	var dir = to.normalized()
	stalled -= delta
	var blocked = stalled > 0.0 or _is_blocked(dir)
	_blocked_time = _blocked_time + delta if blocked else 0.0
	var target_speed = 0.0 if blocked else cruise
	# Short segments only occur on corners.
	if goal.distance_to(path[(_next - 1 + path.size()) % path.size()]) < 5.0:
		target_speed = minf(target_speed, 5.0)
	current = move_toward(current, target_speed, (30.0 if blocked else 6.0) * delta)
	position += dir * current * delta
	for wheel in _parts["wheels"]:
		wheel.rotate_object_local(Vector3.RIGHT, -current * delta / 0.42)
	_parts["shell"].rotation.x = lerpf(_parts["shell"].rotation.x, -0.03 if blocked and current > 0.5 else 0.0, minf(1.0, delta * 6.0))
	if blocked != _braking:
		_braking = blocked
		CarModel.set_lights(_parts, blocked, GameState.time_of_day < 6.3 or GameState.time_of_day > 17.8)
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(1.0, delta * 8.0))


func shot(amount: float, _point: Vector3) -> void:
	health = maxf(0.0, health - amount)
	stalled = 6.0


func _is_blocked(dir: Vector3) -> bool:
	var right = dir.cross(Vector3.UP)
	for other in get_tree().get_nodes_in_group("road_obstacle"):
		if other == self or not other.visible:
			continue
		# Break junction gridlock between AI cars only.
		if _blocked_time > 5.0 and other.is_in_group("traffic"):
			continue
		var rel: Vector3 = other.global_position - global_position
		var ahead = rel.dot(dir)
		if ahead > 0.5 and ahead < 9.0 and absf(rel.dot(right)) < 2.3:
			return true
	return false
