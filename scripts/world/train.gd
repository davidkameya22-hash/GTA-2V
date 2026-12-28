extends Node3D
## A goods train on the western line. It stops at the halt, where it can be robbed.

const Kit = preload("res://scripts/world/mesh_kit.gd")
const Slot = preload("res://scripts/world/model_slot.gd")

const LINE = -205.0
const END = 232.0
const SPEED = 14.0
const WAIT = 30.0
const HALT = 20.0
const SPACING = 11.0

var cars: Array = []
## Distance travelled by the locomotive, northwards being negative Z.
var front: float = 60.0
var waiting: float = 0.0
var looted: Array = []
var _served: bool = false


func _ready() -> void:
	var x = -END
	while x < END:
		Kit.box(self, Vector3(2.8, 0.12, 0.35), Vector3(LINE, 0.1, x), Color("4a3524"))
		x += 1.6
	for side in [-0.75, 0.75]:
		Kit.box(self, Vector3(0.12, 0.16, END * 2.0), Vector3(LINE + side, 0.2, 0), Color("80848c"))
	Kit.box(self, Vector3(4, 0.5, 40), Vector3(LINE + 4.2, 0.25, HALT), Color("8a8478"))
	Kit.label(self, "KAFUE ROAD HALT", Vector3(LINE + 6.0, 3.2, HALT), PI / 2, 1.0, Color("fff3d0"))
	for i in 5:
		_car(i)
	_place()


func _car(i: int) -> void:
	var body = AnimatableBody3D.new()
	body.collision_layer = 1
	body.sync_to_physics = false
	add_child(body)
	var slot = "locomotive" if i == 0 else "wagon"
	if Slot.exists("vehicles", slot):
		Slot.fit(body, Slot.create("vehicles", slot), slot, 2, 10.0)
	elif i == 0:
		Kit.box(body, Vector3(2.8, 0.5, 10.0), Vector3(0, 1.0, 0), Color("17171a"))
		Kit.box(body, Vector3(2.4, 2.0, 6.4), Vector3(0, 2.2, 1.4), Color("1f4e8c"))
		Kit.box(body, Vector3(2.8, 2.8, 2.6), Vector3(0, 2.6, -3.4), Color("e7b416"))
		Kit.box(body, Vector3(2.85, 0.8, 2.0), Vector3(0, 3.2, -3.4), Color("16222e"))
	else:
		var paint = [Color("8d3f2f"), Color("3f6b4a"), Color("7a6a50"), Color("8d3f2f")][i - 1]
		Kit.box(body, Vector3(2.8, 0.4, 10.0), Vector3(0, 1.0, 0), Color("26262a"))
		Kit.box(body, Vector3(2.7, 2.4, 9.4), Vector3(0, 2.4, 0), paint)
		for k in range(-4, 5):
			Kit.box(body, Vector3(2.76, 2.4, 0.12), Vector3(0, 2.4, k * 1.1), paint.darkened(0.3))
	for z in [-3.6, -2.4, 2.4, 3.6]:
		for side in [-0.85, 0.85]:
			var wheel = Kit.cylinder(body, 0.45, 0.45, 0.18, Vector3(side, 0.65, z), Color("17171a"))
			wheel.rotation.z = PI / 2
	var shape = BoxShape3D.new()
	shape.size = Vector3(2.8, 3.4, 10.0)
	var col = CollisionShape3D.new()
	col.shape = shape
	col.position.y = 2.1
	body.add_child(col)
	cars.append(body)


func _physics_process(delta: float) -> void:
	if waiting > 0.0:
		waiting -= delta
		return
	front += SPEED * delta
	# Stop with the wagons alongside the platform.
	var stop = END - HALT + SPACING * 2.0
	if not _served and front >= stop:
		front = stop
		waiting = WAIT
		_served = true
	if front - SPACING * 4.0 > END * 2.0:
		front = 0.0
		_served = false
		looted.clear()
	_place()


func _place() -> void:
	for i in cars.size():
		var z = END - (front - i * SPACING)
		cars[i].position = Vector3(LINE, 0, z)
		cars[i].visible = absf(z) < END


## The wagon within reach of `at` that can be robbed now, or -1.
func wagon_at(at: Vector3) -> int:
	if waiting <= 0.0:
		return -1
	for i in range(1, cars.size()):
		if not looted.has(i) and absf(at.x - LINE) < 5.0 and absf(at.z - cars[i].position.z) < 5.0:
			return i
	return -1
