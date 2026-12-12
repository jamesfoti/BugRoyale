class_name TerrainBrush
extends Node
## Raycasts terrain from screen center and applies edits. Two shapes: the SPHERE sculpts while
## left mouse is held; the BLOCK places or removes one grid-snapped cube per click, on the face
## under the crosshair, with a ghost showing where it will land. The block is block_size voxels
## on a side. Neither shape will add terrain that overlaps the player: terrain collision is a
## one-sided trimesh, so a player sealed inside new rock has nothing to stand on and falls out of
## the world. A blocked stamp is skipped and the preview turns grey. The bucket's two modes work
## the terrain's liquids instead of its ground: SCOOP takes up the liquid round the aimed point
## while left mouse is held, one kind at a time, up to BUCKET_CAPACITY; POUR lets it out there.

enum EditMode {
	OFF,
	DESTROY,
	ADD,
	SCOOP,
	POUR,
}

enum Shape {
	SPHERE,
	BLOCK,
}

## A block is a whole number of voxels on a side with its faces on sample planes. Pushing the
## box out by this fraction of a voxel makes the face samples just solid, so the mesher draws a
## crisp cube with its vertices on those samples instead of an octahedron through the face
## centres.
const BLOCK_FACE_BIAS: float = 0.02
## Smallest and largest block the player can pick, in voxels per side. One voxel is the finest
## cube the mesher draws crisply; past six the stamp gets slow and the ghost unwieldy.
const MIN_BLOCK_SIZE: int = 1
const MAX_BLOCK_SIZE: int = 6
## A ray hitting a block lands a hair outside its face; this much slack (fraction of a voxel)
## snaps such hits to that face rather than the next plane out.
const BLOCK_SNAP_SLACK: float = 0.1
## The value of edit["tool"] on every edit this brush makes.
const PICKAXE_TOOL: String = "pickaxe"
## Metres beyond the brush round its hover point whose chunks are warmed for the next stroke.
const PREPARE_MARGIN: float = 4.0
## Cubic metres of liquid the bucket holds, and how fast it scoops or pours (m3 a second).
const BUCKET_CAPACITY: float = 24.0
const BUCKET_RATE: float = 12.0
## How far round the aimed point the bucket scoops from.
const SCOOP_RADIUS: float = 1.5
## What a held pickaxe does to a thing that is not the terrain but breaks (a pipe, a fence's
## chain-link: anything with pickaxe_strike(damage)), in damage a second.
const STRIKE_PER_SECOND: float = 40.0
## Bodies the aim looks through: the map's invisible edge (a fence's barrier up to the sky).
const SEE_THROUGH_GROUP: StringName = &"map_barrier"

@export var edit_distance: float = 20.0
@export var brush_radius: float = 1.5
## Seconds between brush stamps while holding LMB.
@export var stroke_interval: float = 0.05
## What ADD builds with: the map's own ground, or a placed material such as stone or sand.
@export var add_material: TerrainMaterials.Kind = TerrainMaterials.Kind.NATURAL
@export var shape: Shape = Shape.SPHERE
## Voxels per side of the block the BLOCK shape places or removes.
@export_range(1, 6) var block_size: int = 2

## What is in the bucket: cubic metres, and of which liquid (TerrainLiquids KIND_*; KIND_NONE
## while empty).
var bucket_volume: float = 0.0
var bucket_kind: int = TerrainLiquids.KIND_NONE

var _terrain: ChunkedTerrainWorld
var _mode: EditMode = EditMode.OFF
var _hover_hit: Dictionary = {}
var _is_painting: bool = false
var _stroke_cooldown: float = 0.0
var _click_was_down: bool = false
var _clicked_this_frame: bool = false
## Centre of the block the next click would place or remove (valid while the ghost shows).
var _block_center: Vector3 = Vector3.ZERO
var _ghost: MeshInstance3D
var _ghost_outline: MeshInstance3D
var _ghost_material: StandardMaterial3D
var _ghost_outline_material: StandardMaterial3D

var _destroy_color: Color = Color(1.0, 0.45, 0.15)
var _add_color: Color = Color(0.25, 0.85, 1.0)
var _blocked_color: Color = Color(0.6, 0.6, 0.6)
## True while the previewed ADD stamp would bury a fighter (the terrain refuses such edits), so
## the click is skipped and the preview greys.
var _blocked: bool = false

@onready var _cursor: TerrainEditCursor = $TerrainEditCursor


func _ready() -> void:
	add_to_group("terrain_brush")
	_cursor.edit_radius = brush_radius
	_build_ghost()
	call_deferred("_cache_terrain")


func set_edit_mode(mode: EditMode) -> void:
	if mode == EditMode.OFF and _is_painting and _terrain != null:
		_is_painting = false
		_terrain.end_continuous_edit()
	_mode = mode
	if _mode == EditMode.OFF:
		_hide_preview()


func get_edit_mode() -> EditMode:
	return _mode


func set_add_material(material: TerrainMaterials.Kind) -> void:
	add_material = material


func get_add_material() -> TerrainMaterials.Kind:
	return add_material


func set_shape(new_shape: Shape) -> void:
	if new_shape == shape:
		return
	if _is_painting and _terrain != null:
		_is_painting = false
		_terrain.end_continuous_edit()
	shape = new_shape
	_hide_preview()


func get_shape() -> Shape:
	return shape


func set_block_size(size: int) -> void:
	block_size = clampi(size, MIN_BLOCK_SIZE, MAX_BLOCK_SIZE)


func get_block_size() -> int:
	return block_size


func _process(delta: float) -> void:
	var left_down: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_clicked_this_frame = left_down and not _click_was_down
	_click_was_down = left_down

	if get_tree().paused or _mode == EditMode.OFF:
		_hide_preview()
		_hover_hit = {}
		_stroke_cooldown = 0.0
		return

	_ensure_terrain_cached()

	var player: Node = get_parent()
	if player == null:
		return
	if _is_terrain_focus_active(player):
		_hover_hit = _raycast_terrain_from_view(player)
		if _hover_hit.is_empty():
			_hide_preview()
			if _is_painting and _terrain != null:
				_is_painting = false
				_terrain.end_continuous_edit()
			return
		_prepare_hovered_chunks()
		_show_preview()
		_process_paint_input(delta)
		return
	if _is_camera_orbiting(player):
		if _is_painting and _terrain != null:
			_is_painting = false
			_terrain.end_continuous_edit()
		_hide_preview()
		_hover_hit = {}
		return

	_hover_hit = _raycast_terrain_from_view(player)
	if _hover_hit.is_empty():
		_hide_preview()
		return

	_prepare_hovered_chunks()
	_show_preview()
	_process_paint_input(delta)


func _process_paint_input(delta: float) -> void:
	if is_bucket_mode():
		_process_bucket_input(delta)
		return
	if shape == Shape.BLOCK:
		if _clicked_this_frame and _can_apply_edit() and not _blocked:
			_apply_block()
		return

	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if _is_painting:
			_is_painting = false
			_stroke_cooldown = 0.0
			if _terrain != null:
				_terrain.end_continuous_edit()
		return

	var wants_paint: bool = _can_apply_edit()
	if wants_paint and not _is_painting:
		_is_painting = true
		_stroke_cooldown = 0.0
		if _terrain != null:
			_terrain.begin_continuous_edit()
		_apply_brush()
		_stroke_cooldown = _stroke_wait()
		return
	if not wants_paint:
		if _is_painting:
			_is_painting = false
			_stroke_cooldown = 0.0
			if _terrain != null:
				_terrain.end_continuous_edit()
		return

	_stroke_cooldown -= delta
	if _stroke_cooldown > 0.0:
		return
	_apply_brush()
	_stroke_cooldown = _stroke_wait()


func is_bucket_mode() -> bool:
	return _mode == EditMode.SCOOP or _mode == EditMode.POUR


## Held left mouse scoops or pours a little every stroke_interval.
func _process_bucket_input(delta: float) -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or not _can_apply_edit():
		_stroke_cooldown = 0.0
		return
	_stroke_cooldown -= delta
	if _stroke_cooldown > 0.0:
		return
	_stroke_cooldown = stroke_interval
	if _mode == EditMode.SCOOP:
		scoop(_hover_hit.position, BUCKET_RATE * stroke_interval)
	else:
		pour(_pour_point(), BUCKET_RATE * stroke_interval)


## Takes up to a volume of liquid into the bucket from round a point: only the liquid already in
## it, once it holds some. The volume taken.
func scoop(at: Vector3, volume: float) -> float:
	var room: float = BUCKET_CAPACITY - bucket_volume
	if _terrain == null or room <= 0.0:
		return 0.0
	var taken: Dictionary = _terrain.take_liquid(at, SCOOP_RADIUS, minf(volume, room), bucket_kind)
	var got: float = float(taken.get("volume", 0.0))
	if got <= 0.0:
		return 0.0
	bucket_kind = int(taken.get("kind", bucket_kind))
	bucket_volume = minf(bucket_volume + got, BUCKET_CAPACITY)
	_bucket_changed()
	return got


## Lets up to a volume of the bucket's liquid out at a point. The volume poured.
func pour(at: Vector3, volume: float) -> float:
	if _terrain == null or bucket_volume <= 0.0 or bucket_kind == TerrainLiquids.KIND_NONE:
		return 0.0
	var poured: float = _terrain.add_liquid(at, minf(volume, bucket_volume), bucket_kind)
	if poured <= 0.0:
		return 0.0
	bucket_volume -= poured
	if bucket_volume <= 0.001:
		bucket_volume = 0.0
		bucket_kind = TerrainLiquids.KIND_NONE
	_bucket_changed()
	return poured


## Where poured liquid goes in: the open cell just off the aimed face.
func _pour_point() -> Vector3:
	var voxel: float = _terrain.get_voxel_size() if _terrain != null else 1.0
	return (_hover_hit.position as Vector3) + (_hover_hit.normal as Vector3) * voxel * 0.75


## The bucket's line for the menu: "water 12/24 m3", or "empty".
func bucket_text() -> String:
	if bucket_kind == TerrainLiquids.KIND_NONE or bucket_volume <= 0.0:
		return "empty"
	return (
		"%s %d/%d m³" % [liquid_name(bucket_kind), roundi(bucket_volume), roundi(BUCKET_CAPACITY)]
	)


static func liquid_name(kind: int) -> String:
	match kind:
		TerrainLiquids.KIND_WATER:
			return "water"
		TerrainLiquids.KIND_SEWAGE:
			return "sewage"
		TerrainLiquids.KIND_HOT_WATER:
			return "hot water"
	return "liquid"


func _bucket_changed() -> void:
	if not is_inside_tree():
		return
	get_tree().call_group(&"player_item_menu", &"set_bucket_text", bucket_text())


func _can_apply_edit() -> bool:
	# UI can only take the click when the cursor is visible; a captured mouse aims at screen center.
	if (
		Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED
		and get_viewport().gui_get_hovered_control() != null
	):
		return false
	if _hover_hit.is_empty():
		return false
	return _terrain != null


func _apply_brush() -> void:
	if _blocked:
		return
	if _mode != EditMode.ADD:
		var breakable: Node = _breakable(_hover_hit.get("collider") as Node)
		if breakable != null:
			breakable.call(&"pickaxe_strike", STRIKE_PER_SECOND * _stroke_wait())
			return
	_terrain.apply_edit(_sphere_edit())


## The thing a pickaxe breaks that a collider belongs to (it, or the node it hangs under), or
## null: the terrain and everything else dig as the ground does.
static func _breakable(collider: Node) -> Node:
	var node: Node = collider
	for _level: int in 2:
		if node == null:
			return null
		if node.has_method(&"pickaxe_strike"):
			return node
		node = node.get_parent()
	return null


func _apply_block() -> void:
	_terrain.apply_edit(_block_edit())


## The sphere stamp the next stroke would apply, as the terrain's edit dictionary. Marked as
## the pickaxe's, so a mode that pays for digging (MaterialStock) knows it was dug, not blasted.
func _sphere_edit() -> Dictionary:
	var edit: Dictionary = ChunkedTerrainWorld.sphere_edit(
		_hover_hit.position, brush_radius, _mode == EditMode.ADD, add_material
	)
	edit["tool"] = PICKAXE_TOOL
	return edit


## The wait till the next stroke: a dig into a structure's harder material comes slower
## (TerrainMaterials.dig_share of the material just inside the surface aimed at).
func _stroke_wait() -> float:
	if _mode == EditMode.ADD:
		return stroke_interval
	return stroke_interval / maxf(_dig_share(), 0.05)


## The share of the pickaxe's stroke rate the bite digs at: that of the hardest structure material
## it reaches (just inside the surface aimed at, and round the bite), or the ground's (all of
## it). Aimed at the dirt beside a concrete wall, a bite into the wall still digs as concrete.
func _dig_share() -> float:
	if _terrain == null:
		return 1.0
	var at: Vector3 = _hover_hit.position
	var reach: float = brush_radius * 0.7
	var points: Array[Vector3] = [at - (_hover_hit.normal as Vector3) * 0.5]
	for axis: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		points.append(at + axis * reach)
		points.append(at - axis * reach)
	var share: float = 1.0
	for point: Vector3 in points:
		share = minf(share, TerrainMaterials.dig_share(_terrain.structure_material_at(point)))
	return share


## The block the next click would place or remove, as the terrain's edit dictionary.
func _block_edit() -> Dictionary:
	var edit: Dictionary = ChunkedTerrainWorld.box_edit(
		_block_center, Vector3.ONE * _block_half_extent(), _mode == EditMode.ADD, add_material
	)
	edit["tool"] = PICKAXE_TOOL
	return edit


# --- Preview --------------------------------------------------------------------------------


## The chunks round the hover point get their field and mesh blocks cached in the
## background while the player aims, so the first stroke there is as quick as the rest.
func _prepare_hovered_chunks() -> void:
	if _terrain == null or _hover_hit.is_empty():
		return
	_terrain.prepare_edit_around(_hover_hit["position"], brush_radius + PREPARE_MARGIN)


func _show_preview() -> void:
	if is_bucket_mode():
		_hide_ghost()
		_blocked = (
			bucket_volume >= BUCKET_CAPACITY if _mode == EditMode.SCOOP else bucket_volume <= 0.0
		)
		_cursor.show_at(
			_hover_hit.position,
			_hover_hit.normal,
			_mode == EditMode.POUR,
			TerrainMaterials.Kind.NATURAL,
			_blocked
		)
		return
	if shape == Shape.BLOCK and _terrain != null:
		_cursor.hide_cursor()
		_block_center = _block_center_for_hit()
		var block: Dictionary = _block_edit()
		_blocked = (
			_mode == EditMode.ADD
			and (_terrain.buries_fighter(block) or not _terrain.allows_edit(block))
		)
		_show_ghost(_block_center, _terrain.get_voxel_size() * float(block_size))
		return
	_hide_ghost()
	var sphere: Dictionary = _sphere_edit()
	_blocked = (
		_mode == EditMode.ADD
		and _terrain != null
		and (_terrain.buries_fighter(sphere) or not _terrain.allows_edit(sphere))
	)
	_cursor.show_at(
		_hover_hit.position, _hover_hit.normal, _mode == EditMode.ADD, add_material, _blocked
	)


func _hide_preview() -> void:
	_cursor.hide_cursor()
	_hide_ghost()


func _block_half_extent() -> float:
	return _terrain.get_voxel_size() * (float(block_size) * 0.5 + BLOCK_FACE_BIAS)


## Where a click would put (ADD) or take (DESTROY) a block, in world space. A block spans
## block_size voxels per side with its faces on sample planes, so its corner snaps to a sample
## (an even-sized block is centred on a sample, an odd one between two). Across the hit face the
## block is centred on the crosshair. Along the axis the face points, the block sits just outside
## (ADD) or just inside (DESTROY) the plane the ray hit, like placing against a face in a block
## game; a hit on natural ground buries the block up to a voxel rather than floating it.
func _block_center_for_hit() -> Vector3:
	return snap_block_center(
		_hover_hit.position as Vector3,
		_hover_hit.normal as Vector3,
		_terrain.get_voxel_size(),
		_terrain.get_grid_world_origin(),
		block_size,
		_mode == EditMode.ADD
	)


## The grid maths behind _block_center_for_hit, with the terrain's lattice passed in so it can
## be tested on its own: voxel_size and grid_origin describe the sample lattice, size_voxels is
## the block's side, add places the block outside the hit face (false: takes the block inside).
static func snap_block_center(
	hit_position: Vector3,
	hit_normal: Vector3,
	voxel_size: float,
	grid_origin: Vector3,
	size_voxels: int,
	add: bool
) -> Vector3:
	var axis: int = hit_normal.abs().max_axis_index()
	var side: float = 1.0 if hit_normal[axis] >= 0.0 else -1.0
	var local: Vector3 = (hit_position - grid_origin) / voxel_size
	var half: float = float(size_voxels) * 0.5
	var center: Vector3 = (local - Vector3.ONE * half).round() + Vector3.ONE * half
	var plane: float
	if side > 0.0:
		plane = floorf(local[axis] + BLOCK_SNAP_SLACK)
	else:
		plane = ceilf(local[axis] - BLOCK_SNAP_SLACK)
	center[axis] = plane + side * (half if add else -half)
	return grid_origin + center * voxel_size


func _build_ghost() -> void:
	_ghost_material = StandardMaterial3D.new()
	_ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ghost = MeshInstance3D.new()
	_ghost.name = "BlockGhost"
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3.ONE
	_ghost.mesh = box
	_ghost.material_override = _ghost_material
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.top_level = true
	_ghost.visible = false
	add_child(_ghost)

	_ghost_outline_material = StandardMaterial3D.new()
	_ghost_outline_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_outline_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_outline = MeshInstance3D.new()
	_ghost_outline.name = "BlockGhostOutline"
	_ghost_outline.mesh = _build_cube_outline_mesh()
	_ghost_outline.material_override = _ghost_outline_material
	_ghost_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost_outline.top_level = true
	_ghost_outline.visible = false
	add_child(_ghost_outline)


## The twelve edges of a unit cube as a line mesh.
func _build_cube_outline_mesh() -> ArrayMesh:
	var corners: PackedVector3Array = PackedVector3Array()
	for index: int in 8:
		corners.append(
			Vector3(
				-0.5 if (index & 1) == 0 else 0.5,
				-0.5 if (index & 2) == 0 else 0.5,
				-0.5 if (index & 4) == 0 else 0.5
			)
		)
	var lines: PackedVector3Array = PackedVector3Array()
	for index: int in 8:
		for bit: int in [1, 2, 4]:
			if (index & bit) == 0:
				lines.append(corners[index])
				lines.append(corners[index | bit])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = lines
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	return mesh


func _show_ghost(center: Vector3, size: float) -> void:
	var tint: Color = _destroy_color
	if _blocked:
		tint = _blocked_color
	elif _mode == EditMode.ADD:
		tint = _add_color
		if add_material != TerrainMaterials.Kind.NATURAL:
			tint = TerrainMaterials.color(add_material).lightened(0.15)
	var fill: Color = tint
	fill.a = 0.35
	var edge: Color = tint.lightened(0.4)
	edge.a = 0.9
	_ghost_material.albedo_color = fill
	_ghost_outline_material.albedo_color = edge
	# A hair larger than the block so the ghost's faces are not lost inside the drawn surface.
	var ghost_size: float = size * 1.01
	_ghost.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * ghost_size), center)
	_ghost_outline.global_transform = _ghost.global_transform
	_ghost.visible = true
	_ghost_outline.visible = true


func _hide_ghost() -> void:
	if _ghost != null:
		_ghost.visible = false
	if _ghost_outline != null:
		_ghost_outline.visible = false


# --- Terrain lookup -------------------------------------------------------------------------


func _cache_terrain() -> void:
	_terrain = null
	var parent: Node = get_parent()
	if parent is BoxedInTerrainPlayer:
		_terrain = _resolve_chunked_terrain((parent as BoxedInTerrainPlayer).terrain)
		if _terrain != null:
			return
	if parent is OpenTerrainPlayer:
		_terrain = _resolve_chunked_terrain((parent as OpenTerrainPlayer).terrain)
		if _terrain != null:
			return
	_terrain = get_tree().get_first_node_in_group("terrain_world") as ChunkedTerrainWorld
	if _terrain == null:
		_terrain = get_tree().get_first_node_in_group("open_terrain") as ChunkedTerrainWorld


func _ensure_terrain_cached() -> void:
	if _terrain != null and is_instance_valid(_terrain):
		return
	_cache_terrain()


func _resolve_chunked_terrain(world_node: Node3D) -> ChunkedTerrainWorld:
	if world_node == null:
		return null
	if world_node is ChunkedTerrainWorld:
		return world_node as ChunkedTerrainWorld
	if world_node is TerrariumRoom:
		var terrarium_room: TerrariumRoom = world_node as TerrariumRoom
		if not terrarium_room.content_rebuilt.is_connected(_on_terrain_world_rebuilt):
			terrarium_room.content_rebuilt.connect(_on_terrain_world_rebuilt)
		return terrarium_room.get_playable_terrain()
	return null


func _on_terrain_world_rebuilt() -> void:
	_cache_terrain()


func _raycast_terrain_from_view(player: Node) -> Dictionary:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return {}

	var screen_pos: Vector2 = get_viewport().get_visible_rect().size * 0.5
	if _is_terrain_focus_active(player):
		screen_pos = get_viewport().get_mouse_position()
	var ray_origin: Vector3 = camera.project_ray_origin(screen_pos)
	var ray_direction: Vector3 = camera.project_ray_normal(screen_pos)
	var ray_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
	ray_query.from = ray_origin
	ray_query.to = ray_origin + ray_direction * maxf(edit_distance * 2.0, 50.0)
	if player is CollisionObject3D:
		ray_query.exclude = [(player as CollisionObject3D).get_rid()]

	var space: PhysicsDirectSpaceState3D = (
		(get_parent() as Node3D).get_world_3d().direct_space_state
	)
	var raycast_hit: Dictionary = space.intersect_ray(ray_query)
	for _look: int in 4:
		var seen: CollisionObject3D = raycast_hit.get("collider") as CollisionObject3D
		if seen == null or not seen.is_in_group(SEE_THROUGH_GROUP):
			break
		var excluded: Array[RID] = ray_query.exclude
		excluded.append(seen.get_rid())
		ray_query.exclude = excluded
		raycast_hit = space.intersect_ray(ray_query)
	if raycast_hit.is_empty():
		return {}
	if (
		player is Node3D
		and (player as Node3D).global_position.distance_to(raycast_hit.position) > edit_distance
	):
		return {}
	_follow_terrain(raycast_hit.get("collider") as Node)
	return raycast_hit


## Takes up the terrain the aim is on when a map has more than one (the backyard's, and the
## terrarium's in the house), between strokes only.
func _follow_terrain(collider: Node) -> void:
	if _is_painting or collider == null:
		return
	var node: Node = collider
	while node != null and not node is ChunkedTerrainWorld:
		node = node.get_parent()
	if node != null and node != _terrain:
		_terrain = node as ChunkedTerrainWorld


func _is_camera_orbiting(player: Node) -> bool:
	var orbit_camera: OrbitCamera = player.get_node_or_null("OrbitCamera") as OrbitCamera
	if orbit_camera != null:
		return orbit_camera.is_orbiting()
	return false


func _is_terrain_focus_active(player: Node) -> bool:
	if player is BoxedInTerrainPlayer:
		return (player as BoxedInTerrainPlayer).is_terrain_focus_active()
	if player is OpenTerrainPlayer:
		return (player as OpenTerrainPlayer).is_terrain_focus_active()
	return false
