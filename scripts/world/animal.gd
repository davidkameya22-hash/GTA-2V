extends Node3D
## A skinned animal (Microsoft Rocketbox, MIT). The library has no animal
## animations, so the head grazes and looks up in code.

var _skeleton: Skeleton3D
var _bone: int = -1
var _clock: float = 0.0
var _legs: Array = []
var _home = Vector3.ZERO
var _goal = Vector3.ZERO
var _rest: float = 2.0
var _speed: float = 0.0
var dead: bool = false


func setup(kind: String) -> bool:
	var path = "res://assets/animals/%s/%s.fbx" % [kind, kind]
	if not ResourceLoader.exists(path):
		return false
	var model = load(path).instantiate()
	var turn = Node3D.new()
	turn.rotation.y = PI
	turn.add_child(model)
	add_child(turn)
	var coat = "res://assets/animals/%s/color.jpg" % kind
	if ResourceLoader.exists(coat):
		var material = StandardMaterial3D.new()
		material.albedo_texture = load(coat)
		material.roughness = 0.9
		for mesh in model.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = material
	var skeletons = model.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		_skeleton = skeletons[0]
		for i in _skeleton.get_bone_count():
			var bone = _skeleton.get_bone_name(i).to_lower()
			if "neck" in bone and _bone < 0:
				_bone = i
			if "thigh" in bone or "upperarm" in bone:
				_legs.append(i)
	_clock = float(get_instance_id() % 100) / 10.0
	add_to_group("animal")
	return true


func _process(delta: float) -> void:
	if dead or not is_inside_tree():
		return
	_clock += delta
	_wander(delta)
	if _skeleton == null:
		return
	var side = (_skeleton.global_transform.basis.inverse() * global_transform.basis.x).normalized()
	if _bone >= 0:
		# Mostly head up, now and then down to feed.
		var dip = clampf(sin(_clock * 0.5) * 2.0 - 1.0, 0.0, 1.0) * 0.55 + sin(_clock * 7.0) * 0.02
		if _speed > 0.1:
			dip = sin(_clock * 8.0) * 0.08
		_turn_bone(_bone, side, -dip)
	# Diagonal pairs of legs swing together.
	var swing = sin(_clock * (7.0 if _speed < 2.0 else 13.0)) * clampf(_speed, 0.0, 1.0) * 0.45
	for i in _legs.size():
		_turn_bone(_legs[i], side, swing if (i % 4) in [0, 3] else -swing)


func _turn_bone(bone: int, axis: Vector3, angle: float) -> void:
	var pose = _skeleton.get_bone_global_rest(bone)
	pose.basis = Basis(axis, angle) * pose.basis
	_skeleton.set_bone_global_pose(bone, pose)


## Ambles about near home.
func _wander(delta: float) -> void:
	if _home == Vector3.ZERO:
		_home = position
		_goal = position
	if _rest > 0.0:
		_rest -= delta
		_speed = 0.0
		if _rest <= 0.0:
			_goal = _home + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
		return
	var to = _goal - position
	to.y = 0
	if to.length() < 0.4:
		_rest = randf_range(2.0, 7.0)
		return
	_speed = 3.0 if to.length() > 6.0 else 0.8
	position += to.normalized() * _speed * delta
	rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 5.0))


## Gunfire and fast cars send it running.
func startle(from: Vector3) -> void:
	var away = global_position - from
	away.y = 0
	_goal = position + away.normalized() * 8.0
	_rest = 0.0


## Rolls onto its side and stays there for a while.
func kill() -> void:
	if dead:
		return
	dead = true
	var tween = create_tween()
	tween.tween_property(self, "rotation:z", PI / 2, 0.4)
	tween.parallel().tween_property(self, "position:y", 0.2, 0.4)
	tween.tween_interval(30.0)
	tween.tween_callback(func():
		dead = false
		rotation.z = 0.0
		position = _home
		_goal = _home)
