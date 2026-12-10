class_name HousePlan
extends RefCounted
## A house's floor plan, rolled from a seed: a one-storey ranch house with one to three bedrooms
## and one bathroom up to one for each bedroom. Every size is a real-world metre.
##
## Seen from above with the garden on the +x side: x runs across the house from its back wall
## (0) to the wall facing the garden (depth), z along it (0 to length). The outside walls are
## numbered as the crawlspace numbers its own: 0 and 1 the ends (z 0 and z length), 2 the back
## (x 0), 3 the garden side (x depth). Sizes are to the walls' outer faces.
##
## At one end the living room runs the whole depth of the house, with the kitchen in its back
## corner, the terrarium's table against the back wall and the door out to the garden. A hall
## leads from it down the middle of the rest, with a strip of rooms either side: the bedrooms
## and bathrooms, each with a doorway onto the hall and a window in its outside wall. The rooms
## are shared between the two strips so they come out about as long, and the shorter strip's
## rooms are stretched to meet the end (bedrooms first). furnish() then stands furniture against
## the walls, clear of the doorways and of whatever the house keeps free.

enum Kind { LIVING, BEDROOM, BATHROOM, HALL }

const BEDROOMS_MIN: int = 1
const BEDROOMS_MAX: int = 3
## The outside walls' and the inside walls' thickness.
const WALL: float = 0.15
const PARTITION: float = 0.1
## The depth of the strips of rooms either side of the hall, and the hall's width.
const STRIP_MIN: float = 3.0
const STRIP_MAX: float = 3.6
const HALL_MIN: float = 1.0
const HALL_MAX: float = 1.2
## Rooms' lengths along the house.
const BEDROOM_MIN: float = 2.8
const BEDROOM_MAX: float = 3.4
const BATHROOM_MIN: float = 1.7
const BATHROOM_MAX: float = 2.2
## The living room's length, and how much longer it is for each bedroom past the first.
const LIVING_MIN: float = 4.2
const LIVING_MAX: float = 5.0
const LIVING_PER_BEDROOM: float = 0.3
## The biggest house a plan makes (what the backyard is sized for): two strips and the hall
## deep, and the longest living room with the longer of two strips of three rooms.
const DEPTH_MAX: float = STRIP_MAX * 2.0 + HALL_MAX
const LENGTH_MAX: float = (
	LIVING_MAX + LIVING_PER_BEDROOM * (BEDROOMS_MAX - 1) + BEDROOM_MAX * 3.0 - 1.2
)
## A doorway between rooms (no door in it), and the door out to the garden.
const DOORWAY := Vector2(0.8, 2.0)
const DOOR := Vector2(0.9, 2.0)
## How far a doorway stays from a room's corner.
const DOORWAY_MARGIN: float = 0.15
## Windows: width, sill and height of each kind of room's.
const BEDROOM_WINDOW := Vector3(1.1, 0.9, 1.1)
const BATHROOM_WINDOW := Vector3(0.6, 1.35, 0.55)
const LIVING_WINDOW := Vector3(1.2, 0.85, 1.15)
const KITCHEN_WINDOW := Vector3(0.9, 1.05, 0.9)
## Openings in the living room's garden wall keep this far from its ends.
const CORNER_CLEAR: float = 0.2
## Furniture keeps this clear in front of a doorway, on both sides of it.
const DOOR_CLEAR: float = 0.9
## The front door may stand this much further from the inside wall at most; the table keeps
## this far from the kitchen's corner and from the front door's clearing.
const FRONT_DOOR_SLIDE: float = 0.4
const TABLE_CORNER_CLEAR: float = 0.3
const TABLE_DOOR_CLEAR: float = 0.4
## The terrarium's table: its length (along the back wall) and depth, and its gap from the wall.
const TABLE := Vector2(1.8, 0.9)
const TABLE_FROM_WALL: float = 0.25
## Free floor kept round a free-standing piece (the dining table), and the step furniture is
## tried at along a wall.
const FREE_STANDING_CLEAR: float = 0.6
const FURNITURE_STEP: float = 0.2

var bedrooms: int = 1
var bathrooms: int = 1
var depth: float = 0.0
var length: float = 0.0
## Whether the living room is at the z-length end (else at z 0).
var living_at_far_end: bool = false
## Every room: {"kind": Kind, "rect": Rect2 in x/z}.
var rooms: Array[Dictionary] = []
## The inside walls: {"from": Vector2, "to": Vector2 (x/z, along one axis), "doorways":
## PackedFloat32Array of doorway middles, as distances from `from`}.
var partitions: Array[Dictionary] = []
## Openings in the outside walls: {"wall": int, "along": float (x on walls 0 and 1, z on 2 and
## 3), "width", "sill", "height": float, "door": bool}.
var openings: Array[Dictionary] = []
## The terrarium's table, in x/z.
var table: Rect2 = Rect2()
## Where along the back wall (z) the rotted gap in the floor would best come up: beside the
## table, in the living room.
var gap_along: float = 0.0
## What furnish() stood: {"type": InteriorRoomFurniture.FurnitureType, "at": Vector2 (x/z of its
## middle), "yaw": float, "rect": Rect2 (its footprint in x/z)}.
var furniture: Array[Dictionary] = []


static func generate(seed_value: int) -> HousePlan:
	var plan := HousePlan.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	plan.bedrooms = rng.randi_range(BEDROOMS_MIN, BEDROOMS_MAX)
	plan.bathrooms = rng.randi_range(1, plan.bedrooms)
	var back_depth: float = rng.randf_range(STRIP_MIN, STRIP_MAX)
	var hall_width: float = rng.randf_range(HALL_MIN, HALL_MAX)
	var front_depth: float = rng.randf_range(STRIP_MIN, STRIP_MAX)
	plan.depth = back_depth + hall_width + front_depth
	# The bedrooms and bathrooms, longest first, each to the strip with less in it so far.
	var private_rooms: Array = []
	for _bedroom: int in plan.bedrooms:
		private_rooms.append([Kind.BEDROOM, rng.randf_range(BEDROOM_MIN, BEDROOM_MAX)])
	for _bathroom: int in plan.bathrooms:
		private_rooms.append([Kind.BATHROOM, rng.randf_range(BATHROOM_MIN, BATHROOM_MAX)])
	private_rooms.sort_custom(
		func(first: Array, second: Array) -> bool: return first[1] > second[1]
	)
	var strips: Array = [[], []]
	var totals: Array[float] = [0.0, 0.0]
	for room: Array in private_rooms:
		var side: int = rng.randi() % 2
		if not is_equal_approx(totals[0], totals[1]):
			side = 0 if totals[0] < totals[1] else 1
		strips[side].append(room)
		totals[side] += float(room[1])
	var private_length: float = maxf(totals[0], totals[1])
	for side: int in 2:
		_shuffle(strips[side], rng)
		_stretch(strips[side], private_length - totals[side])
	var living_length: float = (
		rng.randf_range(LIVING_MIN, LIVING_MAX) + LIVING_PER_BEDROOM * (plan.bedrooms - 1)
	)
	plan.length = living_length + private_length
	plan._lay_out(rng, back_depth, hall_width, living_length, strips)
	plan.living_at_far_end = rng.randf() < 0.5
	if plan.living_at_far_end:
		plan._flip()
	return plan


## The rooms of one kind.
func rooms_of(kind: Kind) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for room: Dictionary in rooms:
		if room["kind"] == kind:
			found.append(room)
	return found


## The living room's rect.
func living_rect() -> Rect2:
	return rooms_of(Kind.LIVING)[0]["rect"]


## A room's floor inside its walls: its rect less the outside walls' and the inside walls'
## thickness.
func inner_rect(room_rect: Rect2) -> Rect2:
	var inside := Rect2(WALL, WALL, depth - WALL * 2.0, length - WALL * 2.0)
	return room_rect.intersection(inside).grow(-PARTITION * 0.5)


## Floor kept clear in front of every doorway and of the door out, on both sides.
func doorway_clearings() -> Array[Rect2]:
	var clearings: Array[Rect2] = []
	for partition: Dictionary in partitions:
		var from: Vector2 = partition["from"]
		var to: Vector2 = partition["to"]
		var way: Vector2 = (to - from).normalized()
		for middle: float in partition["doorways"]:
			var at: Vector2 = from + way * middle
			var half_along: float = DOORWAY.x * 0.5 + 0.1
			clearings.append(
				(
					Rect2(at.x - DOOR_CLEAR, at.y - half_along, DOOR_CLEAR * 2.0, half_along * 2.0)
					if absf(way.y) > 0.5
					else Rect2(
						at.x - half_along, at.y - DOOR_CLEAR, half_along * 2.0, DOOR_CLEAR * 2.0
					)
				)
			)
	for opening: Dictionary in openings:
		if not opening["door"]:
			continue
		var half_along: float = float(opening["width"]) * 0.5 + 0.1
		var along: float = opening["along"]
		match int(opening["wall"]):
			2:
				clearings.append(
					Rect2(0.0, along - half_along, DOOR_CLEAR + WALL, half_along * 2.0)
				)
			3:
				clearings.append(
					Rect2(
						depth - DOOR_CLEAR - WALL,
						along - half_along,
						DOOR_CLEAR + WALL,
						half_along * 2.0
					)
				)
			0:
				clearings.append(
					Rect2(along - half_along, 0.0, half_along * 2.0, DOOR_CLEAR + WALL)
				)
			1:
				clearings.append(
					Rect2(
						along - half_along,
						length - DOOR_CLEAR - WALL,
						half_along * 2.0,
						DOOR_CLEAR + WALL
					)
				)
	return clearings


# --- Laying it out -------------------------------------------------------------------------------


## The rooms, the inside walls and the openings, with the living room at z 0.
func _lay_out(
	rng: RandomNumberGenerator,
	back_depth: float,
	hall_width: float,
	living_length: float,
	strips: Array
) -> void:
	var front_x: float = back_depth + hall_width
	rooms.append({"kind": Kind.LIVING, "rect": Rect2(0.0, 0.0, depth, living_length)})
	rooms.append(
		{
			"kind": Kind.HALL,
			"rect": Rect2(back_depth, living_length, hall_width, length - living_length)
		}
	)
	# The hall's two walls, the doorways in them added room by room.
	var hall_walls: Array[Dictionary] = []
	for wall_x: float in [back_depth, front_x]:
		hall_walls.append(
			{
				"from": Vector2(wall_x, living_length),
				"to": Vector2(wall_x, length),
				"doorways": PackedFloat32Array()
			}
		)
	# Across the house where the living room meets the rest, open to the hall.
	partitions.append(
		{
			"from": Vector2(0.0, living_length),
			"to": Vector2(back_depth, living_length),
			"doorways": PackedFloat32Array()
		}
	)
	partitions.append(
		{
			"from": Vector2(front_x, living_length),
			"to": Vector2(depth, living_length),
			"doorways": PackedFloat32Array()
		}
	)
	for side: int in 2:
		var low_x: float = 0.0 if side == 0 else front_x
		var high_x: float = back_depth if side == 0 else depth
		var cursor: float = living_length
		var strip: Array = strips[side]
		for index: int in strip.size():
			var kind: Kind = strip[index][0]
			var room_length: float = strip[index][1]
			var rect := Rect2(low_x, cursor, high_x - low_x, room_length)
			rooms.append({"kind": kind, "rect": rect})
			var reach: float = DOORWAY.x * 0.5 + DOORWAY_MARGIN + PARTITION
			var middle: float = rng.randf_range(rect.position.y + reach, rect.end.y - reach)
			var doorways: PackedFloat32Array = hall_walls[side]["doorways"]
			doorways.append(middle - living_length)
			hall_walls[side]["doorways"] = doorways
			if index < strip.size() - 1:
				partitions.append(
					{
						"from": Vector2(low_x, rect.end.y),
						"to": Vector2(high_x, rect.end.y),
						"doorways": PackedFloat32Array()
					}
				)
			# A window in its outside wall, and a bedroom at the end of the house may have one
			# in the end wall too.
			var window: Vector3 = BEDROOM_WINDOW if kind == Kind.BEDROOM else BATHROOM_WINDOW
			var jitter: float = minf(0.2, (room_length - window.x) * 0.5 - 0.3)
			_add_opening(
				2 if side == 0 else 3,
				rect.get_center().y + rng.randf_range(-maxf(jitter, 0.0), maxf(jitter, 0.0)),
				window,
				false
			)
			if index == strip.size() - 1 and kind == Kind.BEDROOM and rng.randf() < 0.5:
				_add_opening(1, rect.get_center().x, window, false)
			cursor = rect.end.y
	partitions.append_array(hall_walls)
	_lay_out_living(rng, back_depth, front_x, living_length)


## The living room's openings and the terrarium's table: the door out to the garden and windows
## along the garden wall (the door in one of three stretches of it, a window in each of the
## others mostly), a window in the end wall, one over the kitchen, the front door in the back
## wall (the street's side) near the inside wall, and the table against the back wall between
## the kitchen's corner and the front door.
func _lay_out_living(
	rng: RandomNumberGenerator, back_depth: float, front_x: float, living_length: float
) -> void:
	# The wall between its corner and the inside wall, a little in from each.
	var first: float = WALL + CORNER_CLEAR
	var stretch: float = (living_length - PARTITION * 0.5 - CORNER_CLEAR - first) / 3.0
	var door_stretch: int = rng.randi_range(0, 2)
	for index: int in 3:
		var middle: float = first + stretch * (index + 0.5)
		if index == door_stretch:
			_add_opening(3, middle, Vector3(DOOR.x, 0.0, DOOR.y), true)
		elif rng.randf() < 0.8:
			var window: Vector3 = LIVING_WINDOW
			window.x = minf(window.x, stretch - 0.2)
			_add_opening(3, middle, window, false)
	if rng.randf() < 0.7:
		_add_opening(0, (front_x + depth) * 0.5, LIVING_WINDOW, false)
	_add_opening(0, back_depth * 0.5, KITCHEN_WINDOW, false)
	var front_door: float = (
		living_length
		- PARTITION * 0.5
		- CORNER_CLEAR
		- DOOR.x * 0.5
		- rng.randf_range(0.0, FRONT_DOOR_SLIDE)
	)
	_add_opening(2, front_door, Vector3(DOOR.x, 0.0, DOOR.y), true)
	# The table, between the kitchen's corner and the front door, and the gap in the floor just
	# past its end.
	var half: float = TABLE.x * 0.5
	var lowest: float = WALL + TABLE_CORNER_CLEAR + half
	var highest: float = maxf(front_door - DOOR.x * 0.5 - TABLE_DOOR_CLEAR - half, lowest)
	var middle_z: float = rng.randf_range(lowest, highest)
	table = Rect2(WALL + TABLE_FROM_WALL, middle_z - half, TABLE.y, TABLE.x)
	gap_along = table.end.y + 0.4 if middle_z < living_length * 0.5 else table.position.y - 0.4


func _add_opening(wall: int, along: float, size: Vector3, door: bool) -> void:
	(
		openings
		. append(
			{
				"wall": wall,
				"along": along,
				"width": size.x,
				"sill": size.y,
				"height": size.z,
				"door": door,
			}
		)
	)


## Mirrors the plan along z, so the living room is at the far end.
func _flip() -> void:
	for room: Dictionary in rooms:
		room["rect"] = _flip_rect(room["rect"])
	for partition: Dictionary in partitions:
		var from: Vector2 = partition["from"]
		var to: Vector2 = partition["to"]
		var flipped_from := Vector2(from.x, length - from.y)
		var flipped_to := Vector2(to.x, length - to.y)
		partition["from"] = flipped_from
		partition["to"] = flipped_to
	for opening: Dictionary in openings:
		var wall: int = opening["wall"]
		if wall >= 2:
			opening["along"] = length - float(opening["along"])
		else:
			opening["wall"] = 1 - wall
	table = _flip_rect(table)
	gap_along = length - gap_along


func _flip_rect(rect: Rect2) -> Rect2:
	return Rect2(rect.position.x, length - rect.end.y, rect.size.x, rect.size.y)


static func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for index: int in range(items.size() - 1, 0, -1):
		var swap: int = rng.randi_range(0, index)
		var held: Variant = items[index]
		items[index] = items[swap]
		items[swap] = held


## Shares extra length among a strip's rooms: the bedrooms', or all of them with none.
static func _stretch(strip: Array, extra: float) -> void:
	if extra <= 0.0 or strip.is_empty():
		return
	var takers: Array = strip.filter(func(room: Array) -> bool: return room[0] == Kind.BEDROOM)
	if takers.is_empty():
		takers = strip
	for room: Array in takers:
		room[1] = float(room[1]) + extra / takers.size()


# --- Furniture -----------------------------------------------------------------------------------


## Stands each room's furniture against its walls, clear of the doorways, of one another, of the
## table and of `keep_clear` (x/z rects in the plan's metres): a bedroom's bed, dresser, desk and
## maybe a bookshelf; a bathroom's toilet, sink and tub; the living room's kitchen counters (in
## its back corner by the end wall), couch, TV, armchair, bookshelf and lamp, with a rug, and a
## dining table in a house of two bedrooms or more. A piece with nowhere to go is left out.
func furnish(seed_value: int, keep_clear: Array[Rect2] = []) -> void:
	furniture.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var blocked: Array[Rect2] = doorway_clearings()
	blocked.append(table.grow(0.3))
	blocked.append_array(keep_clear)
	var types := InteriorRoomFurniture.FurnitureType
	for room: Dictionary in rooms:
		var inner: Rect2 = inner_rect(room["rect"])
		var taken: Array[Rect2] = blocked.duplicate()
		match int(room["kind"]):
			Kind.BEDROOM:
				var wanted: Array = [types.BED, types.DRESSER, types.DESK]
				if rng.randf() < 0.5:
					wanted.append(types.BOOKSHELF)
				for type: int in wanted:
					_place_against_wall(type, inner, taken, rng, inner.get_center())
			Kind.BATHROOM:
				for type: int in [types.TOILET, types.SINK, types.TUB]:
					_place_against_wall(type, inner, taken, rng, inner.get_center())
			Kind.LIVING:
				_furnish_living(inner, taken, rng)


func _furnish_living(inner: Rect2, taken: Array[Rect2], rng: RandomNumberGenerator) -> void:
	var types := InteriorRoomFurniture.FurnitureType
	# The kitchen's corner: the back wall at the end of the house.
	var end_z: float = inner.end.y if living_at_far_end else inner.position.y
	var kitchen := Vector2(inner.position.x, end_z)
	for _counter: int in 2:
		_place_against_wall(types.COUNTER, inner, taken, rng, kitchen)
	var lounge := Vector2(inner.end.x, inner.get_center().y)
	for type: int in [types.COUCH, types.TV_STAND, types.ARMCHAIR, types.BOOKSHELF]:
		_place_against_wall(type, inner, taken, rng, lounge)
	_place_against_wall(types.FLOOR_LAMP, inner, taken, rng, lounge)
	if bedrooms >= 2:
		_place_free(types.DINING_TABLE, inner, taken, rng, kitchen.lerp(inner.get_center(), 0.6))
	_place_free(types.RUG, inner, taken, rng, lounge.lerp(inner.get_center(), 0.5), false)


## Puts a piece with its back to one of a room's walls, as near a point as it fits; false when
## it fits nowhere.
func _place_against_wall(
	type: int, inner: Rect2, taken: Array[Rect2], rng: RandomNumberGenerator, near: Vector2
) -> bool:
	var footprint: Vector3 = InteriorRoomFurniture.get_footprint(type)
	var candidates: Array = []
	# The four walls: the inward normal, and the line the piece's back stands on.
	var sides: Array = [
		[Vector2(0.0, 1.0), inner.position.y],
		[Vector2(0.0, -1.0), inner.end.y],
		[Vector2(1.0, 0.0), inner.position.x],
		[Vector2(-1.0, 0.0), inner.end.x],
	]
	for side: Array in sides:
		var normal: Vector2 = side[0]
		var line: float = side[1]
		var along_x: bool = absf(normal.y) > 0.5
		var size := (
			Vector2(footprint.x, footprint.z) if along_x else Vector2(footprint.z, footprint.x)
		)
		var low: float = (inner.position.x if along_x else inner.position.y) + 0.02
		var high: float = (inner.end.x if along_x else inner.end.y) - 0.02
		var room_along: float = size.x if along_x else size.y
		var steps: int = int(floor((high - low - room_along) / FURNITURE_STEP))
		for step: int in steps + 1:
			var start: float = low + step * FURNITURE_STEP
			var rect: Rect2
			if along_x:
				var top: float = line if normal.y > 0.0 else line - size.y
				rect = Rect2(start, top, size.x, size.y)
			else:
				var left: float = line if normal.x > 0.0 else line - size.x
				rect = Rect2(left, start, size.x, size.y)
			candidates.append(
				[rect, normal, rect.get_center().distance_to(near) + rng.randf() * 0.3]
			)
	candidates.sort_custom(func(first: Array, second: Array) -> bool: return first[2] < second[2])
	for candidate: Array in candidates:
		var rect: Rect2 = candidate[0]
		if _fits(rect, inner, taken):
			var normal: Vector2 = candidate[1]
			_stand(type, rect, atan2(normal.x, normal.y), taken)
			return true
	return false


## Puts a free-standing piece (no wall behind it) as near a point as it fits with clear floor
## round it; false when it fits nowhere. `solid` off (a rug) lets it lie under other things.
func _place_free(
	type: int,
	inner: Rect2,
	taken: Array[Rect2],
	rng: RandomNumberGenerator,
	near: Vector2,
	solid: bool = true
) -> bool:
	var footprint: Vector3 = InteriorRoomFurniture.get_footprint(type)
	var turned: bool = inner.size.y > inner.size.x
	var size := Vector2(footprint.z, footprint.x) if turned else Vector2(footprint.x, footprint.z)
	var best: Rect2 = Rect2()
	var best_distance: float = INF
	var steps := Vector2i(
		int(floor((inner.size.x - size.x) / FURNITURE_STEP)),
		int(floor((inner.size.y - size.y) / FURNITURE_STEP))
	)
	for step_x: int in steps.x + 1:
		for step_z: int in steps.y + 1:
			var rect := Rect2(inner.position + Vector2(step_x, step_z) * FURNITURE_STEP, size)
			var room_round: Rect2 = rect.grow(FREE_STANDING_CLEAR) if solid else rect
			if solid and not _fits(room_round, inner.grow(FREE_STANDING_CLEAR), taken):
				continue
			if not solid and not inner.encloses(rect):
				continue
			var distance: float = rect.get_center().distance_to(near) + rng.randf() * 0.2
			if distance < best_distance:
				best_distance = distance
				best = rect
	if not best.has_area():
		return false
	if solid:
		_stand(type, best, PI * 0.5 if turned else 0.0, taken)
	else:
		furniture.append(
			{
				"type": type,
				"at": best.get_center(),
				"yaw": PI * 0.5 if turned else 0.0,
				"rect": best
			}
		)
	return true


func _fits(rect: Rect2, inner: Rect2, taken: Array[Rect2]) -> bool:
	if not inner.encloses(rect):
		return false
	for other: Rect2 in taken:
		if rect.intersects(other):
			return false
	return true


func _stand(type: int, rect: Rect2, yaw: float, taken: Array[Rect2]) -> void:
	furniture.append({"type": type, "at": rect.get_center(), "yaw": yaw, "rect": rect})
	taken.append(rect.grow(0.05))
