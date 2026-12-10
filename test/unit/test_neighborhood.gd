extends GutTest
## The street of lots (NeighborhoodPlanner.lay_out): three or four lots side by side along the
## street, inside the map and never overlapping; each house inside its lot with its front on the
## same line, its steps inside the lot, and the backyard behind it inside the lot; the verge,
## sidewalks and road across the map in that order, clear of the lots; one home; and the same
## seed, the same street. Level areas grade the ground: flat to their height inside, the natural
## ground back beyond their blend, a sharp step where the blend is nothing. The street's
## furniture keeps off the front walks, gives every house a mailbox and a bin, keeps its gap
## along each side, and has lights, hydrants, a bench and trees.

const SEEDS: int = 60
const CHUNK: float = 16.0


func test_the_lots_line_the_street_without_overlapping() -> void:
	for seed_value: int in SEEDS:
		var layout: Dictionary = NeighborhoodPlanner.lay_out(seed_value * 977 + 5, CHUNK)
		var chunks: Vector2i = layout["chunks"]
		var half := Vector2(chunks) * CHUNK * 0.5
		var map := Rect2(-half, half * 2.0)
		var lots: Array = layout["lots"]
		assert_between(lots.size(), NeighborhoodPlanner.LOTS_MIN, NeighborhoodPlanner.LOTS_MAX)
		var homes: int = 0
		var front_x: float = (lots[0]["house"] as Rect2).position.x
		for index: int in lots.size():
			var lot: Dictionary = lots[index]
			var rect: Rect2 = lot["rect"]
			var house: Rect2 = lot["house"]
			var backyard: Rect2 = lot["backyard"]
			assert_true(map.encloses(rect), "lot %d inside the map" % index)
			assert_true(rect.encloses(house), "its house inside it")
			assert_true(rect.encloses(backyard), "its backyard inside it")
			assert_gt(backyard.position.x, house.position.x, "the backyard behind the front wall")
			assert_almost_eq(house.position.x, front_x, 0.01, "the fronts in a line")
			for stairs: Rect2 in HouseBuilder.stairs_rects(lot["plan"], house, 80.0):
				assert_true(rect.encloses(stairs), "lot %d's steps inside it" % index)
			if lot["home"]:
				homes += 1
			if index > 0:
				var before: Rect2 = lots[index - 1]["rect"]
				assert_almost_eq(rect.position.y, before.end.y, 0.01, "side by side")
		assert_eq(homes, 1, "one home")
		var verge: Rect2 = layout["verge"]
		var road: Rect2 = layout["road"]
		var walks: Array = layout["sidewalks"]
		assert_lte(verge.end.x, (walks[0] as Rect2).position.x + 0.01)
		assert_lte((walks[0] as Rect2).end.x, road.position.x + 0.01)
		assert_lte(road.end.x, (walks[1] as Rect2).position.x + 0.01)
		assert_lte((walks[1] as Rect2).end.x, (lots[0]["rect"] as Rect2).position.x + 0.01)
	var again: Dictionary = NeighborhoodPlanner.lay_out(42, CHUNK)
	var first: Dictionary = NeighborhoodPlanner.lay_out(42, CHUNK)
	assert_eq(again["chunks"], first["chunks"], "the same seed, the same street")
	assert_eq((again["lots"] as Array).size(), (first["lots"] as Array).size())


func test_level_areas_grade_the_ground() -> void:
	var world := OpenTerrain.new()
	world.rebuild_on_ready = false
	world.noise_amplitude = 20.0
	add_child_autofree(world)
	var spot := Vector3(10.0, 0.0, 10.0)
	var far := Vector3(-60.0, 0.0, -60.0)
	var natural: float = world.get_surface_height_at(far)
	var level: float = world.get_surface_height_at(spot) + 7.0
	world.level_areas = [
		{"rect": Rect2(0.0, 0.0, 40.0, 40.0), "height": level, "blend": 10.0},
		{"rect": Rect2(30.0, 0.0, 10.0, 40.0), "height": level - 3.0, "blend": 0.0},
	]
	assert_almost_eq(world.get_surface_height_at(spot), level, 0.01, "flat inside")
	assert_almost_eq(world.get_surface_height_at(Vector3(35.0, 0.0, 20.0)), level - 3.0, 0.01)
	assert_almost_eq(world.get_surface_height_at(Vector3(29.9, 0.0, 20.0)), level, 0.01, "a step")
	assert_almost_eq(world.get_surface_height_at(far), natural, 0.01, "untouched beyond the blend")


func test_the_street_furniture_keeps_off_the_walks_and_its_gaps() -> void:
	for seed_value: int in [3, 11, 29]:
		var layout: Dictionary = NeighborhoodPlanner.lay_out(seed_value, CHUNK)
		var near: Rect2 = (layout["sidewalks"] as Array)[1]
		var walks: Array[Rect2] = []
		for lot: Dictionary in layout["lots"]:
			var plan: HousePlan = lot["plan"]
			var house: Rect2 = lot["house"]
			for opening: Dictionary in plan.openings:
				if opening["door"] and int(opening["wall"]) == 2:
					var along: float = house.position.y + float(opening["along"]) * 80.0
					walks.append(
						Rect2(near.end.x, along - 40.0, house.position.x - near.end.x, 80.0)
					)
		layout["walks"] = walks
		var furniture := StreetFurniture.new()
		furniture.layout = layout
		furniture.seed_value = seed_value
		add_child_autofree(furniture)
		furniture.build()
		var counts: Dictionary = {}
		var by_side: Dictionary = {}
		for piece: Node in furniture.get_children():
			var spot: Vector3 = (piece as Node3D).position
			counts[piece.name.rstrip("0123456789")] = (
				int(counts.get(piece.name.rstrip("0123456789"), 0)) + 1
			)
			for walk: Rect2 in walks:
				assert_false(walk.has_point(Vector2(spot.x, spot.z)), "%s on a walk" % piece.name)
			var side: String = "%.0f" % spot.x
			if not by_side.has(side):
				by_side[side] = []
			(by_side[side] as Array).append(spot.z)
		for side: String in by_side:
			var spots: Array = by_side[side]
			spots.sort()
			for index: int in range(1, spots.size()):
				assert_gt(
					float(spots[index]) - float(spots[index - 1]), 40.0, "crowded at x %s" % side
				)
		assert_eq(int(counts.get("Mailbox", 0)), walks.size(), "a mailbox a house")
		assert_eq(int(counts.get("Bin", 0)), walks.size(), "a bin a house")
		for kind: String in ["Streetlight", "Hydrant", "Bench", "VergeTree"]:
			assert_gt(int(counts.get(kind, 0)), 0, kind)
