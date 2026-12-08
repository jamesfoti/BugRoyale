class_name AbilityFx
extends RefCounted
## The little that shows a bug's ability happening: a strand of web from a spider to what it
## caught. Looks only; nothing here decides anything.


## A thin line between two points that fades out and frees itself.
static func strand(parent: Node, from: Vector3, to: Vector3, color: Color, seconds: float) -> void:
	if parent == null or not parent.is_inside_tree() or from.distance_to(to) < 0.05:
		return
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.025
	mesh.bottom_radius = 0.025
	mesh.height = from.distance_to(to)
	mesh.radial_segments = 5
	mesh.rings = 1
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	mesh.material = material
	var line := MeshInstance3D.new()
	line.name = "AbilityStrand"
	line.mesh = mesh
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(line)
	# The cylinder's length runs along its Y: stand that along the strand.
	var along: Vector3 = (to - from).normalized()
	var side: Vector3 = along.cross(Vector3.UP if absf(along.y) < 0.95 else Vector3.RIGHT)
	side = side.normalized()
	line.global_transform = Transform3D(
		Basis(side, along, side.cross(along).normalized()), (from + to) * 0.5
	)
	var tween: Tween = line.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, seconds)
	tween.tween_callback(line.queue_free)
