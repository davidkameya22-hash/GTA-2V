extends Node
## Everything about the player's progress. SaveManager serialises this.

signal money_changed
signal notice(text: String)

var character_id: String = "kondwani"
var outfit: int = 0
var money: int = 250
var reputation: int = 0
var time_of_day: float = 16.5
var completed_missions: Array = []
var mission_id: String = "homecoming"
var mission_step: int = 0
var trust: Dictionary = {"mutale": 0, "temba": 0, "lubinda": 0}
var decisions: Dictionary = {}
var owned_vehicles: Array = ["sedan"]
var properties: Array = []
var player_position: Array = []
var vehicles: Dictionary = {}
## True when the game scene should restore from this state (Continue).
var loading: bool = false


func new_game(character: String, outfit_index: int) -> void:
	character_id = character
	outfit = outfit_index
	money = 250
	reputation = 0
	time_of_day = 16.5
	completed_missions = []
	mission_id = "homecoming"
	mission_step = 0
	trust = {"mutale": 0, "temba": 0, "lubinda": 0}
	decisions = {}
	owned_vehicles = ["sedan"]
	properties = []
	player_position = []
	vehicles = {}
	loading = false


func add_money(amount: int) -> void:
	money = maxi(0, money + amount)
	money_changed.emit()


func to_dict() -> Dictionary:
	return {
		"character_id": character_id, "outfit": outfit, "money": money,
		"reputation": reputation, "time_of_day": time_of_day,
		"completed_missions": completed_missions, "mission_id": mission_id,
		"mission_step": mission_step, "trust": trust, "decisions": decisions,
		"owned_vehicles": owned_vehicles, "properties": properties,
		"player_position": player_position, "vehicles": vehicles,
	}


func from_dict(d: Dictionary) -> void:
	new_game(str(d.get("character_id", "kondwani")), int(d.get("outfit", 0)))
	money = int(d.get("money", money))
	reputation = int(d.get("reputation", 0))
	time_of_day = fposmod(float(d.get("time_of_day", 16.5)), 24.0)
	completed_missions = _as_array(d.get("completed_missions"))
	mission_id = str(d.get("mission_id", ""))
	mission_step = int(d.get("mission_step", 0))
	var t = d.get("trust")
	if t is Dictionary:
		for k in trust:
			trust[k] = int(t.get(k, 0))
	if d.get("decisions") is Dictionary:
		decisions = d["decisions"]
	owned_vehicles = _as_array(d.get("owned_vehicles"))
	properties = _as_array(d.get("properties"))
	player_position = _as_array(d.get("player_position"))
	if d.get("vehicles") is Dictionary:
		vehicles = d["vehicles"]
	loading = true


func _as_array(v) -> Array:
	return v if v is Array else []
