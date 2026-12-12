class_name TiledMultiMesh
extends RefCounted
## Many instances of one mesh spread over a map (a lawn's grass), drawn as one
## MultiMeshInstance3D a square tile of the ground instead of one for the whole map. Each tile's
## bounds are its own, so the camera's frustum and the view's cut-off (LotStreamer.cut_off) drop
## the tiles out of sight: one MultiMesh over the whole yard was drawn, and its shadows cast,
## from anywhere. Instances keep their number in the whole: set_instance_transform and
## set_instance_color take it, as a MultiMesh's do.

## The side of a tile (world metres).
const TILE: float = 128.0

var mesh: Mesh

var _tiles: Array[MultiMesh] = []
## Per instance: its tile's place in _tiles << 32 | its place in that tile.
var _where: PackedInt64Array = PackedInt64Array()


## Draws `transforms` (and `colors`, one each, or none) of `mesh` under `parent`, one child
## named `node_name` (and its tile) a tile, with `material` over them all.
static func build(
	parent: Node3D,
	node_name: String,
	draw_mesh: Mesh,
	transforms: Array,
	colors: Array,
	material: Material
) -> TiledMultiMesh:
	var tiled := TiledMultiMesh.new()
	tiled.mesh = draw_mesh
	var tile_of: Dictionary = {}
	var members: Array = []
	tiled._where.resize(transforms.size())
	for index: int in transforms.size():
		var origin: Vector3 = (transforms[index] as Transform3D).origin
		var cell := Vector2i(floori(origin.x / TILE), floori(origin.z / TILE))
		if not tile_of.has(cell):
			tile_of[cell] = members.size()
			members.append([])
		var tile: int = tile_of[cell]
		tiled._where[index] = (tile << 32) | (members[tile] as Array).size()
		(members[tile] as Array).append(index)
	for tile: int in members.size():
		var indices: Array = members[tile]
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = not colors.is_empty()
		multimesh.mesh = draw_mesh
		multimesh.instance_count = indices.size()
		for slot: int in indices.size():
			multimesh.set_instance_transform(slot, transforms[indices[slot]])
			if not colors.is_empty():
				multimesh.set_instance_color(slot, colors[indices[slot]])
		var instance := MultiMeshInstance3D.new()
		instance.name = "%s%d" % [node_name, tile]
		instance.multimesh = multimesh
		instance.material_override = material
		parent.add_child(instance)
		tiled._tiles.append(multimesh)
	return tiled


## How many instances in all.
func get_instance_count() -> int:
	return _where.size()


## How many tiles (one draw call each, when in sight).
func get_tile_count() -> int:
	return _tiles.size()


func set_instance_transform(index: int, transform: Transform3D) -> void:
	var place: int = _where[index]
	_tiles[place >> 32].set_instance_transform(place & 0xFFFFFFFF, transform)


## Which tile (its place among the tiles) an instance is drawn in.
func tile_of(index: int) -> int:
	return _where[index] >> 32


func set_instance_color(index: int, color: Color) -> void:
	var place: int = _where[index]
	_tiles[place >> 32].set_instance_color(place & 0xFFFFFFFF, color)
