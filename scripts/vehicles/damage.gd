extends RefCounted
## Pushes bodywork in around an impact point, keeping the originals for repair.


static func dent(shell: Node3D, point: Vector3, depth: float, originals: Dictionary) -> void:
	for node in shell.find_children("*", "MeshInstance3D", true, false):
		if node.mesh == null or not node.is_inside_tree():
			continue
		var to_local: Transform3D = node.global_transform.affine_inverse()
		var unit: float = maxf(0.001, node.global_transform.basis.get_scale().x)
		var at: Vector3 = to_local * point
		var radius = 1.3 / unit
		if not node.mesh.get_aabb().grow(radius).has_point(at):
			continue
		var centre: Vector3 = to_local * (shell.global_position + Vector3(0, 0.7, 0))
		var out = ArrayMesh.new()
		var moved = false
		for s in node.mesh.get_surface_count():
			var arrays: Array = node.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in verts.size():
				var d = verts[i].distance_to(at)
				if d < radius:
					# Uneven by position, so the metal creases instead of bending evenly.
					var crease = 0.6 + 0.4 * sin(verts[i].x * unit * 23.0 + verts[i].z * unit * 17.0)
					verts[i] = verts[i].move_toward(centre, depth / unit * (1.0 - d / radius) * crease)
					moved = true
			arrays[Mesh.ARRAY_VERTEX] = verts
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			out.surface_set_material(s, node.mesh.surface_get_material(s))
		if not moved:
			continue
		if not originals.has(node):
			originals[node] = node.mesh
		node.mesh = out


static func restore(originals: Dictionary) -> void:
	for node in originals:
		if is_instance_valid(node):
			node.mesh = originals[node]
	originals.clear()
