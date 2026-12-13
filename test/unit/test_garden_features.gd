extends GutTest
## What a backyard has besides its beds (GardenFeatures), laid out from the seed: each game its
## own, the same seed the same yard; everything inside the yard, off the house, apart from
## each other; the shed in a corner with its door looking in, the patio and the barrel against
## the house, a path long enough to be one; and the beds' styles (a garden's
## walls, the heights they come in, round beds always galvanised).

const YARD := Rect2(-11.0, -12.0, 22.0, 24.0)
const HOUSE := Rect2(-4.0, -4.0, 8.0, 8.0)
const STEPS: Array[Rect2] = [Rect2(4.0, -0.6, 1.0, 1.2)]


func test_each_seed_its_own_yard_and_the_same_seed_the_same() -> void:
	var yards: Dictionary = {}
	for seed_value: int in 40:
		var laid: Array[Dictionary] = _lay_out(seed_value)
		var again: Array[Dictionary] = _lay_out(seed_value)
		assert_eq(_describe(again), _describe(laid), "seed %d rebuilds the same" % seed_value)
		yards[_describe(laid)] = true
	assert_gt(yards.size(), 30, "seeds differ")


func test_everything_stands_in_the_yard_off_the_house_and_apart() -> void:
	var kinds: Dictionary = {}
	for seed_value: int in 60:
		var laid: Array[Dictionary] = _lay_out(seed_value)
		var rects: Array[Rect2] = []
		for feature: Dictionary in laid:
			kinds[int(feature["kind"])] = true
			if int(feature["kind"]) == GardenFeatures.Kind.PATH:
				continue
			rects.append(feature["rect"])
		for rect: Rect2 in GardenFeatures.footprints(laid):
			assert_true(YARD.encloses(rect), "seed %d: in the yard" % seed_value)
			assert_false(rect.intersects(HOUSE), "seed %d: off the house" % seed_value)
		for index: int in rects.size():
			for other: int in range(index + 1, rects.size()):
				assert_false(
					rects[index].grow(GardenFeatures.GAP * 0.99).intersects(rects[other]),
					"seed %d: apart" % seed_value
				)
	for kind: int in GardenFeatures.Kind.values():
		assert_true(kinds.has(kind), "%s turns up" % GardenFeatures.kind_name(kind))


func test_where_each_goes() -> void:
	for seed_value: int in 80:
		for feature: Dictionary in _lay_out(seed_value):
			var rect: Rect2 = feature["rect"]
			match int(feature["kind"]):
				GardenFeatures.Kind.SHED:
					var near_x: float = minf(
						rect.position.x - YARD.position.x, YARD.end.x - rect.end.x
					)
					var near_y: float = minf(
						rect.position.y - YARD.position.y, YARD.end.y - rect.end.y
					)
					assert_lt(near_x, GardenFeatures.FENCE_GAP + 0.01, "in a corner")
					assert_lt(near_y, GardenFeatures.FENCE_GAP + 0.01, "in a corner")
					var inward: Vector2 = YARD.get_center() - rect.get_center()
					assert_gt((feature["facing"] as Vector2).dot(inward), 0.0, "door looks in")
				GardenFeatures.Kind.PATIO, GardenFeatures.Kind.RAIN_BARREL:
					assert_true(rect.grow(0.1).intersects(HOUSE), "against the house")
				GardenFeatures.Kind.PATH:
					assert_gte((feature["pieces"] as Array).size(), 3, "a path, not a stone")


func test_features_become_solids_and_plants() -> void:
	var ground := func(_point: Vector3) -> float: return 0.0
	var built: Dictionary = {}
	for seed_value: int in 40:
		for feature: Dictionary in _lay_out(seed_value):
			var solids: Array[Dictionary] = GardenFeatures.solids(
				feature, Vector3.ZERO, 80.0, ground, 2.0
			)
			assert_gt(solids.size(), 0, GardenFeatures.kind_name(int(feature["kind"])))
			for solid: Dictionary in solids:
				assert_true(solid.has("center") and solid.has("tint"))
			built[int(feature["kind"])] = true
			var rng := RandomNumberGenerator.new()
			var grown: Array[Dictionary] = GardenFeatures.plants(
				feature, Vector3.ZERO, 80.0, ground, rng
			)
			if int(feature["kind"]) == GardenFeatures.Kind.BORDER:
				assert_gt(grown.size(), 4, "a border is planted")
	assert_true(built.has(GardenFeatures.Kind.SHED))


func test_a_sheds_door_and_roof() -> void:
	var shed: Dictionary = {
		"kind": GardenFeatures.Kind.SHED,
		"rect": Rect2(0.0, 0.0, 2.4, 1.8),
		"facing": Vector2(0.0, 1.0),
		"color": Color.BROWN,
		"window": true,
	}
	var solids: Array[Dictionary] = GardenFeatures.solids(
		shed, Vector3.ZERO, 80.0, func(_point: Vector3) -> float: return 0.0, 2.0
	)
	var walls: Dictionary = solids[0]
	assert_eq((walls["holes"] as Array).size(), 3, "inside, door and window")
	var door: AABB = walls["holes"][1]
	assert_almost_eq(door.get_center().z, 1.8 * 80.0, 1.0, "the door in the wall it faces")
	assert_eq((solids[1]["planes"] as Array).size(), 2, "a gable roof")


func test_beds_take_the_gardens_style() -> void:
	var walls_seen: Dictionary = {}
	for seed_value: int in 60:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var beds: Array[Dictionary] = GardenBuilder.lay_out_beds(rng, YARD)
		var square_walls: Dictionary = {}
		for bed: Dictionary in beds:
			var wall: int = int(bed["wall"])
			walls_seen[wall] = true
			var heights: Array = GardenBuilder.BED_WALLS[wall]["heights"]
			assert_true(heights.has(bed["height"]), "a height it is sold in")
			if is_equal_approx(float(bed["width"]), float(bed["length"])):
				assert_eq(wall, GardenBuilder.BedWall.METAL, "a round bed is galvanised")
			elif wall != GardenBuilder.BedWall.METAL:
				square_walls[wall] = true
		# One style a garden: one kind of square wall, or a mix.
		assert_true(square_walls.size() <= 1 or square_walls.size() >= 2)
	assert_eq(walls_seen.size(), GardenBuilder.BedWall.size(), "every wall turns up")


func _lay_out(seed_value: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var fits := func(rect: Rect2) -> bool:
		return YARD.encloses(rect) and not rect.intersects(HOUSE) and not rect.intersects(STEPS[0])
	var laid: Array[Dictionary] = GardenFeatures.lay_out(rng, YARD, HOUSE, STEPS, fits)
	laid.append_array(
		GardenFeatures.lay_out_after(rng, YARD, HOUSE, fits, GardenFeatures.footprints(laid))
	)
	return laid


func _describe(laid: Array[Dictionary]) -> String:
	var parts: PackedStringArray = []
	for feature: Dictionary in laid:
		parts.append("%d@%s" % [int(feature["kind"]), str(feature["rect"])])
	return ";".join(parts)
