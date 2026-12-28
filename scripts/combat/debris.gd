extends MeshInstance3D
## A loose piece of bodywork: flies, spins, bounces, then disappears.

var velocity = Vector3.ZERO
var spin = Vector3.ZERO
var life: float = 9.0


func _ready() -> void:
	add_to_group("debris")


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if velocity == Vector3.ZERO:
		return
	velocity.y -= 16.0 * delta
	position += velocity * delta
	rotation += spin * delta
	if position.y < 0.08 and velocity.y < 0.0:
		position.y = 0.08
		velocity = Vector3(velocity.x * 0.6, -velocity.y * 0.35, velocity.z * 0.6)
		spin *= 0.6
		if velocity.length() < 0.8:
			velocity = Vector3.ZERO
