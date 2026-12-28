extends RefCounted
## Short-lived tracers, muzzle flashes and explosions.

const Kit = preload("res://scripts/world/mesh_kit.gd")
const Debris = preload("res://scripts/combat/debris.gd")

static var _puff: GradientTexture2D


static func tracer(parent: Node3D, from: Vector3, to: Vector3) -> void:
	var length = from.distance_to(to)
	if length < 0.5 or not Settings.layer("effects"):
		return
	var line = Kit.box(parent, Vector3(0.035, 0.035, length), (from + to) / 2.0, Color.WHITE)
	line.material_override = Kit.material(Color("ffd66b"), 3.0)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dir = (to - from).normalized()
	line.look_at_from_position(line.position, to, Vector3.RIGHT if absf(dir.y) > 0.98 else Vector3.UP)
	_expire(line, 0.06)
	var flash = Kit.sphere(parent, 0.12, from, Color.WHITE)
	flash.material_override = Kit.material(Color("ffb02e"), 4.0)
	_expire(flash, 0.05)


## Flash, fireball, rolling smoke, sparks, shockwave and a scorch mark.
static func explosion(parent: Node3D, at: Vector3, radius: float) -> void:
	var light = OmniLight3D.new()
	light.light_color = Color("ff9a2e")
	light.omni_range = radius * 3.0
	light.light_energy = 6.0
	parent.add_child(light)
	light.position = at + Vector3(0, 1, 0)
	var fade = light.create_tween()
	fade.tween_property(light, "light_energy", 0.0, 0.5)
	fade.tween_callback(light.queue_free)
	_burst(parent, at, 26, 0.7, radius * 0.45, radius * 1.4, Vector3(0, 2, 0),
		[Color(1, 0.95, 0.7, 1), Color(1, 0.45, 0.05, 0.9), Color(0.25, 0.08, 0.03, 0.0)], true)
	_burst(parent, at, 18, 2.6, radius * 0.6, radius * 0.6, Vector3(0, 2.5, 0),
		[Color(0.16, 0.14, 0.13, 0.0), Color(0.15, 0.14, 0.13, 0.75), Color(0.3, 0.3, 0.3, 0.0)], false)
	_burst(parent, at, 40, 1.1, 0.16, radius * 3.0, Vector3(0, -14, 0),
		[Color(1, 0.9, 0.5, 1), Color(1, 0.55, 0.1, 1), Color(1, 0.3, 0, 0)], true)
	var ring = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	ring.mesh = torus
	var haze = StandardMaterial3D.new()
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.albedo_color = Color(1.0, 0.85, 0.6, 0.6)
	ring.material_override = haze
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)
	ring.position = at
	var grow = ring.create_tween().set_parallel()
	grow.tween_property(ring, "scale", Vector3(radius, radius * 0.3, radius) * 1.3, 0.35)
	grow.tween_property(haze, "albedo_color:a", 0.0, 0.35)
	grow.chain().tween_callback(ring.queue_free)
	if at.y < 3.0:
		var scorch = Kit.cylinder(parent, radius * 0.55, radius * 0.55, 0.01, Vector3(at.x, 0.085, at.z), Color(0.04, 0.03, 0.02, 0.7))
		_expire(scorch, 30.0)
	debris(parent, at, Color("26262a"), 14, radius * 1.4)


static func debris(parent: Node3D, at: Vector3, color: Color, count: int, speed: float) -> void:
	if not Settings.layer("effects") or not parent.is_inside_tree() or parent.get_tree().get_nodes_in_group("debris").size() > 110:
		return
	for i in count:
		var piece = Debris.new()
		var mesh = BoxMesh.new()
		mesh.size = Vector3(randf_range(0.08, 0.5), randf_range(0.03, 0.12), randf_range(0.08, 0.4))
		piece.mesh = mesh
		piece.material_override = Kit.paint(color) if i % 3 != 0 else Kit.material(Color("15151a"))
		parent.add_child(piece)
		piece.position = at + Vector3(randf_range(-0.6, 0.6), randf_range(0.0, 0.6), randf_range(-0.6, 0.6))
		piece.velocity = Vector3(randf_range(-1, 1), randf_range(0.3, 1.2), randf_range(-1, 1)) * speed * randf_range(0.4, 1.0)
		piece.spin = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))


## A burning wreck: flames and black smoke for a while.
static func fire(parent: Node3D, at: Vector3, seconds: float) -> void:
	var flames = _burst(parent, at, 18, 0.7, 0.9, 1.2, Vector3(0, 3, 0),
		[Color(1, 0.8, 0.3, 0.9), Color(1, 0.35, 0.02, 0.8), Color(0.2, 0.05, 0, 0)], true, false)
	var smoke = _burst(parent, at + Vector3(0, 1, 0), 16, 3.0, 1.6, 0.8, Vector3(0.4, 2.2, 0),
		[Color(0.08, 0.08, 0.08, 0.0), Color(0.1, 0.1, 0.1, 0.65), Color(0.35, 0.35, 0.35, 0.0)], false, false)
	for node in [flames, smoke]:
		_expire(node, seconds)


static func _burst(parent: Node3D, at: Vector3, amount: int, life: float, size: float, speed: float,
		pull: Vector3, colours: Array, additive: bool, once: bool = true) -> CPUParticles3D:
	var p = CPUParticles3D.new()
	var quad = QuadMesh.new()
	quad.size = Vector2(size, size) * 2.0
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _soft()
	quad.material = mat
	p.mesh = quad
	p.amount = amount
	p.lifetime = life
	p.one_shot = once
	p.explosiveness = 0.95 if once else 0.0
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 180.0 if once else 25.0
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.damping_min = speed * 0.6
	p.damping_max = speed
	p.gravity = pull
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var ramp = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	ramp.colors = PackedColorArray(colours)
	p.color_ramp = ramp
	parent.add_child(p)
	p.position = at
	p.emitting = true
	if once:
		_expire(p, life + 0.3)
	return p


static func _soft() -> GradientTexture2D:
	if _puff == null:
		var ramp = Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 1))
		ramp.set_color(1, Color(1, 1, 1, 0))
		_puff = GradientTexture2D.new()
		_puff.gradient = ramp
		_puff.fill = GradientTexture2D.FILL_RADIAL
		_puff.fill_from = Vector2(0.5, 0.5)
		_puff.fill_to = Vector2(1.0, 0.5)
	return _puff


static func _expire(node: Node3D, seconds: float) -> void:
	var tween = node.create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(node.queue_free)
