extends Node3D
## Walks a pavement loop (or dances in place) and jumps clear of fast cars.

const Model = preload("res://scripts/player/character_model.gd")

var model
var path: Array = []
var pace: float = 1.4
var dancer: bool = false
## Onlookers stand and cheer: "wave" or "talk".
var watching: String = ""
var down: float = 0.0
var dead: bool = false
var bruises: int = 0
var _gone: float = 0.0
var player
var _next: int = 0
var _scared: float = 0.0
var _escape = Vector3.ZERO
var _home = Vector3.ZERO
var _avoid_wait: float = 0.0
var _avoidance: Vector3 = Vector3.ZERO


func setup(look: Dictionary, outfit: int, waypoints: Array, start: int) -> void:
	path = waypoints
	model = Model.new()
	add_child(model)
	model.build(look, outfit)
	add_to_group("pedestrian")
	position = path[start % path.size()]
	_home = position
	_next = (start + 1) % path.size()
	# Spread neighbour scans across frames so a large crowd does not spike CPU.
	_avoid_wait = fposmod(float(get_instance_id()) * 0.037, 0.12)


func _process(delta: float) -> void:
	if dead:
		# Cleared away after a while, then someone new strolls in.
		_gone -= delta
		if _gone <= 0.0:
			dead = false
			model.revive()
			position = path[_next % path.size()]
		return
	if not visible:
		return
	if down > 0.0:
		down -= delta
		model.rotation.x = -PI / 2 if down > 0.0 else 0.0
		model.position.y = 0.2 if down > 0.0 else 0.0
		return
	_check_danger()
	if _scared > 0.0:
		_scared -= delta
		position += _escape * 5.0 * delta
		model.animate(delta, 6.0)
		return
	if watching != "":
		model.rotation.y = atan2(-(_face().x - position.x), -(_face().z - position.z))
		model.animate(delta, 0.0, watching)
		return
	if dancer:
		position = position.move_toward(_home, pace * delta)
		model.rotation.y = atan2(-(_face().x - position.x), -(_face().z - position.z))
		model.animate(delta, 0.0, "dance")
		return
	var to: Vector3 = path[_next] - position
	to.y = 0
	if to.length() < 0.4:
		_next = (_next + 1) % path.size()
		return
	_avoid_wait -= delta
	if _avoid_wait <= 0.0:
		_avoid_wait = 0.12
		_avoidance = _avoid()
	var dir = (to.normalized() + _avoidance * 1.6).normalized()
	position += dir * pace * delta
	model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), minf(1.0, delta * 8.0))
	model.animate(delta, pace)


## Steers around other walkers and the player.
func _avoid() -> Vector3:
	var push = Vector3.ZERO
	var others = get_tree().get_nodes_in_group("pedestrian")
	if is_instance_valid(player) and not player.driving:
		others.append(player)
	for other in others:
		if not is_instance_valid(other) or other == self or not other.visible:
			continue
		var away: Vector3 = global_position - other.global_position
		away.y = 0
		var d = away.length()
		if d > 0.01 and d < 1.4:
			push += away / d * (1.4 - d)
	return push


## Dancers face the middle of their circle.
func _face() -> Vector3:
	return path[path.size() - 1]


func kill() -> void:
	if dead:
		return
	dead = true
	_gone = 30.0
	down = 0.0
	model.position.y = 0.0
	model.rotation.x = 0.0
	model.die(randf() < 0.6)


## Gunfire sends everyone nearby running.
func scare(from: Vector3) -> void:
	var away: Vector3 = global_position - from
	away.y = 0
	if away.length() < 25.0:
		_escape = away.normalized()
		_scared = 2.0


func _check_danger() -> void:
	if not is_instance_valid(player) or not player.driving:
		return
	var car = player.get_meta("car", null)
	if not is_instance_valid(car):
		return
	var rel: Vector3 = global_position - car.global_position
	rel.y = 0
	if rel.length() < 5.0 and absf(car.speed()) > 4.0:
		var side: Vector3 = car.global_transform.basis.x
		_escape = side * (1.0 if rel.dot(side) >= 0.0 else -1.0)
		_scared = 0.5
