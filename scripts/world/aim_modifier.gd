extends SkeletonModifier3D
## Poses the right arm on top of whatever clip is playing (aiming, drawing,
## punching, eating) and keeps what is held in the hand.

var character: Node3D
var gun: Node3D


func _process_modification() -> void:
	var skeleton = get_skeleton()
	if skeleton == null or character == null:
		return
	if character.riding:
		_sit(skeleton)
		return
	var holding = gun != null and gun.visible
	var gesture: String = character.gesture_name
	var upper = skeleton.find_bone("Bip01 R UpperArm")
	var fore = skeleton.find_bone("Bip01 R Forearm")
	var hand = skeleton.find_bone("Bip01 R Hand")
	if upper < 0 or fore < 0 or hand < 0:
		return
	var inverse: Basis = skeleton.global_transform.basis.inverse()
	var facing: Basis = character.global_transform.basis
	var ahead = (inverse * -facing.z).normalized()
	var k: float = character.gesture_progress()
	var poses: Array = []
	var weight = 0.0
	if gesture == "punch":
		poses = [ahead, ahead]
		weight = sin(k * PI)
	elif gesture == "eat":
		# Elbow low, forearm up to the mouth, with a few bites.
		poses = [(inverse * (-facing.z * 0.5 - facing.y)).normalized(), (inverse * (facing.z * 0.25 + facing.y - facing.x * 0.55)).normalized()]
		weight = clampf(sin(k * PI) * 2.0, 0.0, 1.0) * (0.92 + 0.08 * sin(k * 30.0))
	elif holding and character.aiming:
		poses = [ahead, ahead]
		weight = k if gesture == "draw" else 1.0
	if weight > 0.01:
		var bones = [[upper, fore], [fore, hand]]
		for i in 2:
			var from = skeleton.get_bone_global_pose(bones[i][0])
			var to = skeleton.get_bone_global_pose(bones[i][1])
			var turn = Quaternion.IDENTITY.slerp(Quaternion((to.origin - from.origin).normalized(), poses[i]), weight)
			from.basis = Basis(turn) * from.basis
			skeleton.set_bone_global_pose(bones[i][0], from)
	if gun != null:
		gun.global_position = skeleton.global_transform * skeleton.get_bone_global_pose(hand).origin - facing.z * 0.06


func _sit(skeleton: Skeleton3D) -> void:
	var inverse: Basis = skeleton.global_transform.basis.inverse()
	var facing: Basis = character.global_transform.basis
	var ahead = -facing.z
	var down = -facing.y
	for side in ["L", "R"]:
		var wide = facing.x * (-0.22 if side == "L" else 0.22)
		_point(skeleton, "Bip01 %s Thigh" % side, "Bip01 %s Calf" % side, (inverse * (ahead + down * 0.45 + wide)).normalized())
		_point(skeleton, "Bip01 %s Calf" % side, "Bip01 %s Foot" % side, (inverse * (down - ahead * 0.15)).normalized())
		_point(skeleton, "Bip01 %s UpperArm" % side, "Bip01 %s Forearm" % side, (inverse * (ahead * 0.7 + down * 0.7 + wide * 0.4)).normalized())
		_point(skeleton, "Bip01 %s Forearm" % side, "Bip01 %s Hand" % side, (inverse * (ahead + down * 0.1 - wide * 0.3)).normalized())


func _point(skeleton: Skeleton3D, bone_name: String, child_name: String, direction: Vector3) -> void:
	var bone = skeleton.find_bone(bone_name)
	var child = skeleton.find_bone(child_name)
	if bone < 0 or child < 0:
		return
	var from = skeleton.get_bone_global_pose(bone)
	var to = skeleton.get_bone_global_pose(child)
	from.basis = Basis(Quaternion((to.origin - from.origin).normalized(), direction)) * from.basis
	skeleton.set_bone_global_pose(bone, from)
