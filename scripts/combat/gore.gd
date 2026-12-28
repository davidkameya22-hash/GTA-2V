extends RefCounted
## Blood spray and the pool that spreads under someone who has died.

const Kit = preload("res://scripts/world/mesh_kit.gd")
const Effects = preload("res://scripts/combat/effects.gd")


static func spray(parent: Node3D, at: Vector3) -> void:
	if not Settings.layer("effects") or not parent.is_inside_tree():
		return
	Effects._burst(parent, at, 14, 0.5, 0.07, 3.5, Vector3(0, -12, 0),
		[Color(0.55, 0.0, 0.0, 1), Color(0.4, 0.0, 0.0, 0.9), Color(0.25, 0.0, 0.0, 0)], false)


static func pool(parent: Node3D, at: Vector3) -> void:
	var holder = Node3D.new()
	parent.add_child(holder)
	holder.position = Vector3(at.x, 0.07 + randf() * 0.004, at.z)
	var wet = Kit.glossy(Color("4a0306"), 0.35, 0.08)
	for i in 6:
		var disc = MeshInstance3D.new()
		var mesh = CylinderMesh.new()
		var r = 0.55 if i == 0 else randf_range(0.16, 0.36)
		mesh.top_radius = r
		mesh.bottom_radius = r
		mesh.height = 0.006 + i * 0.0006
		disc.mesh = mesh
		disc.material_override = wet
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i > 0:
			disc.position = Vector3(randf_range(-0.55, 0.55), 0, randf_range(-0.55, 0.55))
		holder.add_child(disc)
	holder.scale = Vector3(0.15, 1, 0.15)
	var tween = holder.create_tween()
	tween.tween_property(holder, "scale", Vector3.ONE, 3.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(35.0)
	tween.tween_callback(holder.queue_free)
