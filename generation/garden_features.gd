class_name GardenFeatures
extends RefCounted
## What a backyard has besides its raised beds, laid out from the garden's seed: a shed in a
## corner (a room a bug can walk into, by its door), compost bins against the fence, a patio
## at the foot of the house with a table, chairs and pots, a rain barrel by the house's wall,
## flower borders along the fence, a path from the house's steps (stepping stones, brick or
## gravel) to the shed or out across the yard, and, in what room the beds leave, a birdbath, a
## bench and pots. Each game rolls which of them it has, and where. GardenExtras lays out and
## builds the rest (arches, a vegetable patch, a gazebo, a tree, statues, a porch bed, a
## playhouse, a paddling pool, a pond, string lights, vines, a hose and the messy patches).
##
## Sizes are real metres (a 2.4 m shed, a 0.9 m compost bay), laid out in the garden's own
## frame (real metres from its centre, as the beds are) and built at the garden's scale as the
## terrain's own solids (TerrainStructures), so they dig and stand like the beds do. The pots
## and the borders are planted with the garden's plants (plants()).
##
## A feature is a Dictionary: "kind" (Kind), "rect" (its footprint, Rect2), "facing" (the way
## its front or door looks, a unit Vector2) and what its kind needs besides. A path's "pieces"
## are its stones or its stretches of brick or gravel, each a Dictionary with "rect" (where it
## lies, from above) and "at", "yaw", "size"; any feature with "pieces" (a hose, string lights'
## poles) covers only them (footprints()).

enum Kind {
	SHED,
	COMPOST,
	PATIO,
	RAIN_BARREL,
	BORDER,
	PATH,
	BIRDBATH,
	BENCH,
	POTS,
	ARCH,
	VEG_PATCH,
	GAZEBO,
	TREE,
	STATUE,
	PORCH_BED,
	PLAYHOUSE,
	PADDLING_POOL,
	POND,
	STRING_LIGHTS,
	VINES,
	HOSE,
	BARE_PATCH,
	WILD_CORNER,
}
enum Paving { STEPPING, BRICK, GRAVEL }
## A border's edge on the yard's side: none, a row of bricks, or concrete blocks.
enum Edging { NONE, BRICK, BLOCK }

## How often a game has each (a border can come twice).
const SHED_CHANCE: float = 0.6
const COMPOST_CHANCE: float = 0.55
const PATIO_CHANCE: float = 0.55
const RAIN_BARREL_CHANCE: float = 0.6
const BORDER_CHANCE: float = 0.7
const PATH_CHANCE: float = 0.8
const BIRDBATH_CHANCE: float = 0.5
const BENCH_CHANCE: float = 0.45
const POTS_CHANCE: float = 0.55
## A shed: its footprint (sold sizes), its walls, its floor over the ground, its roof's rise
## and eaves, its door and window, and how far in from the fence it stands.
const SHED_SIZES: Array[Vector2] = [Vector2(1.8, 1.2), Vector2(2.4, 1.8), Vector2(3.0, 2.4)]
const SHED_WALL: float = 2.0
const SHED_THICKNESS: float = 0.06
const SHED_FLOOR: float = 0.12
const SHED_RISE: float = 0.65
const SHED_EAVES: float = 0.15
const SHED_DOOR := Vector2(0.9, 1.85)
const SHED_WINDOW := Vector2(0.6, 0.45)
const SHED_WINDOW_SILL: float = 1.05
const FENCE_GAP: float = 0.25
## How often a shed has ivy up a side wall.
const SHED_IVY_CHANCE: float = 0.4
const SHED_COLORS: Array[Color] = [
	Color(0.47, 0.55, 0.42), Color(0.55, 0.22, 0.18), Color(0.6, 0.46, 0.32), Color(0.4, 0.47, 0.55)
]
const ROOF_COLOR := Color(0.2, 0.2, 0.22)
## Compost bays: their size, wall and the board height at the front (lower, to fork it out),
## how full they are, and how many in a row at most.
const COMPOST_SIZE: float = 0.9
const COMPOST_HEIGHT: float = 0.8
const COMPOST_FRONT: float = 0.4
const COMPOST_FILL: float = 0.55
const COMPOST_WALL: float = 0.05
const COMPOST_MAX: int = 3
const COMPOST_COLOR := Color(0.45, 0.33, 0.22)
const COMPOST_FILL_COLOR := Color(0.16, 0.11, 0.07)
## A patio: its size (along the house, out from it), its slab over the ground, its finishes,
## and its table and chairs.
const PATIO_ALONG := Vector2(3.0, 4.5)
const PATIO_OUT := Vector2(2.4, 3.4)
const PATIO_RAISE: float = 0.06
const PATIO_FINISHES: Array[Dictionary] = [
	{"material": TerrainMaterials.Kind.CONCRETE, "color": Color(0.62, 0.61, 0.58)},
	{"material": TerrainMaterials.Kind.BRICK, "color": Color(0.58, 0.3, 0.22)},
	{"material": TerrainMaterials.Kind.STONE, "color": Color(0.7, 0.64, 0.52)},
]
const TABLE_RADIUS: float = 0.45
const TABLE_HEIGHT: float = 0.72
const CHAIR_SEAT: float = 0.42
const CHAIR_HEIGHT: float = 0.45
const CHAIR_BACK: float = 0.42
const FURNITURE_COLORS: Array[Color] = [
	Color(0.5, 0.36, 0.24), Color(0.22, 0.24, 0.23), Color(0.85, 0.84, 0.8)
]
## A rain barrel: its radius, height and wall; set against the house.
const BARREL_RADIUS: float = 0.3
const BARREL_HEIGHT: float = 0.9
const BARREL_WALL: float = 0.03
const BARREL_COLORS: Array[Color] = [
	Color(0.2, 0.32, 0.22), Color(0.18, 0.25, 0.38), Color(0.15, 0.15, 0.15)
]
## A border along the fence: how deep and how long, its mulch, and the plants' spacing.
const BORDER_DEPTH := Vector2(0.6, 1.1)
const BORDER_LENGTH := Vector2(2.5, 7.0)
const BORDER_RAISE: float = 0.03
const MULCH_COLOR := Color(0.24, 0.15, 0.1)
const BORDER_SPACING: float = 0.35
## A border's edging: how often each (none, brick, block), and the blocks' size and colour.
const EDGING_SHARES: Array[float] = [0.4, 0.3, 0.3]
const BLOCK_EDGE := Vector3(0.4, 0.2, 0.15)
const BLOCK_COLOR := Color(0.6, 0.6, 0.57)
## A path: its paving's width, a stone's radius and the stones' spacing, a stretch's length,
## how high it lies over the ground, and how far its bends wander off the straight line.
const PATH_WIDTH: Dictionary = {Paving.STEPPING: 0.5, Paving.BRICK: 0.7, Paving.GRAVEL: 0.85}
const STONE_RADIUS := Vector2(0.18, 0.26)
const STONE_SPACING: float = 0.62
const PATH_STRETCH: float = 0.5
const PATH_RAISE: Dictionary = {Paving.STEPPING: 0.03, Paving.BRICK: 0.02, Paving.GRAVEL: 0.012}
const PATH_WANDER: float = 1.2
const PATH_COLORS: Dictionary = {
	Paving.STEPPING: Color(0.66, 0.64, 0.6),
	Paving.BRICK: Color(0.6, 0.28, 0.2),
	Paving.GRAVEL: Color(0.74, 0.71, 0.66),
}
const PATH_MATERIALS: Dictionary = {
	Paving.STEPPING: TerrainMaterials.Kind.STONE,
	Paving.BRICK: TerrainMaterials.Kind.BRICK,
	Paving.GRAVEL: TerrainMaterials.Kind.GRAVEL,
}
## A birdbath: its pedestal and bowl.
const BATH_PEDESTAL: float = 0.1
const BATH_BOWL: float = 0.33
const BATH_HEIGHT: float = 0.72
const BATH_DEPTH: float = 0.12
const STONE_COLOR := Color(0.72, 0.7, 0.66)
## A bench: its length, depth, seat height and back.
const BENCH_SIZE := Vector2(1.5, 0.45)
const BENCH_SEAT: float = 0.45
const BENCH_BACK: float = 0.88
## Pots: how many in a cluster, their radii and heights, and their colours.
const POT_COUNT := Vector2i(2, 5)
const POT_RADIUS := Vector2(0.14, 0.28)
const POT_HEIGHT := Vector2(0.25, 0.45)
const POT_WALL: float = 0.025
const POT_COLORS: Array[Color] = [
	Color(0.72, 0.38, 0.24), Color(0.62, 0.32, 0.22), Color(0.25, 0.38, 0.55), Color(0.5, 0.5, 0.48)
]
const SOIL_COLOR := Color(0.22, 0.16, 0.11)
## How far apart features keep (and the beds keep from them).
const GAP: float = 0.3
## Tries spent placing each.
const TRIES: int = 60


## The features that go down before the beds: the shed, compost, the patio and the barrel by
## the house, borders and a path. yard: where they may stand (the beds' yard); house: the
## house's footprint in the same frame (empty: none); steps: ground kept clear in front of its
## doors (the path starts at one); fits(rect): whether a footprint is open ground (in the yard,
## off the house, out of the water).
static func lay_out(
	rng: RandomNumberGenerator, yard: Rect2, house: Rect2, steps: Array[Rect2], fits: Callable
) -> Array[Dictionary]:
	var placed: Array[Dictionary] = []
	if rng.randf() < SHED_CHANCE:
		_add(placed, _shed(rng, yard, fits, placed))
	if rng.randf() < GardenExtras.GAZEBO_CHANCE:
		_add(placed, GardenExtras.gazebo(rng, yard, house, fits, placed))
	if rng.randf() < COMPOST_CHANCE:
		_add(placed, _compost(rng, yard, fits, placed))
	if house.has_area() and rng.randf() < PATIO_CHANCE:
		_add(placed, _patio(rng, house, fits, placed))
	if rng.randf() < GardenExtras.PORCH_BED_CHANCE:
		_add(placed, GardenExtras.porch_bed(rng, house, steps, fits, placed))
	if house.has_area() and rng.randf() < RAIN_BARREL_CHANCE:
		_add(placed, _barrel(rng, house, fits, placed))
	for border: int in 2:
		if rng.randf() < BORDER_CHANCE * (1.0 if border == 0 else 0.5):
			_add(placed, _border(rng, yard, fits, placed))
	if rng.randf() < GardenExtras.WILD_CORNER_CHANCE:
		_add(placed, GardenExtras.wild_corner(rng, yard, fits, placed))
	if rng.randf() < GardenExtras.VEG_PATCH_CHANCE:
		_add(placed, GardenExtras.veg_patch(rng, yard, house, fits, placed))
	if rng.randf() < GardenExtras.POND_CHANCE:
		_add(placed, GardenExtras.pond(rng, yard, house, fits, placed))
	if rng.randf() < GardenExtras.TREE_CHANCE:
		_add(placed, GardenExtras.tree(rng, yard, house, fits, placed))
	if rng.randf() < GardenExtras.PLAYHOUSE_CHANCE:
		_add(placed, GardenExtras.playhouse(rng, yard, house, fits, placed))
	if rng.randf() < PATH_CHANCE:
		_add(placed, _path(rng, yard, house, steps, fits, placed))
	if rng.randf() < GardenExtras.ARCH_CHANCE:
		_add(placed, GardenExtras.arch(rng, yard, fits, placed))
	if rng.randf() < GardenExtras.VINES_CHANCE:
		_add(placed, GardenExtras.vines(rng, yard, house, fits, placed))
	return placed


## The features that take what room the beds left: a birdbath, a bench, pots, a paddling
## pool, a dug patch, statues, string lights and a hose. taken: the footprints already down
## (beds and the first features); features: the first features themselves; beds: the beds'.
static func lay_out_after(
	rng: RandomNumberGenerator,
	yard: Rect2,
	house: Rect2,
	fits: Callable,
	taken: Array[Rect2],
	features: Array[Dictionary] = [],
	beds: Array[Rect2] = []
) -> Array[Dictionary]:
	var placed: Array[Dictionary] = []
	var blockers: Array[Dictionary] = []
	for rect: Rect2 in taken:
		blockers.append({"kind": -1, "rect": rect})
	if rng.randf() < BIRDBATH_CHANCE:
		_add(placed, _birdbath(rng, yard, fits, blockers + placed), blockers)
	if rng.randf() < BENCH_CHANCE:
		_add(placed, _bench(rng, yard, fits, blockers + placed), blockers)
	if rng.randf() < POTS_CHANCE:
		_add(placed, _pots(rng, yard, house, fits, blockers + placed), blockers)
	if rng.randf() < GardenExtras.PADDLING_POOL_CHANCE:
		_add(
			placed, GardenExtras.paddling_pool(rng, yard, house, fits, blockers + placed), blockers
		)
	if rng.randf() < GardenExtras.BARE_PATCH_CHANCE:
		_add(placed, GardenExtras.bare_patch(rng, yard, house, fits, blockers + placed), blockers)
	if rng.randf() < GardenExtras.STATUE_CHANCE:
		for statue: Dictionary in GardenExtras.statues(rng, yard, house, fits, blockers + placed):
			_add(placed, statue, blockers)
	if rng.randf() < GardenExtras.STRING_LIGHTS_CHANCE:
		_add(
			placed,
			GardenExtras.string_lights(rng, yard, house, fits, features + placed, blockers),
			blockers
		)
	if rng.randf() < GardenExtras.HOSE_CHANCE:
		_add(placed, GardenExtras.hose(rng, yard, house, fits, features + placed, beds), blockers)
	return placed


## Every footprint the features cover, a path's (or a hose's, or string lights') pieces each.
static func footprints(features: Array[Dictionary]) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for feature: Dictionary in features:
		if feature.has("pieces"):
			for piece: Dictionary in feature["pieces"]:
				rects.append(piece["rect"])
		else:
			rects.append(feature["rect"])
	return rects


## Whether a rect comes within gap of any of the features.
static func crowds(features: Array[Dictionary], rect: Rect2, gap: float) -> bool:
	for taken: Rect2 in footprints(features):
		if taken.grow(gap).intersects(rect):
			return true
	return false


static func kind_name(kind: int) -> String:
	return str(Kind.keys()[kind]).to_lower().replace("_", " ")


static func _add(
	placed: Array[Dictionary], feature: Dictionary, others: Array[Dictionary] = []
) -> void:
	if feature.is_empty():
		return
	placed.append(feature)
	others.append(feature)


static func _open(rect: Rect2, fits: Callable, placed: Array[Dictionary]) -> bool:
	if crowds(placed, rect, GAP):
		return false
	return not fits.is_valid() or bool(fits.call(rect))


# --- Laying out ----------------------------------------------------------------------------------


## A shed in a corner of the yard, its door on the side looking into the yard.
static func _shed(
	rng: RandomNumberGenerator, yard: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	var size: Vector2 = SHED_SIZES[rng.randi_range(0, SHED_SIZES.size() - 1)]
	var corners: Array[int] = [0, 1, 2, 3]
	_shuffle(rng, corners)
	for corner: int in corners:
		for turned: bool in [false, true]:
			var footprint: Vector2 = Vector2(size.y, size.x) if turned else size
			var low_x: bool = corner % 2 == 0
			var low_y: bool = corner < 2
			var at := Vector2(
				yard.position.x + FENCE_GAP if low_x else yard.end.x - FENCE_GAP - footprint.x,
				yard.position.y + FENCE_GAP if low_y else yard.end.y - FENCE_GAP - footprint.y
			)
			var rect := Rect2(at, footprint)
			if not _open(rect, fits, placed):
				continue
			# The door on a long side, looking away from the fence behind it.
			var facing := (
				Vector2(0.0, 1.0 if low_y else -1.0)
				if footprint.x >= footprint.y
				else Vector2(1.0 if low_x else -1.0, 0.0)
			)
			return {
				"kind": Kind.SHED,
				"rect": rect,
				"facing": facing,
				"color": SHED_COLORS[rng.randi_range(0, SHED_COLORS.size() - 1)],
				"window": rng.randf() < 0.7,
				"ivy": rng.randf() < SHED_IVY_CHANCE,
			}
	return {}


## A row of compost bays against the fence, their low boards looking into the yard.
static func _compost(
	rng: RandomNumberGenerator, yard: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	var count: int = rng.randi_range(1, COMPOST_MAX)
	var along: float = count * COMPOST_SIZE + (count - 1) * COMPOST_WALL
	for attempt: int in TRIES:
		var placing: Dictionary = _against_fence(rng, yard, along, COMPOST_SIZE)
		var rect: Rect2 = placing["rect"]
		if _open(rect, fits, placed):
			return {"kind": Kind.COMPOST, "rect": rect, "facing": placing["facing"], "bays": count}
	return {}


## A patio at the foot of the house, with its table, chairs and pots.
static func _patio(
	rng: RandomNumberGenerator, house: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	for attempt: int in TRIES:
		var along: float = rng.randf_range(PATIO_ALONG.x, PATIO_ALONG.y)
		var out: float = rng.randf_range(PATIO_OUT.x, PATIO_OUT.y)
		var placing: Dictionary = _against_house(rng, house, along, out, 0.02)
		var rect: Rect2 = placing["rect"]
		if not _open(rect, fits, placed):
			continue
		var finish: Dictionary = PATIO_FINISHES[rng.randi_range(0, PATIO_FINISHES.size() - 1)]
		var furniture: Color = FURNITURE_COLORS[rng.randi_range(0, FURNITURE_COLORS.size() - 1)]
		var table: Vector2 = rect.get_center() + (placing["facing"] as Vector2) * out * 0.1
		var chairs: Array[Vector2] = []
		var count: int = rng.randi_range(2, 4)
		var turn: float = rng.randf() * TAU
		for index: int in count:
			var angle: float = turn + TAU * index / count
			chairs.append(table + Vector2(cos(angle), sin(angle)) * (TABLE_RADIUS + 0.32))
		var pots: Array[Dictionary] = []
		for corner: Vector2 in [Vector2(0.12, 0.12), Vector2(0.88, 0.12), Vector2(0.12, 0.88)]:
			if rng.randf() < 0.6:
				var pot_at: Vector2 = rect.position + rect.size * corner
				pots.append(_pot(rng, pot_at))
		return {
			"kind": Kind.PATIO,
			"rect": rect,
			"facing": placing["facing"],
			"material": finish["material"],
			"color": finish["color"],
			"furniture": furniture,
			"table": table,
			"chairs": chairs,
			"pots": pots,
		}
	return {}


## A rain barrel against the house's wall, toward one of its ends.
static func _barrel(
	rng: RandomNumberGenerator, house: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	var side: float = BARREL_RADIUS * 2.0
	for attempt: int in TRIES:
		var placing: Dictionary = _against_house(rng, house, side, side, 0.05)
		var rect: Rect2 = placing["rect"]
		if _open(rect, fits, placed):
			return {
				"kind": Kind.RAIN_BARREL,
				"rect": rect,
				"facing": placing["facing"],
				"color": BARREL_COLORS[rng.randi_range(0, BARREL_COLORS.size() - 1)],
			}
	return {}


## A flower border along the fence: mulch, planted in rows.
static func _border(
	rng: RandomNumberGenerator, yard: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	for attempt: int in TRIES:
		var length: float = rng.randf_range(BORDER_LENGTH.x, BORDER_LENGTH.y)
		var depth: float = rng.randf_range(BORDER_DEPTH.x, BORDER_DEPTH.y)
		var placing: Dictionary = _against_fence(rng, yard, length, depth)
		var rect: Rect2 = placing["rect"]
		if _open(rect, fits, placed):
			return {
				"kind": Kind.BORDER,
				"rect": rect,
				"facing": placing["facing"],
				"edging": _pick(rng, EDGING_SHARES),
			}
	return {}


## A path: from the foot of the house's steps (or the patio, or the house's side) out to the
## shed's door, the compost or across the yard, wandering a little; pieces that would land on
## another feature are left out.
static func _path(
	rng: RandomNumberGenerator,
	yard: Rect2,
	house: Rect2,
	steps: Array[Rect2],
	fits: Callable,
	placed: Array[Dictionary]
) -> Dictionary:
	var paving: Paving = rng.randi_range(0, Paving.size() - 1) as Paving
	var width: float = PATH_WIDTH[paving]
	var start: Vector2 = Vector2.INF
	var start_feature: Dictionary = {}
	for feature: Dictionary in placed:
		if int(feature["kind"]) == Kind.PATIO:
			start_feature = feature
			start = _front_of(feature, width * 0.5)
	if start == Vector2.INF and not steps.is_empty() and house.has_area():
		var step: Rect2 = steps[rng.randi_range(0, steps.size() - 1)]
		var out: Vector2 = _outward(house, step.get_center())
		start = step.get_center() + out * (_half_across(step, out) + width * 0.6)
	if start == Vector2.INF and house.has_area():
		var side: Dictionary = _against_house(rng, house, width, width, 0.1)
		start = (side["rect"] as Rect2).get_center()
	if start == Vector2.INF:
		start = _on_edge(rng, yard, width)
	var end: Vector2 = Vector2.INF
	var end_feature: Dictionary = {}
	for kind: int in [Kind.SHED, Kind.COMPOST]:
		for feature: Dictionary in placed:
			if end == Vector2.INF and int(feature["kind"]) == kind:
				end_feature = feature
				end = _front_of(feature, width * 0.8)
	if end == Vector2.INF:
		var far: Vector2 = yard.get_center() + (yard.get_center() - start)
		end = Vector2(
			clampf(far.x, yard.position.x + width, yard.end.x - width),
			clampf(far.y, yard.position.y + width, yard.end.y - width)
		)
	if start.distance_to(end) < 2.0:
		return {}
	var line: Vector2 = end - start
	var side_way := Vector2(-line.y, line.x).normalized()
	var points: Array[Vector2] = [
		start,
		start.lerp(end, 0.33) + side_way * rng.randf_range(-PATH_WANDER, PATH_WANDER),
		start.lerp(end, 0.66) + side_way * rng.randf_range(-PATH_WANDER, PATH_WANDER),
		end,
	]
	var others: Array[Dictionary] = []
	for feature: Dictionary in placed:
		if feature != start_feature and feature != end_feature:
			others.append(feature)
	var pieces: Array[Dictionary] = []
	var spacing: float = STONE_SPACING if paving == Paving.STEPPING else PATH_STRETCH * 0.8
	for piece_at: Dictionary in _along(points, spacing):
		var at: Vector2 = piece_at["at"]
		var yaw: float = piece_at["yaw"]
		var size := Vector2(PATH_STRETCH, width)
		if paving == Paving.STEPPING:
			var radius: float = rng.randf_range(STONE_RADIUS.x, STONE_RADIUS.y)
			size = Vector2(radius, radius) * 2.0
			at += Vector2(-sin(yaw), cos(yaw)) * rng.randf_range(-0.06, 0.06)
		var rect: Rect2 = _turned_rect(at, size, yaw)
		if crowds(others, rect, 0.05) or (house.has_area() and house.intersects(rect)):
			continue
		if fits.is_valid() and not bool(fits.call(rect)):
			continue
		pieces.append({"rect": rect, "at": at, "yaw": yaw, "size": size})
	if pieces.size() < 3:
		return {}
	var bounds: Rect2 = pieces[0]["rect"]
	for piece: Dictionary in pieces:
		bounds = bounds.merge(piece["rect"])
	return {
		"kind": Kind.PATH,
		"rect": bounds,
		"facing": line.normalized(),
		"paving": paving,
		"points": points,
		"pieces": pieces,
	}


static func _birdbath(
	rng: RandomNumberGenerator, yard: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	var side: float = BATH_BOWL * 2.0
	for attempt: int in TRIES:
		var at := Vector2(
			rng.randf_range(yard.position.x + 1.0, yard.end.x - 1.0 - side),
			rng.randf_range(yard.position.y + 1.0, yard.end.y - 1.0 - side)
		)
		var rect := Rect2(at, Vector2(side, side))
		if _open(rect, fits, placed):
			return {"kind": Kind.BIRDBATH, "rect": rect, "facing": Vector2.UP}
	return {}


static func _bench(
	rng: RandomNumberGenerator, yard: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	for attempt: int in TRIES:
		var placing: Dictionary = _against_fence(rng, yard, BENCH_SIZE.x, BENCH_SIZE.y)
		var rect: Rect2 = placing["rect"]
		if _open(rect, fits, placed):
			return {
				"kind": Kind.BENCH,
				"rect": rect,
				"facing": placing["facing"],
				"color": FURNITURE_COLORS[rng.randi_range(0, FURNITURE_COLORS.size() - 1)],
			}
	return {}


## A cluster of pots, by the house's wall where there is a house, else by the fence.
static func _pots(
	rng: RandomNumberGenerator, yard: Rect2, house: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	var count: int = rng.randi_range(POT_COUNT.x, POT_COUNT.y)
	var span: float = count * POT_RADIUS.y * 2.0
	for attempt: int in TRIES:
		var placing: Dictionary = (
			_against_house(rng, house, span, POT_RADIUS.y * 2.4, 0.08)
			if house.has_area()
			else _against_fence(rng, yard, span, POT_RADIUS.y * 2.4)
		)
		var rect: Rect2 = placing["rect"]
		if not _open(rect, fits, placed):
			continue
		var pots: Array[Dictionary] = []
		var across: bool = rect.size.x >= rect.size.y
		for index: int in count:
			var share: float = (index + 0.5) / count
			var at: Vector2 = (
				Vector2(rect.position.x + rect.size.x * share, rect.get_center().y)
				if across
				else Vector2(rect.get_center().x, rect.position.y + rect.size.y * share)
			)
			pots.append(_pot(rng, at))
		return {"kind": Kind.POTS, "rect": rect, "facing": placing["facing"], "pots": pots}
	return {}


static func _pot(rng: RandomNumberGenerator, at: Vector2) -> Dictionary:
	return {
		"at": at,
		"radius": rng.randf_range(POT_RADIUS.x, POT_RADIUS.y),
		"height": rng.randf_range(POT_HEIGHT.x, POT_HEIGHT.y),
		"color": POT_COLORS[rng.randi_range(0, POT_COLORS.size() - 1)],
		"plant": rng.randi_range(0, 2),
	}


# --- Places ------------------------------------------------------------------------------------


## A footprint `along` long and `depth` deep against one of the yard's sides, anywhere along it,
## looking into the yard.
static func _against_fence(
	rng: RandomNumberGenerator, yard: Rect2, along: float, depth: float
) -> Dictionary:
	var side: int = rng.randi_range(0, 3)
	var rect: Rect2
	var facing: Vector2
	if side < 2:
		var x: float = rng.randf_range(yard.position.x, maxf(yard.end.x - along, yard.position.x))
		var y: float = yard.position.y + FENCE_GAP if side == 0 else yard.end.y - FENCE_GAP - depth
		rect = Rect2(x, y, along, depth)
		facing = Vector2(0.0, 1.0 if side == 0 else -1.0)
	else:
		var y: float = rng.randf_range(yard.position.y, maxf(yard.end.y - along, yard.position.y))
		var x: float = yard.position.x + FENCE_GAP if side == 2 else yard.end.x - FENCE_GAP - depth
		rect = Rect2(x, y, depth, along)
		facing = Vector2(1.0 if side == 2 else -1.0, 0.0)
	return {"rect": rect, "facing": facing}


## A footprint `along` long and `out` deep against one of the house's walls, `gap` off it,
## anywhere along it, looking away from the house.
static func _against_house(
	rng: RandomNumberGenerator, house: Rect2, along: float, out: float, gap: float
) -> Dictionary:
	var side: int = rng.randi_range(0, 3)
	var rect: Rect2
	var facing: Vector2
	if side < 2:
		var x: float = rng.randf_range(
			house.position.x, maxf(house.end.x - along, house.position.x)
		)
		var y: float = house.position.y - gap - out if side == 0 else house.end.y + gap
		rect = Rect2(x, y, along, out)
		facing = Vector2(0.0, -1.0 if side == 0 else 1.0)
	else:
		var y: float = rng.randf_range(
			house.position.y, maxf(house.end.y - along, house.position.y)
		)
		var x: float = house.position.x - gap - out if side == 2 else house.end.x + gap
		rect = Rect2(x, y, out, along)
		facing = Vector2(-1.0 if side == 2 else 1.0, 0.0)
	return {"rect": rect, "facing": facing}


## A point a little inside one of the yard's sides.
static func _on_edge(rng: RandomNumberGenerator, yard: Rect2, inset: float) -> Vector2:
	var inner: Rect2 = yard.grow(-inset)
	match rng.randi_range(0, 3):
		0:
			return Vector2(rng.randf_range(inner.position.x, inner.end.x), inner.position.y)
		1:
			return Vector2(rng.randf_range(inner.position.x, inner.end.x), inner.end.y)
		2:
			return Vector2(inner.position.x, rng.randf_range(inner.position.y, inner.end.y))
	return Vector2(inner.end.x, rng.randf_range(inner.position.y, inner.end.y))


## The ground just in front of a feature (out from its facing side, by `out`).
static func _front_of(feature: Dictionary, out: float) -> Vector2:
	var rect: Rect2 = feature["rect"]
	var facing: Vector2 = feature["facing"]
	return rect.get_center() + facing * (_half_across(rect, facing) + out)


## Half a rect's size along an axis direction.
static func _half_across(rect: Rect2, direction: Vector2) -> float:
	return absf(direction.x) * rect.size.x * 0.5 + absf(direction.y) * rect.size.y * 0.5


## The way out of the house past a point by it: square to the wall it is nearest.
static func _outward(house: Rect2, point: Vector2) -> Vector2:
	var distances: Array[float] = [
		absf(point.y - house.position.y),
		absf(point.y - house.end.y),
		absf(point.x - house.position.x),
		absf(point.x - house.end.x),
	]
	var nearest: int = distances.find(distances.min())
	return [Vector2(0.0, -1.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(1.0, 0.0)][nearest]


## Points every `spacing` along a polyline, each with the way the line runs there (yaw about
## y: 0 along +x).
static func _along(points: Array[Vector2], spacing: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var carried: float = spacing * 0.5
	for index: int in points.size() - 1:
		var from: Vector2 = points[index]
		var to: Vector2 = points[index + 1]
		var length: float = from.distance_to(to)
		if length <= 0.0:
			continue
		var yaw: float = atan2(to.y - from.y, to.x - from.x)
		var walked: float = carried
		while walked <= length:
			out.append({"at": from.lerp(to, walked / length), "yaw": yaw})
			walked += spacing
		carried = walked - length
	return out


## The footprint (from above, square to the axes) of a rect of a size turned by yaw about its
## middle.
static func _turned_rect(at: Vector2, size: Vector2, yaw: float) -> Rect2:
	var across := Vector2(
		absf(cos(yaw)) * size.x + absf(sin(yaw)) * size.y,
		absf(sin(yaw)) * size.x + absf(cos(yaw)) * size.y
	)
	return Rect2(at - across * 0.5, across)


## An index drawn by shares.
static func _pick(rng: RandomNumberGenerator, shares: Array[float]) -> int:
	var total: float = 0.0
	for share: float in shares:
		total += share
	var drawn: float = rng.randf() * total
	for index: int in shares.size():
		drawn -= shares[index]
		if drawn <= 0.0:
			return index
	return shares.size() - 1


static func _shuffle(rng: RandomNumberGenerator, items: Array) -> void:
	for index: int in range(items.size() - 1, 0, -1):
		var swap: int = rng.randi_range(0, index)
		var held: Variant = items[index]
		items[index] = items[swap]
		items[swap] = held


# --- Building ------------------------------------------------------------------------------------


## A feature as the terrain's own solids. origin: the garden's centre in the world (its y
## unused); scale: world metres per real metre; ground(world Vector3) -> the dirt's height
## there; lap: how far a piece reaches into what it stands on (TerrainStructures.overlap).
static func solids(
	feature: Dictionary, origin: Vector3, scale: float, ground: Callable, lap: float
) -> Array[Dictionary]:
	var builder := _Builder.new(origin, scale, ground, lap)
	match int(feature["kind"]):
		Kind.SHED:
			builder.shed(feature)
		Kind.COMPOST:
			builder.compost(feature)
		Kind.PATIO:
			builder.patio(feature)
		Kind.RAIN_BARREL:
			builder.barrel(feature)
		Kind.BORDER:
			builder.border(feature)
		Kind.PATH:
			builder.path(feature)
		Kind.BIRDBATH:
			builder.birdbath(feature)
		Kind.BENCH:
			builder.bench(feature)
		Kind.POTS:
			for pot: Dictionary in feature["pots"]:
				builder.pot(pot)
		_:
			GardenExtras.solids(feature, builder)
	return builder.out


## The plants a feature grows (its pots', its border's, a shed's ivy and GardenExtras'): each
## {"at" (world, on the soil), "kind" (GardenBuilder.Plant), "size" (a share of the usual)},
## and "normal" for one growing out of a wall (the way its leaves face).
static func plants(
	feature: Dictionary, origin: Vector3, scale: float, ground: Callable, rng: RandomNumberGenerator
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var builder := _Builder.new(origin, scale, ground, 0.0)
	var kinds: Array[int] = [
		GardenBuilder.Plant.MARIGOLD, GardenBuilder.Plant.PEPPER, GardenBuilder.Plant.BEAN
	]
	var pots: Array = feature.get("pots", [])
	for pot: Dictionary in pots:
		var at: Vector3 = builder.world(pot["at"])
		# On the patio's deck, or on the ground (as solids() stands them).
		if int(feature["kind"]) == Kind.PATIO:
			at.y = builder.high(feature["rect"]) + PATIO_RAISE * scale
		else:
			at.y = builder.high(Rect2(pot["at"], Vector2.ZERO).grow(pot["radius"]))
		at.y += (float(pot["height"]) - 0.03) * scale
		out.append({"at": at, "kind": kinds[int(pot["plant"])], "size": 0.9})
	if int(feature["kind"]) == Kind.BORDER:
		var rect: Rect2 = feature["rect"]
		var top: float = builder.high(rect) + BORDER_RAISE * scale
		var columns: int = maxi(int(rect.size.x / BORDER_SPACING), 1)
		var rows: int = maxi(int(rect.size.y / BORDER_SPACING), 1)
		for column: int in columns:
			for row: int in rows:
				var spot := Vector2(
					rect.position.x + (column + 0.5) * rect.size.x / columns,
					rect.position.y + (row + 0.5) * rect.size.y / rows
				)
				spot += Vector2(rng.randf_range(-0.08, 0.08), rng.randf_range(-0.08, 0.08))
				var at: Vector3 = builder.world(spot)
				at.y = top
				var kind: int = kinds[(column + row) % kinds.size()]
				out.append({"at": at, "kind": kind, "size": rng.randf_range(0.85, 1.25)})
	if int(feature["kind"]) == Kind.SHED and bool(feature.get("ivy", false)):
		# Up the wall to the door's left, from the ground.
		var facing: Vector2 = feature["facing"]
		var left := Vector2(facing.y, -facing.x)
		var rect: Rect2 = feature["rect"]
		var wall: Vector2 = rect.get_center() + left * _half_across(rect, left)
		var along := Vector2(absf(facing.x), absf(facing.y))
		var span: float = _half_across(rect, along) * 2.0
		out.append_array(
			GardenExtras.wall_vines(
				builder, wall, left, along, span * 0.7, SHED_WALL * 0.9, builder.high(rect), rng
			)
		)
	out.append_array(GardenExtras.plants(feature, builder, rng))
	return out


## Builds the solids of one feature, in world metres.
class _Builder:
	var out: Array[Dictionary] = []
	var origin: Vector3
	var scale: float
	var ground: Callable
	var lap: float

	func _init(at: Vector3, world_scale: float, dirt: Callable, overlap: float) -> void:
		origin = at
		scale = world_scale
		ground = dirt
		lap = overlap

	## A point of the garden's frame (real metres) in the world, at height 0.
	func world(point: Vector2) -> Vector3:
		return Vector3(origin.x + point.x * scale, 0.0, origin.z + point.y * scale)

	## A rect of the garden's frame in the world (x/z).
	func world_rect(rect: Rect2) -> Rect2:
		return Rect2(Vector2(origin.x, origin.z) + rect.position * scale, rect.size * scale)

	## The dirt's lowest and highest under a footprint (its corners and middle).
	func low(rect: Rect2) -> float:
		return _heights(rect).min()

	func high(rect: Rect2) -> float:
		return _heights(rect).max()

	func _heights(rect: Rect2) -> Array[float]:
		var heights: Array[float] = []
		for share: Vector2 in [
			Vector2(0.5, 0.5), Vector2.ZERO, Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2.ONE
		]:
			heights.append(float(ground.call(world(rect.position + rect.size * share))))
		return heights

	## A box over a footprint (garden frame) from bottom to top (world y).
	func block(
		rect: Rect2, bottom: float, top: float, kind: int, color: Color, holes: Array[AABB] = []
	) -> Dictionary:
		var area: Rect2 = world_rect(rect)
		var middle: Vector2 = area.get_center()
		var piece: Dictionary = TerrainStructures.box(
			Vector3(area.size.x, top - bottom, area.size.y),
			Vector3(middle.x, (top + bottom) * 0.5, middle.y),
			kind as TerrainMaterials.Kind,
			color
		)
		if not holes.is_empty():
			piece["holes"] = holes
		out.append(piece)
		return piece

	## A round post or disc (a stadium as long as it is wide) at a point, bottom to top.
	func disc(
		at: Vector2, radius: float, bottom: float, top: float, kind: int, color: Color, shell: float
	) -> void:
		var middle: Vector3 = world(at)
		var tint: Color = color
		tint.a = 0.0
		var piece: Dictionary = {
			"center": Vector3(middle.x, bottom, middle.z),
			"half_length": radius * scale,
			"radius": radius * scale,
			"height": top - bottom,
			"material": kind,
			"tint": tint,
		}
		if shell > 0.0:
			piece["shell"] = shell * scale
		out.append(piece)

	## A hole (world AABB) over a footprint of the garden's frame, bottom to top.
	func hole(rect: Rect2, bottom: float, top: float) -> AABB:
		var area: Rect2 = world_rect(rect)
		return AABB(
			Vector3(area.position.x, bottom, area.position.y),
			Vector3(area.size.x, top - bottom, area.size.y)
		)

	func shed(feature: Dictionary) -> void:
		var rect: Rect2 = feature["rect"]
		var facing: Vector2 = feature["facing"]
		var buried: float = low(rect) - 3.0
		var floor_top: float = high(rect) + SHED_FLOOR * scale
		var wall_top: float = floor_top + SHED_WALL * scale
		var inside: Rect2 = rect.grow(-SHED_THICKNESS)
		var holes: Array[AABB] = [hole(inside, floor_top, wall_top + lap)]
		# The door, through the middle of the wall its facing looks out of.
		var door_center: Vector2 = (
			rect.get_center() + facing * GardenFeatures._half_across(rect, facing)
		)
		var door_size := Vector2(
			SHED_DOOR.x if facing.x == 0.0 else SHED_THICKNESS * 4.0,
			SHED_DOOR.x if facing.y == 0.0 else SHED_THICKNESS * 4.0
		)
		holes.append(
			hole(
				Rect2(door_center - door_size * 0.5, door_size),
				floor_top,
				floor_top + SHED_DOOR.y * scale
			)
		)
		if bool(feature.get("window", false)):
			# A window in the wall to the door's right.
			var right := Vector2(-facing.y, facing.x)
			var window_center: Vector2 = (
				rect.get_center() + right * GardenFeatures._half_across(rect, right)
			)
			var window_size := Vector2(
				SHED_WINDOW.x if right.x == 0.0 else SHED_THICKNESS * 4.0,
				SHED_WINDOW.x if right.y == 0.0 else SHED_THICKNESS * 4.0
			)
			var sill: float = floor_top + SHED_WINDOW_SILL * scale
			holes.append(
				hole(
					Rect2(window_center - window_size * 0.5, window_size),
					sill,
					sill + SHED_WINDOW.y * scale
				)
			)
		block(rect, buried, wall_top, TerrainMaterials.Kind.WOOD, feature["color"], holes)
		# A gable roof over the walls and the eaves, its ridge along the long side.
		gable(
			rect.grow(SHED_EAVES),
			wall_top - lap,
			wall_top + SHED_RISE * scale,
			TerrainMaterials.Kind.SHINGLES,
			ROOF_COLOR
		)

	## A gable roof over a footprint (garden frame), its ridge along the longer side at ridge_y.
	func gable(rect: Rect2, bottom: float, ridge_y: float, kind: int, color: Color) -> Dictionary:
		var roof: Dictionary = block(rect, bottom, ridge_y, kind, color)
		var area: Rect2 = world_rect(rect)
		var middle: Vector2 = area.get_center()
		var ridge := Vector3(middle.x, ridge_y, middle.y)
		var rise: float = ridge_y - bottom
		var planes: Array[Plane] = []
		if area.size.x >= area.size.y:
			var slope: float = rise / (area.size.y * 0.5)
			planes.append(Plane(Vector3(0.0, 1.0, -slope).normalized(), ridge))
			planes.append(Plane(Vector3(0.0, 1.0, slope).normalized(), ridge))
		else:
			var slope: float = rise / (area.size.x * 0.5)
			planes.append(Plane(Vector3(-slope, 1.0, 0.0).normalized(), ridge))
			planes.append(Plane(Vector3(slope, 1.0, 0.0).normalized(), ridge))
		roof["planes"] = planes
		return roof

	## A pyramid roof over a footprint (garden frame), from bottom up to its apex over the middle.
	func pyramid(rect: Rect2, bottom: float, apex: float, kind: int, color: Color) -> Dictionary:
		var roof: Dictionary = block(rect, bottom, apex, kind, color)
		var area: Rect2 = world_rect(rect)
		var middle: Vector2 = area.get_center()
		var top := Vector3(middle.x, apex, middle.y)
		var slope_x: float = (apex - bottom) / (area.size.x * 0.5)
		var slope_z: float = (apex - bottom) / (area.size.y * 0.5)
		var planes: Array[Plane] = [
			Plane(Vector3(slope_x, 1.0, 0.0).normalized(), top),
			Plane(Vector3(-slope_x, 1.0, 0.0).normalized(), top),
			Plane(Vector3(0.0, 1.0, slope_z).normalized(), top),
			Plane(Vector3(0.0, 1.0, -slope_z).normalized(), top),
		]
		roof["planes"] = planes
		return roof

	## A box turned by yaw about the vertical (its x along the yaw, its z across) and then by
	## `tilt` in its own frame: its middle at a point of the garden's frame and a world height,
	## its size in real metres.
	func turned(
		at: Vector2,
		center_y: float,
		size: Vector3,
		yaw: float,
		kind: int,
		color: Color,
		tilt: Basis = Basis()
	) -> Dictionary:
		var middle: Vector3 = world(at)
		var piece: Dictionary = TerrainStructures.box(
			size * scale,
			Vector3(middle.x, center_y, middle.z),
			kind as TerrainMaterials.Kind,
			color
		)
		piece["basis"] = Basis(Vector3.UP, -yaw) * tilt
		out.append(piece)
		return piece

	## A stadium (half_length and radius in real metres, its length along z or x) at a point,
	## bottom to top (world y): a wall `shell` thick if over 0, cut by `planes`.
	func oval(
		at: Vector2,
		half_length: float,
		radius: float,
		bottom: float,
		top: float,
		along_z: bool,
		kind: int,
		color: Color,
		shell: float = 0.0,
		planes: Array[Plane] = []
	) -> Dictionary:
		var middle: Vector3 = world(at)
		var tint: Color = color
		tint.a = 0.0
		var piece: Dictionary = {
			"center": Vector3(middle.x, bottom, middle.z),
			"half_length": half_length * scale,
			"radius": radius * scale,
			"height": top - bottom,
			"along_z": along_z,
			"material": kind,
			"tint": tint,
		}
		if shell > 0.0:
			piece["shell"] = shell * scale
		if not planes.is_empty():
			piece["planes"] = planes
		out.append(piece)
		return piece

	## Still water filling a stadium from bottom to top (world y): no solid, the terrain's
	## liquids pour it in when the chunks build (WorldDensity's pools).
	func water(
		at: Vector2, half_length: float, radius: float, bottom: float, top: float, along_z: bool
	) -> void:
		var middle: Vector3 = world(at)
		(
			out
			. append(
				{
					"center": Vector3(middle.x, bottom, middle.z),
					"half_length": half_length * scale,
					"radius": radius * scale,
					"height": top - bottom,
					"along_z": along_z,
					"water": true,
					"tint": Color(0.2, 0.35, 0.4, 0.0),
				}
			)
		)

	func compost(feature: Dictionary) -> void:
		var rect: Rect2 = feature["rect"]
		var facing: Vector2 = feature["facing"]
		var bays: int = int(feature["bays"])
		var buried: float = low(rect) - 3.0
		var base: float = high(rect)
		var top: float = base + COMPOST_HEIGHT * scale
		var holes: Array[AABB] = []
		var across: bool = rect.size.x >= rect.size.y
		for bay: int in bays:
			var offset: float = bay * (COMPOST_SIZE + COMPOST_WALL)
			var bay_rect := (
				Rect2(rect.position + Vector2(offset, 0.0), Vector2(COMPOST_SIZE, rect.size.y))
				if across
				else Rect2(rect.position + Vector2(0.0, offset), Vector2(rect.size.x, COMPOST_SIZE))
			)
			var inside: Rect2 = bay_rect.grow(-COMPOST_WALL)
			holes.append(hole(inside, base, top + 10.0))
			# The front board is low: cut down from its top to COMPOST_FRONT.
			var front: Vector2 = (
				inside.get_center() + facing * GardenFeatures._half_across(bay_rect, facing)
			)
			var front_size := Vector2(
				inside.size.x if facing.x == 0.0 else COMPOST_WALL * 4.0,
				inside.size.y if facing.y == 0.0 else COMPOST_WALL * 4.0
			)
			holes.append(
				hole(
					Rect2(front - front_size * 0.5, front_size),
					base + COMPOST_FRONT * scale,
					top + 10.0
				)
			)
			block(
				inside.grow(lap / scale),
				buried,
				base + COMPOST_FILL * scale,
				TerrainMaterials.Kind.DIRT,
				COMPOST_FILL_COLOR
			)
		block(rect, buried, top, TerrainMaterials.Kind.WOOD, COMPOST_COLOR, holes)

	func patio(feature: Dictionary) -> void:
		var rect: Rect2 = feature["rect"]
		var buried: float = low(rect) - 3.0
		var deck: float = high(rect) + PATIO_RAISE * scale
		block(rect, buried, deck, int(feature["material"]), feature["color"])
		var furniture: Color = feature["furniture"]
		var wood: int = TerrainMaterials.Kind.WOOD
		var table: Vector2 = feature["table"]
		var table_top: float = deck + TABLE_HEIGHT * scale
		disc(table, 0.06, deck - lap, table_top, wood, furniture, 0.0)
		disc(table, TABLE_RADIUS, table_top - 0.04 * scale, table_top, wood, furniture, 0.0)
		for chair: Vector2 in feature["chairs"]:
			chair_at(chair, table, deck, furniture)
		for pot: Dictionary in feature["pots"]:
			pot_on(pot, deck)

	## A chair at a spot on the patio, its back to the table's far side.
	func chair_at(at: Vector2, table: Vector2, deck: float, color: Color) -> void:
		var wood: int = TerrainMaterials.Kind.WOOD
		var half: float = CHAIR_SEAT * 0.5
		var seat := Rect2(at - Vector2(half, half), Vector2(CHAIR_SEAT, CHAIR_SEAT))
		var seat_top: float = deck + CHAIR_HEIGHT * scale
		block(seat, seat_top - 0.04 * scale, seat_top, wood, color)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var leg: Vector2 = at + corner * (half - 0.03)
			block(
				Rect2(leg - Vector2(0.025, 0.025), Vector2(0.05, 0.05)),
				deck - lap,
				seat_top,
				wood,
				color
			)
		# The back on the side away from the table, square to the nearer axis.
		var away: Vector2 = (at - table).normalized()
		var back: Vector2 = (
			Vector2(signf(away.x), 0.0)
			if absf(away.x) >= absf(away.y)
			else Vector2(0.0, signf(away.y))
		)
		var back_center: Vector2 = at + back * (half - 0.025)
		var back_size := Vector2(
			0.05 if back.x != 0.0 else CHAIR_SEAT, 0.05 if back.y != 0.0 else CHAIR_SEAT
		)
		block(
			Rect2(back_center - back_size * 0.5, back_size),
			seat_top - lap,
			seat_top + CHAIR_BACK * scale,
			wood,
			color
		)

	func barrel(feature: Dictionary) -> void:
		var rect: Rect2 = feature["rect"]
		var at: Vector2 = rect.get_center()
		var buried: float = low(rect) - 1.0
		var base: float = high(rect)
		var color: Color = feature["color"]
		var kind: int = TerrainMaterials.Kind.SHEET_METAL
		disc(at, BARREL_RADIUS, buried, base + BARREL_HEIGHT * scale, kind, color, BARREL_WALL)
		disc(at, BARREL_RADIUS, buried, base + 0.05 * scale, kind, color, 0.0)

	func border(feature: Dictionary) -> void:
		var rect: Rect2 = feature["rect"]
		var top: float = high(rect) + BORDER_RAISE * scale
		var buried: float = low(rect) - 3.0
		var edging: int = int(feature["edging"])
		var facing: Vector2 = feature["facing"]
		var edge_center: Vector2 = (
			rect.get_center() + facing * GardenFeatures._half_across(rect, facing)
		)
		if edging == Edging.BRICK:
			# A brick edge along the side looking into the yard.
			var edge_size := Vector2(
				rect.size.x if facing.x == 0.0 else 0.1, rect.size.y if facing.y == 0.0 else 0.1
			)
			block(
				Rect2(edge_center - edge_size * 0.5, edge_size),
				buried,
				top + 0.06 * scale,
				TerrainMaterials.Kind.BRICK,
				Color(0.58, 0.3, 0.22)
			)
		elif edging == Edging.BLOCK:
			# Concrete blocks end to end, a little apart, standing proud of the mulch.
			var along := Vector2(absf(facing.y), absf(facing.x))
			var span: float = GardenFeatures._half_across(rect, along) * 2.0
			var count: int = maxi(roundi(span / BLOCK_EDGE.x), 1)
			var length: float = span / count
			for index: int in count:
				var middle: Vector2 = (
					edge_center + along * (length * (index + 0.5) - span * 0.5) - facing * 0.04
				)
				var size: Vector2 = along * (length - 0.012) + facing.abs() * BLOCK_EDGE.z
				var shade: Color = BLOCK_COLOR * (0.94 + 0.08 * fposmod(index * 0.618, 1.0))
				shade.a = 1.0
				block(
					Rect2(middle - size * 0.5, size),
					buried,
					top + BLOCK_EDGE.y * scale,
					TerrainMaterials.Kind.CONCRETE,
					shade
				)
		block(rect, buried, top, TerrainMaterials.Kind.NATURAL, MULCH_COLOR)

	func path(feature: Dictionary) -> void:
		var paving: int = int(feature["paving"])
		var kind: int = PATH_MATERIALS[paving]
		var color: Color = PATH_COLORS[paving]
		var raise: float = float(PATH_RAISE[paving]) * scale
		for piece: Dictionary in feature["pieces"]:
			var rect: Rect2 = piece["rect"]
			var top: float = high(rect) + raise
			var bottom: float = low(rect) - 2.0
			# Each stone or stretch a little lighter or darker, by where it lies.
			var at_2d: Vector2 = piece["at"]
			var shade: Color = (
				color * (0.9 + 0.15 * fposmod(sin(at_2d.dot(Vector2(12.99, 78.23))) * 43758.5, 1.0))
			)
			shade.a = 1.0
			if paving == Paving.STEPPING:
				var size: Vector2 = piece["size"]
				disc(piece["at"], size.x * 0.5, bottom, top, kind, shade, 0.0)
				continue
			var at: Vector3 = world(piece["at"])
			var size: Vector2 = piece["size"]
			var stretch: Dictionary = TerrainStructures.box(
				Vector3(size.x * scale + lap * 2.0, top - bottom, size.y * scale),
				Vector3(at.x, (top + bottom) * 0.5, at.z),
				kind as TerrainMaterials.Kind,
				shade
			)
			stretch["basis"] = Basis(Vector3.UP, -float(piece["yaw"]))
			out.append(stretch)

	func birdbath(feature: Dictionary) -> void:
		var rect: Rect2 = feature["rect"]
		var at: Vector2 = rect.get_center()
		var base: float = high(rect)
		var buried: float = low(rect) - 1.0
		var kind: int = TerrainMaterials.Kind.CONCRETE
		var bowl_bottom: float = base + (BATH_HEIGHT - BATH_DEPTH) * scale
		disc(at, BATH_PEDESTAL, buried, bowl_bottom + lap, kind, STONE_COLOR, 0.0)
		disc(at, BATH_BOWL, bowl_bottom, base + BATH_HEIGHT * scale, kind, STONE_COLOR, 0.04)
		disc(at, BATH_BOWL, bowl_bottom, bowl_bottom + 0.04 * scale, kind, STONE_COLOR, 0.0)

	func bench(feature: Dictionary) -> void:
		var rect: Rect2 = feature["rect"]
		var facing: Vector2 = feature["facing"]
		var color: Color = feature["color"]
		var wood: int = TerrainMaterials.Kind.WOOD
		var base: float = high(rect)
		var buried: float = low(rect) - 1.0
		var seat_top: float = base + BENCH_SEAT * scale
		block(rect, seat_top - 0.05 * scale, seat_top, wood, color)
		# End boards under the seat, and the back on the side away from its facing.
		var along_x: bool = rect.size.x >= rect.size.y
		for end: int in 2:
			var board: Rect2 = (
				Rect2(
					Vector2(
						rect.position.x + (0.05 if end == 0 else rect.size.x - 0.11),
						rect.position.y
					),
					Vector2(0.06, rect.size.y)
				)
				if along_x
				else Rect2(
					Vector2(
						rect.position.x,
						rect.position.y + (0.05 if end == 0 else rect.size.y - 0.11)
					),
					Vector2(rect.size.x, 0.06)
				)
			)
			block(board, buried, seat_top - 0.04 * scale, wood, color)
		var back: Vector2 = -facing
		var back_center: Vector2 = (
			rect.get_center() + back * (GardenFeatures._half_across(rect, back) - 0.03)
		)
		var back_size := Vector2(
			rect.size.x if back.x == 0.0 else 0.05, rect.size.y if back.y == 0.0 else 0.05
		)
		block(
			Rect2(back_center - back_size * 0.5, back_size),
			seat_top - lap,
			base + BENCH_BACK * scale,
			wood,
			color
		)

	## A pot standing on the ground.
	func pot(pot_data: Dictionary) -> void:
		var at: Vector2 = pot_data["at"]
		var radius: float = pot_data["radius"]
		pot_on(pot_data, high(Rect2(at, Vector2.ZERO).grow(radius)))

	## A pot standing at a height (a patio's deck, the ground): its wall and its soil.
	func pot_on(pot_data: Dictionary, base: float) -> void:
		var at: Vector2 = pot_data["at"]
		var radius: float = pot_data["radius"]
		var top: float = base + float(pot_data["height"]) * scale
		var bottom: float = base - lap
		disc(at, radius, bottom, top, TerrainMaterials.Kind.CLAY, pot_data["color"], POT_WALL)
		disc(
			at,
			radius - POT_WALL + lap / scale,
			bottom,
			top - 0.03 * scale,
			TerrainMaterials.Kind.NATURAL,
			SOIL_COLOR,
			0.0
		)
