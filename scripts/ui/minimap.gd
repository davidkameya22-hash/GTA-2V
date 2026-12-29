extends Control
## Round player-centred radar, or the full district map with names and a key.

var district
var center = Vector3.ZERO
var heading: float = 0.0
var goal = Vector3.ZERO
var has_goal: bool = false
var full: bool = false
## [world position, letter, colour]
var blips: Array = []

const DISTRICTS = [["CENTRAL BUSINESS DISTRICT", Vector2(-42, -58)], ["HILL VIEW", Vector2(42, -58)],
	["CITY MARKET", Vector2(-42, 66)], ["KAMWALA COMPOUND", Vector2(42, 66)],
	["CAIRO ROAD", Vector2(0, -92)], ["GREAT EAST ROAD", Vector2(62, -4)],
	["LUSAKA AIRSTRIP", Vector2(0, -205)], ["NORTHMEAD", Vector2(120, -130)], ["CHILENJE", Vector2(-120, 130)],
	["MATERO", Vector2(-90, 235)], ["KALINGALINGA", Vector2(90, 235)], ["CHAWAMA", Vector2(235, 235)], ["KABULONGA", Vector2(235, 90)], ["CHELSTON", Vector2(235, -90)]]


func _draw() -> void:
	if district == null:
		return
	var zoom = size.x / 680.0 if full else size.x / 110.0
	var origin = size / 2.0
	var focus = Vector2.ZERO if full else Vector2(center.x, center.z)
	var turn = 0.0 if full else heading
	var font = get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), Color("39662a"))
	draw_set_transform(origin, turn, Vector2(zoom, zoom))
	draw_rect(Rect2(-Vector2(340, 340) - focus, Vector2(680, 680)), Color("5d7f3a"))
	draw_rect(Rect2(Vector2(-150, -214) - focus, Vector2(300, 18)), Color("55555c"))
	for r in district.road_rects:
		draw_rect(Rect2(r.position - focus, r.size).grow(1.6), Color("10100f"))
	for r in district.road_rects:
		draw_rect(Rect2(r.position - focus, r.size), Color("9a9a98"))
	for r in district.building_rects:
		draw_rect(Rect2(r.position - focus, r.size), Color("eceae2"))
		draw_rect(Rect2(r.position - focus, r.size), Color("55554f"), false, 0.7)
	draw_set_transform(origin, 0.0, Vector2.ONE)
	if full:
		for d in DISTRICTS:
			var at = origin + d[1] * zoom - Vector2(130, 0)
			draw_string_outline(font, at, d[0], HORIZONTAL_ALIGNMENT_CENTER, 260, 15, 5, Color.BLACK)
			draw_string(font, at, d[0], HORIZONTAL_ALIGNMENT_CENTER, 260, 15, Color.WHITE)
	var marks = blips.duplicate()
	if has_goal:
		marks.append([goal, "M", Color("f5c918")])
	for mark in marks:
		var rel = ((Vector2(mark[0].x, mark[0].z) - focus) * zoom).rotated(turn)
		if not full:
			# Keep the mission marker on the rim when it is out of range.
			if mark[1] != "M" and rel.length() > size.x * 0.45:
				continue
			rel = rel.limit_length(size.x * 0.4)
		var at = origin + rel
		draw_circle(at, 11.0, Color.BLACK)
		draw_circle(at, 9.0, mark[2])
		draw_string(font, at + Vector2(-10, 5), mark[1], HORIZONTAL_ALIGNMENT_CENTER, 20, 14, Color.BLACK)
	var me = ((Vector2(center.x, center.z) - focus) * zoom).rotated(turn) + origin
	var points = PackedVector2Array([Vector2(0, -10), Vector2(7, 8), Vector2(0, 4), Vector2(-7, 8)])
	var facing = 0.0 if not full else -heading
	for i in points.size():
		points[i] = points[i].rotated(facing) + me
	draw_colored_polygon(points, Color.WHITE)
	if full:
		draw_string(font, Vector2(10, size.y - 12), "M mission   G garage   S Mutale   T Temba   L Lubinda   C Chanda", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	else:
		var north = origin + Vector2(0, -size.x * 0.42).rotated(turn)
		draw_circle(north, 11.0, Color.BLACK)
		draw_string(font, north + Vector2(-10, 6), "N", HORIZONTAL_ALIGNMENT_CENTER, 20, 17, Color.WHITE)
