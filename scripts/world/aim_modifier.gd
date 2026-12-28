extends SkeletonModifier3D
## Poses the right arm on top of whatever clip is playing (aiming, drawing,
## punching, eating) and keeps what is held in the hand.

var character: Node3D
var gun: Node3D


func _process_modification() -> void:
	var skeleton = get_skeleton()
	# Skeleton modifiers can be evaluated during teardown as well as during
	# normal animation. Character/gun references may already have been freed.
	if not is_instance_valid(skeleton) or not is_instance_valid(character):
		return
	var holding = is_instance_valid(gun) and gun.visible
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
	if is_instance_valid(gun) and is_instance_valid(skeleton):
		gun.global_position = skeleton.global_transform * skeleton.get_bone_global_pose(hand).origin - facing.z * 0.06
