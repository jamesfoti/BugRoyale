class_name TiledMultiMesh
extends RefCounted
## Many instances of one mesh spread over a map (a lawn's grass), drawn as one
## MultiMeshInstance3D a square tile of the ground instead of one for the whole map. Each tile's
## bounds are its own, so the camera's frustum and the view's cut-off (LotStreamer.cut_off) drop
## the tiles out of sight: one MultiMesh over the whole yard was drawn, and its shadows cast,
## from anywhere. Instances keep their number in the whole: set_instance_transform and
## set_instance_color take it, as a MultiMesh's do.
##
## With a far share, the far detail too: every far_every-th instance again, scaled by far_scale
## so the thinner lot still covers the ground, in tiles FAR_TILE a side, in a material of its own
## (LotStreamer draws it only past the full-detail ring, where the near tiles stop), casting no
## shadow. The far copies follow their instances (a dig clearing one, a fire charring it).

## The side of a tile, and of a far tile (world metres).
const TILE: float = 128.0
const FAR_TILE: float = 256.0
## The group the far tiles are in: drawn out to the map's end, past the per-object cut-off.
const FAR_GROUP: StringName = &"far_detail"

var mesh: Mesh

var _tiles: Array[MultiMesh] = []
## Per instance: its tile's place in _tiles << 32 | its place in that tile.
var _where: PackedInt64Array = PackedInt64Array()
var _far_tiles: Array[MultiMesh] = []
## Per instance: its far copy's tile << 32 | place, or -1 for none.
var _far_where: PackedInt64Array = PackedInt64Array()
var _far_scale: float = 1.0


## Draws `transforms` (and `colors`, one each, or none) of `mesh` under `parent`, one child
## named `node_name` (and its tile) a tile, with `material` over them all. With `far_every` over
## 0, every far_every-th instance again, scaled by `far_scale`, in far tiles named "Far" +
## `node_name` with `far_material`.
static func build(
	parent: Node3D,
	node_name: String,
	draw_mesh: Mesh,
	transforms: Array,
	colors: Array,
	material: Material,
	far_every: int = 0,
	far_scale: float = 1.0,
	far_material: Material = null
) -> TiledMultiMesh:
	var tiled := TiledMultiMesh.new()
	tiled.mesh = draw_mesh
	tiled._far_scale = far_scale
	var sorted: Array = _sort_into_tiles(transforms, TILE, 1)
	tiled._where = sorted[1]
	tiled._tiles = _draw_tiles(
		parent, node_name, draw_mesh, transforms, colors, material, sorted[0], 1.0
	)
	tiled._far_where.resize(transforms.size())
	tiled._far_where.fill(-1)
	if far_every > 0 and not transforms.is_empty():
		var far_sorted: Array = _sort_into_tiles(transforms, FAR_TILE, far_every)
		tiled._far_where = far_sorted[1]
		var far_members: Array = far_sorted[0]
		tiled._far_tiles = _draw_tiles(
			parent,
			"Far" + node_name,
			draw_mesh,
			transforms,
			colors,
			far_material if far_material != null else material,
			far_members,
			far_scale
		)
	return tiled


## Files every `every`-th instance in its square tile of `side` metres: [the tiles' instance
## numbers, and per instance its tile << 32 | place (-1 for one not filed)].
static func _sort_into_tiles(transforms: Array, side: float, every: int) -> Array:
	var tile_of: Dictionary = {}
	var members: Array = []
	var where := PackedInt64Array()
	where.resize(transforms.size())
	where.fill(-1)
	for index: int in range(0, transforms.size(), every):
		var origin: Vector3 = (transforms[index] as Transform3D).origin
		var cell := Vector2i(floori(origin.x / side), floori(origin.z / side))
		if not tile_of.has(cell):
			tile_of[cell] = members.size()
			members.append([])
		var tile: int = tile_of[cell]
		where[index] = (tile << 32) | (members[tile] as Array).size()
		(members[tile] as Array).append(index)
	return [members, where]


static func _draw_tiles(
	parent: Node3D,
	node_name: String,
	draw_mesh: Mesh,
	transforms: Array,
	colors: Array,
	material: Material,
	members: Array,
	scale_value: float
) -> Array[MultiMesh]:
	var tiles: Array[MultiMesh] = []
	var far: bool = scale_value != 1.0 or node_name.begins_with("Far")
	for tile: int in members.size():
		var indices: Array = members[tile]
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = not colors.is_empty()
		multimesh.mesh = draw_mesh
		multimesh.instance_count = indices.size()
		for slot: int in indices.size():
			multimesh.set_instance_transform(slot, _scaled(transforms[indices[slot]], scale_value))
			if not colors.is_empty():
				multimesh.set_instance_color(slot, colors[indices[slot]])
		var instance := MultiMeshInstance3D.new()
		instance.name = "%s%d" % [node_name, tile]
		instance.multimesh = multimesh
		instance.material_override = material
		if far:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			instance.add_to_group(FAR_GROUP)
		parent.add_child(instance)
		tiles.append(multimesh)
	return tiles


static func _scaled(transform: Transform3D, scale_value: float) -> Transform3D:
	if scale_value == 1.0:
		return transform
	return Transform3D(transform.basis.scaled_local(Vector3.ONE * scale_value), transform.origin)


## How many instances in all.
func get_instance_count() -> int:
	return _where.size()


## How many tiles (one draw call each, when in sight).
func get_tile_count() -> int:
	return _tiles.size()


## How many far tiles.
func get_far_tile_count() -> int:
	return _far_tiles.size()


func set_instance_transform(index: int, transform: Transform3D) -> void:
	var place: int = _where[index]
	_tiles[place >> 32].set_instance_transform(place & 0xFFFFFFFF, transform)
	var far: int = _far_where[index]
	if far >= 0:
		_far_tiles[far >> 32].set_instance_transform(
			far & 0xFFFFFFFF, _scaled(transform, _far_scale)
		)


## Which tile (its place among the tiles) an instance is drawn in.
func tile_of(index: int) -> int:
	return _where[index] >> 32


## Whether an instance has a far copy.
func has_far_copy(index: int) -> bool:
	return _far_where[index] >= 0


func set_instance_color(index: int, color: Color) -> void:
	var place: int = _where[index]
	_tiles[place >> 32].set_instance_color(place & 0xFFFFFFFF, color)
	var far: int = _far_where[index]
	if far >= 0:
		_far_tiles[far >> 32].set_instance_color(far & 0xFFFFFFFF, color)
