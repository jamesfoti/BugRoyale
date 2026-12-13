extends GutTest
## The terrain's chunks drawn a block at a time (ChunkedTerrainWorld.merge_chunks): left alone,
## a block's chunks are stitched into one mesh and stop drawing themselves; a dig unpacks the
## blocks it reaches at once, and they pack again once it is over.


func _wait_packed(world: ChunkedTerrainWorld, at_least: int, seconds: float) -> void:
	var waited: float = 0.0
	while world.get_packed_cluster_count() < at_least and waited < seconds:
		await get_tree().create_timer(0.1).timeout
		waited += 0.1


func _drawn_chunks(world: ChunkedTerrainWorld) -> Array[TerrainChunk]:
	var drawn: Array[TerrainChunk] = []
	for child: Node in world.get_children():
		var chunk: TerrainChunk = child as TerrainChunk
		if chunk != null and chunk.mesh != null and chunk.mesh.get_surface_count() > 0:
			drawn.append(chunk)
	return drawn


func test_blocks_pack_and_a_dig_unpacks_its_own() -> void:
	var world := OpenTerrain.new()
	world.rebuild_on_ready = false
	world.chunks_x = 8
	world.chunks_y = 4
	world.chunks_z = 8
	world.noise_amplitude = 0.0
	add_child_autofree(world)
	world.rebuild_all()
	var drawn: Array[TerrainChunk] = _drawn_chunks(world)
	assert_gt(drawn.size(), 0, "ground was built")
	# Blocks pack over a few frames (a few a frame): wait for every drawn chunk's.
	var waited: float = 0.0
	while (
		drawn.any(func(chunk: TerrainChunk) -> bool: return not chunk.is_packed()) and waited < 6.0
	):
		await get_tree().create_timer(0.1).timeout
		waited += 0.1
	var blocks: int = world.get_cluster_count()
	assert_gt(world.get_packed_cluster_count(), 0, "blocks packed once left alone")
	assert_lt(blocks, drawn.size(), "fewer blocks than chunks")
	for chunk: TerrainChunk in drawn:
		assert_true(chunk.is_packed(), "%s draws in its block" % chunk.name)
	var packed: int = world.get_packed_cluster_count()
	var at := Vector3(0.0, world.get_surface_datum_y(), 0.0)
	assert_true(world.apply_edit(ChunkedTerrainWorld.sphere_edit(at, 3.0, false, 0)), "dug")
	var frames: int = 0
	while world.get_packed_cluster_count() == packed and frames < 120:
		await get_tree().process_frame
		frames += 1
	assert_lt(world.get_packed_cluster_count(), packed, "the dig's blocks unpacked")
	await _wait_packed(world, packed, 4.0)
	assert_eq(world.get_packed_cluster_count(), packed, "packed again once the dig is over")
