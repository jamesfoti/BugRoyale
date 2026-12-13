extends GutTest
## Surface streaming (OpenTerrain.stream_surface): the map's "build" ends once the ground round
## the player stands, with the far end of the map not built at all; the haze's reach stops at
## the built edge; walking to the far end builds it there, with a hole dug there before it was
## ever built; and the ground left behind is freed. Ground stands far off without collision,
## which only the ground near a body has, and the two change places as the player walks.

const VIEW: float = 16.0


func _world() -> OpenTerrain:
	var world := OpenTerrain.new()
	world.chunk_size = 8.0
	world.voxel_size = 4.0
	world.chunks_x = 40
	world.chunks_y = 4
	world.chunks_z = 2
	world.stream_underground = true
	world.stream_surface = true
	world.surface_view = VIEW
	# The full-detail ground on its own (the far ground has its test below).
	world.lod_enabled = false
	add_child_autofree(world)
	return world


func _player(at: Vector3) -> Node3D:
	var body := Node3D.new()
	body.add_to_group("fighter")
	body.add_to_group("player")
	add_child_autofree(body)
	body.global_position = at
	return body


func _wait_for(condition: Callable, frames: int = 900) -> bool:
	for _frame: int in frames:
		if condition.call():
			return true
		await get_tree().physics_frame
	return bool(condition.call())


func test_only_the_ground_round_the_player_stands_and_it_follows_the_player() -> void:
	var world: OpenTerrain = _world()
	var extents: Vector3 = world.get_world_extents()
	var corner: Vector3 = world.global_position - extents * 0.5
	var near := Vector3(corner.x + 8.0, 0.0, world.global_position.z)
	var far := Vector3(corner.x + extents.x - 8.0, 0.0, world.global_position.z)
	near.y = world.get_surface_height_at(near)
	far.y = world.get_surface_height_at(far)
	await get_tree().process_frame
	var body: Node3D = _player(near)
	world.focus_build_at(near, 0.0, true)
	# A hole at the far end, dug before any ground there is built.
	var dig := Vector3(far.x, minf(far.y, corner.y + extents.y - 2.0), far.z)
	world.apply_brush(dig, 6.0, false)
	assert_true(
		await _wait_for(func() -> bool: return not world.is_building()), "play's ground stood"
	)
	assert_true(world.is_ground_ready_around(near, 1.0), "round the player")
	assert_false(world.is_ground_ready_around(far, 1.0), "not at the far end")
	var grid: Vector3i = world.get_grid_dimensions()
	assert_lt(world.get_chunk_count(), grid.x * grid.y * grid.z / 2, "far from the whole map")
	var reach: float = world.get_built_reach(near)
	assert_between(reach, VIEW * 0.5, extents.x * 0.5, "the haze stops at the built edge")
	# To the far end: its ground builds, hole and all, and what was left behind goes.
	body.global_position = far
	assert_true(
		await _wait_for(func() -> bool: return world.is_ground_ready_around(far, 1.0)),
		"the far end's ground stood once the player got there"
	)
	assert_gt(world.density_at(dig), world.iso_level, "the hole is still air")
	var dug_faces: PackedVector3Array = _faces_at(world, dig)
	var plain: OpenTerrain = OpenTerrain.new()
	plain.rebuild_on_ready = false
	plain.chunk_size = 8.0
	plain.voxel_size = 4.0
	plain.chunks_x = 40
	plain.chunks_y = 4
	plain.chunks_z = 2
	add_child_autofree(plain)
	plain.rebuild_all()
	assert_gt(_faces_at(plain, dig).size(), 0, "the surface crosses the far chunk")
	assert_true(dug_faces != _faces_at(plain, dig), "the hole shows in the ground built there")
	assert_true(
		await _wait_for(func() -> bool: return not world.is_ground_ready_around(near, 1.0)),
		"the ground left behind was freed"
	)


func test_only_the_ground_near_a_body_has_collision() -> void:
	var world: OpenTerrain = _world()
	world.surface_view = 300.0
	var extents: Vector3 = world.get_world_extents()
	var corner: Vector3 = world.global_position - extents * 0.5
	var near := Vector3(corner.x + 8.0, 0.0, world.global_position.z)
	var far := Vector3(corner.x + extents.x - 8.0, 0.0, world.global_position.z)
	near.y = world.get_surface_height_at(near)
	far.y = world.get_surface_height_at(far)
	await get_tree().process_frame
	var body: Node3D = _player(near)
	world.focus_build_at(near, 0.0, true)
	assert_true(
		await _wait_for(func() -> bool: return _meshed_column(world, far) != null),
		"the far end stands within the view"
	)
	assert_true(
		await _wait_for(func() -> bool: return world.is_ground_ready_around(near, 1.0)), "near"
	)
	assert_true(_meshed_column(world, near).is_collided(), "the ground under the player collides")
	assert_false(_meshed_column(world, far).is_collided(), "the far ground has no collision")
	assert_false(world.is_ground_ready_around(far, 1.0), "nor is it ready to stand on")
	body.global_position = far
	assert_true(
		await _wait_for(func() -> bool: return world.is_ground_ready_around(far, 1.0)),
		"walk there, and it gets its collision"
	)
	assert_true(_meshed_column(world, far).is_collided())
	assert_true(
		await _wait_for(func() -> bool: return _without_collision(world, near)),
		"and the ground left behind loses it"
	)


## Whether the ground over a point has no collision (or is gone).
func _without_collision(world: OpenTerrain, point: Vector3) -> bool:
	var chunk: TerrainChunk = _meshed_column(world, point)
	return chunk == null or not chunk.is_collided()


## The chunk with a mesh in the column over a point, or null.
func _meshed_column(world: OpenTerrain, point: Vector3) -> TerrainChunk:
	var settings: TerrainSettings = world._make_settings_snapshot()
	for chunk_coordinate: Vector3i in world._chunks:
		var box: AABB = world._get_chunk_world_aabb(chunk_coordinate, settings)
		if point.x < box.position.x or point.x > box.end.x or point.z < box.position.z:
			continue
		if point.z > box.end.z:
			continue
		var chunk: TerrainChunk = world._chunks[chunk_coordinate]
		if chunk.mesh != null and chunk.mesh.get_surface_count() > 0:
			return chunk
	return null


## The triangles of the chunk holding a point, as the mesh has them.
func _faces_at(world: OpenTerrain, point: Vector3) -> PackedVector3Array:
	var settings: TerrainSettings = world._make_settings_snapshot()
	for chunk_coordinate: Vector3i in world._chunks:
		if world._get_chunk_world_aabb(chunk_coordinate, settings).has_point(point):
			var chunk: TerrainChunk = world._chunks[chunk_coordinate]
			return chunk.mesh.get_faces() if chunk.mesh != null else PackedVector3Array()
	return PackedVector3Array()


func test_the_far_ground_covers_the_whole_map_and_the_haze_opens() -> void:
	var world: OpenTerrain = _world()
	# Deep enough across that a coarse voxel (four of the world's) has ground inside the map.
	world.chunks_z = 8
	world.lod_enabled = true
	world.terrain_material = load("res://materials/garden_lawn.tres")
	var extents: Vector3 = world.get_world_extents()
	var corner: Vector3 = world.global_position - extents * 0.5
	var near := Vector3(corner.x + 8.0, 0.0, world.global_position.z)
	var far := Vector3(corner.x + extents.x - 8.0, 0.0, world.global_position.z)
	near.y = world.get_surface_height_at(near)
	far.y = world.get_surface_height_at(far)
	await get_tree().process_frame
	_player(near)
	world.focus_build_at(near, 0.0, true)
	assert_true(
		await _wait_for(func() -> bool: return world.is_lod_ready(), 1800), "far ground built"
	)
	var progress: Vector2i = world.get_lod_progress()
	assert_gt(progress.y, 0)
	assert_eq(progress.x, progress.y, "every coarse block")
	# A piece is stitched once its blocks have been built a moment.
	await get_tree().create_timer(1.0).timeout
	assert_false(world.is_ground_ready_around(far, 1.0), "the far end has no full-detail ground")
	var covered: bool = false
	for child: Node in world.get_children():
		if String(child.name).begins_with("Lod_") and (child as MeshInstance3D).mesh != null:
			var bounds: AABB = (child as MeshInstance3D).mesh.get_aabb()
			bounds.position += world.global_position
			if bounds.grow(4.0).has_point(far):
				covered = true
	assert_true(covered, "but a far piece is drawn over it")
	assert_eq(world.get_built_reach(near), INF, "the haze opens: nothing short of the map's end")
	assert_not_null(world.get_lod_material(), "the far ground's own copy of the material")
