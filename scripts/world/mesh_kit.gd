extends RefCounted
## Shared materials, meshes and a batcher that draws many boxes in few draw calls.

static var _materials: Dictionary = {}
static var _flake_texture: ImageTexture


static var _grain: Dictionary = {}
static var _noise: NoiseTexture2D


## A matt surface with speckle and blotches laid over it in world space.
## Wall with a framed window every 2.4 m across and 3 m up, placed in world space.
static func facade(color: Color) -> StandardMaterial3D:
	var key = "facade|" + color.to_html()
	if not _materials.has(key):
		var rng = RandomNumberGenerator.new()
		rng.seed = hash(key)
		var image = Image.create_empty(96, 120, false, Image.FORMAT_RGB8)
		for x in 96:
			for y in 120:
				image.set_pixel(x, y, color.darkened(rng.randf() * 0.09 + (0.12 if y > 114 else 0.0)))
		image.fill_rect(Rect2i(19, 27, 58, 66), color.lightened(0.45))
		for y in range(30, 90):
			for x in range(22, 74):
				var sheen = 0.25 if (x + y) % 70 < 14 else 0.0
				image.set_pixel(x, y, Color("1d3044").lerp(Color("7fa3bd"), (90 - y) / 120.0 + sheen))
		image.fill_rect(Rect2i(46, 30, 4, 60), color.lightened(0.35))
		image.fill_rect(Rect2i(22, 52, 52, 3), color.lightened(0.35))
		image.fill_rect(Rect2i(16, 93, 64, 5), color.lightened(0.2))
		image.fill_rect(Rect2i(16, 98, 64, 3), color.darkened(0.45))
		image.generate_mipmaps()
		var m = StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(image)
		m.roughness = 0.75
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(1.0 / 2.4, 1.0 / 3.0, 1.0 / 2.4)
		var glow = Image.create_empty(96, 120, false, Image.FORMAT_RGB8)
		glow.fill_rect(Rect2i(22, 30, 52, 60), Color("ffcf7a") if rng.randf() < 0.75 else Color("9cc4ff"))
		glow.generate_mipmaps()
		m.emission_texture = ImageTexture.create_from_image(glow)
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission = Color.WHITE
		m.emission_energy_multiplier = 0.9
		_materials[key] = m
	return _materials[key]


static func set_windows(lit: bool) -> void:
	for key in _materials:
		if str(key).begins_with("facade|"):
			_materials[key].emission_enabled = lit


static func grain(color: Color) -> StandardMaterial3D:
	if not _grain.has(color):
		if _noise == null:
			var noise = FastNoiseLite.new()
			noise.frequency = 0.045
			noise.fractal_octaves = 5
			noise.fractal_gain = 0.7
			var ramp = Gradient.new()
			ramp.set_color(0, Color(0.66, 0.66, 0.66))
			ramp.set_color(1, Color(1, 1, 1))
			_noise = NoiseTexture2D.new()
			_noise.width = 256
			_noise.height = 256
			_noise.seamless = true
			_noise.noise = noise
			_noise.color_ramp = ramp
		var m = StandardMaterial3D.new()
		m.albedo_color = color.lightened(0.08)
		m.albedo_texture = _noise
		m.roughness = 0.95
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(0.22, 0.22, 0.22)
		_grain[color] = m
	return _grain[color]


static func material(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var key = "%s|%.2f" % [color.to_html(), emission]
	if not _materials.has(key):
		var m = StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.9
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if emission > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = emission
		_materials[key] = m
	return _materials[key]


static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh = BoxMesh.new()
	mesh.size = size
	return _instance(parent, mesh, pos, color)


static func sphere(parent: Node3D, radius: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	return _instance(parent, mesh, pos, color)


static func cylinder(parent: Node3D, top: float, bottom: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh = CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 1
	return _instance(parent, mesh, pos, color)


static func _instance(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


static func label(parent: Node3D, text: String, pos: Vector3, yaw: float, height: float, color: Color) -> Label3D:
	var l = Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = height / 64.0
	l.modulate = color
	l.outline_size = 8
	l.position = pos
	l.rotation.y = yaw
	l.double_sided = false
	parent.add_child(l)
	return l


## Metallic car paint: fine flake texture, sharp reflections, bright edges.
static func paint(color: Color) -> StandardMaterial3D:
	var key = "paint|" + color.to_html()
	if not _materials.has(key):
		var m = glossy(color, 0.65, 0.16).duplicate()
		m.albedo_texture = _flakes()
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(3, 3, 3)
		m.rim_enabled = true
		m.rim = 0.35
		_materials[key] = m
	return _materials[key]


static func glossy(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var key = "gloss|%s|%.2f|%.2f" % [color.to_html(), metallic, roughness]
	if not _materials.has(key):
		var m = StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic = metallic
		m.metallic_specular = 0.8
		m.roughness = roughness
		_materials[key] = m
	return _materials[key]


static func _flakes() -> ImageTexture:
	if _flake_texture == null:
		var rng = RandomNumberGenerator.new()
		rng.seed = 5
		var image = Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
		for x in 64:
			for y in 64:
				var v = rng.randf_range(0.82, 1.0)
				image.set_pixel(x, y, Color(v, v, v))
		image.generate_mipmaps()
		_flake_texture = ImageTexture.create_from_image(image)
	return _flake_texture


static func capsule(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh = CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 3
	return _instance(parent, mesh, pos, color)
