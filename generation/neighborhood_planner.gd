class_name NeighborhoodPlanner
extends Node3D
## Lays Burrow's world out as a street of lots, from the world's seed, before anything else on
## the map is ready (it is the scene's first node).
##
## Seen from above with the street running along z: across the map (x) from its west edge, a
## verge, the far sidewalk, the road, the near sidewalk, then a row of LOTS_MIN to LOTS_MAX lots
## side by side along the street. Each lot's house (its own HousePlan) stands a front yard back
## from the sidewalk, its front door (the plan's back wall, 2) facing the street and its garden
## door (wall 3) onto the backyard; the houses' fronts stand in a line and every lot runs back
## to the same back line, so a shallower house has a deeper backyard. One lot, picked from the
## seed, is the player's home: its house has the terrarium, and its garden is the map's (the
## bounds, the sky, where a game starts, Burrow's beds).
##
## It sizes the terrain to hold it all and gives each lot its crawlspace, house and garden (in
## the Lots node, which stands after the terrain so they are ready after it, as before), keeps
## lakes out from under the houses and the moss off the dirt under them, and walls the map's
## edge to the sky: the lots' own fences are only as tall as a fence.

const LOTS_MIN: int = 3
const LOTS_MAX: int = 4
## Across the street and the lots, in real metres.
const VERGE_MIN: float = 2.5
const VERGE_MAX: float = 3.5
const SIDEWALK: float = 1.5
const ROAD_MIN: float = 6.0
const ROAD_MAX: float = 7.0
const FRONT_YARD_MIN: float = 3.0
const FRONT_YARD_MAX: float = 4.5
const BACKYARD_MIN: float = 6.4
const BACKYARD_MAX: float = 7.2
const BACK_MARGIN: float = 0.8
## Along the street: each lot's side yards either side of its house, and past the end lots.
const SIDE_YARD_MIN: float = 1.6
const SIDE_YARD_MAX: float = 2.6
const END_MARGIN: float = 0.8
## Lakes keep this far from under a house; the backyard's fence crosses the lot this share of
## the house's depth back from its front wall.
const DRY_MARGIN: float = 0.2
const FENCE_LINE: float = 0.35
## Real metres to world metres.
const STRUCTURE_SCALE: float = 80.0
## The wall round the map's edge: this far in from the dirt's edge, and this far over the
## ground (real metres).
const EDGE_INSET: float = 1.0
const EDGE_HEIGHT: float = 10.0

@export var terrain_path: NodePath = ^"../TerrainWorld"
@export var lots_path: NodePath = ^"../Lots"

## This world's layout (lay_out), in world metres round the terrain's middle.
var layout: Dictionary = {}


## The street and its lots for a seed, in world metres round the map's middle: {"chunks":
## Vector2i (the terrain's size), "verge", "road": Rect2, "sidewalks": [Rect2, Rect2] (far,
## near), "home": int, "lots": [{"rect", "house", "backyard": Rect2, "plan": HousePlan, "seed":
## int, "home": bool}]}.
static func lay_out(seed_value: int, chunk: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var scale_value: float = STRUCTURE_SCALE
	var count: int = rng.randi_range(LOTS_MIN, LOTS_MAX)
	var home: int = rng.randi_range(0, count - 1)
	var verge: float = rng.randf_range(VERGE_MIN, VERGE_MAX)
	var road: float = rng.randf_range(ROAD_MIN, ROAD_MAX)
	var front_yard: float = rng.randf_range(FRONT_YARD_MIN, FRONT_YARD_MAX)
	var plans: Array[HousePlan] = []
	var seeds: Array[int] = []
	var sides: Array[Vector2] = []
	var deepest: float = 0.0
	var along: float = END_MARGIN * 2.0
	for index: int in count:
		var plan_seed: int = seed_value + 7919 * (index + 1)
		var plan: HousePlan = HousePlan.generate(plan_seed)
		plans.append(plan)
		seeds.append(plan_seed)
		var side := Vector2(
			rng.randf_range(SIDE_YARD_MIN, SIDE_YARD_MAX),
			rng.randf_range(SIDE_YARD_MIN, SIDE_YARD_MAX)
		)
		sides.append(side)
		along += side.x + plan.length + side.y
		deepest = maxf(deepest, plan.depth + rng.randf_range(BACKYARD_MIN, BACKYARD_MAX))
	var across: float = verge + SIDEWALK * 2.0 + road + front_yard + deepest + BACK_MARGIN
	var chunks := Vector2i(ceili(across * scale_value / chunk), ceili(along * scale_value / chunk))
	var half := Vector2(chunks) * chunk * 0.5
	var x: float = -half.x
	var verge_rect := Rect2(x, -half.y, verge * scale_value, half.y * 2.0)
	x = verge_rect.end.x
	var far_walk := Rect2(x, -half.y, SIDEWALK * scale_value, half.y * 2.0)
	x = far_walk.end.x
	var road_rect := Rect2(x, -half.y, road * scale_value, half.y * 2.0)
	x = road_rect.end.x
	var near_walk := Rect2(x, -half.y, SIDEWALK * scale_value, half.y * 2.0)
	var lots_front: float = near_walk.end.x
	var house_front: float = lots_front + front_yard * scale_value
	var lots_back: float = house_front + deepest * scale_value
	var used: float = (along - END_MARGIN * 2.0) * scale_value
	var cursor: float = -used * 0.5
	var lots: Array[Dictionary] = []
	var inset: float = GardenBuilder.FENCE_INSET * scale_value
	for index: int in count:
		var plan: HousePlan = plans[index]
		var side: Vector2 = sides[index]
		var width: float = (side.x + plan.length + side.y) * scale_value
		var lot := Rect2(lots_front, cursor, lots_back - lots_front, width)
		var house := Rect2(
			house_front,
			cursor + side.x * scale_value,
			plan.depth * scale_value,
			plan.length * scale_value
		)
		var fence_x: float = house_front + plan.depth * FENCE_LINE * scale_value
		var backyard := Rect2(
			fence_x, lot.position.y + inset, lot.end.x - inset - fence_x, lot.size.y - inset * 2.0
		)
		(
			lots
			. append(
				{
					"rect": lot,
					"house": house,
					"backyard": backyard,
					"plan": plan,
					"seed": seeds[index],
					"home": index == home,
				}
			)
		)
		cursor = lot.end.y
	return {
		"chunks": chunks,
		"verge": verge_rect,
		"road": road_rect,
		"sidewalks": [far_walk, near_walk],
		"home": home,
		"lots": lots,
	}


func _ready() -> void:
	var terrain: OpenTerrain = get_node_or_null(terrain_path) as OpenTerrain
	var lots_node: Node = get_node_or_null(lots_path)
	if terrain == null or lots_node == null:
		push_warning("[Neighborhood] No terrain or Lots node to lay the street out in.")
		return
	var seed_value: int = int(terrain.noise_seed) * 31 + 17
	if LoadingScreen.last_terrain_seed == 0:
		seed_value += randi() % 1000000
	layout = lay_out(seed_value, terrain.chunk_size)
	_shift(Vector2(terrain.global_position.x, terrain.global_position.z))
	var chunks: Vector2i = layout["chunks"]
	terrain.chunks_x = chunks.x
	terrain.chunks_z = chunks.y
	var dry: Array[Rect2] = []
	var bare: Array[Vector4] = []
	var lots: Array = layout["lots"]
	for index: int in lots.size():
		_add_lot(lots_node, index, lots[index])
		var house: Rect2 = lots[index]["house"]
		dry.append(house.grow(DRY_MARGIN * STRUCTURE_SCALE))
		bare.append(Vector4(house.position.x, house.position.y, house.end.x, house.end.y))
	terrain.dry_areas = dry
	# Bare soil under every house: the map's own copy of the ground's material.
	var ground: ShaderMaterial = terrain.terrain_material as ShaderMaterial
	if ground != null:
		ground = ground.duplicate() as ShaderMaterial
		ground.set_shader_parameter("bare_rects", bare)
		ground.set_shader_parameter("bare_rect_count", bare.size())
		terrain.terrain_material = ground
	_wall_the_edge(terrain)
	var plans: Array[String] = []
	for lot: Dictionary in lots:
		var plan: HousePlan = lot["plan"]
		plans.append("%d/%d%s" % [plan.bedrooms, plan.bathrooms, " (home)" if lot["home"] else ""])
	print(
		(
			"[Neighborhood] %d lots along the street (%s), %d x %d chunks"
			% [lots.size(), ", ".join(plans), chunks.x, chunks.y]
		)
	)


## Moves the layout from round the origin to round the terrain's middle.
func _shift(offset: Vector2) -> void:
	if offset == Vector2.ZERO:
		return
	for key: String in ["verge", "road"]:
		var rect: Rect2 = layout[key]
		layout[key] = Rect2(rect.position + offset, rect.size)
	var walks: Array = layout["sidewalks"]
	for index: int in walks.size():
		walks[index] = Rect2(
			(walks[index] as Rect2).position + offset, (walks[index] as Rect2).size
		)
	for lot: Dictionary in layout["lots"]:
		for key: String in ["rect", "house", "backyard"]:
			var rect: Rect2 = lot[key]
			lot[key] = Rect2(rect.position + offset, rect.size)


## A lot's crawlspace, house and garden, in the Lots node.
func _add_lot(lots_node: Node, index: int, lot: Dictionary) -> void:
	var plan: HousePlan = lot["plan"]
	var house_rect: Rect2 = lot["house"]
	var home: bool = lot["home"]
	var scale_value: float = STRUCTURE_SCALE
	var crawlspace := CrawlspaceBuilder.new()
	crawlspace.name = "Lot%dCrawlspace" % (index + 1)
	crawlspace.terrain_path = ^"../../TerrainWorld"
	crawlspace.structure_scale = scale_value
	crawlspace.region = house_rect
	crawlspace.storm = false
	crawlspace.open_wall = 3
	crawlspace.floor_gap = true
	crawlspace.debris_seed = 7 + index * 104729
	crawlspace.floor_gap_near = house_rect.position.y + plan.gap_along * scale_value
	# Within the living room's stretch of the back wall, clear of its walls.
	var living: Rect2 = plan.inner_rect(plan.living_rect()).grow(-0.2)
	crawlspace.floor_gap_span = (
		Vector2(living.position.y, living.end.y) * scale_value + Vector2.ONE * house_rect.position.y
	)
	lots_node.add_child(crawlspace)
	var house := HouseBuilder.new()
	house.name = "Lot%dHouse" % (index + 1)
	house.crawlspace_path = NodePath("../" + String(crawlspace.name))
	house.use_plan(plan, lot["seed"])
	house.terrarium = home
	lots_node.add_child(house)
	var garden := GardenBuilder.new()
	garden.name = "Lot%dGarden" % (index + 1)
	garden.terrain_path = ^"../../TerrainWorld"
	garden.structure_scale = scale_value
	garden.region = lot["rect"]
	garden.house_wall = 2
	garden.house_footprint = house_rect
	garden.backyard = lot["backyard"]
	garden.home = home
	garden.fuel_label = "garden" if home else "garden_%d" % (index + 1)
	garden.garden_seed = 11 + index * 7919
	var clear: Array[Rect2] = []
	for stairs: Rect2 in HouseBuilder.stairs_rects(plan, house_rect, scale_value):
		clear.append(stairs.grow(0.2 * scale_value))
	garden.keep_clear = clear
	lots_node.add_child(garden)


## Walls round the map's edge, from under the ground to well over the sky: bugs stay on it.
func _wall_the_edge(terrain: OpenTerrain) -> void:
	var extents: Vector3 = Vector3(
		terrain.chunks_x * terrain.chunk_size,
		terrain.chunks_y * terrain.chunk_size,
		terrain.chunks_z * terrain.chunk_size
	)
	var middle: Vector3 = terrain.global_position
	var bottom: float = middle.y - extents.y * 0.5
	var top: float = terrain.get_surface_datum_y() + EDGE_HEIGHT * STRUCTURE_SCALE
	var inset: float = EDGE_INSET * STRUCTURE_SCALE
	var thick: float = 2.0
	var half := Vector2(extents.x * 0.5 - inset, extents.z * 0.5 - inset)
	var walls: Array = [
		[Vector3(middle.x - half.x, 0.0, middle.z), Vector3(thick, 0.0, half.y * 2.0)],
		[Vector3(middle.x + half.x, 0.0, middle.z), Vector3(thick, 0.0, half.y * 2.0)],
		[Vector3(middle.x, 0.0, middle.z - half.y), Vector3(half.x * 2.0, 0.0, thick)],
		[Vector3(middle.x, 0.0, middle.z + half.y), Vector3(half.x * 2.0, 0.0, thick)],
	]
	for wall: Array in walls:
		var body := StaticBody3D.new()
		body.name = "EdgeWall"
		body.collision_layer = MapInfo.STRUCTURE_LAYER
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var size: Vector3 = wall[1]
		size.y = top - bottom
		box.size = size
		shape.shape = box
		body.add_child(shape)
		var at: Vector3 = wall[0]
		at.y = (top + bottom) * 0.5
		body.position = at
		add_child(body)
