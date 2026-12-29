extends Node3D
## Street jobs: carrying loads, clearing out troublemakers and bicycle deliveries.

const Kit = preload("res://scripts/world/mesh_kit.gd")
const Model = preload("res://scripts/player/character_model.gd")

## id: [giver position, giver name, offer]
const JOBS = {
	"porter": [Vector3(-20, 0, 40), "Ba Joseph (porter boss)", "Carry 5 sacks of mealie meal to the lorry (K80 each)"],
	"junkies": [Vector3(44, 0, 74), "Bana Mwansa", "Chase the troublemakers out of the compound (K700)"],
	"delivery": [Vector3(-12, 0, 72), "Mama Tembo (vegetables)", "Deliver vegetables by bicycle (K500)"],
}
const LORRY = Vector3(-38, 0, 12)
const THUG_SPOT = Vector3(44, 0, 98)
const DROPS = [Vector3(-44, 0, 11), Vector3(11, 0, 40), Vector3(44, 0, -11), Vector3(-11, 0, -40)]

var active: String = ""
var goal = Vector3.ZERO
var thugs: Array = []
var carrying: bool = false
var done: int = 0
var time_left: float = 0.0
var _sack: Node3D


func _ready() -> void:
	for id in JOBS:
		var giver = Model.new()
		add_child(giver)
		giver.build({"skin": "6b4029", "hair_color": "15100c", "hair": "cap", "glasses": "", "beard": id == "porter", "chain": false,
			"outfits": [{"name": "work", "top": "e78a1f", "legs": "3b4a63", "shoes": "222222", "stripe": ""}]})
		giver.position = JOBS[id][0]
		var tag = Kit.label(giver, str(JOBS[id][1]), Vector3(0, 2.25, 0), 0.0, 0.25, Color("9dffa0"))
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	for i in 7:
		var sack = Kit.box(self, Vector3(0.7, 0.3, 0.5), JOBS["porter"][0] + Vector3(1.6 + (i % 2) * 0.6, 0.18 + (i / 3) * 0.3, -1.0 + (i % 3) * 0.55), Color("d9cfae"))
		sack.rotation.y = i * 0.4


## The job offered where the player stands, or "".
func offer_at(at: Vector3) -> String:
	if active != "":
		return ""
	for id in JOBS:
		if JOBS[id][0].distance_to(at) < 2.8:
			return id
	return ""


func start(id: String) -> String:
	stop()
	active = id
	done = 0
	if id == "porter":
		goal = JOBS[id][0] + Vector3(1.8, 0, -0.5)
		return "Pick up a sack from the pile."
	if id == "delivery":
		goal = DROPS[0]
		time_left = 100.0
		return "Take a bicycle to each address before time runs out."
	goal = THUG_SPOT
	for i in 4:
		var m = Model.new()
		add_child(m)
		m.build({"skin": "5a3522", "hair_color": "15100c", "hair": "short", "glasses": "", "beard": true, "chain": false,
			"outfits": [{"name": "rough", "top": ["5a5148", "3f4a3a", "54333a", "444a55"][i], "legs": "2a2622", "shoes": "111111", "stripe": ""}]})
		m.position = THUG_SPOT + Vector3(cos(i * 1.6) * 2.5, 0, sin(i * 1.6) * 2.5)
		thugs.append({"model": m, "health": 3, "wait": 1.0, "thug": true})
	return "Four troublemakers by the water tap. Sort them out."


func stop() -> void:
	active = ""
	_drop_sack()
	for t in thugs:
		t["model"].queue_free()
	thugs.clear()


func _drop_sack() -> void:
	carrying = false
	if _sack:
		_sack.queue_free()
		_sack = null


## Returns a message to show, or "". `game` supplies the player and takes the hits.
func tick(delta: float, game) -> String:
	if active == "":
		return ""
	var player = game.player
	var at: Vector3 = game.car.global_position if game.car != null else player.global_position
	match active:
		"porter":
			if not carrying:
				if game.car == null and at.distance_to(goal) < 2.0:
					carrying = true
					goal = LORRY
					_sack = Node3D.new()
					player.model.add_child(_sack)
					Kit.box(_sack, Vector3(0.62, 0.34, 0.44), Vector3(0, 1.62, 0.2), Color("d9cfae"))
					Sfx.play("step", 4.0)
					return "Heavy! Walk it to the lorry."
			elif game.car != null:
				_drop_sack()
				goal = JOBS["porter"][0] + Vector3(1.8, 0, -0.5)
				return "You cannot drive with a sack on your back."
			elif at.distance_to(goal) < 2.2:
				_drop_sack()
				done += 1
				GameState.add_money(80)
				Sfx.play("pickup")
				if done >= 5:
					stop()
					GameState.add_money(100)
					return "All loaded. Bonus K100."
				goal = JOBS["porter"][0] + Vector3(1.8, 0, -0.5)
				return "Sack %d of 5. K80." % done
		"delivery":
			time_left -= delta
			if time_left <= 0.0:
				stop()
				return "Too late, the vegetables wilted."
			if game.car != null and str(game.car.spec["body"]) == "bicycle" and at.distance_to(goal) < 4.0:
				done += 1
				Sfx.play("pickup")
				if done >= DROPS.size():
					stop()
					GameState.add_money(500)
					return "All delivered: K500."
				goal = DROPS[done]
				return "Delivered. Next address."
		"junkies":
			var standing = 0
			for t in thugs:
				if t["health"] <= 0:
					continue
				standing += 1
				var m = t["model"]
				var rel: Vector3 = at - m.global_position
				rel.y = 0
				var d = rel.length()
				if d > 28.0:
					m.animate(delta, 0.0)
					continue
				m.rotation.y = atan2(-rel.x, -rel.z)
				if d > 1.3:
					m.position += rel / d * 3.0 * delta
					m.animate(delta, 3.0)
				else:
					m.animate(delta, 0.0)
					t["wait"] -= delta
					if t["wait"] <= 0.0:
						t["wait"] = randf_range(0.9, 1.5)
						m.gesture("punch", 0.35)
						game._take_fire(5.0)
			if standing == 0:
				active = ""
				GameState.add_money(700)
				Sfx.play("success")
				return "The compound is quiet again: K700."
	return ""


func label() -> String:
	match active:
		"porter":
			return "Porter: %d/5 sacks%s" % [done, "  (carry to the lorry)" if carrying else "  (collect a sack)"]
		"delivery":
			return "Deliveries: %d/%d   %ds" % [done, DROPS.size(), int(ceil(time_left))]
		"junkies":
			return "Beat the troublemakers"
	return ""
