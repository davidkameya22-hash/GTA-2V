extends Node3D
## The spray shop that loses the police, and the gun shop.

const Kit = preload("res://scripts/world/mesh_kit.gd")

## A drive-in bay that opens west onto the road.
const SPRAY = Vector3(-68.5, 0, -116)
const SPRAY_COST = 200
const GUN_COUNTER = Vector3(92.4, 0, 117.5)
const ARMOR_COUNTER = Vector3(92.4, 0, 122.5)
## [weapon, price], offered in this order.
const STOCK = [["smg", 1500], ["shotgun", 2500], ["rifle", 4500]]


func _ready() -> void:
	var yellow = Color("e8b023")
	for wall in [[Vector3(0.4, 4, 9), Vector3(4.3, 2, 0)], [Vector3(8.6, 4, 0.4), Vector3(0, 2, -4.3)], [Vector3(8.6, 4, 0.4), Vector3(0, 2, 4.3)]]:
		_block(wall[0], SPRAY + wall[1], yellow)
	Kit.box(self, Vector3(9.0, 0.3, 9.2), SPRAY + Vector3(0, 4.15, 0), Color("8d3f2f"))
	Kit.box(self, Vector3(8.4, 0.05, 8.2), SPRAY + Vector3(0, 0.03, 0), Color("4a4a52"))
	Kit.box(self, Vector3(0.2, 1.1, 8.6), SPRAY + Vector3(-4.4, 4.7, 0), Color("10315c"))
	Kit.label(self, "PAY N SPRAY  K%d" % SPRAY_COST, SPRAY + Vector3(-4.55, 4.7, 0), -PI / 2, 0.75, Color.WHITE)

	_block(Vector3(6, 4.2, 10), Vector3(96.4, 2.1, 120), Color("5d6b47"))
	Kit.box(self, Vector3(6.6, 0.35, 10.6), Vector3(96.4, 4.4, 120), Color("2c2c30"))
	Kit.box(self, Vector3(0.2, 1.2, 9.0), Vector3(93.3, 3.5, 120), Color("1a1a1e"))
	Kit.label(self, "KWACHA ARMS", Vector3(93.18, 3.5, 120), -PI / 2, 0.85, Color("ffb347"))
	for entry in [[GUN_COUNTER, "GUNS"], [ARMOR_COUNTER, "ARMOUR"]]:
		Kit.box(self, Vector3(0.1, 2.3, 1.4), Vector3(93.38, 1.15, entry[0].z), Color("3a2a1e"))
		Kit.label(self, entry[1], Vector3(93.3, 2.55, entry[0].z), -PI / 2, 0.35, Color.WHITE)


func _block(size: Vector3, at: Vector3, color: Color) -> void:
	Kit.box(self, size, at, color)
	var body = StaticBody3D.new()
	var shape = CollisionShape3D.new()
	var box = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	add_child(body)
