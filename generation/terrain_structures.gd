class_name TerrainStructures
extends RefCounted
## Structures made of the terrain itself (the house, the crawlspace's framing, piers and walls,
## the garden's beds), so they dig like the ground: each piece is one of the terrain's solids
## (ChunkedTerrainWorld.solids) with a building material (TerrainMaterials.STRUCTURES) and a
## tint. The builders hand theirs over before the terrain's first build.

## How many structure faces a ray looks past (cast_past_structures) before it gives up: straight
## down through the house that is a roof, the ceiling, a wall's top, the floor, a beam, a pier
## and its footing.
const STRUCTURES_LOOKED_PAST: int = 16


## A box of the terrain's own: `size` round `position` (world), digging as `kind` and drawn
## flat in `color`.
static func box(
	size: Vector3, position: Vector3, kind: TerrainMaterials.Kind, color: Color
) -> Dictionary:
	var tint: Color = color
	tint.a = 0.0
	return {"center": position, "half_extents": size * 0.5, "material": kind, "tint": tint}


## How far (world metres) a piece reaches into the one it stands on or under: two of the
## terrain's voxels. Two boxes merely touching leave the wrong depth just inside their joint, a
## lip in the face running past it that a climbing bug stops at.
static func overlap(terrain: ChunkedTerrainWorld) -> float:
	return terrain.voxel_size * 2.0


## Makes the terrain tall enough to hold `height` (world metres) over its surface: whole
## chunk layers added on top, the surface and the bottom (and so the caves) where they were.
## Call before the terrain's first build.
static func make_room_above(terrain: OpenTerrain, height: float) -> void:
	var chunk: float = terrain.chunk_size
	var top: float = terrain.global_position.y + terrain.chunks_y * chunk * 0.5
	var missing: float = terrain.get_surface_datum_y() + height - top
	if missing <= 0.0:
		return
	var layers: int = ceili(missing / chunk)
	terrain.chunks_y += layers
	terrain.surface_layer += layers
	terrain.global_position.y += layers * chunk * 0.5


## Whether a ray's hit is on a structure of the terrain (a roof, a floor, a wall), not its
## ground: what probes looking for the ground or the sky look past.
static func is_structure_hit(hit: Dictionary) -> bool:
	if hit.is_empty():
		return false
	var collider: Node = hit.get("collider") as Node
	var terrain: ChunkedTerrainWorld = null
	while collider != null and terrain == null:
		terrain = collider as ChunkedTerrainWorld
		collider = collider.get_parent()
	if terrain == null:
		return false
	var inside: Vector3 = (hit["position"] as Vector3) - (hit["normal"] as Vector3) * 0.25
	return terrain.structure_material_at(inside) != 0


## A ray's first hit that is not on a structure (empty for none): through a roof, a floor or a
## wall and on. The query is moved along as it goes.
static func cast_past_structures(
	space: PhysicsDirectSpaceState3D, query: PhysicsRayQueryParameters3D
) -> Dictionary:
	var way: Vector3 = (query.to - query.from).normalized()
	for _look: int in STRUCTURES_LOOKED_PAST:
		var hit: Dictionary = space.intersect_ray(query)
		if not is_structure_hit(hit):
			return hit
		# On from just inside it, seeing only faces turned towards the ray: its far side next.
		query.from = (hit["position"] as Vector3) + way * 0.05
		query.hit_back_faces = false
	return {}
