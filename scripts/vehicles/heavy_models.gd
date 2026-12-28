extends RefCounted
## Built-in tank and aircraft shapes, facing -Z. A GLB in assets/models/vehicles/ replaces them.

const Kit = preload("res://scripts/world/mesh_kit.gd")


static func build(parent: Node3D, body: String, color: Color) -> Dictionary:
	var shell = Node3D.new()
	parent.add_child(shell)
	var paint: Array = []
	var dark = Color("1c1d20")
	var length = 7.0
	if body == "helicopter":
		return _helicopter(shell, color)
	if body == "tank":
		paint.append(Kit.box(shell, Vector3(2.6, 0.8, 6.4), Vector3(0, 1.0, 0), color))
		for side in [-1.0, 1.0]:
			Kit.box(shell, Vector3(0.6, 0.9, 7.0), Vector3(side * 1.6, 0.55, 0), dark)
			for i in 6:
				var wheel = Kit.cylinder(shell, 0.42, 0.42, 0.66, Vector3(side * 1.6, 0.48, -2.7 + i * 1.08), Color("33362c"))
				wheel.rotation.z = PI / 2
		paint.append(Kit.box(shell, Vector3(2.0, 0.75, 2.8), Vector3(0, 1.8, 0.4), color))
		var barrel = Kit.cylinder(shell, 0.14, 0.18, 4.2, Vector3(0, 1.85, -3.0), dark)
		barrel.rotation.x = PI / 2
		Kit.cylinder(shell, 0.4, 0.45, 0.3, Vector3(0.45, 2.33, 0.8), dark)
	else:
		var jet = body == "jet"
		length = 12.0 if jet else 8.0
		var radius = 0.75 if jet else 0.6
		var hull = Kit.cylinder(shell, radius, radius * (0.9 if jet else 0.45), length * 0.72, Vector3(0, 1.5, length * 0.06), color)
		hull.rotation.x = -PI / 2
		paint.append(hull)
		var nose = Kit.cylinder(shell, 0.05 if jet else 0.45, radius, length * 0.24, Vector3(0, 1.5, -length * 0.42), color if jet else dark)
		nose.rotation.x = -PI / 2
		var glass = Kit.sphere(shell, 0.55, Vector3(0, 1.5 + radius * 0.75, -length * 0.18), Color("16222e"))
		glass.scale = Vector3(0.75, 0.7, 2.0 if jet else 1.3)
		for side in [-1.0, 1.0]:
			var wing = Kit.box(shell, Vector3(4.6 if jet else 5.2, 0.12, 2.0 if jet else 1.5),
				Vector3(side * (2.6 if jet else 2.6), 1.4 if jet else 2.25, 1.2 if jet else -0.6), color)
			wing.rotation.y = -side * (0.55 if jet else 0.0)
			paint.append(wing)
			paint.append(Kit.box(shell, Vector3(2.0, 0.1, 1.0), Vector3(side * 1.3, 1.55, length * 0.42), color))
			if jet:
				var fin = Kit.box(shell, Vector3(0.1, 1.9, 1.5), Vector3(side * 0.75, 2.5, length * 0.34), color)
				fin.rotation.z = -side * 0.3
				paint.append(fin)
				var burner = Kit.cylinder(shell, 0.36, 0.36, 0.5, Vector3(side * 0.42, 1.45, length * 0.44), dark)
				burner.rotation.x = PI / 2
		if not jet:
			paint.append(Kit.box(shell, Vector3(0.1, 1.5, 1.1), Vector3(0, 2.4, length * 0.42), color))
			Kit.box(shell, Vector3(2.6, 0.16, 0.06), Vector3(0, 1.5, -length * 0.55), dark)
		for pos in [Vector3(-1.2, 0.35, 0.6), Vector3(1.2, 0.35, 0.6), Vector3(0, 0.35, -length * 0.28)]:
			var tyre = Kit.cylinder(shell, 0.35, 0.35, 0.25, pos, dark)
			tyre.rotation.z = PI / 2
			Kit.box(shell, Vector3(0.1, 0.8, 0.1), pos + Vector3(0, 0.45, 0), dark)
	for mesh in paint:
		mesh.material_override = Kit.paint(color)
	return {"shell": shell, "wheels": [], "steering": [], "heads": [], "tails": [], "paint": paint, "length": length}


static func _helicopter(shell: Node3D, color: Color) -> Dictionary:
	var dark = Color("1c1d20")
	var cabin = Kit.sphere(shell, 1.15, Vector3(0, 1.75, -0.4), color)
	cabin.scale = Vector3(0.95, 0.95, 1.6)
	var glass = Kit.sphere(shell, 0.95, Vector3(0, 1.85, -1.55), Color("16222e"))
	glass.material_override = Kit.glossy(Color("16222e"), 0.9, 0.05)
	glass.scale = Vector3(0.98, 0.85, 1.0)
	var boom = Kit.cylinder(shell, 0.14, 0.42, 4.2, Vector3(0, 1.95, 3.0), color)
	boom.rotation.x = PI / 2
	var fin = Kit.box(shell, Vector3(0.1, 1.5, 0.7), Vector3(0, 2.4, 5.0), color)
	fin.rotation.x = 0.35
	var tail = Kit.cylinder(shell, 0.7, 0.7, 0.03, Vector3(0.2, 2.2, 5.1), Color(0.1, 0.1, 0.12, 0.4))
	tail.rotation.z = PI / 2
	for side in [-1.0, 1.0]:
		var skid = Kit.cylinder(shell, 0.08, 0.08, 3.6, Vector3(side * 1.0, 0.1, -0.3), dark)
		skid.rotation.x = PI / 2
		for z in [-1.2, 0.6]:
			var leg = Kit.cylinder(shell, 0.06, 0.06, 1.1, Vector3(side * 0.82, 0.58, z), dark)
			leg.rotation.z = side * 0.35
	Kit.cylinder(shell, 0.12, 0.18, 0.55, Vector3(0, 2.95, -0.2), dark)
	var rotor = Node3D.new()
	rotor.position = Vector3(0, 3.25, -0.2)
	shell.add_child(rotor)
	for i in 2:
		var blade = Kit.box(rotor, Vector3(9.0, 0.05, 0.3), Vector3.ZERO, dark)
		blade.rotation.y = i * PI / 2
	for mesh in [cabin, boom, fin]:
		mesh.material_override = Kit.paint(color)
	return {"shell": shell, "wheels": [], "steering": [], "heads": [], "tails": [], "paint": [cabin, boom, fin], "rotor": rotor, "length": 9.0}
