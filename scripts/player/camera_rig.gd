extends Node3D
## Smooth orbit camera for walking and driving, with wall avoidance.

var camera: Camera3D
var target
var yaw: float = 0.0
var pitch: float = -0.28
var _focus = Vector3.ZERO
var _idle_look: float = 0.0
var _shake: float = 0.0
## Shift over the shoulder while a gun is out.
var aiming: bool = false
## Distance setting chosen with the camera button.
var view: int = 0
const VIEWS = [1.0, 1.45, 0.72]


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 68.0
	camera.far = float(Settings.preset()["far"])
	add_child(camera)
	camera.make_current()


func look(relative: Vector2) -> void:
	yaw = wrapf(yaw - relative.x * 0.0045 * Settings.mouse_sensitivity, -PI, PI)
	pitch = clampf(pitch - relative.y * 0.0035 * Settings.mouse_sensitivity, -1.2, 0.35)
	_idle_look = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative)


func shake(amount: float) -> void:
	_shake = minf(0.35, _shake + amount)


func snap() -> void:
	if is_instance_valid(target) and is_instance_valid(camera):
		_focus = target.global_position
		_place(1.0)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or not is_instance_valid(camera):
		return
	_idle_look += delta
	var stick = Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > 0.2:
		look(stick * 600.0 * delta)
	# Behind a moving vehicle the camera drifts back into place.
	if target.is_in_group("vehicle") and _idle_look > 1.2 and target.speed() > 2.0:
		yaw = lerp_angle(yaw, target.rotation.y, minf(1.0, delta * 3.0))
		pitch = lerpf(pitch, -0.22, minf(1.0, delta * 2.0))
	_focus = _focus.lerp(target.global_position, minf(1.0, delta * 18.0))
	_place(delta)


func _place(delta: float) -> void:
	if not is_instance_valid(target) or not is_instance_valid(camera):
		return
	var is_vehicle = target.is_in_group("vehicle")
	var distance = float(target.spec.get("view", 8.5)) if is_vehicle else 4.6
	distance *= VIEWS[view]
	var pivot = _focus + Vector3(0, 2.0 if is_vehicle else 1.6, 0)
	if aiming and not is_vehicle:
		pivot += Basis(Vector3.UP, yaw) * Vector3(0.7, 0.1, 0)
		distance = 3.2
	var wanted = pivot + Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3(0, 0, distance)
	var query = PhysicsRayQueryParameters3D.create(pivot, wanted, 1)
	var hit = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		wanted = pivot.lerp(hit["position"], 0.9)
	wanted.y = maxf(wanted.y, 0.4)
	camera.global_position = wanted
	if wanted.distance_to(pivot) > 0.05:
		camera.look_at(pivot, Vector3.UP)
	# The lens widens with speed and jolts on impact.
	var pace = absf(target.speed()) if is_vehicle else Vector2(target.velocity.x, target.velocity.z).length()
	var fov = 68.0 + clampf((pace - 5.0) * (0.6 if is_vehicle else 2.0), 0.0, 14.0)
	if not Settings.layer("motion"):
		fov = 68.0
		_shake = 0.0
	camera.fov = lerpf(camera.fov, fov, minf(1.0, delta * 4.0))
	_shake = maxf(0.0, _shake - delta * 0.9)
	camera.h_offset = randf_range(-_shake, _shake)
	camera.v_offset = randf_range(-_shake, _shake)
