extends RefCounted
## Motorbikes and bicycles with turning wheels, facing -Z.

const Kit = preload("res://scripts/world/mesh_kit.gd")


static func build(parent: Node3D, body: String, color: Color) -> Dictionary:
	var shell = Node3D.new()
	parent.add_child(shell)
	var motor = body == "motorbike"
	var dark = Color("15151a")
	var steel = Color("9aa0a8")
	var radius = 0.34 if motor else 0.36
	var wheels: Array = []
	var steering: Array = []
	for z in [-0.72, 0.72]:
		var pivot = Node3D.new()
		pivot.position = Vector3(0, radius, z)
		shell.add_child(pivot)
		var spinner = Node3D.new()
		pivot.add_child(spinner)
		var tyre = MeshInstance3D.new()
		var torus = TorusMesh.new()
		torus.inner_radius = radius - (0.11 if motor else 0.045)
		torus.outer_radius = radius
		tyre.mesh = torus
		tyre.rotation.z = PI / 2
		tyre.material_override = Kit.material(dark)
		spinner.add_child(tyre)
		for i in 6:
			var spoke = Kit.box(spinner, Vector3(0.015, radius * 1.8, 0.015), Vector3.ZERO, steel)
			spoke.rotation.x = i * PI / 6.0
		wheels.append(spinner)
		if z < 0.0:
			steering.append(pivot)
			for x in [-0.09, 0.09]:
				var fork = Kit.box(pivot, Vector3(0.04, 0.72, 0.05), Vector3(x, 0.32, 0.12), steel)
				fork.rotation.x = 0.33
			Kit.box(pivot, Vector3(0.62, 0.04, 0.04), Vector3(0, 0.7, 0.25), dark)
	var paint: Array = []
	if motor:
		var tank = Kit.sphere(shell, 0.2, Vector3(0, 0.78, -0.18), color)
		tank.scale = Vector3(0.9, 0.8, 1.7)
		paint.append(tank)
		paint.append(Kit.box(shell, Vector3(0.24, 0.14, 0.5), Vector3(0, 0.72, 0.55), color))
		Kit.box(shell, Vector3(0.26, 0.09, 0.62), Vector3(0, 0.84, 0.28), dark)
		Kit.box(shell, Vector3(0.28, 0.3, 0.44), Vector3(0, 0.45, -0.02), Color("4a4d55"))
		var pipe = Kit.cylinder(shell, 0.05, 0.06, 0.85, Vector3(0.18, 0.36, 0.42), steel)
		pipe.rotation.x = PI / 2
		Kit.sphere(shell, 0.1, Vector3(0, 0.92, -0.55), Color("fff6cf"))
	else:
		for bar in [[Vector3(0, 0.62, -0.02), 0.76, 0.75], [Vector3(0, 0.66, 0.24), 0.66, -0.3], [Vector3(0, 0.86, -0.17), 0.66, 1.57], [Vector3(0, 0.4, 0.45), 0.55, 1.57]]:
			var tube = Kit.cylinder(shell, 0.025, 0.025, bar[1], bar[0], color)
			tube.rotation.x = bar[2]
			paint.append(tube)
		Kit.box(shell, Vector3(0.14, 0.05, 0.28), Vector3(0, 0.99, 0.24), dark)
		Kit.box(shell, Vector3(0.34, 0.03, 0.34), Vector3(0, 0.78, 0.74), steel)
	for mesh in paint:
		mesh.material_override = Kit.paint(color)
	return {"shell": shell, "wheels": wheels, "steering": steering, "heads": [], "tails": [], "paint": paint, "length": 1.9}
