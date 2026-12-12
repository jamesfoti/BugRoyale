extends GutTest
## The backyard, Burrow's one world: Burrow plays it and the match modes the separate maps (full
## size and the smaller cuts); a map with several ceilings answers for the one over a point; the
## subfloor leaves the rotted gap by the back wall and covers the rest; the lighting zones carry
## every part of their look.

const LOOK_KEYS: Array[String] = [
	"ambient", "sun", "ambient_color", "fog_color", "fog_begin", "fog_end", "fog_density"
]


func test_burrow_plays_the_backyard_and_the_match_modes_the_separate_maps() -> void:
	assert_eq(ModeCatalog.maps_for("burrow", ""), ["backyard"])
	for mode_id: String in ["hold_out", "slayer"]:
		assert_false(ModeCatalog.mode(mode_id)["maps"].has("backyard"), mode_id)
	for map_id: String in ModeCatalog.MAPS:
		assert_true(ResourceLoader.exists(ModeCatalog.map_scene(map_id)), map_id)
	assert_true(
		ModeCatalog.maps_for("slayer", "skirmish").has("garden_small"), "small maps for 4v4"
	)
	assert_false(ModeCatalog.maps_for("slayer", "colony").has("garden_small"), "but not for 12v12")


func test_the_ceiling_over_a_point_is_the_lowest_covering_it() -> void:
	var info := MapInfo.new()
	assert_eq(info.ceiling_at(Vector3.ZERO), INF, "open sky with none")
	info._ceilings = [[Rect2(-100.0, -50.0, 80.0, 100.0), 55.0], [Rect2(), 250.0]]
	info.ceiling_y = 250.0
	assert_eq(info.ceiling_at(Vector3(-60.0, 0.0, 0.0)), 55.0, "under the house: the joists")
	assert_eq(info.ceiling_at(Vector3(40.0, 0.0, 0.0)), 250.0, "in the yard: the sky")


func test_the_subfloor_leaves_the_rotted_gap_by_the_back_wall_and_covers_the_rest() -> void:
	var crawlspace := CrawlspaceBuilder.new()
	autofree(crawlspace)
	crawlspace.open_wall = 3
	crawlspace._s = 80.0
	crawlspace._center = Vector3(-200.0, 0.0, 0.0)
	crawlspace._half = Vector3(160.0, 50.0, 256.0)
	crawlspace._wall = 16.0
	crawlspace._vent_spacing = 1.8
	var extents := Vector3(320.0, 100.0, 512.0)
	assert_eq(crawlspace._floor_pieces(extents).size(), 1, "whole without a gap")
	crawlspace._gap = crawlspace._pick_floor_gap()
	var gap: Rect2 = crawlspace._gap
	assert_almost_eq(gap.position.x, -360.0 + 16.0, 0.01, "against the back wall's inner face")
	assert_gt(minf(gap.size.x, gap.size.y), 2.0, "wide enough for a bug")
	var pieces: Array[Rect2] = crawlspace._floor_pieces(extents)
	var area: float = 0.0
	for piece: Rect2 in pieces:
		area += piece.get_area()
		assert_false(piece.has_point(gap.get_center()), "nothing over the gap")
	assert_almost_eq(area, extents.x * extents.z - gap.get_area(), 0.01, "the rest is floor")


func test_the_gap_comes_up_between_the_vents_nearest_the_spot_asked_for_within_its_span() -> void:
	var crawlspace := CrawlspaceBuilder.new()
	autofree(crawlspace)
	crawlspace.open_wall = 3
	crawlspace._s = 80.0
	crawlspace._center = Vector3(-200.0, 0.0, 0.0)
	crawlspace._half = Vector3(300.0, 50.0, 500.0)
	crawlspace._wall = 12.0
	crawlspace._vent_spacing = 2.0
	var first: Rect2 = crawlspace._pick_floor_gap()
	crawlspace.floor_gap_near = 210.0
	var near: Rect2 = crawlspace._pick_floor_gap()
	assert_lt(absf(near.get_center().y - 210.0), 80.0, "within half a vent spacing of the spot")
	assert_ne(near.get_center().y, first.get_center().y)
	# The vents' midpoints fall 160 m apart; a span ending just short of the nearest keeps it out.
	crawlspace.floor_gap_span = Vector2(-500.0, near.get_center().y - 20.0)
	var kept: Rect2 = crawlspace._pick_floor_gap()
	assert_lte(kept.end.y, crawlspace.floor_gap_span.y, "whole within the span")
	assert_almost_eq(kept.get_center().y, near.get_center().y - 160.0, 0.01, "the next one down")


func test_no_vent_crowds_the_crawlspace_hatch() -> void:
	var scale_value: float = 80.0
	var hatch: float = CrawlspaceBuilder.HATCH_WIDTH * scale_value
	var vent: float = 0.4 * scale_value
	var clear: float = CrawlspaceBuilder.HATCH_CLEAR * scale_value
	var length: float = 300.0
	while length < 1300.0:
		var spacing: float = 1.4 * scale_value
		while spacing <= 2.4 * scale_value:
			var with_hatch: PackedFloat32Array = CrawlspaceBuilder.vent_spots(
				length, spacing, vent, hatch, scale_value
			)
			var without: PackedFloat32Array = CrawlspaceBuilder.vent_spots(
				length, spacing, vent, 0.0, scale_value
			)
			assert_gt(without.size(), 0, "a wall without the hatch always has a vent")
			for along: float in with_hatch:
				var masonry: float = absf(along) - (hatch + vent) * 0.5
				assert_gte(masonry, clear - 0.001, "%.0f m wall: a vent beside the hatch" % length)
				assert_true(without.has(along), "the rest keep their places")
			spacing += 0.25 * scale_value
		length += 37.0


func test_no_tree_reaches_the_house() -> void:
	var garden := GardenBuilder.new()
	autofree(garden)
	garden._s = 80.0
	garden.region = Rect2(-96.0, -256.0, 512.0, 512.0)
	garden._center = Vector3(160.0, 0.0, 0.0)
	garden._half = Vector3(256.0, 50.0, 256.0)
	garden.house_wall = 2
	var reach: float = (GardenBuilder.CANOPY_SPREAD + GardenBuilder.CANOPY_RADIUS_MAX) * garden._s
	var house: HouseBuilder = autofree(HouseBuilder.new())
	# The house stands past the yard's low x edge; its eaves reach back over the yard.
	var eaves: float = garden.region.position.x + house.roof_overhang * garden._s
	assert_true(garden._too_near_house(Vector3(0.0, 0.0, -440.0)), "the tree that grew in")
	assert_true(
		garden._too_near_house(Vector3(eaves + reach - 1.0, 0.0, 0.0)), "a canopy over the eaves"
	)
	var clear_x: float = (
		garden.region.position.x + reach + GardenBuilder.HOUSE_CLEARANCE * garden._s + 1.0
	)
	assert_gt(clear_x - reach, eaves, "the clearance reaches past the eaves")
	assert_false(garden._too_near_house(Vector3(clear_x, 0.0, 0.0)), "just clear")
	# The house is only as long as the yard: past its end, behind its line, there is room.
	var past_the_end := Vector3(
		garden.region.position.x - 100.0,
		0.0,
		256.0 + reach + GardenBuilder.HOUSE_CLEARANCE * garden._s + 1.0
	)
	assert_false(garden._too_near_house(past_the_end), "beside the house, clear of its end")
	garden.house_wall = 0
	assert_false(garden._too_near_house(Vector3(0.0, 0.0, 440.0)), "the house on the other side")


func test_round_a_house_the_garden_keeps_off_it_and_a_game_may_start_on_any_side() -> void:
	var garden := GardenBuilder.new()
	autofree(garden)
	garden._s = 80.0
	garden.structure_scale = 80.0
	garden.house_wall = 2
	garden.region = Rect2(-700.0, -600.0, 1400.0, 1200.0)
	garden._center = Vector3(0.0, 0.0, 0.0)
	garden._half = Vector3(700.0, 50.0, 600.0)
	garden.house_footprint = Rect2(-450.0, -400.0, 640.0, 800.0)
	var house_in_metres := Rect2(-450.0 / 80.0, -400.0 / 80.0, 8.0, 10.0)
	assert_false(garden._bed_fits(Rect2(-1.0, -1.0, 2.0, 1.0)), "no bed in the house")
	var at_the_wall := Rect2(house_in_metres.end.x + 0.2, 0.0, 1.0, 2.0)
	assert_false(garden._bed_fits(at_the_wall), "nor against its wall: a path round it")
	assert_gt(garden._bed_count_scale(), 1.0, "more beds on a lot than in a yard")
	# The beds' yard is inside the fence on every side, the house's side of the lot too.
	var fence: AABB = garden._fence_box()
	var yard: Rect2 = garden._bed_yard()
	var fence_rect := Rect2(
		(fence.position.x - garden._center.x) / garden._s,
		(fence.position.z - garden._center.z) / garden._s,
		fence.size.x / garden._s,
		fence.size.z / garden._s
	)
	assert_true(fence_rect.encloses(yard), "no bed across the fence")
	assert_lte(garden._bed_count_scale(), GardenBuilder.BED_COUNT_SCALE_MAX)
	var lawn_only: int = garden._tuft_count()
	garden.house_footprint = Rect2()
	assert_gt(garden._tuft_count(), lawn_only, "no grass counted for the ground under the house")
	garden.house_footprint = Rect2(-450.0, -400.0, 640.0, 800.0)
	var reach: float = (
		(
			GardenBuilder.CANOPY_SPREAD
			+ GardenBuilder.CANOPY_RADIUS_MAX
			+ GardenBuilder.HOUSE_CLEARANCE
		)
		* garden._s
	)
	assert_true(garden._too_near_house(Vector3(-130.0, 0.0, 400.0 + reach - 1.0)), "by its end")
	assert_false(garden._too_near_house(Vector3(-130.0, 0.0, 400.0 + reach + 1.0)), "clear")
	assert_false(garden._too_near_house(Vector3(190.0 + reach + 1.0, 0.0, 0.0)), "clear in front")


func test_the_beds_are_laid_out_fresh_each_game_and_always_spaced_like_a_garden() -> void:
	# The yard inside the fence on every garden map: 6.4 m of dirt, the fence half a metre in.
	var yard_half: float = 3.2 - GardenBuilder.FENCE_INSET - GardenBuilder.BED_FENCE_MARGIN
	var yard := Rect2(-yard_half, -yard_half, yard_half * 2.0, yard_half * 2.0)
	var layouts: Dictionary = {}
	var fewest: int = 100
	for seed_value: int in 60:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var beds: Array[Dictionary] = GardenBuilder.lay_out_beds(rng, yard)
		fewest = mini(fewest, beds.size())
		assert_eq(_spacing_problems(beds, yard), [] as Array[String], "seed %d" % seed_value)
		var crops: Dictionary = {}
		for bed: Dictionary in beds:
			crops[bed["plants"]] = true
		for staple: int in GardenBuilder.BED_STAPLES:
			assert_true(
				crops.has(GardenBuilder.BED_CROPS[staple]["plants"]),
				"seed %d grows crop %d" % [seed_value, staple]
			)
		var centers: Array = beds.map(func(bed: Dictionary) -> Vector2: return bed["center"])
		layouts[str(centers)] = true
		var again := RandomNumberGenerator.new()
		again.seed = seed_value
		var rebuilt: Array = GardenBuilder.lay_out_beds(again, yard).map(
			func(bed: Dictionary) -> Vector2: return bed["center"]
		)
		assert_eq(rebuilt, centers, "seed %d rebuilds the same garden" % seed_value)
	assert_eq(layouts.size(), 60, "every seed its own garden")
	assert_gte(fewest, GardenBuilder.BED_STAPLES, "room for the staples every time")


## What breaks the gardener's spacing in a layout: a bed outside the yard, two beds under a
## foot apart, or a bed without a 3 ft path (no bed within it) on two of its sides. A bed off
## to one side diagonally, within a path both ways, stands in front of the side it is further
## out from.
func _spacing_problems(beds: Array[Dictionary], yard: Rect2) -> Array[String]:
	var problems: Array[String] = []
	var rects: Array[Rect2] = []
	for bed: Dictionary in beds:
		rects.append(GardenBuilder.bed_rect(bed))
	for index: int in rects.size():
		var rect: Rect2 = rects[index]
		if not yard.encloses(rect):
			problems.append("bed %d outside the yard" % index)
		# How far each side (-x, +x, -z, +z) is from the nearest bed in front of it.
		var clear: Array[float] = [INF, INF, INF, INF]
		for other_index: int in rects.size():
			if other_index == index:
				continue
			var other: Rect2 = rects[other_index]
			var gap := Vector2(
				maxf(other.position.x - rect.end.x, rect.position.x - other.end.x),
				maxf(other.position.y - rect.end.y, rect.position.y - other.end.y)
			)
			var apart: float = Vector2(maxf(gap.x, 0.0), maxf(gap.y, 0.0)).length()
			if apart < GardenBuilder.BED_GAP:
				problems.append("beds %d and %d %.2f m apart" % [index, other_index, apart])
			if gap.x >= gap.y:
				var side: int = 0 if other.end.x <= rect.position.x else 1
				if gap.y < GardenBuilder.BED_AISLE:
					clear[side] = minf(clear[side], gap.x)
			else:
				var side: int = 2 if other.end.y <= rect.position.y else 3
				if gap.x < GardenBuilder.BED_AISLE:
					clear[side] = minf(clear[side], gap.y)
		var paths: int = 0
		for distance: float in clear:
			if distance >= GardenBuilder.BED_AISLE:
				paths += 1
		if paths < 2:
			problems.append("bed %d has paths on %d sides" % [index, paths])
	return problems


func test_the_zones_carry_every_part_of_their_look() -> void:
	for look: Dictionary in [CrawlspaceBuilder.ZONE_LOOK, HouseBuilder.ZONE_LOOK]:
		for key: String in LOOK_KEYS:
			assert_true(look.has(key), key)
		assert_lt(float(look["sun"]), 1.0, "a roof over it dims the sun")


func test_a_dig_clears_only_the_plants_it_left_hanging_within_its_reach() -> void:
	var world := OpenTerrain.new()
	world.rebuild_on_ready = false
	add_child_autofree(world)
	var garden := GardenBuilder.new()
	add_child_autofree(garden)
	garden.set("_terrain", world)
	var spot := Vector3(20.0, 0.0, -30.0)
	var ground: float = world.get_surface_height_at(spot)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = BoxMesh.new()
	# Hanging over air in reach, standing on the ground in reach, hanging over air out of reach
	# (and in another cell).
	var transforms: Array = [
		Transform3D(Basis(), Vector3(spot.x + 1.0, ground + 30.0, spot.z)),
		Transform3D(Basis(), Vector3(spot.x - 1.0, ground, spot.z)),
		Transform3D(Basis(), Vector3(spot.x + 40.0, ground + 30.0, spot.z)),
	]
	multimesh.instance_count = transforms.size()
	for index: int in transforms.size():
		multimesh.set_instance_transform(index, transforms[index])
	garden.set("_drawn_plants", [[multimesh, transforms, &"grass"]])
	garden.call("_file_plant_cells")
	garden.call("_on_brush_applied", Vector3(spot.x, ground + 30.0, spot.z), 2.0)
	assert_eq((transforms[0] as Transform3D).basis.x, Vector3.ZERO, "hanging in reach: cleared")
	assert_ne((transforms[1] as Transform3D).basis.x, Vector3.ZERO, "on the ground: kept")
	assert_ne((transforms[2] as Transform3D).basis.x, Vector3.ZERO, "out of reach: kept")


func test_the_house_stands_in_the_middle_with_the_same_yard_on_every_side() -> void:
	var chunk: float = 16.0
	var middle := Vector2(24.0, -40.0)
	for size: Vector2 in [Vector2(560.0, 600.0), Vector2(640.0, 1160.0), Vector2(613.0, 877.0)]:
		for yard: float in [HouseBuilder.YARD_MIN * 80.0, HouseBuilder.YARD_MAX * 80.0]:
			var lot: Dictionary = HouseBuilder.lay_out_lot(size, yard, chunk, middle)
			var house: Rect2 = lot["house"]
			var map_size := Vector2(lot["chunks"]) * chunk
			var map := Rect2(middle - map_size * 0.5, map_size)
			assert_almost_eq(house.get_center(), middle, Vector2.ONE * 0.001, "in the middle")
			var sides: Array[float] = [
				house.position.x - map.position.x,
				map.end.x - house.end.x,
				house.position.y - map.position.y,
				map.end.y - house.end.y,
			]
			assert_almost_eq(sides[0], sides[1], 0.001, "front and back match")
			assert_almost_eq(sides[2], sides[3], 0.001, "the two ends match")
			assert_lt(absf(sides[0] - sides[2]), chunk * 0.5 + 0.001, "across: within half a chunk")
			for side: float in sides:
				assert_gte(side, yard - 0.001, "at least the yard")
