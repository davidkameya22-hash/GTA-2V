extends RefCounted
## Button codes. U D R L are the arrows; A and B are the two shoulder buttons.

const CODES = [
	["U U D D A B", "weapons", "All weapons and ammunition"],
	["A A U D", "health", "Full health and armour"],
	["U D L R A", "car", "Spawn a sports sedan"],
	["R R L U A", "tank", "Spawn a tank"],
	["U L D R U", "jet", "Spawn a fighter jet"],
	["D D L R B", "plane", "Spawn a light plane"],
	["A B U U D", "helicopter", "Spawn a helicopter"],
	["L R L R U", "wanted", "Raise the wanted level"],
	["D U D U B", "clear", "Clear the wanted level"],
]

const VEHICLES = {
	"car": {"name": "Sports sedan", "body": "sedan", "color": "ffb000", "max_speed": 34.0, "accel": 17.0, "turn": 2.3, "health": 120},
	"tank": {"name": "Tank", "body": "tank", "color": "56613a", "max_speed": 11.0, "accel": 6.0, "turn": 1.3, "health": 1000, "gun": "cannon", "view": 12.0},
	"jet": {"name": "Fighter jet", "body": "jet", "color": "8d949c", "max_speed": 55.0, "accel": 14.0, "turn": 1.5, "health": 200, "gun": "missile", "lift": 24.0, "view": 18.0},
	"helicopter": {"name": "Helicopter", "body": "helicopter", "color": "1f4e8c", "max_speed": 30.0, "accel": 9.0, "turn": 1.6, "health": 160, "lift": 0.0, "view": 14.0},
	"plane": {"name": "Light plane", "body": "plane", "color": "c4262e", "max_speed": 30.0, "accel": 8.0, "turn": 1.3, "health": 120, "lift": 15.0, "view": 14.0},
}


## Returns the id of the code that `entered` ends with, or "".
static func match_code(entered: Array) -> String:
	var typed = " " + " ".join(PackedStringArray(entered))
	for code in CODES:
		if typed.ends_with(" " + str(code[0])):
			return code[1]
	return ""
