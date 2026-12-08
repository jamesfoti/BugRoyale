class_name HouseBuilder
extends Node3D
## Builds the house over a crawlspace (CrawlspaceBuilder) on the backyard map: four walls on the
## subfloor, clad in siding outside and painted inside, with windows and a door on the side that
## faces the garden, a ceiling, and a gable roof over it all. The crawlspace's region is the
## house's footprint; the map's edges cut through the rest of the house.
##
## Inside: a ceiling light, a long table against the back wall, and on it a terrarium, an
## open-topped glass tank holding a terrain of its own (TerrariumTerrain) with the terrarium
## map's moss, ferns, mushrooms and trees. The way in is from the crawlspace, up the back of the
## foundation wall and through the rotted gap in the subfloor beside it
## (CrawlspaceBuilder.floor_gap); then up a table leg and over the glass. The inside of the
## house is a lighting zone (Atmosphere.ZONE_GROUP).
##
## Every size is a real-world metre, built at the crawlspace's structure scale. Walls, ceiling,
## glass and roof collide on MapInfo.STRUCTURE_LAYER: bugs bump into them and climb them, and
## ground probes look through to the dirt.

const SIDING_COLOR := Color(0.82, 0.8, 0.74)
const PAINT_COLOR := Color(0.86, 0.83, 0.76)
const CEILING_COLOR := Color(0.92, 0.91, 0.88)
const ROOF_COLOR := Color(0.32, 0.3, 0.28)
const TRIM_COLOR := Color(0.95, 0.95, 0.93)
const DOOR_COLOR := Color(0.35, 0.22, 0.14)
const GLASS_COLOR := Color(0.7, 0.82, 0.9, 0.18)
const TABLE_COLOR := Color(0.42, 0.3, 0.2)
const LIGHT_COLOR := Color(1.0, 0.93, 0.82)
## The look of the air in the house (Atmosphere.ZONE_GROUP): lamplight, the sun only through
## the windows.
const ZONE_LOOK: Dictionary = {
	"ambient": 0.75,
	"sun": 0.55,
	"ambient_color": Color(0.85, 0.8, 0.72),
	"fog_color": Color(0.5, 0.48, 0.45),
	"fog_begin": 200.0,
	"fog_end": 900.0,
	"fog_density": 0.0,
}

@export var crawlspace_path: NodePath = ^"../Crawlspace"
## Floor to ceiling, the walls' thickness, and the roof's rise over the ceiling.
@export var wall_height: float = 2.2
@export var wall_thickness: float = 0.15
@export var roof_rise: float = 1.0
@export var roof_overhang: float = 0.3
## Openings in the garden wall, in real metres along it from its middle: windows (sill height
## and size) and the door.
@export var window_offsets: PackedFloat32Array = PackedFloat32Array([-2.2, -0.7, 2.3])
@export var window_size: Vector2 = Vector2(0.9, 1.0)
@export var window_sill: float = 0.9
@export var door_offset: float = 0.9
@export var door_size: Vector2 = Vector2(0.9, 2.0)
@export_group("Terrarium")
@export var terrarium: bool = true
## The table under it, in real metres: its top (long side along the back wall) and height, and
## how far from the back wall it stands.
@export var table_size: Vector2 = Vector2(1.8, 0.9)
@export var table_height: float = 0.75
@export var table_from_wall: float = 0.25
## The terrarium's terrain: chunks across, up and along the table, each this many world
## metres, and where its surface sits (TerrariumTerrain.surface_layer and offset).
@export var terrarium_chunks: Vector3i = Vector3i(4, 3, 8)
@export var terrarium_chunk_size: float = 16.0
@export var terrarium_surface_layer: int = 2
@export var terrarium_surface_offset: float = -6.0
@export_range(0.0, 2.0, 0.05) var terrarium_vegetation: float = 0.6

var _crawlspace: CrawlspaceBuilder
var _s: float = 80.0
var _rect: Rect2
var _floor_y: float = 0.0
var _ceiling_y: float = 0.0
var _wall: float = 0.0
var _materials: Dictionary = {}
var _terrarium_terrain: TerrariumTerrain


func _ready() -> void:
	add_to_group(Atmosphere.ZONE_GROUP)
	call_deferred("build")


func build() -> void:
	_crawlspace = get_node_or_null(crawlspace_path) as CrawlspaceBuilder
	if _crawlspace == null:
		push_warning("[House] No crawlspace at %s; nothing built." % crawlspace_path)
		return
	for child: Node in get_children():
		child.queue_free()
	_s = _crawlspace.structure_scale
	_rect = _crawlspace.get_house_rect()
	_floor_y = _crawlspace.get_floor_y()
	_ceiling_y = _floor_y + wall_height * _s
	_wall = wall_thickness * _s
	_build_walls()
	_build_ceiling_and_roof()
	_build_light()
	if terrarium:
		_build_terrarium()
	print(
		(
			"[House] Built %.0fx%.0f m house at 1:%.0f, floor %.0f m over the dirt, %.0f m to the ceiling"
			% [_rect.size.x, _rect.size.y, _s, _floor_y - _dirt_y(), _ceiling_y - _floor_y]
		)
	)


## World Y of the house's floor and of its ceiling's underside.
func get_floor_y() -> float:
	return _floor_y


func get_ceiling_y() -> float:
	return _ceiling_y


## The air in the house and its look (Atmosphere.ZONE_GROUP).
func get_zone() -> Dictionary:
	if _crawlspace == null:
		return {}
	var zone: Dictionary = ZONE_LOOK.duplicate()
	zone["box"] = get_inside()
	return zone


## The terrarium's terrain (null before it is built, or with none).
func get_terrarium_terrain() -> TerrariumTerrain:
	return _terrarium_terrain


## The inside of the house: the footprint inside the walls, floor to ceiling.
func get_inside() -> AABB:
	return AABB(
		Vector3(_rect.position.x + _wall, _floor_y, _rect.position.y + _wall),
		Vector3(_rect.size.x - _wall * 2.0, _ceiling_y - _floor_y, _rect.size.y - _wall * 2.0)
	)


func _dirt_y() -> float:
	var terrain: Node = get_node_or_null(_crawlspace.terrain_path)
	if terrain == null or not terrain.has_method("get_surface_height_at"):
		return _floor_y
	var middle: Vector2 = _rect.get_center()
	return float(terrain.call("get_surface_height_at", Vector3(middle.x, 0.0, middle.y)))


# --- Walls --------------------------------------------------------------------------------------


## The four walls, numbered as the crawlspace numbers its own (0/1: -z/+z, 2/3: -x/+x); the one
## over the crawlspace's open wall faces the garden and has the windows and the door.
func _build_walls() -> void:
	var walls := Node3D.new()
	walls.name = "Walls"
	add_child(walls)
	for wall: int in 4:
		var along_x: bool = wall < 2
		var length: float = _rect.size.x if along_x else _rect.size.y
		var openings: Array = []
		if wall == _crawlspace.open_wall:
			for offset: float in window_offsets:
				openings.append(
					[
						offset * _s,
						window_size.x * _s,
						window_sill * _s,
						(window_sill + window_size.y) * _s,
						false
					]
				)
			openings.append([door_offset * _s, door_size.x * _s, 0.0, door_size.y * _s, true])
		openings.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var cursor: float = -length * 0.5
		var top: float = _ceiling_y - _floor_y
		for opening: Array in openings:
			var left: float = maxf(float(opening[0]) - float(opening[1]) * 0.5, cursor)
			var right: float = left + float(opening[1])
			_wall_piece(walls, wall, cursor, left, 0.0, top)
			_wall_piece(walls, wall, left, right, 0.0, opening[2])
			_wall_piece(walls, wall, left, right, opening[3], top)
			if opening[4]:
				_door(walls, wall, (left + right) * 0.5, float(opening[1]), float(opening[3]))
			else:
				_window(walls, wall, (left + right) * 0.5, opening)
			cursor = right
		_wall_piece(walls, wall, cursor, length * 0.5, 0.0, top)


## A stretch of wall from `from` to `to` along it (from its middle) and from `low` to `high` over
## the floor: siding on the outer half, paint on the inner, one collider through both.
func _wall_piece(
	parent: Node3D, wall: int, from: float, to: float, low: float, high: float
) -> void:
	if to - from < 0.01 or high - low < 0.01:
		return
	var along_x: bool = wall < 2
	var side: float = -1.0 if wall % 2 == 0 else 1.0
	var mid: float = (from + to) * 0.5
	var y: float = _floor_y + (low + high) * 0.5
	var outward: Vector3 = Vector3(0.0, 0.0, side) if along_x else Vector3(side, 0.0, 0.0)
	var line: Vector3 = _wall_line(wall)
	var middle: Vector3 = line + (Vector3(mid, 0.0, 0.0) if along_x else Vector3(0.0, 0.0, mid))
	middle.y = y
	var half_size: Vector3 = (
		Vector3(to - from, high - low, _wall * 0.5)
		if along_x
		else Vector3(_wall * 0.5, high - low, to - from)
	)
	_mesh_box(parent, "Siding", half_size, middle + outward * _wall * 0.25, _material(SIDING_COLOR))
	_mesh_box(parent, "Paint", half_size, middle - outward * _wall * 0.25, _material(PAINT_COLOR))
	var full: Vector3 = half_size
	if along_x:
		full.z = _wall
	else:
		full.x = _wall
	_collider(parent, "WallCollider", full, middle)


## The middle of a wall's centre line, on the floor.
func _wall_line(wall: int) -> Vector3:
	var middle: Vector2 = _rect.get_center()
	var side: float = -1.0 if wall % 2 == 0 else 1.0
	if wall < 2:
		return Vector3(middle.x, _floor_y, middle.y + side * (_rect.size.y * 0.5 - _wall * 0.5))
	return Vector3(middle.x + side * (_rect.size.x * 0.5 - _wall * 0.5), _floor_y, middle.y)


func _along(wall: int, distance: float) -> Vector3:
	return Vector3(distance, 0.0, 0.0) if wall < 2 else Vector3(0.0, 0.0, distance)


func _window(parent: Node3D, wall: int, along: float, opening: Array) -> void:
	var width: float = opening[1]
	var low: float = opening[2]
	var high: float = opening[3]
	var center: Vector3 = _wall_line(wall) + _along(wall, along)
	center.y = _floor_y + (low + high) * 0.5
	var pane_size: Vector3 = (
		Vector3(width, high - low, 0.01 * _s) if wall < 2 else Vector3(0.01 * _s, high - low, width)
	)
	var glass: MeshInstance3D = _mesh_box(parent, "Glass", pane_size, center, _glass_material())
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_collider(parent, "GlassCollider", pane_size, center)
	# Trim round it, proud of the siding.
	var side: float = -1.0 if wall % 2 == 0 else 1.0
	var outward: Vector3 = Vector3(0.0, 0.0, side) if wall < 2 else Vector3(side, 0.0, 0.0)
	var trim: float = 0.06 * _s
	var face: Vector3 = center + outward * (_wall * 0.5 + 0.01 * _s)
	for vertical: float in [-1.0, 1.0]:
		var size: Vector3 = (
			Vector3(width + trim * 2.0, trim, 0.02 * _s)
			if wall < 2
			else Vector3(0.02 * _s, trim, width + trim * 2.0)
		)
		var at: Vector3 = face + Vector3.UP * vertical * ((high - low) * 0.5 + trim * 0.5)
		_mesh_box(parent, "Trim", size, at, _material(TRIM_COLOR))
	for sideways: float in [-1.0, 1.0]:
		var size: Vector3 = (
			Vector3(trim, high - low, 0.02 * _s)
			if wall < 2
			else Vector3(0.02 * _s, high - low, trim)
		)
		var at: Vector3 = face + _along(wall, sideways * (width * 0.5 + trim * 0.5))
		_mesh_box(parent, "Trim", size, at, _material(TRIM_COLOR))


## A closed door filling its opening.
func _door(parent: Node3D, wall: int, along: float, width: float, height: float) -> void:
	var center: Vector3 = _wall_line(wall) + _along(wall, along)
	center.y = _floor_y + height * 0.5
	var size: Vector3 = (
		Vector3(width, height, _wall * 0.6) if wall < 2 else Vector3(_wall * 0.6, height, width)
	)
	_mesh_box(parent, "Door", size, center, _material(DOOR_COLOR))
	_collider(parent, "DoorCollider", size, center)


# --- Ceiling and roof ---------------------------------------------------------------------------


func _build_ceiling_and_roof() -> void:
	var top := Node3D.new()
	top.name = "Roof"
	add_child(top)
	var middle: Vector2 = _rect.get_center()
	var thickness: float = 0.15 * _s
	var ceiling_center := Vector3(middle.x, _ceiling_y + thickness * 0.5, middle.y)
	var ceiling_size := Vector3(_rect.size.x, thickness, _rect.size.y)
	_mesh_box(top, "Ceiling", ceiling_size, ceiling_center, _material(CEILING_COLOR))
	_collider(top, "CeilingCollider", ceiling_size, ceiling_center)
	# A gable along the house's long side, eaves over the walls.
	var along_z: bool = _rect.size.y >= _rect.size.x
	var half_across: float = (_rect.size.x if along_z else _rect.size.y) * 0.5 + roof_overhang * _s
	var half_along: float = (_rect.size.y if along_z else _rect.size.x) * 0.5 + roof_overhang * _s
	var rise: float = roof_rise * _s
	var eave_y: float = _ceiling_y + thickness
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(_roof_point(corner.x * half_across, 0.0, corner.y * half_along, along_z))
	var ridge_low: Vector3 = _roof_point(0.0, rise, -half_along, along_z)
	var ridge_high: Vector3 = _roof_point(0.0, rise, half_along, along_z)
	# Two slopes and two gable ends, wound to face out.
	_quad(surface, [corners[0], ridge_low, ridge_high, corners[3]])
	_quad(surface, [corners[2], ridge_high, ridge_low, corners[1]])
	_triangle(surface, [corners[1], ridge_low, corners[0]])
	_triangle(surface, [corners[3], ridge_high, corners[2]])
	surface.generate_normals()
	var mesh: ArrayMesh = surface.commit()
	var roof := MeshInstance3D.new()
	roof.name = "Gable"
	roof.mesh = mesh
	var shingles: StandardMaterial3D = _material(ROOF_COLOR).duplicate()
	shingles.cull_mode = BaseMaterial3D.CULL_DISABLED
	roof.material_override = shingles
	roof.position = Vector3(middle.x, eave_y, middle.y)
	top.add_child(roof)
	var body := StaticBody3D.new()
	body.name = "GableCollider"
	body.collision_layer = MapInfo.STRUCTURE_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_convex_shape()
	body.add_child(shape)
	body.position = roof.position
	top.add_child(body)


## A point of the roof: across the ridge, up, and along it.
func _roof_point(across: float, up: float, along: float, along_z: bool) -> Vector3:
	return Vector3(across, up, along) if along_z else Vector3(along, up, across)


func _quad(surface: SurfaceTool, points: Array[Vector3]) -> void:
	_triangle(surface, [points[0], points[1], points[2]])
	_triangle(surface, [points[0], points[2], points[3]])


func _triangle(surface: SurfaceTool, points: Array[Vector3]) -> void:
	for point: Vector3 in points:
		surface.add_vertex(point)


# --- Inside -------------------------------------------------------------------------------------


## A shaded lamp in the middle of the ceiling, lighting the room.
func _build_light() -> void:
	var inside: AABB = get_inside()
	var lamp := OmniLight3D.new()
	lamp.name = "CeilingLight"
	lamp.light_color = LIGHT_COLOR
	lamp.light_energy = 2.2
	lamp.omni_range = maxf(inside.size.x, inside.size.z) * 0.8
	lamp.omni_attenuation = 0.8
	lamp.shadow_enabled = true
	lamp.position = Vector3(inside.get_center().x, _ceiling_y - 0.25 * _s, inside.get_center().z)
	add_child(lamp)
	var shade := MeshInstance3D.new()
	shade.name = "LampShade"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.12 * _s
	mesh.bottom_radius = 0.2 * _s
	mesh.height = 0.15 * _s
	shade.mesh = mesh
	var glow := StandardMaterial3D.new()
	glow.albedo_color = LIGHT_COLOR
	glow.emission_enabled = true
	glow.emission = LIGHT_COLOR
	glow.emission_energy_multiplier = 1.5
	shade.material_override = glow
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.position = lamp.position + Vector3.UP * 0.1 * _s
	add_child(shade)


## The table against the back wall (the one opposite the garden) and the terrarium on it. The
## table stands clear of the rotted gap in the floor.
func _build_terrarium() -> void:
	var inside: AABB = get_inside()
	var back_wall: int = _opposite(_crawlspace.open_wall)
	var along_z: bool = back_wall >= 2
	var top_size := Vector3(table_size.y, 0.04, table_size.x) * _s
	if not along_z:
		top_size = Vector3(table_size.x, 0.04, table_size.y) * _s
	var depth: float = top_size.x if along_z else top_size.z
	var from_wall: float = table_from_wall * _s + depth * 0.5
	var center: Vector3 = inside.get_center()
	match back_wall:
		0:
			center.z = inside.position.z + from_wall
		1:
			center.z = inside.end.z - from_wall
		2:
			center.x = inside.position.x + from_wall
		3:
			center.x = inside.end.x - from_wall
	# Slide along the wall clear of the rotted gap in the floor if the table would stand by it:
	# toward the roomier end of the wall, just far enough, and still inside the room.
	var gap: Rect2 = _crawlspace.get_floor_gap()
	var margin: float = 0.3 * _s
	var footprint := Rect2(
		center.x - top_size.x * 0.5, center.z - top_size.z * 0.5, top_size.x, top_size.z
	)
	if gap.has_area() and footprint.grow(margin).intersects(gap):
		var middle: Vector2 = gap.get_center()
		if along_z:
			var toward: float = 1.0 if middle.y < inside.get_center().z else -1.0
			var edge: float = gap.end.y if toward > 0.0 else gap.position.y
			center.z = clampf(
				edge + toward * (top_size.z * 0.5 + margin),
				inside.position.z + top_size.z * 0.5,
				inside.end.z - top_size.z * 0.5
			)
		else:
			var toward: float = 1.0 if middle.x < inside.get_center().x else -1.0
			var edge: float = gap.end.x if toward > 0.0 else gap.position.x
			center.x = clampf(
				edge + toward * (top_size.x * 0.5 + margin),
				inside.position.x + top_size.x * 0.5,
				inside.end.x - top_size.x * 0.5
			)
	var top_y: float = _floor_y + table_height * _s
	var table := Node3D.new()
	table.name = "Table"
	add_child(table)
	var wood: StandardMaterial3D = _material(TABLE_COLOR)
	var top_center := Vector3(center.x, top_y - top_size.y * 0.5, center.z)
	_mesh_box(table, "Top", top_size, top_center, wood)
	_collider(table, "TopCollider", top_size, top_center)
	var leg: float = 0.05 * _s
	var leg_height: float = table_height * _s - top_size.y
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		# Flush with the top's edge, so a bug climbing a leg comes straight up onto the top.
		var at := Vector3(
			center.x + corner.x * (top_size.x * 0.5 - leg * 0.5),
			_floor_y + leg_height * 0.5,
			center.z + corner.y * (top_size.z * 0.5 - leg * 0.5)
		)
		var size := Vector3(leg, leg_height, leg)
		_mesh_box(table, "Leg", size, at, wood)
		_collider(table, "LegCollider", size, at)
	var chunks: Vector3i = terrarium_chunks
	if not along_z:
		chunks = Vector3i(terrarium_chunks.z, terrarium_chunks.y, terrarium_chunks.x)
	var grid: TerrariumBudget.GridConfig = TerrariumBudget.derive_grid_from_chunks(
		chunks, terrarium_chunk_size, 1.0
	)
	var seed_value: int = _terrarium_seed()
	var built: InteriorTerrariumSpawner.SpawnResult = InteriorTerrariumSpawner._build_at(
		Vector3(center.x, top_y, center.z),
		grid,
		seed_value,
		null,
		true,
		OpenTerrainPreset.NOISE_AMPLITUDE,
		OpenTerrainPreset.NOISE_FREQUENCY,
		OpenTerrainPreset.NOISE_OCTAVES,
		OpenTerrainPreset.NOISE_LACUNARITY,
		OpenTerrainPreset.NOISE_GAIN,
		terrarium_surface_offset,
		null,
		true,
		false
	)
	if built.glass_box != null:
		built.glass_box.set("open_top", true)
	add_child(built.root)
	_terrarium_terrain = built.terrain as TerrariumTerrain
	if _terrarium_terrain == null:
		return
	_terrarium_terrain.chunk_resolution = 1
	_terrarium_terrain.use_threaded_rebuild = true
	_terrarium_terrain.is_playable_world = false
	_terrarium_terrain.surface_layer = terrarium_surface_layer
	_terrarium_terrain.solid_underside = true
	_terrarium_terrain.caves_enabled = false
	_terrarium_terrain.stream_underground = false
	_terrarium_terrain.begin_build()
	var vegetation: TerrariumVegetation = TerrariumVegetation.build(
		_terrarium_terrain, null, seed_value * 31 + 7, terrarium_vegetation
	)
	built.root.add_child(vegetation)
	vegetation.grow_when_ready()


## The terrarium's seed: the map's, so a saved world grows the same terrarium again.
func _terrarium_seed() -> int:
	var terrain: Node = get_node_or_null(_crawlspace.terrain_path)
	var seed_value: int = int(terrain.get("noise_seed")) if terrain != null else 0
	return seed_value * 7 + 54


func _opposite(wall: int) -> int:
	if wall < 0:
		return 2
	return wall + 1 if wall % 2 == 0 else wall - 1


# --- Pieces -------------------------------------------------------------------------------------


func _mesh_box(
	parent: Node3D, box_name: String, size: Vector3, at: Vector3, material: Material
) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = box_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = at
	parent.add_child(mesh_instance)
	return mesh_instance


func _collider(parent: Node3D, body_name: String, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = MapInfo.STRUCTURE_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	parent.add_child(body)


func _material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	_materials[key] = material
	return material


func _glass_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = GLASS_COLOR
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.05
	material.metallic_specular = 0.8
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material
