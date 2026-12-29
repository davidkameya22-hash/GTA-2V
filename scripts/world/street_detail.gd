extends Node3D
## Kerbs, road paint on the outer roads, power lines and grass.

const Kit = preload("res://scripts/world/mesh_kit.gd")
const Batch = preload("res://scripts/world/box_batch.gd")

const LINES = [-165.0, -80.0, 0.0, 80.0, 165.0, 300.0]
const FROM = -170.0
const TO = 305.0
const CELL = 80.0

## Footprints that grass must not grow through.
var occupied: Array = []


func _ready() -> void:
	_kerbs_and_paint()
	_power_lines()
	_grass()


func _near_road(t: float, margin: float) -> bool:
	for line in LINES:
		if absf(t - line) < margin:
			return true
	return false


func _kerbs_and_paint() -> void:
	var batch = Batch.new()
	var stone = Color("cfc8ba")
	for c in LINES:
		var t = FROM
		while t < TO:
			if not _near_road(t, 10.0):
				for side in [-7.15, 7.15]:
					var tone = stone if int((t - FROM) / 3.0) % 2 == 0 else stone.darkened(0.12)
					batch.add(Vector3(0.28, 0.14, 2.96), Vector3(c + side, 0.07, t), tone)
					batch.add(Vector3(2.96, 0.14, 0.28), Vector3(t, 0.07, c + side), tone)
			t += 3.0
		# The old streets are painted already; this covers the newer stretches.
		t = 172.0 if c < 299.0 else FROM
		while t < TO:
			if not _near_road(t, 11.0):
				batch.add(Vector3(0.22, 0.02, 2.5), Vector3(c, 0.052, t), Color("e7b416"))
				batch.add(Vector3(2.5, 0.02, 0.22), Vector3(t, 0.052, c), Color("e8e4d8"))
			t += 6.0
	batch.commit(self)


func _power_lines() -> void:
	var batch = Batch.new()
	var wood = Color("5a4632")
	var wire = Color("1a1a1e")
	for c in [-165.0, -80.0, 80.0, 165.0, 300.0]:
		var x = c + 9.7
		var t = FROM + 12.0
		while t < TO - 30.0:
			if not _near_road(t, 11.0):
				batch.add(Vector3(0.24, 8.0, 0.24), Vector3(x, 4.0, t), wood)
				batch.add(Vector3(1.6, 0.12, 0.12), Vector3(x, 7.6, t), wood)
			for offset in [-0.7, 0.0, 0.7]:
				batch.add(Vector3(0.025, 0.025, 28.0), Vector3(x + offset, 7.68, t + 14.0), wire)
			t += 28.0
	batch.commit(self)


func _grass() -> void:
	var phone = OS.has_feature("mobile")
	var tuft = _tuft_mesh()
	var rng = RandomNumberGenerator.new()
	rng.seed = 814
	var cells: Dictionary = {}
	for i in (2500 if phone else 9000):
		# Clear of the railway to the west and the airstrip to the north.
		var p = Vector3(rng.randf_range(-195.0, 340.0), 0.0, rng.randf_range(-160.0, 340.0))
		# The central blocks are paved, market and bus station.
		if _near_road(p.x, 11.0) or _near_road(p.z, 11.0) or (absf(p.x) < 80.0 and absf(p.z) < 80.0):
			continue
		var flat = Vector2(p.x, p.z)
		if occupied.any(func(r): return r.grow(0.6).has_point(flat)):
			continue
		# A few tufts together reads as a clump.
		for j in 3:
			var at = p + Vector3(rng.randf_range(-0.9, 0.9), 0.0, rng.randf_range(-0.9, 0.9))
			var cell = Vector2i(floori(at.x / CELL), floori(at.z / CELL))
			if not cells.has(cell):
				cells[cell] = []
			var size = rng.randf_range(0.6, 1.3)
			cells[cell].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(size, size, size)), at))
	for cell in cells:
		var centre = Vector3((cell.x + 0.5) * CELL, 0, (cell.y + 0.5) * CELL)
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tuft
		mm.instance_count = cells[cell].size()
		for i in cells[cell].size():
			var xf: Transform3D = cells[cell][i]
			xf.origin -= centre
			mm.set_instance_transform(i, xf)
		var node = MultiMeshInstance3D.new()
		node.multimesh = mm
		node.position = centre
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 90.0 if phone else 160.0
		add_child(node)


## Three crossed cards with blades cut out of them.
func _tuft_mesh() -> ArrayMesh:
	var rng = RandomNumberGenerator.new()
	rng.seed = 3
	var image = Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.45, 0.5, 0.2, 0.0))
	for blade in 26:
		var root_x = rng.randf_range(8.0, 56.0)
		var lean = rng.randf_range(-16.0, 16.0)
		var tall = rng.randi_range(26, 62)
		var tint = Color("7d8a35").lerp(Color("c2a24e"), rng.randf())
		for step in tall:
			var k = float(step) / tall
			var x = int(root_x + lean * k * k)
			for w in (2 if k < 0.6 else 1):
				if x + w >= 0 and x + w < 64:
					image.set_pixel(x + w, 63 - step, tint.darkened(0.3 * (1.0 - k)))
	image.generate_mipmaps()
	var m = StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(image)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.35
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var side = Vector3(cos(i * PI / 3.0), 0, sin(i * PI / 3.0)) * 0.35
		var corners = [[-side, Vector2(0, 1)], [side, Vector2(1, 1)], [side + Vector3(0, 0.55, 0), Vector2(1, 0)], [-side + Vector3(0, 0.55, 0), Vector2(0, 0)]]
		for index in [0, 1, 2, 0, 2, 3]:
			# Lit like the ground it grows from.
			tool.set_normal(Vector3.UP)
			tool.set_uv(corners[index][1])
			tool.add_vertex(corners[index][0])
	tool.set_material(m)
	return tool.commit()
