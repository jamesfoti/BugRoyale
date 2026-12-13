extends GutTest
## TiledMultiMesh: instances spread over the ground, drawn a tile at a time, each still set by
## its number in the whole.


func test_instances_go_to_their_tiles_and_keep_their_numbers() -> void:
	var parent := Node3D.new()
	add_child_autofree(parent)
	var tile: float = TiledMultiMesh.TILE
	var transforms: Array = [
		Transform3D(Basis(), Vector3(1.0, 0.0, 1.0)),
		Transform3D(Basis(), Vector3(tile * 3.5, 0.0, 1.0)),
		Transform3D(Basis(), Vector3(2.0, 0.0, 3.0)),
		Transform3D(Basis(), Vector3(-tile * 0.5, 5.0, -tile * 2.5)),
	]
	var colors: Array = [Color.RED, Color.GREEN, Color.BLUE, Color.WHITE]
	var tiled: TiledMultiMesh = TiledMultiMesh.build(
		parent, "Grass", BoxMesh.new(), transforms, colors, null
	)
	assert_eq(tiled.get_instance_count(), 4)
	assert_eq(tiled.get_tile_count(), 3, "the two near the origin share a tile")
	assert_eq(parent.get_child_count(), 3, "a node a tile")
	# Where each went (the headless renderer keeps no instance data to read back).
	var tile_of: Array = []
	for index: int in transforms.size():
		tile_of.append(tiled.tile_of(index))
	assert_eq(tile_of[0], tile_of[2], "the two near the origin together")
	assert_ne(tile_of[0], tile_of[1])
	assert_ne(tile_of[1], tile_of[3])
	assert_ne(tile_of[0], tile_of[3])
	var counts: Array = []
	for child: Node in parent.get_children():
		counts.append((child as MultiMeshInstance3D).multimesh.instance_count)
	counts.sort()
	assert_eq(counts, [1, 1, 2], "each tile holds its own")


func test_a_far_share_draws_every_nth_again_in_far_tiles_of_its_own() -> void:
	var parent := Node3D.new()
	add_child_autofree(parent)
	var transforms: Array = []
	for index: int in 10:
		transforms.append(Transform3D(Basis(), Vector3(index * 40.0, 0.0, 0.0)))
	var near := StandardMaterial3D.new()
	var far := StandardMaterial3D.new()
	var tiled: TiledMultiMesh = TiledMultiMesh.build(
		parent, "Lawn", BoxMesh.new(), transforms, [], near, 3, 1.6, far
	)
	assert_eq(tiled.get_far_tile_count(), 2, "0..360 m in far tiles of 256 m")
	for index: int in transforms.size():
		assert_eq(tiled.has_far_copy(index), index % 3 == 0, "instance %d" % index)
	var far_nodes: Array = parent.get_children().filter(
		func(child: Node) -> bool: return child.is_in_group(TiledMultiMesh.FAR_GROUP)
	)
	assert_eq(far_nodes.size(), 2, "the far tiles are in their group")
	for child: Node in far_nodes:
		var shown: MultiMeshInstance3D = child
		assert_eq(shown.material_override, far, "in the far material")
		assert_eq(shown.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no shadow")
	# Clearing an instance with a far copy reaches the copy (no error on either side).
	tiled.set_instance_transform(3, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	tiled.set_instance_transform(4, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
