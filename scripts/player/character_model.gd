extends Node3D
## A character facing -Z: a realistic skinned person, or a jointed fallback body.

const Kit = preload("res://scripts/world/mesh_kit.gd")
const Slot = preload("res://scripts/world/model_slot.gd")
const Person = preload("res://scripts/world/person.gd")
const AimModifier = preload("res://scripts/world/aim_modifier.gd")
const Guns = preload("res://scripts/combat/gun_models.gd")

## Emitted each time a foot lands.
signal footstep

var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _arms: Array = []
var _elbows: Array = []
var _legs: Array = []
var _knees: Array = []
var _phase: float = 0.0
var _clock: float = 0.0
var _land: float = 0.0
var _was_air: bool = false
var _offset: float = 0.0
## Raises the right arm to point a weapon.
var aiming: bool = false
var _gun: Node3D
## Set when a rigged GLB stands in for the built-in body.
var _player: AnimationPlayer
var _clips: Dictionary = {}
var _stride: float = 0.0
var _skeleton: Skeleton3D
var _aim
var dead: bool = false
var riding: bool = false
## "punch", "eat", "draw" or "".
var gesture_name: String = ""
var _gesture_time: float = 0.0
var _gesture_length: float = 1.0
var _weapon_id: String = ""
var _fall: Tween


func build(look: Dictionary, outfit_index: int = 0) -> void:
	for c in get_children():
		c.queue_free()
	_arms = []
	_elbows = []
	_legs = []
	_knees = []
	_offset = float(get_instance_id() % 628) / 100.0
	_hips = null
	_gun = null
	_player = null
	_skeleton = null
	_aim = null
	_weapon_id = ""
	dead = false
	gesture_name = ""
	var slot = str(look.get("model", "pedestrian"))
	if _use_model(slot) or _use_person(slot):
		return
	var outfits: Array = look["outfits"]
	var o: Dictionary = outfits[clampi(outfit_index, 0, outfits.size() - 1)]
	var skin = Color(str(look["skin"]))
	var top = Color(str(o["top"]))
	var legs = Color(str(o["legs"]))
	var shoes = Color(str(o["shoes"]))
	var hair = Color(str(look["hair_color"]))
	_hips = _joint(self, Vector3(0, 0.95, 0))
	_torso = _joint(_hips, Vector3.ZERO)
	Kit.capsule(_torso, 0.21, 0.74, Vector3(0, 0.33, 0), top).scale = Vector3(1.2, 1.0, 0.78)
	if str(o.get("stripe", "")) != "":
		for y in [0.2, 0.42]:
			Kit.box(_torso, Vector3(0.5, 0.06, 0.3), Vector3(0, y, 0), Color(str(o["stripe"])))
	if look.get("chain", false):
		Kit.box(_torso, Vector3(0.22, 0.04, 0.02), Vector3(0, 0.52, -0.155), Color("f0c33c"))
		Kit.box(_torso, Vector3(0.07, 0.09, 0.02), Vector3(0, 0.46, -0.155), Color("f0c33c"))
	Kit.box(_torso, Vector3(0.12, 0.08, 0.12), Vector3(0, 0.68, 0), skin)
	var head = _joint(_torso, Vector3(0, 0.86, 0))
	_head = head
	Kit.sphere(head, 0.17, Vector3.ZERO, skin)
	for x in [-0.06, 0.06]:
		Kit.box(head, Vector3(0.04, 0.025, 0.02), Vector3(x, 0.02, -0.165), Color("120c0a"))
	Kit.box(head, Vector3(0.08, 0.02, 0.02), Vector3(0, -0.07, -0.155), skin.darkened(0.45))
	match str(look["hair"]):
		"short":
			Kit.sphere(head, 0.165, Vector3(0, 0.055, 0.025), hair)
		"cap":
			Kit.cylinder(head, 0.14, 0.18, 0.13, Vector3(0, 0.12, 0.01), hair)
		"braids":
			Kit.sphere(head, 0.168, Vector3(0, 0.05, 0.03), hair)
			for i in 7:
				var a = -1.5 + i * 0.5
				Kit.box(head, Vector3(0.035, 0.28, 0.035), Vector3(sin(a) * 0.16, -0.06, cos(a) * 0.14), hair)
	if str(look.get("glasses", "")) != "":
		Kit.box(head, Vector3(0.24, 0.05, 0.03), Vector3(0, 0.025, -0.175), Color(str(look["glasses"])))
	if look.get("beard", false):
		Kit.box(head, Vector3(0.18, 0.07, 0.06), Vector3(0, -0.12, -0.11), hair)
	for side in [-1.0, 1.0]:
		var arm = _joint(_torso, Vector3(side * 0.31, 0.6, 0))
		Kit.capsule(arm, 0.072, 0.38, Vector3(0, -0.14, 0), top)
		var elbow = _joint(arm, Vector3(0, -0.3, 0))
		Kit.capsule(elbow, 0.055, 0.32, Vector3(0, -0.13, 0), skin)
		Kit.box(elbow, Vector3(0.1, 0.1, 0.08), Vector3(0, -0.31, 0), skin.darkened(0.08))
		_arms.append(arm)
		_elbows.append(elbow)
		var leg = _joint(_hips, Vector3(side * 0.13, 0, 0))
		Kit.capsule(leg, 0.103, 0.54, Vector3(0, -0.21, 0), legs)
		var knee = _joint(leg, Vector3(0, -0.43, 0))
		Kit.capsule(knee, 0.087, 0.52, Vector3(0, -0.21, 0), legs)
		Kit.box(knee, Vector3(0.2, 0.11, 0.32), Vector3(0, -0.47, -0.05), shoes)
		_legs.append(leg)
		_knees.append(knee)


## Uses assets/models/characters/<slot>.glb if it has at least idle and walk
## animations. An unrigged model would slide about like a statue, so it is refused.
func _use_model(slot: String) -> bool:
	if not Slot.exists("characters", slot):
		return false
	var model = Slot.create("characters", slot)
	var players = model.find_children("*", "AnimationPlayer", true, false)
	_clips = {}
	if not players.is_empty():
		for clip in players[0].get_animation_list():
			for key in ["idle", "walk", "run", "jump", "dance", "talk", "wave"]:
				if key in str(clip).to_lower() and not _clips.has(key):
					_clips[key] = clip
	if not (_clips.has("idle") and _clips.has("walk")):
		push_warning("Model '%s' needs idle and walk animations; using the built-in body." % slot)
		model.free()
		return false
	_player = players[0]
	for key in _clips:
		if key != "jump":
			_player.get_animation(_clips[key]).loop_mode = Animation.LOOP_LINEAR
	Slot.fit(self, model, slot, 1, 1.8)
	_player.play(_clips["idle"])
	return true


## A realistic body from assets/people/.
func _use_person(slot: String) -> bool:
	if slot == "pedestrian":
		slot = Person.PEDESTRIANS[get_instance_id() % Person.PEDESTRIANS.size()]
	var person = Person.create(slot)
	if person.is_empty():
		return false
	Person.fit(self, person)
	_player = person["player"]
	_skeleton = person["skeleton"]
	_clips = {}
	for key in _player.get_animation_list():
		_clips[str(key)] = str(key)
	_player.play("idle")
	# Stop a crowd moving in step.
	_player.seek(_offset)
	return true


func _play_clip(delta: float, speed: float, state: String) -> void:
	var want = "idle"
	if state == "air":
		want = "jump"
	elif state == "dance" and not _clips.has("dance"):
		want = "wave"
	elif state != "move":
		want = state
	elif speed > 2.5:
		want = "run"
	elif speed > 0.2:
		want = "walk"
	if not _clips.has(want):
		want = "walk" if speed > 0.2 else "idle"
	# Match the legs to the ground speed to limit foot sliding.
	var pace = 1.0
	if want == "walk":
		pace = clampf(speed / 1.4, 0.7, 1.8)
	elif want == "run":
		pace = clampf(speed / 3.1, 0.8, 1.8)
	_player.speed_scale = pace
	if _player.current_animation != _clips[want]:
		_player.play(_clips[want], 0.2)
	if state == "move" and speed > 0.2:
		_stride += delta * speed
		if _stride > 1.2:
			_stride = 0.0
			footstep.emit()


func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var n = Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


## Puts a weapon in the right hand, or hides it.
func show_gun(value: bool, id: String = "pistol") -> void:
	aiming = value and id != "whip"
	var drew = value and (_gun == null or not _gun.visible or _weapon_id != id)
	if value and _gun == null:
		_gun = Node3D.new()
		if _skeleton:
			add_child(_gun)
			_ensure_modifier()
		elif _player:
			add_child(_gun)
			_gun.position = Vector3(0.25, 1.3, -0.45)
		else:
			_elbows[1].add_child(_gun)
			_gun.position = Vector3(0, -0.33, 0)
			_gun.rotation.x = -PI / 2
	if value and _weapon_id != id:
		for old in _gun.get_children():
			old.queue_free()
		_gun.add_child(Guns.build(id))
		_weapon_id = id
	if _gun:
		_gun.visible = value
	if drew:
		gesture("draw", 0.3)


## Sits astride a bike with hands out to the bars.
func set_riding(value: bool) -> void:
	riding = value
	if _skeleton:
		if _aim == null:
			_aim = AimModifier.new()
			_aim.character = self
			_skeleton.add_child(_aim)
	elif _hips:
		for i in 2:
			_legs[i].rotation.x = 1.25 if value else 0.0
			_knees[i].rotation.x = -1.35 if value else 0.0
			_arms[i].rotation.x = 0.9 if value else 0.0
			_elbows[i].rotation.x = 0.35 if value else 0.15


func gesture(kind: String, seconds: float) -> void:
	gesture_name = kind
	_gesture_length = seconds
	_gesture_time = 0.0
	if _skeleton:
		_ensure_modifier()


func gesture_progress() -> float:
	return clampf(_gesture_time / _gesture_length, 0.0, 1.0)


func _ensure_modifier() -> void:
	if _aim == null:
		_aim = AimModifier.new()
		_aim.character = self
		_aim.gun = _gun
		_skeleton.add_child(_aim)
	_aim.gun = _gun


## Knees go, then the body topples and lies still.
func die(backwards: bool = true) -> void:
	if dead:
		return
	dead = true
	gesture_name = ""
	if _gun:
		_gun.visible = false
	if _player:
		_player.pause()
	var way = 1.0 if backwards else -1.0
	if not is_inside_tree():
		rotation.x = way * PI / 2
		return
	_fall = create_tween()
	_fall.tween_property(self, "position:y", -0.12, 0.18)
	_fall.tween_property(self, "rotation:x", way * PI / 2, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_fall.parallel().tween_property(self, "rotation:z", randf_range(-0.3, 0.3), 0.45)
	_fall.parallel().tween_property(self, "position:y", 0.16, 0.45)


func revive() -> void:
	dead = false
	if _fall:
		_fall.kill()
	rotation = Vector3.ZERO
	position.y = 0.0
	if _player:
		_player.play("idle")


## Name of the clip playing on a skinned body, or "" for the jointed one.
func clip() -> String:
	return str(_player.current_animation) if _player else ""


## Current bend of the left knee and height of the hips, for tests.
func pose_sample() -> Vector2:
	if _skeleton:
		var thigh = _skeleton.find_bone("Bip01 L Thigh")
		var calf = _skeleton.find_bone("Bip01 L Calf")
		var foot = _skeleton.find_bone("Bip01 L Foot")
		var a = _skeleton.get_bone_global_pose(thigh).origin
		var b = _skeleton.get_bone_global_pose(calf).origin
		var c = _skeleton.get_bone_global_pose(foot).origin
		return Vector2(-(b - a).angle_to(c - b), 1.0)
	if _hips == null:
		return Vector2.ZERO
	return Vector2(_knees[0].rotation.x, _hips.position.y)


## state: "move" (idle, walk, run), "air", "dance", "talk" or "wave".
## Positive X rotation swings a limb forwards; knees bend negative, elbows positive.
func animate(delta: float, speed: float, state: String = "move") -> void:
	if dead:
		return
	if gesture_name != "":
		_gesture_time += delta
		if _gesture_time >= _gesture_length:
			gesture_name = ""
	if _player:
		_play_clip(delta, speed, state)
		return
	if _hips == null:
		return
	_clock += delta
	var t = _clock + _offset
	# [left, right] for each limb joint.
	var arm = [0.0, 0.0]
	var elbow = [0.15, 0.15]
	var leg = [0.0, 0.0]
	var knee = [-0.04, -0.04]
	var spread = [0.08, 0.08]
	var bob = 0.0
	var lean = Vector3.ZERO
	var look = Vector2.ZERO
	var shift = 0.0

	if state == "air":
		_was_air = true
		arm = [1.1, 0.7]
		elbow = [0.9, 0.9]
		leg = [0.9, -0.15]
		knee = [-1.3, -0.7]
		lean.x = -0.12
	else:
		if _was_air:
			_was_air = false
			_land = 0.22
			footstep.emit()
		if state == "dance":
			# Three routines on a shared beat, changing every four seconds.
			var beat = _clock * TAU * 1.8
			var a = sin(beat)
			var b = sin(beat * 0.5)
			match int(_clock / 4.0) % 3:
				0:
					arm = [1.7 + a * 0.9, 1.7 - a * 0.9]
					elbow = [1.1 - a * 0.6, 1.1 + a * 0.6]
					leg = [0.25 + b * 0.25, 0.25 - b * 0.25]
					knee = [-0.55 - absf(a) * 0.35, -0.55 - absf(a) * 0.35]
					spread = [0.45, 0.45]
					bob = -0.1 - absf(a) * 0.08
					lean = Vector3(0, b * 0.5, 0)
				1:
					arm = [1.2 + sin(beat) * 0.35, 1.2 + cos(beat) * 0.35]
					elbow = [1.5 + cos(beat) * 0.4, 1.5 + sin(beat) * 0.4]
					leg = [0.8, 0.8]
					knee = [-1.45 - a * 0.2, -1.45 + a * 0.2]
					spread = [0.55, 0.55]
					bob = -0.33 - a * 0.05
					lean = Vector3(-0.3, b * 0.3, a * 0.12)
					shift = b * 0.12
				_:
					var up_left = b > 0.0
					arm = [2.6 if up_left else 0.3, 0.3 if up_left else 2.6]
					elbow = [0.5 + absf(a) * 0.5, 0.5 + absf(a) * 0.5]
					leg = [maxf(0.0, b) * 0.9, maxf(0.0, -b) * 0.9]
					knee = [-0.2 - maxf(0.0, b) * 1.1, -0.2 - maxf(0.0, -b) * 1.1]
					spread = [0.3, 0.3]
					bob = -absf(a) * 0.1
					lean = Vector3(0, a * 0.2, b * 0.28)
					shift = -b * 0.16
			look = Vector2(a * 0.12, -lean.y * 0.6)
		elif speed > 0.2:
			var run = clampf((speed - 2.0) / 5.0, 0.0, 1.0)
			var before = sin(_phase)
			# Cadence follows distance travelled, which limits foot sliding.
			_phase = fposmod(_phase + delta * TAU * speed / lerpf(1.5, 3.2, run), TAU)
			var s = sin(_phase)
			var c = cos(_phase)
			if (before < 0.0) != (s < 0.0):
				footstep.emit()
			var swing = lerpf(0.5, 0.95, run)
			var lift = lerpf(0.9, 1.7, run)
			leg = [s * swing + run * 0.15, -s * swing + run * 0.15]
			knee = [-0.08 - maxf(0.0, c) * lift, -0.08 - maxf(0.0, -c) * lift]
			arm = [-s * lerpf(0.4, 1.0, run), s * lerpf(0.4, 1.0, run)]
			elbow = [lerpf(0.3, 1.5, run) - s * 0.25, lerpf(0.3, 1.5, run) + s * 0.25]
			bob = (c * c - 0.6) * lerpf(0.06, 0.13, run)
			lean = Vector3(-run * 0.28, s * lerpf(0.08, 0.18, run), c * 0.03)
			look = Vector2(run * 0.18, -lean.y * 0.8)
		else:
			# Breathing, slow weight shift and the occasional look around.
			bob = sin(t * 2.1) * 0.008
			shift = sin(t * 0.55) * 0.035
			lean = Vector3(sin(t * 2.1) * 0.012, 0, -shift * 0.6)
			arm = [0.04 * sin(t * 1.3), -0.04 * sin(t * 1.3)]
			knee = [-0.04 - maxf(0.0, shift) * 3.0, -0.04 - maxf(0.0, -shift) * 3.0]
			look = Vector2(sin(t * 0.7) * 0.06, sin(t * 0.31) * sin(t * 0.13) * 0.9)
			if state == "talk":
				arm = [0.45 + sin(t * 3.1) * 0.3, 0.3 + sin(t * 2.3) * 0.4]
				elbow = [1.1 + sin(t * 4.0) * 0.4, 1.0 + cos(t * 3.3) * 0.5]
				look = Vector2(sin(t * 4.5) * 0.08, sin(t * 1.4) * 0.2)
			elif state == "wave":
				arm[1] = 2.7
				elbow[1] = 0.5 + sin(t * 10.0) * 0.55
				spread[1] = 0.35

	if _land > 0.0:
		_land -= delta
		var squat = sin(clampf(_land / 0.22, 0.0, 1.0) * PI)
		bob -= squat * 0.18
		for i in 2:
			leg[i] += squat * 0.55
			knee[i] -= squat * 1.1
		lean.x -= squat * 0.25

	if gesture_name == "punch":
		arm[1] = 1.6 * sin(gesture_progress() * PI)
		elbow[1] = 0.1
	elif gesture_name == "eat":
		arm[1] = 0.5
		elbow[1] = 2.2 + 0.15 * sin(gesture_progress() * 30.0)
	if aiming:
		arm[1] = 1.55
		elbow[1] = 0.05
		spread[1] = 0.02

	var k = minf(1.0, delta * 18.0)
	for i in 2:
		var side = -1.0 if i == 0 else 1.0
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, arm[i], k)
		_arms[i].rotation.z = lerpf(_arms[i].rotation.z, side * spread[i], k)
		_elbows[i].rotation.x = lerpf(_elbows[i].rotation.x, elbow[i], k)
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, leg[i], k)
		_legs[i].rotation.z = lerpf(_legs[i].rotation.z, side * maxf(0.0, spread[i] - 0.1) * 0.6, k)
		_knees[i].rotation.x = lerpf(_knees[i].rotation.x, knee[i], k)
	_torso.rotation = _torso.rotation.lerp(lean, k)
	_head.rotation.x = lerpf(_head.rotation.x, look.x, k)
	_head.rotation.y = lerpf(_head.rotation.y, look.y, k)
	_hips.position.x = lerpf(_hips.position.x, shift, k)
	_hips.position.y = lerpf(_hips.position.y, 0.95 + bob, k)
