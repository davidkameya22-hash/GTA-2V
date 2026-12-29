extends Node3D
## "Central" district. Each block is its own node so areas can be culled or,
## later, streamed. North is -Z. Traffic keeps left, as in Zambia.

const Kit = preload("res://scripts/world/mesh_kit.gd")
const Batch = preload("res://scripts/world/box_batch.gd")
const Slot = preload("res://scripts/world/model_slot.gd")

const ROAD_LINES = [-80.0, 0.0, 80.0]
const ROAD_HALF = 7.0
const LIMIT = 340.0
## The outer roads that serve the townships.
const OUTER = 300.0
const Places = preload("res://scripts/world/places.gd")
var places
## The main roads run out to a ring road at this distance.
const RING = 165.0
const Landscape = preload("res://scripts/world/landscape.gd")
const Surfaces = preload("res://scripts/world/surfaces.gd")
const StreetDetail = preload("res://scripts/world/street_detail.gd")

const ASPHALT = Color("3a3a40")
const PAVE = Color("b9a58c")
const EARTH = Color("a9724a")
const PAINT = Color("e8e4d8")
const GLASS = Color("35506b")
const WALLS = [Color("d8c3a0"), Color("c9785a"), Color("e3ddcf"), Color("8fa3b5"), Color("d9a441"), Color("b7b2a8")]
const ROOFS = Color("8d3f2f")

var road_rects: Array = []
var building_rects: Array = []
var lamp_material: StandardMaterial3D
## Window-glow materials of the photo-textured models.
var _glow: Array = []
var _detail: Node3D
var _night: Node3D
var _shine: Node3D
var _far: Node3D
var _lit = Batch.new()
var _far_lit = Batch.new()
var _far_night: Node3D
var _wet = Batch.new()
var _extra = Batch.new()
var _is_night: bool = false
var _dice = RandomNumberGenerator.new()
var _body: StaticBody3D
var _rng = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 260961
	_dice.seed = 77
	_detail = _chunk("Detail")
	_night = _chunk("NightLights")
	_shine = _chunk("Reflections")
	_far = _chunk("Skyline")
	_far_night = Node3D.new()
	_far.add_child(_far_night)
	lamp_material = StandardMaterial3D.new()
	lamp_material.albedo_color = Color("fff1c4")
	lamp_material.emission = Color("ffd98a")
	_body = StaticBody3D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	add_child(_body)
	_build_ground_and_roads()
	_build_tower_block(_chunk("BlockNorthWest"))
	_build_mall_block(_chunk("BlockNorthEast"))
	_build_market_block(_chunk("BlockSouthWest"))
	_build_garage_block(_chunk("BlockSouthEast"))
	_build_outskirts(_chunk("Outskirts"))
	_build_street_furniture(_chunk("Streets"))
	_build_palms()
	_build_suburbs(_chunk("Suburbs"))
	_build_townships(_chunk("Townships"))
	places = Places.new()
	add_child(places)
	building_rects.append_array(Places.rects())
	var land = Landscape.new()
	land.occupied = building_rects
	land.body = _body
	add_child(land)
	var detail = StreetDetail.new()
	detail.occupied = building_rects
	_detail.add_child(detail)
	_extra.commit(_detail)
	_lit.commit(_night)
	_wet.commit(_shine)
	_far_lit.commit(_far_night)
	Settings.changed.connect(_apply_layers)
	_apply_layers()


func set_night(value: bool) -> void:
	if value != _is_night:
		_is_night = value
		_apply_layers()


func _apply_layers() -> void:
	_detail.visible = Settings.layer("texture")
	_far.visible = Settings.layer("depth")
	_night.visible = _is_night and Settings.layer("light")
	_far_night.visible = _night.visible
	_shine.visible = _is_night and Settings.layer("effects")
	for m in _glow:
		m.emission_enabled = _night.visible


func _lit_colour() -> Color:
	return [Color("ffd98a"), Color("fff1d0"), Color("c99bff"), Color("7fe0ff")][_dice.randi() % 4]


## Lit windows on all four faces, on the same grid as the facade texture.
func _windows(x: float, z: float, w: float, d: float, h: float, batch) -> void:
	for face in 4:
		var along = w if face < 2 else d
		var middle = x if face < 2 else z
		var side = 1.0 if face % 2 == 0 else -1.0
		var at = ceilf((middle - along / 2.0 + 0.7 - 1.2) / 2.4) * 2.4 + 1.2
		while at < middle + along / 2.0 - 0.7:
			var y = 4.5
			while y < h - 1.0:
				if _dice.randf() < 0.3:
					var pos = Vector3(at, y, z + side * (d / 2.0 + 0.03)) if face < 2 else Vector3(x + side * (w / 2.0 + 0.03), y, at)
					var size = Vector3(1.25, 1.45, 0.03) if face < 2 else Vector3(0.03, 1.45, 1.25)
					batch.add(size, pos, _lit_colour(), 0.0, 1.2)
				y += 3.0
			at += 2.4


func _build_palms() -> void:
	for c in ROAD_LINES:
		var t = -64.0
		while t <= 64.0:
			if _clear_of_junction(t):
				var p = Vector3(t, 0, c - 8.8)
				if _plant(self, "palm", p, 8.0):
					_solid(Vector3(0.3, 6.0, 0.3), p + Vector3(0, 3.0, 0))
					t += 16.0
					continue
				_extra.add(Vector3(0.28, 6.0, 0.28), p + Vector3(0, 3.0, 0), Color("8a6a45"))
				for i in 6:
					var yaw = i * TAU / 6.0
					_extra.add(Vector3(0.45, 0.1, 2.4), p + Vector3(sin(yaw) * 1.1, 5.9 - (i % 2) * 0.25, cos(yaw) * 1.1), Color("3f7a35"), yaw)
				_solid(Vector3(0.3, 6.0, 0.3), p + Vector3(0, 3.0, 0))
			t += 16.0


func _chunk(chunk_name: String) -> Node3D:
	var n = Node3D.new()
	n.name = chunk_name
	add_child(n)
	return n


func _solid(size: Vector3, pos: Vector3) -> void:
	var shape = BoxShape3D.new()
	shape.size = size
	var col = CollisionShape3D.new()
	col.shape = shape
	col.position = pos
	_body.add_child(col)


func _build_ground_and_roads() -> void:
	var batch = Batch.new()
	var chunk = _chunk("Ground")
	batch.surfaces = {ASPHALT: "asphalt", PAVE: "paving", EARTH: "soil"}
	for darker in [0.08, 0.13, 0.19]:
		_extra.surfaces[ASPHALT.darkened(darker)] = "asphalt"
	batch.add(Vector3(1700, 1, 1700), Vector3(0, -0.5, 0), EARTH)
	_solid(Vector3(LIMIT * 2 + 120, 1, LIMIT * 2 + 120), Vector3(0, -0.5, 0))
	var reach = RING + ROAD_HALF
	for c in [-RING, -80.0, 0.0, 80.0, RING]:
		# Pavements sit just below the asphalt so crossings stay clean.
		batch.add(Vector3(20, 0.04, reach * 2 + 6), Vector3(c, 0.005, 0), PAVE)
		batch.add(Vector3(reach * 2 + 6, 0.04, 20), Vector3(0, 0.006, c), PAVE)
		road_rects.append(Rect2(c - ROAD_HALF, -reach, ROAD_HALF * 2, reach * 2))
		road_rects.append(Rect2(-reach, c - ROAD_HALF, reach * 2, ROAD_HALF * 2))
	# Roads run on south and east to the townships.
	var far = OUTER + ROAD_HALF
	for c in [-RING, -80.0, 0.0, 80.0, RING]:
		road_rects.append(Rect2(c - ROAD_HALF, reach, ROAD_HALF * 2, far - reach))
		road_rects.append(Rect2(reach, c - ROAD_HALF, far - reach, ROAD_HALF * 2))
	road_rects.append(Rect2(OUTER - ROAD_HALF, -reach, ROAD_HALF * 2, reach + far))
	road_rects.append(Rect2(-reach, OUTER - ROAD_HALF, reach + far, ROAD_HALF * 2))
	for r in road_rects:
		batch.add(Vector3(r.size.x, 0.04, r.size.y), Vector3(r.get_center().x, 0.02, r.get_center().y), ASPHALT)
	# Worn and patched tarmac.
	for r in road_rects:
		for i in 14:
			var spot = Vector3(_rng.randf_range(r.position.x + 1.5, r.end.x - 1.5), 0.041, _rng.randf_range(r.position.y + 1.5, r.end.y - 1.5))
			_extra.add(Vector3(_rng.randf_range(0.6, 2.4), 0.004, _rng.randf_range(0.6, 2.4)), spot, ASPHALT.darkened([0.08, 0.13, 0.19][i % 3]))
	for c in ROAD_LINES:
		var t = -161.0
		while t < 163.0:
			if _clear_of_junction(t):
				batch.add(Vector3(0.25, 0.02, 2.5), Vector3(c, 0.05, t), Color("e7b416"))
				batch.add(Vector3(2.5, 0.02, 0.25), Vector3(t, 0.05, c), PAINT)
			t += 5.0
		for j in ROAD_LINES:
			for i in range(-6, 7, 2):
				batch.add(Vector3(0.7, 0.02, 2.2), Vector3(c + i, 0.051, j + 9.0), PAINT)
				batch.add(Vector3(2.2, 0.02, 0.7), Vector3(j + 9.0, 0.051, c + i), PAINT)
	for c in [-RING, RING]:
		var t = -156.0
		while t < 158.0:
			if _clear_of_junction(t):
				batch.add(Vector3(0.25, 0.02, 2.5), Vector3(c, 0.05, t), Color("e7b416"))
				batch.add(Vector3(2.5, 0.02, 0.25), Vector3(t, 0.05, c), PAINT)
			t += 6.0
	batch.commit(chunk)
	# Invisible edge of the playable district.
	for s in [-1.0, 1.0]:
		_solid(Vector3(1, 8, LIMIT * 2), Vector3(s * LIMIT, 4, 0))
		_solid(Vector3(LIMIT * 2, 8, 1), Vector3(0, 4, s * LIMIT))


func _clear_of_junction(t: float) -> bool:
	for j in ROAD_LINES:
		if absf(t - j) < 11.0:
			return false
	return true


## Places a photo-textured model from assets/models/buildings/, if present.
func _model(parent: Node3D, slot: String, pos: Vector3) -> bool:
	if not Slot.exists("buildings", slot):
		return false
	var node = Slot.create("buildings", slot)
	node.position = pos
	node.rotation.y = deg_to_rad(Slot.setting(slot, "yaw", 0.0))
	parent.add_child(node)
	for m in Slot.glow_materials(node):
		if not _glow.has(m):
			_glow.append(m)
	return true


## A building with window bands, roof trim and collision.
func _building(batch, x: float, z: float, w: float, d: float, h: float, color: Color, sign_text: String = "", sign_yaw: float = 0.0, model: String = "") -> void:
	if model != "" and _model(_detail.get_parent(), model, Vector3(x, 0, z)):
		_solid(Vector3(w, h, d), Vector3(x, h / 2.0, z))
		building_rects.append(Rect2(x - w / 2.0, z - d / 2.0, w, d))
	else:
		batch.add(Vector3(w, h, d), Vector3(x, h / 2.0, z), color, 0.0, -1.0)
		batch.add(Vector3(w + 0.6, 0.4, d + 0.6), Vector3(x, h + 0.2, z), color.darkened(0.3))
		if h < 5.0 and sign_text == "":
			# A house has a front and a back door, not a shop front.
			batch.add(Vector3(1.1, 2.1, d + 0.12), Vector3(x, 1.05, z), Color("5a3d2b"))
		else:
			batch.add(Vector3(w + 0.12, 2.4, d * 0.5), Vector3(x, 1.2, z), Color("40352f"))
			batch.add(Vector3(w * 0.5, 2.4, d + 0.12), Vector3(x, 1.2, z), Color("40352f"))
		_windows(x, z, w, d, h, _lit)
		for i in 2:
			_extra.add(Vector3(1.6, 0.8, 1.2), Vector3(x + _dice.randf_range(-w, w) * 0.3, h + 0.8, z + _dice.randf_range(-d, d) * 0.3), Color("8f949c"))
		_solid(Vector3(w, h, d), Vector3(x, h / 2.0, z))
		building_rects.append(Rect2(x - w / 2.0, z - d / 2.0, w, d))
	if sign_text != "":
		var normal = Vector3(sin(sign_yaw), 0, cos(sign_yaw))
		var half = d / 2.0 if absf(normal.z) > 0.5 else w / 2.0
		var pos = Vector3(x, 3.1, z) + normal * (half + 0.35)
		var width = minf(w if absf(normal.z) > 0.5 else d, sign_text.length() * 0.8 + 1.0)
		batch.add(Vector3(width, 1.3, 0.3), pos - normal * 0.17, color.darkened(0.55), sign_yaw)
		Kit.label(self, sign_text, pos + normal * 0.02, sign_yaw, 0.95, Color("fff3d0"))
		# Striped awning, neon trim and its glow on the ground.
		var across = Vector3(cos(sign_yaw), 0, -sin(sign_yaw))
		for i in int(width / 0.8):
			var tint = Color("e8452f") if i % 2 == 0 else Color("f4efe2")
			_extra.add(Vector3(0.8, 0.12, 1.3), pos + across * (-width / 2.0 + 0.4 + i * 0.8) + normal * 0.55 + Vector3(0, -0.8, 0), tint, sign_yaw)
		var neon = _lit_colour()
		for dy in [0.72, -0.62]:
			_lit.add(Vector3(width, 0.09, 0.09), pos + Vector3(0, dy, 0), neon, sign_yaw, 2.2)
		_wet.add(Vector3(width * 0.7, 0.01, 5.0), Vector3(pos.x, 0.075, pos.z) + normal * 3.0, Color(neon, 0.16), sign_yaw, 0.8)


func _build_tower_block(chunk: Node3D) -> void:
	var batch = Batch.new()
	# The landmark tower, inspired by the Lusaka CBD skyline.
	_building(batch, -44, -44, 22, 18, 7, Color("c9bfa8"), "FINANCE HOUSE", 0.0)
	if _model(chunk, "finance_tower", Vector3(-44, 7, -44)):
		batch.add(Vector3(0.5, 12, 0.5), Vector3(-44, 61, -44), Color("b33a2e"))
		Kit.label(chunk, "ZEDTEL", Vector3(-44, 50.4, -35.9), 0.0, 3.0, Color("ff5a3c"))
		_solid(Vector3(13, 46, 13), Vector3(-44, 30, -44))
	else:
		batch.add(Vector3(13, 46, 11), Vector3(-44, 30, -44), Color("d9d2c2"))
		var y = 10.0
		while y < 50.0:
			batch.add(Vector3(13.2, 1.4, 11.2), Vector3(-44, y, -44), Color("3d4a58"))
			y += 3.0
		batch.add(Vector3(16, 4, 14), Vector3(-44, 55, -44), Color("8a8478"))
		batch.add(Vector3(0.5, 12, 0.5), Vector3(-44, 63, -44), Color("b33a2e"))
		Kit.label(chunk, "ZEDTEL", Vector3(-44, 55, -36.9), 0.0, 3.0, Color("ff5a3c"))
	_building(batch, -18, -40, 8, 12, 5, WALLS[4], "CHANDA SPARES", PI / 2)
	_building(batch, -19, -18, 10, 12, 15, WALLS[3], "KWACHA BANK", PI / 2, "office_bank")
	_building(batch, -20, -62, 12, 14, 19, WALLS[5], "UNITY HOUSE", PI / 2, "office_unity")
	_building(batch, -44, -18, 16, 10, 9, WALLS[1], "TUTU'S PHONES", 0.0)
	_building(batch, -64, -20, 10, 14, 12, WALLS[2], "CITY CHEMIST", 0.0)
	_building(batch, -63, -52, 12, 28, 17, WALLS[0], "", 0.0, "office_long")
	batch.commit(chunk)


func _build_mall_block(chunk: Node3D) -> void:
	var batch = Batch.new()
	_building(batch, 40, -60, 52, 14, 8, WALLS[2], "HILL VIEW MALL", 0.0)
	var names = ["FRESH MART", "MAMA'S GRILL", "STYLE CITY", "BEAT STORE"]
	for i in 4:
		_building(batch, 21.0 + i * 13.0, -46.5, 11, 6, 4.5, WALLS[(i + 1) % WALLS.size()], names[i], 0.0)
	# Car park lines.
	for i in range(14, 68, 4):
		batch.add(Vector3(0.15, 0.02, 5), Vector3(i, 0.04, -36), PAINT)
	# Plaza with a globe monument.
	batch.add(Vector3(40, 0.06, 18), Vector3(40, 0.03, -20), Color("c4a27e"))
	Kit.cylinder(chunk, 2.6, 3.0, 0.8, Vector3(58, 0.4, -20), PAINT)
	Kit.cylinder(chunk, 0.5, 1.2, 8.0, Vector3(58, 4.4, -20), PAINT)
	Kit.sphere(chunk, 2.2, Vector3(58, 10.4, -20), Color("3b3b46"))
	_solid(Vector3(5, 8, 5), Vector3(58, 4, -20))
	for x in [14.0, 30.0, 66.0]:
		_palm(chunk, Vector3(x, 0, -12))
	batch.commit(chunk)


func _build_market_block(chunk: Node3D) -> void:
	var batch = Batch.new()
	var umbrellas = [Color("e8452f"), Color("f2a91f"), Color("1d8a4e"), Color("2366c9"), Color("e8e4d8")]
	for ix in 5:
		for iz in 3:
			var p = Vector3(-60.0 + ix * 9.0, 0, 42.0 + iz * 9.0)
			batch.add(Vector3(3.2, 0.9, 1.8), p + Vector3(0, 0.45, 0), Color("7a5230"))
			for k in 4:
				batch.add(Vector3(0.45, 0.35, 0.45), p + Vector3(-1.2 + k * 0.8, 1.08, 0), umbrellas[_rng.randi() % 3])
			Kit.cylinder(chunk, 0.06, 0.06, 2.6, p + Vector3(0, 1.3, -0.8), Color("555555"))
			Kit.cylinder(chunk, 0.05, 2.2, 0.8, p + Vector3(0, 2.9, -0.4), umbrellas[_rng.randi() % umbrellas.size()])
			_solid(Vector3(3.2, 1.2, 1.8), p + Vector3(0, 0.6, 0))
	_building(batch, -58, 18, 16, 10, 6, WALLS[4], "SOWETO TRADERS", PI)
	_building(batch, -18, 58, 10, 22, 7, WALLS[1], "CITY MARKET", PI / 2)
	# Bus station shelter and apron.
	batch.add(Vector3(26, 0.06, 20), Vector3(-30, 0.03, 26), Color("75685c"))
	for x in [-42.0, -30.0, -18.0]:
		batch.add(Vector3(0.3, 3.2, 0.3), Vector3(x, 1.6, 35), Color("555555"))
		_solid(Vector3(0.3, 3.2, 0.3), Vector3(x, 1.6, 35))
	batch.add(Vector3(28, 0.3, 4), Vector3(-30, 3.3, 35), Color("2366c9"))
	Kit.label(chunk, "INTERCITY BUS STOP", Vector3(-30, 3.9, 33), PI, 1.0, PAINT)
	batch.commit(chunk)


func _build_garage_block(chunk: Node3D) -> void:
	var batch = Batch.new()
	# Ma M's garage: open towards the north.
	batch.add(Vector3(22, 0.06, 26), Vector3(34, 0.03, 33), Color("6f6a64"))
	var walls = [[Vector3(18, 4.5, 0.5), Vector3(36, 2.25, 46)], [Vector3(0.5, 4.5, 12), Vector3(27, 2.25, 40)], [Vector3(0.5, 4.5, 12), Vector3(45, 2.25, 40)]]
	for w in walls:
		batch.add(w[0], w[1], Color("3f7f6b"))
		_solid(w[0], w[1])
	batch.add(Vector3(19, 0.3, 13), Vector3(36, 4.65, 40), ROOFS)
	batch.add(Vector3(19, 0.9, 0.3), Vector3(36, 4.4, 33.6), Color("e7b416"))
	Kit.label(chunk, "MA M'S GARAGE", Vector3(36, 4.4, 33.4), PI, 0.8, Color("2b1d10"))
	batch.add(Vector3(4, 0.9, 1.2), Vector3(32, 0.45, 44.6), Color("7a5230"))
	for i in 3:
		Kit.cylinder(chunk, 0.45, 0.45, 0.3, Vector3(43.2, 0.15 + i * 0.3, 44), Color("202024"))
	building_rects.append(Rect2(27, 34, 18, 12))
	# Compound houses with walls.
	for i in 3:
		for j in 2:
			var x = 17.0 + i * 20.0
			var z = 56.0 + j * 11.0
			if i == 0 and j == 0:
				x = 56.0
				z = 20.0
			_building(batch, x, z, 9, 7, 3.4, WALLS[(i + j * 3) % WALLS.size()])
			batch.add(Vector3(10, 0.5, 8), Vector3(x, 3.8, z), ROOFS)
	_building(batch, 62, 42, 10, 12, 6, WALLS[0], "KAMWALA STUDIO", -PI / 2)
	for p in [Vector3(14, 0, 40), Vector3(52, 0, 50), Vector3(66, 0, 14)]:
		_tree(chunk, p, Color("4f7d3a"))
	batch.commit(chunk)


func _build_outskirts(chunk: Node3D) -> void:
	var batch = Batch.new()
	var t = -102.0
	while t <= 102.0:
		for side in [-1.0, 1.0]:
			var h = _rng.randf_range(5.0, 17.0)
			if ROAD_LINES.any(func(line): return absf(t - line) < 15.0):
				continue
			_building(batch, t, side * 102.0, 13, 12, h, WALLS[_rng.randi() % WALLS.size()])
			if absf(t) < 90.0:
				h = _rng.randf_range(4.0, 14.0)
				_building(batch, side * 102.0, t, 12, 13, h, WALLS[_rng.randi() % WALLS.size()])
		t += 17.0
	# Hazy skyline beyond the district for depth.
	var far_batch = Batch.new()
	for i in 44:
		var a = i * TAU / 44.0
		var edge = Vector3(cos(a), 0, sin(a))
		edge /= maxf(absf(edge.x), absf(edge.z))
		var tall = _rng.randf_range(10.0, 34.0)
		var wide = _rng.randf_range(7.0, 14.0)
		var at = edge * _rng.randf_range(380.0, 440.0)
		far_batch.add(Vector3(wide, tall, wide), at + Vector3(0, tall / 2.0, 0), Color("8796ab"))
		_windows(at.x, at.z, wide, wide, tall, _far_lit)
	far_batch.commit(_far)
	var ads = [["ZEDTEL  - TALK MORE", Color("c8202b")], ["MOSI BREEZE SODA", Color("1d8a4e")], ["LUSAKA AFTER DARK FEST", Color("5a2ca0")], ["ONE ZAMBIA ONE NATION", Color("d9822b")]]
	var spots = [[Vector3(-11, 9, -92), 0.0], [Vector3(92, 9, -11), -PI / 2], [Vector3(11, 9, 92), PI], [Vector3(-92, 9, 11), PI / 2]]
	for i in ads.size():
		var p: Vector3 = spots[i][0]
		var yaw: float = spots[i][1]
		var n = Vector3(sin(yaw), 0, cos(yaw))
		batch.add(Vector3(0.6, 8, 0.6), p - Vector3(0, 5, 0), Color("55555c"))
		batch.add(Vector3(16, 4.5, 0.4), p, ads[i][1], yaw)
		Kit.label(chunk, ads[i][0], p + n * 0.25, yaw, 1.3, PAINT)
		_solid(Vector3(0.6, 8, 0.6), p - Vector3(0, 5, 0))
	batch.commit(chunk)


## Named neighbourhoods: [name, area, style].
const TOWNSHIPS = [["MATERO", Rect2(-158, 180, 140, 110), "compound"], ["KALINGALINGA", Rect2(18, 180, 140, 110), "compound"],
	["CHAWAMA", Rect2(180, 180, 110, 110), "market"], ["KABULONGA", Rect2(180, 18, 110, 140), "rich"], ["CHELSTON", Rect2(180, -158, 110, 140), "compound"]]


func _build_townships(chunk: Node3D) -> void:
	var batch = Batch.new()
	var roofs = [Color("8d3f2f"), Color("8a9099"), Color("3f6b8a"), Color("5f7a52")]
	var pitched: Dictionary = {}
	var shops = ["TUCKSHOP", "BARBER", "GROCERY", "HARDWARE", "PHONE REPAIR", "CHICKEN"]
	for town in TOWNSHIPS:
		var area: Rect2 = town[1]
		var rich = town[2] == "rich"
		var step = 24.0 if rich else 15.0
		var x = area.position.x + 8.0
		while x < area.end.x:
			var z = area.position.y + 8.0
			while z < area.end.y:
				var spot = Vector2(x, z)
				z += step
				if [-165.0, -80.0, 0.0, 80.0, 165.0, 300.0].any(func(line): return absf(spot.x - line) < 14.0 or absf(spot.y - line) < 14.0):
					continue
				var at = Vector3(spot.x, 0, spot.y)
				if town[2] == "market" and _rng.randf() < 0.5:
					batch.add(Vector3(3.2, 0.9, 1.8), at + Vector3(0, 0.45, 0), Color("7a5230"))
					for k in 4:
						batch.add(Vector3(0.45, 0.35, 0.45), at + Vector3(-1.2 + k * 0.8, 1.08, 0), [Color("e8452f"), Color("f2a91f"), Color("1d8a4e")][_rng.randi() % 3])
					batch.add(Vector3(3.6, 0.12, 2.4), at + Vector3(0, 2.4, 0), roofs[_rng.randi() % 4])
					batch.add(Vector3(0.1, 2.4, 0.1), at + Vector3(-1.6, 1.2, 0), Color("555555"))
					batch.add(Vector3(0.1, 2.4, 0.1), at + Vector3(1.6, 1.2, 0), Color("555555"))
					_solid(Vector3(3.2, 1.2, 1.8), at + Vector3(0, 0.6, 0))
					continue
				var w = 11.0 if rich else 8.0
				var h = 4.6 if rich else 3.2
				var sign_text = shops[_rng.randi() % shops.size()] if not rich and _rng.randf() < 0.1 else ""
				_building(batch, at.x, at.z, w, w * 0.75, h, WALLS[_rng.randi() % WALLS.size()], sign_text, PI)
				var roof = roofs[_rng.randi() % 4]
				if not pitched.has(roof):
					pitched[roof] = []
				# A prism's ridge runs along Z, so it is turned to run along the house.
				pitched[roof].append(Transform3D(Basis(Vector3.UP, PI / 2) * Basis.from_scale(Vector3(w * 0.75 + 1.3, 2.4 if rich else 1.5, w + 1.0)),
					at + Vector3(0, h + 0.4 + (1.2 if rich else 0.75), 0)))
				if rich:
					# A wall round the yard, open at the front.
					for wall in [[Vector3(17, 1.6, 0.25), Vector3(0, 0.8, 8.5)], [Vector3(0.25, 1.6, 17), Vector3(-8.5, 0.8, 0)], [Vector3(0.25, 1.6, 17), Vector3(8.5, 0.8, 0)]]:
						batch.add(wall[0], at + wall[1], Color("d9cbb0"))
						_solid(wall[0], at + wall[1])
			x += step
		var entry = Vector3(area.position.x + 4.0, 0, area.position.y - 2.0)
		batch.add(Vector3(0.2, 3.0, 0.2), entry + Vector3(0, 1.5, 0), Color("55555c"))
		batch.add(Vector3(8, 1.2, 0.2), entry + Vector3(3.8, 3.2, 0), Color("1d6b3a"))
		for side in [[0.12, 0.0], [-0.12, PI]]:
			Kit.label(chunk, str(town[0]), entry + Vector3(3.8, 3.2, side[0]), side[1], 0.8, Color.WHITE)
	batch.commit(chunk)
	for roof in pitched:
		var prism = PrismMesh.new()
		prism.size = Vector3.ONE
		prism.material = Surfaces.material("iron", roof)
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = prism
		mm.instance_count = pitched[roof].size()
		for i in pitched[roof].size():
			mm.set_instance_transform(i, pitched[roof][i])
		var node = MultiMeshInstance3D.new()
		node.multimesh = mm
		chunk.add_child(node)


## Compound houses with red roofs between the old edge and the ring road.
func _build_suburbs(chunk: Node3D) -> void:
	var batch = Batch.new()
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for x in [24.0, 40.0, 58.0]:
				for z in [124.0, 146.0]:
					var at = Vector3(sx * x, 0, sz * z)
					var h = 3.4 if _rng.randf() < 0.75 else 6.4
					_building(batch, at.x, at.z, 9, 8, h, WALLS[_rng.randi() % WALLS.size()])
					batch.add(Vector3(10.2, 0.5, 9.2), at + Vector3(0, h + 0.6, 0), ROOFS)
	batch.commit(chunk)


func _build_street_furniture(chunk: Node3D) -> void:
	var batch = Batch.new()
	var lamp_box = BoxMesh.new()
	lamp_box.size = Vector3(0.7, 0.25, 0.7)
	lamp_box.material = lamp_material
	for c in ROAD_LINES:
		var t = -66.0
		while t <= 66.0:
			if _clear_of_junction(t):
				for p in [Vector3(c + 8.6, 0, t), Vector3(t, 0, c + 8.6)]:
					batch.add(Vector3(0.18, 6, 0.18), p + Vector3(0, 3, 0), Color("4a4a50"))
					var on_x = absf(p.x - (c + 8.6)) < 0.1
					var smear = Vector3(3.6, 0.01, 0.7) if on_x else Vector3(0.7, 0.01, 3.6)
					var toward = Vector3(-4.0, 0, 0) if on_x else Vector3(0, 0, -4.0)
					_wet.add(smear, p + toward + Vector3(0, 0.072, 0), Color(1.0, 0.82, 0.5, 0.2), 0.0, 0.8)
					var lamp = MeshInstance3D.new()
					lamp.mesh = lamp_box
					lamp.position = p + Vector3(0, 6.1, 0)
					chunk.add_child(lamp)
					_solid(Vector3(0.18, 6, 0.18), p + Vector3(0, 3, 0))
			t += 22.0
	# Jacarandas along Cairo Road.
	var z = -68.0
	while z <= 68.0:
		if _clear_of_junction(z):
			_tree(chunk, Vector3(-9.2, 0, z + 6.0), Color("8a62c8"))
			_tree(chunk, Vector3(9.2, 0, z), Color("8a62c8"))
		z += 16.0
	# Traffic signal heads at the central junction.
	for p in [Vector3(8, 0, 8), Vector3(-8, 0, 8), Vector3(8, 0, -8), Vector3(-8, 0, -8)]:
		batch.add(Vector3(0.2, 4, 0.2), p + Vector3(0, 2, 0), Color("333338"))
		batch.add(Vector3(0.45, 1.2, 0.45), p + Vector3(0, 4.4, 0), Color("18181b"))
		batch.add(Vector3(0.5, 0.25, 0.5), p + Vector3(0, 4.75, 0), Color("e03b2f"), 0.0, 1.0)
		_solid(Vector3(0.2, 4, 0.2), p + Vector3(0, 2, 0))
	batch.commit(chunk)


func _tree(parent: Node3D, pos: Vector3, leaves: Color) -> void:
	var kind = "jacaranda" if leaves.b > leaves.g else "mango"
	if _plant(parent, kind, pos, 6.0):
		_solid(Vector3(0.45, 3, 0.45), pos + Vector3(0, 1.5, 0))
		return
	var node = MeshInstance3D.new()
	node.mesh = Landscape.tree_mesh("jacaranda" if leaves.b > leaves.g else "green")
	node.position = pos
	node.rotation.y = _dice.randf() * TAU
	parent.add_child(node)
	_solid(Vector3(0.45, 3, 0.45), pos + Vector3(0, 1.5, 0))


func _plant(parent: Node3D, slot: String, pos: Vector3, height: float) -> bool:
	if not Slot.exists("props", slot):
		return false
	var holder = Node3D.new()
	holder.position = pos
	holder.rotation.y = _dice.randf() * TAU
	parent.add_child(holder)
	Slot.fit(holder, Slot.create("props", slot), slot, 1, height)
	return true


func _palm(parent: Node3D, pos: Vector3) -> void:
	if _plant(parent, "palm", pos, 8.0):
		_solid(Vector3(0.5, 6, 0.5), pos + Vector3(0, 3, 0))
		return
	Kit.cylinder(parent, 0.18, 0.3, 6.0, pos + Vector3(0, 3, 0), Color("8a6a45"))
	for i in 6:
		var leaf = Kit.box(parent, Vector3(0.5, 0.08, 2.6), pos + Vector3(0, 6.0, 0), Color("3f7a35"))
		leaf.rotation = Vector3(0.35, i * TAU / 6.0, 0)
		leaf.position += Vector3(sin(i * TAU / 6.0), -0.2, cos(i * TAU / 6.0)) * 1.1
	_solid(Vector3(0.5, 6, 0.5), pos + Vector3(0, 3, 0))


## Waypoints for a loop through the given corners, shifted into the left lane.
static func lane_loop(corners: Array, offset: float = 3.5) -> Array:
	var out = []
	var n = corners.size()
	for i in n:
		var prev: Vector3 = corners[(i - 1 + n) % n]
		var here: Vector3 = corners[i]
		var next: Vector3 = corners[(i + 1) % n]
		var left_in = Vector3.UP.cross((here - prev).normalized())
		var left_out = Vector3.UP.cross((next - here).normalized())
		out.append(here + (left_in + left_out) * offset)
	return out


## Rounds every corner of a loop with a Bezier curve.
static func smooth_loop(points: Array, radius: float = 6.0) -> Array:
	var out = []
	var n = points.size()
	for i in n:
		var here: Vector3 = points[i]
		var a: Vector3 = here + (points[(i - 1 + n) % n] - here).normalized() * radius
		var b: Vector3 = here + (points[(i + 1) % n] - here).normalized() * radius
		for k in 7:
			var t = k / 6.0
			out.append(a.lerp(here, t).lerp(here.lerp(b, t), t))
	return out
