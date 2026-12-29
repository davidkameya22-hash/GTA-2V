extends Node3D
## Gang territory: beat three waves to own a neighbourhood and collect from it.

const Kit = preload("res://scripts/world/mesh_kit.gd")
const Model = preload("res://scripts/player/character_model.gd")

const TURFS = {
	"Matero": Vector3(-90, 0, 250),
	"Kalingalinga": Vector3(90, 0, 250),
	"Chawama": Vector3(215, 0, 290),
	"Kabulonga": Vector3(175, 0, 92),
	"Chelston": Vector3(175, 0, -92),
}
const WAVES = 3
const INCOME = 150
const INCOME_EVERY = 300.0

var active: String = ""
var goal = Vector3.ZERO
var wave: int = 0
var gang: Array = []
var _flags: Dictionary = {}
var _income: float = INCOME_EVERY
var _cleanup: float = 0.0


func _ready() -> void:
	for id in TURFS:
		var at: Vector3 = TURFS[id]
		Kit.box(self, Vector3(0.14, 4.0, 0.14), at + Vector3(0, 2.0, 0), Color("55555c"))
		var flag = Kit.box(self, Vector3(1.3, 0.8, 0.05), at + Vector3(0.72, 3.55, 0), Color.WHITE)
		var tag = Kit.label(self, "%s turf" % id, at + Vector3(0, 4.5, 0), 0.0, 0.4, Color.WHITE)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_flags[id] = flag
	refresh()


static func owns(id: String) -> bool:
	return GameState.properties.has("turf_" + id)


func refresh() -> void:
	for id in _flags:
		_flags[id].material_override = Kit.material(Color("22a552") if owns(id) else Color("8a2fb0"))


## The unclaimed territory whose flag the player is standing by, or "".
func offer_at(at: Vector3) -> String:
	if active != "":
		return ""
	for id in TURFS:
		if not owns(id) and TURFS[id].distance_to(at) < 3.5:
			return id
	return ""


func start(id: String) -> void:
	stop()
	active = id
	wave = 0
	goal = TURFS[id]
	_next_wave()


func stop() -> void:
	active = ""
	_clear()


func _clear() -> void:
	for g in gang:
		g["model"].queue_free()
	gang.clear()


func _next_wave() -> void:
	wave += 1
	_clear()
	for i in wave + 2:
		var m = Model.new()
		add_child(m)
		m.build({"skin": "5a3522", "hair_color": "15100c", "hair": "short", "glasses": "", "beard": i % 2 == 0, "chain": true,
			"outfits": [{"name": "crew", "top": "6b2a8a", "legs": "1d1d24", "shoes": "111111", "stripe": ""}]}, 0)
		var a = i * TAU / (wave + 2) + wave
		m.position = TURFS[active] + Vector3(cos(a), 0, sin(a)) * 13.0
		m.show_gun(true)
		var tag = Kit.label(m, "%s crew" % active, Vector3(0, 2.25, 0), 0.0, 0.28, Color("e08bff"))
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		gang.append({"model": m, "health": 3, "wait": 1.5 + i * 0.3, "thug": true})


## Returns a message to show, or "".
func tick(delta: float, game) -> String:
	if _cleanup > 0.0:
		_cleanup -= delta
		if _cleanup <= 0.0 and active == "":
			_clear()
	_income -= delta
	if _income <= 0.0:
		_income = INCOME_EVERY
		var held = TURFS.keys().filter(func(id): return owns(id)).size()
		if held > 0 and active == "":
			GameState.add_money(held * INCOME)
			return "Turf money: K%d" % (held * INCOME)
	if active == "":
		return ""
	if game.player.global_position.distance_to(TURFS[active]) > 70.0:
		var lost = active
		stop()
		return "You left %s. The crew keeps it." % lost
	if gang.all(func(g): return g["health"] <= 0):
		if wave < WAVES:
			_next_wave()
			return "Wave %d of %d" % [wave, WAVES]
		var won = active
		GameState.properties.append("turf_" + won)
		GameState.add_money(1500)
		GameState.reputation += 100
		active = ""
		_cleanup = 25.0
		refresh()
		Sfx.play("success")
		return "%s is yours. K1500, and K%d every five minutes." % [won, INCOME]
	return ""


func label() -> String:
	return "Turf war: %s, wave %d of %d" % [active, wave, WAVES]
