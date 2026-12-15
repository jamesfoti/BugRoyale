class_name GardenBuilder
extends Node3D
## Builds a backyard vegetable garden over an OpenTerrain lawn: raised beds (galvanised with
## rounded ends, or square timber, brick or stone ones, as the seed rolls the garden's style, at
## the heights they are sold in), filled with soil and planted with lettuce, bush beans, peppers
## and marigolds; wire arch panels and obelisks in the beds; what else a backyard has
## (GardenFeatures: a shed, compost bins, a patio, a rain barrel, borders, a path, a birdbath, a
## bench, pots; GardenExtras: arches, a vegetable patch, a gazebo, a tree, statues, a porch bed,
## a playhouse, a paddling pool, a pond, string lights, vines, a hose, a dug patch and a wild
## corner; GardenDressing draws their canopies, chicken wire, cages and lights), each game its
## own; grass tufts across the lawn; and a house, a chain-link fence and trees for scenery.
##
## Every size here is a real-world metre, built at structure_scale times that while the bugs
## stay their own size (like the crawlspace). At the default 80 a 17-inch bed is a 34 m
## wall: climb it (hold forward into it) to reach the soil and the plants on top.
## A bed's wall and its soil are the terrain's own (solids handed over before its first build):
## they dig like the ground, the wall as sheet metal, and ground probes, spawns and the minimap
## treat a bed top as ground.

enum Plant { LETTUCE, RED_LETTUCE, BEAN, PEPPER, MARIGOLD, GRASS, VINE, LILY, WEED }
enum Trellis { NONE, ARCHES, OBELISK }
## What a bed's wall is made of.
enum BedWall { METAL, TIMBER, BRICK, STONE }

## Bed wall finishes, after the Birdies Garden Products range (Colorbond names in brackets):
## Zincalume (Aluzinc), Merino (Paperbark / Light Clay), Mist Green (Pale Eucalypt),
## Slate Grey (Woodland Grey) and Monolith (Monument).
const BED_FINISHES: Dictionary = {
	"Zincalume": Color(0.78, 0.8, 0.8),
	"Merino": Color(0.8, 0.76, 0.66),
	"Mist Green": Color(0.49, 0.6, 0.53),
	"Slate Grey": Color(0.31, 0.33, 0.31),
	"Monolith": Color(0.2, 0.24, 0.26),
}
## The garden's style, rolled once: which walls its beds have (a mix draws each bed's).
const BED_STYLES: Array[Array] = [
	[BedWall.METAL],
	[BedWall.METAL],
	[BedWall.TIMBER],
	[BedWall.BRICK],
	[BedWall.STONE],
	[BedWall.METAL, BedWall.TIMBER, BedWall.BRICK, BedWall.STONE],
]
## Each wall: how thick (real metres), the heights its beds come in, what it digs as and its
## colours (a galvanised bed takes its finish from BED_FINISHES instead). A round bed is always
## galvanised.
const BED_WALLS: Dictionary = {
	BedWall.METAL:
	{
		"thickness": 0.0375,
		"heights": [0.43, 0.43, 0.73],
		"material": TerrainMaterials.Kind.SHEET_METAL,
		"colors": [],
	},
	BedWall.TIMBER:
	{
		"thickness": 0.05,
		"heights": [0.28, 0.43, 0.6],
		"material": TerrainMaterials.Kind.WOOD,
		"colors": [Color(0.6, 0.42, 0.28), Color(0.5, 0.36, 0.25), Color(0.62, 0.55, 0.45)],
	},
	BedWall.BRICK:
	{
		"thickness": 0.11,
		"heights": [0.43, 0.6, 0.75],
		"material": TerrainMaterials.Kind.BRICK,
		"colors": [Color(0.6, 0.3, 0.22), Color(0.66, 0.42, 0.3)],
	},
	BedWall.STONE:
	{
		"thickness": 0.11,
		"heights": [0.35, 0.5],
		"material": TerrainMaterials.Kind.STONE,
		"colors": [Color(0.66, 0.63, 0.56), Color(0.55, 0.53, 0.5)],
	},
}
const SOIL_COLOR := Color(0.22, 0.16, 0.11)
const WIRE_COLOR := Color(0.09, 0.09, 0.09)
const GRASS_COLOR := Color(0.42, 0.66, 0.26)
const SIDING_COLOR := Color(0.82, 0.8, 0.74)
const ROOF_COLOR := Color(0.32, 0.3, 0.28)
const WINDOW_COLOR := Color(0.18, 0.24, 0.34)
const BARK_COLOR := Color(0.36, 0.28, 0.2)
const CANOPY_COLORS: Array[Color] = [
	Color(0.25, 0.48, 0.2), Color(0.32, 0.56, 0.24), Color(0.2, 0.42, 0.18)
]
const FENCE_COLOR := Color(0.55, 0.57, 0.58)
## The fence, in real metres: its height, its posts' radius and how far apart they stand.
const FENCE_HEIGHT: float = 1.2
const FENCE_POST_RADIUS: float = 0.03
const FENCE_POST_SPACING: float = 3.0
## Chain-link fabric: diamonds of wire, cut out between them. See shaders/chain_link.gdshader.
const CHAIN_LINK_SHADER: Shader = preload("res://shaders/chain_link.gdshader")
## Metres under a plant's base that must be solid ground for it to stand (grass is not
## planted over a hole the caves cut, and a dig clears what it leaves over air), and how far
## past a dig's radius the plants are looked at.
const GROUND_PROBE: float = 0.5
const PLANT_CLEAR_MARGIN: float = 1.0
## The cells (world metres) the drawn plants are filed in by where they stand, so a dig looks
## only at the plants round it, not at every tuft in the yard.
const PLANT_CELL: float = 8.0
## Past the full-detail ring, one plant in FAR_PLANT_EVERY is drawn, FAR_PLANT_SCALE times its
## size so the thinner lot still covers the ground (TiledMultiMesh's far tiles).
const FAR_PLANT_EVERY: int = 3
const FAR_PLANT_SCALE: float = 1.6
## How far inside the edge of the dirt the chain-link stands, in real metres.
const FENCE_INSET: float = 0.5
## A backyard tree's canopy balls: how far from the top of the trunk each sits at most
## (sideways), and their largest radius, in real metres. Together, how far a tree reaches.
const CANOPY_SPREAD: float = 1.6
const CANOPY_RADIUS_MAX: float = 3.0
## How far a tree's canopy stays from the house's wall line, in real metres: past the eaves.
const HOUSE_CLEARANCE: float = 0.5
## A burnt plant: its colour, and what is left of its shape (across, up, across).
const CHAR_COLOR := Color(0.07, 0.06, 0.05)
const CHARRED_SHAPE := Vector3(0.8, 0.3, 0.8)
## The fuel grid's cells, in real metres (about a fire's reach).
const FUEL_CELL: float = 0.4
## A bed wall's thickness (its rim, which the soil keeps inside), in real metres: sheet metal
## is a millimetre, but the terrain's voxels need a few to hold a wall; and how far the soil
## sits below the rim.
const RIM_LIP: float = 0.0375
const SOIL_DROP: float = 0.06
## Straight segments in each rounded end of a bed's outline.
const END_SEGMENTS: int = 14

## Spacing between beds, as a gardener keeps it, in real metres: every bed has a path at least
## 3 ft wide (BED_AISLE) on two of its sides, and at least 1 ft (BED_GAP) to its neighbours on
## the other two. A side facing the fence (or the house) has no bed beyond it.
const BED_AISLE: float = 0.9144
const BED_GAP: float = 0.3048

## What grows in a bed: each plant's share of the planting grid, how far apart they stand
## (real metres), and whether it climbs (a wide bed of climbers gets arches). Every game plants
## the first BED_STAPLES of these somewhere; the rest of the beds draw from all of them.
const BED_CROPS: Array[Dictionary] = [
	{"plants": {Plant.BEAN: 0.85, Plant.MARIGOLD: 0.15}, "spacing": 0.17, "climbs": true},
	{
		"plants": {Plant.LETTUCE: 0.55, Plant.RED_LETTUCE: 0.3, Plant.MARIGOLD: 0.15},
		"spacing": 0.22,
		"climbs": false
	},
	{"plants": {Plant.PEPPER: 0.75, Plant.MARIGOLD: 0.25}, "spacing": 0.27, "climbs": false},
	{"plants": {Plant.LETTUCE: 0.5, Plant.RED_LETTUCE: 0.5}, "spacing": 0.21, "climbs": false},
	{"plants": {Plant.BEAN: 1.0}, "spacing": 0.17, "climbs": true},
	{"plants": {Plant.PEPPER: 0.7, Plant.MARIGOLD: 0.3}, "spacing": 0.27, "climbs": false},
]
const BED_STAPLES: int = 3
## Bed sizes, in real metres, as raised beds are sold: a long bed's widths and lengths (at
## least half as long again as it is wide), and a round bed's across.
const BED_WIDTHS: Array[float] = [0.6, 0.9, 1.2]
const BED_LENGTHS: Array[float] = [1.5, 1.8, 2.0, 2.4, 3.0]
const ROUND_BED_SIZES: Array[float] = [0.9, 1.2]
const ROUND_BED_CHANCE: float = 0.3
## How many beds a game tries for, how many tries it spends, and how far in from the fence a
## bed stands at least (real metres).
const BED_COUNT_MIN: int = 5
const BED_COUNT_MAX: int = 9
const BED_TRIES: int = 400
## A lot round a house: beds keep this far (real metres) from its walls, a path round it, and a
## lot bigger than the yard the counts are for (BED_AREA square metres) gets more of them, up
## to BED_COUNT_SCALE_MAX times.
const BED_HOUSE_CLEAR: float = 0.9
const BED_AREA: float = 41.0
const BED_COUNT_SCALE_MAX: float = 2.0
const BED_FENCE_MARGIN: float = 0.15
## The share of beds set beside one already down (end to end, or across a path, lined up on an
## edge or the middle), so rows and pairs form; the rest go anywhere.
const BED_BESIDE_CHANCE: float = 0.65
## Bed centres snap to this (real metres): beds that line up, line up exactly.
const BED_SNAP: float = 0.05
## A round bed has an obelisk this often; a wide bed of climbers (BED_ARCH_WIDTH or more) arches.
const OBELISK_CHANCE: float = 0.7
const BED_ARCH_WIDTH: float = 0.9
## Backyard trees beyond the fence: how many, how far out past the fence (real metres), and
## how far apart their trunks stand at least.
const TREE_COUNT_MIN: int = 4
const TREE_COUNT_MAX: int = 7
const TREE_REACH_MIN: float = 2.0
const TREE_REACH_MAX: float = 7.0
const TREE_SPACING: float = 2.5
## Round a whole lot: how far a trunk stands from the fence, and from a bed's edge.
const TREE_FENCE_CLEAR: float = 0.4
const TREE_BED_CLEAR: float = 0.8
## How far the scenery house (the garden map's, beyond the -x fence) may slide along that
## side from the middle, in real metres.
const HOUSE_SLIDE: float = 1.5
## The region grass_tufts is for, in square world metres (the backyard's yard as it was).
const TUFT_AREA: float = 512.0 * 512.0

@export var terrain_path: NodePath = ^"../TerrainWorld"
## World metres per real metre.
@export_range(1.0, 200.0, 1.0) var structure_scale: float = 80.0
## Bed wall height in real metres (a 17-inch bed).
@export var bed_height: float = 0.43
## Grass tufts scattered over the lawn: this many on the whole garden map, or on a region of
## TUFT_AREA (more on a bigger one, so a lawn is as thick wherever it is).
@export var grass_tufts: int = 3000
## Give each bed a random finish from the Birdies range. Off: every bed is Zincalume.
@export var random_bed_finishes: bool = true
## Lawn ground. Replaces the terrain's material when the scene left it on the planet shader,
## which colours flat ground by distance from the origin and turns a backyard to rock.
@export var lawn_material: Material = preload("res://materials/garden_lawn.tres")
@export var garden_seed: int = 11
## The yard in world x/z. Empty: the whole terrain (the garden map). The backyard shares its
## terrain with the house's crawlspace beside the yard.
@export var region: Rect2 = Rect2()
## The side of the yard the house itself stands on (0/1: -z/+z, 2/3: -x/+x; -1: none, a house
## for scenery beyond the -x fence). No fence there, and play reaches on past it to the edge of
## the dirt, under the house.
@export_range(-1, 3, 1) var house_wall: int = -1

## The house standing on the lot, in world x/z (the backyard's HouseBuilder sets it, with the
## region the whole lot): beds, grass and trees go all round it and keep off it, and a game
## starts on one of its four sides. Empty: the yard is the region, beside the house or not.
var house_footprint: Rect2 = Rect2()
## Ground nothing is planted on (world x/z): the house's steps. Beds, grass and trees keep off.
var keep_clear: Array[Rect2] = []
var _terrain: OpenTerrain
var _center: Vector3
var _half: Vector3
var _s: float = 80.0
var _rng := RandomNumberGenerator.new()
## Finish name per bed, dealt by _deal_finishes.
var _finishes: Array[String] = []
var _materials: Dictionary = {}
## Plant kind -> {"mesh": ArrayMesh, "transforms": Array[Transform3D], "colors": Array[Color]}.
var _plantings: Dictionary = {}
## The far plants' material (TiledMultiMesh's far tiles), a copy of the near plants'.
var _far_plant_material: Material
## Every plant drawn: [MultiMesh, transforms] per kind, so a dig can clear the ones it leaves
## hanging (_on_brush_applied).
var _drawn_plants: Array = []
## The drawn plants by cell (PLANT_CELL): Vector2i -> Array of drawn_index << 32 | index.
var _plant_cells: Dictionary = {}
## Bed footprints in world space, for keeping lawn grass out: {"center": Vector3, "length", "width",
## "along_z"}.
var _footprints: Array[Dictionary] = []
var _built: bool = false
## This game's beds (see lay_out_beds), in real metres from the garden's centre, and the seed
## everything here grows from: laid out once, before the terrain builds, so the soil under each
## bed is in its first build.
var _beds: Array[Dictionary] = []
## This game's other features (GardenFeatures), laid out with the beds, and their footprints.
var _features: Array[Dictionary] = []
var _feature_rects: Array[Rect2] = []
var _seed_value: int = 0
var _laid_out: bool = false
## The highest fence post's head (world y), once _fence_solids has run.
var _fence_top: float = -INF
## The open ground a game starts on (get_open_rect), picked once.
var _open_rect: Rect2 = Rect2()
## Every plant and grass tuft as fuel for fire (FireSystem): keyed Vector2i(drawn, instance).
## The keys burnt, for the save.
var _fuel: FuelGrid
var _burnt: Array = []


func _ready() -> void:
	add_to_group("map_ceiling")
	add_to_group("map_bounds")
	add_to_group("garden")
	add_to_group(FireSystem.FUEL_GROUP)
	_lay_lawn()
	_fill_beds()
	call_deferred("build")


## Give the terrain the lawn material before its deferred first build, unless the scene set
## a ground material of its own.
func _lay_lawn() -> void:
	var terrain: OpenTerrain = get_node_or_null(terrain_path) as OpenTerrain
	if terrain == null or lawn_material == null:
		return
	if terrain.terrain_material == null:
		terrain.terrain_material = lawn_material


## The soil in every bed is terrain: a stadium of solid ground inside each wall, from under
## the lawn up to the soil line, so the beds dig and build like the lawn; and under each bed a
## footing of the map's own ground from bedrock up, so it stands on solid ground whatever the
## underside would have put there. Registered before the terrain's deferred first build so
## they cost no second rebuild.
func _fill_beds() -> void:
	var terrain: OpenTerrain = get_node_or_null(terrain_path) as OpenTerrain
	if terrain == null:
		return
	_terrain = terrain
	_s = structure_scale
	_frame(terrain)
	_seed_value = garden_seed + int(terrain.noise_seed)
	if LoadingScreen.last_terrain_seed == 0:
		_seed_value += randi() % 1000000
	var layout_rng := RandomNumberGenerator.new()
	layout_rng.seed = _seed_value
	var feature_rng := RandomNumberGenerator.new()
	feature_rng.seed = _seed_value + 11
	var house: Rect2 = _house_local()
	_features = GardenFeatures.lay_out(
		feature_rng, _bed_yard(), house, _steps_local(), _feature_fits
	)
	_beds = lay_out_beds(layout_rng, _bed_yard(), _bed_open, _bed_count_scale())
	var taken: Array[Rect2] = GardenFeatures.footprints(_features)
	var bed_rects: Array[Rect2] = []
	for bed: Dictionary in _beds:
		bed_rects.append(bed_rect(bed))
	taken.append_array(bed_rects)
	_features.append_array(
		GardenFeatures.lay_out_after(
			feature_rng, _bed_yard(), house, _feature_fits, taken, _features, bed_rects
		)
	)
	_laid_out = true
	# The finishes, dealt now for the walls (build deals the same deck again, from the same seed).
	_rng.seed = _seed_value + 1
	_deal_finishes()
	var solids: Array[Dictionary] = []
	var footings: Array[Dictionary] = []
	var rim: float = RIM_LIP * _s
	var lap: float = TerrainStructures.overlap(terrain)
	for index: int in _beds.size():
		var footprint: Dictionary = _bed_footprint(_beds[index])
		var base: Vector3 = footprint["center"]
		var height: float = float(footprint["height"])
		var soil_top: float = (height - SOIL_DROP) * _s
		if bool(footprint["square"]):
			solids.append_array(_square_bed_solids(_beds[index], footprint, lap))
			footings.append(_bed_footing(terrain, footprint))
			continue
		# The wall: a hollow stadium of sheet metal in the bed's finish, from a little under its
		# base (so it meets the dirt everywhere) up to the rim. It goes first: the first solid at
		# a point gives the tint and the material, and the soil reaches into it.
		var finish: Color = BED_FINISHES[_finishes[index % _finishes.size()]]
		finish.a = 0.0
		(
			solids
			. append(
				{
					"center": base + Vector3.DOWN * 0.5,
					"half_length": float(footprint["length"]) * 0.5,
					"radius": float(footprint["width"]) * 0.5,
					"height": height * _s + 0.5,
					"along_z": footprint["along_z"],
					"shell": rim,
					"material": TerrainMaterials.Kind.SHEET_METAL,
					"tint": finish,
				}
			)
		)
		# The soil, up to just under the rim and a little into the wall all round; buried a few
		# metres under the wall's base so it joins the lawn.
		var tint: Color = SOIL_COLOR
		tint.a = 0.0
		(
			solids
			. append(
				{
					"center": base + Vector3.DOWN * 2.0,
					"half_length": float(footprint["length"]) * 0.5 - rim + lap,
					"radius": float(footprint["width"]) * 0.5 - rim + lap,
					"height": soil_top + 2.0,
					"along_z": footprint["along_z"],
					"tint": tint,
				}
			)
		)
		# The footing reaches the lowest lawn under the bed, into the soil above it. It goes in
		# after the soil: the first solid at a point gives the tint, and the overlap is soil.
		footings.append(_bed_footing(terrain, footprint))
	solids.append_array(footings)
	var top: float = _fence_top
	for feature: Dictionary in _features:
		for piece: Dictionary in GardenFeatures.solids(feature, _center, _s, _dirt_height_at, lap):
			solids.append(piece)
			top = maxf(top, _solid_top(piece))
	solids.append_array(_fence_solids())
	top = maxf(top, _fence_top)
	# The posts (and a shed's ridge) stand taller than the room a map keeps over its surface.
	TerrainStructures.make_room_above(
		terrain, top - terrain.get_surface_datum_y() + TerrainStructures.overlap(terrain)
	)
	# Added to what is there: the house's crawlspace may share the terrain.
	terrain.solids = terrain.solids + solids


## A square bed's wall (a frame of its material, hollow inside) and its soil.
func _square_bed_solids(bed: Dictionary, footprint: Dictionary, lap: float) -> Array[Dictionary]:
	var base: Vector3 = footprint["center"]
	var height: float = float(footprint["height"]) * _s
	var walls: Dictionary = BED_WALLS[int(bed["wall"])]
	var thickness: float = float(walls["thickness"]) * _s
	var size: Vector2 = _world_size(footprint)
	var outer := Rect2(Vector2(base.x, base.z) - size * 0.5, size)
	var inner: Rect2 = outer.grow(-thickness)
	var bottom: float = base.y - 0.5
	var color: Color = bed["color"] if bed.get("color") != null else SOIL_COLOR
	var wall: Dictionary = TerrainStructures.box(
		Vector3(outer.size.x, height + 0.5, outer.size.y),
		Vector3(outer.get_center().x, bottom + (height + 0.5) * 0.5, outer.get_center().y),
		walls["material"],
		color
	)
	wall["holes"] = [
		AABB(
			Vector3(inner.position.x, bottom - 10.0, inner.position.y),
			Vector3(inner.size.x, height + 30.0, inner.size.y)
		)
	]
	var soil_top: float = base.y + (float(footprint["height"]) - SOIL_DROP) * _s
	var soil_area: Rect2 = inner.grow(lap)
	var soil: Dictionary = TerrainStructures.box(
		Vector3(soil_area.size.x, soil_top - (base.y - 2.0), soil_area.size.y),
		Vector3(
			soil_area.get_center().x, (soil_top + base.y - 2.0) * 0.5, soil_area.get_center().y
		),
		TerrainMaterials.Kind.NATURAL,
		SOIL_COLOR
	)
	soil.erase("material")
	return [wall, soil]


## The ground under a bed from bedrock up to its base.
func _bed_footing(terrain: OpenTerrain, footprint: Dictionary) -> Dictionary:
	var base: Vector3 = footprint["center"]
	var along_z: bool = bool(footprint["along_z"])
	var half_length: float = float(footprint["length"]) * 0.5
	var half_width: float = float(footprint["width"]) * 0.5
	return terrain.footing(
		base,
		half_width if along_z else half_length,
		half_length if along_z else half_width,
		base.y + 0.4
	)


## A bed's size from above in world metres (x, z).
static func _world_size(footprint: Dictionary) -> Vector2:
	var length: float = footprint["length"]
	var width: float = footprint["width"]
	return Vector2(width, length) if bool(footprint["along_z"]) else Vector2(length, width)


## How high a solid reaches (world y).
static func _solid_top(piece: Dictionary) -> float:
	var center: Vector3 = piece["center"]
	if piece.has("half_extents"):
		return center.y + (piece["half_extents"] as Vector3).y
	return center.y + float(piece.get("height", 0.0))


func _dirt_height_at(point: Vector3) -> float:
	return _dirt_height(point)


## The house's footprint in the garden's frame (real metres from its centre); empty without one.
func _house_local() -> Rect2:
	if not _surrounds_house():
		return Rect2()
	return Rect2(
		(house_footprint.position - Vector2(_center.x, _center.z)) / _s, house_footprint.size / _s
	)


## The ground kept clear before the house's doors (its steps), in the garden's frame.
func _steps_local() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for clear: Rect2 in keep_clear:
		out.append(Rect2((clear.position - Vector2(_center.x, _center.z)) / _s, clear.size / _s))
	return out


## Whether a feature (garden frame) may stand there: in the yard, off the house and its steps,
## out of the water. A patio or a barrel may stand right by the house's wall.
func _feature_fits(rect: Rect2) -> bool:
	if not _bed_yard().encloses(rect):
		return false
	var house: Rect2 = _house_local()
	if house.has_area() and rect.intersects(house):
		return false
	for step: Rect2 in _steps_local():
		if rect.intersects(step.grow(0.2)):
			return false
	return _bed_stays_dry(rect)


## Whether a bed may stand there: as _bed_fits, and clear of the features.
func _bed_open(rect: Rect2) -> bool:
	return _bed_fits(rect) and not GardenFeatures.crowds(_features, rect, BED_GAP)


## Whether a point (world x/z) stands on a feature (grown by `grow` world metres).
func _on_feature(spot: Vector3, grow: float) -> bool:
	var local := Vector2((spot.x - _center.x) / _s, (spot.z - _center.z) / _s)
	for rect: Rect2 in _feature_rects:
		if rect.grow(grow / _s).has_point(local):
			return true
	return false


## The yard's centre (on the terrain's surface datum) and half its size: the region, or the
## whole terrain.
func _frame(terrain: OpenTerrain) -> void:
	_center = terrain.global_position
	_center.y = terrain.get_surface_datum_y()
	_half = terrain.get_world_extents() * 0.5
	if region.has_area():
		var middle: Vector2 = region.get_center()
		_center.x = middle.x
		_center.z = middle.y
		_half.x = region.size.x * 0.5
		_half.z = region.size.y * 0.5


## The ground a bed covers, seen from above, in real metres from the garden's centre (x, z).
static func bed_rect(bed: Dictionary) -> Rect2:
	var length: float = float(bed["length"])
	var width: float = float(bed["width"])
	var size := Vector2(width, length) if bool(bed["along_z"]) else Vector2(length, width)
	return Rect2((bed["center"] as Vector2) - size * 0.5, size)


## This game's beds inside a yard (real metres from the garden's centre): five to nine, set
## down one at a time where each bed, the new one with them, keeps the gardener's spacing
## (keeps_bed_spacing) and `is_open` (a Callable taking the bed's Rect2, when given) allows.
## The staple crops go in first, so every game grows them.
static func lay_out_beds(
	rng: RandomNumberGenerator,
	yard: Rect2,
	is_open: Callable = Callable(),
	count_scale: float = 1.0
) -> Array[Dictionary]:
	var beds: Array[Dictionary] = []
	var rects: Array[Rect2] = []
	var style: Array = BED_STYLES[rng.randi_range(0, BED_STYLES.size() - 1)]
	var target: int = roundi(rng.randi_range(BED_COUNT_MIN, BED_COUNT_MAX) * count_scale)
	var staples: Array[int] = []
	for crop: int in BED_STAPLES:
		staples.insert(rng.randi_range(0, staples.size()), crop)
	var tries: int = 0
	while beds.size() < target and tries < roundi(BED_TRIES * count_scale):
		tries += 1
		var crop: int = (
			staples[beds.size()]
			if beds.size() < staples.size()
			else rng.randi_range(0, BED_CROPS.size() - 1)
		)
		var bed: Dictionary = _random_bed(rng, crop, rects, yard, style)
		var rect: Rect2 = bed_rect(bed)
		if not yard.encloses(rect):
			continue
		var with_it: Array[Rect2] = rects.duplicate()
		with_it.append(rect)
		if not keeps_bed_spacing(with_it):
			continue
		if is_open.is_valid() and not bool(is_open.call(rect)):
			continue
		beds.append(bed)
		rects.append(rect)
	return beds


## Whether beds (their rects from above) are spaced as a gardener keeps them: every two at
## least BED_GAP apart, and every bed with no other bed within BED_AISLE in front of at least
## two of its sides. A bed that is off to one side diagonally counts against the side it is
## further out from.
static func keeps_bed_spacing(rects: Array[Rect2]) -> bool:
	for index: int in rects.size():
		var rect: Rect2 = rects[index]
		var blocked: Array[bool] = [false, false, false, false]
		for other_index: int in rects.size():
			if other_index == index:
				continue
			var other: Rect2 = rects[other_index]
			var gap := Vector2(
				maxf(other.position.x - rect.end.x, rect.position.x - other.end.x),
				maxf(other.position.y - rect.end.y, rect.position.y - other.end.y)
			)
			if Vector2(maxf(gap.x, 0.0), maxf(gap.y, 0.0)).length() < BED_GAP:
				return false
			if gap.x >= BED_AISLE or gap.y >= BED_AISLE:
				continue
			if gap.x >= gap.y:
				blocked[0 if other.end.x <= rect.position.x else 1] = true
			else:
				blocked[2 if other.end.y <= rect.position.y else 3] = true
		if blocked.count(false) < 2:
			return false
	return true


## A bed of a crop: a random size and way round, beside a bed already down or anywhere in the
## yard, and the trellis that suits it.
static func _random_bed(
	rng: RandomNumberGenerator, crop: int, rects: Array[Rect2], yard: Rect2, style: Array = []
) -> Dictionary:
	var round_bed: bool = rng.randf() < ROUND_BED_CHANCE
	var width: float = 0.0
	var length: float = 0.0
	if round_bed:
		width = ROUND_BED_SIZES[rng.randi_range(0, ROUND_BED_SIZES.size() - 1)]
		length = width
	else:
		width = BED_WIDTHS[rng.randi_range(0, BED_WIDTHS.size() - 1)]
		var lengths: Array[float] = []
		for candidate: float in BED_LENGTHS:
			if candidate >= width * 1.5:
				lengths.append(candidate)
		length = lengths[rng.randi_range(0, lengths.size() - 1)]
	var along_z: bool = rng.randf() < 0.5
	var size := Vector2(width, length) if along_z else Vector2(length, width)
	var center := Vector2(
		rng.randf_range(yard.position.x + size.x * 0.5, yard.end.x - size.x * 0.5),
		rng.randf_range(yard.position.y + size.y * 0.5, yard.end.y - size.y * 0.5)
	)
	if not rects.is_empty() and rng.randf() < BED_BESIDE_CHANCE:
		center = _beside(rng, rects[rng.randi_range(0, rects.size() - 1)], size)
	center = (center / BED_SNAP).round() * BED_SNAP
	var recipe: Dictionary = BED_CROPS[crop]
	var wall: int = BedWall.METAL
	if not round_bed and not style.is_empty():
		wall = int(style[rng.randi_range(0, style.size() - 1)])
	var walls: Dictionary = BED_WALLS[wall]
	var heights: Array = walls["heights"]
	var colors: Array = walls["colors"]
	var trellis: int = Trellis.NONE
	if round_bed and rng.randf() < OBELISK_CHANCE:
		trellis = Trellis.OBELISK
	elif not round_bed and bool(recipe["climbs"]) and width >= BED_ARCH_WIDTH:
		trellis = Trellis.ARCHES
	return {
		"center": center,
		"length": length,
		"width": width,
		"along_z": along_z,
		"trellis": trellis,
		"plants": recipe["plants"],
		"spacing": recipe["spacing"],
		"wall": wall,
		"height": float(heights[rng.randi_range(0, heights.size() - 1)]),
		"color": colors[rng.randi_range(0, colors.size() - 1)] if not colors.is_empty() else null,
	}


## Where a bed of a size goes beside another: off one of its sides by a foot or a path (and a
## little more), lined up with its near edge, its far edge or its middle.
static func _beside(rng: RandomNumberGenerator, anchor: Rect2, size: Vector2) -> Vector2:
	var gap: float = (BED_GAP if rng.randf() < 0.5 else BED_AISLE) + rng.randf_range(0.0, 0.25)
	var side: int = rng.randi_range(0, 3)
	var axis: int = 0 if side < 2 else 1
	var across: int = 1 - axis
	var center := Vector2.ZERO
	if side == 0 or side == 2:
		center[axis] = anchor.position[axis] - gap - size[axis] * 0.5
	else:
		center[axis] = anchor.end[axis] + gap + size[axis] * 0.5
	match rng.randi_range(0, 2):
		0:
			center[across] = anchor.position[across] + size[across] * 0.5
		1:
			center[across] = anchor.end[across] - size[across] * 0.5
		_:
			center[across] = anchor.get_center()[across]
	return center


## The yard the beds stand in, in real metres from the garden's centre: inside the fence (or
## the house's wall) by BED_FENCE_MARGIN.
func _bed_yard() -> Rect2:
	var fence: AABB = _yard_box()
	var yard := Rect2(
		(fence.position.x - _center.x) / _s,
		(fence.position.z - _center.z) / _s,
		fence.size.x / _s,
		fence.size.z / _s
	)
	return yard.grow(-BED_FENCE_MARGIN)


## Whether a bed (real metres from the garden's centre) may stand there: out of the water, and
## round a house, clear of it by the path.
func _bed_fits(rect: Rect2) -> bool:
	if _surrounds_house():
		var house := Rect2(
			(house_footprint.position - Vector2(_center.x, _center.z)) / _s,
			house_footprint.size / _s
		)
		if rect.intersects(house.grow(BED_HOUSE_CLEAR)):
			return false
	for clear: Rect2 in keep_clear:
		var kept := Rect2((clear.position - Vector2(_center.x, _center.z)) / _s, clear.size / _s)
		if rect.intersects(kept.grow(BED_HOUSE_CLEAR)):
			return false
	return _bed_stays_dry(rect)


## Whether a point (world x/z) is on ground kept clear of planting.
func _kept_clear(at: Vector2) -> bool:
	for clear: Rect2 in keep_clear:
		if clear.has_point(at):
			return true
	return false


## How many times the usual number of beds this garden gets: more on a lot round a house.
func _bed_count_scale() -> float:
	if not _surrounds_house():
		return 1.0
	var area: float = (region.get_area() - house_footprint.get_area()) / (_s * _s)
	return clampf(area / BED_AREA, 1.0, BED_COUNT_SCALE_MAX)


## Whether the garden is a lot with the house standing on it (house_footprint).
func _surrounds_house() -> bool:
	return house_footprint.has_area() and region.has_area()


## Whether a bed's ground (real metres from the garden's centre) is out of the ponds and the
## streams: its middle and its corners.
func _bed_stays_dry(rect: Rect2) -> bool:
	var points: Array[Vector2] = [
		rect.get_center(),
		rect.position,
		rect.end,
		Vector2(rect.position.x, rect.end.y),
		Vector2(rect.end.x, rect.position.y),
	]
	for point: Vector2 in points:
		var ground := Vector3(_center.x + point.x * _s, 0.0, _center.z + point.y * _s)
		ground.y = _dirt_height(ground)
		if _in_water(ground):
			return false
	return true


## Where a bed stands: its centre on the lowest dirt under its footprint, sunk a little, so
## no gap shows at the high side of a slope; its length and width in world metres.
func _bed_footprint(bed: Dictionary) -> Dictionary:
	var length: float = float(bed["length"]) * _s
	var width: float = float(bed["width"]) * _s
	var along_z: bool = bool(bed["along_z"])
	var center2: Vector2 = bed["center"] as Vector2
	var center := Vector3(_center.x + center2.x * _s, 0.0, _center.z + center2.y * _s)
	var base_y: float = INF
	var outline: Dictionary = _stadium(length, width)
	for point: Vector2 in outline["points"]:
		var world: Vector3 = center + _bed_local_to_world(Vector3(point.x, 0.0, point.y), along_z)
		base_y = minf(base_y, _dirt_height(world))
	var square: bool = int(bed.get("wall", BedWall.METAL)) != BedWall.METAL
	if square:
		var size := Vector2(width, length) if along_z else Vector2(length, width)
		for corner: Vector2 in [
			Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)
		]:
			base_y = minf(
				base_y, _dirt_height(center + Vector3(corner.x * size.x, 0.0, corner.y * size.y))
			)
	center.y = minf(base_y, _dirt_height(center)) - 0.4
	return {
		"center": center,
		"length": length,
		"width": width,
		"along_z": along_z,
		"square": square,
		"height": float(bed.get("height", bed_height)),
		"wall": int(bed.get("wall", BedWall.METAL)),
	}


## How many beds have ground well under their base, below the soil: every one, with the
## footings in.
func _beds_on_solid_ground() -> int:
	var count: int = 0
	for footprint: Dictionary in _footprints:
		if _terrain.is_solid_at((footprint["center"] as Vector3) + Vector3.DOWN * 6.0):
			count += 1
	return count


## Open sky: flyers and the playable box reach this high (above the tallest obelisk).
func get_ceiling_y() -> float:
	return _center.y + 3.2 * _s


## The yard inside the chain-link: play, spawns and terrain edits stay in here. The dirt runs
## on past the fence so there is lawn, not void, on the other side.
func get_play_bounds() -> AABB:
	var terrain: OpenTerrain = (
		_terrain if _terrain != null else get_node_or_null(terrain_path) as OpenTerrain
	)
	if terrain == null:
		return AABB()
	var dirt_half: Vector3 = terrain.get_world_extents() * 0.5
	var dirt_center: Vector3 = terrain.global_position
	var yard: Rect2 = (
		region
		if region.has_area()
		else Rect2(
			dirt_center.x - dirt_half.x,
			dirt_center.z - dirt_half.z,
			dirt_half.x * 2.0,
			dirt_half.z * 2.0
		)
	)
	var inset: float = FENCE_INSET * structure_scale
	var low := Vector2(yard.position.x + inset, yard.position.y + inset)
	var high := Vector2(yard.end.x - inset, yard.end.y - inset)
	if house_wall >= 0:
		# With the house beside the yard, play reaches all the dirt (a metre in from its
		# edge): the fence and the foundation walls keep bugs in.
		low = Vector2(dirt_center.x - dirt_half.x + 1.0, dirt_center.z - dirt_half.z + 1.0)
		high = Vector2(dirt_center.x + dirt_half.x - 1.0, dirt_center.z + dirt_half.z - 1.0)
	return AABB(
		Vector3(low.x, dirt_center.y - dirt_half.y - 100.0, low.y),
		Vector3(high.x - low.x, dirt_half.y * 2.0 + 200.0 + 3.2 * structure_scale, high.y - low.y)
	)


func build() -> void:
	_terrain = get_node_or_null(terrain_path) as OpenTerrain
	if _terrain == null:
		push_warning("[Garden] No OpenTerrain at %s; nothing built." % terrain_path)
		return
	for child: Node in get_children():
		child.queue_free()
	_s = structure_scale
	_frame(_terrain)
	if not _laid_out:
		_fill_beds()
	# A second stream from the same seed: the beds' layout keeps the first.
	_rng.seed = _seed_value + 1
	var extents: Vector3 = _half * 2.0
	_plantings.clear()
	_drawn_plants.clear()
	_footprints.clear()

	_deal_finishes()
	var beds := Node3D.new()
	beds.name = "Beds"
	add_child(beds)
	for index: int in _beds.size():
		_build_bed(beds, _beds[index], index + 1)
	_feature_rects = GardenFeatures.footprints(_features)
	var feature_rng := RandomNumberGenerator.new()
	feature_rng.seed = _seed_value + 12
	for feature: Dictionary in _features:
		for plant: Dictionary in GardenFeatures.plants(
			feature, _center, _s, _dirt_height_at, feature_rng
		):
			var size: float = _s * float(plant["size"])
			var basis: Basis = Basis(Vector3.UP, feature_rng.randf() * TAU)
			if plant.has("normal"):
				basis = _facing_basis(plant["normal"]) * basis
			basis = basis * Basis.from_scale(Vector3.ONE * size)
			_queue_plant(
				plant["kind"] as Plant,
				Transform3D(basis, plant["at"]),
				Color.WHITE * feature_rng.randf_range(0.88, 1.0)
			)
	_commit_plantings()
	var dressing := Node3D.new()
	dressing.name = "Features"
	add_child(dressing)
	for feature: Dictionary in _features:
		GardenDressing.build(dressing, feature, _center, _s, _dirt_height_at)
	_build_lawn()
	_file_fuel()
	_file_plant_cells()
	if house_wall < 0:
		_build_house()
	_build_fence()
	_build_trees()
	_built = true
	var summary: String = (
		"[Garden] Built %.0fx%.0f m backyard at 1:%.0f: %d raised beds (%s), "
		+ "%d/%d on solid ground, %d grass tufts; %s"
	)
	print(
		(
			summary
			% [
				extents.x,
				extents.z,
				_s,
				_beds.size(),
				_bed_summary(),
				_beds_on_solid_ground(),
				_beds.size(),
				_tuft_count(),
				_feature_summary()
			]
		)
	)


## A basis whose up is `normal` (a plant growing out of a wall, its leaves facing out).
static func _facing_basis(normal: Vector3) -> Basis:
	var up: Vector3 = normal.normalized()
	var side: Vector3 = Vector3.UP.cross(up)
	if side.length_squared() < 0.0001:
		return Basis()
	side = side.normalized()
	return Basis(side, up, side.cross(up))


func _bed_summary() -> String:
	var counts: Dictionary = {}
	for bed: Dictionary in _beds:
		var label: String = (
			"%s %.2f m" % [str(BedWall.keys()[int(bed["wall"])]).to_lower(), float(bed["height"])]
		)
		counts[label] = int(counts.get(label, 0)) + 1
	var parts: PackedStringArray = []
	for label: String in counts:
		parts.append("%d %s" % [counts[label], label])
	return ", ".join(parts)


func _feature_summary() -> String:
	var parts: PackedStringArray = []
	for feature: Dictionary in _features:
		var label: String = GardenFeatures.kind_name(int(feature["kind"]))
		if int(feature["kind"]) == GardenFeatures.Kind.PATH:
			label = (
				"%s path (%d)"
				% [
					str(GardenFeatures.Paving.keys()[int(feature["paving"])]).to_lower(),
					(feature["pieces"] as Array).size()
				]
			)
		parts.append(label)
	return ", ".join(parts) if not parts.is_empty() else "nothing else"


# --- Raised beds ------------------------------------------------------------------------------


## The finish of each bed in order: a shuffled deck with every finish dealt before any repeats,
## so neighbours differ and the whole range shows up. All Zincalume when random finishes are off.
func _deal_finishes() -> void:
	_finishes.clear()
	if not random_bed_finishes:
		_finishes.append("Zincalume")
		return
	var names: Array = BED_FINISHES.keys()
	while _finishes.size() < _beds.size():
		var deck: Array = names.duplicate()
		for index: int in range(deck.size() - 1, 0, -1):
			var swap: int = _rng.randi_range(0, index)
			var held: Variant = deck[index]
			deck[index] = deck[swap]
			deck[swap] = held
		# Don't let a new deck open with the finish the last one ended on.
		if not _finishes.is_empty() and deck[0] == _finishes[-1] and deck.size() > 1:
			deck.append(deck.pop_front())
		for finish: String in deck:
			_finishes.append(finish)


func _build_bed(parent: Node3D, bed: Dictionary, number: int) -> void:
	var footprint: Dictionary = _bed_footprint(bed)
	var length: float = footprint["length"]
	var width: float = footprint["width"]
	var along_z: bool = footprint["along_z"]
	var center: Vector3 = footprint["center"]
	_footprints.append(footprint)

	var root := Node3D.new()
	root.name = "Bed%d" % number
	parent.add_child(root)
	root.global_position = center
	if along_z:
		root.rotation.y = PI * 0.5
	# The wall and the soil are terrain (see _fill_beds); plants and trellises stand on its line.
	var soil_top: float = (float(footprint["height"]) - SOIL_DROP) * _s
	_plant_bed(bed, root, length, width, soil_top)
	match int(bed["trellis"]):
		Trellis.ARCHES:
			for side: int in 2:
				_build_arch_panel(
					root,
					Vector3(length * (0.5 * side - 0.25), soil_top, 0.0),
					width * 0.8,
					side + 1
				)
		Trellis.OBELISK:
			_build_obelisk(root, Vector3(0.0, soil_top, 0.0))


## Points around a stadium (a rectangle with semicircular ends) of a length along x and a
## width along z, with the outward normal at each point.
func _stadium(
	length: float, width: float, end_segments: int = END_SEGMENTS, side_segments: int = 10
) -> Dictionary:
	var r: float = width * 0.5
	var c: float = maxf(length * 0.5 - r, 0.0)
	var points := PackedVector2Array()
	var normals := PackedVector2Array()
	for index: int in end_segments + 1:
		var angle: float = -PI * 0.5 + PI * float(index) / float(end_segments)
		points.append(Vector2(c + r * cos(angle), r * sin(angle)))
		normals.append(Vector2(cos(angle), sin(angle)))
	if c > 0.0:
		for index: int in range(1, side_segments):
			points.append(Vector2(c - 2.0 * c * float(index) / float(side_segments), r))
			normals.append(Vector2(0.0, 1.0))
	for index: int in end_segments + 1:
		var angle: float = PI * 0.5 + PI * float(index) / float(end_segments)
		points.append(Vector2(-c + r * cos(angle), r * sin(angle)))
		normals.append(Vector2(cos(angle), sin(angle)))
	if c > 0.0:
		for index: int in range(1, side_segments):
			points.append(Vector2(-c + 2.0 * c * float(index) / float(side_segments), -r))
			normals.append(Vector2(0.0, -1.0))
	return {"points": points, "normals": normals}


func _triangle(st: SurfaceTool, points: Array, normals: Array, color: Color) -> void:
	for index: int in 3:
		st.set_color(color)
		st.set_normal(normals[index])
		st.add_vertex(points[index])


func _bed_local_to_world(local: Vector3, along_z: bool) -> Vector3:
	return Vector3(-local.z, local.y, local.x) if along_z else local


# --- Planting ---------------------------------------------------------------------------------


## Fills a bed's soil on a jittered grid, each cell drawing a plant kind by the bed's shares.
func _plant_bed(
	bed: Dictionary, root: Node3D, length: float, width: float, soil_top: float
) -> void:
	var shares: Dictionary = bed["plants"]
	var spacing: float = float(bed["spacing"]) * _s
	var wall: int = int(bed.get("wall", BedWall.METAL))
	var square: bool = wall != BedWall.METAL
	var inset: float = (float(BED_WALLS[wall]["thickness"]) + 0.08) * _s
	var r: float = (width - inset * 2.0) * 0.5
	var c: float = maxf(length * 0.5 - width * 0.5, 0.0)
	var columns: int = maxi(int((length - inset * 2.0) / spacing), 1)
	var rows: int = maxi(int((width - inset * 2.0) / spacing), 1)
	for column: int in columns:
		for row: int in rows:
			var x: float = lerpf(
				-(length * 0.5 - inset),
				length * 0.5 - inset,
				(float(column) + 0.5) / float(columns)
			)
			var z: float = lerpf(-r, r, (float(row) + 0.5) / float(rows))
			x += _rng.randf_range(-0.3, 0.3) * spacing
			z += _rng.randf_range(-0.3, 0.3) * spacing
			# Inside the rounded ends too.
			var end_x: float = maxf(absf(x) - c, 0.0)
			if not square and end_x * end_x + z * z > r * r:
				continue
			var kind: Plant = _draw_plant(shares)
			var size: float = _s * _rng.randf_range(0.85, 1.15)
			var basis: Basis = (
				Basis(Vector3.UP, _rng.randf() * TAU)
				* Basis.from_scale(Vector3(size, size * _rng.randf_range(0.9, 1.1), size))
			)
			var transform: Transform3D = (
				root.global_transform * Transform3D(basis, Vector3(x, soil_top, z))
			)
			_queue_plant(kind, transform, Color.WHITE * _rng.randf_range(0.88, 1.0))


func _draw_plant(shares: Dictionary) -> Plant:
	var total: float = 0.0
	for share: float in shares.values():
		total += share
	var pick: float = _rng.randf() * total
	for kind: int in shares:
		pick -= float(shares[kind])
		if pick <= 0.0:
			return kind as Plant
	return shares.keys().back() as Plant


func _queue_plant(kind: Plant, transform: Transform3D, tint: Color) -> void:
	if not _plantings.has(kind):
		_plantings[kind] = {"mesh": _plant_mesh(kind), "transforms": [], "colors": []}
	var planting: Dictionary = _plantings[kind]
	planting["transforms"].append(transform)
	tint.a = 1.0
	planting["colors"].append(tint)


## One MultiMesh per plant kind a tile of ground (TiledMultiMesh): a handful of draw calls
## where the camera looks, none for the tiles out of sight.
func _commit_plantings() -> void:
	var plants := Node3D.new()
	plants.name = "Plants"
	add_child(plants)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.9
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# The far detail's own copy (its own toon material, so LotStreamer can draw it only past
	# the full-detail ring).
	_far_plant_material = material.duplicate()
	for kind: int in _plantings:
		var planting: Dictionary = _plantings[kind]
		var tiled: TiledMultiMesh = TiledMultiMesh.build(
			plants,
			Plant.keys()[kind].capitalize(),
			planting["mesh"],
			planting["transforms"],
			planting["colors"],
			material,
			FAR_PLANT_EVERY,
			FAR_PLANT_SCALE,
			_far_plant_material
		)
		_drawn_plants.append(
			[tiled, planting["transforms"], StringName(String(Plant.keys()[kind]).to_lower())]
		)


## Plant meshes in real metres (the instance scale makes them world size).
func _plant_mesh(kind: Plant) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		Plant.LETTUCE:
			_lettuce(st, Color(0.47, 0.72, 0.27), Color(0.72, 0.88, 0.45))
		Plant.RED_LETTUCE:
			_lettuce(st, Color(0.42, 0.12, 0.17), Color(0.6, 0.25, 0.25))
		Plant.BEAN:
			_bush(st, 0.32, 14, 0.075, 0.065, Color(0.3, 0.58, 0.22), Color(0.42, 0.7, 0.3))
		Plant.PEPPER:
			_pepper(st)
		Plant.MARIGOLD:
			_marigold(st)
		Plant.GRASS:
			_grass_tuft(st)
		Plant.VINE:
			_vine(st)
		Plant.LILY:
			_lily(st)
		Plant.WEED:
			_weed(st)
	st.generate_normals()
	return st.commit()


## A rosette: an inner whorl of short upright leaves and an outer whorl of long flat ones.
func _lettuce(st: SurfaceTool, color: Color, edge: Color) -> void:
	for whorl: int in 2:
		var count: int = 7 + whorl * 3
		for index: int in count:
			var yaw: float = (
				TAU * (float(index) + whorl * 0.5) / float(count) + _rng.randf_range(-0.1, 0.1)
			)
			var out := Vector3(cos(yaw), 0.0, sin(yaw))
			var pitch: float = (
				deg_to_rad(_rng.randf_range(55.0, 70.0))
				if whorl == 0
				else deg_to_rad(_rng.randf_range(15.0, 35.0))
			)
			var direction: Vector3 = (out * cos(pitch) + Vector3.UP * sin(pitch)).normalized()
			var length: float = (
				_rng.randf_range(0.09, 0.12) if whorl == 0 else _rng.randf_range(0.13, 0.18)
			)
			_leaf(
				st,
				Vector3(0.0, 0.01, 0.0) + out * 0.01,
				direction,
				length,
				length * 0.6,
				color,
				edge,
				0.6,
				5
			)
	# A heart of pale leaves in the middle.
	_blob(st, Vector3(0.0, 0.05, 0.0), 0.045, edge.lerp(color, 0.4))


## A bushy plant: leaves on short stalks all around a stem.
func _bush(
	st: SurfaceTool,
	height: float,
	leaves: int,
	leaf_length: float,
	leaf_width: float,
	color: Color,
	edge: Color
) -> void:
	_stem(st, Vector3.ZERO, Vector3(0.0, height, 0.0), 0.006, color * 0.8)
	for index: int in leaves:
		var t: float = _rng.randf_range(0.25, 1.0)
		var yaw: float = _rng.randf() * TAU
		var out := Vector3(cos(yaw), 0.0, sin(yaw))
		var base := Vector3(0.0, height * t, 0.0)
		var reach: float = _rng.randf_range(0.05, 0.12) * (1.4 - t * 0.6)
		var stalk_end: Vector3 = base + out * reach + Vector3.UP * _rng.randf_range(-0.02, 0.05)
		_stem(st, base, stalk_end, 0.003, color * 0.8)
		var tilt: Vector3 = (out * 0.7 + Vector3.UP * _rng.randf_range(-0.3, 0.3)).normalized()
		for offset: float in [-0.9, 0.0, 0.9]:
			var leaf_dir: Vector3 = tilt.rotated(Vector3.UP, offset).normalized()
			_leaf(st, stalk_end, leaf_dir, leaf_length, leaf_width, color, edge, 0.35, 3)


## A pepper plant: an upright stem with narrow leaves and a few ripening fruits.
func _pepper(st: SurfaceTool) -> void:
	var color := Color(0.26, 0.5, 0.22)
	var edge := Color(0.36, 0.62, 0.3)
	var height: float = 0.45
	_stem(st, Vector3.ZERO, Vector3(0.0, height, 0.0), 0.007, color * 0.7)
	for index: int in 12:
		var t: float = _rng.randf_range(0.3, 1.0)
		var yaw: float = _rng.randf() * TAU
		var out := Vector3(cos(yaw), 0.0, sin(yaw))
		var base := Vector3(0.0, height * t, 0.0)
		var direction: Vector3 = (out * 0.8 + Vector3.UP * _rng.randf_range(-0.2, 0.4)).normalized()
		_leaf(st, base, direction, _rng.randf_range(0.07, 0.11), 0.035, color, edge, 0.25, 3)
	var fruit_colors: Array[Color] = [
		Color(0.85, 0.15, 0.08), Color(0.95, 0.5, 0.08), Color(0.35, 0.6, 0.2)
	]
	for index: int in 4:
		var yaw: float = _rng.randf() * TAU
		var hang := (
			Vector3(cos(yaw), 0.0, sin(yaw)) * _rng.randf_range(0.04, 0.09)
			+ Vector3(0.0, height * _rng.randf_range(0.4, 0.8), 0.0)
		)
		_stem(st, Vector3(0.0, hang.y + 0.03, 0.0), hang, 0.002, color * 0.7)
		_blob(
			st,
			hang - Vector3(0.0, 0.02, 0.0),
			0.022,
			fruit_colors[_rng.randi() % fruit_colors.size()],
			1.6
		)


## A marigold: a short stem, feathery leaves and an orange pompom with a yellow crown.
func _marigold(st: SurfaceTool) -> void:
	var color := Color(0.28, 0.5, 0.2)
	var height: float = 0.22
	_stem(st, Vector3.ZERO, Vector3(0.0, height, 0.0), 0.004, color * 0.8)
	for index: int in 7:
		var yaw: float = _rng.randf() * TAU
		var out := Vector3(cos(yaw), 0.0, sin(yaw))
		var base := Vector3(0.0, height * _rng.randf_range(0.2, 0.7), 0.0)
		_leaf(
			st,
			base,
			(out * 0.8 + Vector3.UP * 0.3).normalized(),
			0.06,
			0.018,
			color,
			color * 1.2,
			0.3,
			3
		)
	var orange := Color(0.95, 0.5, 0.08)
	_blob(st, Vector3(0.0, height + 0.02, 0.0), 0.032, orange)
	_blob(st, Vector3(0.0, height + 0.04, 0.0), 0.018, Color(0.98, 0.8, 0.15))
	_blob(st, Vector3(0.0, height - 0.005, 0.0), 0.014, color)


## A tuft of lawn grass: a few blades leaning out from one spot.
func _grass_tuft(st: SurfaceTool) -> void:
	for index: int in 5:
		var yaw: float = TAU * float(index) / 5.0 + _rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(yaw), 0.0, sin(yaw))
		var direction: Vector3 = (out * _rng.randf_range(0.2, 0.5) + Vector3.UP).normalized()
		var length: float = _rng.randf_range(0.05, 0.09)
		_leaf(
			st,
			Vector3.ZERO,
			direction,
			length,
			0.008,
			GRASS_COLOR * _rng.randf_range(0.85, 1.05),
			GRASS_COLOR * 1.15,
			0.5,
			3
		)


## A clump of vine leaves lying nearly flat round its middle (up is out of the wall it climbs),
## some with a rose on them.
func _vine(st: SurfaceTool) -> void:
	var color := Color(0.2, 0.42, 0.16)
	var edge := Color(0.3, 0.52, 0.22)
	for index: int in 11:
		var yaw: float = TAU * index / 11.0 + _rng.randf_range(-0.2, 0.2)
		var out := Vector3(cos(yaw), 0.0, sin(yaw))
		var base: Vector3 = (
			out * _rng.randf_range(0.0, 0.05) + Vector3.UP * _rng.randf_range(0.0, 0.03)
		)
		var direction: Vector3 = (out + Vector3.UP * _rng.randf_range(0.05, 0.3)).normalized()
		_leaf(st, base, direction, _rng.randf_range(0.07, 0.1), 0.05, color, edge, 0.1, 3)
	if _rng.randf() < 0.5:
		var rose := Color(0.85, 0.2, 0.3) if _rng.randf() < 0.6 else Color(0.95, 0.85, 0.9)
		_blob(st, Vector3(0.02, 0.05, -0.02), 0.03, rose, 0.7)


## Water lilies: a few round pads flat on the water and a pink flower.
func _lily(st: SurfaceTool) -> void:
	var pad := Color(0.22, 0.48, 0.2)
	for index: int in 4:
		var yaw: float = TAU * index / 4.0 + _rng.randf_range(-0.4, 0.4)
		var at := Vector3(cos(yaw), 0.0, sin(yaw)) * _rng.randf_range(0.05, 0.12)
		var radius: float = _rng.randf_range(0.05, 0.08)
		# Round but for the notch a lily pad has.
		for slice: int in 10:
			var first: float = TAU * slice / 11.0
			var second: float = TAU * (slice + 1) / 11.0
			_triangle(
				st,
				[
					at + Vector3(0.0, 0.004, 0.0),
					at + Vector3(cos(first), 0.0, sin(first)) * radius,
					at + Vector3(cos(second), 0.0, sin(second)) * radius
				],
				[Vector3.UP, Vector3.UP, Vector3.UP],
				pad * _rng.randf_range(0.9, 1.1)
			)
	_blob(st, Vector3(0.0, 0.02, 0.0), 0.03, Color(0.95, 0.6, 0.75), 0.6)
	_blob(st, Vector3(0.0, 0.035, 0.0), 0.012, Color(0.98, 0.85, 0.2))


## A tuft of long, gone-to-seed grass: tall blades, some straw, heads of seed.
func _weed(st: SurfaceTool) -> void:
	var straw := Color(0.72, 0.66, 0.4)
	for index: int in 8:
		var yaw: float = TAU * index / 8.0 + _rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(yaw), 0.0, sin(yaw))
		var direction: Vector3 = (out * _rng.randf_range(0.1, 0.35) + Vector3.UP).normalized()
		var length: float = _rng.randf_range(0.16, 0.32)
		var color: Color = GRASS_COLOR * _rng.randf_range(0.8, 1.0)
		if _rng.randf() < 0.3:
			color = straw
		_leaf(st, Vector3.ZERO, direction, length, 0.012, color, color * 1.1, 0.35, 4)
		if _rng.randf() < 0.35:
			_blob(st, direction * length * 0.95, 0.012, straw, 2.2)


## A leaf: a strip `segments` long from `origin` along `direction`, widest in the middle,
## drooping by `bend`, coloured `color` in the middle and `edge` at the edges.
func _leaf(
	st: SurfaceTool,
	origin: Vector3,
	direction: Vector3,
	length: float,
	width: float,
	color: Color,
	edge: Color,
	bend: float,
	segments: int
) -> void:
	var side: Vector3 = direction.cross(Vector3.UP)
	if side.length_squared() < 0.0001:
		side = Vector3.RIGHT
	side = side.normalized()
	var previous_left: Vector3 = origin
	var previous_right: Vector3 = origin
	for segment: int in range(1, segments + 1):
		var t: float = float(segment) / float(segments)
		var droop: float = bend * length * t * t
		var spine: Vector3 = origin + direction * length * t - Vector3.UP * droop
		var half: float = width * 0.5 * sin(PI * minf(t * 1.15, 1.0))
		var left: Vector3 = spine - side * half
		var right: Vector3 = spine + side * half
		var mid: Color = color.lerp(edge, t * 0.6)
		_triangle(
			st, [previous_left, previous_right, left], [Vector3.UP, Vector3.UP, Vector3.UP], mid
		)
		_triangle(st, [previous_right, right, left], [Vector3.UP, Vector3.UP, Vector3.UP], mid)
		previous_left = left
		previous_right = right


## A thin square-section stem between two points.
func _stem(st: SurfaceTool, from: Vector3, to: Vector3, radius: float, color: Color) -> void:
	var axis: Vector3 = (to - from).normalized()
	var side: Vector3 = (
		axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.FORWARD).normalized() * radius
	)
	var other: Vector3 = axis.cross(side).normalized() * radius
	var corners: Array = [side, other, -side, -other]
	for index: int in 4:
		var a: Vector3 = corners[index]
		var b: Vector3 = corners[(index + 1) % 4]
		var normal: Vector3 = (a + b).normalized()
		_triangle(st, [from + a, from + b, to + a], [normal, normal, normal], color)
		_triangle(st, [to + a, from + b, to + b], [normal, normal, normal], color)


## A lumpy ball (a lettuce heart, a flower head, a pepper), stretched by `tall`.
func _blob(
	st: SurfaceTool, center: Vector3, radius: float, color: Color, tall: float = 1.0
) -> void:
	var rings: int = 4
	var sides: int = 7
	var previous := PackedVector3Array()
	for ring: int in rings + 1:
		var lat: float = PI * float(ring) / float(rings)
		var current := PackedVector3Array()
		for side: int in sides:
			var lon: float = TAU * float(side) / float(sides)
			var wobble: float = 1.0 + 0.08 * sin(lon * 3.0 + lat * 2.0)
			current.append(
				(
					center
					+ (
						Vector3(sin(lat) * cos(lon), cos(lat) * tall, sin(lat) * sin(lon))
						* radius
						* wobble
					)
				)
			)
		if ring > 0:
			for side: int in sides:
				var next: int = (side + 1) % sides
				var n: Vector3 = (current[side] - center).normalized()
				_triangle(st, [previous[side], current[side], previous[next]], [n, n, n], color)
				_triangle(st, [previous[next], current[side], current[next]], [n, n, n], color)
		previous = current


# --- Trellises --------------------------------------------------------------------------------


## An arched wire panel standing across a bed: verticals every 12 cm rising into a half-round
## top, horizontals every 20 cm. Legs collide so a bug can climb a rod.
func _build_arch_panel(root: Node3D, base: Vector3, width: float, number: int) -> void:
	var panel := Node3D.new()
	panel.name = "ArchPanel%d" % number
	panel.position = base
	root.add_child(panel)
	var rod: float = 0.004 * _s
	var square_top: float = 0.9 * _s
	var r: float = width * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := StaticBody3D.new()
	body.name = "Rods"
	body.collision_layer = MapInfo.TERRAIN_LAYER
	body.collision_mask = 0
	var verticals: int = 6
	for index: int in verticals:
		var z: float = lerpf(-r * 0.92, r * 0.92, float(index) / float(verticals - 1))
		var top: float = square_top + sqrt(maxf(r * r - z * z, 0.0))
		_rod(st, Vector3(0.0, -0.3 * _s, z), Vector3(0.0, top, z), rod)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(rod * 2.0, top + 0.3 * _s, rod * 2.0)
		shape.shape = box
		shape.position = Vector3(0.0, (top - 0.3 * _s) * 0.5, z)
		body.add_child(shape)
	var level: float = 0.2 * _s
	while level < square_top + 0.01:
		_rod(st, Vector3(0.0, level, -r), Vector3(0.0, level, r), rod)
		level += 0.2 * _s
	var arc_segments: int = 12
	var previous := Vector3(0.0, square_top, -r)
	for index: int in range(1, arc_segments + 1):
		var angle: float = PI - PI * float(index) / float(arc_segments)
		var point := Vector3(0.0, square_top + sin(angle) * r, -cos(angle) * r)
		_rod(st, previous, point, rod)
		previous = point
	var mesh := MeshInstance3D.new()
	mesh.name = "Wire"
	mesh.mesh = st.commit()
	mesh.material_override = _material(WIRE_COLOR, 0.6)
	panel.add_child(mesh)
	panel.add_child(body)


## A four-legged obelisk tapering to a finial, with square rings up its height.
func _build_obelisk(root: Node3D, base: Vector3) -> void:
	var obelisk := Node3D.new()
	obelisk.name = "Obelisk"
	obelisk.position = base
	root.add_child(obelisk)
	var rod: float = 0.006 * _s
	var height: float = 1.8 * _s
	var foot: float = 0.22 * _s
	var head: float = 0.05 * _s
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := StaticBody3D.new()
	body.name = "Legs"
	body.collision_layer = MapInfo.TERRAIN_LAYER
	body.collision_mask = 0
	var corners: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for corner: Vector2 in corners:
		var from := Vector3(corner.x * foot, -0.3 * _s, corner.y * foot)
		var to := Vector3(corner.x * head, height, corner.y * head)
		_rod(st, from, to, rod)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(rod * 2.0, from.distance_to(to), rod * 2.0)
		shape.shape = box
		shape.transform = Transform3D(
			Basis(Quaternion(Vector3.UP, (to - from).normalized())), (from + to) * 0.5
		)
		body.add_child(shape)
	for fraction: float in [0.3, 0.55, 0.8]:
		var y: float = height * fraction
		var half: float = lerpf(foot, head, fraction + 0.3 * _s / height)
		for index: int in 4:
			var a: Vector2 = corners[index] * half
			var b: Vector2 = corners[(index + 1) % 4] * half
			_rod(st, Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), rod * 0.8)
	_blob(st, Vector3(0.0, height + 0.04 * _s, 0.0), 0.035 * _s, WIRE_COLOR, 1.3)
	var mesh := MeshInstance3D.new()
	mesh.name = "Wire"
	mesh.mesh = st.commit()
	mesh.material_override = _material(WIRE_COLOR, 0.6)
	obelisk.add_child(mesh)
	obelisk.add_child(body)


## A six-sided rod between two points.
func _rod(st: SurfaceTool, from: Vector3, to: Vector3, radius: float) -> void:
	var axis: Vector3 = (to - from).normalized()
	var side: Vector3 = (
		axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.FORWARD).normalized()
	)
	var other: Vector3 = axis.cross(side).normalized()
	var sides: int = 6
	for index: int in sides:
		var a0: float = TAU * float(index) / float(sides)
		var a1: float = TAU * float(index + 1) / float(sides)
		var oa: Vector3 = (side * cos(a0) + other * sin(a0)) * radius
		var ob: Vector3 = (side * cos(a1) + other * sin(a1)) * radius
		var normal: Vector3 = (oa + ob).normalized()
		_triangle(st, [from + oa, from + ob, to + oa], [normal, normal, normal], WIRE_COLOR)
		_triangle(st, [to + oa, from + ob, to + ob], [normal, normal, normal], WIRE_COLOR)


# --- Lawn and scenery -------------------------------------------------------------------------


## Grass tufts over the lawn, clear of the beds.
## How many grass tufts this lawn gets: grass_tufts, or on a region, as many for its area.
func _tuft_count() -> int:
	if not region.has_area():
		return grass_tufts
	var area: float = region.get_area()
	if _surrounds_house():
		area -= house_footprint.get_area()
	return roundi(grass_tufts * area / TUFT_AREA)


func _build_lawn() -> void:
	var margin: float = 0.15 * _s
	var placed: int = 0
	var attempts: int = 0
	var tufts: int = _tuft_count()
	while placed < tufts and attempts < tufts * 3:
		attempts += 1
		var x: float = _center.x + _rng.randf_range(-_half.x + margin, _half.x - margin)
		var z: float = _center.z + _rng.randf_range(-_half.z + margin, _half.z - margin)
		var spot := Vector3(x, 0.0, z)
		if (
			_in_any_bed(spot, 0.12 * _s)
			or _on_feature(spot, 0.05 * _s)
			or house_footprint.has_point(Vector2(x, z))
			or _kept_clear(Vector2(x, z))
		):
			continue
		spot.y = _dirt_height(spot) - 0.05
		# The height knows nothing of what the caves cut open (a sinkhole, a ravine, a cave
		# mouth): grass there would hang over the hole.
		if not _terrain.is_solid_at(spot + Vector3.DOWN * GROUND_PROBE):
			continue
		if _in_water(spot):
			continue
		var size: float = _s * _rng.randf_range(0.7, 1.3)
		var basis: Basis = (
			Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_scale(Vector3(size, size, size))
		)
		_queue_plant(
			Plant.GRASS, Transform3D(basis, spot), Color.WHITE * _rng.randf_range(0.85, 1.0)
		)
		placed += 1
	# The lawn joins the garden's planting node (one more kind, tiled).
	var plants: Node3D = get_node("Plants")
	var planting: Dictionary = _plantings[Plant.GRASS]
	if _far_plant_material == null and plants.get_child_count() > 0:
		_far_plant_material = (
			(plants.get_child(0) as GeometryInstance3D).material_override.duplicate()
		)
	var tiled: TiledMultiMesh = TiledMultiMesh.build(
		plants,
		"Lawn",
		planting["mesh"],
		planting["transforms"],
		planting["colors"],
		plants.get_child(0).material_override if plants.get_child_count() > 0 else null,
		FAR_PLANT_EVERY,
		FAR_PLANT_SCALE,
		_far_plant_material
	)
	_drawn_plants.append([tiled, planting["transforms"], &"grass"])
	if not _terrain.brush_applied.is_connected(_on_brush_applied):
		_terrain.brush_applied.connect(_on_brush_applied)


## Clears the plants a dig or a blast left hanging: within its reach, any whose ground just
## under it is now air. Each is reported destroyed (Crops), and may leave a seed in Burrow.
func _on_brush_applied(world_position: Vector3, radius: float) -> void:
	var reach: float = radius + PLANT_CLEAR_MARGIN
	var low := Vector2i(
		floori((world_position.x - reach) / PLANT_CELL),
		floori((world_position.z - reach) / PLANT_CELL)
	)
	var high := Vector2i(
		floori((world_position.x + reach) / PLANT_CELL),
		floori((world_position.z + reach) / PLANT_CELL)
	)
	for cell_x: int in range(low.x, high.x + 1):
		for cell_z: int in range(low.y, high.y + 1):
			for packed: int in _plant_cells.get(Vector2i(cell_x, cell_z), []):
				_clear_if_hanging(packed >> 32, packed & 0xFFFFFFFF, world_position, reach)


## Clears one drawn plant (_on_brush_applied) if it is within reach of the dig and the ground just
## under it is now air.
func _clear_if_hanging(drawn_index: int, index: int, world_position: Vector3, reach: float) -> void:
	var drawn: Array = _drawn_plants[drawn_index]
	var transforms: Array = drawn[1]
	var transform: Transform3D = transforms[index]
	if transform.basis.x == Vector3.ZERO or transform.origin.distance_to(world_position) > reach:
		return
	if _terrain.is_solid_at(transform.origin + Vector3.DOWN * GROUND_PROBE):
		return
	# Kept here too: a cleared plant is skipped by the next dig.
	transform = Transform3D(Basis.from_scale(Vector3.ZERO), transform.origin)
	transforms[index] = transform
	# A MultiMesh or a TiledMultiMesh: both take an instance's number.
	drawn[0].set_instance_transform(index, transform)
	if _fuel != null:
		_fuel.spend(Vector2i(drawn_index, index))
	Crops.report_destroyed(get_tree(), drawn[2], transform.origin)


## Files every drawn plant in its cell (_plant_cells), where it stands.
func _file_plant_cells() -> void:
	_plant_cells.clear()
	for drawn_index: int in _drawn_plants.size():
		var transforms: Array = _drawn_plants[drawn_index][1]
		for index: int in transforms.size():
			var origin: Vector3 = (transforms[index] as Transform3D).origin
			var cell := Vector2i(floori(origin.x / PLANT_CELL), floori(origin.z / PLANT_CELL))
			if not _plant_cells.has(cell):
				_plant_cells[cell] = []
			(_plant_cells[cell] as Array).append((drawn_index << 32) | index)


# --- Fire ---------------------------------------------------------------------------------------


## Files every plant and grass tuft as fuel: the middle of its leaves, and its flame as wide as
## it is.
func _file_fuel() -> void:
	_fuel = FuelGrid.new(FUEL_CELL * structure_scale)
	_burnt.clear()
	for drawn_index: int in _drawn_plants.size():
		var drawn: Array = _drawn_plants[drawn_index]
		var shape: AABB = (drawn[0].mesh as Mesh).get_aabb()
		var transforms: Array = drawn[1]
		for index: int in transforms.size():
			var transform: Transform3D = transforms[index]
			if transform.basis.x == Vector3.ZERO:
				continue
			var stretch: Vector3 = transform.basis.get_scale()
			var across: float = maxf(shape.size.x * stretch.x, shape.size.z * stretch.z)
			var middle: Vector3 = transform * shape.get_center()
			_fuel.add(Vector2i(drawn_index, index), middle, across * 0.5)


func fuel_name() -> String:
	return "garden"


func is_fuel_ready() -> bool:
	return _fuel != null


func fuel_near(at: Vector3, reach: float) -> Array[Dictionary]:
	return _fuel.near(at, reach) if _fuel != null else [] as Array[Dictionary]


## Chars a plant: black, and burnt down to a stub.
func burn_fuel(key: Variant) -> void:
	if _fuel == null or not key is Vector2i or not _fuel.spend(key):
		return
	var place: Vector2i = key
	var drawn: Array = _drawn_plants[place.x]
	var multimesh: Variant = drawn[0]
	var transforms: Array = drawn[1]
	var transform: Transform3D = transforms[place.y]
	transform.basis = transform.basis * Basis.from_scale(CHARRED_SHAPE)
	transforms[place.y] = transform
	multimesh.set_instance_transform(place.y, transform)
	multimesh.set_instance_color(place.y, CHAR_COLOR)
	_burnt.append(place)


func burnt_fuel() -> Array:
	return _burnt.duplicate()


## The beds' footprints in world space ({"center": Vector3, "length", "width", "along_z"}), for
## what lies about them (Burrow's wild seeds); empty until the garden is built.
func bed_footprints() -> Array[Dictionary]:
	return _footprints.duplicate()


func _in_any_bed(spot: Vector3, grow: float) -> bool:
	for footprint: Dictionary in _footprints:
		var local: Vector3 = spot - footprint["center"]
		if footprint["along_z"]:
			local = Vector3(local.z, 0.0, -local.x)
		var length: float = float(footprint["length"]) + grow * 2.0
		var width: float = float(footprint["width"]) + grow * 2.0
		if bool(footprint.get("square", false)):
			if absf(local.x) <= length * 0.5 and absf(local.z) <= width * 0.5:
				return true
			continue
		var r: float = width * 0.5
		var c: float = maxf(length * 0.5 - r, 0.0)
		var end_x: float = maxf(absf(local.x) - c, 0.0)
		if end_x * end_x + local.z * local.z <= r * r:
			return true
	return false


## The house beyond the west edge: siding, a gable roof and a row of windows facing the garden.
func _build_house() -> void:
	var house := Node3D.new()
	house.name = "House"
	add_child(house)
	var depth: float = 4.5 * _s
	var length: float = 9.0 * _s
	var wall_height: float = 2.6 * _s
	var x_near: float = _center.x - _half.x - 0.6 * _s
	var ground_y: float = (
		_dirt_height(Vector3(_center.x - _half.x + 1.0, 0.0, _center.z)) - 0.2 * _s
	)
	var slide: float = _rng.randf_range(-HOUSE_SLIDE, HOUSE_SLIDE) * _s
	var center := Vector3(x_near - depth * 0.5, ground_y + wall_height * 0.5, _center.z + slide)
	_box(house, "Walls", Vector3(depth, wall_height, length), center, _material(SIDING_COLOR, 0.9))
	# Roof: a prism along z.
	var ridge: float = 1.5 * _s
	var overhang: float = 0.3 * _s
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx: float = depth * 0.5 + overhang
	var hz: float = length * 0.5 + overhang
	var eave_y: float = wall_height * 0.5
	var peak := Vector3(0.0, eave_y + ridge, 0.0)
	for sign_z: float in [-1.0, 1.0]:
		var a := Vector3(-hx, eave_y, sign_z * hz)
		var b := Vector3(hx, eave_y, sign_z * hz)
		var p: Vector3 = peak + Vector3(0.0, 0.0, sign_z * hz)
		_triangle(
			st,
			[a, b, p],
			[Vector3(0, 0, sign_z), Vector3(0, 0, sign_z), Vector3(0, 0, sign_z)],
			ROOF_COLOR
		)
	for sign_x: float in [-1.0, 1.0]:
		var n := Vector3(sign_x * ridge, hx, 0.0).normalized()
		var low_a := Vector3(sign_x * hx, eave_y, -hz)
		var low_b := Vector3(sign_x * hx, eave_y, hz)
		_triangle(st, [low_a, low_b, peak + Vector3(0, 0, -hz)], [n, n, n], ROOF_COLOR)
		_triangle(
			st, [low_b, peak + Vector3(0, 0, hz), peak + Vector3(0, 0, -hz)], [n, n, n], ROOF_COLOR
		)
	var roof := MeshInstance3D.new()
	roof.name = "Roof"
	roof.mesh = st.commit()
	roof.material_override = _material(ROOF_COLOR, 0.95, true)
	roof.position = center
	house.add_child(roof)
	# Windows and a door on the garden side.
	for offset: float in [-2.8, -0.9, 2.6]:
		_box(
			house,
			"Window",
			Vector3(0.04 * _s, 1.0 * _s, 0.9 * _s),
			Vector3(x_near + 0.02 * _s, ground_y + 1.5 * _s, center.z + offset * _s),
			_material(WINDOW_COLOR, 0.3)
		)
		_box(
			house,
			"Trim",
			Vector3(0.03 * _s, 1.12 * _s, 1.02 * _s),
			Vector3(x_near + 0.01 * _s, ground_y + 1.5 * _s, center.z + offset * _s),
			_material(Color(0.95, 0.95, 0.93), 0.8)
		)
	_box(
		house,
		"Door",
		Vector3(0.05 * _s, 2.0 * _s, 0.9 * _s),
		Vector3(x_near + 0.02 * _s, ground_y + 1.0 * _s, center.z + 1.0 * _s),
		_material(Color(0.35, 0.22, 0.14), 0.8)
	)


## Chain-link around the whole yard, a little inside the edge of the dirt: posts and a top rail
## (the terrain's own, _fence_solids), and between each two posts a bay of diamond fabric with a
## tension wire along its foot, which a pickaxe breaks out (FencePanel); plus an invisible
## barrier up to the sky so nothing walks, climbs or flies out over the lawn beyond. Bugs bump
## into the barrier but cannot climb it; the pickaxe's aim looks through it (map_barrier).
func _build_fence() -> void:
	var fence := Node3D.new()
	fence.name = "Fence"
	add_child(fence)
	var height: float = FENCE_HEIGHT * _s
	var post_radius: float = FENCE_POST_RADIUS * _s
	var barrier_top: float = get_ceiling_y() + 2.0 * _s
	var wire: Material = _material(FENCE_COLOR, 0.5)
	for run: Dictionary in _fence_runs():
		var direction: Vector3 = run["direction"]
		var yaw: float = atan2(direction.x, direction.z)
		var posts: Array = run["posts"]
		var bay: float = float(run["span"]) / float(posts.size())
		var fabric := ShaderMaterial.new()
		fabric.shader = CHAIN_LINK_SHADER
		fabric.set_shader_parameter("sheet_size", Vector2(bay, height))
		fabric.set_shader_parameter("mesh_pitch", 0.05 * _s)
		fabric.set_shader_parameter("wire_width", 0.0035 * _s)
		fabric.set_shader_parameter("wire_color", FENCE_COLOR)
		for index: int in posts.size():
			var from: Vector3 = posts[index]
			var to: Vector3 = from + direction * bay
			var middle: Vector3 = (from + to) * 0.5
			var foot: float = (
				minf(minf(_dirt_height(from), _dirt_height(to)), _dirt_height(middle)) - 0.1 * _s
			)
			var panel: FencePanel = FencePanel.create(bay, height, fabric, wire, post_radius * 0.3)
			panel.position = Vector3(middle.x, foot, middle.z)
			panel.rotation = Vector3(0.0, yaw + PI * 0.5, 0.0)
			fence.add_child(panel)
		# The barrier: fence-thick, reaching from under the dirt to above the sky cap.
		var span: float = run["span"]
		var mid: Vector3 = run["middle"]
		var ground_y: float = run["ground_y"]
		var barrier := StaticBody3D.new()
		barrier.name = "Barrier%d" % (int(run["index"]) + 1)
		barrier.collision_layer = MapInfo.STRUCTURE_LAYER
		barrier.collision_mask = 0
		barrier.add_to_group(TerrainBrush.SEE_THROUGH_GROUP)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var bottom: float = ground_y - 2.0 * _s
		box.size = Vector3(span + post_radius * 2.0, barrier_top - bottom, post_radius * 2.0)
		shape.shape = box
		barrier.add_child(shape)
		barrier.position = Vector3(mid.x, (barrier_top + bottom) * 0.5, mid.z)
		barrier.rotation = Vector3(0.0, yaw + PI * 0.5, 0.0)
		fence.add_child(barrier)
	_terrain.edit_bounds = get_play_bounds()


## The fence's runs round the yard (-z, +x, +z, -x; none along the house when the yard meets
## it): {index, from, to, direction, span, middle, ground_y (the lowest dirt under its ends and
## middle, a little under), posts (where each stands on the run's line; the last post of a run
## is the first of the next)}.
func _fence_runs() -> Array[Dictionary]:
	var runs: Array[Dictionary] = []
	var yard: AABB = _fence_box()
	var corners: Array[Vector3] = [
		Vector3(yard.position.x, 0.0, yard.position.z),
		Vector3(yard.end.x, 0.0, yard.position.z),
		Vector3(yard.end.x, 0.0, yard.end.z),
		Vector3(yard.position.x, 0.0, yard.end.z),
	]
	var run_walls: Array[int] = [0, 3, 1, 2]
	for run: int in corners.size():
		if run_walls[run] == house_wall and not _fences_the_lot():
			continue
		var from: Vector3 = corners[run]
		var to: Vector3 = corners[(run + 1) % corners.size()]
		var along: Vector3 = to - from
		var span: float = along.length()
		var direction: Vector3 = along / span
		var count: int = maxi(int(span / (FENCE_POST_SPACING * _s)), 1)
		var posts: Array[Vector3] = []
		for index: int in count:
			posts.append(from + direction * span * float(index) / float(count))
		var mid: Vector3 = (from + to) * 0.5
		(
			runs
			. append(
				{
					"index": run,
					"from": from,
					"to": to,
					"direction": direction,
					"span": span,
					"middle": mid,
					"ground_y":
					minf(minf(_dirt_height(from), _dirt_height(to)), _dirt_height(mid)) - 0.1 * _s,
					"posts": posts,
				}
			)
		)
	return runs


## The fence's posts and top rail as the terrain's own galvanised steel, so they dig like the
## ground: a round post at every bay's end, set a little into the dirt, and a rail along each
## run through the posts' heads. Registered with the beds, before the terrain's first build;
## _fence_top is the highest post's head.
func _fence_solids() -> Array[Dictionary]:
	var solids: Array[Dictionary] = []
	var height: float = FENCE_HEIGHT * _s
	var post_radius: float = FENCE_POST_RADIUS * _s
	var rail: float = post_radius * 0.6
	var tint: Color = FENCE_COLOR
	tint.a = 0.0
	_fence_top = -INF
	for run: Dictionary in _fence_runs():
		for at: Vector3 in run["posts"]:
			var post_ground: float = _dirt_height(at) - 0.1 * _s
			_fence_top = maxf(_fence_top, post_ground + height + 0.15 * _s)
			(
				solids
				. append(
					{
						"center": Vector3(at.x, post_ground - 0.15 * _s, at.z),
						# A stadium's half length takes in its round ends: as long as it is
						# wide, it is round.
						"half_length": post_radius,
						"radius": post_radius,
						"height": height + 0.3 * _s,
						"material": TerrainMaterials.Kind.SHEET_METAL,
						"tint": tint,
					}
				)
			)
		var direction: Vector3 = run["direction"]
		var along_x: bool = absf(direction.x) > absf(direction.z)
		var span: float = run["span"]
		solids.append(
			TerrainStructures.box(
				(
					Vector3(span, rail * 2.0, rail * 2.0)
					if along_x
					else Vector3(rail * 2.0, rail * 2.0, span)
				),
				(run["middle"] as Vector3) + Vector3.UP * (float(run["ground_y"]) + height),
				TerrainMaterials.Kind.SHEET_METAL,
				FENCE_COLOR
			)
		)
	return solids


## The yard: open ground under the sky (MapInfo.open_area).
func get_open_rect() -> Rect2:
	if _surrounds_house():
		if not _open_rect.has_area():
			_open_rect = _pick_open_side()
		return _open_rect
	var box: AABB = _yard_box()
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)


## One side of the house, inside the fence, picked from the seed with the bigger ones likelier:
## the ground in front of it, behind it or past either end.
func _pick_open_side() -> Rect2:
	var fence: AABB = _fence_box()
	var lot := Rect2(fence.position.x, fence.position.z, fence.size.x, fence.size.z)
	var house: Rect2 = house_footprint.grow(HOUSE_CLEARANCE * _s)
	var sides: Array[Rect2] = [
		Rect2(house.end.x, lot.position.y, lot.end.x - house.end.x, lot.size.y),
		Rect2(lot.position.x, lot.position.y, house.position.x - lot.position.x, lot.size.y),
		Rect2(lot.position.x, lot.position.y, lot.size.x, house.position.y - lot.position.y),
		Rect2(lot.position.x, house.end.y, lot.size.x, lot.end.y - house.end.y),
	]
	var total: float = 0.0
	for side: Rect2 in sides:
		total += maxf(side.get_area(), 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed_value + 3
	var pick: float = rng.randf() * total
	for side: Rect2 in sides:
		pick -= maxf(side.get_area(), 0.0)
		if pick <= 0.0 and side.has_area():
			return side
	return sides[0]


## Where the chain-link runs: round the play bounds, or, with the house beside the yard, round
## the whole lot (a little in from the edge of the dirt), the house, the yard and the ground
## behind and beside the house all inside it.
func _fence_box() -> AABB:
	var box: AABB = get_play_bounds()
	if not _fences_the_lot():
		return box
	if _surrounds_house():
		# The region is the lot itself.
		var inset_lot: Rect2 = region.grow(-FENCE_INSET * structure_scale)
		return AABB(
			Vector3(inset_lot.position.x, box.position.y, inset_lot.position.y),
			Vector3(inset_lot.size.x, box.size.y, inset_lot.size.y)
		)
	var terrain: OpenTerrain = (
		_terrain if _terrain != null else get_node_or_null(terrain_path) as OpenTerrain
	)
	var dirt_half: Vector3 = terrain.get_world_extents() * 0.5
	var dirt_center: Vector3 = terrain.global_position
	var inset: float = FENCE_INSET * structure_scale
	return AABB(
		Vector3(
			dirt_center.x - dirt_half.x + inset, box.position.y, dirt_center.z - dirt_half.z + inset
		),
		Vector3((dirt_half.x - inset) * 2.0, box.size.y, (dirt_half.z - inset) * 2.0)
	)


## Whether the fence goes round the whole lot (a house beside the yard, on a shared terrain).
func _fences_the_lot() -> bool:
	return house_wall >= 0 and region.has_area()


## The yard in front of the house, where the beds stand and a game starts: the region inset as
## the fence would be on its open sides, and right up to the house's wall on that one; the
## whole fenced ground with no house beside it.
func _yard_box() -> AABB:
	var box: AABB = get_play_bounds()
	if _surrounds_house():
		# The lot round the house: everything inside the fence (the beds keep off the house
		# themselves, _bed_fits).
		return _fence_box()
	if house_wall < 0 or not region.has_area():
		return box
	var inset: float = FENCE_INSET * structure_scale
	var low := Vector2(region.position.x + inset, region.position.y + inset)
	var high := Vector2(region.end.x - inset, region.end.y - inset)
	match house_wall:
		0:
			low.y = region.position.y
		1:
			high.y = region.end.y
		2:
			low.x = region.position.x
		3:
			high.x = region.end.x
	return AABB(
		Vector3(low.x, box.position.y, low.y), Vector3(high.x - low.x, box.size.y, high.y - low.y)
	)


## Big backyard trees, beyond the fence or (round a whole lot) inside it: a trunk and a few
## canopy balls each, at _tree_spots.
func _build_trees() -> void:
	var trees := Node3D.new()
	trees.name = "Trees"
	add_child(trees)
	for spot: Vector3 in _tree_spots():
		var at: Vector3 = spot
		at.y = _dirt_height(_center) - 0.3 * _s
		var trunk_height: float = _rng.randf_range(4.0, 6.0) * _s
		var trunk_radius: float = _rng.randf_range(0.22, 0.32) * _s
		_cylinder(
			trees,
			"Trunk",
			trunk_radius,
			trunk_height,
			at + Vector3(0.0, trunk_height * 0.5, 0.0),
			Vector3.ZERO,
			_material(BARK_COLOR, 0.95, true)
		)
		var canopy_center: Vector3 = at + Vector3(0.0, trunk_height, 0.0)
		for index: int in 5:
			var radius: float = _rng.randf_range(1.8, CANOPY_RADIUS_MAX) * _s
			var offset := (
				Vector3(
					_rng.randf_range(-CANOPY_SPREAD, CANOPY_SPREAD),
					_rng.randf_range(-0.4, 1.6),
					_rng.randf_range(-CANOPY_SPREAD, CANOPY_SPREAD)
				)
				* _s
			)
			var ball := MeshInstance3D.new()
			ball.name = "Canopy"
			var sphere := SphereMesh.new()
			sphere.radius = radius
			sphere.height = radius * 1.8
			sphere.radial_segments = 14
			sphere.rings = 8
			ball.mesh = sphere
			ball.material_override = _material(
				CANOPY_COLORS[_rng.randi() % CANOPY_COLORS.size()], 0.95
			)
			ball.position = canopy_center + offset
			# Rain falls through the leaves (a canopy 5 m round would keep a whole patch of
			# lawn dry of streaks, at a bug's size): left out of the drops' heightfield.
			ball.layers = Weather.RAIN_THROUGH_LAYER
			trees.add_child(ball)


## Where this game's trees stand (world x/z): TREE_COUNT_MIN to TREE_COUNT_MAX of them, each
## somewhere TREE_REACH_MIN to TREE_REACH_MAX out past the fence, TREE_SPACING from the
## others, off the house's side and out of the water.
func _tree_spots() -> Array[Vector3]:
	var fence: AABB = _fence_box()
	var yard := Rect2(fence.position.x, fence.position.z, fence.size.x, fence.size.z)
	# Round a whole lot, trees grow inside its fence, clear of it, of the house and of the beds.
	var lot: Rect2 = yard.grow(-TREE_FENCE_CLEAR * _s)
	var spots: Array[Vector3] = []
	var count: int = _rng.randi_range(TREE_COUNT_MIN, TREE_COUNT_MAX)
	var tries: int = 0
	while spots.size() < count and tries < count * 40:
		tries += 1
		var flat: Vector2
		if _fences_the_lot():
			flat = Vector2(
				_rng.randf_range(lot.position.x, lot.end.x),
				_rng.randf_range(lot.position.y, lot.end.y)
			)
		else:
			var around: Rect2 = yard.grow(_rng.randf_range(TREE_REACH_MIN, TREE_REACH_MAX) * _s)
			flat = _on_outline(around, _rng.randf())
		var spot := Vector3(flat.x, 0.0, flat.y)
		if _too_near_house(spot) or _near_a_bed(spot) or _kept_clear(flat):
			continue
		var crowded: bool = false
		for other: Vector3 in spots:
			crowded = crowded or other.distance_to(spot) < TREE_SPACING * _s
		if crowded:
			continue
		spot.y = _dirt_height(spot)
		if _in_water(spot):
			continue
		spots.append(spot)
	return spots


## The point a share (0 to 1) of the way round a rectangle's outline.
static func _on_outline(rect: Rect2, share: float) -> Vector2:
	var along: float = share * (rect.size.x + rect.size.y) * 2.0
	if along < rect.size.x:
		return rect.position + Vector2(along, 0.0)
	along -= rect.size.x
	if along < rect.size.y:
		return Vector2(rect.end.x, rect.position.y + along)
	along -= rect.size.y
	if along < rect.size.x:
		return Vector2(rect.end.x - along, rect.end.y)
	along -= rect.size.x
	return Vector2(rect.position.x, rect.end.y - along)


## Whether a tree at a spot would reach the house: its widest canopy past the house's wall
## line or under its eaves. The house is on `house_wall`'s side of the yard, or (the garden
## map's scenery house) beyond the -x fence.
func _too_near_house(spot: Vector3) -> bool:
	var reach: float = (CANOPY_SPREAD + CANOPY_RADIUS_MAX + HOUSE_CLEARANCE) * _s
	var low := Vector2(_center.x - _half.x, _center.z - _half.z)
	var high := Vector2(_center.x + _half.x, _center.z + _half.z)
	if house_wall < 0 and not _surrounds_house():
		return spot.x < low.x + reach
	if _surrounds_house():
		var inside := Vector2(
			clampf(spot.x, house_footprint.position.x, house_footprint.end.x),
			clampf(spot.z, house_footprint.position.y, house_footprint.end.y)
		)
		return inside.distance_to(Vector2(spot.x, spot.z)) < reach
	# The house: beyond the yard's side on house_wall, as long as the yard is along it.
	var far: float = 1.0e7
	var house: Rect2
	match house_wall:
		0:
			house = Rect2(low.x, -far, high.x - low.x, far + low.y)
		1:
			house = Rect2(low.x, high.y, high.x - low.x, far)
		3:
			house = Rect2(high.x, low.y, far, high.y - low.y)
		_:
			house = Rect2(-far, low.y, far + low.x, high.y - low.y)
	var nearest := Vector2(
		clampf(spot.x, house.position.x, house.end.x), clampf(spot.z, house.position.y, house.end.y)
	)
	return nearest.distance_to(Vector2(spot.x, spot.z)) < reach


## Whether a tree's trunk at a spot would stand in a bed or on a feature, or crowd its edge.
func _near_a_bed(spot: Vector3) -> bool:
	if _on_feature(spot, TREE_BED_CLEAR * _s):
		return true
	for footprint: Dictionary in _footprints:
		var center: Vector3 = footprint["center"]
		var along_z: bool = footprint["along_z"]
		var length: float = footprint["length"]
		var width: float = footprint["width"]
		var size := Vector2(width, length) if along_z else Vector2(length, width)
		var bed := Rect2(Vector2(center.x, center.z) - size * 0.5, size)
		if bed.grow(TREE_BED_CLEAR * _s).has_point(Vector2(spot.x, spot.z)):
			return true
	return false


# --- Helpers ----------------------------------------------------------------------------------


func _dirt_height(point: Vector3) -> float:
	return _terrain.get_surface_height_at(Vector3(point.x, 0.0, point.z))


## Whether ground at a point lies under a lake or a river. Nothing grows in the water for now:
## no grass in a lake, no tree in a river.
func _in_water(ground: Vector3) -> bool:
	return MapInfo.in_generated_water(_terrain, ground)


func _box(
	parent: Node3D, box_name: String, size: Vector3, position: Vector3, material: Material
) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = box_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = position
	parent.add_child(mesh_instance)
	return mesh_instance


func _cylinder(
	parent: Node3D,
	cylinder_name: String,
	radius: float,
	length: float,
	position: Vector3,
	rotation_radians: Vector3,
	material: Material
) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = cylinder_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 12
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = position
	mesh_instance.rotation = rotation_radians
	parent.add_child(mesh_instance)


## A shared material per colour and roughness; vertex-coloured meshes multiply their colours in.
func _material(
	color: Color, roughness: float = 0.95, vertex_colors: bool = false
) -> StandardMaterial3D:
	var key: String = "%s|%.2f|%s" % [color.to_html(), roughness, vertex_colors]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.WHITE if vertex_colors else color
	material.vertex_color_use_as_albedo = vertex_colors
	material.roughness = roughness
	material.cull_mode = BaseMaterial3D.CULL_DISABLED if vertex_colors else BaseMaterial3D.CULL_BACK
	_materials[key] = material
	return material
