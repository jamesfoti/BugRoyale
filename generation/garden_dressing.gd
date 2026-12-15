class_name GardenDressing
extends RefCounted
## What the garden's features have that is not the terrain's own (GardenExtras builds the rest
## as solids): a tree's canopy, a vegetable patch's chicken wire and tomato cages, and string
## lights. Built into a parent node when the garden builds, from the same feature dictionaries.

## A tree's canopy: how many balls, their radii and how far they spread (real metres).
const CANOPY_BALLS := Vector2i(5, 8)
const CANOPY_RADIUS := Vector2(0.7, 1.2)
const CANOPY_SPREAD: float = 0.9
const CANOPY_COLORS: Array[Color] = [
	Color(0.27, 0.5, 0.2), Color(0.34, 0.56, 0.24), Color(0.22, 0.44, 0.18), Color(0.6, 0.3, 0.15)
]
## Chicken wire: its mesh, its wire and colour.
const CHICKEN_PITCH: float = 0.025
const CHICKEN_WIRE: float = 0.0015
const CHICKEN_COLOR := Color(0.62, 0.64, 0.62)
## A tomato cage: its rings' radii at the foot and the top, its height, and its rod.
const CAGE_FOOT: float = 0.14
const CAGE_TOP: float = 0.24
const CAGE_HEIGHT: float = 1.1
const CAGE_ROD: float = 0.005
const CAGE_COLOR := Color(0.55, 0.57, 0.58)


## The dressing of one feature (nothing for most kinds). origin: the garden's centre; scale:
## world metres per real one; ground(world Vector3) -> the dirt's height there.
static func build(
	parent: Node3D, feature: Dictionary, origin: Vector3, scale: float, ground: Callable
) -> void:
	match int(feature["kind"]):
		GardenFeatures.Kind.TREE:
			_canopy(parent, feature, origin, scale, ground)
		GardenFeatures.Kind.VEG_PATCH:
			_chicken_wire(parent, feature, origin, scale, ground)
			_cages(parent, feature, origin, scale, ground)
		GardenFeatures.Kind.STRING_LIGHTS:
			_string_lights(parent, feature, origin, scale, ground)


static func _world(origin: Vector3, scale: float, point: Vector2) -> Vector3:
	return Vector3(origin.x + point.x * scale, 0.0, origin.z + point.y * scale)


static func _canopy(
	parent: Node3D, feature: Dictionary, origin: Vector3, scale: float, ground: Callable
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(feature["canopy"])
	var trunk_foot: Vector3 = _world(origin, scale, feature["at"])
	trunk_foot.y = float(ground.call(trunk_foot))
	var solid_top: float = trunk_foot.y + float(feature["solid"]) * scale
	var tree := Node3D.new()
	tree.name = "TreeCanopy"
	parent.add_child(tree)
	# Autumn now and then: one tree in five turns.
	var colors: Array[Color] = CANOPY_COLORS.slice(0, 3)
	if rng.randf() < 0.2:
		colors = [CANOPY_COLORS[3], CANOPY_COLORS[3] * 1.15, CANOPY_COLORS[0]]
	var upper := MeshInstance3D.new()
	upper.name = "UpperTrunk"
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = float(feature["trunk"]) * 0.6 * scale
	trunk_mesh.bottom_radius = float(feature["trunk"]) * scale
	trunk_mesh.height = 0.9 * scale
	upper.mesh = trunk_mesh
	upper.material_override = _flat(GardenExtras.BARK_COLOR)
	upper.position = Vector3(trunk_foot.x, solid_top + 0.4 * scale, trunk_foot.z)
	tree.add_child(upper)
	for index: int in rng.randi_range(CANOPY_BALLS.x, CANOPY_BALLS.y):
		var radius: float = rng.randf_range(CANOPY_RADIUS.x, CANOPY_RADIUS.y) * scale
		var ball := MeshInstance3D.new()
		ball.name = "Canopy"
		var sphere := SphereMesh.new()
		sphere.radius = radius
		sphere.height = radius * 1.7
		sphere.radial_segments = 14
		sphere.rings = 8
		ball.mesh = sphere
		ball.material_override = _flat(colors[rng.randi_range(0, colors.size() - 1)])
		ball.position = Vector3(
			trunk_foot.x + rng.randf_range(-CANOPY_SPREAD, CANOPY_SPREAD) * scale,
			solid_top + rng.randf_range(0.3, 1.4) * scale,
			trunk_foot.z + rng.randf_range(-CANOPY_SPREAD, CANOPY_SPREAD) * scale
		)
		# Rain falls through the leaves (Weather's heightfield leaves them out).
		ball.layers = Weather.RAIN_THROUGH_LAYER
		tree.add_child(ball)


## Chicken wire between the patch's posts, a wall a bug can't pass (a pickaxe breaks a bay
## out); the gate is left open.
static func _chicken_wire(
	parent: Node3D, feature: Dictionary, origin: Vector3, scale: float, ground: Callable
) -> void:
	var fabric := ShaderMaterial.new()
	fabric.shader = GardenBuilder.CHAIN_LINK_SHADER
	fabric.set_shader_parameter("mesh_pitch", CHICKEN_PITCH * scale)
	fabric.set_shader_parameter("wire_width", CHICKEN_WIRE * scale)
	fabric.set_shader_parameter("wire_color", CHICKEN_COLOR)
	var wire := _flat(CHICKEN_COLOR)
	var height: float = (float(feature["post_height"]) - 0.08) * scale
	var fence := Node3D.new()
	fence.name = "ChickenWire"
	parent.add_child(fence)
	for bay: Dictionary in GardenExtras.veg_bays(feature):
		var from: Vector3 = _world(origin, scale, bay["from"])
		var to: Vector3 = _world(origin, scale, bay["to"])
		var middle: Vector3 = (from + to) * 0.5
		var foot: float = minf(float(ground.call(from)), float(ground.call(to))) - 0.02 * scale
		var width: float = from.distance_to(to) - GardenExtras.VEG_POST * scale
		var sheet: ShaderMaterial = fabric.duplicate()
		sheet.set_shader_parameter("sheet_size", Vector2(width, height))
		var panel: FencePanel = FencePanel.create(width, height, sheet, wire, 0.002 * scale, true)
		var direction: Vector3 = (to - from).normalized()
		panel.position = Vector3(middle.x, foot, middle.z)
		panel.rotation = Vector3(0.0, atan2(direction.x, direction.z) + PI * 0.5, 0.0)
		fence.add_child(panel)


## Wire cages over the tomatoes: four legs leaning out, three rings; the legs climbable.
static func _cages(
	parent: Node3D, feature: Dictionary, origin: Vector3, scale: float, ground: Callable
) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := StaticBody3D.new()
	body.name = "TomatoCages"
	body.collision_layer = MapInfo.TERRAIN_LAYER
	body.collision_mask = 0
	var rod: float = CAGE_ROD * scale
	for spot: Vector2 in GardenExtras.veg_cages(feature):
		var foot: Vector3 = _world(origin, scale, spot)
		foot.y = float(ground.call(foot)) - 0.1 * scale
		var height: float = CAGE_HEIGHT * scale
		for leg: int in 4:
			var angle: float = TAU * leg / 4.0 + PI * 0.25
			var way := Vector3(cos(angle), 0.0, sin(angle))
			var from: Vector3 = foot + way * CAGE_FOOT * scale
			var to: Vector3 = foot + way * CAGE_TOP * scale + Vector3.UP * height
			StringLights._rod(tool, from, to, rod)
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(rod * 2.0, from.distance_to(to), rod * 2.0)
			shape.shape = box
			shape.transform = Transform3D(
				Basis(Quaternion(Vector3.UP, (to - from).normalized())), (from + to) * 0.5
			)
			body.add_child(shape)
		for level: float in [0.3, 0.65, 1.0]:
			var radius: float = lerpf(CAGE_FOOT, CAGE_TOP, level) * scale
			var previous: Vector3 = foot + Vector3(radius, level * height, 0.0)
			for step: int in range(1, 13):
				var angle: float = TAU * step / 12.0
				var point: Vector3 = (
					foot + Vector3(cos(angle) * radius, level * height, sin(angle) * radius)
				)
				StringLights._rod(tool, previous, point, rod)
				previous = point
	if body.get_child_count() == 0:
		body.free()
		return
	tool.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = "Wire"
	mesh.mesh = tool.commit()
	mesh.material_override = _flat(CAGE_COLOR)
	body.add_child(mesh)
	parent.add_child(body)


static func _string_lights(
	parent: Node3D, feature: Dictionary, origin: Vector3, scale: float, ground: Callable
) -> void:
	var spans: Array = []
	for span: Dictionary in feature["spans"]:
		var ends: Array[Vector3] = []
		for end: Vector3 in [span["from"], span["to"]]:
			var at: Vector3 = _world(origin, scale, Vector2(end.x, end.z))
			at.y = float(ground.call(at)) + end.y * scale
			ends.append(at)
		spans.append({"from": ends[0], "to": ends[1]})
	parent.add_child(StringLights.create(spans, scale))


static func _flat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material
