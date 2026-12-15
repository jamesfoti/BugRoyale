class_name FencePanel
extends StaticBody3D
## One bay of a chain-link fence, between two posts: the diamond fabric and the tension wire
## along its foot. A pickaxe breaks it out (pickaxe_strike); the posts and the top rail are the
## terrain's own and dig like the ground. Its thin collider is on MapInfo.BREAKABLE_LAYER, which
## only a pickaxe's aim meets: bugs are kept in by the fence's barrier, not by the fabric.

## How much of a pickaxe a bay takes before it breaks out (TerrainBrush.STRIKE_PER_SECOND a
## second while held).
const HEALTH: float = 30.0

var _left: float = HEALTH


## A bay `width` wide (along local X) and `height` tall, its foot at the origin: the fabric in
## `fabric`, the tension wire `wire_radius` thick in `wire`. blocks: a wall bugs can't pass
## (MapInfo.STRUCTURE_LAYER too) until a pickaxe breaks it out, for a fence with no barrier.
static func create(
	width: float,
	height: float,
	fabric: Material,
	wire: Material,
	wire_radius: float,
	blocks: bool = false
) -> FencePanel:
	var panel := FencePanel.new()
	panel.name = "FencePanel"
	panel.collision_layer = MapInfo.BREAKABLE_LAYER
	if blocks:
		panel.collision_layer |= MapInfo.STRUCTURE_LAYER
	panel.collision_mask = 0
	var sheet := MeshInstance3D.new()
	sheet.name = "Fabric"
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	sheet.mesh = quad
	sheet.material_override = fabric
	sheet.position = Vector3(0.0, height * 0.5, 0.0)
	panel.add_child(sheet)
	var tension := MeshInstance3D.new()
	tension.name = "TensionWire"
	var tube := CylinderMesh.new()
	tube.top_radius = wire_radius
	tube.bottom_radius = wire_radius
	tube.height = width
	tube.radial_segments = 8
	tension.mesh = tube
	tension.material_override = wire
	tension.position = Vector3(0.0, wire_radius * 2.0, 0.0)
	tension.rotation = Vector3(0.0, 0.0, PI * 0.5)
	panel.add_child(tension)
	var shape_node := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, maxf(wire_radius * 2.0, 0.5))
	shape_node.shape = box
	shape_node.position = Vector3(0.0, height * 0.5, 0.0)
	panel.add_child(shape_node)
	return panel


## A pickaxe stroke (TerrainBrush): the bay breaks out once it has taken HEALTH.
func pickaxe_strike(damage: float) -> void:
	_left -= damage
	if _left <= 0.0:
		queue_free()
