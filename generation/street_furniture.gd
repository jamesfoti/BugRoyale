class_name StreetFurniture
extends Node3D
## The street's furniture, placed by rules from the world's seed along the street that
## NeighborhoodPlanner laid out (it hands over the layout and the graded street's height):
## fire hydrants at the curb on both sidewalks, every HYDRANT_SPACING_MIN to _MAX along the
## street; streetlights at the curb, sides taking turns, every LIGHT_SPACING_MIN to _MAX, lit by
## night; a mailbox at the curb by each house's front walk and a wheelie bin at the walk's
## yard end; benches on the verge facing the street, and trees along it. Nothing stands on a
## front walk or crowds another piece (PIECE_GAP).
##
## Every size is a real-world metre, built at STRUCTURE_SCALE. Every piece collides on
## MapInfo.STRUCTURE_LAYER: bugs bump into it and climb it.

const STRUCTURE_SCALE: float = 80.0
const HYDRANT_SPACING_MIN: float = 24.0
const HYDRANT_SPACING_MAX: float = 40.0
const LIGHT_SPACING_MIN: float = 26.0
const LIGHT_SPACING_MAX: float = 34.0
const TREE_SPACING_MIN: float = 9.0
const TREE_SPACING_MAX: float = 14.0
const BENCHES_MIN: int = 1
const BENCHES_MAX: int = 3
## How far a piece stands in from the curb, and the least gap along the street between two.
const CURB_SETBACK: float = 0.35
const PIECE_GAP: float = 1.6
## A streetlight's height, its arm out over the road, and its lamp's reach and brightness.
const LIGHT_HEIGHT: float = 6.0
const LIGHT_ARM: float = 1.6
const LAMP_RANGE: float = 11.0
const LAMP_ENERGY: float = 2.4
const LIGHT_EVERY: int = 30
const HYDRANT_COLORS: Array[Color] = [
	Color(0.72, 0.12, 0.08), Color(0.85, 0.68, 0.1), Color(0.75, 0.75, 0.72)
]
const BIN_COLORS: Array[Color] = [
	Color(0.15, 0.32, 0.2), Color(0.18, 0.24, 0.42), Color(0.22, 0.22, 0.24)
]
const POLE_COLOR := Color(0.32, 0.33, 0.34)
const LAMP_COLOR := Color(1.0, 0.86, 0.62)
const WOOD_COLOR := Color(0.45, 0.3, 0.18)
const MAILBOX_COLOR := Color(0.2, 0.2, 0.22)
const BARK_COLOR := Color(0.33, 0.24, 0.17)
const CANOPY_COLORS: Array[Color] = [
	Color(0.24, 0.45, 0.2), Color(0.3, 0.52, 0.24), Color(0.2, 0.4, 0.18)
]

## The street's layout (NeighborhoodPlanner.lay_out, in world metres), the graded street's
## height, the paving's height over it, and the seed.
var layout: Dictionary = {}
var level: float = 0.0
var paved: float = 0.0
var seed_value: int = 0

var _s: float = STRUCTURE_SCALE
var _rng := RandomNumberGenerator.new()
var _materials: Dictionary = {}
var _lamps: Array[OmniLight3D] = []
var _cycle: DayCycle
var _frame: int = 0
## Taken stretches along the street, per side ("near", "far", "verge"): [from z, to z].
var _taken: Dictionary = {"near": [], "far": [], "verge": []}


## Lays the furniture out and builds it; a summary of what stands.
func build() -> String:
	_rng.seed = seed_value
	var near: Rect2 = (layout["sidewalks"] as Array)[1]
	var far: Rect2 = (layout["sidewalks"] as Array)[0]
	var verge: Rect2 = layout["verge"]
	var span := Vector2(near.position.y + 2.0 * _s, near.end.y - 2.0 * _s)
	var walk_top: float = level + paved
	# The front walks: nothing on them, and a mailbox and a bin by each.
	var mailboxes: int = 0
	for walk: Rect2 in layout.get("walks", []):
		if not walk.has_area():
			continue
		_take("near", walk.position.y - 0.4 * _s, walk.end.y + 0.4 * _s)
		var side: float = 1.0 if _rng.randf() < 0.5 else -1.0
		var post_z: float = walk.get_center().y + side * (walk.size.y * 0.5 + 0.5 * _s)
		_mailbox(Vector3(near.position.x + CURB_SETBACK * _s, walk_top, post_z))
		_take("near", post_z - 0.5 * _s, post_z + 0.5 * _s)
		var bin_z: float = walk.get_center().y - side * (walk.size.y * 0.5 + 0.7 * _s)
		_bin(Vector3(near.end.x - 0.5 * _s, walk_top, bin_z))
		mailboxes += 1
	# Streetlights, sides taking turns.
	var lights: int = 0
	var z: float = span.x + _rng.randf_range(2.0, 8.0) * _s
	var on_near: bool = _rng.randf() < 0.5
	while z < span.y:
		var side_name: String = "near" if on_near else "far"
		var placed_at: float = _free_spot(side_name, z, 1.0 * _s)
		if not is_nan(placed_at):
			var x: float = (
				near.position.x + CURB_SETBACK * _s if on_near else far.end.x - CURB_SETBACK * _s
			)
			_streetlight(Vector3(x, walk_top, placed_at), 1.0 if on_near else -1.0)
			_take(side_name, placed_at - 0.6 * _s, placed_at + 0.6 * _s)
			lights += 1
		on_near = not on_near
		z += _rng.randf_range(LIGHT_SPACING_MIN, LIGHT_SPACING_MAX) * _s
	# Hydrants on both sidewalks.
	var hydrants: int = 0
	var hydrant_color: Color = HYDRANT_COLORS[_rng.randi() % HYDRANT_COLORS.size()]
	for side_name: String in ["near", "far"]:
		z = span.x + _rng.randf_range(4.0, 16.0) * _s
		while z < span.y:
			var placed_at: float = _free_spot(side_name, z, 0.6 * _s)
			if not is_nan(placed_at):
				var x: float = (
					near.position.x + CURB_SETBACK * _s
					if side_name == "near"
					else far.end.x - CURB_SETBACK * _s
				)
				_hydrant(Vector3(x, walk_top, placed_at), hydrant_color)
				_take(side_name, placed_at - 0.4 * _s, placed_at + 0.4 * _s)
				hydrants += 1
			z += _rng.randf_range(HYDRANT_SPACING_MIN, HYDRANT_SPACING_MAX) * _s
	# Benches on the verge, facing the street, then trees along it.
	var benches: int = 0
	for _bench: int in _rng.randi_range(BENCHES_MIN, BENCHES_MAX):
		for _try: int in 20:
			var placed_at: float = _free_spot("verge", _rng.randf_range(span.x, span.y), 1.2 * _s)
			if not is_nan(placed_at):
				_bench_at(Vector3(verge.end.x - 0.7 * _s, level, placed_at))
				_take("verge", placed_at - 1.2 * _s, placed_at + 1.2 * _s)
				benches += 1
				break
	var trees: int = 0
	z = span.x + _rng.randf_range(2.0, 6.0) * _s
	while z < span.y:
		var placed_at: float = _free_spot("verge", z, 2.2 * _s)
		if not is_nan(placed_at):
			var x: float = verge.position.x + verge.size.x * _rng.randf_range(0.35, 0.55)
			_tree(Vector3(x, level, placed_at))
			_take("verge", placed_at - 0.6 * _s, placed_at + 0.6 * _s)
			trees += 1
		z += _rng.randf_range(TREE_SPACING_MIN, TREE_SPACING_MAX) * _s
	return (
		"%d streetlights, %d hydrants, %d mailboxes and bins, %d benches, %d trees"
		% [lights, hydrants, mailboxes, benches, trees]
	)


## The streetlights burn from dusk to dawn.
func _process(_delta: float) -> void:
	_frame += 1
	if _lamps.is_empty() or _frame % LIGHT_EVERY != 1:
		return
	if _cycle == null:
		var cycles: Array[Node] = get_tree().root.find_children("*", "DayCycle", true, false)
		if cycles.is_empty():
			return
		_cycle = cycles[0] as DayCycle
	var dark: float = clampf(1.0 - _cycle.daylight(), 0.0, 1.0)
	for lamp: OmniLight3D in _lamps:
		lamp.visible = dark > 0.05
		lamp.light_energy = LAMP_ENERGY * dark


## Where a piece may stand near a spot along the street on a side: the spot, or just past
## whatever is in the way (NAN when nothing near is free).
func _free_spot(side_name: String, along: float, half: float) -> float:
	for nudge: float in [0.0, 1.0, -1.0, 2.0, -2.0, 3.0]:
		var at: float = along + nudge * PIECE_GAP * _s
		var free: bool = true
		for stretch: Array in _taken[side_name]:
			if (
				at + half + PIECE_GAP * _s * 0.5 > stretch[0]
				and at - half - PIECE_GAP * _s * 0.5 < stretch[1]
			):
				free = false
				break
		if free:
			return at
	return NAN


func _take(side_name: String, from: float, to: float) -> void:
	(_taken[side_name] as Array).append([from, to])


# --- The pieces ----------------------------------------------------------------------------------


func _hydrant(at: Vector3, color: Color) -> void:
	var piece := _piece("Hydrant", at)
	var paint: StandardMaterial3D = _material(color)
	_cylinder(piece, 0.13, 0.08, Vector3(0.0, 0.04, 0.0), paint)
	_cylinder(piece, 0.11, 0.5, Vector3(0.0, 0.33, 0.0), paint)
	_cylinder(piece, 0.13, 0.06, Vector3(0.0, 0.6, 0.0), paint)
	_cylinder(piece, 0.07, 0.08, Vector3(0.0, 0.67, 0.0), paint)
	for side: float in [-1.0, 1.0]:
		var nozzle: MeshInstance3D = _cylinder(
			piece, 0.045, 0.16, Vector3(0.0, 0.4, side * 0.12), paint, false
		)
		nozzle.rotation.x = PI * 0.5
	_cylinder_collider(piece, 0.13, 0.7, Vector3(0.0, 0.35, 0.0))


## A pole at the curb with its arm out over the road (`toward`: +1 the road is -x of it).
func _streetlight(at: Vector3, toward: float) -> void:
	var piece := _piece("Streetlight", at)
	var metal: StandardMaterial3D = _material(POLE_COLOR)
	_cylinder(piece, 0.16, 0.3, Vector3(0.0, 0.15, 0.0), metal)
	_cylinder(piece, 0.07, LIGHT_HEIGHT, Vector3(0.0, LIGHT_HEIGHT * 0.5, 0.0), metal)
	var arm_middle := Vector3(-toward * LIGHT_ARM * 0.5, LIGHT_HEIGHT - 0.1, 0.0)
	_box(piece, Vector3(LIGHT_ARM, 0.07, 0.07), arm_middle, metal)
	var head := Vector3(-toward * LIGHT_ARM, LIGHT_HEIGHT - 0.18, 0.0)
	_box(piece, Vector3(0.55, 0.12, 0.26), head, metal)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = LAMP_COLOR
	glow.emission_enabled = true
	glow.emission = LAMP_COLOR
	glow.emission_energy_multiplier = 1.2
	_box(piece, Vector3(0.45, 0.03, 0.2), head + Vector3.DOWN * 0.07, glow, false)
	var lamp := OmniLight3D.new()
	lamp.name = "Lamp"
	lamp.light_color = LAMP_COLOR
	lamp.omni_range = LAMP_RANGE * _s
	lamp.omni_attenuation = 1.1
	lamp.shadow_enabled = false
	lamp.visible = false
	lamp.position = (head + Vector3.DOWN * 0.4) * _s
	piece.add_child(lamp)
	_lamps.append(lamp)
	_cylinder_collider(piece, 0.16, LIGHT_HEIGHT, Vector3(0.0, LIGHT_HEIGHT * 0.5, 0.0))
	_box_collider(piece, Vector3(LIGHT_ARM, 0.12, 0.12), arm_middle)
	_box_collider(piece, Vector3(0.55, 0.14, 0.26), head)


func _mailbox(at: Vector3) -> void:
	var piece := _piece("Mailbox", at)
	_box(piece, Vector3(0.09, 1.0, 0.09), Vector3(0.0, 0.5, 0.0), _material(WOOD_COLOR))
	_box(piece, Vector3(0.48, 0.22, 0.24), Vector3(0.0, 1.11, 0.0), _material(MAILBOX_COLOR))
	_box(
		piece, Vector3(0.03, 0.14, 0.04), Vector3(0.1, 1.29, 0.13), _material(Color(0.8, 0.1, 0.08))
	)
	_box_collider(piece, Vector3(0.09, 1.0, 0.09), Vector3(0.0, 0.5, 0.0))
	_box_collider(piece, Vector3(0.48, 0.22, 0.24), Vector3(0.0, 1.11, 0.0))


func _bin(at: Vector3) -> void:
	var piece := _piece("Bin", at)
	var color: Color = BIN_COLORS[_rng.randi() % BIN_COLORS.size()]
	_box(piece, Vector3(0.58, 0.92, 0.7), Vector3(0.0, 0.46, 0.0), _material(color))
	_box(
		piece, Vector3(0.62, 0.05, 0.74), Vector3(0.0, 0.945, 0.0), _material(color.darkened(0.25))
	)
	for side: float in [-1.0, 1.0]:
		var wheel: MeshInstance3D = _cylinder(
			piece,
			0.09,
			0.05,
			Vector3(side * 0.3, 0.09, -0.3),
			_material(Color(0.1, 0.1, 0.1)),
			false
		)
		wheel.rotation.z = PI * 0.5
	_box_collider(piece, Vector3(0.62, 0.97, 0.74), Vector3(0.0, 0.485, 0.0))


## A bench on the verge facing the street (+x).
func _bench_at(at: Vector3) -> void:
	var piece := _piece("Bench", at)
	var wood: StandardMaterial3D = _material(WOOD_COLOR)
	var metal: StandardMaterial3D = _material(POLE_COLOR)
	_box(piece, Vector3(0.45, 0.05, 1.7), Vector3(0.0, 0.45, 0.0), wood)
	_box(piece, Vector3(0.05, 0.38, 1.7), Vector3(-0.22, 0.72, 0.0), wood)
	for along: float in [-0.75, 0.75]:
		_box(piece, Vector3(0.42, 0.45, 0.05), Vector3(0.0, 0.225, along), metal)
	_box_collider(piece, Vector3(0.45, 0.48, 1.7), Vector3(0.0, 0.24, 0.0))
	_box_collider(piece, Vector3(0.06, 0.4, 1.7), Vector3(-0.22, 0.72, 0.0))


func _tree(at: Vector3) -> void:
	var piece := _piece("VergeTree", at)
	var height: float = _rng.randf_range(4.0, 5.5)
	_cylinder(piece, 0.2, height, Vector3(0.0, height * 0.5, 0.0), _material(BARK_COLOR))
	for _ball: int in 4:
		var radius: float = _rng.randf_range(1.4, 2.2)
		var ball := MeshInstance3D.new()
		ball.name = "Canopy"
		var sphere := SphereMesh.new()
		sphere.radius = radius * _s
		sphere.height = radius * 1.8 * _s
		sphere.radial_segments = 14
		sphere.rings = 8
		ball.mesh = sphere
		ball.material_override = _material(CANOPY_COLORS[_rng.randi() % CANOPY_COLORS.size()])
		ball.position = (
			Vector3(
				_rng.randf_range(-1.0, 1.0),
				height + _rng.randf_range(-0.2, 1.2),
				_rng.randf_range(-1.0, 1.0)
			)
			* _s
		)
		ball.layers = Weather.RAIN_THROUGH_LAYER
		piece.add_child(ball)
	_cylinder_collider(piece, 0.2, height, Vector3(0.0, height * 0.5, 0.0))


# --- Building blocks (real metres, scaled) -------------------------------------------------------


func _piece(piece_name: String, at: Vector3) -> Node3D:
	var piece := Node3D.new()
	piece.name = piece_name
	add_child(piece, true)
	piece.position = at
	return piece


func _box(
	parent: Node3D, size: Vector3, at: Vector3, material: Material, shadow: bool = true
) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size * _s
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = at * _s
	if not shadow:
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh_instance)
	return mesh_instance


func _cylinder(
	parent: Node3D,
	radius: float,
	height: float,
	at: Vector3,
	material: Material,
	shadow: bool = true
) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * _s
	mesh.bottom_radius = radius * _s
	mesh.height = height * _s
	mesh.radial_segments = 12
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = at * _s
	if not shadow:
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh_instance)
	return mesh_instance


func _box_collider(parent: Node3D, size: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size * _s
	_collider(parent, shape, at)


func _cylinder_collider(parent: Node3D, radius: float, height: float, at: Vector3) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius * _s
	shape.height = height * _s
	_collider(parent, shape, at)


func _collider(parent: Node3D, shape: Shape3D, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = MapInfo.STRUCTURE_LAYER
	body.collision_mask = 0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	body.position = at * _s
	parent.add_child(body)


func _material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.85
		_materials[key] = material
	return _materials[key]
