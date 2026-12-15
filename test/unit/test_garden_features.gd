extends GutTest
## What a backyard has besides its beds (GardenFeatures), laid out from the seed: each game its
## own, the same seed the same yard; everything inside the yard, off the house, apart from
## each other; the shed in a corner with its door looking in, the patio and the barrel against
## the house, a path long enough to be one; and the beds' styles (a garden's
## walls, the heights they come in, round beds always galvanised). GardenExtras' kinds: an arch
## over the path, a vegetable patch's gate, still water in a pond and a paddling pool, a porch
## bed cut at the house's wall, a hose that ends at a bed, vines facing out of their wall.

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
	for seed_value: int in 80:
		var laid: Array[Dictionary] = _lay_out(seed_value)
		var rects: Array[Rect2] = []
		var statues: Array[bool] = []
		for feature: Dictionary in laid:
			kinds[int(feature["kind"])] = true
			if feature.has("pieces"):
				continue
			rects.append(feature["rect"])
			statues.append(int(feature["kind"]) == GardenFeatures.Kind.STATUE)
		for rect: Rect2 in GardenFeatures.footprints(laid):
			assert_true(YARD.encloses(rect), "seed %d: in the yard" % seed_value)
			assert_false(rect.intersects(HOUSE), "seed %d: off the house" % seed_value)
		for index: int in rects.size():
			for other: int in range(index + 1, rects.size()):
				# A statue may stand close by what it stands beside.
				var gap: float = 0.07 if statues[index] or statues[other] else GardenFeatures.GAP
				assert_false(
					rects[index].grow(gap * 0.99).intersects(rects[other]),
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
			# Vines without a trellis and a corner gone wild with no junk are only plants.
			var kind: int = feature["kind"]
			if kind != GardenFeatures.Kind.VINES and kind != GardenFeatures.Kind.WILD_CORNER:
				assert_gt(solids.size(), 0, GardenFeatures.kind_name(kind))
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


func test_an_arch_spans_the_path() -> void:
	var over_paths: int = 0
	for seed_value: int in 80:
		var laid: Array[Dictionary] = _lay_out(seed_value)
		for feature: Dictionary in laid:
			if int(feature["kind"]) != GardenFeatures.Kind.ARCH:
				continue
			var width: float = feature["width"]
			assert_gt(width, GardenFeatures.PATH_WIDTH[GardenFeatures.Paving.GRAVEL], "wide enough")
			for path: Dictionary in laid:
				if int(path["kind"]) != GardenFeatures.Kind.PATH:
					continue
				for piece: Dictionary in path["pieces"]:
					if (piece["at"] as Vector2).distance_to(feature["at"]) < 0.01:
						over_paths += 1
	assert_gt(over_paths, 0, "some arch stands over a path")


func test_a_veg_patch_leaves_its_gate_open() -> void:
	var patch: Dictionary = {
		"kind": GardenFeatures.Kind.VEG_PATCH,
		"rect": Rect2(0.0, 0.0, 3.0, 2.0),
		"facing": Vector2(0.0, 1.0),
		"rows": [GardenExtras.VegCrop.TOMATO, GardenExtras.VegCrop.LETTUCE],
		"post_height": 1.0,
		"color": Color.BROWN,
	}
	var fenced: float = 0.0
	for bay: Dictionary in GardenExtras.veg_bays(patch):
		var length: float = (bay["from"] as Vector2).distance_to(bay["to"])
		assert_lte(length, GardenExtras.VEG_POST_SPACING + 0.001, "a bay post to post")
		fenced += length
	assert_almost_eq(fenced, 10.0 - GardenExtras.VEG_GATE, 0.001, "all round but the gate")
	assert_gt(GardenExtras.veg_cages(patch).size(), 2, "cages along the tomato row")


func test_ponds_and_pools_hold_still_water() -> void:
	var ground := func(_point: Vector3) -> float: return 0.0
	var found: Dictionary = {}
	for seed_value: int in 120:
		for feature: Dictionary in _lay_out(seed_value):
			var kind: int = feature["kind"]
			if kind != GardenFeatures.Kind.POND and kind != GardenFeatures.Kind.PADDLING_POOL:
				continue
			var waters: int = 0
			var wall_top: float = -INF
			var water_top: float = -INF
			for solid: Dictionary in GardenFeatures.solids(
				feature, Vector3.ZERO, 80.0, ground, 2.0
			):
				if bool(solid.get("water", false)):
					waters += 1
					water_top = GardenBuilder._solid_top(solid)
					var inside: float = float(feature["radius"]) * 80.0
					assert_lt(float(solid["radius"]), inside, "inside its wall")
				else:
					wall_top = maxf(wall_top, GardenBuilder._solid_top(solid))
			assert_eq(waters, 1, GardenFeatures.kind_name(kind))
			assert_lt(water_top, wall_top, "under the rim")
			found[kind] = true
	assert_eq(found.size(), 2, "a pond and a pool turn up")


func test_a_porch_bed_is_cut_at_the_house() -> void:
	var seen: int = 0
	var ground := func(_point: Vector3) -> float: return 0.0
	for seed_value: int in 80:
		for feature: Dictionary in _lay_out(seed_value):
			if int(feature["kind"]) != GardenFeatures.Kind.PORCH_BED:
				continue
			seen += 1
			var solids: Array[Dictionary] = GardenFeatures.solids(
				feature, Vector3.ZERO, 80.0, ground, 2.0
			)
			var planes: Array = solids[0]["planes"]
			var inside := Vector3(HOUSE.get_center().x, 0.0, HOUSE.get_center().y) * 80.0
			assert_gt((planes[0] as Plane).distance_to(inside), 0.0, "cut on the house's side")
			assert_true((feature["rect"] as Rect2).grow(0.05).intersects(HOUSE), "against it")
	assert_gt(seen, 0, "a porch bed turns up")


func test_a_hose_runs_to_a_bed() -> void:
	var seen: int = 0
	for seed_value: int in 80:
		var beds: Array[Rect2] = []
		for feature: Dictionary in _lay_out(seed_value, beds):
			if int(feature["kind"]) != GardenFeatures.Kind.HOSE:
				continue
			seen += 1
			var pieces: Array = feature["pieces"]
			# The last piece is its coil; the one before, its end.
			var end: Vector2 = pieces[-2]["at"]
			var nearest: float = INF
			for bed: Rect2 in beds:
				var on_bed := Vector2(
					clampf(end.x, bed.position.x, bed.end.x),
					clampf(end.y, bed.position.y, bed.end.y)
				)
				nearest = minf(nearest, on_bed.distance_to(end))
			assert_lt(nearest, 0.3, "its end at a bed")
	assert_gt(seen, 0, "a hose turns up")


func test_vines_face_out_of_their_wall() -> void:
	var builder := GardenFeatures._Builder.new(
		Vector3.ZERO, 80.0, func(_point: Vector3) -> float: return 0.0, 2.0
	)
	var rng := RandomNumberGenerator.new()
	var leaves: Array[Dictionary] = GardenExtras.wall_vines(
		builder, Vector2(4.0, 0.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0), 1.5, 2.0, 0.0, rng
	)
	assert_gt(leaves.size(), 10)
	for leaf: Dictionary in leaves:
		assert_eq(leaf["normal"], Vector3(1.0, 0.0, 0.0))
		assert_lt((leaf["at"] as Vector3).x, 4.0 * 80.0, "rooted inside the wall")
		assert_lte((leaf["at"] as Vector3).y, 2.0 * 80.0)


## The garden's layout as GardenBuilder makes it: the first features, the beds clear of them,
## then the rest. beds: filled with the beds' footprints.
func _lay_out(seed_value: int, beds: Array[Rect2] = []) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var fits := func(rect: Rect2) -> bool:
		return YARD.encloses(rect) and not rect.intersects(HOUSE) and not rect.intersects(STEPS[0])
	var laid: Array[Dictionary] = GardenFeatures.lay_out(rng, YARD, HOUSE, STEPS, fits)
	var bed_fits := func(rect: Rect2) -> bool:
		return (
			not rect.intersects(HOUSE.grow(GardenBuilder.BED_HOUSE_CLEAR))
			and not GardenFeatures.crowds(laid, rect, GardenBuilder.BED_GAP)
		)
	var bed_rng := RandomNumberGenerator.new()
	bed_rng.seed = seed_value + 1
	for bed: Dictionary in GardenBuilder.lay_out_beds(bed_rng, YARD, bed_fits, 1.0):
		beds.append(GardenBuilder.bed_rect(bed))
	var taken: Array[Rect2] = GardenFeatures.footprints(laid)
	taken.append_array(beds)
	laid.append_array(GardenFeatures.lay_out_after(rng, YARD, HOUSE, fits, taken, laid, beds))
	return laid


func _describe(laid: Array[Dictionary]) -> String:
	var parts: PackedStringArray = []
	for feature: Dictionary in laid:
		parts.append("%d@%s" % [int(feature["kind"]), str(feature["rect"])])
	return ";".join(parts)
