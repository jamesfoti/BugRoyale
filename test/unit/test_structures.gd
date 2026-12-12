extends GutTest
## Structures built of the terrain (the house, the crawlspace's piers, the garden's beds): the
## solid shapes they are made of (boxes, turned boxes, boxes cut by planes and holes, hollow
## stadium walls), the building material each digs as, and the surface band reaching up over
## a tall one, and only there.


func _box(center: Vector3, half_extents: Vector3) -> Dictionary:
	return {"center": center, "half_extents": half_extents}


func _density(solids: Array) -> WorldDensity:
	var density := WorldDensity.new()
	density.set_solids(solids)
	return density


func test_a_box_stands_round_its_center() -> void:
	var box: Dictionary = _box(Vector3(10.0, 5.0, -4.0), Vector3(2.0, 1.0, 3.0))
	assert_lt(WorldDensity.stadium_sdf(Vector3(10.0, 5.0, -4.0), box), 0.0, "the middle")
	assert_lt(WorldDensity.stadium_sdf(Vector3(11.9, 5.9, -1.1), box), 0.0, "a corner inside")
	assert_almost_eq(WorldDensity.stadium_sdf(Vector3(13.0, 5.0, -4.0), box), 1.0, 0.001, "a face")
	assert_gt(WorldDensity.stadium_sdf(Vector3(10.0, 6.5, -4.0), box), 0.0, "above it")
	var bounds: AABB = WorldDensity.solid_bounds(box)
	assert_eq(bounds, AABB(Vector3(8.0, 4.0, -7.0), Vector3(4.0, 2.0, 6.0)))


func test_a_turned_box_turns_with_its_basis() -> void:
	var box: Dictionary = _box(Vector3.ZERO, Vector3(4.0, 1.0, 0.5))
	box["basis"] = Basis(Vector3.UP, PI * 0.5)
	# Its long side now runs along z.
	assert_lt(WorldDensity.stadium_sdf(Vector3(0.0, 0.0, 3.5), box), 0.0, "along z")
	assert_gt(WorldDensity.stadium_sdf(Vector3(3.5, 0.0, 0.0), box), 0.0, "not along x")
	var bounds: AABB = WorldDensity.solid_bounds(box)
	assert_almost_eq(bounds.size, Vector3(1.0, 2.0, 8.0), Vector3.ONE * 0.001)
	# A roof's slab, tilted: its top face rises along x.
	var slab: Dictionary = _box(Vector3.ZERO, Vector3(4.0, 0.25, 4.0))
	slab["basis"] = Basis(Vector3.BACK, 0.4)
	assert_lt(
		WorldDensity.stadium_sdf(Vector3(3.0, 3.0 * tan(0.4), 0.0), slab), 0.0, "up the slope"
	)
	assert_gt(WorldDensity.stadium_sdf(Vector3(3.0, 0.0, 0.0), slab), 0.0, "under the slope")


func test_planes_and_holes_cut_a_solid() -> void:
	var gable: Dictionary = _box(Vector3(0.0, 2.0, 0.0), Vector3(4.0, 2.0, 0.5))
	# Cut to a triangle: nothing over the two roof lines rising to the middle.
	gable["planes"] = [
		Plane(Vector3(-1.0, 1.0, 0.0).normalized(), Vector3(-4.0, 0.0, 0.0)),
		Plane(Vector3(1.0, 1.0, 0.0).normalized(), Vector3(4.0, 0.0, 0.0)),
	]
	assert_lt(WorldDensity.stadium_sdf(Vector3(0.0, 3.5, 0.0), gable), 0.0, "under the peak")
	assert_gt(WorldDensity.stadium_sdf(Vector3(-3.0, 3.5, 0.0), gable), 0.0, "over a roof line")
	var wall: Dictionary = _box(Vector3(0.0, 2.0, 0.0), Vector3(5.0, 2.0, 0.2))
	wall["holes"] = [AABB(Vector3(-1.0, 1.0, -1.0), Vector3(2.0, 1.5, 2.0))]
	assert_gt(WorldDensity.stadium_sdf(Vector3(0.0, 1.75, 0.0), wall), 0.0, "the window")
	assert_lt(WorldDensity.stadium_sdf(Vector3(0.0, 3.0, 0.0), wall), 0.0, "over it")
	assert_lt(WorldDensity.stadium_sdf(Vector3(3.0, 1.75, 0.0), wall), 0.0, "beside it")


func test_a_shell_leaves_a_stadium_hollow() -> void:
	var bed: Dictionary = {
		"center": Vector3.ZERO, "half_length": 6.0, "radius": 3.0, "height": 2.0, "shell": 0.5
	}
	assert_gt(WorldDensity.stadium_sdf(Vector3(0.0, 1.0, 0.0), bed), 0.0, "hollow inside")
	assert_lt(WorldDensity.stadium_sdf(Vector3(0.0, 1.0, 2.75), bed), 0.0, "the wall")
	assert_lt(WorldDensity.stadium_sdf(Vector3(5.75, 1.0, 0.0), bed), 0.0, "the round end")
	assert_gt(WorldDensity.stadium_sdf(Vector3(0.0, 1.0, 3.25), bed), 0.0, "outside it")


func test_a_structure_digs_as_its_own_material() -> void:
	var wood: Dictionary = _box(Vector3(0.0, 10.0, 0.0), Vector3(2.0, 2.0, 2.0))
	wood["material"] = TerrainMaterials.Kind.WOOD
	var density: WorldDensity = _density([wood])
	assert_eq(density.structure_material_at(Vector3(0.0, 10.0, 0.0)), TerrainMaterials.Kind.WOOD)
	assert_eq(density.structure_material_at(Vector3(0.0, 20.0, 0.0)), 0, "none in the air")
	assert_eq(density.dug_material(Vector3(0.0, 10.0, 0.0), -1.0), TerrainMaterials.Kind.WOOD)
	var world := OpenTerrain.new()
	world.rebuild_on_ready = false
	add_child_autofree(world)
	var at := Vector3(4.0, world.get_surface_datum_y() + 6.0, -4.0)
	var brick: Dictionary = _box(at, Vector3(3.0, 3.0, 3.0))
	brick["material"] = TerrainMaterials.Kind.BRICK
	world.solids = [brick]
	assert_eq(world.structure_material_at(at), TerrainMaterials.Kind.BRICK)
	var edit: Dictionary = ChunkedTerrainWorld.sphere_edit(at, 1.5, false, 0)
	assert_true(world.apply_edit(edit), "dug")
	var removed: Dictionary = edit["removed"]
	assert_eq(removed.keys(), [TerrainMaterials.Kind.BRICK], "the dig came out as brick")


func test_ground_put_back_into_a_structure_digs_out_as_dirt() -> void:
	var world := OpenTerrain.new()
	world.rebuild_on_ready = false
	add_child_autofree(world)
	var at := Vector3(4.0, world.get_surface_datum_y() + 6.0, -4.0)
	var brick: Dictionary = _box(at, Vector3(3.0, 3.0, 3.0))
	brick["material"] = TerrainMaterials.Kind.BRICK
	world.solids = [brick]
	assert_true(world.apply_edit(ChunkedTerrainWorld.sphere_edit(at, 1.5, false, 0)), "dug")
	var filled: Dictionary = ChunkedTerrainWorld.sphere_edit(at, 1.5, true, 0)
	assert_true(world.apply_edit(filled), "filled with the map's own ground")
	assert_eq(int(filled["material"]), TerrainMaterials.Kind.DIRT, "put in as dirt")
	var again: Dictionary = ChunkedTerrainWorld.sphere_edit(at, 1.0, false, 0)
	assert_true(world.apply_edit(again), "dug again")
	var removed: Dictionary = again["removed"]
	assert_eq(removed.keys(), [TerrainMaterials.Kind.DIRT], "dirt, not brick")


func test_a_rebuild_asked_before_the_build_does_not_cancel_it() -> void:
	var world := OpenTerrain.new()
	world.rebuild_on_ready = false
	world.chunks_x = 8
	world.chunks_y = 6
	world.chunks_z = 8
	add_child_autofree(world)
	# A builder raising the map in its _ready, after the terrain's: a rebuild is asked for.
	world.chunks_y = 7
	world.begin_build()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(world.is_building(), "still the threaded build, not a rebuild in its place")


func test_furniture_is_turned_boxes_reaching_into_the_floor_and_into_what_they_hold() -> void:
	var placement := InteriorRoomFurniture.Placement.new()
	placement.furniture_type = InteriorRoomFurniture.FurnitureType.BED
	placement.position = Vector3(100.0, 50.0, -20.0)
	placement.rotation_y = PI * 0.5
	var lap: float = 2.0
	var scale_value: float = 80.0
	var parts: Array[Dictionary] = InteriorFurnitureBuilder.parts(placement.furniture_type)
	var solids: Array[Dictionary] = InteriorFurnitureBuilder.solids(placement, scale_value, lap)
	assert_eq(solids.size(), parts.size(), "a solid a part")
	var density := _density(solids)
	# A leg (the first part): set into the floor, and up into the frame over it.
	var leg: Dictionary = solids[0]
	var leg_bounds: AABB = WorldDensity.solid_bounds(leg)
	assert_almost_eq(leg_bounds.position.y, 50.0 - lap, 0.01, "into the floor")
	var leg_part: Dictionary = parts[0]
	var leg_top: float = (
		50.0 + ((leg_part["position"] as Vector3).y + (leg_part["size"] as Vector3).y * 0.5) * 80.0
	)
	assert_almost_eq(leg_bounds.end.y, leg_top + lap, 0.01, "into the frame")
	# The mattress, turned with the bed: long along world x once turned a quarter round.
	var mattress_middle := Vector3(100.0, 50.0 + 0.375 * scale_value, -20.0)
	assert_eq(density.structure_material_at(mattress_middle), TerrainMaterials.Kind.FABRIC)
	assert_eq(
		density.structure_material_at(mattress_middle + Vector3(0.9 * scale_value, 0.0, 0.0)),
		TerrainMaterials.Kind.FABRIC,
		"the long way is along x"
	)
	assert_eq(
		density.structure_material_at(mattress_middle + Vector3(0.0, 0.0, 0.9 * scale_value)),
		0,
		"not along z"
	)


func test_a_fence_bay_breaks_out_under_the_pickaxe() -> void:
	var panel: FencePanel = FencePanel.create(
		10.0, 8.0, StandardMaterial3D.new(), StandardMaterial3D.new(), 0.2
	)
	add_child_autofree(panel)
	assert_eq(panel.collision_layer, MapInfo.BREAKABLE_LAYER, "only the pickaxe's aim meets it")
	assert_eq(TerrainBrush._breakable(panel.get_child(2)), panel, "its collider leads to it")
	panel.pickaxe_strike(FencePanel.HEALTH * 0.5)
	assert_false(panel.is_queued_for_deletion(), "half its health: still there")
	panel.pickaxe_strike(FencePanel.HEALTH * 0.5)
	assert_true(panel.is_queued_for_deletion(), "broken out")


func test_the_band_reaches_up_over_a_tall_structure_and_nowhere_else() -> void:
	var world := OpenTerrain.new()
	world.chunk_size = 8.0
	world.voxel_size = 4.0
	world.chunks_x = 6
	world.chunks_y = 14
	world.chunks_z = 2
	world.surface_layer = 13
	world.stream_underground = true
	world.stream_surface = true
	world.surface_view = 400.0
	world.noise_amplitude = 0.0
	var extents := Vector3(48.0, 112.0, 16.0)
	var corner: Vector3 = -extents * 0.5
	# A tower in the first column, up to the map's top.
	var tower := Vector3(corner.x + 4.0, 0.0, corner.z + 4.0)
	var top: float = corner.y + extents.y - 2.0
	world.solids = [_box(Vector3(tower.x, top * 0.5, tower.z), Vector3(2.0, top * 0.5 + 40.0, 2.0))]
	add_child_autofree(world)
	await get_tree().process_frame
	var body := Node3D.new()
	body.add_to_group("fighter")
	body.add_to_group("player")
	add_child_autofree(body)
	var middle := Vector3(0.0, world.get_surface_datum_y() + 2.0, 0.0)
	body.global_position = middle
	world.focus_build_at(middle, 0.0, true)
	for _frame: int in 900:
		var settled: bool = (
			world.is_ground_ready_around(middle, 1.0)
			and world._get_stream_queue().is_empty()
			and world._get_stream_inflight_dict().is_empty()
		)
		if settled:
			break
		await get_tree().physics_frame
	var standing: Dictionary = world._get_chunks_dict()
	var high: int = world.chunks_y - 1
	assert_true(standing.has(Vector3i(0, high, 0)), "the tower's column stands to the top")
	assert_false(standing.has(Vector3i(4, high, 0)), "the sky over plain ground does not")
	assert_true(standing.has(Vector3i(4, 1, 0)), "the plain ground does")
	# A body high over the plain ground, in the sky no chunk stands in, is not held for ground.
	var flyer := CharacterBody3D.new()
	flyer.add_to_group("fighter")
	add_child_autofree(flyer)
	flyer.global_position = Vector3(corner.x + 36.0, corner.y + extents.y - 6.0, corner.z + 8.0)
	assert_false(world.ground_missing_under(flyer), "nothing to wait for in the sky")
