extends GutTest
## The house's floor plan: one to three bedrooms with one bathroom up to one each, every mix
## coming up; the rooms fill the house without overlapping; every bedroom and bathroom opens
## onto the hall and has a window; the openings fit their walls; and the furniture stands inside
## its rooms, clear of the doorways, of one another and of what the house keeps free.

const SEEDS: int = 300


func _plans() -> Array[HousePlan]:
	var plans: Array[HousePlan] = []
	for seed_value: int in SEEDS:
		plans.append(HousePlan.generate(seed_value * 7919 + 3))
	return plans


func test_every_mix_from_one_bed_one_bath_to_three_and_three_comes_up() -> void:
	var mixes: Dictionary = {}
	for plan: HousePlan in _plans():
		assert_between(plan.bedrooms, 1, 3)
		assert_between(plan.bathrooms, 1, plan.bedrooms, "no more bathrooms than bedrooms")
		mixes["%d/%d" % [plan.bedrooms, plan.bathrooms]] = true
		assert_eq(plan.rooms_of(HousePlan.Kind.BEDROOM).size(), plan.bedrooms)
		assert_eq(plan.rooms_of(HousePlan.Kind.BATHROOM).size(), plan.bathrooms)
		assert_lte(plan.depth, HousePlan.DEPTH_MAX + 0.001)
		assert_lte(plan.length, HousePlan.LENGTH_MAX + 0.001)
	assert_eq(mixes.size(), 6, "1/1, 2/1, 2/2, 3/1, 3/2 and 3/3: %s" % [mixes.keys()])
	var again: HousePlan = HousePlan.generate(3)
	var first: HousePlan = HousePlan.generate(3)
	assert_eq(again.rooms, first.rooms, "the same seed, the same house")
	assert_eq(again.openings, first.openings)


func test_the_rooms_fill_the_house_without_overlapping() -> void:
	for plan: HousePlan in _plans():
		var footprint := Rect2(0.0, 0.0, plan.depth, plan.length)
		var area: float = 0.0
		for index: int in plan.rooms.size():
			var rect: Rect2 = plan.rooms[index]["rect"]
			assert_true(footprint.grow(0.001).encloses(rect), "inside the house")
			area += rect.get_area()
			for other: int in range(index + 1, plan.rooms.size()):
				var overlap: Rect2 = rect.intersection(plan.rooms[other]["rect"])
				assert_lt(overlap.get_area(), 0.0001, "rooms %d and %d overlap" % [index, other])
		assert_almost_eq(area, footprint.get_area(), 0.01, "and fill it")
		for room: Dictionary in plan.rooms:
			var rect: Rect2 = room["rect"]
			if room["kind"] == HousePlan.Kind.BEDROOM:
				assert_gte(minf(rect.size.x, rect.size.y), HousePlan.BEDROOM_MIN - 0.001)


func test_every_bedroom_and_bathroom_opens_onto_the_hall_and_has_a_window() -> void:
	for plan: HousePlan in _plans():
		var hall: Rect2 = plan.rooms_of(HousePlan.Kind.HALL)[0]["rect"]
		for kind: HousePlan.Kind in [HousePlan.Kind.BEDROOM, HousePlan.Kind.BATHROOM]:
			for room: Dictionary in plan.rooms_of(kind):
				var rect: Rect2 = room["rect"]
				var doorways: int = 0
				for partition: Dictionary in plan.partitions:
					var from: Vector2 = partition["from"]
					var to: Vector2 = partition["to"]
					var way: Vector2 = (to - from).normalized()
					for middle: float in partition["doorways"]:
						var at: Vector2 = from + way * middle
						var into_room: bool = rect.grow(0.01).has_point(at)
						var into_hall: bool = hall.grow(0.01).has_point(at)
						var clear: float = HousePlan.DOORWAY.x * 0.5
						if into_room and into_hall:
							assert_gte(at.y - clear, rect.position.y, "the doorway fits the room")
							assert_lte(at.y + clear, rect.end.y)
							doorways += 1
				assert_eq(doorways, 1, "one doorway onto the hall")
				var windows: int = 0
				for opening: Dictionary in plan.openings:
					var wall: int = opening["wall"]
					var along: float = opening["along"]
					var on_wall: bool = (
						(wall == 2 and rect.position.x < 0.01)
						or (wall == 3 and rect.end.x > plan.depth - 0.01)
						or (wall == 0 and rect.position.y < 0.01)
						or (wall == 1 and rect.end.y > plan.length - 0.01)
					)
					var spot: float = along
					var inside: bool = (
						spot > rect.position.y and spot < rect.end.y
						if wall >= 2
						else spot > rect.position.x and spot < rect.end.x
					)
					if on_wall and inside and not opening["door"]:
						windows += 1
				assert_gte(windows, 1, "a window")


func test_the_openings_fit_their_walls_and_there_is_a_front_door_and_a_garden_door() -> void:
	for plan: HousePlan in _plans():
		var doors: int = 0
		var living: Rect2 = plan.living_rect()
		for index: int in plan.openings.size():
			var opening: Dictionary = plan.openings[index]
			var wall: int = opening["wall"]
			var half: float = float(opening["width"]) * 0.5
			var along: float = opening["along"]
			var length: float = plan.length if wall >= 2 else plan.depth
			assert_gt(along - half, HousePlan.WALL, "clear of the corner")
			assert_lt(along + half, length - HousePlan.WALL)
			for other: int in range(index + 1, plan.openings.size()):
				var second: Dictionary = plan.openings[other]
				if int(second["wall"]) != wall:
					continue
				var apart: float = absf(float(second["along"]) - along)
				assert_gt(apart, half + float(second["width"]) * 0.5, "openings overlap")
			if opening["door"]:
				doors += 1
				assert_true(wall == 2 or wall == 3, "onto the street or the garden")
				assert_between(along, living.position.y, living.end.y, "from the living room")
				if wall == 2:
					var clear: float = half + 0.1
					assert_true(
						along + clear <= plan.table.position.y or along - clear >= plan.table.end.y,
						"the table keeps clear of the front door"
					)
		assert_eq(doors, 2)


func test_the_furniture_stands_in_its_rooms_clear_of_doorways_and_of_one_another() -> void:
	var types := InteriorRoomFurniture.FurnitureType
	for plan: HousePlan in _plans().slice(0, 120):
		var keep_clear: Array[Rect2] = [Rect2(HousePlan.WALL, plan.gap_along - 0.2, 0.4, 0.4)]
		plan.furnish(5, keep_clear)
		var counts: Dictionary = {}
		var solid: Array[Rect2] = []
		var clearings: Array[Rect2] = plan.doorway_clearings()
		clearings.append(plan.table)
		clearings.append_array(keep_clear)
		for piece: Dictionary in plan.furniture:
			var rect: Rect2 = piece["rect"]
			counts[piece["type"]] = int(counts.get(piece["type"], 0)) + 1
			var room_found: bool = false
			for room: Dictionary in plan.rooms:
				room_found = room_found or plan.inner_rect(room["rect"]).grow(0.001).encloses(rect)
			assert_true(room_found, "inside a room")
			if piece["type"] == types.RUG:
				continue
			for clearing: Rect2 in clearings:
				assert_false(rect.intersects(clearing), "clear of doorways, table and gap")
			for other: Rect2 in solid:
				assert_false(rect.intersects(other), "clear of other furniture")
			solid.append(rect)
		assert_eq(int(counts.get(types.BED, 0)), plan.bedrooms, "a bed in every bedroom")
		assert_eq(int(counts.get(types.TOILET, 0)), plan.bathrooms, "a toilet in every bathroom")
		assert_gte(int(counts.get(types.COUNTER, 0)), 1, "a kitchen")
		assert_gte(int(counts.get(types.COUCH, 0)), 1, "a couch")
