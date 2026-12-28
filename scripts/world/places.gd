extends Node3D
## Buildings you can walk into: a burger joint, a night club and a store.

const Kit = preload("res://scripts/world/mesh_kit.gd")
const Model = preload("res://scripts/player/character_model.gd")
const Slot = preload("res://scripts/world/model_slot.gd")
const Pedestrian = preload("res://scripts/ai/pedestrian.gd")

const SIZE = Vector2(16, 12)
## id: [centre, +1 if the door faces -Z or -1 if it faces +Z, sign, wall colour, blip]
const PLACES = {
	"burger": [Vector3(118, 0, 22), 1.0, "HUNGRY LION BURGERS", "b8322a", "B"],
	"club": [Vector3(142, 0, 22), 1.0, "CLUB ZAMBEZI", "2a1840", "N"],
	"store": [Vector3(118, 0, -22), -1.0, "KWACHA CORNER STORE", "2f6a4a", "$"],
}

var counters: Dictionary = {}
var _lamps: Array = []
var _time: float = 0.0
var _club_dancers: Array = []
var _club_middle: Vector3 = Vector3.ZERO


## Footprints, so that the forest keeps clear.
static func rects() -> Array:
	var out = []
	for id in PLACES:
		var c: Vector3 = PLACES[id][0]
		out.append(Rect2(c.x - SIZE.x / 2.0, c.z - SIZE.y / 2.0, SIZE.x, SIZE.y))
	return out


func _ready() -> void:
	for id in PLACES:
		_build(id)
	Settings.changed.connect(_sync_club_dancers)


func _build(id: String) -> void:
	var data = PLACES[id]
	var root = Node3D.new()
	add_child(root)
	root.position = data[0]
	# Built with the door towards -Z, then turned if need be.
	root.rotation.y = 0.0 if data[1] > 0.0 else PI
	var wall = Color(str(data[3]))
	var half = SIZE / 2.0
	_wall(root, Vector3(SIZE.x, 4.2, 0.3), Vector3(0, 2.1, half.y), wall)
	for side in [-1.0, 1.0]:
		_wall(root, Vector3(0.3, 4.2, SIZE.y), Vector3(side * half.x, 2.1, 0), wall)
		_wall(root, Vector3(half.x - 1.8, 4.2, 0.3), Vector3(side * (half.x / 2.0 + 0.9), 2.1, -half.y), wall)
	_wall(root, Vector3(3.6, 1.2, 0.3), Vector3(0, 3.6, -half.y), wall)
	_wall(root, Vector3(SIZE.x + 0.6, 0.3, SIZE.y + 0.6), Vector3(0, 4.35, 0), wall.darkened(0.4))
	Kit.box(root, Vector3(SIZE.x, 0.05, SIZE.y), Vector3(0, 0.06, 0), Color("241a30") if id == "club" else Color("c9bfae"))
	Kit.label(root, str(data[2]), Vector3(0, 3.6, -half.y - 0.2), PI, 0.75, Color("fff3d0"))
	_wall(root, Vector3(7, 1.1, 0.9), Vector3(0, 0.55, 3.4), Color("6b4327"))
	var light = OmniLight3D.new()
	light.position = Vector3(0, 3.6, 0)
	light.omni_range = 11.0
	light.light_energy = 1.4
	light.light_color = Color("b06bff") if id == "club" else Color("fff0d0")
	root.add_child(light)
	var keeper = Model.new()
	root.add_child(keeper)
	var top = {"burger": "c4262e", "club": "17171a", "store": "1d6b3a"}
	keeper.build({"skin": "6b4029", "hair_color": "15100c", "hair": "cap", "glasses": "", "beard": false, "chain": false,
		"outfits": [{"name": "work", "top": top[id], "legs": "222222", "shoes": "111111", "stripe": ""}]})
	keeper.position = Vector3(0, 0, 4.6)
	counters[id] = root.transform * Vector3(0, 0, 2.2)
	match id:
		"burger":
			for x in [-5.0, 5.0]:
				for z in [-3.0, 0.0]:
					Kit.cylinder(root, 0.7, 0.7, 0.08, Vector3(x, 0.8, z), Color("e8e4d8"))
					Kit.cylinder(root, 0.08, 0.08, 0.8, Vector3(x, 0.4, z), Color("55555c"))
			Kit.label(root, "BURGER  K50", Vector3(0, 2.6, half.y - 0.2), PI, 0.6, Color("ffd36b"))
		"club":
			_wall(root, Vector3(3, 1.2, 1), Vector3(-5, 0.6, 4.8), Color("101018"))
			for x in 6:
				for z in 4:
					var tile = Color.from_hsv(fposmod((x * 5 + z * 3) / 12.0, 1.0), 0.8, 0.9)
					Kit.box(root, Vector3(1.4, 0.02, 1.4), Vector3(-3.75 + x * 1.5, 0.1, -3.5 + z * 1.5), tile).material_override = Kit.material(tile, 0.7)
			for i in 3:
				var spot = OmniLight3D.new()
				spot.omni_range = 7.0
				spot.light_energy = 2.0
				root.add_child(spot)
				_lamps.append(spot)
			_club_middle = root.transform * Vector3(0, 0, -1.5)
			_sync_club_dancers()
		"store":
			for x in [-5.5, 5.5]:
				for z in [-2.5, 1.0]:
					_wall(root, Vector3(1.0, 1.8, 2.6), Vector3(x, 0.9, z), Color("8a6a45"))
					for i in 8:
						Kit.box(root, Vector3(0.6, 0.3, 0.25), Vector3(x, 1.95, z - 1.0 + i * 0.29), Color.from_hsv(i / 8.0, 0.6, 0.85))


func _sync_club_dancers() -> void:
	if _club_middle == Vector3.ZERO:
		return
	var ratio = clampf(float(Settings.preset()["peds"]) / 26.0, 0.0, 1.0)
	var desired = clampi(roundi(6.0 * ratio), 2, 6)
	while _club_dancers.size() < desired:
		var i = _club_dancers.size()
		var dancer = Pedestrian.new()
		add_child(dancer)
		var a = i * TAU / 6.0
		var here = _club_middle + Vector3(cos(a), 0, sin(a)) * 2.6
		dancer.setup({"skin": "7a4a30", "hair_color": "15100c", "hair": "short", "glasses": "", "beard": false, "chain": false,
			"outfits": [{"name": "night", "top": "d46a9f", "legs": "17171a", "shoes": "111111", "stripe": ""}]}, 0, [here, _club_middle], 0)
		dancer.dancer = true
		_club_dancers.append(dancer)
	while _club_dancers.size() > desired:
		_club_dancers.pop_back().queue_free()


func _wall(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	Kit.box(parent, size, pos, color)
	var body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape = BoxShape3D.new()
	shape.size = size
	var col = CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	body.position = pos
	parent.add_child(body)


func _process(delta: float) -> void:
	_time += delta
	for i in _lamps.size():
		var lamp: OmniLight3D = _lamps[i]
		var a = _time * 1.6 + i * TAU / 3.0
		lamp.position = Vector3(cos(a) * 4.0, 3.4, -1.5 + sin(a) * 2.5)
		lamp.light_color = Color.from_hsv(fposmod(_time * 0.15 + i * 0.33, 1.0), 0.85, 1.0)
