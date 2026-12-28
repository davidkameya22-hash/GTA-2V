extends RefCounted
## Hand weapons built part by part. Grip at the origin, muzzle towards -Z.

const Kit = preload("res://scripts/world/mesh_kit.gd")


static func build(id: String) -> Node3D:
	var root = Node3D.new()
	var steel = Kit.glossy(Color("2a2c31"), 0.85, 0.3)
	var black = Kit.glossy(Color("101114"), 0.3, 0.55)
	var wood = Kit.glossy(Color("7a4a22"), 0.0, 0.45)
	var olive = Kit.glossy(Color("4d5730"), 0.3, 0.6)
	match id:
		"smg":
			_box(root, steel, Vector3(0.05, 0.08, 0.3), Vector3(0, 0.05, -0.06))
			_tube(root, black, 0.018, 0.14, Vector3(0, 0.055, -0.27))
			_box(root, black, Vector3(0.04, 0.12, 0.06), Vector3(0, -0.04, 0.02), 0.25)
			_box(root, black, Vector3(0.035, 0.18, 0.05), Vector3(0, -0.07, -0.11))
			_box(root, black, Vector3(0.03, 0.03, 0.16), Vector3(0, 0.07, 0.16))
			_box(root, black, Vector3(0.03, 0.1, 0.02), Vector3(0, 0.035, 0.24))
			_box(root, steel, Vector3(0.012, 0.035, 0.012), Vector3(0, 0.107, -0.19))
		"shotgun":
			_box(root, steel, Vector3(0.05, 0.08, 0.2), Vector3(0, 0.04, -0.03))
			_tube(root, steel, 0.02, 0.55, Vector3(0, 0.065, -0.4))
			_tube(root, black, 0.018, 0.48, Vector3(0, 0.025, -0.37))
			_tube(root, wood, 0.032, 0.18, Vector3(0, 0.028, -0.34))
			_box(root, wood, Vector3(0.042, 0.1, 0.06), Vector3(0, -0.015, 0.07), 0.6)
			_box(root, wood, Vector3(0.045, 0.1, 0.24), Vector3(0, -0.025, 0.21), -0.18)
		"rifle":
			_box(root, steel, Vector3(0.05, 0.085, 0.34), Vector3(0, 0.045, -0.06))
			_box(root, wood, Vector3(0.056, 0.07, 0.2), Vector3(0, 0.04, -0.32))
			_tube(root, steel, 0.014, 0.32, Vector3(0, 0.055, -0.56))
			_tube(root, steel, 0.012, 0.22, Vector3(0, 0.09, -0.4))
			_box(root, steel, Vector3(0.012, 0.07, 0.015), Vector3(0, 0.09, -0.69))
			_box(root, black, Vector3(0.04, 0.12, 0.055), Vector3(0, -0.035, 0.05), 0.3)
			# Curved magazine.
			for i in 4:
				_box(root, black, Vector3(0.036, 0.06, 0.07), Vector3(0, -0.02 - i * 0.048, -0.12 - i * i * 0.008), -i * 0.14)
			_box(root, wood, Vector3(0.042, 0.09, 0.27), Vector3(0, 0.01, 0.24), -0.14)
		"rocket":
			_tube(root, olive, 0.07, 0.95, Vector3(0, 0.12, -0.05))
			_tube(root, black, 0.085, 0.1, Vector3(0, 0.12, 0.45))
			_tube(root, wood, 0.082, 0.3, Vector3(0, 0.12, 0.08))
			var tip = _tube(root, olive, 0.1, 0.22, Vector3(0, 0.12, -0.62))
			tip.mesh.top_radius = 0.1
			tip.mesh.bottom_radius = 0.005
			tip.rotation.x = PI / 2
			_box(root, black, Vector3(0.04, 0.12, 0.05), Vector3(0, -0.01, 0.0), 0.25)
			_box(root, black, Vector3(0.04, 0.11, 0.05), Vector3(0, -0.0, -0.22))
		"whip":
			_box(root, black, Vector3(0.04, 0.045, 0.2), Vector3(0, 0, 0.02))
			_box(root, steel, Vector3(0.05, 0.055, 0.025), Vector3(0, 0, -0.09))
			var leather = Kit.glossy(Color("3a2313"), 0.1, 0.5)
			var last = Vector3(0, 0, -0.1)
			# The lash hangs in a loose curve.
			for i in 16:
				var k = (i + 1) / 16.0
				var next = Vector3(sin(k * 5.0) * 0.05, -k * k * 0.75, -0.1 - sin(k * 2.6) * 0.45)
				var length = last.distance_to(next)
				var part = _box(root, leather, Vector3(0.022 - k * 0.014, 0.022 - k * 0.014, length + 0.01), (last + next) / 2.0)
				part.basis = Basis.looking_at((next - last).normalized(), Vector3.RIGHT)
				last = next
		_:
			_box(root, steel, Vector3(0.034, 0.045, 0.21), Vector3(0, 0.055, -0.06))
			_box(root, black, Vector3(0.03, 0.028, 0.16), Vector3(0, 0.022, -0.04))
			_box(root, black, Vector3(0.032, 0.115, 0.055), Vector3(0, -0.035, 0.02), 0.28)
			_box(root, black, Vector3(0.012, 0.008, 0.06), Vector3(0, -0.022, -0.04))
			_box(root, black, Vector3(0.012, 0.035, 0.008), Vector3(0, -0.005, -0.068))
			_tube(root, black, 0.009, 0.02, Vector3(0, 0.055, -0.17))
			_box(root, black, Vector3(0.008, 0.012, 0.01), Vector3(0, 0.083, -0.15))
			_box(root, black, Vector3(0.028, 0.012, 0.012), Vector3(0, 0.083, 0.035))
	return root


static func _box(parent: Node3D, mat: Material, size: Vector3, pos: Vector3, tilt: float = 0.0) -> MeshInstance3D:
	var mesh = BoxMesh.new()
	mesh.size = size
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	node.rotation.x = tilt
	parent.add_child(node)
	return node


## A cylinder lying along the barrel.
static func _tube(parent: Node3D, mat: Material, radius: float, length: float, pos: Vector3) -> MeshInstance3D:
	var mesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 14
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	node.rotation.x = PI / 2
	parent.add_child(node)
	return node
