extends Node
## Data-driven missions: prerequisites, steps, checkpoints, bonus, failure, retry.

signal updated
signal started(data: Dictionary)
signal dialogue(speaker: String, lines: Array)
signal completed(title: String, money: int)
signal failed(reason: String)
signal checkpoint
signal carry_changed(active: bool)

const DIR = "res://data/missions/"
const FILES = ["homecoming.json", "repossession.json", "speakers.json", "tape.json", "paper_trail.json", "night_train.json", "wings.json",
	"market_hustle.json", "kanyama_watch.json", "northmead_courier.json"]

var missions: Dictionary = {}
var active: Dictionary = {}
var timer: float = 0.0
## Set by the game scene. -1 means "not known yet".
var targets_left: int = -1
var stars: int = -1
var carrying: bool = false


func _ready() -> void:
	for file in FILES:
		var data = JSON.parse_string(FileAccess.get_file_as_string(DIR + file))
		if data is Dictionary and data.has("id") and data.has("steps"):
			missions[data["id"]] = data
		else:
			push_error("Mission file is missing or invalid: " + file)


func can_start(id: String) -> bool:
	if not missions.has(id) or GameState.completed_missions.has(id):
		return false
	if missions[id].get("armed_only", false) and GameState.character_id != "kondwani":
		return false
	for need in missions[id].get("requires", []):
		if not GameState.completed_missions.has(need):
			return false
	return true


func start(id: String, from_step: int = 0) -> bool:
	if not can_start(id):
		active = {}
		updated.emit()
		return false
	active = missions[id]
	GameState.mission_id = id
	GameState.mission_step = clampi(from_step, 0, active["steps"].size() - 1)
	_enter_step()
	if GameState.mission_step == 0:
		started.emit(active)
	return true


func step() -> Dictionary:
	if active.is_empty():
		return {}
	return active["steps"][GameState.mission_step]


func target() -> Vector3:
	var s = step()
	if s.is_empty():
		return Vector3.ZERO
	if str(s.get("type", "")) == "carry" and not carrying:
		return _point(s.get("source", s.get("target", [0, 0])))
	return _point(s.get("target", [0, 0]))


func _point(value) -> Vector3:
	if value is Array and value.size() >= 2:
		return Vector3(float(value[0]), 0.0, float(value[1]))
	return Vector3.ZERO


func objective() -> String:
	var s = step()
	if s.is_empty():
		return "Free roam: explore the district"
	var text = str(s["objective"])
	if s.has("bonus_seconds") and timer > 0.0:
		text += "   (bonus %ds)" % int(ceil(timer))
	return text


func tick(delta: float, player_pos: Vector3, car) -> void:
	var s = step()
	if s.is_empty():
		return
	if timer > 0.0:
		timer = maxf(0.0, timer - delta)
		updated.emit()
	if is_instance_valid(car) and car.health <= 0.0:
		fail("The vehicle is wrecked.")
		return
	match str(s["type"]):
		"carry":
			if is_instance_valid(car):
				return
			if Input.is_action_just_pressed("interact"):
				if not carrying and player_pos.distance_to(_point(s.get("source", [0, 0]))) <= float(s.get("pickup_radius", 3.0)):
					carrying = true
					carry_changed.emit(true)
					GameState.notice.emit("Heavy load picked up. Walk it to the marked drop-off.")
				elif carrying and _near(player_pos, float(s.get("drop_radius", 3.0))):
					carrying = false
					carry_changed.emit(false)
					Sfx.play("success")
					advance()
		"steal_air":
			if is_instance_valid(car) and car.spec.has("lift"):
				advance()
		"fly_to":
			if is_instance_valid(car) and car.spec.has("lift") and car.global_position.y > 6.0 and _near(car.global_position, float(s.get("radius", 30.0))):
				advance()
		"shoot", "fight", "rob_train":
			if targets_left == 0:
				advance()
		"escape":
			if stars == 0:
				advance()
		"enter_vehicle":
			var required_id = str(s.get("vehicle_id", ""))
			if is_instance_valid(car) and (required_id == "" or str(car.id) == required_id):
				advance()
		"drive_to":
			if is_instance_valid(car) and _near(car.global_position, float(s.get("radius", 7.0))) and absf(car.speed()) < 6.0:
				if s.has("bonus_money") and timer > 0.0:
					GameState.add_money(int(s["bonus_money"]))
					GameState.notice.emit("Quick delivery! Bonus K%d" % int(s["bonus_money"]))
				advance()
		"collect":
			if not is_instance_valid(car) and _near(player_pos, 1.6):
				Sfx.play("pickup")
				advance()


## Called when the player presses interact near a talk target.
func can_talk(player_pos: Vector3) -> bool:
	var s = step()
	return not s.is_empty() and str(s["type"]) == "talk" and _near(player_pos, 3.0)


func talk() -> void:
	var s = step()
	dialogue.emit(str(s["speaker"]), s["lines"])
	advance()


func advance() -> void:
	GameState.mission_step += 1
	if GameState.mission_step >= active["steps"].size():
		_complete()
	else:
		_enter_step()


func fail(reason: String) -> void:
	if carrying:
		carrying = false
		carry_changed.emit(false)
	# Rewind to the last checkpoint.
	var i = GameState.mission_step
	while i > 0 and not active["steps"][i].get("checkpoint", false):
		i -= 1
	GameState.mission_step = i
	# The game scene restores positions before the checkpoint autosaves.
	Sfx.play("fail")
	failed.emit(reason)
	_enter_step()


func _enter_step() -> void:
	if carrying:
		carrying = false
		carry_changed.emit(false)
	targets_left = -1
	stars = -1
	var s = step()
	timer = float(s.get("bonus_seconds", 0.0))
	updated.emit()
	if s.get("checkpoint", false):
		checkpoint.emit()


func _complete() -> void:
	var done = active
	var reward: Dictionary = done.get("reward", {})
	GameState.completed_missions.append(done["id"])
	GameState.add_money(int(reward.get("money", 0)))
	GameState.reputation += int(reward.get("reputation", 0))
	GameState.mission_id = str(done.get("next", ""))
	GameState.mission_step = 0
	active = {}
	timer = 0.0
	Sfx.play("success")
	updated.emit()
	completed.emit(str(done["title"]), int(reward.get("money", 0)))
	checkpoint.emit()
	if GameState.mission_id != "":
		start(GameState.mission_id)


func _near(pos: Vector3, radius: float) -> bool:
	var t = target()
	return Vector2(pos.x - t.x, pos.z - t.z).length() <= radius
