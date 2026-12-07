class_name CropMeshes
extends RefCounted
## The seeds and plants of Crops, built in code from spheres, cylinders and cones merged into one
## mesh a thing (one surface a colour). A seed is centred on its origin, about a bug's length;
## a plant stands on its origin at its full grown size (CropPlant scales it while it grows).
## Each plant has a young look (stalk and leaves) and a grown one (with its flower or fruit).

const ROUGHNESS: float = 0.85

const STALK := Color(0.36, 0.55, 0.2)
const LEAF := Color(0.3, 0.52, 0.18)
const LEAF_DARK := Color(0.2, 0.42, 0.14)
const SUNFLOWER_DISC := Color(0.32, 0.2, 0.1)
const SUNFLOWER_PETAL := Color(0.98, 0.78, 0.1)
const SUNFLOWER_SEED := Color(0.13, 0.12, 0.11)
const SUNFLOWER_STRIPE := Color(0.85, 0.82, 0.72)
const BEAN_SEED := Color(0.55, 0.16, 0.12)
const BEAN_EYE := Color(0.95, 0.92, 0.85)
const BEAN_POD := Color(0.45, 0.7, 0.25)
const PUMPKIN_SEED := Color(0.94, 0.89, 0.72)
const PUMPKIN_RIM := Color(0.84, 0.77, 0.58)
const PUMPKIN := Color(0.93, 0.5, 0.1)
const PUMPKIN_RIB := Color(0.86, 0.43, 0.07)
const PUMPKIN_STEM := Color(0.42, 0.38, 0.18)
const CLOVER_LEAF := Color(0.28, 0.55, 0.2)
const CLOVER_FLOWER := Color(0.95, 0.86, 0.9)
const CLOVER_FLORET := Color(0.9, 0.6, 0.75)
const CACTUS := Color(0.3, 0.52, 0.3)
const CACTUS_SPINE := Color(0.95, 0.92, 0.75)
const CACTUS_FRUIT := Color(0.72, 0.12, 0.32)


## Parts merged by colour into one mesh.
class Parts:
	var _tools: Dictionary = {}

	func add(primitive: PrimitiveMesh, color: Color, at: Transform3D) -> void:
		var tool: SurfaceTool = _tools.get(color) as SurfaceTool
		if tool == null:
			tool = SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			_tools[color] = tool
		tool.append_from(primitive, 0, at)

	func commit() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		for color: Color in _tools:
			var tool: SurfaceTool = _tools[color]
			tool.commit(mesh)
			var material := StandardMaterial3D.new()
			material.albedo_color = color
			material.roughness = ROUGHNESS
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
			mesh.surface_set_material(mesh.get_surface_count() - 1, material)
		return mesh


static func seed_mesh(kind: Crops.Kind) -> ArrayMesh:
	var parts := Parts.new()
	match kind:
		Crops.Kind.SUNFLOWER:
			_ball(parts, Vector3.ZERO, Vector3(0.55, 0.35, 1.25), SUNFLOWER_SEED)
			for side: float in [-0.15, 0.0, 0.15]:
				_ball(parts, Vector3(side, 0.01, 0.0), Vector3(0.07, 0.36, 1.18), SUNFLOWER_STRIPE)
		Crops.Kind.BEAN:
			for side: float in [-1.0, 1.0]:
				_ball(
					parts,
					Vector3(0.0, 0.0, side * 0.25),
					Vector3(0.5, 0.42, 0.65),
					BEAN_SEED,
					Vector3(0.0, side * 0.35, 0.0)
				)
			_ball(parts, Vector3(0.2, 0.0, 0.0), Vector3(0.12, 0.2, 0.3), BEAN_EYE)
		Crops.Kind.PUMPKIN:
			_ball(parts, Vector3.ZERO, Vector3(0.8, 0.1, 1.2), PUMPKIN_RIM)
			_ball(parts, Vector3.ZERO, Vector3(0.72, 0.2, 1.1), PUMPKIN_SEED)
		Crops.Kind.CLOVER:
			_ball(parts, Vector3.ZERO, Vector3.ONE * 0.95, CLOVER_FLOWER)
			for index: int in 10:
				var turn: float = TAU * float(index) / 10.0
				var tilt: float = 0.45 if index % 2 == 0 else -0.1
				var at := Vector3(cos(turn), tilt, sin(turn)) * 0.42
				_ball(parts, at, Vector3.ONE * 0.28, CLOVER_FLORET)
			_segment(parts, Vector3(0.0, -0.3, 0.0), Vector3(0.0, -0.75, 0.25), 0.07, STALK)
		Crops.Kind.CACTUS:
			_ball(parts, Vector3.ZERO, Vector3(0.7, 1.0, 0.7), CACTUS_FRUIT)
			for index: int in 8:
				var turn: float = TAU * float(index) / 8.0
				var foot := Vector3(
					cos(turn) * 0.33, 0.15 if index % 2 == 0 else -0.15, sin(turn) * 0.33
				)
				_segment(parts, foot, foot * 1.55, 0.025, CACTUS_SPINE)
	return parts.commit()


static func plant_mesh(kind: Crops.Kind, grown: bool) -> ArrayMesh:
	var parts := Parts.new()
	var height: float = float(Crops.info(kind)["height"])
	match kind:
		Crops.Kind.SUNFLOWER:
			_sunflower(parts, height, grown)
		Crops.Kind.BEAN:
			_bean(parts, height, grown)
		Crops.Kind.PUMPKIN:
			_pumpkin(parts, grown)
		Crops.Kind.CLOVER:
			_clover(parts, float(Crops.info(kind)["cover"]), grown)
		Crops.Kind.CACTUS:
			_cactus(parts, height, grown)
	return parts.commit()


static func _sunflower(parts: Parts, height: float, grown: bool) -> void:
	var top := Vector3(0.0, height * 0.96, 0.0)
	_segment(parts, Vector3.ZERO, top, 0.8, STALK)
	for index: int in 6:
		var rise: float = lerpf(0.2, 0.75, float(index) / 5.0) * height
		var turn: float = float(index) * 2.4
		var out := Vector3(cos(turn), 0.0, sin(turn))
		_ball(
			parts,
			out * 3.6 + Vector3(0.0, rise, 0.0),
			Vector3(4.0, 0.25, 6.5),
			LEAF,
			_facing(out, 0.35)
		)
	if not grown:
		_ball(parts, top, Vector3.ONE * 3.2, LEAF_DARK)
		return
	# The head faces the morning, tipped forward on its neck.
	var head := Basis.from_euler(Vector3(deg_to_rad(55.0), 0.0, 0.0))
	var centre: Vector3 = top + head * Vector3(0.0, 0.8, 0.0)
	parts.add(
		_unit_cylinder(),
		SUNFLOWER_DISC,
		Transform3D(head * Basis.from_scale(Vector3(11.0, 1.4, 11.0)), centre)
	)
	for index: int in 18:
		var turn: float = TAU * float(index) / 18.0
		var out: Vector3 = head * Vector3(cos(turn), 0.0, sin(turn))
		var petal_basis: Basis = (
			Basis.looking_at(out, head * Vector3.UP) * Basis.from_scale(Vector3(1.6, 0.25, 4.4))
		)
		parts.add(_unit_sphere(), SUNFLOWER_PETAL, Transform3D(petal_basis, centre + out * 7.2))


static func _bean(parts: Parts, height: float, grown: bool) -> void:
	# A vine twining up round its line.
	var steps: int = 14
	var previous := Vector3.ZERO
	for step: int in range(1, steps + 1):
		var share: float = float(step) / float(steps)
		var turn: float = share * TAU * 2.5
		var point := Vector3(cos(turn) * 0.8, share * height, sin(turn) * 0.8)
		_segment(parts, previous, point, 0.35, STALK)
		previous = point
	for index: int in 12:
		var rise: float = lerpf(0.12, 0.95, float(index) / 11.0) * height
		var turn: float = float(index) * 2.1
		var out := Vector3(cos(turn), 0.0, sin(turn))
		_ball(
			parts,
			out * 2.0 + Vector3(0.0, rise, 0.0),
			Vector3(2.4, 0.2, 3.2),
			LEAF,
			_facing(out, 0.5)
		)
		if grown and index % 2 == 0:
			_ball(
				parts, out * 1.8 + Vector3(0.0, rise - 2.6, 0.0), Vector3(0.6, 4.6, 0.6), BEAN_POD
			)


static func _pumpkin(parts: Parts, grown: bool) -> void:
	for index: int in 7:
		var turn: float = float(index) * TAU / 7.0 + 0.3
		var out := Vector3(cos(turn), 0.0, sin(turn))
		var reach: float = 4.0 + float(index % 3) * 0.8
		_segment(parts, Vector3(0.0, 0.3, 0.0), out * reach + Vector3(0.0, 0.3, 0.0), 0.3, STALK)
		_ball(
			parts,
			out * reach + Vector3(0.0, 1.0, 0.0),
			Vector3(4.8, 0.3, 4.2),
			LEAF_DARK if index % 2 == 0 else LEAF,
			_facing(out, 0.2)
		)
	if not grown:
		_ball(parts, Vector3(0.0, 0.8, 0.0), Vector3.ONE * 1.6, BEAN_POD)
		return
	var middle := Vector3(0.0, 2.0, 0.0)
	_ball(parts, middle, Vector3(4.6, 3.7, 4.6), PUMPKIN)
	for index: int in 8:
		var turn: float = TAU * float(index) / 8.0
		var out := Vector3(cos(turn), 0.0, sin(turn))
		_ball(parts, middle + out * 1.15, Vector3(1.6, 3.6, 2.9), PUMPKIN_RIB, _facing(out, 0.0))
	_segment(
		parts, middle + Vector3(0.0, 1.7, 0.0), middle + Vector3(0.3, 2.7, 0.1), 0.3, PUMPKIN_STEM
	)


static func _clover(parts: Parts, reach: float, grown: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4421
	var count: int = 45 if grown else 16
	var spread: float = reach * (0.92 if grown else 0.45)
	for index: int in count:
		var turn: float = rng.randf() * TAU
		var out: float = sqrt(rng.randf()) * spread
		var foot := Vector3(cos(turn) * out, 0.0, sin(turn) * out)
		var top: Vector3 = foot + Vector3(0.0, rng.randf_range(1.6, 3.0), 0.0)
		_segment(parts, foot, top, 0.07, STALK)
		for leaflet: int in 3:
			var spin: float = turn + float(leaflet) * TAU / 3.0
			var side := Vector3(cos(spin), 0.0, sin(spin))
			_ball(
				parts, top + side * 0.45, Vector3(0.75, 0.1, 0.95), CLOVER_LEAF, _facing(side, 0.15)
			)
		if grown and index % 7 == 0:
			_ball(parts, top + Vector3(0.0, 0.9, 0.0), Vector3.ONE * 1.0, CLOVER_FLOWER)


static func _cactus(parts: Parts, height: float, grown: bool) -> void:
	var top := Vector3(0.0, height * 0.86, 0.0)
	_segment(parts, Vector3.ZERO, top, 1.0, CACTUS)
	_ball(parts, top, Vector3.ONE * 2.0, CACTUS)
	if grown:
		for side: float in [-1.0, 1.0]:
			var elbow := Vector3(side * 1.9, height * 0.42, 0.0)
			_segment(parts, Vector3(side * 0.6, height * 0.36, 0.0), elbow, 0.55, CACTUS)
			var tip: Vector3 = elbow + Vector3(0.0, height * (0.3 if side > 0.0 else 0.22), 0.0)
			_segment(parts, elbow, tip, 0.55, CACTUS)
			_ball(parts, tip, Vector3.ONE * 1.1, CACTUS)
		for index: int in 3:
			var turn: float = TAU * float(index) / 3.0
			_ball(
				parts,
				top + Vector3(cos(turn) * 0.7, 0.8, sin(turn) * 0.7),
				Vector3(0.55, 0.8, 0.55),
				CACTUS_FRUIT
			)
	for index: int in 28:
		var turn: float = float(index) * 2.4
		var rise: float = lerpf(0.08, 0.92, fposmod(float(index) * 0.37, 1.0)) * top.y
		var out := Vector3(cos(turn), 0.0, sin(turn))
		var foot: Vector3 = out * 0.95 + Vector3(0.0, rise, 0.0)
		_segment(parts, foot, foot + out * 0.7 + Vector3(0.0, 0.15, 0.0), 0.04, CACTUS_SPINE)


## A ball (a sphere stretched to `size` across), turned by `turn` (Euler radians) or `basis`.
static func _ball(
	parts: Parts,
	at: Vector3,
	size: Vector3,
	color: Color,
	turn: Variant = Vector3.ZERO,
) -> void:
	var basis: Basis = turn if turn is Basis else Basis.from_euler(turn as Vector3)
	parts.add(_unit_sphere(), color, Transform3D(basis * Basis.from_scale(size), at))


## A cylinder of a radius from one point to another.
static func _segment(parts: Parts, from: Vector3, to: Vector3, radius: float, color: Color) -> void:
	var along: Vector3 = to - from
	var length: float = along.length()
	if length <= 0.001:
		return
	var basis := Basis(Quaternion(Vector3.UP, along / length))
	parts.add(
		_unit_cylinder(),
		color,
		Transform3D(
			basis * Basis.from_scale(Vector3(radius * 2.0, length, radius * 2.0)), (from + to) * 0.5
		)
	)


## A leaf lying out along a direction, its far end tipped down by `droop` (radians).
static func _facing(out: Vector3, droop: float) -> Basis:
	var flat := Vector3(out.x, 0.0, out.z)
	if flat.length() < 0.001:
		return Basis()
	return (
		Basis.looking_at(flat.normalized(), Vector3.UP)
		* Basis.from_euler(Vector3(-droop, 0.0, 0.0))
	)


static func _unit_sphere() -> SphereMesh:
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 6
	return sphere


static func _unit_cylinder() -> CylinderMesh:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.5
	cylinder.bottom_radius = 0.5
	cylinder.height = 1.0
	cylinder.radial_segments = 8
	cylinder.rings = 1
	return cylinder
