class_name HouseBuilder
extends Node3D
## Builds the house over a crawlspace (CrawlspaceBuilder) on the backyard map, from a floor plan
## rolled from the world's seed (HousePlan): one to three bedrooms and one bathroom up to one
## for each bedroom, a hall, and a living room with the kitchen in it. Outside walls on the
## subfloor, clad in siding outside and painted inside, with each room's windows and the door to
## the garden; inside walls with open doorways; a ceiling, and a gable roof over it all.
##
## The house is planned first, before the map's other nodes are ready (it stands before them in
## the scene), and the map is laid out round it: the terrain is sized to hold the house and a
## yard (a smaller house, a smaller and quicker map), the crawlspace is the house's footprint,
## the garden's yard is the ground in front of it, and lakes keep out from under it.
##
## Inside: a lamp in every room, the plan's furniture, and against the living room's back wall a
## table with a terrarium on it, an open-topped glass tank holding a terrain of its own
## (TerrariumTerrain) with the terrarium map's moss, ferns, mushrooms and trees. The way in is
## from the crawlspace, up the back of the foundation wall and through the rotted gap in the
## subfloor beside the table (CrawlspaceBuilder.floor_gap); then up a table leg and over the
## glass. The inside of the house is a lighting zone (Atmosphere.ZONE_GROUP).
##
## Every size is a real-world metre, built at the crawlspace's structure scale. Walls, ceiling,
## glass, roof and furniture collide on MapInfo.STRUCTURE_LAYER: bugs bump into them and climb
## them, and ground probes look through to the dirt.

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
## The yard round the house, in real metres, rolled per world: the same on all four sides, the
## house in the middle of the map. Lakes keep DRY_MARGIN from under it.
const YARD_MIN: float = 6.4
const YARD_MAX: float = 7.2
const DRY_MARGIN: float = 0.2
## How far the siding over the framing (the skirt) stands proud of it, in real metres.
const SKIRT_PROUD: float = 0.01
## The steps up to the door out (the floor stands about a metre over the dirt): a stoop level
## with the floor STOOP deep, then steps of about STEP_RISE each STEP_RUN deep down to the
## ground, STEP_SIDE wider than the door each side, at most STEPS_MAX (the ground kept clear for
## them is sized for that many). Poured concrete.
const STOOP: float = 0.9
const STEP_RISE: float = 0.18
const STEP_RUN: float = 0.28
const STEP_SIDE: float = 0.2
const STEPS_MAX: int = 8
const STEP_COLOR := Color(0.62, 0.61, 0.58)
## Frames between looks at whether the camera is in the house (for the lamp's shadows).
const SHADOW_CHECK_FRAMES: int = 10

@export var crawlspace_path: NodePath = ^"../Crawlspace"
@export var garden_path: NodePath = ^"../Garden"
@export var terrain_path: NodePath = ^"../TerrainWorld"
## Hides the lot (crawlspace, house, garden) out of the player's view, and the crawlspace's
## clutter from further than its interior view (LotStreamer). The lot is home: never off.
@export var streamer_path: NodePath = ^"../LotStreamer"
## Plans the house and lays the map out round it (above). Off: the house is built over the
## crawlspace's region as the scene set it, with the plan fitted to it.
@export var plan_the_map: bool = true
## Floor to ceiling, and the roof's pitch (rise over half the house's depth) and overhang.
@export var wall_height: float = 2.4
@export var roof_pitch: float = 0.4
@export var roof_overhang: float = 0.3
@export_group("Terrarium")
@export var terrarium: bool = true
## The table's height (its top is the plan's: HousePlan.TABLE).
@export var table_height: float = 0.75
## The terrarium's terrain: chunks across, up and along the table, each this many world
## metres, and where its surface sits (TerrariumTerrain.surface_layer and offset).
@export var terrarium_chunks: Vector3i = Vector3i(4, 3, 8)
@export var terrarium_chunk_size: float = 16.0
@export var terrarium_surface_layer: int = 2
@export var terrarium_surface_offset: float = -6.0
@export_range(0.0, 2.0, 0.05) var terrarium_vegetation: float = 0.6

## This world's plan, and its seed.
var plan: HousePlan
var _plan_seed: int = 0
var _crawlspace: CrawlspaceBuilder
var _s: float = 80.0
var _rect: Rect2
var _floor_y: float = 0.0
var _ceiling_y: float = 0.0
var _wall: float = 0.0
var _materials: Dictionary = {}
var _terrarium_terrain: TerrariumTerrain
## The living room's lamp, whose shadows are drawn only while the camera is in the house: its
## reach takes in hundreds of metres of terrain round the house, and its six-sided shadow map
## would draw all of it again every frame.
var _shadow_lamp: OmniLight3D
var _frame: int = 0


func _ready() -> void:
	add_to_group(Atmosphere.ZONE_GROUP)
	if plan_the_map:
		_plan_map()
	call_deferred("build")


func _process(_delta: float) -> void:
	_frame += 1
	if _shadow_lamp == null or _frame % SHADOW_CHECK_FRAMES != 0:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	_shadow_lamp.shadow_enabled = (
		camera != null and get_inside().grow(_wall).has_point(camera.global_position)
	)


## The plan's seed: the world's, so a saved world gets the same house; a scene run straight from
## the editor never passes through the loading screen, so it rolls a fresh one.
func _roll_seed() -> int:
	var terrain: Node = get_node_or_null(terrain_path)
	var seed_value: int = (int(terrain.get("noise_seed")) if terrain != null else 0) * 31 + 17
	if LoadingScreen.last_terrain_seed == 0:
		seed_value += randi() % 1000000
	return seed_value


## The map round a house `size` across (world x/z): {"chunks": Vector2i, the terrain's chunks
## across x and z, at least `yard` round the house on every side; "house": Rect2, the house in
## the middle of the map round `middle`}. The whole chunks' spare goes half to each side, so the
## sides along an axis match exactly and across the axes within half a chunk.
static func lay_out_lot(size: Vector2, yard: float, chunk: float, middle: Vector2) -> Dictionary:
	var chunks := Vector2i(
		ceili((size.x + yard * 2.0) / chunk), ceili((size.y + yard * 2.0) / chunk)
	)
	return {"chunks": chunks, "house": Rect2(middle - size * 0.5, size)}


## Plans the house and lays the map out round it: the terrain's size, the crawlspace's region,
## the garden's yard, where the lakes may not go and the bare soil under the house. Runs before
## the others are ready.
func _plan_map() -> void:
	var terrain: OpenTerrain = get_node_or_null(terrain_path) as OpenTerrain
	var crawlspace: CrawlspaceBuilder = get_node_or_null(crawlspace_path) as CrawlspaceBuilder
	var garden: GardenBuilder = get_node_or_null(garden_path) as GardenBuilder
	if terrain == null or crawlspace == null:
		push_warning("[House] No terrain or crawlspace to plan the map round.")
		return
	_plan_seed = _roll_seed()
	plan = HousePlan.generate(_plan_seed)
	var rng := RandomNumberGenerator.new()
	rng.seed = _plan_seed + 5
	var scale_value: float = crawlspace.structure_scale
	var chunk: float = terrain.chunk_size
	var yard: float = rng.randf_range(YARD_MIN, YARD_MAX)
	var middle := Vector2(terrain.global_position.x, terrain.global_position.z)
	var lot: Dictionary = lay_out_lot(
		Vector2(plan.depth, plan.length) * scale_value, yard * scale_value, chunk, middle
	)
	var chunks: Vector2i = lot["chunks"]
	terrain.chunks_x = chunks.x
	terrain.chunks_z = chunks.y
	var half := Vector2(chunks) * chunk * 0.5
	var house: Rect2 = lot["house"]
	crawlspace.region = house
	crawlspace.floor_gap_near = house.position.y + plan.gap_along * scale_value
	# Within the living room's stretch of the back wall, clear of its walls.
	var living: Rect2 = plan.inner_rect(plan.living_rect()).grow(-0.2)
	crawlspace.floor_gap_span = (
		Vector2(living.position.y, living.end.y) * scale_value + Vector2.ONE * house.position.y
	)
	if garden != null:
		# The garden is the whole lot, the house standing on it: beds, grass and trees go all
		# round it.
		garden.region = Rect2(middle - half, half * 2.0)
		garden.house_footprint = house
		var stairs: Rect2 = _stairs_rect(house, scale_value)
		if stairs.has_area():
			garden.keep_clear = [stairs.grow(0.2 * scale_value)]
	terrain.dry_areas = [house.grow(DRY_MARGIN * scale_value)]
	# Bare soil under the house: nothing green grows where the sun never reaches. The ground's
	# material is this map's own copy, so the scene's stays as it was.
	var ground: ShaderMaterial = terrain.terrain_material as ShaderMaterial
	if ground != null:
		ground = ground.duplicate() as ShaderMaterial
		ground.set_shader_parameter(
			"bare_rect", Vector4(house.position.x, house.position.y, house.end.x, house.end.y)
		)
		terrain.terrain_material = ground
	_stream(terrain, crawlspace, garden, house)


## Hands the lot's parts to the streamer, each over the whole lot, the crawlspace's clutter under
## the house.
func _stream(
	terrain: OpenTerrain, crawlspace: CrawlspaceBuilder, garden: GardenBuilder, house: Rect2
) -> void:
	var streamer: LotStreamer = get_node_or_null(streamer_path) as LotStreamer
	if streamer == null:
		return
	if terrain.get("surface_view") != null:
		streamer.view = float(terrain.get("surface_view"))
	var lot: Rect2 = garden.region if garden != null else house
	streamer.add_part(crawlspace, lot, true, house)
	streamer.add_part(self, lot, true)
	if garden != null:
		streamer.add_part(garden, lot, true)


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
	_wall = HousePlan.WALL * _s
	if plan == null:
		_plan_seed = _roll_seed()
		plan = HousePlan.generate(_plan_seed)
		plan.depth = _rect.size.x / _s
		plan.length = _rect.size.y / _s
	_build_walls()
	_build_skirt()
	_build_stairs()
	_build_partitions()
	_build_ceiling_and_roof()
	_build_lights()
	if terrarium:
		_build_terrarium()
	_build_furniture()
	print(
		(
			(
				"[House] Built a %d-bedroom, %d-bathroom house, %.1f x %.1f m (%.0fx%.0f m at 1:%.0f), "
				+ "%d pieces of furniture, floor %.0f m over the dirt, %.0f m to the ceiling"
			)
			% [
				plan.bedrooms,
				plan.bathrooms,
				plan.depth,
				plan.length,
				_rect.size.x,
				_rect.size.y,
				_s,
				plan.furniture.size(),
				_floor_y - _dirt_y(),
				_ceiling_y - _floor_y
			]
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
	# The haze starts and thickens further off in a bigger house, so its far rooms stay clear.
	var span: float = maxf(_rect.size.x, _rect.size.y)
	zone["fog_begin"] = maxf(float(ZONE_LOOK["fog_begin"]), span * 0.6)
	zone["fog_end"] = maxf(float(ZONE_LOOK["fog_end"]), span * 2.0)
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


## A point of the plan (real metres across and along the house) in the world, at a height.
func _world(plan_point: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(
		_rect.position.x + plan_point.x * _s,
		_floor_y + height,
		_rect.position.y + plan_point.y * _s
	)


func _dirt_y() -> float:
	var terrain: Node = get_node_or_null(_crawlspace.terrain_path)
	if terrain == null or not terrain.has_method("get_surface_height_at"):
		return _floor_y
	var middle: Vector2 = _rect.get_center()
	return float(terrain.call("get_surface_height_at", Vector3(middle.x, 0.0, middle.y)))


# --- Outside walls ------------------------------------------------------------------------------


## The four walls, numbered as the crawlspace numbers its own (0/1: -z/+z, 2/3: -x/+x), with the
## plan's windows and the door to the garden.
func _build_walls() -> void:
	var walls := Node3D.new()
	walls.name = "Walls"
	add_child(walls)
	for wall: int in 4:
		var along_x: bool = wall < 2
		var length: float = _rect.size.x if along_x else _rect.size.y
		var openings: Array = []
		for opening: Dictionary in plan.openings:
			if int(opening["wall"]) != wall:
				continue
			var sill: float = opening["sill"]
			openings.append(
				[
					float(opening["along"]) * _s - length * 0.5,
					float(opening["width"]) * _s,
					sill * _s,
					(sill + float(opening["height"])) * _s,
					opening["door"]
				]
			)
		openings.sort_custom(func(first: Array, second: Array) -> bool: return first[0] < second[0])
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


## Where the steps to the door out stand (world x/z), the most of them there can be.
func _stairs_rect(house: Rect2, scale_value: float) -> Rect2:
	var door: Dictionary = _door_opening()
	if door.is_empty():
		return Rect2()
	var half_width: float = (float(door["width"]) * 0.5 + STEP_SIDE) * scale_value
	var reach: float = (STOOP + STEP_RUN * (STEPS_MAX - 1)) * scale_value
	var along: float = house.position.y + float(door["along"]) * scale_value
	return Rect2(house.end.x, along - half_width, reach, half_width * 2.0)


## The plan's door out (it is in the garden wall), or {} with none.
func _door_opening() -> Dictionary:
	for opening: Dictionary in plan.openings:
		if opening["door"] and int(opening["wall"]) == 3:
			return opening
	return {}


## Steps up to the door out: a stoop level with the floor and steps down to the ground in
## front of it, as many as the height takes, each one solid down into the dirt.
func _build_stairs() -> void:
	var door: Dictionary = _door_opening()
	if door.is_empty():
		return
	var stairs := Node3D.new()
	stairs.name = "Stairs"
	add_child(stairs)
	var terrain: Node = get_node_or_null(_crawlspace.terrain_path)
	var footprint: Rect2 = _stairs_rect(_rect, _s)
	var ground: float = _floor_y
	if terrain != null and terrain.has_method("get_surface_height_at"):
		for share: float in [0.3, 0.6, 1.0]:
			var at := Vector3(
				footprint.position.x + footprint.size.x * share, 0.0, footprint.get_center().y
			)
			ground = minf(ground, float(terrain.call("get_surface_height_at", at)))
	var height: float = _floor_y - ground
	var steps: int = clampi(ceili(height / (STEP_RISE * _s)), 1, STEPS_MAX)
	var rise: float = height / steps
	var bottom: float = ground - 0.3 * _s
	var concrete: StandardMaterial3D = _material(STEP_COLOR)
	# From the stoop down: each step is a block from under the dirt up to its tread, reaching out
	# from the wall to its nose, so the stack is solid and each nose stands proud of the next.
	for index: int in steps:
		var top: float = _floor_y - index * rise
		var reach: float = (STOOP + STEP_RUN * index) * _s
		var size := Vector3(reach, top - bottom, footprint.size.y)
		var center := Vector3(
			footprint.position.x + reach * 0.5, (top + bottom) * 0.5, footprint.get_center().y
		)
		_mesh_box(stairs, "Step", size, center, concrete)
		_collider(stairs, "StepCollider", size, center)


## Siding down over the framing on every side: from the top of the foundation wall (under its
## sill plate) up to the floor, flush with the walls above, so no sill, rim joist or joist end
## shows outside.
func _build_skirt() -> void:
	var skirt := Node3D.new()
	skirt.name = "Skirt"
	add_child(skirt)
	var low: float = _crawlspace.get_ceiling_y() - _crawlspace.sill_thickness * _s
	var height: float = _floor_y - low
	if height <= 0.0:
		return
	for wall: int in 4:
		var along_x: bool = wall < 2
		var length: float = _rect.size.x if along_x else _rect.size.y
		# Set a little proud of the framing's outer face (in its plane the sill, the band joists
		# and the joist ends would show through), as siding over a rim board is.
		var side: float = -1.0 if wall % 2 == 0 else 1.0
		var outward: Vector3 = Vector3(0.0, 0.0, side) if along_x else Vector3(side, 0.0, 0.0)
		var center: Vector3 = _wall_line(wall) + outward * SKIRT_PROUD * _s
		center.y = low + height * 0.5
		var proud_length: float = length + SKIRT_PROUD * 2.0 * _s
		var size := (
			Vector3(proud_length, height, _wall)
			if along_x
			else Vector3(_wall, height, proud_length)
		)
		_mesh_box(skirt, "Siding", size, center, _material(SIDING_COLOR))
		_collider(skirt, "SkirtCollider", size, center)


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


# --- Inside walls -------------------------------------------------------------------------------


## The plan's inside walls, floor to ceiling and painted both sides, with open doorways (a
## header over each), each kept to the inside of the outside walls.
func _build_partitions() -> void:
	var walls := Node3D.new()
	walls.name = "InsideWalls"
	add_child(walls)
	var top: float = _ceiling_y - _floor_y
	var doorway_top: float = HousePlan.DOORWAY.y * _s
	for partition: Dictionary in plan.partitions:
		var from: Vector2 = partition["from"]
		var to: Vector2 = partition["to"]
		var along_z: bool = absf(to.y - from.y) > absf(to.x - from.x)
		var start: float = minf(from.y, to.y) if along_z else minf(from.x, to.x)
		var end: float = maxf(from.y, to.y) if along_z else maxf(from.x, to.x)
		var line: float = from.x if along_z else from.y
		var reversed: bool = (to.y < from.y) if along_z else (to.x < from.x)
		var limit: float = plan.length if along_z else plan.depth
		var low: float = maxf(start, HousePlan.WALL)
		var high: float = minf(end, limit - HousePlan.WALL)
		var gaps: Array = []
		for middle: float in partition["doorways"]:
			var at: float = (end - middle) if reversed else (start + middle)
			gaps.append([at - HousePlan.DOORWAY.x * 0.5, at + HousePlan.DOORWAY.x * 0.5])
		gaps.sort_custom(func(first: Array, second: Array) -> bool: return first[0] < second[0])
		var cursor: float = low
		for gap: Array in gaps:
			_partition_piece(walls, along_z, line, cursor, float(gap[0]), 0.0, top)
			_partition_piece(walls, along_z, line, float(gap[0]), float(gap[1]), doorway_top, top)
			cursor = float(gap[1])
		_partition_piece(walls, along_z, line, cursor, high, 0.0, top)


## A stretch of inside wall: along z or x on a line, from `from` to `to` (plan metres), from
## `low` to `high` over the floor (world metres).
func _partition_piece(
	parent: Node3D, along_z: bool, line: float, from: float, to: float, low: float, high: float
) -> void:
	if to - from < 0.005 or high - low < 0.01:
		return
	var middle: float = (from + to) * 0.5
	var plan_point := Vector2(line, middle) if along_z else Vector2(middle, line)
	var center: Vector3 = _world(plan_point, (low + high) * 0.5)
	var thickness: float = HousePlan.PARTITION * _s
	var run: float = (to - from) * _s
	var size := (
		Vector3(thickness, high - low, run) if along_z else Vector3(run, high - low, thickness)
	)
	_mesh_box(parent, "Partition", size, center, _material(PAINT_COLOR))
	_collider(parent, "PartitionCollider", size, center)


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
	var rise: float = (half_across - roof_overhang * _s) * roof_pitch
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


## A shaded lamp in the middle of every room's ceiling; the living room's casts shadows while
## the camera is in the house (_process).
func _build_lights() -> void:
	var lights := Node3D.new()
	lights.name = "Lights"
	add_child(lights)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = LIGHT_COLOR
	glow.emission_enabled = true
	glow.emission = LIGHT_COLOR
	glow.emission_energy_multiplier = 1.5
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.12 * _s
	mesh.bottom_radius = 0.2 * _s
	mesh.height = 0.15 * _s
	for room: Dictionary in plan.rooms:
		var rect: Rect2 = room["rect"]
		var kind: int = room["kind"]
		var lamp := OmniLight3D.new()
		lamp.name = "%sLight" % HousePlan.Kind.keys()[kind].capitalize().replace(" ", "")
		lamp.light_color = LIGHT_COLOR
		lamp.light_energy = 2.2 if kind == HousePlan.Kind.LIVING else 1.6
		lamp.omni_range = maxf(rect.size.x, rect.size.y) * 0.8 * _s
		lamp.omni_attenuation = 0.8
		lamp.shadow_enabled = false
		lamp.position = _world(rect.get_center(), _ceiling_y - _floor_y - 0.25 * _s)
		lights.add_child(lamp)
		if kind == HousePlan.Kind.LIVING:
			_shadow_lamp = lamp
		var shade := MeshInstance3D.new()
		shade.name = "LampShade"
		shade.mesh = mesh
		shade.material_override = glow
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shade.position = lamp.position + Vector3.UP * 0.1 * _s
		lights.add_child(shade)


## The plan's furniture, clear of the table and of the rotted gap in the floor.
func _build_furniture() -> void:
	var keep_clear: Array[Rect2] = []
	var gap: Rect2 = _crawlspace.get_floor_gap()
	if gap.has_area():
		keep_clear.append(Rect2((gap.position - _rect.position) / _s, gap.size / _s).grow(0.3))
	plan.furnish(_plan_seed + 11, keep_clear)
	var furniture := Node3D.new()
	furniture.name = "Furniture"
	add_child(furniture)
	for piece: Dictionary in plan.furniture:
		var placement := InteriorRoomFurniture.Placement.new()
		placement.furniture_type = piece["type"]
		placement.position = _world(piece["at"])
		placement.rotation_y = piece["yaw"]
		var body: StaticBody3D = InteriorFurnitureBuilder.build(placement, _s)
		body.collision_layer = MapInfo.STRUCTURE_LAYER
		body.collision_mask = 0
		furniture.add_child(body)


## The table against the living room's back wall (the one opposite the garden) and the
## terrarium on it. The table stands clear of the rotted gap in the floor.
func _build_terrarium() -> void:
	var inside: AABB = get_inside()
	var top_size := Vector3(HousePlan.TABLE.y, 0.04, HousePlan.TABLE.x) * _s
	var center: Vector3 = _world(plan.table.get_center())
	# Slide along the wall clear of the rotted gap in the floor if the table would stand by it:
	# away from the gap, just far enough, and still inside the house.
	var gap: Rect2 = _crawlspace.get_floor_gap()
	var margin: float = 0.3 * _s
	var footprint := Rect2(
		center.x - top_size.x * 0.5, center.z - top_size.z * 0.5, top_size.x, top_size.z
	)
	if gap.has_area() and footprint.grow(margin).intersects(gap):
		var middle: Vector2 = gap.get_center()
		var toward: float = 1.0 if middle.y < center.z else -1.0
		var edge: float = gap.end.y if toward > 0.0 else gap.position.y
		center.z = clampf(
			edge + toward * (top_size.z * 0.5 + margin),
			inside.position.z + top_size.z * 0.5,
			inside.end.z - top_size.z * 0.5
		)
	plan.table = Rect2(
		(
			Vector2(center.x - _rect.position.x, center.z - _rect.position.y) / _s
			- Vector2(HousePlan.TABLE.y, HousePlan.TABLE.x) * 0.5
		),
		Vector2(HousePlan.TABLE.y, HousePlan.TABLE.x)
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
	var grid: TerrariumBudget.GridConfig = TerrariumBudget.derive_grid_from_chunks(
		terrarium_chunks, terrarium_chunk_size, 1.0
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
