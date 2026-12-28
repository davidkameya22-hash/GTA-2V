extends Node3D
## Side job: pick up fares and drive them across town. Each one in a row pays more.

const Model = preload("res://scripts/player/character_model.gd")
const SPOTS = [Vector3(10, 0, -40), Vector3(-10, 0, 44), Vector3(44, 0, 10), Vector3(-44, 0, -10),
	Vector3(70, 0, 36), Vector3(-70, 0, -40), Vector3(36, 0, -71), Vector3(-40, 0, 71),
	Vector3(118, 0, 10), Vector3(-90, 0, 40), Vector3(90, 0, -40), Vector3(10, 0, 120)]

var active: bool = false
var goal = Vector3.ZERO
var carrying: bool = false
var fares: int = 0
var time_left: float = 0.0
var _rider


func start(look: Dictionary, from: Vector3) -> void:
	active = true
	fares = 0
	_rider = Model.new()
	add_child(_rider)
	_rider.build(look, 0)
	_next_fare(from)


func stop() -> void:
	active = false
	carrying = false
	if is_instance_valid(_rider):
		_rider.queue_free()
	_rider = null


func _next_fare(from: Vector3) -> void:
	carrying = false
	var choices = SPOTS.filter(func(p): return p.distance_to(from) > 30.0)
	goal = choices[randi() % choices.size()]
	time_left = 20.0 + from.distance_to(goal) / 7.0
	_rider.position = goal
	_rider.visible = true


## Returns a message to show, or "".
func tick(delta: float, car) -> String:
	if not active:
		return ""
	if not is_instance_valid(car) or car.id != "job_taxi" or car.health <= 0.0 or not is_instance_valid(_rider):
		stop()
		return "Taxi job over."
	time_left -= delta
	if time_left <= 0.0:
		stop()
		return "Too slow. The fare walked off."
	_rider.animate(delta, 0.0, "wave")
	var rel: Vector3 = car.global_position - goal
	rel.y = 0
	if rel.length() > 8.0 or absf(car.speed()) > 2.0:
		return ""
	if not carrying:
		carrying = true
		_rider.visible = false
		var choices = SPOTS.filter(func(p): return p.distance_to(goal) > 70.0)
		var drop: Vector3 = choices[randi() % choices.size()]
		time_left = 15.0 + goal.distance_to(drop) / 8.0
		goal = drop
		return "Passenger aboard. Drive to the marker."
	fares += 1
	var pay = 80 + fares * 40
	GameState.add_money(pay)
	Sfx.play("success")
	_next_fare(goal)
	return "Fare %d paid: K%d" % [fares, pay]


func label() -> String:
	return "Taxi: %s   (%ds)" % ["take your passenger to the marker" if carrying else "pick up the fare", int(ceil(time_left))]
