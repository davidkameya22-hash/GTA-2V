extends RefCounted
## Textured ground and roofing, painted at start-up and tiled in world space.

static var _cache: Dictionary = {}
static var _textures: Dictionary = {}

## kind: [metres covered by one tile, roughness, bump strength]
const KINDS = {
	"asphalt": [4.0, 0.92, 2.0],
	"paving": [2.4, 0.9, 3.0],
	"soil": [9.0, 1.0, 4.0],
	"iron": [1.6, 0.55, 5.0],
}


static func material(kind: String, color: Color) -> StandardMaterial3D:
	var key = kind + color.to_html()
	if not _cache.has(key):
		var spec: Array = KINDS[kind]
		var maps = _maps(kind)
		var m = StandardMaterial3D.new()
		# Bare soil is darker and redder than the flat colour it replaces.
		m.albedo_color = color.darkened(0.1) if kind == "soil" else color.lightened(0.1)
		m.albedo_texture = maps[0]
		m.roughness = spec[1]
		if maps[1] != null:
			m.normal_enabled = true
			m.normal_texture = maps[1]
		if kind == "iron":
			m.metallic = 0.35
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		var k = 1.0 / float(spec[0])
		m.uv1_scale = Vector3(k, k, k)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_cache[key] = m
	return _cache[key]


## [albedo, normal or null]
static func _maps(kind: String) -> Array:
	if _textures.has(kind):
		return _textures[kind]
	var phone = OS.has_feature("mobile")
	var size = 128 if phone else 256
	var noise = FastNoiseLite.new()
	noise.seed = hash(kind)
	noise.frequency = 0.03 * 256.0 / size
	noise.fractal_octaves = 4
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var albedo = Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	var height = Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for x in size:
		for y in size:
			var u = float(x) / size
			var v = float(y) / size
			# Sampled on a torus-like blend so that tiles meet without seams.
			var n = lerpf(lerpf(noise.get_noise_2d(x, y), noise.get_noise_2d(x - size, y), u),
				lerpf(noise.get_noise_2d(x, y - size), noise.get_noise_2d(x - size, y - size), u), v)
			var tone = 0.85 + n * 0.22
			var bump = 0.5 + n * 0.4
			if kind == "asphalt":
				var grit = rng.randf()
				tone += (grit - 0.5) * 0.22
				bump += (grit - 0.5) * 0.5
			elif kind == "paving":
				var row = int(v * 4.0)
				var seam = fposmod(u * 4.0 + (row % 2) * 0.5, 1.0) < 0.035 or fposmod(v * 4.0, 1.0) < 0.035
				tone += (rng.randf() - 0.5) * 0.1
				if seam:
					tone -= 0.28
					bump = 0.1
			elif kind == "soil":
				var pebble = rng.randf()
				if pebble > 0.985:
					tone += 0.2
					bump += 0.4
				tone += (pebble - 0.5) * 0.14
			else:
				var wave = sin(u * TAU * 8.0)
				tone = 0.86 + wave * 0.1 + n * 0.1 - clampf(n * 1.6, 0.0, 0.25)
				bump = 0.5 + wave * 0.5
			tone = clampf(tone, 0.0, 1.0)
			albedo.set_pixel(x, y, Color(tone, tone, tone))
			bump = clampf(bump, 0.0, 1.0)
			height.set_pixel(x, y, Color(bump, bump, bump))
	albedo.generate_mipmaps()
	var normal = null
	if not phone:
		height.bump_map_to_normal_map(float(KINDS[kind][2]))
		height.generate_mipmaps()
		normal = ImageTexture.create_from_image(height)
	_textures[kind] = [ImageTexture.create_from_image(albedo), normal]
	return _textures[kind]
