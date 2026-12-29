extends RefCounted
## Builds a textured, skinned person from assets/people/ and gives it the shared
## motion-captured clips. Avatars and clips: Microsoft Rocketbox, MIT licence.

const WOMEN = ["ped_1", "ped_2", "ped_3"]
const PEDESTRIANS = ["ped_1", "ped_2", "ped_3", "ped_4"]
const CLIPS = ["idle", "walk", "run", "wave", "talk"]

static var _materials: Dictionary = {}
## One animation set shared by every body of the same build. Copying the clips
## for each person used up a phone's memory while loading.
static var _libraries: Dictionary = {}


static func path_of(slot: String) -> String:
	return "res://assets/people/%s/%s.fbx" % [slot, slot]


## Returns {} if the person cannot be built, else {node, skeleton, player}.
static func create(slot: String) -> Dictionary:
	if Settings.safe_mode or not ResourceLoader.exists(path_of(slot)):
		return {}
	var model = load(path_of(slot)).instantiate()
	var skeletons = model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		model.free()
		return {}
	var skeleton = skeletons[0]
	# Any clip that came with the avatar file is replaced by our own.
	for old in model.find_children("*", "AnimationPlayer", true, false):
		old.free()
	_dress(model, slot)
	var library = _library_for("f" if slot in WOMEN else "m", model, skeleton)
	if library == null:
		model.free()
		return {}
	var player = AnimationPlayer.new()
	model.add_child(player)
	player.add_animation_library("", library)
	return {"node": model, "skeleton": skeleton, "player": player}


static func _library_for(gender: String, model: Node, skeleton: Skeleton3D) -> AnimationLibrary:
	var hips = model.find_children("Bip01", "Node3D", true, false)
	var key = "%s|%s|%s" % [gender, model.get_path_to(skeleton), model.get_path_to(hips[0]) if not hips.is_empty() else ""]
	if _libraries.has(key):
		return _libraries[key]
	var library = AnimationLibrary.new()
	for clip in CLIPS:
		var animation = _clip("res://assets/people/anims/%s_%s.fbx" % [gender, clip], model, skeleton)
		if animation:
			library.add_animation(clip, animation)
	if not (library.has_animation("idle") and library.has_animation("walk")):
		return null
	_libraries[key] = library
	return library


## Turns the model to face -Z and sizes it from the height of its head bone.
static func fit(parent: Node3D, person: Dictionary) -> void:
	var holder = Node3D.new()
	holder.rotation.y = PI
	parent.add_child(holder)
	var model: Node3D = person["node"]
	holder.add_child(model)
	var skeleton: Skeleton3D = person["skeleton"]
	var xform = skeleton.transform
	var up = skeleton.get_parent()
	while up != model:
		xform = up.transform * xform
		up = up.get_parent()
	xform = model.transform * xform
	var head = skeleton.find_bone("Bip01 Head")
	if head >= 0:
		var height = (xform * skeleton.get_bone_global_rest(head).origin).y
		if height > 0.001:
			var k = 1.66 / height
			holder.scale = Vector3(k, k, k)


## Turns a uniform into olive drab, leaving the face alone.
static func camouflage(node: Node) -> void:
	if node is MeshInstance3D and node.mesh:
		for i in node.mesh.get_surface_count():
			var m = node.get_surface_override_material(i)
			if m is StandardMaterial3D and ("body" in str(node.mesh.surface_get_material(i).resource_name) or "equipment" in str(node.mesh.surface_get_material(i).resource_name)):
				var olive = m.duplicate()
				olive.albedo_color = Color(0.75, 0.95, 0.42)
				node.set_surface_override_material(i, olive)
	for child in node.get_children():
		camouflage(child)


static func _dress(node: Node, slot: String) -> void:
	if node is MeshInstance3D and node.mesh:
		for i in node.mesh.get_surface_count():
			var original = node.mesh.surface_get_material(i)
			if original:
				var material = _material(slot, str(original.resource_name))
				if material:
					node.set_surface_override_material(i, material)
	for child in node.get_children():
		_dress(child, slot)


static func _material(slot: String, mat_name: String) -> StandardMaterial3D:
	var key = slot + "/" + mat_name
	if not _materials.has(key):
		var base = "res://assets/people/%s/%s_" % [slot, mat_name]
		var m = StandardMaterial3D.new()
		m.roughness = 0.75
		if ResourceLoader.exists(base + "color.png"):
			# Hair and lashes: cut-out transparency.
			m.albedo_texture = load(base + "color.png")
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.4
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		elif ResourceLoader.exists(base + "color.jpg"):
			m.albedo_texture = load(base + "color.jpg")
		else:
			return null
		if not OS.has_feature("mobile") and ResourceLoader.exists(base + "normal.jpg"):
			m.normal_enabled = true
			m.normal_texture = load(base + "normal.jpg")
		_materials[key] = m
	return _materials[key]


## Loads one clip and re-points its tracks at this avatar's skeleton. Only
## rotations are kept, plus the hips' height, so every body keeps its own shape.
static func _clip(path: String, model: Node, skeleton: Skeleton3D) -> Animation:
	if not ResourceLoader.exists(path):
		return null
	var source = load(path).instantiate()
	var players = source.find_children("*", "AnimationPlayer", true, false)
	var animation: Animation
	if not players.is_empty():
		for clip_name in players[0].get_animation_list():
			if str(clip_name) != "RESET":
				animation = players[0].get_animation(clip_name).duplicate(true)
				break
	source.free()
	if animation == null:
		return null
	var skeleton_path = str(model.get_path_to(skeleton))
	for track in range(animation.get_track_count() - 1, -1, -1):
		var old = animation.track_get_path(track)
		var bone = str(old.get_concatenated_subnames())
		var node_name = str(old.get_name(old.get_name_count() - 1)) if old.get_name_count() > 0 else ""
		var target = ""
		if bone != "":
			if skeleton.find_bone(bone) >= 0:
				target = skeleton_path + ":" + bone
		elif node_name == "Bip01":
			var nodes = model.find_children("Bip01", "Node3D", true, false)
			if not nodes.is_empty():
				target = str(model.get_path_to(nodes[0]))
		var kind = animation.track_get_type(track)
		var is_hips = bone == "Bip01" or (bone == "" and node_name == "Bip01")
		if target == "" or kind == Animation.TYPE_SCALE_3D or (kind == Animation.TYPE_POSITION_3D and not is_hips):
			animation.remove_track(track)
			continue
		animation.track_set_path(track, NodePath(target))
		if kind == Animation.TYPE_POSITION_3D and animation.track_get_key_count(track) > 0:
			# Walk on the spot: the game moves the character itself.
			var first: Vector3 = animation.track_get_key_value(track, 0)
			for key in animation.track_get_key_count(track):
				var value: Vector3 = animation.track_get_key_value(track, key)
				animation.track_set_key_value(track, key, Vector3(first.x, value.y, first.z))
	animation.loop_mode = Animation.LOOP_LINEAR
	return animation
