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
