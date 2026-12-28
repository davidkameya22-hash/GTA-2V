extends CharacterBody3D
## Third-person on-foot controller.

const Model = preload("res://scripts/player/character_model.gd")
const Kit = preload("res://scripts/world/mesh_kit.gd")

var model
var camera_rig
var health: float = 100.0
var stamina: float = 100.0
var armor: float = 0.0
var walk_speed: float = 4.6
var driving: bool = false
var frozen: bool = false
var dancing: bool = false
var carrying: bool = false
var armed: bool = false
var held: String = "pistol"
var _dust: CPUParticles3D


func setup(look: Dictionary, outfit_index: int) -> void:
	walk_speed = float(look.get("walk", 4.6))
	collision_layer = 2
	collision_mask = 1 | 4 | 8
	var shape = CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.8
	var col = CollisionShape3D.new()
	col.shape = shape
	col.position.y = 0.9
	add_child(col)
	model = Model.new()
	add_child(model)
	model.build(look, outfit_index)
	model.footstep.connect(func(): Sfx.play("step", -8.0))
	_dust = CPUParticles3D.new()
	var puff = SphereMesh.new()
	puff.radius = 0.09
	puff.height = 0.18
	puff.radial_segments = 6
	puff.rings = 3
	puff.material = Kit.material(Color(0.78, 0.66, 0.5, 0.45))
	_dust.mesh = puff
	_dust.amount = 14
	_dust.lifetime = 0.5
	_dust.local_coords = false
	_dust.gravity = Vector3(0, 0.6, 0)
	_dust.position.y = 0.08
	_dust.emitting = false
	add_child(_dust)
	add_to_group("road_obstacle")


## Armour takes the hit first.
func hurt(amount: float) -> void:
	var soaked = minf(armor, amount)
	armor -= soaked
	health = maxf(0.0, health - (amount - soaked))


func set_driving(value: bool) -> void:
	driving = value
	dancing = false
	visible = not value
	if value:
		set_armed(false)
	_dust.emitting = false
	collision_layer = 0 if value else 2
	collision_mask = 0 if value else (1 | 4 | 8)
	velocity = Vector3.ZERO


func set_armed(value: bool) -> void:
	armed = value
	dancing = false
	model.show_gun(value, held)
	if camera_rig:
		camera_rig.aiming = value and held != "whip"


func _physics_process(delta: float) -> void:
	if driving:
		return
	var input = Vector2.ZERO
	if not frozen:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var yaw = 0.0
	if camera_rig:
		yaw = camera_rig.yaw
	var dir = Basis(Vector3.UP, yaw) * Vector3(input.x, 0, input.y)
	var sprinting = not carrying and not frozen and Input.is_action_pressed("sprint") and input.length() > 0.1 and stamina > 1.0
	# Heavy sacks and crates change the movement profile: no sprinting and a slower, deliberate walk.
	var speed = walk_speed * (0.62 if carrying else (1.75 if sprinting else 1.0))
	stamina = clampf(stamina + (-18.0 if sprinting else 12.0) * delta, 0.0, 100.0)
	health = minf(100.0, health + delta * 0.5)
	velocity.x = move_toward(velocity.x, dir.x * speed, 40.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, 40.0 * delta)
	if is_on_floor():
		if not frozen and Input.is_action_just_pressed("jump"):
			velocity.y = 6.0
	else:
		velocity.y -= 18.0 * delta
	if not frozen and Input.is_action_just_pressed("dance"):
		dancing = not dancing
	if input.length() > 0.1:
		dancing = false
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), minf(1.0, delta * 12.0))
	if armed and held != "whip":
		model.rotation.y = yaw
	move_and_slide()
	_dust.emitting = sprinting and is_on_floor() and Settings.layer("effects")
	var state = "move"
	if not is_on_floor():
		state = "air"
	elif dancing:
		state = "dance"
	model.animate(delta, Vector2(velocity.x, velocity.z).length(), state)
