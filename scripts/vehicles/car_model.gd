extends RefCounted
## Lofted car bodies with metallic paint, facing -Z. Returns the moving parts.

const Kit = preload("res://scripts/world/mesh_kit.gd")
const Slot = preload("res://scripts/world/model_slot.gd")
const Heavy = preload("res://scripts/vehicles/heavy_models.gd")

## Real lengths of bodies that come from assets/models/vehicles/.
const LENGTHS = {"bus": 9.0, "hatchback": 4.0, "saloon": 4.5, "suv": 4.5, "motorbike": 2.0, "cyclist": 1.8, "police": 5.0, "tank": 7.0, "jet": 12.0, "plane": 8.0,
	"helicopter": 9.0, "sports": 4.6, "muscle": 4.8, "taxi": 4.5, "truck": 6.0, "ambulance": 5.4, "police_car": 4.8, "army_truck": 6.5}

## Stations along the car: [z, bottom, top, half width at bottom, half width at top].
const SHAPES = {
	"sedan": {"length": 4.6,
		"body": [[-2.3, 0.48, 0.74, 0.78, 0.68], [-2.08, 0.34, 0.9, 0.96, 0.84], [-1.0, 0.34, 1.03, 1.0, 0.9], [1.4, 0.34, 1.06, 1.0, 0.9], [2.1, 0.38, 1.04, 0.97, 0.87], [2.3, 0.52, 0.86, 0.82, 0.74]],
		"glass": [[-1.05, 0.98, 1.05, 0.86, 0.82], [-0.3, 0.98, 1.54, 0.87, 0.68], [0.85, 0.98, 1.56, 0.87, 0.68], [1.6, 0.98, 1.09, 0.86, 0.8]],
		"roof": [[-0.4, 1.5, 1.59, 0.69, 0.62], [0.1, 1.52, 1.65, 0.71, 0.63], [0.95, 1.5, 1.61, 0.69, 0.62]]},
	"pickup": {"length": 5.0,
		"body": [[-2.5, 0.55, 0.95, 0.85, 0.76], [-2.3, 0.42, 1.1, 1.0, 0.9], [-1.2, 0.42, 1.18, 1.02, 0.95], [2.3, 0.42, 1.18, 1.02, 0.96], [2.5, 0.5, 1.12, 0.96, 0.92]],
		"glass": [[-1.35, 1.14, 1.2, 0.9, 0.86], [-0.8, 1.14, 1.86, 0.91, 0.76], [0.35, 1.14, 1.86, 0.91, 0.76], [0.55, 1.14, 1.7, 0.9, 0.78]],
		"roof": [[-0.9, 1.82, 1.9, 0.77, 0.7], [-0.3, 1.84, 1.96, 0.79, 0.72], [0.45, 1.8, 1.9, 0.77, 0.7]]},
	"minibus": {"length": 4.8,
		"body": [[-2.4, 0.5, 1.15, 0.9, 0.82], [-2.2, 0.36, 1.35, 1.04, 0.99], [2.25, 0.36, 1.35, 1.05, 1.0], [2.4, 0.5, 1.3, 0.98, 0.93]],
		"glass": [[-2.25, 1.3, 1.36, 1.0, 0.96], [-1.75, 1.3, 2.1, 1.0, 0.9], [2.2, 1.3, 2.1, 1.0, 0.9], [2.35, 1.3, 1.9, 0.96, 0.88]],
		"roof": [[-1.85, 2.06, 2.18, 0.93, 0.84], [-1.2, 2.08, 2.32, 0.95, 0.85], [2.25, 2.06, 2.26, 0.94, 0.84]]},
}


static func build(parent: Node3D, body: String, color: Color) -> Dictionary:
	var shape: Dictionary = SHAPES.get(body, SHAPES["sedan"])
	var length: float = float(LENGTHS.get(body, shape["length"]))
	var half = length / 2.0
	if Slot.exists("vehicles", body):
		var model = Slot.create("vehicles", body)
		if model.has_node("WheelFrontL"):
			return _from_parts(parent, model, color, length)
		if body == "motorbike":
			# The one-piece download has no separate wheel nodes. Use the articulated
			# built-in commuter bike so steering and wheel spin remain animated.
			model.free()
			return _motorbike(parent, color, length)
		# A one-piece model keeps its own paint; its wheels do not turn.
		var holder = Node3D.new()
		parent.add_child(holder)
		Slot.fit(holder, model, body, 2, length)
		return {"shell": holder, "wheels": [], "steering": [], "heads": [], "tails": [],
			"paint": [], "length": length}
	if body in ["tank", "jet", "plane", "helicopter"]:
		return Heavy.build(parent, body, color)
	if body == "motorbike":
		return _motorbike(parent, color, length)
	var glass = Kit.glossy(Color("101a26"), 0.9, 0.05)
	var chrome = Kit.glossy(Color("d9dde2"), 1.0, 0.12)
	var black = Kit.material(Color("101013"))
	# The shell leans on its springs; wheels stay on the road.
	var shell = Node3D.new()
	parent.add_child(shell)
	var paint: Array = [_loft(shell, shape["body"], Kit.paint(color)), _loft(shell, shape["roof"], Kit.paint(color))]
	_loft(shell, shape["glass"], glass)
	var sill_top: float = shape["body"][2][2]
	var roof_y: float = shape["roof"][1][1]
	for side in [-1.0, 1.0]:
		# Window pillars, mirrors, handles and side trim.
		for z in [-0.0, 0.9]:
			_part(shell, Vector3(0.05, roof_y - sill_top, 0.09), Vector3(side * 0.8, (sill_top + roof_y) / 2.0, z), black)
		paint.append(_part(shell, Vector3(0.28, 0.14, 0.16), Vector3(side * 1.08, sill_top + 0.12, -0.85), Kit.paint(color)))
		for z in [-0.25, 0.75]:
			_part(shell, Vector3(0.03, 0.05, 0.2), Vector3(side * 1.005, sill_top - 0.14, z), chrome)
		_part(shell, Vector3(0.04, 0.07, length * 0.45), Vector3(side * 1.0, 0.52, 0.0), chrome)
		for z in [-half + 0.85, half - 0.85]:
			_part(shell, Vector3(0.06, 0.12, 1.12), Vector3(side * 1.0, 0.9, z), black)
	_part(shell, Vector3(1.0, 0.24, 0.08), Vector3(0, 0.68, -half - 0.01), black)
	for y in [0.62, 0.7, 0.78]:
		_part(shell, Vector3(0.94, 0.025, 0.05), Vector3(0, y, -half - 0.05), chrome)
	for z in [-half, half]:
		_part(shell, Vector3(1.72, 0.16, 0.14), Vector3(0, 0.46, z), black)
	if body == "minibus":
		for side in [-1.0, 1.0]:
			_part(shell, Vector3(0.04, 0.2, length - 0.4), Vector3(side * 1.055, 1.1, 0), Kit.glossy(Color("1b63c4"), 0.5, 0.2))
	var heads: Array = []
	var tails: Array = []
	for x in [-0.64, 0.64]:
		heads.append(_part(shell, Vector3(0.36, 0.15, 0.08), Vector3(x, 0.74, -half - 0.01), Kit.material(Color("fff6cf"))))
		tails.append(_part(shell, Vector3(0.38, 0.14, 0.08), Vector3(x, 0.82, half + 0.01), Kit.material(Color("a61e16"))))
	_part(shell, Vector3(0.55, 0.16, 0.04), Vector3(0, 0.66, half + 0.02), Kit.material(Color("f2c230")))
	var wheels: Array = []
	var steering: Array = []
	for z in [-half + 0.85, half - 0.85]:
		for x in [-0.95, 0.95]:
			var pivot = Node3D.new()
			pivot.position = Vector3(x, 0.42, z)
			parent.add_child(pivot)
			var spinner = Node3D.new()
			pivot.add_child(spinner)
			if _borrow_wheel(spinner, x):
				wheels.append(spinner)
				if z < 0.0:
					steering.append(pivot)
				continue
			_disc(spinner, 0.42, 0.3, 0.0, Kit.material(Color("0e0e10")))
			var face = signf(x) * 0.152
			_disc(spinner, 0.28, 0.02, face, chrome)
			_disc(spinner, 0.23, 0.025, face, black)
			for i in 5:
				var spoke = _part(spinner, Vector3(0.035, 0.46, 0.055), Vector3(face * 1.12, 0, 0), chrome)
				spoke.rotation.x = i * PI / 5.0
			_disc(spinner, 0.07, 0.05, face * 1.15, chrome)
			wheels.append(spinner)
			if z < 0.0:
				steering.append(pivot)
	return {"shell": shell, "wheels": wheels, "steering": steering, "heads": heads, "tails": tails,
		"paint": paint, "length": length}


## A model split into Paint, Head, Tail and four Wheel nodes: everything works.
static func _from_parts(parent: Node3D, model: Node3D, color: Color, length: float) -> Dictionary:
	var shell = Node3D.new()
	parent.add_child(shell)
	shell.add_child(model)
	var wheels: Array = []
	var steering: Array = []
	for wheel_name in ["WheelFrontL", "WheelFrontR", "WheelRearL", "WheelRearR"]:
		var mesh: Node3D = model.get_node(wheel_name)
		var pivot = Node3D.new()
		pivot.position = mesh.position
		parent.add_child(pivot)
		var spinner = Node3D.new()
		pivot.add_child(spinner)
		model.remove_child(mesh)
		mesh.owner = null
		mesh.position = Vector3.ZERO
		spinner.add_child(mesh)
		wheels.append(spinner)
		if pivot.position.z < 0.0:
			steering.append(pivot)
	var parts = {"shell": shell, "wheels": wheels, "steering": steering, "heads": [], "tails": [],
		"paint": [], "length": length}
	for pair in [["Paint", "paint"], ["Head", "heads"], ["Tail", "tails"]]:
		if model.has_node(pair[0]):
			parts[pair[1]].append(model.get_node(pair[0]))
	for mesh in parts["paint"]:
		mesh.material_override = Kit.paint(color)
	return parts


## Puts the detailed sedan wheel on a built-in body. False if there is none.
static func _borrow_wheel(spinner: Node3D, x: float) -> bool:
	if not Slot.exists("vehicles", "sedan"):
		return false
	var model = Slot.create("vehicles", "sedan")
	for wheel_name in ["WheelFrontL", "WheelFrontR"]:
		if model.has_node(wheel_name):
			var mesh: MeshInstance3D = model.get_node(wheel_name)
			if signf(mesh.position.x) == signf(x):
				model.remove_child(mesh)
				mesh.owner = null
				mesh.position = Vector3.ZERO
				var k = 0.84 / mesh.get_aabb().size.y
				mesh.scale = Vector3(k, k, k)
				spinner.add_child(mesh)
				model.free()
				return true
	model.free()
	return false


static func _motorbike(parent: Node3D, color: Color, length: float) -> Dictionary:
	var shell = Node3D.new()
	parent.add_child(shell)	
	var paint = Kit.paint(color)
	var black = Kit.material(Color("15171b"))
	var chrome = Kit.glossy(Color("b9c2c9"), 0.82, 0.24)
	# Compact commuter motorcycle, facing -Z. The rear rack and front basket
	# make it read as a practical city bike rather than a racing superbike.
	var painted: Array = []
	painted.append(_part(shell, Vector3(0.48, 0.2, 0.7), Vector3(0, 1.03, -0.08), paint))
	painted.append(_part(shell, Vector3(0.4, 0.16, 0.55), Vector3(0, 1.2, -0.43), paint))
	_part(shell, Vector3(0.48, 0.18, 0.66), Vector3(0, 0.99, 0.48), black)
	_part(shell, Vector3(0.52, 0.12, 0.58), Vector3(0, 0.84, 0.84), chrome)
	_part(shell, Vector3(0.12, 0.78, 0.12), Vector3(-0.2, 0.88, -0.65), chrome)
	_part(shell, Vector3(0.12, 0.78, 0.12), Vector3(0.2, 0.88, -0.65), chrome)
	_part(shell, Vector3(0.78, 0.07, 0.08), Vector3(0, 1.49, -0.76), black)
	_part(shell, Vector3(0.36, 0.3, 0.08), Vector3(0, 1.25, -0.91), Kit.glossy(Color("f8e9b8"), 0.15, 0.18))
	_part(shell, Vector3(0.28, 0.1, 0.07), Vector3(0, 0.91, 1.12), Kit.material(Color("b6292a")))
	_part(shell, Vector3(0.06, 0.12, 0.65), Vector3(-0.24, 0.72, 0.05), black)
	_part(shell, Vector3(0.06, 0.12, 0.65), Vector3(0.24, 0.72, 0.05), black)
	# Exhaust and side engine block.
	_part(shell, Vector3(0.12, 0.12, 0.78), Vector3(0.38, 0.48, 0.43), chrome)
	_part(shell, Vector3(0.48, 0.35, 0.42), Vector3(0, 0.63, 0.25), black)
	var wheels: Array = []
	var steering: Array = []	
	for z in [-0.88, 0.91]:
		var pivot = Node3D.new()
		pivot.position = Vector3(0, 0.4, z)
		parent.add_child(pivot)
		var spinner = Node3D.new()
		pivot.add_child(spinner)
		_disc(spinner, 0.37, 0.16, 0.0, black)
		_disc(spinner, 0.22, 0.18, 0.0, chrome)
		_disc(spinner, 0.07, 0.2, 0.0, black)
		wheels.append(spinner)
		if z < 0.0:
			steering.append(pivot)
	return {"shell": shell, "wheels": wheels, "steering": steering, "heads": [], "tails": [],
		"paint": painted, "length": length}


static func _part(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh = BoxMesh.new()
	mesh.size = size
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	parent.add_child(node)
	return node


static func _disc(parent: Node3D, radius: float, width: float, x: float, mat: Material) -> void:
	var mesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = width
	mesh.radial_segments = 20
	mesh.rings = 1
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position.x = x
	node.rotation.z = PI / 2
	parent.add_child(node)


## Joins chamfered cross-sections into one smooth hull.
static func _loft(parent: Node3D, stations: Array, mat: Material) -> MeshInstance3D:
	var rings: Array = []
	for s in stations:
		var z: float = s[0]
		var lo: float = s[1]
		var hi: float = s[2]
		var wb: float = s[3]
		var wt: float = s[4]
		var c = minf(0.12, (hi - lo) * 0.4)
		rings.append([Vector3(-wb + c, lo, z), Vector3(wb - c, lo, z), Vector3(wb, lo + c, z), Vector3(wt, hi - c, z),
			Vector3(wt - c, hi, z), Vector3(-wt + c, hi, z), Vector3(-wt, hi - c, z), Vector3(-wb, lo + c, z)])
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings.size() - 1:
		var a: Array = rings[r]
		var b: Array = rings[r + 1]
		var inside = (_centre(a) + _centre(b)) / 2.0
		for i in 8:
			var j = (i + 1) % 8
			_face(st, a[i], a[j], b[j], inside)
			_face(st, a[i], b[j], b[i], inside)
	for end in [0, rings.size() - 1]:
		var ring: Array = rings[end]
		var next: Array = rings[1 if end == 0 else rings.size() - 2]
		var inside = (_centre(ring) + _centre(next)) / 2.0
		for i in range(1, 7):
			_face(st, ring[0], ring[i], ring[i + 1], inside)
	st.generate_normals()
	var node = MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = mat
	parent.add_child(node)
	return node


static func _centre(ring: Array) -> Vector3:
	var sum = Vector3.ZERO
	for p in ring:
		sum += p
	return sum / ring.size()


## Adds a triangle wound so that it faces away from "inside".
static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, inside: Vector3) -> void:
	var outward = (a + b + c) / 3.0 - inside
	if (a - c).cross(a - b).dot(outward) < 0.0:
		var swap = b
		b = c
		c = swap
	for p in [a, b, c]:
		st.add_vertex(p)


static func set_lights(parts: Dictionary, braking: bool, night: bool) -> void:
	for mesh in parts["tails"]:
		mesh.material_override = Kit.material(Color("ff3226") if braking else Color("a61e16"), 2.0 if braking else 0.0)
	for mesh in parts["heads"]:
		mesh.material_override = Kit.material(Color("fff6cf"), 2.0 if night else 0.0)
