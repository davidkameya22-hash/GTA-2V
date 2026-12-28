extends Node3D
## Countryside beyond the city: mountain ring, forest, airstrip and tree meshes.

const Kit = preload("res://scripts/world/mesh_kit.gd")
const StreetProps = preload("res://scripts/world/street_props.gd")

const ROAD_LINES = [-265.0, -200.0, -165.0, -80.0, 0.0, 80.0, 165.0, 200.0, 265.0]
const RUNWAY = Rect2(-150, -214, 300, 18)
const LEAVES = {"green": Color("4f8a34"), "jacaranda": Color("8a62c8"), "acacia": Color("6f8a32")}

static var _trees: Dictionary = {}
static var _leaf_texture: ImageTexture

## Rects the district already built on, so no tree grows through a wall.
var occupied: Array = []
var body: StaticBody3D
var trees_built: int = 0
var tree_colliders_built: int = 0

signal build_completed


func _ready() -> void:
	_mountains()
	_airstrip()
	await get_tree().process_frame
	await _forest()
	build_completed.emit()


func _mountains() -> void:
	var noise = FastNoiseLite.new()
	noise.seed = 31
	noise.frequency = 0.008
	noise.fractal_octaves = 5
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around = 128
	var deep = 10
	var rows: Array = []
	var tints: Array = []
	for j in deep + 1:
		var row: Array = []
		var colours: Array = []
		var k = float(j) / deep
		for i in around:
			var a = i * TAU / around
			var at = Vector3(cos(a), 0, sin(a)) * lerpf(330.0, 620.0, k)
			var n = noise.get_noise_2d(at.x, at.z)
			var ridge = 1.0 - absf(noise.get_noise_2d(at.z * 2.0, at.x * 2.0))
			at.y = sin(k * PI) * maxf(6.0, 34.0 + n * 90.0) * (0.45 + ridge * ridge * 0.75)
			row.append(at)
			var rock = clampf((at.y - 26.0) / 30.0 + noise.get_noise_2d(at.x * 6.0, at.z * 6.0), 0.0, 1.0)
			var shade = 0.85 + noise.get_noise_2d(at.x * 9.0, at.z * 9.0) * 0.4
			colours.append(Color("46652e").lerp(Color("8a7563"), rock) * shade)
		rows.append(row)
		tints.append(colours)
	for j in deep:
		for i in around:
			var n = (i + 1) % around
			for c in [[j, i], [j + 1, i], [j + 1, n], [j, i], [j + 1, n], [j, n]]:
				st.set_color(tints[c[0]][c[1]])
				st.add_vertex(rows[c[0]][c[1]])
	st.generate_normals()
	var node = MeshInstance3D.new()
	node.mesh = st.commit()
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _airstrip() -> void:
	var mid = RUNWAY.get_center()
	Kit.box(self, Vector3(RUNWAY.size.x, 0.04, RUNWAY.size.y), Vector3(mid.x, 0.02, mid.y), Color("34343a"))
	var x = -140.0
	while x <= 140.0:
		Kit.box(self, Vector3(6, 0.02, 0.5), Vector3(x, 0.05, mid.y), Color("e8e4d8"))
		x += 14.0
	Kit.box(self, Vector3(20, 7, 12), Vector3(120, 3.5, -228), Color("8fa3b5"))
	_solid(Vector3(20, 7, 12), Vector3(120, 3.5, -228))
	Kit.label(self, "LUSAKA AIRSTRIP", Vector3(120, 5.6, -221.9), 0.0, 1.4, Color("10315c"))


func _forest() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 9091
	var spots: Dictionary = {"green": [], "jacaranda": [], "acacia": []}
	var placed = 0
	var tries = 0
	var target_count = int(Settings.preset()["trees"])
	while placed < target_count and tries < 6000:
		tries += 1
		var p = Vector2(rng.randf_range(-348, 348), rng.randf_range(-348, 348))
		if absf(p.x) < 115.0 and absf(p.y) < 115.0:
			continue
		if ROAD_LINES.any(func(line): return absf(p.x - line) < 13.0 or absf(p.y - line) < 13.0):
			continue
		if RUNWAY.grow(14.0).has_point(p) or occupied.any(func(r): return r.grow(5.0).has_point(p)):
			continue
		if StreetProps.PROPS.any(func(item): return item[4] >= 9.0 and Vector2(item[1].x, item[1].z).distance_to(p) < 16.0):
			continue
		if absf(p.x + 205.0) < 10.0:
			continue
		var kind = ["green", "green", "green", "acacia", "acacia", "jacaranda"][rng.randi() % 6]
		var size = rng.randf_range(0.8, 1.4)
		spots[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(p.x, 0, p.y)))
		placed += 1
		if placed % 5 == 0:
			_solid(Vector3(0.5, 3, 0.5), Vector3(p.x, 1.5, p.y))
			tree_colliders_built += 1
		if placed % 70 == 0:
			await get_tree().process_frame
	trees_built = placed
	for kind in spots:
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tree_mesh(kind)
		mm.instance_count = spots[kind].size()
		for i in spots[kind].size():
			mm.set_instance_transform(i, spots[kind][i])
		var node = MultiMeshInstance3D.new()
		node.multimesh = mm
		add_child(node)


func _solid(size: Vector3, pos: Vector3) -> void:
	if body == null:
		return
	var shape = BoxShape3D.new()
	shape.size = size
	var col = CollisionShape3D.new()
	col.shape = shape
	col.position = pos
	body.add_child(col)


## A trunk, limbs and a crown of many leaf cards. About six metres tall.
static func tree_mesh(kind: String) -> ArrayMesh:
	if _trees.has(kind):
		return _trees[kind]
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var flat = kind == "acacia"
	var centre = Vector3(0, 4.6 if flat else 4.0, 0)
	var reach = Vector3(3.0, 1.0, 3.0) if flat else Vector3(2.2, 1.9, 2.2)
	var bark = SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb(bark, Vector3.ZERO, Vector3(0, 2.6, 0), 0.26, 0.16)
	for i in 5:
		var a = i * TAU / 5.0
		_limb(bark, Vector3(0, 2.2, 0), centre + Vector3(cos(a) * reach.x * 0.6, 0, sin(a) * reach.z * 0.6), 0.13, 0.04)
	bark.generate_normals()
	var mesh = bark.commit()
	var wood = StandardMaterial3D.new()
	wood.albedo_color = Color("5d4330")
	wood.roughness = 1.0
	wood.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, wood)
	var leaves = SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 110:
		var dir = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		var at = centre + dir * reach * rng.randf_range(0.45, 1.0)
		var face = Basis.from_euler(Vector3(rng.randf_range(-1.2, 1.2), rng.randf() * TAU, rng.randf_range(-1.2, 1.2)))
		var half = rng.randf_range(0.4, 0.65)
		var right = face.x * half
		var up = face.y * half
		# Normals point out of the crown so the tree shades as one soft mass.
		var normal = (dir + Vector3(0, 0.6, 0)).normalized()
		var tint = 0.72 + clampf(dir.y, 0.0, 1.0) * 0.35 + rng.randf_range(-0.08, 0.08)
		var quad = [[at - right - up, Vector2(0, 1)], [at - right + up, Vector2(0, 0)], [at + right + up, Vector2(1, 0)], [at + right - up, Vector2(1, 1)]]
		for k in [0, 1, 2, 0, 2, 3]:
			leaves.set_normal(normal)
			leaves.set_color(Color(tint, tint, tint))
			leaves.set_uv(quad[k][1])
			leaves.add_vertex(quad[k][0])
	leaves.commit(mesh)
	var foliage = StandardMaterial3D.new()
	foliage.albedo_color = LEAVES.get(kind, LEAVES["green"])
	foliage.albedo_texture = _leaves()
	foliage.vertex_color_use_as_albedo = true
	foliage.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	foliage.alpha_scissor_threshold = 0.5
	foliage.cull_mode = BaseMaterial3D.CULL_DISABLED
	foliage.roughness = 0.9
	mesh.surface_set_material(1, foliage)
	_trees[kind] = mesh
	return mesh


static func _limb(st: SurfaceTool, from: Vector3, to: Vector3, wide: float, thin: float) -> void:
	var dir = (to - from).normalized()
	var side = dir.cross(Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.FORWARD).normalized()
	for i in 7:
		var a = side.rotated(dir, i * TAU / 7.0)
		var b = side.rotated(dir, (i + 1) * TAU / 7.0)
		for p in [from + a * wide, to + a * thin, to + b * thin, from + a * wide, to + b * thin, from + b * wide]:
			st.add_vertex(p)


static func _leaves() -> ImageTexture:
	if _leaf_texture == null:
		var rng = RandomNumberGenerator.new()
		rng.seed = 4
		var image = Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
		image.fill(Color(1, 1, 1, 0))
		for i in 46:
			var c = Vector2(rng.randf_range(9, 55), rng.randf_range(9, 55))
			var turn = rng.randf() * TAU
			var shade = rng.randf_range(0.7, 1.0)
			for x in range(-8, 9):
				for y in range(-8, 9):
					var q = Vector2(x, y).rotated(turn)
					if q.x * q.x / 49.0 + q.y * q.y / 9.0 <= 1.0:
						image.set_pixel(int(c.x) + x, int(c.y) + y, Color(shade, shade, shade, 1))
		image.generate_mipmaps()
		_leaf_texture = ImageTexture.create_from_image(image)
	return _leaf_texture
