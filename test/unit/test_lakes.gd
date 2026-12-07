extends GutTest
## The lakes on the ground (LakeMap): a bowl in a wet climate holds one lake just under its rim,
## half full at half the amount, and none in a dry climate or with the amount at nothing; a
## chunk's seed (LiquidSeed.from_field) fills the open cells under the lake's level over the bowl's
## floor and leaves the cells over it dry.

const HALF := Vector3(64.0, 32.0, 64.0)
const AMPLITUDE: float = 10.0
const GRID_ORIGIN := Vector3(-64.0, -32.0, -64.0)
const STEP: float = 2.0
const CELLS: int = 8
## LakeMap.RIM_MARGIN.
const RIM_MARGIN: float = 0.3


## A round bowl: its floor 10 m under the middle, rising to 10 m over it at the map's sides.
func _bowl(wetness_shift: float) -> WorldDensity:
	var image := Image.create(65, 65, false, Image.FORMAT_RGB8)
	for z: int in 65:
		for x: int in 65:
			var distance: float = Vector2(x - 32, z - 32).length() / 32.0
			var value: float = clampf(distance * 0.5 + 0.0, 0.0, 1.0)
			image.set_pixel(x, z, Color(value, value, value))
	var density: WorldDensity = DensitySampler.create_open_terrain_world_density(
		1, 0.01, AMPLITUDE, 1, 2.0, 0.5, Vector3.ZERO, HALF, 0.5, false, image, 0.0, true
	)
	density.set_climate_shift(0.0, wetness_shift)
	return density


func test_a_bowl_in_a_wet_climate_holds_a_lake_just_under_its_rim() -> void:
	var lakes: LakeMap = LakeMap.build(_bowl(1.0), 1.0)
	assert_eq(lakes.get_lake_count(), 1, "one lake")
	var level: float = lakes.level_at(0.0, 0.0)
	assert_between(level, -1.0, -RIM_MARGIN + 0.01, "just under the rim (the sides near 0 m)")
	assert_eq(lakes.level_at(63.0, 63.0), -INF, "none up in the corner")
	assert_gt(lakes.get_area(), 2000.0, "a wide lake")


## The lake's grid is coarser than the voxels: a column between its points, lower than the water
## a metre off, still gets the lake (it stood dry under a wall of still water at a lake's edge).
func test_no_column_stands_dry_under_the_water_beside_it() -> void:
	# A round pit with sheer sides in flat ground (as a mesa's terraces cut it): the grid's
	# points on the flat are the rim, not the hollow, though columns down the cliff under them
	# are under the water.
	# 97 pixels over the map, so its cliff falls inside the lake grid's 2 m cells, not on their
	# edges.
	var image := Image.create(97, 97, false, Image.FORMAT_RGB8)
	for z: int in 97:
		for x: int in 97:
			var value: float = 0.0 if Vector2(x - 48, z - 48).length() < 28.9 else 1.0
			image.set_pixel(x, z, Color(value, value, value))
	var density: WorldDensity = DensitySampler.create_open_terrain_world_density(
		1, 0.01, AMPLITUDE, 1, 2.0, 0.5, Vector3.ZERO, HALF, 0.5, false, image, 0.0, true
	)
	density.set_climate_shift(0.0, 1.0)
	var lakes: LakeMap = LakeMap.build(density, 1.0)
	assert_eq(lakes.get_lake_count(), 1, "the pit holds a lake")
	var dry: Array = []
	for step_z: int in range(-126, 127, 6):
		for step_x: int in range(-126, 127):
			var x: float = step_x * 0.5
			var z: float = step_z * 0.5
			var ground: float = density.sample_open_terrain_height(x, z)
			if lakes.level_at(x, z) > ground:
				continue
			for offset: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				var beside: float = lakes.level_at(x + offset.x, z + offset.y)
				if beside > ground + 0.05:
					dry.append(Vector3(x, ground, z))
					break
	assert_eq(dry.size(), 0, "dry columns under the water beside them: %s" % [dry.slice(0, 5)])


## The caves keep out of the top few metres under and beside the map's own water (WaterSeal):
## still water stood as a wall beside a cave's mouth opened by a river. Caves made to open at the
## surface nearly everywhere find air under the lake without the seal and none with it, and still
## open away from the water.
func test_caves_keep_out_of_the_ground_under_and_beside_the_water() -> void:
	var density: WorldDensity = _bowl(1.0)
	density.lakes = LakeMap.build(density, 1.0)
	var caves: CaveCarver = CaveCarver.from_seed(7, -30.0)
	caves.sinkhole_threshold = -2.0
	caves.zone_share = 1.0
	density.caves = caves
	var under_water: Array = []
	var away: Array = []
	for step_z: int in range(-12, 13):
		for step_x: int in range(-12, 13):
			var x: float = step_x * 2.5
			var z: float = step_z * 2.5
			if density.lakes.level_at(x, z) > -INF:
				under_water.append(Vector2(x, z))
			var far := Vector2(x * 0.25 + 52.0, z * 0.25 + 52.0)
			if density.lakes.level_at(far.x, far.y) == -INF:
				away.append(far)
	assert_gt(_shallow_air(density, under_water), 0, "the caves would open under the lake")
	density.water_seal = WaterSeal.build(density)
	assert_gt(density.water_seal.get_sealed_cells(), 0, "the lake is sealed")
	assert_eq(_shallow_air(density, under_water), 0, "no cave in the top metres under the lake")
	assert_gt(_shallow_air(density, away), 0, "caves still open away from the water")
	assert_true(density.water_seal.sealed_at(0.0, 0.0), "the lake's middle is sealed")
	assert_false(density.water_seal.sealed_at(60.0, 60.0), "the dry corner is not")


## How many points in the top 3.5 m under these columns are air.
func _shallow_air(density: WorldDensity, columns: Array) -> int:
	var air: int = 0
	for column: Vector2 in columns:
		var surface: float = density.sample_open_terrain_height(column.x, column.y)
		for step: int in range(1, 8):
			if density.evaluate(Vector3(column.x, surface - step * 0.5, column.y)) > 0.0:
				air += 1
	return air


func test_half_the_amount_fills_half_way_and_none_or_a_dry_climate_none() -> void:
	var half: LakeMap = LakeMap.build(_bowl(1.0), 0.5)
	assert_almost_eq(half.level_at(0.0, 0.0), -5.0, 1.0, "half way up from the floor")
	assert_eq(LakeMap.build(_bowl(1.0), 0.0).get_lake_count(), 0, "no lakes at nothing")
	assert_eq(LakeMap.build(_bowl(-1.0), 1.0).get_lake_count(), 0, "none in a dry climate")


func test_a_seed_fills_the_open_cells_under_the_lake() -> void:
	var density: WorldDensity = _bowl(1.0)
	density.lakes = LakeMap.build(density, 1.0)
	var level: float = density.lakes.level_at(0.0, 0.0)
	# The chunk over the bowl's middle, from 10 m under the middle up to 4 m over it.
	var chunk := Vector3i(4, 1, 4)
	var offset: Vector3i = chunk * CELLS
	var field: SignedDensityField = DensitySampler.build_chunk_field(
		density, Vector3i.ONE * (CELLS + 1), GRID_ORIGIN, offset, STEP
	)
	var seed: LiquidSeed = LiquidSeed.from_field(
		field, density, chunk, CELLS, GRID_ORIGIN, STEP, 0.0
	)
	assert_false(seed.is_dry(), "the chunk holds lake water")
	for y: int in CELLS:
		var cell_bottom: float = GRID_ORIGIN.y + (offset.y + y) * STEP - STEP * 0.5
		var mass: float = seed.get_mass_at(Vector3i(0, y, 0))
		if seed.is_solid_at(Vector3i(0, y, 0)):
			assert_eq(mass, 0.0, "no water in the ground at %d" % y)
		elif cell_bottom + STEP <= level:
			assert_almost_eq(mass, 1.0, 0.001, "full under the level at %d" % y)
		elif cell_bottom >= level:
			assert_eq(mass, 0.0, "dry over the level at %d" % y)
		else:
			assert_almost_eq(mass, (level - cell_bottom) / STEP, 0.01, "the surface cell part full")
