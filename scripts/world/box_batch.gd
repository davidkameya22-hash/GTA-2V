extends RefCounted
## Collects box transforms per colour and emits one MultiMesh per colour.

const Kit = preload("res://scripts/world/mesh_kit.gd")
const Surfaces = preload("res://scripts/world/surfaces.gd")

var items: Dictionary = {}
## Colours that are drawn with a textured surface: colour -> kind.
var surfaces: Dictionary = {}

func add(size: Vector3, pos: Vector3, color: Color, yaw: float = 0.0, emission: float = 0.0) -> void:
	var key = [color, emission]
	if not items.has(key):
		items[key] = []
	items[key].append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), pos))

func commit(parent: Node3D) -> void:
	for key in items:
		var mesh = BoxMesh.new()
		# Negative emission marks a wall with windows.
		if surfaces.has(key[0]):
			mesh.material = Surfaces.material(surfaces[key[0]], key[0])
		elif key[1] < 0.0:
			mesh.material = Kit.facade(key[0])
		else:
			mesh.material = Kit.material(key[0], key[1]) if key[1] > 0.0 or key[0].a < 1.0 else Kit.grain(key[0])
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = items[key].size()
		for i in items[key].size():
			mm.set_instance_transform(i, items[key][i])
		var node = MultiMeshInstance3D.new()
		node.multimesh = mm
		parent.add_child(node)
	items.clear()
