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


func test_a_tree_by_the_house_moves_off_until_its_canopy_clears_the_eaves() -> void:
	var garden := GardenBuilder.new()
	autofree(garden)
	garden._s = 80.0
	garden.region = Rect2(-96.0, -256.0, 512.0, 512.0)
	var reach: float = (GardenBuilder.CANOPY_SPREAD + GardenBuilder.CANOPY_RADIUS_MAX) * garden._s
	var house: HouseBuilder = autofree(HouseBuilder.new())
	# The house stands past the yard's low x edge; its eaves reach back over the yard.
	var eaves: float = garden.region.position.x + house.roof_overhang * garden._s
	var spot := Vector3(0.0, 0.0, -440.0)
	assert_eq(garden._clear_of_house(spot), spot, "no house beside the yard: where it was")
	garden.house_wall = 2
	var moved: Vector3 = garden._clear_of_house(spot)
	assert_gt(moved.x - reach, eaves, "the widest canopy stops short of the eaves")
	assert_eq(moved.z, spot.z, "moved only away from the house")
	var far := Vector3(600.0, 0.0, 280.0)
	assert_eq(garden._clear_of_house(far), far, "a tree well clear stays")


func test_the_beds_keep_a_path_on_two_sides_and_a_foot_on_the_others() -> void:
	# The yard inside the fence on every garden map: 6.4 m of dirt, the fence half a metre in.
	var yard_half: float = 3.2 - GardenBuilder.FENCE_INSET
	var rects: Array[Rect2] = []
	for bed: Dictionary in GardenBuilder.BEDS:
		rects.append(GardenBuilder.bed_rect(bed))
	for index: int in rects.size():
		var rect: Rect2 = rects[index]
		var label: String = "bed %d" % (index + 1)
		assert_true(
			Rect2(-yard_half, -yard_half, yard_half * 2.0, yard_half * 2.0).encloses(rect),
			label + " inside the fence"
		)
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
			assert_gt(
				Vector2(maxf(gap.x, 0.0), maxf(gap.y, 0.0)).length(),
				GardenBuilder.BED_GAP,
				"%s and bed %d a foot apart" % [label, other_index + 1]
			)
			var side: int = -1
			var distance: float = 0.0
			if gap.y < GardenBuilder.BED_AISLE and gap.x >= 0.0:
				side = 0 if other.end.x <= rect.position.x else 1
				distance = gap.x
			elif gap.x < GardenBuilder.BED_AISLE and gap.y >= 0.0:
				side = 2 if other.end.y <= rect.position.y else 3
				distance = gap.y
			if side >= 0:
				clear[side] = minf(clear[side], distance)
		var paths: int = 0
		for distance: float in clear:
			if distance >= GardenBuilder.BED_AISLE:
				paths += 1
		assert_gte(paths, 2, label + " has a 3 ft path on two sides")


func test_the_zones_carry_every_part_of_their_look() -> void:
	for look: Dictionary in [CrawlspaceBuilder.ZONE_LOOK, HouseBuilder.ZONE_LOOK]:
		for key: String in LOOK_KEYS:
			assert_true(look.has(key), key)
		assert_lt(float(look["sun"]), 1.0, "a roof over it dims the sun")
