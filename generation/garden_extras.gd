class_name GardenExtras
extends RefCounted
## The rest of what a backyard has, laid out with GardenFeatures' (and in its frame: real metres
## from the garden's centre) and built as the terrain's own solids by its builder:
## - an arch over the path (or standing on its own), wooden or a metal hoop, roses up it;
## - a vegetable patch fenced with timber posts and chicken wire, in rows, tomatoes in cages;
## - a gazebo beside the shed (or in the yard), railed, under a pyramid roof;
## - a tree in a ring of mulch, a statue at its foot; gnomes and a stone figure about the yard;
## - a raised bed by the house's steps, behind a curved stone wall;
## - a plastic playhouse with a slide, and a paddling pool of water;
## - a raised pond with stone coping, water lilies and reeds;
## - string lights on poles over the patio or the lawn (GardenDressing lights them at night);
## - vines up the house's wall on a trellis (and up a shed's side, GardenFeatures);
## - a hose coiled by the house, snaking across the lawn to a bed;
## - a dug-over patch of bare dirt, and a corner left to grow wild with old boards or bricks.
## Each game rolls which it has (the chances below) and where, from the garden's seed. A feature
## is a Dictionary as GardenFeatures' are, its kind one of GardenFeatures.Kind.

enum Arch { WOOD, METAL }
enum VegCrop { TOMATO, LETTUCE, BEAN, PEPPER, MARIGOLD }
enum Statue { GNOME, FIGURE }
enum Junk { NONE, BOARDS, BRICKS }

## How often a game has each.
const ARCH_CHANCE: float = 0.55
const VEG_PATCH_CHANCE: float = 0.45
const GAZEBO_CHANCE: float = 0.35
const TREE_CHANCE: float = 0.6
const STATUE_CHANCE: float = 0.6
const PORCH_BED_CHANCE: float = 0.55
const PLAYHOUSE_CHANCE: float = 0.35
const PADDLING_POOL_CHANCE: float = 0.35
const POND_CHANCE: float = 0.35
const STRING_LIGHTS_CHANCE: float = 0.5
const VINES_CHANCE: float = 0.5
const HOSE_CHANCE: float = 0.5
const BARE_PATCH_CHANCE: float = 0.4
const WILD_CORNER_CHANCE: float = 0.4

## An arch: between its posts (across the path), its depth along it, its posts and height.
const ARCH_WIDTH := Vector2(1.0, 1.4)
const ARCH_DEPTH := Vector2(0.4, 0.6)
const ARCH_POST: float = 0.09
const ARCH_TUBE: float = 0.04
const ARCH_HEIGHT: float = 2.1
const ARCH_SPRING: float = 1.4
const ARCH_COLORS: Array[Array] = [
	[Color(0.92, 0.91, 0.87), Color(0.55, 0.4, 0.27)],
	[Color(0.12, 0.13, 0.12), Color(0.16, 0.24, 0.18)]
]
const TIMBER_COLOR := Color(0.55, 0.42, 0.3)

## A vegetable patch: its size, its rows' spacing and how far in they start, its posts and
## their spacing, its gate, and the dug soil's colours.
const VEG_ALONG := Vector2(2.4, 4.0)
const VEG_DEEP := Vector2(2.0, 3.2)
const VEG_ROW_SPACING: float = 0.55
const VEG_EDGE: float = 0.3
const VEG_POST: float = 0.07
const VEG_POST_SPACING: float = 1.2
const VEG_HEIGHT := Vector2(0.9, 1.2)
const VEG_GATE: float = 0.9
const VEG_SOIL := Color(0.25, 0.18, 0.12)
const VEG_RIDGE := Color(0.3, 0.22, 0.15)
const CAGE_SPACING: float = 0.55

## A gazebo: its side, its deck, posts, rails and roof.
const GAZEBO_SIZE := Vector2(2.4, 3.0)
const GAZEBO_DECK: float = 0.2
const GAZEBO_POST: float = 0.1
const GAZEBO_HEIGHT: float = 2.2
const GAZEBO_RAIL: float = 0.85
const GAZEBO_ENTRANCE: float = 1.0
const GAZEBO_RISE: float = 1.0
const GAZEBO_EAVES: float = 0.25
const GAZEBO_COLORS: Array[Color] = [Color(0.93, 0.92, 0.88), Color(0.56, 0.4, 0.27)]
const GAZEBO_ROOFS: Array[Color] = [Color(0.22, 0.22, 0.24), Color(0.36, 0.2, 0.16)]

## A tree: its trunk, the solid part of it (the canopy above is drawn, GardenDressing), its
## branches, its mulch ring, and how far it keeps from the house.
const TREE_TRUNK := Vector2(0.18, 0.28)
const TREE_SOLID := Vector2(1.9, 2.4)
const TREE_BRANCH: float = 0.9
const TREE_MULCH := Vector2(0.9, 1.3)
const TREE_HOUSE_CLEAR: float = 2.0
const TREE_STATUE_CHANCE: float = 0.6
const BARK_COLOR := Color(0.36, 0.28, 0.2)
const MULCH_COLORS: Array[Color] = [Color(0.45, 0.17, 0.09), Color(0.24, 0.15, 0.1)]

## Statues: how many about the yard, a gnome's coats and hats, a figure's stone.
const STATUE_COUNT := Vector2i(1, 3)
const FIGURE_SHARE: float = 0.25
const COAT_COLORS: Array[Color] = [
	Color(0.2, 0.35, 0.65), Color(0.2, 0.5, 0.25), Color(0.75, 0.6, 0.15)
]
const HAT_COLORS: Array[Color] = [Color(0.8, 0.12, 0.1), Color(0.75, 0.2, 0.15)]
const SKIN_COLOR := Color(0.93, 0.76, 0.62)
const FIGURE_COLORS: Array[Color] = [Color(0.6, 0.7, 0.76), Color(0.62, 0.61, 0.58)]

## A porch bed: how far from the steps, its half length along the house and its reach out.
const PORCH_STEP_GAP: float = 0.25
const PORCH_LENGTH := Vector2(0.8, 1.4)
const PORCH_REACH := Vector2(0.5, 0.8)
const PORCH_HEIGHT := Vector2(0.35, 0.5)
const PORCH_WALL: float = 0.12
const PORCH_COLORS: Array[Color] = [Color(0.6, 0.58, 0.52), Color(0.52, 0.47, 0.42)]

## A playhouse: its size, walls, door, windows, roof, and its slide.
const PLAYHOUSE_SIZE := Vector2(1.1, 1.4)
const PLAYHOUSE_DEPTH := Vector2(0.9, 1.1)
const PLAYHOUSE_WALL: float = 1.2
const PLAYHOUSE_THICKNESS: float = 0.04
const PLAYHOUSE_DOOR := Vector2(0.45, 0.85)
const PLAYHOUSE_WINDOW := Vector2(0.3, 0.25)
const PLAYHOUSE_RISE: float = 0.4
const SLIDE_CHANCE: float = 0.6
const SLIDE_LENGTH: float = 1.3
const SLIDE_WIDTH: float = 0.42
const SLIDE_TOP: float = 0.9
const PLAY_WALLS: Array[Color] = [
	Color(0.95, 0.9, 0.7), Color(0.98, 0.85, 0.3), Color(0.6, 0.8, 0.95)
]
const PLAY_ROOFS: Array[Color] = [
	Color(0.85, 0.2, 0.15), Color(0.2, 0.65, 0.25), Color(0.2, 0.4, 0.85)
]

## A paddling pool: its radius, wall, water and colours.
const POOL_RADIUS := Vector2(0.6, 1.0)
const POOL_WALL: float = 0.25
const POOL_SHELL: float = 0.03
const POOL_RING: float = 0.12
const POOL_COLORS: Array[Color] = [
	Color(0.2, 0.55, 0.85), Color(0.25, 0.75, 0.7), Color(0.9, 0.45, 0.65)
]

## A pond: its oval, its wall's height and thickness, its coping stones and lilies.
const POND_RADIUS := Vector2(0.55, 0.9)
const POND_HEIGHT := Vector2(0.3, 0.45)
const POND_WALL: float = 0.12
const POND_STONE: float = 0.13
const POND_LINER := Color(0.12, 0.13, 0.12)
const POND_COLORS: Array[Color] = [Color(0.62, 0.6, 0.55), Color(0.55, 0.5, 0.45)]

## String lights: how high they hang, their poles, how far apart the poles stand.
const LIGHTS_HEIGHT: float = 2.3
const LIGHTS_POLE: float = 0.08
const LIGHTS_POLE_HEIGHT: float = 2.45
const LIGHTS_SPAN := Vector2(2.5, 4.0)

## Vines: how long a run on the wall, how high, and the trellis's slats.
const VINE_ALONG := Vector2(1.0, 2.4)
const VINE_HEIGHT := Vector2(1.3, 2.2)
const VINE_DEPTH: float = 0.2
const VINE_STEP: float = 0.22
const TRELLIS_CHANCE: float = 0.6
const TRELLIS_SLAT: float = 0.03
const TRELLIS_PITCH: float = 0.3
const TRELLIS_COLORS: Array[Color] = [Color(0.93, 0.92, 0.88), Color(0.5, 0.36, 0.25)]

## A hose: its thickness, the steps it is laid in, its coil and colours.
const HOSE_THICK: float = 0.03
const HOSE_STEP: float = 0.12
const HOSE_COIL: float = 0.22
const HOSE_COLORS: Array[Color] = [
	Color(0.2, 0.5, 0.2), Color(0.85, 0.7, 0.15), Color(0.12, 0.12, 0.12)
]
## Kinds a hose may lie across.
const HOSE_CROSSES: Array[int] = [
	GardenFeatures.Kind.PATH,
	GardenFeatures.Kind.BORDER,
	GardenFeatures.Kind.BARE_PATCH,
	GardenFeatures.Kind.WILD_CORNER,
]

## A dug patch: its size, its soil and clods.
const BARE_SIZE := Vector2(1.0, 2.4)
const BARE_SOIL := Color(0.27, 0.19, 0.12)
const CLOD_COUNT := Vector2i(8, 16)

## A wild corner: its size, and its junk.
const WILD_SIZE := Vector2(1.4, 2.6)
const BOARD_COLOR := Color(0.5, 0.47, 0.42)
const BRICK_COLOR := Color(0.6, 0.3, 0.22)

const TRIES: int = GardenFeatures.TRIES
const GAP: float = GardenFeatures.GAP

# --- Laying out ----------------------------------------------------------------------------------


## An arch over the path a quarter to three quarters along it, or on its own on the lawn.
static func arch(
	rng: RandomNumberGenerator, yard: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	var width: float = rng.randf_range(ARCH_WIDTH.x, ARCH_WIDTH.y)
	var depth: float = rng.randf_range(ARCH_DEPTH.x, ARCH_DEPTH.y)
	var style: int = rng.randi_range(0, Arch.size() - 1)
	var colors: Array = ARCH_COLORS[style]
	var feature: Dictionary = {
		"kind": GardenFeatures.Kind.ARCH,
		"width": width,
		"depth": depth,
		"style": style,
		"color": colors[rng.randi_range(0, colors.size() - 1)],
	}
	var reach := Vector2(depth + ARCH_POST * 2.0, width + ARCH_POST * 2.0)
	for path: Dictionary in placed:
		if int(path["kind"]) != GardenFeatures.Kind.PATH:
			continue
		var pieces: Array = path["pieces"]
		for attempt: int in TRIES:
			var low: int = int(pieces.size() * 0.25)
			var piece: Dictionary = pieces[rng.randi_range(
				low, maxi(int(pieces.size() * 0.75), low)
			)]
			var rect: Rect2 = GardenFeatures._turned_rect(piece["at"], reach, piece["yaw"])
			if _clear_of(rect, fits, placed, [path]):
				return _set_place(feature, rect, piece["at"], piece["yaw"])
	for attempt: int in TRIES:
		var spot: Rect2 = _lawn_spot(rng, yard, Vector2(2.0, 2.0), 1.0)
		if not spot.has_area():
			break
		var yaw: float = PI * 0.5 * rng.randi_range(0, 1)
		var rect: Rect2 = GardenFeatures._turned_rect(spot.get_center(), reach, yaw)
		if _clear_of(rect, fits, placed, []):
			return _set_place(feature, rect, spot.get_center(), yaw)
	return {}


static func _set_place(feature: Dictionary, rect: Rect2, at: Vector2, yaw: float) -> Dictionary:
	feature["rect"] = rect
	feature["at"] = at
	feature["yaw"] = yaw
	feature["facing"] = Vector2(cos(yaw), sin(yaw))
	return feature


## A vegetable patch against the fence or out on the lawn, its gate looking into the yard.
static func veg_patch(
	rng: RandomNumberGenerator, yard: Rect2, house: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	for attempt: int in TRIES:
		var along: float = rng.randf_range(VEG_ALONG.x, VEG_ALONG.y)
		var deep: float = rng.randf_range(VEG_DEEP.x, VEG_DEEP.y)
		var rect: Rect2
		var facing: Vector2
		if rng.randf() < 0.6:
			var placing: Dictionary = GardenFeatures._against_fence(rng, yard, along, deep)
			rect = placing["rect"]
			facing = placing["facing"]
		else:
			var size := Vector2(along, deep) if rng.randf() < 0.5 else Vector2(deep, along)
			rect = _lawn_spot(rng, yard, size, 0.8)
			facing = _toward(rect, yard.get_center())
		if not rect.has_area() or not _off_house(rect, house, 1.0):
			continue
		if not _clear_of(rect, fits, placed, []):
			continue
		var count: int = maxi(int((minf(rect.size.x, rect.size.y) - VEG_EDGE) / VEG_ROW_SPACING), 2)
		var rows: Array[int] = []
		for row: int in count:
			rows.append(rng.randi_range(0, VegCrop.size() - 1))
		rows[rng.randi_range(0, count - 1)] = VegCrop.TOMATO
		return {
			"kind": GardenFeatures.Kind.VEG_PATCH,
			"rect": rect,
			"facing": facing,
			"rows": rows,
			"post_height": rng.randf_range(VEG_HEIGHT.x, VEG_HEIGHT.y),
			"color": TIMBER_COLOR * rng.randf_range(0.85, 1.05),
		}
	return {}


## A gazebo beside the shed along its fence (its back in line with the shed's), else against the
## fence anywhere, its entrance looking into the yard.
static func gazebo(
	rng: RandomNumberGenerator, yard: Rect2, house: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	var side: float = rng.randf_range(GAZEBO_SIZE.x, GAZEBO_SIZE.y)
	var square := Vector2(side, side)
	var spots: Array[Dictionary] = []
	for shed: Dictionary in placed:
		if int(shed["kind"]) != GardenFeatures.Kind.SHED:
			continue
		var shed_rect: Rect2 = shed["rect"]
		var facing: Vector2 = shed["facing"]
		var along := Vector2(absf(facing.y), absf(facing.x))
		var back: float = (
			(shed_rect.get_center() - facing * GardenFeatures._half_across(shed_rect, facing))
			. dot(facing)
		)
		for direction: float in [1.0, -1.0]:
			var gap: float = rng.randf_range(0.6, 1.2)
			var center: Vector2 = (
				shed_rect.get_center()
				+ (
					along
					* direction
					* (GardenFeatures._half_across(shed_rect, along) + gap + side * 0.5)
				)
			)
			center += facing * (back + side * 0.5 - center.dot(facing))
			spots.append({"rect": Rect2(center - square * 0.5, square), "facing": facing})
	for attempt: int in TRIES:
		var placing: Dictionary = GardenFeatures._against_fence(rng, yard, side, side)
		spots.append(placing)
	for spot: Dictionary in spots:
		var rect: Rect2 = spot["rect"]
		if not _off_house(rect, house, 1.0) or not _clear_of(rect, fits, placed, []):
			continue
		return {
			"kind": GardenFeatures.Kind.GAZEBO,
			"rect": rect,
			"facing": spot["facing"],
			"color": GAZEBO_COLORS[rng.randi_range(0, GAZEBO_COLORS.size() - 1)],
			"roof": GAZEBO_ROOFS[rng.randi_range(0, GAZEBO_ROOFS.size() - 1)],
		}
	return {}


## A tree out on the lawn, clear of the house, in its ring of mulch, a statue at its foot
## looking towards the house (or into the yard).
static func tree(
	rng: RandomNumberGenerator, yard: Rect2, house: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	var mulch: float = rng.randf_range(TREE_MULCH.x, TREE_MULCH.y)
	var trunk: float = rng.randf_range(TREE_TRUNK.x, TREE_TRUNK.y)
	for attempt: int in TRIES:
		var rect: Rect2 = _lawn_spot(rng, yard, Vector2(mulch, mulch) * 2.0, 1.0)
		if not rect.has_area():
			return {}
		if not _off_house(rect, house, TREE_HOUSE_CLEAR) or not _clear_of(rect, fits, placed, []):
			continue
		var at: Vector2 = rect.get_center()
		var facing: Vector2 = _toward(
			rect, house.get_center() if house.has_area() else yard.get_center()
		)
		var branches: Array[float] = []
		var turn: float = rng.randf() * TAU
		for branch: int in 3:
			branches.append(turn + TAU * branch / 3.0 + rng.randf_range(-0.4, 0.4))
		var statue: Dictionary = {}
		if rng.randf() < TREE_STATUE_CHANCE:
			statue = _statue(rng, at + facing * (trunk + 0.3), facing)
		return {
			"kind": GardenFeatures.Kind.TREE,
			"rect": rect,
			"facing": facing,
			"at": at,
			"trunk": trunk,
			"solid": rng.randf_range(TREE_SOLID.x, TREE_SOLID.y),
			"mulch": mulch,
			"mulch_color": MULCH_COLORS[rng.randi_range(0, MULCH_COLORS.size() - 1)],
			"edging": rng.randf() < 0.5,
			"branches": branches,
			"statue": statue,
			"canopy": rng.randi(),
		}
	return {}


## A few statues about the yard, each beside something already down or out on the lawn.
static func statues(
	rng: RandomNumberGenerator, yard: Rect2, house: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var count: int = rng.randi_range(STATUE_COUNT.x, STATUE_COUNT.y)
	var size := Vector2(0.3, 0.3)
	for statue: int in count:
		for attempt: int in TRIES:
			var rect: Rect2
			if not placed.is_empty() and rng.randf() < 0.6:
				var beside: Rect2 = placed[rng.randi_range(0, placed.size() - 1)]["rect"]
				var corner := Vector2(
					beside.position.x - size.x - 0.1 if rng.randf() < 0.5 else beside.end.x + 0.1,
					beside.position.y - size.y - 0.1 if rng.randf() < 0.5 else beside.end.y + 0.1
				)
				rect = Rect2(corner, size)
			else:
				rect = _lawn_spot(rng, yard, size, 0.5)
			if not rect.has_area() or not _off_house(rect, house, 0.3):
				continue
			if not _clear_of(rect, fits, placed + out, [], 0.08):
				continue
			var feature: Dictionary = _statue(
				rng, rect.get_center(), _toward(rect, yard.get_center())
			)
			feature["kind"] = GardenFeatures.Kind.STATUE
			feature["rect"] = rect
			out.append(feature)
			break
	return out


static func _statue(rng: RandomNumberGenerator, at: Vector2, facing: Vector2) -> Dictionary:
	var figure: bool = rng.randf() < FIGURE_SHARE
	return {
		"statue": Statue.FIGURE if figure else Statue.GNOME,
		"at": at,
		"facing": facing,
		"coat": COAT_COLORS[rng.randi_range(0, COAT_COLORS.size() - 1)],
		"hat": HAT_COLORS[rng.randi_range(0, HAT_COLORS.size() - 1)],
		"stone": FIGURE_COLORS[rng.randi_range(0, FIGURE_COLORS.size() - 1)],
	}


## A raised bed against the house beside its steps, behind a curved stone wall.
static func porch_bed(
	rng: RandomNumberGenerator,
	house: Rect2,
	steps: Array[Rect2],
	fits: Callable,
	placed: Array[Dictionary]
) -> Dictionary:
	if not house.has_area() or steps.is_empty():
		return {}
	for attempt: int in TRIES:
		var step: Rect2 = steps[rng.randi_range(0, steps.size() - 1)]
		var out: Vector2 = GardenFeatures._outward(house, step.get_center())
		var along := Vector2(absf(out.y), absf(out.x))
		var side: float = 1.0 if rng.randf() < 0.5 else -1.0
		var radius: float = rng.randf_range(PORCH_REACH.x, PORCH_REACH.y)
		var half_length: float = maxf(rng.randf_range(PORCH_LENGTH.x, PORCH_LENGTH.y), radius)
		var wall: Vector2 = house.get_center() + out * GardenFeatures._half_across(house, out)
		var middle: float = (
			step.get_center().dot(along)
			+ side * (GardenFeatures._half_across(step, along) + PORCH_STEP_GAP + half_length)
		)
		var wall_at: Vector2 = along * middle + out.abs() * wall.dot(out.abs())
		var rect := Rect2(wall_at - along * half_length + out * 0.01, Vector2.ZERO).expand(
			wall_at + along * half_length + out * radius
		)
		if not _clear_of(rect, fits, placed, []):
			continue
		return {
			"kind": GardenFeatures.Kind.PORCH_BED,
			"rect": rect,
			"facing": out,
			"wall_at": wall_at,
			"half_length": half_length,
			"radius": radius,
			"height": rng.randf_range(PORCH_HEIGHT.x, PORCH_HEIGHT.y),
			"color": PORCH_COLORS[rng.randi_range(0, PORCH_COLORS.size() - 1)],
		}
	return {}


## A playhouse on the lawn, its door looking into the yard, a slide off one side.
static func playhouse(
	rng: RandomNumberGenerator, yard: Rect2, house: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	var size := Vector2(
		rng.randf_range(PLAYHOUSE_SIZE.x, PLAYHOUSE_SIZE.y),
		rng.randf_range(PLAYHOUSE_DEPTH.x, PLAYHOUSE_DEPTH.y)
	)
	var sliding: bool = rng.randf() < SLIDE_CHANCE
	for attempt: int in TRIES:
		var body: Rect2 = _lawn_spot(
			rng, yard, Vector2(size.y, size.x) if rng.randf() < 0.5 else size, 1.2
		)
		if not body.has_area():
			return {}
		var facing: Vector2 = _toward(body, yard.get_center())
		var slide := Vector2.ZERO
		var rect: Rect2 = body
		if sliding:
			slide = Vector2(-facing.y, facing.x) * (1.0 if rng.randf() < 0.5 else -1.0)
			var start: Vector2 = (
				body.get_center() + slide * GardenFeatures._half_across(body, slide)
			)
			var across := Vector2(absf(slide.y), absf(slide.x))
			rect = body.merge(
				Rect2(start - across * SLIDE_WIDTH * 0.5, Vector2.ZERO).expand(
					start + slide * SLIDE_LENGTH + across * SLIDE_WIDTH * 0.5
				)
			)
		if not _off_house(rect, house, 1.0) or not _clear_of(rect, fits, placed, []):
			continue
		return {
			"kind": GardenFeatures.Kind.PLAYHOUSE,
			"rect": rect,
			"body": body,
			"facing": facing,
			"slide": slide,
			"wall_color": PLAY_WALLS[rng.randi_range(0, PLAY_WALLS.size() - 1)],
			"roof_color": PLAY_ROOFS[rng.randi_range(0, PLAY_ROOFS.size() - 1)],
			"slide_color": PLAY_ROOFS[rng.randi_range(0, PLAY_ROOFS.size() - 1)],
		}
	return {}


## A paddling pool out on the lawn: a hard plastic one or an inflatable's two rings.
static func paddling_pool(
	rng: RandomNumberGenerator, yard: Rect2, house: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	var radius: float = rng.randf_range(POOL_RADIUS.x, POOL_RADIUS.y)
	for attempt: int in TRIES:
		var rect: Rect2 = _lawn_spot(rng, yard, Vector2(radius, radius) * 2.0, 0.8)
		if not rect.has_area():
			return {}
		if not _off_house(rect, house, 0.8) or not _clear_of(rect, fits, placed, []):
			continue
		return {
			"kind": GardenFeatures.Kind.PADDLING_POOL,
			"rect": rect,
			"facing": Vector2.UP,
			"at": rect.get_center(),
			"radius": radius,
			"inflatable": rng.randf() < 0.5,
			"color": POOL_COLORS[rng.randi_range(0, POOL_COLORS.size() - 1)],
			"stripe": POOL_COLORS[rng.randi_range(0, POOL_COLORS.size() - 1)],
		}
	return {}


## A raised oval pond on the lawn.
static func pond(
	rng: RandomNumberGenerator, yard: Rect2, house: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	var radius: float = rng.randf_range(POND_RADIUS.x, POND_RADIUS.y)
	var half_length: float = rng.randf_range(radius, radius * 1.8)
	var along_z: bool = rng.randf() < 0.5
	var size := (
		Vector2(radius, half_length) * 2.0 if along_z else Vector2(half_length, radius) * 2.0
	)
	size += Vector2(POND_STONE, POND_STONE) * 2.0
	for attempt: int in TRIES:
		var rect: Rect2 = _lawn_spot(rng, yard, size, 1.0)
		if not rect.has_area():
			return {}
		if not _off_house(rect, house, 1.0) or not _clear_of(rect, fits, placed, []):
			continue
		return {
			"kind": GardenFeatures.Kind.POND,
			"rect": rect,
			"facing": Vector2.UP,
			"at": rect.get_center(),
			"half_length": half_length,
			"radius": radius,
			"along_z": along_z,
			"height": rng.randf_range(POND_HEIGHT.x, POND_HEIGHT.y),
			"color": POND_COLORS[rng.randi_range(0, POND_COLORS.size() - 1)],
		}
	return {}


## String lights: over the patio from the house's wall to poles at its far corners, out from
## the gazebo to a pole or two, or across the lawn on three or four poles. Each span is
## {"from", "to"}: Vector3(x, height over the ground there, y) in the garden's frame.
static func string_lights(
	rng: RandomNumberGenerator,
	yard: Rect2,
	house: Rect2,
	fits: Callable,
	features: Array[Dictionary],
	blockers: Array[Dictionary]
) -> Dictionary:
	var patio: Dictionary = _first(features, GardenFeatures.Kind.PATIO)
	var gazebo_feature: Dictionary = _first(features, GardenFeatures.Kind.GAZEBO)
	var others: Array[Dictionary] = blockers + features
	for attempt: int in TRIES:
		var poles: Array[Vector2] = []
		var spans: Array[Dictionary] = []
		var anchor: Dictionary = {}
		var roll: float = rng.randf()
		if not patio.is_empty() and roll < 0.7:
			anchor = patio
			var rect: Rect2 = patio["rect"]
			var facing: Vector2 = patio["facing"]
			var along := Vector2(absf(facing.y), absf(facing.x))
			var half: float = GardenFeatures._half_across(rect, along) - 0.12
			var near: Vector2 = (
				rect.get_center() - facing * GardenFeatures._half_across(rect, facing)
			)
			var far: Vector2 = (
				rect.get_center() + facing * (GardenFeatures._half_across(rect, facing) - 0.12)
			)
			var walls: Array[Vector2] = [near - along * half, near + along * half]
			poles = [far - along * half, far + along * half]
			for index: int in 2:
				spans.append(_span(walls[index], LIGHTS_HEIGHT, poles[1 - index], LIGHTS_HEIGHT))
			spans.append(_span(poles[0], LIGHTS_HEIGHT, poles[1], LIGHTS_HEIGHT))
		elif not gazebo_feature.is_empty() and roll < 0.85:
			anchor = gazebo_feature
			var rect: Rect2 = gazebo_feature["rect"]
			var facing: Vector2 = gazebo_feature["facing"]
			var along := Vector2(absf(facing.y), absf(facing.x))
			var front: Vector2 = (
				rect.get_center() + facing * GardenFeatures._half_across(rect, facing)
			)
			var corner_height: float = GAZEBO_DECK + GAZEBO_HEIGHT - 0.1
			var reach: float = rng.randf_range(LIGHTS_SPAN.x, LIGHTS_SPAN.y)
			var pole: Vector2 = front + facing * reach + along * rng.randf_range(-1.0, 1.0)
			poles = [pole]
			for sign_value: float in [-1.0, 1.0]:
				var corner: Vector2 = front + along * sign_value * (rect.size.x * 0.5)
				spans.append(_span(corner, corner_height, pole, LIGHTS_HEIGHT))
		else:
			var at: Vector2 = _lawn_spot(rng, yard, Vector2(0.2, 0.2), 1.0).get_center()
			poles = [at]
			var heading: float = rng.randf() * TAU
			for pole: int in rng.randi_range(2, 3):
				heading += rng.randf_range(-1.2, 1.2)
				var next: Vector2 = (
					poles[-1]
					+ (
						Vector2(cos(heading), sin(heading))
						* rng.randf_range(LIGHTS_SPAN.x, LIGHTS_SPAN.y)
					)
				)
				poles.append(next)
				spans.append(_span(poles[-2], LIGHTS_HEIGHT, next, LIGHTS_HEIGHT))
		var pieces: Array[Dictionary] = []
		var open: bool = true
		for pole: Vector2 in poles:
			var rect := Rect2(
				pole - Vector2(LIGHTS_POLE, LIGHTS_POLE), Vector2.ONE * LIGHTS_POLE * 2.0
			)
			var except: Array = [anchor] if not anchor.is_empty() else []
			if not yard.grow(-0.3).encloses(rect) or not _off_house(rect, house, 0.3):
				open = false
			elif not _clear_of(rect, fits, others, except, 0.1):
				open = false
			pieces.append({"rect": rect, "at": pole, "yaw": 0.0, "size": rect.size})
		if not open or spans.is_empty() or _spans_hit(spans, others, anchor, house):
			continue
		var bounds: Rect2 = pieces[0]["rect"]
		for span: Dictionary in spans:
			var from: Vector3 = span["from"]
			var to: Vector3 = span["to"]
			bounds = bounds.expand(Vector2(from.x, from.z)).expand(Vector2(to.x, to.z))
		return {
			"kind": GardenFeatures.Kind.STRING_LIGHTS,
			"rect": bounds,
			"facing": Vector2.UP,
			"poles": poles,
			"spans": spans,
			"pieces": pieces,
		}
	return {}


static func _span(from: Vector2, from_height: float, to: Vector2, to_height: float) -> Dictionary:
	return {"from": Vector3(from.x, from_height, from.y), "to": Vector3(to.x, to_height, to.y)}


## Whether a span runs through a tall feature (a shed, a gazebo, a tree's trunk), or across the
## house.
static func _spans_hit(
	spans: Array[Dictionary], features: Array[Dictionary], anchor: Dictionary, house: Rect2
) -> bool:
	var tall: Array[int] = [
		GardenFeatures.Kind.SHED,
		GardenFeatures.Kind.GAZEBO,
		GardenFeatures.Kind.TREE,
		GardenFeatures.Kind.PLAYHOUSE,
		GardenFeatures.Kind.ARCH,
	]
	for span: Dictionary in spans:
		var from: Vector3 = span["from"]
		var to: Vector3 = span["to"]
		for step: int in range(1, 10):
			var point: Vector2 = Vector2(from.x, from.z).lerp(Vector2(to.x, to.z), step / 10.0)
			if house.has_area() and house.grow(-0.05).has_point(point):
				return true
			for feature: Dictionary in features:
				if feature == anchor or not tall.has(int(feature.get("kind", -1))):
					continue
				if (feature["rect"] as Rect2).has_point(point):
					return true
	return false


## Vines up the house's wall (or the fence), on a trellis or not.
static func vines(
	rng: RandomNumberGenerator, yard: Rect2, house: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	var along: float = rng.randf_range(VINE_ALONG.x, VINE_ALONG.y)
	for attempt: int in TRIES:
		var placing: Dictionary = (
			GardenFeatures._against_house(rng, house, along, VINE_DEPTH, 0.01)
			if house.has_area()
			else GardenFeatures._against_fence(rng, yard, along, VINE_DEPTH)
		)
		var rect: Rect2 = placing["rect"]
		if not _clear_of(rect, fits, placed, []):
			continue
		return {
			"kind": GardenFeatures.Kind.VINES,
			"rect": rect,
			"facing": placing["facing"],
			"trellis": rng.randf() < TRELLIS_CHANCE,
			"height": rng.randf_range(VINE_HEIGHT.x, VINE_HEIGHT.y),
			"color": TRELLIS_COLORS[rng.randi_range(0, TRELLIS_COLORS.size() - 1)],
			"on_house": house.has_area(),
		}
	return {}


## A hose coiled by the house (or the fence), wandering across the lawn to the foot of a bed,
## round what stands in its way (a path, a border or the dug patches it lies across).
static func hose(
	rng: RandomNumberGenerator,
	yard: Rect2,
	house: Rect2,
	fits: Callable,
	features: Array[Dictionary],
	beds: Array[Rect2]
) -> Dictionary:
	if beds.is_empty():
		return {}
	var side: float = HOSE_COIL * 2.0
	for attempt: int in TRIES:
		var placing: Dictionary = (
			GardenFeatures._against_house(rng, house, side, side, 0.05)
			if house.has_area()
			else GardenFeatures._against_fence(rng, yard, side, side)
		)
		var coil_rect: Rect2 = placing["rect"]
		var facing: Vector2 = placing["facing"]
		if not _clear_of(coil_rect, fits, features, []) or _crosses_bed(coil_rect, beds, Rect2()):
			continue
		var start: Vector2 = coil_rect.get_center() + facing * (HOSE_COIL + 0.06)
		var bed: Rect2 = beds[rng.randi_range(0, beds.size() - 1)]
		var end := Vector2(
			clampf(start.x, bed.position.x, bed.end.x), clampf(start.y, bed.position.y, bed.end.y)
		)
		var way: Vector2 = end - start
		if way.length() < 1.5:
			continue
		end -= way.normalized() * 0.1
		var points: Array[Vector2] = _meander(rng, start, end)
		var pieces: Array[Dictionary] = []
		var clear: bool = true
		for piece_at: Dictionary in GardenFeatures._along(points, HOSE_STEP):
			var at: Vector2 = piece_at["at"]
			var size := Vector2(HOSE_STEP * 1.3, HOSE_THICK)
			var rect: Rect2 = GardenFeatures._turned_rect(at, size, piece_at["yaw"])
			if not yard.encloses(rect) or (house.has_area() and rect.intersects(house)):
				clear = false
				break
			if _crosses_bed(rect, beds, bed) or _hose_blocked(rect, features):
				clear = false
				break
			pieces.append({"rect": rect, "at": at, "yaw": piece_at["yaw"], "size": size})
		if not clear or pieces.size() < 8:
			continue
		var bounds: Rect2 = coil_rect
		for piece: Dictionary in pieces:
			bounds = bounds.merge(piece["rect"])
		return {
			"kind": GardenFeatures.Kind.HOSE,
			"rect": bounds,
			"facing": facing,
			"coil": coil_rect.get_center(),
			"tap": house.has_area(),
			"pieces":
			(
				pieces
				+ [
					{
						"rect": coil_rect,
						"at": coil_rect.get_center(),
						"yaw": 0.0,
						"size": coil_rect.size
					}
				]
			),
			"color": HOSE_COLORS[rng.randi_range(0, HOSE_COLORS.size() - 1)],
		}
	return {}


static func _crosses_bed(rect: Rect2, beds: Array[Rect2], target: Rect2) -> bool:
	for bed: Rect2 in beds:
		if bed != target and bed.grow(0.05).intersects(rect):
			return true
	return false


static func _hose_blocked(rect: Rect2, features: Array[Dictionary]) -> bool:
	for feature: Dictionary in features:
		if HOSE_CROSSES.has(int(feature["kind"])):
			continue
		var one: Array[Dictionary] = [feature]
		for taken: Rect2 in GardenFeatures.footprints(one):
			if taken.grow(0.05).intersects(rect):
				return true
	return false


## A wandering line from start to end: bends off to either side, rounded off.
static func _meander(rng: RandomNumberGenerator, start: Vector2, end: Vector2) -> Array[Vector2]:
	var line: Vector2 = end - start
	var across := Vector2(-line.y, line.x).normalized()
	var bends: int = maxi(int(line.length() / 1.4), 1)
	var points: Array[Vector2] = [start]
	var sway: float = 1.0 if rng.randf() < 0.5 else -1.0
	for bend: int in range(1, bends + 1):
		sway = -sway
		points.append(
			start.lerp(end, float(bend) / (bends + 1)) + across * sway * rng.randf_range(0.25, 0.8)
		)
	points.append(end)
	# Two rounds of corner cutting, the ends kept.
	for round_index: int in 2:
		var smooth: Array[Vector2] = [points[0]]
		for index: int in points.size() - 1:
			smooth.append(points[index].lerp(points[index + 1], 0.25))
			smooth.append(points[index].lerp(points[index + 1], 0.75))
		smooth.append(points[-1])
		points = smooth
	return points


## A dug-over patch of bare dirt on the lawn, clods on it and maybe a fork stuck in.
static func bare_patch(
	rng: RandomNumberGenerator, yard: Rect2, house: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	for attempt: int in TRIES:
		var size := Vector2(
			rng.randf_range(BARE_SIZE.x, BARE_SIZE.y), rng.randf_range(BARE_SIZE.x, BARE_SIZE.y)
		)
		var rect: Rect2 = _lawn_spot(rng, yard, size, 0.6)
		if not rect.has_area():
			return {}
		if not _off_house(rect, house, 0.5) or not _clear_of(rect, fits, placed, []):
			continue
		var clods: Array[Dictionary] = []
		var inner: Rect2 = rect.grow(-0.12)
		for clod: int in rng.randi_range(CLOD_COUNT.x, CLOD_COUNT.y):
			(
				clods
				. append(
					{
						"at":
						Vector2(
							rng.randf_range(inner.position.x, inner.end.x),
							rng.randf_range(inner.position.y, inner.end.y)
						),
						"size":
						Vector3(
							rng.randf_range(0.06, 0.16),
							rng.randf_range(0.03, 0.07),
							rng.randf_range(0.06, 0.14)
						),
						"yaw": rng.randf() * TAU,
					}
				)
			)
		return {
			"kind": GardenFeatures.Kind.BARE_PATCH,
			"rect": rect,
			"facing": Vector2.UP,
			"clods": clods,
			"fork": rng.randf() < 0.5,
			"fork_at":
			Vector2(
				rng.randf_range(inner.position.x, inner.end.x),
				rng.randf_range(inner.position.y, inner.end.y)
			),
			"fork_yaw": rng.randf() * TAU,
		}
	return {}


## A corner of the yard left to grow wild, a pile of old boards or bricks in it.
static func wild_corner(
	rng: RandomNumberGenerator, yard: Rect2, fits: Callable, placed: Array[Dictionary]
) -> Dictionary:
	var size := Vector2(
		rng.randf_range(WILD_SIZE.x, WILD_SIZE.y), rng.randf_range(WILD_SIZE.x, WILD_SIZE.y)
	)
	var corners: Array[int] = [0, 1, 2, 3]
	GardenFeatures._shuffle(rng, corners)
	var gap: float = GardenFeatures.FENCE_GAP
	for corner: int in corners:
		var low_x: bool = corner % 2 == 0
		var low_y: bool = corner < 2
		var rect := Rect2(
			Vector2(
				yard.position.x + gap if low_x else yard.end.x - gap - size.x,
				yard.position.y + gap if low_y else yard.end.y - gap - size.y
			),
			size
		)
		if not _clear_of(rect, fits, placed, []):
			continue
		var junk: int = rng.randi_range(0, Junk.size() - 1)
		var items: Array[Dictionary] = []
		# The pile in the corner's inner half.
		var pile: Vector2 = (
			rect.get_center()
			+ Vector2(size.x * (0.15 if low_x else -0.15), size.y * (0.15 if low_y else -0.15))
		)
		var yaw: float = rng.randf() * TAU
		if junk == Junk.BOARDS:
			for level: int in rng.randi_range(3, 5):
				(
					items
					. append(
						{
							"at":
							pile + Vector2(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.1, 0.1)),
							"size":
							Vector3(rng.randf_range(1.0, 1.4), 0.025, rng.randf_range(0.1, 0.16)),
							"yaw": yaw + rng.randf_range(-0.2, 0.2),
							"level": level,
						}
					)
				)
		elif junk == Junk.BRICKS:
			for brick: int in rng.randi_range(6, 12):
				(
					items
					. append(
						{
							"at":
							pile + Vector2(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2)),
							"size": Vector3(0.22, 0.065, 0.1),
							"yaw": rng.randf() * TAU,
							"level": 0 if brick < 6 else 1,
						}
					)
				)
		return {
			"kind": GardenFeatures.Kind.WILD_CORNER,
			"rect": rect,
			"facing": Vector2(1.0 if low_x else -1.0, 0.0),
			"junk": junk,
			"items": items,
		}
	return {}


# --- Places ---------------------------------------------------------------------------------------


## A footprint of a size somewhere on the yard `inset` in from its edge (empty if it can't fit).
static func _lawn_spot(
	rng: RandomNumberGenerator, yard: Rect2, size: Vector2, inset: float
) -> Rect2:
	var low: Vector2 = yard.position + Vector2(inset, inset)
	var high: Vector2 = yard.end - Vector2(inset, inset) - size
	if high.x < low.x or high.y < low.y:
		return Rect2()
	return Rect2(Vector2(rng.randf_range(low.x, high.x), rng.randf_range(low.y, high.y)), size)


## Whether a footprint keeps `clear` from the house (always, without one).
static func _off_house(rect: Rect2, house: Rect2, clear: float) -> bool:
	return not house.has_area() or not rect.intersects(house.grow(clear))


## The axis direction from a footprint's middle towards a point.
static func _toward(rect: Rect2, point: Vector2) -> Vector2:
	var way: Vector2 = point - rect.get_center()
	if absf(way.x) >= absf(way.y):
		return Vector2(1.0 if way.x >= 0.0 else -1.0, 0.0)
	return Vector2(0.0, 1.0 if way.y >= 0.0 else -1.0)


## Whether a footprint is open ground (fits) and keeps `gap` from the placed features but those
## excepted.
static func _clear_of(
	rect: Rect2, fits: Callable, placed: Array[Dictionary], except: Array, gap: float = GAP
) -> bool:
	for feature: Dictionary in placed:
		if except.has(feature):
			continue
		var one: Array[Dictionary] = [feature]
		for taken: Rect2 in GardenFeatures.footprints(one):
			if taken.grow(gap).intersects(rect):
				return false
	return not fits.is_valid() or bool(fits.call(rect))


static func _first(features: Array[Dictionary], kind: int) -> Dictionary:
	for feature: Dictionary in features:
		if int(feature.get("kind", -1)) == kind:
			return feature
	return {}


# --- Shared by the building and the dressing ------------------------------------------------------


## A vegetable patch's rows: {"from", "to", "crop"} along its longer side.
static func veg_rows(feature: Dictionary) -> Array[Dictionary]:
	var rect: Rect2 = feature["rect"]
	var rows: Array = feature["rows"]
	var inner: Rect2 = rect.grow(-VEG_EDGE)
	var along_x: bool = rect.size.x >= rect.size.y
	var out: Array[Dictionary] = []
	for index: int in rows.size():
		var share: float = (index + 0.5) / rows.size()
		if along_x:
			var y: float = inner.position.y + inner.size.y * share
			out.append(
				{
					"from": Vector2(inner.position.x, y),
					"to": Vector2(inner.end.x, y),
					"crop": rows[index]
				}
			)
		else:
			var x: float = inner.position.x + inner.size.x * share
			out.append(
				{
					"from": Vector2(x, inner.position.y),
					"to": Vector2(x, inner.end.y),
					"crop": rows[index]
				}
			)
	return out


## Where a vegetable patch's tomato cages stand.
static func veg_cages(feature: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for row: Dictionary in veg_rows(feature):
		if int(row["crop"]) != VegCrop.TOMATO:
			continue
		var from: Vector2 = row["from"]
		var to: Vector2 = row["to"]
		var count: int = maxi(int(from.distance_to(to) / CAGE_SPACING), 1)
		for index: int in count:
			out.append(from.lerp(to, (index + 0.5) / count))
	return out


## A vegetable patch's fence bays: {"from", "to"} post to post round its edge, the gate (in the
## middle of the side it looks out of) left open.
static func veg_bays(feature: Dictionary) -> Array[Dictionary]:
	var rect: Rect2 = feature["rect"]
	var facing: Vector2 = feature["facing"]
	var corners: Array[Vector2] = [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y)
	]
	var normals: Array[Vector2] = [
		Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0)
	]
	var out: Array[Dictionary] = []
	for side: int in 4:
		var from: Vector2 = corners[side]
		var to: Vector2 = corners[(side + 1) % 4]
		var runs: Array[Array] = [[from, to]]
		if normals[side].is_equal_approx(facing):
			var middle: Vector2 = (from + to) * 0.5
			var way: Vector2 = (to - from).normalized()
			runs = [[from, middle - way * VEG_GATE * 0.5], [middle + way * VEG_GATE * 0.5, to]]
		for run: Array in runs:
			var start: Vector2 = run[0]
			var finish: Vector2 = run[1]
			var count: int = maxi(ceili(start.distance_to(finish) / VEG_POST_SPACING), 1)
			for index: int in count:
				(
					out
					. append(
						{
							"from": start.lerp(finish, float(index) / count),
							"to": start.lerp(finish, float(index + 1) / count),
						}
					)
				)
	return out


## Vines up a wall: a ragged grid of leaves from the ground up to `height`, `span` wide round
## `wall` (a point on the wall's face, its middle), facing out along `normal`, the wall running
## along `along`; ground: the world height the wall stands on.
static func wall_vines(
	builder: GardenFeatures._Builder,
	wall: Vector2,
	normal: Vector2,
	along: Vector2,
	span: float,
	height: float,
	ground: float,
	rng: RandomNumberGenerator
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var columns: int = maxi(int(span / VINE_STEP), 1)
	var facing := Vector3(normal.x, 0.0, normal.y)
	for column: int in columns:
		var offset: float = (column + 0.5) / columns * span - span * 0.5
		# Higher in the middle, ragged at the top.
		var middle: float = 1.0 - absf(offset) / maxf(span * 0.5, 0.01) * 0.35
		var reach: float = height * middle * rng.randf_range(0.7, 1.0)
		var rise: float = 0.08
		while rise < reach:
			var spot: Vector2 = (
				wall - normal * 0.03 + along * (offset + rng.randf_range(-0.05, 0.05))
			)
			var at: Vector3 = builder.world(spot)
			at.y = ground + rise * builder.scale
			(
				out
				. append(
					{
						"at": at,
						"kind": GardenBuilder.Plant.VINE,
						"size": rng.randf_range(0.85, 1.2),
						"normal": facing,
					}
				)
			)
			rise += VINE_STEP * rng.randf_range(0.8, 1.1)
	return out


# --- Building -------------------------------------------------------------------------------------


## A feature of these kinds as the terrain's own solids, into the builder.
static func solids(feature: Dictionary, builder: GardenFeatures._Builder) -> void:
	match int(feature["kind"]):
		GardenFeatures.Kind.ARCH:
			_build_arch(builder, feature)
		GardenFeatures.Kind.VEG_PATCH:
			_build_veg_patch(builder, feature)
		GardenFeatures.Kind.GAZEBO:
			_build_gazebo(builder, feature)
		GardenFeatures.Kind.TREE:
			_build_tree(builder, feature)
		GardenFeatures.Kind.STATUE:
			_build_statue(builder, feature)
		GardenFeatures.Kind.PORCH_BED:
			_build_porch_bed(builder, feature)
		GardenFeatures.Kind.PLAYHOUSE:
			_build_playhouse(builder, feature)
		GardenFeatures.Kind.PADDLING_POOL:
			_build_pool(builder, feature)
		GardenFeatures.Kind.POND:
			_build_pond(builder, feature)
		GardenFeatures.Kind.STRING_LIGHTS:
			_build_light_poles(builder, feature)
		GardenFeatures.Kind.VINES:
			_build_trellis(builder, feature)
		GardenFeatures.Kind.HOSE:
			_build_hose(builder, feature)
		GardenFeatures.Kind.BARE_PATCH:
			_build_bare_patch(builder, feature)
		GardenFeatures.Kind.WILD_CORNER:
			_build_junk(builder, feature)


static func _build_arch(builder: GardenFeatures._Builder, feature: Dictionary) -> void:
	var rect: Rect2 = feature["rect"]
	var at: Vector2 = feature["at"]
	var yaw: float = feature["yaw"]
	var width: float = feature["width"]
	var depth: float = feature["depth"]
	var color: Color = feature["color"]
	var scale: float = builder.scale
	var along := Vector2(cos(yaw), sin(yaw))
	var across := Vector2(-sin(yaw), cos(yaw))
	var base: float = builder.high(rect)
	var buried: float = builder.low(rect) - 0.3 * scale
	var wood: int = TerrainMaterials.Kind.WOOD
	var metal: int = TerrainMaterials.Kind.SHEET_METAL
	if int(feature["style"]) == Arch.WOOD:
		var top: float = base + ARCH_HEIGHT * scale
		for front: float in [-0.5, 0.5]:
			for side: float in [-0.5, 0.5]:
				var post: Vector2 = at + along * front * depth + across * side * width
				builder.turned(
					post,
					(buried + top) * 0.5,
					Vector3(ARCH_POST, (top - buried) / scale, ARCH_POST),
					yaw,
					wood,
					color
				)
		# Rungs up each side, a ladder for a bug.
		for side: float in [-0.5, 0.5]:
			var level: float = 0.35
			while level < ARCH_HEIGHT - 0.2:
				builder.turned(
					at + across * side * width,
					base + level * scale,
					Vector3(depth + ARCH_POST, 0.035, 0.035),
					yaw,
					wood,
					color
				)
				level += 0.3
		# Beams across the top, rafters along it.
		for front: float in [-0.5, 0.5]:
			builder.turned(
				at + along * front * depth,
				top + 0.06 * scale - builder.lap,
				Vector3(0.05, 0.12, width + 0.4),
				yaw,
				wood,
				color
			)
		var rafters: int = int((width + 0.3) / 0.18)
		for index: int in rafters + 1:
			var offset: float = -(width + 0.3) * 0.5 + (width + 0.3) * index / rafters
			builder.turned(
				at + across * offset,
				top + 0.14 * scale,
				Vector3(depth + 0.35, 0.05, 0.04),
				yaw,
				wood,
				color
			)
		return
	# A metal hoop at each end: straight legs up to the spring, a half round over the path.
	var radius: float = width * 0.5
	var spring: float = base + ARCH_SPRING * scale
	var segments: int = 10
	for front: float in [-0.5, 0.5]:
		var foot: Vector2 = at + along * front * depth
		for side: float in [-1.0, 1.0]:
			var leg: Vector2 = foot + across * side * radius
			builder.disc(leg, ARCH_TUBE * 0.5, buried, spring + builder.lap, metal, color, 0.0)
		for segment: int in segments:
			var angle: float = PI * (segment + 0.5) / segments
			var length: float = 2.0 * radius * sin(PI * 0.5 / segments) + ARCH_TUBE
			builder.turned(
				foot + across * cos(angle) * radius,
				spring + sin(angle) * radius * scale,
				Vector3(ARCH_TUBE, length, ARCH_TUBE),
				yaw,
				metal,
				color,
				Basis(Vector3.RIGHT, -angle)
			)
	# Ties between the hoops, up the legs and over the top.
	for side: float in [-1.0, 1.0]:
		for level: float in [0.4, 0.8, 1.2]:
			builder.turned(
				at + across * side * radius,
				base + level * scale,
				Vector3(depth + ARCH_TUBE, 0.03, 0.03),
				yaw,
				metal,
				color
			)
	for angle: float in [PI / 6.0, PI * 0.5, PI * 5.0 / 6.0]:
		builder.turned(
			at + across * cos(angle) * radius,
			spring + sin(angle) * radius * scale,
			Vector3(depth + ARCH_TUBE, 0.03, 0.03),
			yaw,
			metal,
			color
		)


static func _build_veg_patch(builder: GardenFeatures._Builder, feature: Dictionary) -> void:
	var rect: Rect2 = feature["rect"]
	var scale: float = builder.scale
	var base: float = builder.high(rect)
	var buried: float = builder.low(rect) - 3.0
	var color: Color = feature["color"]
	var wood: int = TerrainMaterials.Kind.WOOD
	var natural: int = TerrainMaterials.Kind.NATURAL
	builder.block(rect.grow(-0.02), buried, base + 0.03 * scale, natural, VEG_SOIL)
	for row: Dictionary in veg_rows(feature):
		var from: Vector2 = row["from"]
		var to: Vector2 = row["to"]
		var ridge := Rect2(from, Vector2.ZERO).expand(to).grow(0.14)
		builder.block(ridge, buried, base + 0.08 * scale, natural, VEG_RIDGE)
	var height: float = float(feature["post_height"])
	var top: float = base + height * scale
	var posts: Dictionary = {}
	for bay: Dictionary in veg_bays(feature):
		var from: Vector2 = bay["from"]
		var to: Vector2 = bay["to"]
		for end: Vector2 in [from, to]:
			var key := Vector2i(roundi(end.x * 100.0), roundi(end.y * 100.0))
			if posts.has(key):
				continue
			posts[key] = true
			var half := Vector2(VEG_POST, VEG_POST) * 0.5
			builder.block(Rect2(end - half, half * 2.0), buried, top, wood, color)
		var middle: Vector2 = (from + to) * 0.5
		var yaw: float = atan2(to.y - from.y, to.x - from.x)
		var length: float = from.distance_to(to)
		# The top rail, and a board along the foot.
		builder.turned(middle, top - 0.025 * scale, Vector3(length, 0.05, 0.05), yaw, wood, color)
		builder.turned(
			middle, base + 0.06 * scale, Vector3(length, 0.15, 0.025), yaw, wood, color * 0.9
		)


static func _build_gazebo(builder: GardenFeatures._Builder, feature: Dictionary) -> void:
	var rect: Rect2 = feature["rect"]
	var facing: Vector2 = feature["facing"]
	var color: Color = feature["color"]
	var scale: float = builder.scale
	var lap: float = builder.lap
	var wood: int = TerrainMaterials.Kind.WOOD
	var buried: float = builder.low(rect) - 3.0
	var deck: float = builder.high(rect) + GAZEBO_DECK * scale
	builder.block(rect, buried, deck, wood, color * 0.8)
	var top: float = deck + GAZEBO_HEIGHT * scale
	var inner: Rect2 = rect.grow(-GAZEBO_POST)
	var corners: Array[Vector2] = [
		inner.position,
		Vector2(inner.end.x, inner.position.y),
		inner.end,
		Vector2(inner.position.x, inner.end.y)
	]
	var half := Vector2(GAZEBO_POST, GAZEBO_POST) * 0.5
	for corner: Vector2 in corners:
		builder.block(Rect2(corner - half, half * 2.0), deck - lap, top, wood, color)
	# The rails round three sides and either side of the entrance, balusters between them.
	for side: int in 4:
		var from: Vector2 = corners[side]
		var to: Vector2 = corners[(side + 1) % 4]
		var normal: Vector2 = (
			_toward(Rect2((from + to) * 0.5, Vector2.ZERO), inner.get_center()) * -1.0
		)
		var runs: Array[Array] = [[from, to]]
		if normal.is_equal_approx(facing):
			var middle: Vector2 = (from + to) * 0.5
			var way: Vector2 = (to - from).normalized()
			var gap: Vector2 = way * GAZEBO_ENTRANCE * 0.5
			runs = [[from, middle - gap], [middle + gap, to]]
			for post: Vector2 in [middle - gap, middle + gap]:
				builder.block(Rect2(post - half, half * 2.0), deck - lap, top, wood, color)
		for run: Array in runs:
			var start: Vector2 = run[0]
			var finish: Vector2 = run[1]
			var length: float = start.distance_to(finish)
			var yaw: float = atan2(finish.y - start.y, finish.x - start.x)
			var middle: Vector2 = (start + finish) * 0.5
			for level: float in [GAZEBO_RAIL, 0.12]:
				builder.turned(
					middle, deck + level * scale, Vector3(length, 0.06, 0.06), yaw, wood, color
				)
			var balusters: int = int(length / 0.25)
			for index: int in range(1, balusters):
				builder.turned(
					start.lerp(finish, float(index) / balusters),
					deck + (GAZEBO_RAIL + 0.12) * 0.5 * scale,
					Vector3(0.035, GAZEBO_RAIL - 0.12, 0.035),
					yaw,
					wood,
					color
				)
		# The beam under the eaves.
		builder.turned(
			(from + to) * 0.5,
			top - 0.06 * scale,
			Vector3(from.distance_to(to) + GAZEBO_POST, 0.12, 0.08),
			atan2(to.y - from.y, to.x - from.x),
			wood,
			color
		)
	builder.pyramid(
		rect.grow(GAZEBO_EAVES),
		top - lap,
		top + GAZEBO_RISE * scale,
		TerrainMaterials.Kind.SHINGLES,
		feature["roof"]
	)
	builder.disc(
		rect.get_center(),
		0.05,
		top + GAZEBO_RISE * scale - 0.1 * scale,
		top + (GAZEBO_RISE + 0.18) * scale,
		TerrainMaterials.Kind.SHEET_METAL,
		Color(0.25, 0.25, 0.25),
		0.0
	)


static func _build_tree(builder: GardenFeatures._Builder, feature: Dictionary) -> void:
	var rect: Rect2 = feature["rect"]
	var at: Vector2 = feature["at"]
	var trunk: float = feature["trunk"]
	var mulch: float = feature["mulch"]
	var scale: float = builder.scale
	var base: float = builder.high(rect)
	var buried: float = builder.low(rect) - 3.0
	var wood: int = TerrainMaterials.Kind.WOOD
	builder.disc(
		at,
		mulch,
		buried,
		base + 0.04 * scale,
		TerrainMaterials.Kind.NATURAL,
		feature["mulch_color"],
		0.0
	)
	if bool(feature["edging"]):
		builder.disc(
			at,
			mulch + 0.03,
			base - 0.05 * scale,
			base + 0.08 * scale,
			TerrainMaterials.Kind.STONE,
			Color(0.55, 0.54, 0.5),
			0.05
		)
	builder.disc(at, trunk * 1.5, buried, base + 0.14 * scale, wood, BARK_COLOR * 0.9, 0.0)
	var trunk_top: float = base + float(feature["solid"]) * scale
	builder.disc(at, trunk, buried, trunk_top, wood, BARK_COLOR, 0.0)
	# Limbs up and out from the top of the trunk, into the canopy.
	for yaw: float in feature["branches"]:
		var tilt: float = deg_to_rad(40.0)
		var reach := Vector2(cos(yaw), sin(yaw)) * cos(tilt) * TREE_BRANCH * 0.5
		builder.turned(
			at + reach,
			trunk_top - 0.15 * scale + sin(tilt) * TREE_BRANCH * 0.5 * scale,
			Vector3(TREE_BRANCH, trunk * 0.9, trunk * 0.9),
			yaw,
			wood,
			BARK_COLOR,
			Basis(Vector3.BACK, tilt)
		)
	var statue: Dictionary = feature["statue"]
	if not statue.is_empty():
		_statue_solids(builder, statue, base + 0.04 * scale)


static func _build_statue(builder: GardenFeatures._Builder, feature: Dictionary) -> void:
	var rect: Rect2 = feature["rect"]
	_statue_solids(builder, feature, builder.high(rect))


## A gnome (boots, coat, belt, head, beard and a pointed hat) or a seated stone figure, standing
## at a world height.
static func _statue_solids(
	builder: GardenFeatures._Builder, statue: Dictionary, ground: float
) -> void:
	var at: Vector2 = statue["at"]
	var facing: Vector2 = statue["facing"]
	var scale: float = builder.scale
	var lap: float = builder.lap
	var clay: int = TerrainMaterials.Kind.CLAY
	if int(statue["statue"]) == Statue.FIGURE:
		var stone: Color = statue["stone"]
		var concrete: int = TerrainMaterials.Kind.CONCRETE
		builder.disc(at, 0.17, ground - lap, ground + 0.04 * scale, concrete, stone * 0.9, 0.0)
		builder.disc(at, 0.15, ground + 0.03 * scale, ground + 0.11 * scale, concrete, stone, 0.0)
		builder.disc(at, 0.09, ground + 0.1 * scale, ground + 0.3 * scale, concrete, stone, 0.0)
		builder.disc(at, 0.055, ground + 0.29 * scale, ground + 0.39 * scale, concrete, stone, 0.0)
		builder.disc(at, 0.025, ground + 0.38 * scale, ground + 0.42 * scale, concrete, stone, 0.0)
		return
	var coat: Color = statue["coat"]
	builder.disc(at, 0.075, ground - lap, ground + 0.04 * scale, clay, Color(0.3, 0.2, 0.12), 0.0)
	builder.disc(at, 0.07, ground + 0.03 * scale, ground + 0.2 * scale, clay, coat, 0.0)
	builder.disc(
		at, 0.073, ground + 0.13 * scale, ground + 0.15 * scale, clay, Color(0.1, 0.1, 0.1), 0.0
	)
	builder.disc(at, 0.05, ground + 0.19 * scale, ground + 0.27 * scale, clay, SKIN_COLOR, 0.0)
	builder.turned(
		at + facing * 0.045,
		ground + 0.19 * scale,
		Vector3(0.04, 0.12, 0.09),
		atan2(facing.y, facing.x),
		clay,
		Color(0.95, 0.95, 0.93)
	)
	builder.pyramid(
		Rect2(at - Vector2(0.06, 0.06), Vector2(0.12, 0.12)),
		ground + 0.26 * scale,
		ground + 0.42 * scale,
		clay,
		statue["hat"]
	)


static func _build_porch_bed(builder: GardenFeatures._Builder, feature: Dictionary) -> void:
	var rect: Rect2 = feature["rect"]
	var out: Vector2 = feature["facing"]
	var wall_at: Vector2 = feature["wall_at"]
	var half_length: float = feature["half_length"]
	var radius: float = feature["radius"]
	var scale: float = builder.scale
	var along_z: bool = out.x != 0.0
	var buried: float = builder.low(rect) - 3.0
	var top: float = builder.high(rect) + float(feature["height"]) * scale
	# Cut on the house's side of its wall, a little into the wall.
	var wall_point: Vector3 = builder.world(wall_at) - Vector3(out.x, 0.0, out.y) * builder.lap
	var planes: Array[Plane] = [Plane(-Vector3(out.x, 0.0, out.y), wall_point)]
	builder.oval(
		wall_at,
		half_length,
		radius,
		buried,
		top,
		along_z,
		TerrainMaterials.Kind.STONE,
		feature["color"],
		PORCH_WALL,
		planes
	)
	var soil: Dictionary = builder.oval(
		wall_at,
		half_length - PORCH_WALL + builder.lap / scale,
		radius - PORCH_WALL + builder.lap / scale,
		buried,
		top - 0.06 * scale,
		along_z,
		TerrainMaterials.Kind.NATURAL,
		GardenFeatures.SOIL_COLOR,
		0.0,
		planes
	)
	soil.erase("material")


static func _build_playhouse(builder: GardenFeatures._Builder, feature: Dictionary) -> void:
	var body: Rect2 = feature["body"]
	var facing: Vector2 = feature["facing"]
	var scale: float = builder.scale
	var lap: float = builder.lap
	var plastic: int = TerrainMaterials.Kind.PLASTIC
	var floor_top: float = builder.high(body) + 0.03 * scale
	var wall_top: float = floor_top + PLAYHOUSE_WALL * scale
	var holes: Array[AABB] = [
		builder.hole(body.grow(-PLAYHOUSE_THICKNESS), floor_top, wall_top + lap)
	]
	var thick: float = PLAYHOUSE_THICKNESS * 4.0
	var door: Vector2 = body.get_center() + facing * GardenFeatures._half_across(body, facing)
	var door_size := Vector2(
		PLAYHOUSE_DOOR.x if facing.x == 0.0 else thick,
		PLAYHOUSE_DOOR.x if facing.y == 0.0 else thick
	)
	holes.append(
		builder.hole(
			Rect2(door - door_size * 0.5, door_size),
			floor_top,
			floor_top + PLAYHOUSE_DOOR.y * scale
		)
	)
	for side: float in [-1.0, 1.0]:
		var normal: Vector2 = Vector2(-facing.y, facing.x) * side
		var window: Vector2 = body.get_center() + normal * GardenFeatures._half_across(body, normal)
		var window_size := Vector2(
			PLAYHOUSE_WINDOW.x if normal.x == 0.0 else thick,
			PLAYHOUSE_WINDOW.x if normal.y == 0.0 else thick
		)
		var sill: float = floor_top + 0.55 * scale
		holes.append(
			builder.hole(
				Rect2(window - window_size * 0.5, window_size),
				sill,
				sill + PLAYHOUSE_WINDOW.y * scale
			)
		)
	builder.block(body, builder.low(body) - 1.0, wall_top, plastic, feature["wall_color"], holes)
	builder.gable(
		body.grow(0.08),
		wall_top - lap,
		wall_top + PLAYHOUSE_RISE * scale,
		plastic,
		feature["roof_color"]
	)
	var slide: Vector2 = feature["slide"]
	if slide == Vector2.ZERO:
		return
	# The chute from under the eaves down to the lawn, its sides raised.
	var start: Vector2 = body.get_center() + slide * GardenFeatures._half_across(body, slide)
	var drop: float = SLIDE_TOP
	var length: float = Vector2(SLIDE_LENGTH, drop).length()
	var tilt: float = -atan2(drop, SLIDE_LENGTH)
	var yaw: float = atan2(slide.y, slide.x)
	var middle: Vector2 = start + slide * SLIDE_LENGTH * 0.5
	var mid_y: float = floor_top + drop * 0.5 * scale
	var color: Color = feature["slide_color"]
	builder.turned(
		middle,
		mid_y,
		Vector3(length, 0.04, SLIDE_WIDTH),
		yaw,
		plastic,
		color,
		Basis(Vector3.BACK, tilt)
	)
	var across := Vector2(-slide.y, slide.x)
	for side: float in [-0.5, 0.5]:
		builder.turned(
			middle + across * side * (SLIDE_WIDTH - 0.03),
			mid_y + 0.05 * scale,
			Vector3(length, 0.1, 0.03),
			yaw,
			plastic,
			color * 0.85,
			Basis(Vector3.BACK, tilt)
		)


static func _build_pool(builder: GardenFeatures._Builder, feature: Dictionary) -> void:
	var rect: Rect2 = feature["rect"]
	var at: Vector2 = feature["at"]
	var radius: float = feature["radius"]
	var color: Color = feature["color"]
	var scale: float = builder.scale
	var plastic: int = TerrainMaterials.Kind.PLASTIC
	var ground: float = builder.high(rect)
	var floor_top: float = ground + 0.02 * scale
	builder.disc(at, radius, builder.low(rect) - 0.3 * scale, floor_top, plastic, color * 0.85, 0.0)
	var wall: float = POOL_SHELL
	if bool(feature["inflatable"]):
		wall = POOL_RING
		builder.disc(at, radius, ground, ground + 0.14 * scale, plastic, color, POOL_RING)
		builder.disc(
			at,
			radius,
			ground + 0.12 * scale,
			ground + POOL_WALL * scale,
			plastic,
			feature["stripe"],
			POOL_RING
		)
	else:
		builder.disc(at, radius, ground, ground + POOL_WALL * scale, plastic, color, POOL_SHELL)
	builder.water(
		at,
		radius - wall + 0.01,
		radius - wall + 0.01,
		floor_top - builder.lap,
		ground + (POOL_WALL - 0.06) * scale,
		false
	)


static func _build_pond(builder: GardenFeatures._Builder, feature: Dictionary) -> void:
	var rect: Rect2 = feature["rect"]
	var at: Vector2 = feature["at"]
	var half_length: float = feature["half_length"]
	var radius: float = feature["radius"]
	var along_z: bool = feature["along_z"]
	var color: Color = feature["color"]
	var scale: float = builder.scale
	var stone: int = TerrainMaterials.Kind.STONE
	var ground: float = builder.high(rect)
	var buried: float = builder.low(rect) - 3.0
	var top: float = ground + float(feature["height"]) * scale
	var liner: float = ground + 0.04 * scale
	builder.oval(at, half_length, radius, buried, top, along_z, stone, color, POND_WALL)
	builder.oval(
		at, half_length - POND_WALL, radius - POND_WALL, buried, liner, along_z, stone, POND_LINER
	)
	# Coping stones round the rim, each a little bigger or smaller, lighter or darker.
	for point: Vector2 in _oval_rim(
		at, half_length - POND_WALL * 0.5, radius - POND_WALL * 0.5, along_z, POND_STONE * 1.6
	):
		var jitter: float = fposmod(sin(point.dot(Vector2(12.99, 78.23))) * 43758.5, 1.0)
		var shade: Color = color * (0.88 + 0.2 * jitter)
		shade.a = 1.0
		builder.disc(
			point,
			POND_STONE * (0.85 + 0.3 * jitter),
			top - 0.04 * scale,
			top + (0.03 + 0.03 * jitter) * scale,
			stone,
			shade,
			0.0
		)
	var inner: float = POND_WALL - builder.lap / scale
	builder.water(
		at, half_length - inner, radius - inner, liner - builder.lap, top - 0.07 * scale, along_z
	)


## Points round a stadium's outline about `spacing` apart.
static func _oval_rim(
	at: Vector2, half_length: float, radius: float, along_z: bool, spacing: float
) -> Array[Vector2]:
	var straight: float = maxf(half_length - radius, 0.0)
	var perimeter: float = TAU * radius + straight * 4.0
	var count: int = maxi(int(perimeter / spacing), 6)
	var out: Array[Vector2] = []
	for index: int in count:
		var walked: float = perimeter * index / count
		var point: Vector2
		# Round the far end, back along one side, round the near end, along the other.
		var end_arc: float = PI * radius
		if walked < end_arc:
			var angle: float = -PI * 0.5 + walked / radius
			point = Vector2(straight + cos(angle) * radius, sin(angle) * radius)
		elif walked < end_arc + straight * 2.0:
			point = Vector2(straight - (walked - end_arc), radius)
		elif walked < end_arc * 2.0 + straight * 2.0:
			var angle: float = PI * 0.5 + (walked - end_arc - straight * 2.0) / radius
			point = Vector2(-straight + cos(angle) * radius, sin(angle) * radius)
		else:
			point = Vector2(-straight + (walked - end_arc * 2.0 - straight * 2.0), -radius)
		out.append(at + (Vector2(point.y, point.x) if along_z else point))
	return out


static func _build_light_poles(builder: GardenFeatures._Builder, feature: Dictionary) -> void:
	var scale: float = builder.scale
	for pole: Vector2 in feature["poles"]:
		var rect := Rect2(pole - Vector2(LIGHTS_POLE, LIGHTS_POLE) * 0.5, Vector2.ONE * LIGHTS_POLE)
		builder.block(
			rect,
			builder.low(rect) - 0.4 * scale,
			builder.high(rect) + LIGHTS_POLE_HEIGHT * scale,
			TerrainMaterials.Kind.WOOD,
			TIMBER_COLOR * 0.8
		)


static func _build_trellis(builder: GardenFeatures._Builder, feature: Dictionary) -> void:
	if not bool(feature["trellis"]):
		return
	var rect: Rect2 = feature["rect"]
	var facing: Vector2 = feature["facing"]
	var color: Color = feature["color"]
	var scale: float = builder.scale
	var wood: int = TerrainMaterials.Kind.WOOD
	var along := Vector2(absf(facing.y), absf(facing.x))
	var span: float = GardenFeatures._half_across(rect, along) * 2.0
	var wall: Vector2 = rect.get_center() - facing * GardenFeatures._half_across(rect, facing)
	var plane: Vector2 = wall + facing * 0.06
	var ground: float = builder.high(rect)
	var height: float = float(feature["height"])
	var yaw: float = atan2(along.y, along.x)
	var columns: int = maxi(int(span / TRELLIS_PITCH), 1)
	for column: int in columns + 1:
		var spot: Vector2 = plane + along * (span * column / columns - span * 0.5)
		builder.turned(
			spot,
			ground + height * 0.5 * scale - builder.lap,
			Vector3(TRELLIS_SLAT, height, TRELLIS_SLAT),
			yaw,
			wood,
			color
		)
	var level: float = TRELLIS_PITCH
	while level < height:
		builder.turned(
			plane + facing * 0.03,
			ground + level * scale,
			Vector3(span, TRELLIS_SLAT, TRELLIS_SLAT),
			yaw,
			wood,
			color
		)
		level += TRELLIS_PITCH
	# Brackets back to the wall, so the lattice joins it.
	for column: int in [0, columns]:
		var spot: Vector2 = wall + along * (span * column / columns - span * 0.5) + facing * 0.03
		for at_height: float in [0.3, height - 0.2]:
			builder.turned(
				spot, ground + at_height * scale, Vector3(0.04, 0.04, 0.1), yaw, wood, color
			)


static func _build_hose(builder: GardenFeatures._Builder, feature: Dictionary) -> void:
	var color: Color = feature["color"]
	var scale: float = builder.scale
	var plastic: int = TerrainMaterials.Kind.PLASTIC
	var pieces: Array = feature["pieces"]
	# The last piece is the coil's footprint.
	for index: int in pieces.size() - 1:
		var piece: Dictionary = pieces[index]
		var rect: Rect2 = piece["rect"]
		var size: Vector2 = piece["size"]
		builder.turned(
			piece["at"],
			builder.high(rect) + HOSE_THICK * 0.5 * scale - builder.lap * 0.25,
			Vector3(size.x, HOSE_THICK, HOSE_THICK),
			piece["yaw"],
			plastic,
			color
		)
	var coil: Vector2 = feature["coil"]
	var coil_rect: Rect2 = (pieces[-1] as Dictionary)["rect"]
	var ground: float = builder.high(coil_rect)
	for ring: int in 3:
		builder.disc(
			coil,
			HOSE_COIL - ring * 0.02,
			ground + (ring * HOSE_THICK - 0.005) * scale,
			ground + (ring + 1) * HOSE_THICK * scale,
			plastic,
			color * (1.0 - ring * 0.06),
			HOSE_THICK * 1.1
		)
	if bool(feature["tap"]):
		var facing: Vector2 = feature["facing"]
		var wall: Vector2 = coil - facing * (HOSE_COIL + 0.05)
		builder.turned(
			wall + facing * 0.03,
			ground + 0.45 * scale,
			Vector3(0.1, 0.06, 0.06),
			atan2(facing.y, facing.x),
			TerrainMaterials.Kind.SHEET_METAL,
			Color(0.72, 0.6, 0.3)
		)


static func _build_bare_patch(builder: GardenFeatures._Builder, feature: Dictionary) -> void:
	var rect: Rect2 = feature["rect"]
	var scale: float = builder.scale
	var natural: int = TerrainMaterials.Kind.NATURAL
	var top: float = builder.high(rect) + 0.015 * scale
	builder.block(rect, builder.low(rect) - 2.0, top, natural, BARE_SOIL)
	for clod: Dictionary in feature["clods"]:
		var size: Vector3 = clod["size"]
		builder.turned(
			clod["at"], top + size.y * 0.3 * scale, size, clod["yaw"], natural, BARE_SOIL * 1.12
		)
	if not bool(feature["fork"]):
		return
	# A garden fork stuck in, leaning: its tines half in the dirt, its handle up along them.
	var at: Vector2 = feature["fork_at"]
	var yaw: float = feature["fork_yaw"]
	var lean: float = deg_to_rad(75.0)
	var way := Vector2(cos(yaw), sin(yaw))
	builder.turned(
		at + way * cos(lean) * 0.62,
		top + sin(lean) * 0.62 * scale,
		Vector3(1.0, 0.035, 0.035),
		yaw,
		TerrainMaterials.Kind.WOOD,
		Color(0.55, 0.4, 0.25),
		Basis(Vector3.BACK, lean)
	)
	builder.turned(
		at,
		top,
		Vector3(0.26, 0.03, 0.2),
		yaw,
		TerrainMaterials.Kind.SHEET_METAL,
		Color(0.45, 0.46, 0.48),
		Basis(Vector3.BACK, lean)
	)


static func _build_junk(builder: GardenFeatures._Builder, feature: Dictionary) -> void:
	var items: Array = feature["items"]
	if items.is_empty():
		return
	var scale: float = builder.scale
	var rect: Rect2 = feature["rect"]
	var boards: bool = int(feature["junk"]) == Junk.BOARDS
	var kind: int = TerrainMaterials.Kind.WOOD if boards else TerrainMaterials.Kind.BRICK
	var color: Color = BOARD_COLOR if boards else BRICK_COLOR
	var ground: float = builder.high(rect)
	for item: Dictionary in items:
		var size: Vector3 = item["size"]
		var at: Vector2 = item["at"]
		var lift: float = (int(item["level"]) + 0.5) * size.y
		var shade: Color = color * (0.9 + 0.15 * fposmod(at.x * 7.31 + at.y * 3.17, 1.0))
		shade.a = 1.0
		builder.turned(at, ground + lift * scale, size, item["yaw"], kind, shade)


# --- Plants ---------------------------------------------------------------------------------------


## The plants these kinds grow (see GardenFeatures.plants).
static func plants(
	feature: Dictionary, builder: GardenFeatures._Builder, rng: RandomNumberGenerator
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var scale: float = builder.scale
	match int(feature["kind"]):
		GardenFeatures.Kind.ARCH:
			out.append_array(_arch_roses(feature, builder, rng))
		GardenFeatures.Kind.VEG_PATCH:
			var top: float = builder.high(feature["rect"]) + 0.08 * scale
			var crops: Array[int] = [
				GardenBuilder.Plant.PEPPER,
				GardenBuilder.Plant.LETTUCE,
				GardenBuilder.Plant.BEAN,
				GardenBuilder.Plant.PEPPER,
				GardenBuilder.Plant.MARIGOLD,
			]
			for row: Dictionary in veg_rows(feature):
				var crop: int = row["crop"]
				var from: Vector2 = row["from"]
				var to: Vector2 = row["to"]
				var spacing: float = CAGE_SPACING if crop == VegCrop.TOMATO else 0.28
				var count: int = maxi(int(from.distance_to(to) / spacing), 1)
				for index: int in count:
					var at: Vector3 = builder.world(from.lerp(to, (index + 0.5) / count))
					at.y = top
					var kind: int = crops[crop]
					if crop == VegCrop.LETTUCE and rng.randf() < 0.4:
						kind = GardenBuilder.Plant.RED_LETTUCE
					var size: float = 1.5 if crop == VegCrop.TOMATO else rng.randf_range(0.9, 1.15)
					out.append({"at": at, "kind": kind, "size": size})
		GardenFeatures.Kind.TREE:
			if rng.randf() < 0.5:
				var at: Vector2 = feature["at"]
				var ring: float = float(feature["mulch"]) - 0.2
				var top: float = builder.high(feature["rect"]) + 0.04 * scale
				for index: int in rng.randi_range(4, 8):
					var angle: float = rng.randf() * TAU
					var spot: Vector3 = builder.world(at + Vector2(cos(angle), sin(angle)) * ring)
					spot.y = top
					out.append({"at": spot, "kind": GardenBuilder.Plant.MARIGOLD, "size": 1.0})
		GardenFeatures.Kind.PORCH_BED:
			out.append_array(_porch_plants(feature, builder, rng))
		GardenFeatures.Kind.POND:
			out.append_array(_pond_plants(feature, builder, rng))
		GardenFeatures.Kind.VINES:
			var rect: Rect2 = feature["rect"]
			var facing: Vector2 = feature["facing"]
			var along := Vector2(absf(facing.y), absf(facing.x))
			var wall: Vector2 = (
				rect.get_center() - facing * GardenFeatures._half_across(rect, facing)
			)
			out.append_array(
				wall_vines(
					builder,
					wall + facing * (0.06 if bool(feature["trellis"]) else 0.0),
					facing,
					along,
					GardenFeatures._half_across(rect, along) * 2.0,
					float(feature["height"]),
					builder.high(rect),
					rng
				)
			)
		GardenFeatures.Kind.WILD_CORNER:
			var rect: Rect2 = feature["rect"]
			var ground: float = builder.high(rect)
			var spacing: float = 0.17
			var columns: int = maxi(int(rect.size.x / spacing), 1)
			var rows: int = maxi(int(rect.size.y / spacing), 1)
			for column: int in columns:
				for row: int in rows:
					var spot := Vector2(
						rect.position.x + (column + rng.randf()) * rect.size.x / columns,
						rect.position.y + (row + rng.randf()) * rect.size.y / rows
					)
					var at: Vector3 = builder.world(spot)
					at.y = ground - 0.02 * scale
					var roll: float = rng.randf()
					var kind: int = GardenBuilder.Plant.WEED
					if roll < 0.08:
						kind = GardenBuilder.Plant.MARIGOLD
					elif roll < 0.15:
						kind = GardenBuilder.Plant.BEAN
					out.append({"at": at, "kind": kind, "size": rng.randf_range(0.8, 1.4)})
		GardenFeatures.Kind.BARE_PATCH:
			var rect: Rect2 = feature["rect"]
			var ground: float = builder.high(rect) + 0.015 * scale
			for weed: int in rng.randi_range(0, 4):
				var at: Vector3 = builder.world(
					Vector2(
						rng.randf_range(rect.position.x, rect.end.x),
						rng.randf_range(rect.position.y, rect.end.y)
					)
				)
				at.y = ground
				out.append(
					{"at": at, "kind": GardenBuilder.Plant.WEED, "size": rng.randf_range(0.5, 0.8)}
				)
	return out


## Roses up an arch's posts or legs and over its top.
static func _arch_roses(
	feature: Dictionary, builder: GardenFeatures._Builder, rng: RandomNumberGenerator
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var at: Vector2 = feature["at"]
	var yaw: float = feature["yaw"]
	var width: float = feature["width"]
	var depth: float = feature["depth"]
	var along := Vector2(cos(yaw), sin(yaw))
	var across := Vector2(-sin(yaw), cos(yaw))
	var base: float = builder.high(feature["rect"])
	var scale: float = builder.scale
	var metal: bool = int(feature["style"]) == Arch.METAL
	var sides: Array[float] = [-0.5, 0.5]
	# Now and then up one side only.
	if rng.randf() < 0.4:
		sides.remove_at(rng.randi_range(0, 1))
	var climb: float = ARCH_SPRING if metal else ARCH_HEIGHT
	for side: float in sides:
		var level: float = 0.1
		while level < climb:
			for front: float in [-0.5, 0.5]:
				var spot: Vector2 = at + along * front * depth + across * side * width
				var at_3d: Vector3 = builder.world(spot)
				at_3d.y = base + level * scale
				var out_way: Vector2 = across * side + along * front * 0.6
				(
					out
					. append(
						{
							"at": at_3d,
							"kind": GardenBuilder.Plant.VINE,
							"size": rng.randf_range(0.9, 1.3),
							"normal":
							Vector3(out_way.x, rng.randf_range(-0.2, 0.3), out_way.y).normalized(),
						}
					)
				)
			level += 0.22
	# Over the top.
	var top: float = base + (ARCH_SPRING + width * 0.5 if metal else ARCH_HEIGHT + 0.16) * scale
	var count: int = int(width / 0.2)
	for index: int in count + 1:
		var offset: float = -width * 0.5 + width * index / maxi(count, 1)
		var height: float = top
		if metal:
			var angle: float = acos(clampf(offset / (width * 0.5), -1.0, 1.0))
			height = base + (ARCH_SPRING + sin(angle) * width * 0.5) * scale
		var spot: Vector3 = builder.world(at + across * offset + along * rng.randf_range(-0.1, 0.1))
		spot.y = height
		(
			out
			. append(
				{
					"at": spot,
					"kind": GardenBuilder.Plant.VINE,
					"size": rng.randf_range(1.0, 1.4),
					"normal": Vector3.UP,
				}
			)
		)
	return out


## Marigolds and bushes in a porch bed's soil, inside its curve.
static func _porch_plants(
	feature: Dictionary, builder: GardenFeatures._Builder, rng: RandomNumberGenerator
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var out_way: Vector2 = feature["facing"]
	var wall_at: Vector2 = feature["wall_at"]
	var half_length: float = float(feature["half_length"]) - PORCH_WALL - 0.08
	var radius: float = float(feature["radius"]) - PORCH_WALL - 0.08
	var along := Vector2(absf(out_way.y), absf(out_way.x))
	var top: float = (
		builder.high(feature["rect"]) + (float(feature["height"]) - 0.06) * builder.scale
	)
	var straight: float = maxf(half_length - radius, 0.0)
	var spacing: float = 0.25
	var offset: float = -half_length
	while offset <= half_length:
		var reach: float = 0.12
		while reach <= radius:
			var end: float = maxf(absf(offset) - straight, 0.0)
			if end * end + reach * reach <= radius * radius:
				var at: Vector3 = builder.world(wall_at + along * offset + out_way * reach)
				at.y = top
				var kind: int = (
					GardenBuilder.Plant.MARIGOLD if rng.randf() < 0.6 else GardenBuilder.Plant.BEAN
				)
				out.append({"at": at, "kind": kind, "size": rng.randf_range(0.9, 1.3)})
			reach += spacing
		offset += spacing
	return out


## Reeds round a pond's rim and lilies on its water.
static func _pond_plants(
	feature: Dictionary, builder: GardenFeatures._Builder, rng: RandomNumberGenerator
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var at: Vector2 = feature["at"]
	var half_length: float = feature["half_length"]
	var radius: float = feature["radius"]
	var along_z: bool = feature["along_z"]
	var scale: float = builder.scale
	var ground: float = builder.high(feature["rect"])
	var water_top: float = ground + (float(feature["height"]) - 0.07) * scale
	for point: Vector2 in _oval_rim(at, half_length + 0.16, radius + 0.16, along_z, 0.2):
		if rng.randf() < 0.45:
			var spot: Vector3 = builder.world(point)
			spot.y = ground - 0.02 * scale
			out.append(
				{"at": spot, "kind": GardenBuilder.Plant.WEED, "size": rng.randf_range(1.2, 1.8)}
			)
	var lilies: int = rng.randi_range(2, 5)
	var straight: float = maxf(half_length - radius, 0.0)
	for lily: int in lilies:
		var angle: float = rng.randf() * TAU
		var reach: float = rng.randf_range(0.0, radius - POND_WALL - 0.12)
		var spot := Vector2(
			rng.randf_range(-straight, straight) + cos(angle) * reach, sin(angle) * reach
		)
		var world_spot: Vector3 = builder.world(at + (Vector2(spot.y, spot.x) if along_z else spot))
		world_spot.y = water_top
		out.append(
			{"at": world_spot, "kind": GardenBuilder.Plant.LILY, "size": rng.randf_range(0.9, 1.3)}
		)
	return out
