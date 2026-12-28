extends Node3D
## Stalls, benches, parked bikes, trees and animals around the district. Anything
## whose model is absent is simply left out.

const Slot = preload("res://scripts/world/model_slot.gd")
const Animal = preload("res://scripts/world/animal.gd")

# slot, position, degrees of yaw, axis (0 x, 1 y, 2 z), size in metres, solid
const PROPS = [
	["food_kiosk", Vector3(-64, 0, 36), 0.0, 1, 2.8, true],
	["food_kiosk", Vector3(-12, 0, 36), -90.0, 1, 2.8, true],
	["news_kiosk", Vector3(-11, 0, -24), -90.0, 1, 2.6, true],
	["news_kiosk", Vector3(11, 0, 24), 90.0, 1, 2.6, true],
	["bench", Vector3(-38, 0, 33), 180.0, 0, 1.9, true],
	["bench", Vector3(-26, 0, 33), 180.0, 0, 1.9, true],
	["bench", Vector3(34, 0, -14), 0.0, 0, 1.9, true],
	["bench", Vector3(46, 0, -14), 0.0, 0, 1.9, true],
	["wheelbarrow", Vector3(-50, 0, 37), 40.0, 2, 1.4, false],
	["wheelbarrow", Vector3(30, 0, 38), -70.0, 2, 1.4, false],
	["bicycle", Vector3(-55, 0, 36), 70.0, 2, 1.8, false],
	["bicycle_city", Vector3(-24, 0, 36), 110.0, 2, 1.8, false],
	["bicycle", Vector3(12, 0, -31), 20.0, 2, 1.8, false],
	["motorbike_taxi", Vector3(-16, 0, 14), 90.0, 2, 2.0, true],
	["motorbike_taxi", Vector3(-19, 0, 14), 80.0, 2, 2.0, true],
	["acacia", Vector3(68, 0, 62), 0.0, 1, 7.0, true],
	["acacia", Vector3(-70, 0, 55), 0.0, 1, 7.0, true],
	["mango", Vector3(24, 0, 68), 0.0, 1, 6.0, true],
	["police_motorcycle", Vector3(14, 0, -34), 40.0, 2, 2.0, true],
	["mountain_bike", Vector3(-9, 0, 44), 95.0, 2, 1.8, false],
	["road_bike", Vector3(30, 0, -11), 10.0, 2, 1.8, false],
	["dirt_bike", Vector3(-48, 0, 33), 130.0, 2, 2.0, false],
	["oak", Vector3(-120, 0, -40), 0.0, 1, 8.0, true],
	["oak", Vector3(124, 0, 42), 0.0, 1, 8.0, true],
	["bush", Vector3(-95, 0, 40), 0.0, 1, 1.4, false],
	["bush", Vector3(95, 0, -38), 0.0, 1, 1.4, false],
	["boulder", Vector3(-190, 0, 60), 0.0, 1, 3.5, true],
	["boulder", Vector3(200, 0, -70), 0.0, 1, 4.5, true],
	["shophouse", Vector3(-132, 0, 44), 90.0, 0, 18.0, false],
	["village_house", Vector3(-135, 0, -50), 90.0, 0, 9.0, false],
	["village_house", Vector3(-112, 0, -130), 0.0, 0, 9.0, false],
	["house_a", Vector3(132, 0, -44), -90.0, 0, 11.0, false],
	["house_a", Vector3(112, 0, 132), 180.0, 0, 11.0, false],
	["tower_flats", Vector3(134, 0, 46), -90.0, 1, 22.0, false],
	["police_station", Vector3(108, 0, -130), 0.0, 0, 16.0, false],
	["barber", Vector3(-134, 0, 132), 90.0, 0, 9.0, false],
]

# kind, position. Chickens and goats around the market and compounds, a dog at the garage.
const ANIMALS = [
	["dog", Vector3(26, 0, 30)], ["dog", Vector3(52, 0, 62)],
	["goat_brown", Vector3(-66, 0, 62)], ["goat_white", Vector3(-63, 0, 66)], ["goat_brown", Vector3(64, 0, 60)],
	["cow", Vector3(-66, 0, 70)],
	["chicken", Vector3(-48, 0, 66)], ["chicken", Vector3(-46.5, 0, 67)], ["rooster", Vector3(-45, 0, 65.5)],
	["chicken", Vector3(48, 0, 22)], ["chicken", Vector3(49.5, 0, 23.5)],
]


func _ready() -> void:
	for item in PROPS:
		var slot: String = item[0]
		if not Slot.exists("props", slot):
			continue
		var holder = Node3D.new()
		holder.position = item[1]
		holder.rotation.y = deg_to_rad(item[2])
		add_child(holder)
		Slot.fit(holder, Slot.create("props", slot), slot, item[3], item[4])
		if item[5]:
			_block(holder, Vector3(0.8, 1.6, 0.8))
		elif item[4] >= 9.0:
			# Buildings are solid across their footprint.
			_block(holder, Vector3(item[4] * 0.7, 8.0, item[4] * 0.5))
	var dice = RandomNumberGenerator.new()
	dice.seed = 11
	for entry in ANIMALS:
		var animal = Animal.new()
		if animal.setup(entry[0]):
			animal.position = entry[1]
			animal.rotation.y = dice.randf() * TAU
			add_child(animal)
			_block(animal, Vector3(0.4, 0.8, 0.6))
		else:
			animal.free()


func _block(parent: Node3D, size: Vector3) -> void:
	var body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape = BoxShape3D.new()
	shape.size = size
	var col = CollisionShape3D.new()
	col.shape = shape
	col.position.y = size.y / 2.0
	body.add_child(col)
	parent.add_child(body)
