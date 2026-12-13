class_name GiantModel
extends Node3D
## The look of a giant (Giant), built from rounded shapes until it has a modelled one. Each
## giant's model builds itself facing -Z with its feet at the origin, in world metres, and is
## moved every frame by pose() (its pace and what it is doing) on every machine alike; strike()
## plays its attack once (a bite, a tongue, a peck, a swipe), aimed at a point when it has one.

## What a giant is doing, as its model shows it. Not every giant uses every pose.
enum Pose { AWAKE, SLEEP, EAT, DEAD, FLY, DIG, CROUCH, HIDE }


## Moves it for a frame: going at speed (metres a second) in a pose.
func pose(_delta: float, _speed: float, _how: Pose) -> void:
	pass


## Its attack, once, toward a point in the world (INF: straight ahead).
func strike(_at: Vector3 = Vector3.INF) -> void:
	pass


## A rounded part: a sphere scaled to size (its half-extents) at a point under parent.
func _part(
	parent: Node3D, part_name: String, size: Vector3, at: Vector3, material: Material
) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	sphere.material = material
	part.mesh = sphere
	part.scale = size
	part.position = at
	parent.add_child(part)
	return part


## A limb or a stalk: a capsule of a radius and length, hanging down from its joint's origin.
func _limb(
	parent: Node3D, limb_name: String, radius: float, length: float, material: Material
) -> MeshInstance3D:
	var limb := MeshInstance3D.new()
	limb.name = limb_name
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = maxf(length, radius * 2.0)
	capsule.radial_segments = 10
	capsule.rings = 2
	capsule.material = material
	limb.mesh = capsule
	limb.position = Vector3(0.0, -length * 0.5 + radius, 0.0)
	parent.add_child(limb)
	return limb


## A joint under parent at a point, for parts that swing.
static func _joint(parent: Node3D, joint_name: String, at: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.name = joint_name
	joint.position = at
	parent.add_child(joint)
	return joint


static func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
