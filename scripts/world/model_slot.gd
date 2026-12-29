extends RefCounted
## Drop-in GLB models. A file placed under assets/models/ replaces the built-in
## shape; with no file there, the game carries on with its own geometry.

const OVERRIDES = "res://data/models.json"

static var _settings


static func exists(folder: String, slot: String) -> bool:
	# Safe mode keeps the buildings but skips the heavier downloaded models.
	if Settings.safe_mode and folder != "buildings":
		return false
	return slot != "" and ResourceLoader.exists(_path(folder, slot))


static func _path(folder: String, slot: String) -> String:
	return "res://assets/models/%s/%s.glb" % [folder, slot]


## Optional per-model "yaw" (degrees) and "scale" from data/models.json.
static func setting(slot: String, key: String, fallback: float) -> float:
	if _settings == null:
		var text = FileAccess.get_file_as_string(OVERRIDES)
		var data = JSON.parse_string(text) if text != "" else null
		_settings = data if data is Dictionary else {}
	return float(_settings.get(slot, {}).get(key, fallback))


static func create(folder: String, slot: String) -> Node3D:
	return load(_path(folder, slot)).instantiate()


## Adds the model turned to face -Z, resized so that `axis` (0 x, 1 y, 2 z)
## measures `target` metres, centred and standing on the ground.
static func fit(parent: Node3D, model: Node3D, slot: String, axis: int, target: float) -> Node3D:
	var holder = Node3D.new()
	holder.add_child(model)
	var turn = Node3D.new()
	turn.rotation.y = deg_to_rad(setting(slot, "yaw", 180.0))
	turn.add_child(holder)
	parent.add_child(turn)
	var box = _bounds(model, model.transform)
	if box.size[axis] > 0.001:
		var k = target / box.size[axis] * setting(slot, "scale", 1.0)
		holder.scale = Vector3(k, k, k)
		var centre = box.get_center()
		holder.position = -Vector3(centre.x, box.position.y, centre.z) * k
	return turn


static func _bounds(node: Node, xform: Transform3D) -> AABB:
	var out = AABB()
	if node is MeshInstance3D and node.mesh:
		out = xform * node.mesh.get_aabb()
	for child in node.get_children():
		var t = xform * child.transform if child is Node3D else xform
		var b = _bounds(child, t)
		if b.size != Vector3.ZERO:
			out = b if out.size == Vector3.ZERO else out.merge(b)
	return out


## Every material in the model that has a night-time glow texture.
static func glow_materials(node: Node, found: Array = []) -> Array:
	if node is MeshInstance3D and node.mesh:
		for i in node.mesh.get_surface_count():
			var m = node.get_active_material(i)
			if m is BaseMaterial3D and m.emission_texture != null and not found.has(m):
				found.append(m)
	for child in node.get_children():
		glow_materials(child, found)
	return found
