extends Node3D
## Circling birds, the police helicopter and the hum of the city.

const Kit = preload("res://scripts/world/mesh_kit.gd")
const Effects = preload("res://scripts/combat/effects.gd")
const CarModel = preload("res://scripts/vehicles/car_model.gd")
const Slot = preload("res://scripts/world/model_slot.gd")

var _birds: Array = []
var _time: float = 0.0
var _beacons: Array = []
var _heli: Node3D
var _rotor: Node3D
var _beam: MeshInstance3D
var _flash: int = -1
## Set during a high wanted level so the helicopter hunts the player.
var chasing: bool = false
var quarry = Vector3.ZERO
var heli_health: float = 160.0
var _down: float = 0.0


func _ready() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 42
	for i in 7:
		var bird = Node3D.new()
		add_child(bird)
		var wings: Array = []
		for side in [-1.0, 1.0]:
			var shoulder = Node3D.new()
			bird.add_child(shoulder)
			Kit.box(shoulder, Vector3(0.9, 0.05, 0.28), Vector3(side * 0.45, 0, 0), Color("1c1c22"))
			wings.append(shoulder)
		_birds.append({"node": bird, "wings": wings, "offset": i * 0.9, "radius": 24.0 + i * 3.0})
	_heli = Node3D.new()
	add_child(_heli)
	var downloaded = Slot.exists("vehicles", "helicopter")
	if downloaded:
		Slot.fit(_heli, Slot.create("vehicles", "helicopter"), "helicopter", 2, 9.0)
	if not downloaded:
		CarModel.build(_heli, "helicopter", Color("1d6b3a"))["rotor"].visible = false
	_heli.position = Vector3(55, 40, 0)
	_rotor = Node3D.new()
	_rotor.position.y = 3.3
	_heli.add_child(_rotor)
	for i in 2:
		var blade = Kit.box(_rotor, Vector3(9.0, 0.06, 0.3), Vector3.ZERO, Color("2a2a30"))
		blade.rotation.y = i * PI / 2
	_beam = Kit.cylinder(_heli, 0.3, 5.0, 36.0, Vector3(0, -19, 0), Color(0.85, 0.9, 1.0, 0.07))
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hum = AudioStreamPlayer.new()
	hum.stream = Sfx.streams["ambience"]
	hum.bus = "SFX"
	hum.volume_db = -14.0
	add_child(hum)
	hum.play()


## A parked police pickup with flashing lights.
func add_police(pos: Vector3, yaw: float) -> void:
	var body = StaticBody3D.new()
	body.collision_layer = 1
	body.position = pos
	body.rotation.y = yaw
	add_child(body)
	var parts = CarModel.build(body, "police" if Slot.exists("vehicles", "police") else "pickup", Color("f4f4ef"))
	Kit.box(parts["shell"], Vector3(2.03, 0.22, 5.03), Vector3(0, 0.88, 0), Color("1d6b3a"))
	for side in [-1.0, 1.0]:
		var lamp = Kit.box(parts["shell"], Vector3(0.5, 0.18, 0.3), Vector3(side * 0.4, 2.0, -0.5), Color("333333"))
		_beacons.append(lamp)
		var text = Kit.label(parts["shell"], "POLICE", Vector3(side * 1.03, 0.82, -0.5), side * PI / 2, 0.32, Color("10315c"))
		text.outline_size = 4
	var shape = BoxShape3D.new()
	shape.size = Vector3(2.0, 1.4, 5.0)
	var col = CollisionShape3D.new()
	col.shape = shape
	col.position.y = 0.7
	body.add_child(col)


func _process(delta: float) -> void:
	_time += delta
	var on = Settings.layer("effects")
	_heli.visible = on
	var h = _time * 0.16
	var goal = Vector3(cos(h) * 55.0, 40.0, sin(h) * 55.0)
	if chasing:
		goal = quarry + Vector3(cos(h * 4.0) * 9.0, 24.0, sin(h * 4.0) * 9.0)
		_heli.visible = true
	if _down > 0.0:
		# Shot down: it spins to the ground, burns, then another takes off.
		_down -= delta
		_heli.visible = true
		_beam.visible = false
		if _heli.position.y > 0.5:
			_heli.position.y -= delta * 14.0
			_heli.rotation.y += delta * 6.0
			if _heli.position.y <= 0.5:
				Effects.explosion(self, _heli.position + Vector3(0, 1, 0), 7.0)
				Effects.fire(self, _heli.position, 14.0)
				Sfx.play("crash")
		if _down <= 0.0:
			heli_health = 160.0
			_heli.position = Vector3(300, 45, 300)
		return
	_heli.position = _heli.position.move_toward(goal, delta * 24.0)
	_heli.rotation.y = -h * (4.0 if chasing else 1.0) + PI
	_rotor.rotation.y += delta * 22.0
	_beam.visible = chasing or GameState.time_of_day < 6.2 or GameState.time_of_day > 18.2
	var flash = int(_time * 4.0) % 2
	if flash != _flash:
		_flash = flash
		for i in _beacons.size():
			var lit = i % 2 == flash
			var tint = Color("2f6bff") if i % 2 == 0 else Color("ff2b2b")
			_beacons[i].material_override = Kit.material(tint if lit else tint.darkened(0.6), 2.5 if lit else 0.0)
	for bird in _birds:
		bird["node"].visible = on
	for b in _birds:
		var a = _time * 0.22 + b["offset"]
		var bird: Node3D = b["node"]
		bird.position = Vector3(cos(a) * b["radius"] - 20.0, 34.0 + sin(a * 2.3) * 3.0, sin(a) * b["radius"] - 20.0)
		bird.rotation.y = -a + PI
		var flap = sin(_time * 7.0 + b["offset"] * 3.0) * 0.55
		b["wings"][0].rotation.z = -flap
		b["wings"][1].rotation.z = flap


## Far away when there is nothing in the sky to hit.
func heli_position() -> Vector3:
	return _heli.position if _down <= 0.0 and _heli.visible else Vector3(0, -1000, 0)


func shot(amount: float) -> void:
	if _down > 0.0:
		return
	heli_health -= amount
	if heli_health <= 0.0:
		_down = 40.0
		Effects.explosion(self, _heli.position, 6.0)
		Sfx.play("crash")
