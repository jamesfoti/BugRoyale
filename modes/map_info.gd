class_name MapInfo
extends RefCounted
## Answers map questions the same way on every map (open garden, crawlspace, terrarium) so
## game modes, bots and hornets don't care which one they are on: which way is up, how high above
## the ground a point is, the playable bounds, random spawn points, and the terrarium's water.

enum Kind { FLAT, TERRARIUM }

## Collision layers: terrain and walls are on layer 1; players and bots ("fighters") on layer 2
## so ground probes ignore them; hornets use layer 4.
const TERRAIN_LAYER: int = 1
const FIGHTER_LAYER: int = 2
## Built structure (a crawlspace's joists, piers and walls): fighters collide with it, but ground
## probes look through it, so spawns and flight heights come from the dirt.
const STRUCTURE_LAYER: int = 16
## Things only a pickaxe's aim meets (a fence's chain-link): no body bumps into them, the
## ground probes and the camera look through them.
const BREAKABLE_LAYER: int = 32

const _SPAWN_TRIES: int = 24

var kind: Kind = Kind.FLAT
var world: Node3D
## Playable box.
var bounds: AABB = AABB()
var water: TerrariumWater
## World Y of an overhead ceiling (a crawlspace's joists), INF on open maps. Flyers stay under it.
## The highest of them where a map has several (ceiling_at tells them apart).
var ceiling_y: float = INF

## The open ground under the sky in world x/z, where a game starts (the backyard's yard, not
## the crawlspace beside it). No area: the whole map.
var open_area: Rect2 = Rect2()

## Every ceiling: [Rect2 in world x/z it covers (no area: everywhere), its world Y].
var _ceilings: Array = []

var _space: PhysicsDirectSpaceState3D

## Builds the info for a loaded map scene (looks at its PlayerSpawner's terrain).


static func from_scene(scene_root: Node) -> MapInfo:
	var info := MapInfo.new()
	# A scene without one (the terrain lab) looks for its terrain by group.
	var spawners: Array[Node] = scene_root.find_children("*", "PlayerSpawner", true, false)
	var spawner: PlayerSpawner = null if spawners.is_empty() else spawners[0] as PlayerSpawner
	if spawner != null:
		info.world = spawner.get_node_or_null(spawner.terrain_path) as Node3D
	if info.world == null:
		info.world = scene_root.get_tree().get_first_node_in_group("terrain_world") as Node3D
	info._space = (
		(scene_root as Node3D).get_world_3d().direct_space_state if scene_root is Node3D else null
	)
	if info._space == null and info.world != null:
		info._space = info.world.get_world_3d().direct_space_state

	if info.world is TerrariumRoom:
		var room: TerrariumRoom = info.world as TerrariumRoom
		info.kind = Kind.TERRARIUM
		var terrain: TerrariumTerrain = room.get_playable_terrain()
		var terrain_center: Vector3 = (
			terrain.global_position if terrain != null else room.global_position
		)
		var size: Vector3 = room.get_world_extents()
		# Slightly inside the glass walls.
		info.bounds = AABB(terrain_center - size * 0.5, size).grow(-0.6)
	elif info.world != null and info.world.has_method("get_world_extents"):
		var size: Vector3 = info.world.get_world_extents()
		info.bounds = AABB(info.world.global_position - size * 0.5, size).grow(-1.0)
		# A builder may fence off part of the dirt (the garden's chain-link): play stays inside
		# its footprint, keeping the terrain's own vertical range.
		for bounds_node: Node in scene_root.get_tree().get_nodes_in_group("map_bounds"):
			if bounds_node.has_method("get_open_rect"):
				info.open_area = bounds_node.call("get_open_rect")
			if bounds_node.has_method("get_play_bounds"):
				var play: AABB = bounds_node.call("get_play_bounds")
				info.bounds = AABB(
					Vector3(play.position.x, info.bounds.position.y, play.position.z),
					Vector3(play.size.x, info.bounds.size.y, play.size.z)
				)
		# A map with overhead structure (CrawlspaceBuilder) caps flight at its ceiling, which may
		# sit well above the dirt's voxel volume; the playable box grows up to meet it.
		# The backyard has two: open sky over the yard, the joists over the crawlspace.
		for ceiling_node: Node in scene_root.get_tree().get_nodes_in_group("map_ceiling"):
			var height: float = (
				float(ceiling_node.call("get_ceiling_y"))
				if ceiling_node.has_method("get_ceiling_y")
				else info.bounds.end.y
			)
			var covers: Rect2 = (
				ceiling_node.call("get_ceiling_rect")
				if ceiling_node.has_method("get_ceiling_rect")
				else Rect2()
			)
			info._ceilings.append([covers, height])
			info.ceiling_y = height if info.ceiling_y == INF else maxf(info.ceiling_y, height)
			if info.ceiling_y > info.bounds.end.y:
				info.bounds.size.y = info.ceiling_y - info.bounds.position.y
	# A map may carry a body of water (the terrarium's pool).
	var waters: Array[Node] = scene_root.find_children("*", "TerrariumWater", true, false)
	if not waters.is_empty():
		info.water = waters[0] as TerrariumWater
	return info


## The terrain the pickaxe edits on this map: the world itself, a terrarium's playable
## terrain, or whatever is in the terrain_world group. Null on a map without one.
func editable_terrain() -> ChunkedTerrainWorld:
	if world is ChunkedTerrainWorld:
		return world as ChunkedTerrainWorld
	if world is TerrariumRoom:
		return (world as TerrariumRoom).get_playable_terrain()
	if world != null and world.is_inside_tree():
		return world.get_tree().get_first_node_in_group("terrain_world") as ChunkedTerrainWorld
	return null


## Every terrain world standing on the map: the open maps' TerrainWorld (the terrain_world
## group) and a terrarium room's playable terrain, which the room spawns a frame after the
## scene loads, so whoever waits on a build asks again until it is there.
static func terrain_worlds(tree: SceneTree) -> Array[ChunkedTerrainWorld]:
	var worlds: Array[ChunkedTerrainWorld] = []
	for node: Node in tree.get_nodes_in_group("terrain_world"):
		if node is ChunkedTerrainWorld:
			worlds.append(node as ChunkedTerrainWorld)
	for room: Node in tree.get_nodes_in_group("terrarium_room"):
		var playable: ChunkedTerrainWorld = (room as TerrariumRoom).get_playable_terrain()
		if playable != null and not worlds.has(playable):
			worlds.append(playable)
	return worlds


## The ceiling over a point: the lowest of those covering it (INF on open maps).
func ceiling_at(position: Vector3) -> float:
	var lowest: float = INF
	for ceiling: Array in _ceilings:
		var covers: Rect2 = ceiling[0]
		if not covers.has_area() or covers.has_point(Vector2(position.x, position.z)):
			lowest = minf(lowest, float(ceiling[1]))
	return lowest if not _ceilings.is_empty() else ceiling_y


## Up at a point. World up on every map today; kept as the one place a curved map would
## change it, so nothing else hard-wires Vector3.UP.
func up_at(_position: Vector3) -> Vector3:
	return Vector3.UP


## Height of a point above the ground directly beneath it.
func altitude(position: Vector3) -> float:
	var ground: Dictionary = ground_hit(position)
	if ground.is_empty():
		return position.y - bounds.position.y
	return (position - ground.position).dot(up_at(position))


## Raycast from high above a point down to the ground (empty if nothing below).
func ground_hit(position: Vector3) -> Dictionary:
	var top: float = bounds.end.y + 40.0 if bounds.size != Vector3.ZERO else position.y + 100.0
	if kind == Kind.TERRARIUM:
		# Start under the glass lid, which would otherwise count as "ground".
		top = bounds.end.y
	var bottom: float = (
		bounds.position.y - 40.0 if bounds.size != Vector3.ZERO else position.y - 200.0
	)
	# The terrain's own ground, past a roof, a floor, a joist or a bed's wall of its structures
	# (as when they were meshes on a layer of their own): many callers ask of a column, its
	# height meaningless.
	return _cast(
		Vector3(position.x, top, position.z), Vector3(position.x, bottom, position.z), true
	)


## Whether earth stands over a point within reach (the terrain's own ground as dug, not a
## floor, a joist or a leaf): what lies under it is out of the hornets' reach.
func is_under_ground(position: Vector3, reach: float = 30.0) -> bool:
	var terrain: ChunkedTerrainWorld = editable_terrain()
	if terrain == null:
		return false
	var up: Vector3 = up_at(position)
	var rise: float = 1.5
	while rise <= reach:
		if terrain.is_solid_at(position + up * rise):
			return true
		rise += 1.0
	return false


## The ground directly under a point (a short cast down from just above it), empty if there is
## none within reach. Unlike ground_hit this starts at the point, so a tree canopy or a joist
## overhead is not mistaken for the ground.
func ground_below(position: Vector3, reach: float = 6.0) -> Dictionary:
	var up: Vector3 = up_at(position)
	return _cast(position + up * 0.5, position - up * reach)


## The map's flat spots: level landings the terrain's seed placed (OpenTerrain), on the
## ground (a cast from above, so a bed or a footing standing on one counts). Empty on a
## map without any. side: 0 = anywhere, -1/+1 = that half of the map.
func flat_spots(side: float = 0.0) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var terrain: ChunkedTerrainWorld = editable_terrain()
	if terrain == null or not terrain.has_method("get_flat_spots"):
		return spots
	for spot: Vector3 in terrain.call("get_flat_spots"):
		if side != 0.0 and side_of(spot) != side:
			continue
		if not bounds.has_point(Vector3(spot.x, bounds.get_center().y, spot.z)):
			continue
		var hit: Dictionary = ground_hit(spot)
		spots.append(hit.position if not hit.is_empty() else spot)
	return spots


## Center of the playable area.
func center() -> Vector3:
	return bounds.get_center()


## Which half of the map a point is in (-1 or +1), used to split teams.
func side_of(position: Vector3) -> float:
	return signf(position.x - bounds.get_center().x)


## Random spot on the ground (plus clearance). side: 0 = anywhere, -1/+1 = that half of the map.
## min_height: only accept ground at least this high (world Y). within: only inside this world
## x/z rectangle (open_area, say), when it has an area.
func random_surface_point(
	clearance: float = 1.2, side: float = 0.0, min_height: float = -INF, within: Rect2 = Rect2()
) -> Vector3:
	# The middle of a deep map is underground: the ground under it, if all else fails.
	var middle: Dictionary = ground_hit(center())
	var best: Vector3 = (
		(middle.position if not middle.is_empty() else center()) + up_at(center()) * clearance
	)
	for attempt: int in _SPAWN_TRIES:
		var margin: float = 0.12
		var x_min: float = lerpf(bounds.position.x, bounds.end.x, margin)
		var x_max: float = lerpf(bounds.position.x, bounds.end.x, 1.0 - margin)
		if side < 0.0:
			x_max = bounds.get_center().x - bounds.size.x * 0.1
		elif side > 0.0:
			x_min = bounds.get_center().x + bounds.size.x * 0.1
		var z_min: float = lerpf(bounds.position.z, bounds.end.z, margin)
		var z_max: float = lerpf(bounds.position.z, bounds.end.z, 1.0 - margin)
		if within.has_area():
			x_min = maxf(x_min, lerpf(within.position.x, within.end.x, margin))
			x_max = minf(x_max, lerpf(within.position.x, within.end.x, 1.0 - margin))
			z_min = maxf(z_min, lerpf(within.position.y, within.end.y, margin))
			z_max = minf(z_max, lerpf(within.position.y, within.end.y, 1.0 - margin))
		var column := Vector3(randf_range(x_min, x_max), 0.0, randf_range(z_min, z_max))
		var hit: Dictionary = ground_hit(column)
		if hit.is_empty():
			hit = _unbuilt_ground(column)
		if hit.is_empty():
			continue
		var point: Vector3 = hit.position + up_at(hit.position) * clearance
		# Nobody is put down (or sent wandering) under a lake or a flooded floor.
		if is_underwater(hit.position + up_at(hit.position) * 0.5):
			continue
		if point.y < min_height:
			best = point
			continue
		return point
	return best


## A spot on the ground a few metres from a point (clearance above the ground).
func ground_point_near(
	point: Vector3, min_distance: float, max_distance: float, clearance: float
) -> Vector3:
	var up: Vector3 = up_at(point)
	var offset: Vector3 = up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD)
	offset = offset.normalized().rotated(up, randf_range(0.0, TAU))
	offset *= randf_range(min_distance, max_distance)
	var ground: Dictionary = ground_hit(point + offset)
	if ground.is_empty():
		ground = _unbuilt_ground(point + offset)
	if ground.is_empty():
		return point + up * clearance
	return ground.position + up_at(ground.position) * clearance


## The ground under a column the map's build has not reached yet, from the terrain's own
## heights, as a raycast would report it; empty where the ground stands (so a miss there
## is a real miss) or when the map cannot say.
func _unbuilt_ground(column: Vector3) -> Dictionary:
	var terrain: ChunkedTerrainWorld = editable_terrain()
	if terrain == null or world == null or not world.has_method("get_surface_height_at"):
		return {}
	var height: float = float(world.call("get_surface_height_at", column))
	var ground := Vector3(column.x, height, column.z)
	if terrain.is_ground_ready_around(ground):
		return {}
	return {"position": ground}


## Heights above the ground flyers keep to (hornets): low under the
## terrarium glass, lower still under a crawlspace's joists.
func flight_band() -> Vector2:
	var band := Vector2(8.0, 16.0)
	if kind == Kind.TERRARIUM:
		band = Vector2(3.0, 9.0)
	if ceiling_y < INF:
		var dirt: Dictionary = ground_hit(center())
		var dirt_y: float = dirt.position.y if not dirt.is_empty() else bounds.position.y
		band = Vector2(2.0, clampf(ceiling_y - dirt_y - 3.0, 3.0, 40.0))
	return band


## Solid boxes flyers steer around and are pushed out of: a crawlspace's ducts, furnace and
## piers. Empty on open maps.
func flying_obstacles() -> Array[AABB]:
	var result: Array[AABB] = []
	if world == null or not world.is_inside_tree():
		return result
	var network: DuctNetwork = (
		world.get_tree().get_first_node_in_group("duct_network") as DuctNetwork
	)
	if network != null:
		result.assign(network.obstacles)
	return result


func water_surface_y() -> float:
	return water.get_water_surface_y() if water != null else -INF


## True when a point is below the water surface: the terrarium's, or any of the terrain's liquids.
func is_underwater(position: Vector3) -> bool:
	if water != null and water.covers_height(position.y):
		return true
	var liquid_world: ChunkedTerrainWorld = world as ChunkedTerrainWorld
	return liquid_world != null and liquid_world.liquid_depth_at(position) > 0.0


## True when a spot of ground lies under the terrain's generated lakes or rivers, or less than
## margin above a lake's level (read from the terrain's plan, so it works before the water fills).
static func in_generated_water(terrain: Node, ground: Vector3, margin: float = 0.0) -> bool:
	if terrain == null or not terrain.has_method("_get_bake_density"):
		return false
	var density: WorldDensity = terrain._get_bake_density()
	if density == null:
		return false
	var lakes: LakeMap = density.lakes as LakeMap
	if lakes != null and lakes.level_at(ground.x, ground.z) > ground.y - margin:
		return true
	var rivers: RiverMap = density.rivers as RiverMap
	return rivers != null and rivers.water_depth_at(ground.x, ground.z) > 0.0


## Keeps a flying point inside the playable box (terrarium glass, battlefield edges).
func clamp_to_bounds(position: Vector3) -> Vector3:
	if bounds.size == Vector3.ZERO:
		return position
	var clamped: Vector3 = position.clamp(bounds.position, bounds.end)
	return clamped


## Fell off the map (below the playable box).
func is_out_of_bounds(position: Vector3) -> bool:
	return bounds.size != Vector3.ZERO and position.y < bounds.position.y - 25.0


func _cast(from: Vector3, to: Vector3, past_structures: bool = false) -> Dictionary:
	if _space == null:
		return {}
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = false
	# Terrain only: skip players, bots and hornets (layers 2+).
	query.collision_mask = TERRAIN_LAYER
	if past_structures:
		return TerrainStructures.cast_past_structures(_space, query)
	return _space.intersect_ray(query)
