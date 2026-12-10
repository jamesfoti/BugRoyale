extends GutTest
## The street of lots (NeighborhoodPlanner.lay_out): three or four lots side by side along the
## street, inside the map and never overlapping; each house inside its lot with its front on the
## same line, its steps inside the lot, and the backyard behind it inside the lot; the verge,
## sidewalks and road across the map in that order, clear of the lots; one home; and the same
## seed, the same street.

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
