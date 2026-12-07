extends GutTest
## The ground's natural shapes. Rivers (RiverMap): a sloping valley in a wet climate drains into
## one river down its floor, carved into the ground and filled part way, none on a dry map or at
## nothing. Landforms (WorldDensity.roll_landform): a seed rolls the same one each time, a basin
## sinks the ground round its middle, ponds and mesas set their shapes. The worn surface: erosion
## changes the height noise and keeps it in range. The caves (CaveCarver): districts with solid
## rock between, tilted rock layers, canyons that add air under the tunnels, rooms only beside a
## passage, shafts that wander, and an underground mostly rock.

const SEED: int = 7
const HALF := Vector3(128.0, 64.0, 128.0)


## A valley along z, its floor falling toward the -z edge, its sides rising to the x edges, the
## whole `amplitude` metres high (a deeper map cuts deeper rivers); `diagonal` turns it to run
## corner to corner, across the river grid's lines.
func _valley(wetness_shift: float, amplitude: float = 10.0, diagonal: bool = false) -> WorldDensity:
	var image := Image.create(65, 65, false, Image.FORMAT_RGB8)
	for z: int in 65:
		for x: int in 65:
			var side: float = absf(x - 32) / 32.0
			var along: float = float(z) / 64.0
			if diagonal:
				side = absf(x - z) / 64.0
				along = float(x + z) / 128.0
			var value: float = clampf(0.2 + side * 0.6 + along * 0.15, 0.0, 1.0)
			image.set_pixel(x, z, Color(value, value, value))
	var density: WorldDensity = DensitySampler.create_open_terrain_world_density(
		1, 0.01, amplitude, 1, 2.0, 0.5, Vector3.ZERO, HALF, 0.5, false, image, 0.0, true
	)
	density.set_climate_shift(0.0, wetness_shift)
	return density


func _noise_ground() -> WorldDensity:
	return DensitySampler.create_open_terrain_world_density(
		SEED,
		0.01,
		6.0,
		4,
		2.0,
		0.5,
		Vector3.ZERO,
		Vector3(256.0, 64.0, 256.0),
		0.5,
		false,
		null,
		0.0,
		true
	)


func test_a_wet_valley_drains_into_a_river_down_its_floor() -> void:
	var density: WorldDensity = _valley(1.0)
	var rivers: RiverMap = RiverMap.build(density, 1.0)
	assert_gt(rivers.get_river_count(), 0, "a river")
	var cut_floor: int = 0
	for z: int in range(-110, 1, 10):
		var deepest: float = 0.0
		for x: int in range(-12, 13, 2):
			deepest = maxf(deepest, rivers.carve_at(x, z))
		if deepest > 0.5:
			cut_floor += 1
	assert_gt(cut_floor, 8, "carved down the lower valley, where the rain has gathered")
	assert_eq(rivers.carve_at(120.0, 0.0), 0.0, "and not up its side")
	# The deepest cut near the floor's middle (the channel meanders a few metres off it).
	var deepest_x: float = 0.0
	for x: int in range(-12, 13):
		if rivers.carve_at(x, -90.0) > rivers.carve_at(deepest_x, -90.0):
			deepest_x = x
	var water_depth: float = rivers.water_depth_at(deepest_x, -90.0)
	assert_gt(water_depth, 0.0, "water in the channel")
	var uncut: float = density.sample_open_terrain_height(deepest_x, -90.0)
	density.rivers = rivers
	var cut: float = density.sample_open_terrain_height(deepest_x, -90.0)
	assert_lt(cut, uncut - 0.5, "the ground is cut under the river")
	assert_lt(cut + water_depth, uncut, "the water lies in the channel, under its banks")
	# On 1 m voxels every channel, even in a valley as flat as the garden, is cut well over a
	# voxel deep and three wide and holds about a voxel of water, so its water sits in a ditch
	# the ground shows and runs unbroken down the valley (it stood in slabs on flat grass, and in
	# pieces where it was too thin to fill a cell or missed whole columns).
	var straight: RiverMap = RiverMap.build(_valley(1.0, 1.0), 1.0, 1.0)
	var broken: Array = _channel_breaks(
		straight, Vector2(0, -110), Vector2(0, 1), Vector2(1, 0), 80
	)
	assert_eq(
		broken.size(),
		0,
		"too small or broken at (step, cut, water, width): %s" % [broken.slice(0, 4)]
	)
	# And where the valley runs across the grid's lines, corner to corner.
	var slanted: RiverMap = RiverMap.build(_valley(1.0, 1.0, true), 1.0, 1.0)
	var along := Vector2(1, 1).normalized()
	var across := Vector2(1, -1).normalized()
	broken = _channel_breaks(slanted, Vector2(-80, -80), along, across, 70)
	assert_eq(broken.size(), 0, "slanted, too small or broken at: %s" % [broken.slice(0, 4)])
	assert_eq(RiverMap.build(_valley(-1.0), 1.0).get_river_count(), 0, "no rain, no rivers")
	assert_eq(RiverMap.build(_valley(1.0), 0.0).get_river_count(), 0, "none at nothing")


## Walks a metre at a time from `start` along a valley's floor and, at each step, across it 16 m
## either side: every step where the channel is under 1.5 voxels (1 m each) deep, its water under
## about a voxel (0.9 m) or under three columns wide, as (step, deepest cut, deepest water,
## columns wet).
func _channel_breaks(
	rivers: RiverMap, start: Vector2, along: Vector2, across: Vector2, steps: int
) -> Array:
	var broken: Array = []
	for step: int in steps:
		var middle: Vector2 = start + along * float(step)
		var widest: int = 0
		var deepest_water: float = 0.0
		var deepest_cut: float = 0.0
		for offset: int in range(-16, 17):
			var point: Vector2 = middle + across * float(offset)
			var water: float = rivers.water_depth_at(point.x, point.y)
			deepest_water = maxf(deepest_water, water)
			deepest_cut = maxf(deepest_cut, rivers.carve_at(point.x, point.y))
			if water > 0.0:
				widest += 1
		if deepest_cut < 1.5 or deepest_water < 0.9 or widest < 3:
			broken.append(Vector4(step, deepest_cut, deepest_water, widest))
	return broken


func test_a_seed_rolls_its_landform_and_a_basin_sinks_its_middle() -> void:
	var first: WorldDensity = _noise_ground()
	var second: WorldDensity = _noise_ground()
	first.roll_landform(SEED, -1)
	second.roll_landform(SEED, -1)
	assert_eq(first.landform, second.landform, "the same seed, the same landform")
	assert_between(first.landform, 0, WorldDensity.LANDFORM_COUNT - 1)
	var kinds: Dictionary = {}
	for value: int in 40:
		var ground: WorldDensity = _noise_ground()
		ground.roll_landform(value, -1)
		kinds[ground.landform] = true
	assert_eq(kinds.size(), WorldDensity.LANDFORM_COUNT, "every landform turns up over the seeds")

	var basin: WorldDensity = _noise_ground()
	var plain: WorldDensity = _noise_ground()
	basin.roll_landform(SEED, WorldDensity.LANDFORM_BASIN)
	var middle: Vector2 = basin.basin_center
	var drop: float = (
		plain.sample_open_terrain_height(middle.x, middle.y)
		- basin.sample_open_terrain_height(middle.x, middle.y)
	)
	assert_almost_eq(drop, basin.basin_depth, 0.01, "the middle sinks by the basin's depth")
	var far := Vector2(middle.x + basin.basin_radius + 10.0, middle.y)
	assert_almost_eq(
		basin.sample_open_terrain_height(far.x, far.y),
		plain.sample_open_terrain_height(far.x, far.y),
		0.01,
		"outside its reach the ground is as it was"
	)
	assert_true("landform basin" in basin.landform_summary(), basin.landform_summary())

	var ponds: WorldDensity = _noise_ground()
	ponds.roll_landform(SEED, WorldDensity.LANDFORM_PONDS)
	assert_gt(ponds.pond_depth, 0.0, "ponds dig hollows")
	assert_gt(ponds.lake_wetness, 0.0, "and fill them")
	var mesa: WorldDensity = _noise_ground()
	mesa.roll_landform(SEED, WorldDensity.LANDFORM_MESA)
	assert_gt(mesa.curve_cliff, 0.8, "a mesa stands on cliffs")


func test_erosion_wears_the_surface_and_keeps_it_in_range() -> void:
	var ground: WorldDensity = _noise_ground()
	var plain: Array[float] = []
	for step: int in 50:
		plain.append(ground.surface_noise(step * 9.0 - 220.0, step * 5.0 - 120.0))
	ground.surface_erosion = 0.8
	var changed: int = 0
	for step: int in 50:
		var worn: float = ground.surface_noise(step * 9.0 - 220.0, step * 5.0 - 120.0)
		assert_between(worn, -1.0, 1.0, "in range")
		if absf(worn - plain[step]) > 0.001:
			changed += 1
	assert_gt(changed, 40, "the wear changes the ground nearly everywhere")


func _carver() -> CaveCarver:
	return CaveCarver.from_seed(SEED, -500.0)


func test_caves_keep_to_districts_with_solid_rock_between() -> void:
	var carver: CaveCarver = _carver()
	var inside: int = 0
	var between: int = 0
	for step_x: int in 30:
		for step_z: int in 30:
			var share: float = carver.district(
				Vector3(step_x * 25.0 - 375.0, -80.0, step_z * 25.0 - 375.0)
			)
			assert_between(share, 0.0, 1.0)
			if share > 0.99:
				inside += 1
			elif share < 0.01:
				between += 1
	assert_gt(inside, 90, "districts full of caves")
	assert_gt(between, 90, "and solid rock between them")
	carver.zone_share = 1.0
	assert_eq(
		carver.district(Vector3(10.0, -80.0, 10.0)), 1.0, "everywhere when the share is whole"
	)


func test_the_rock_layers_tilt_and_level_out_with_no_dip() -> void:
	var carver: CaveCarver = _carver()
	carver.bed_dip = 0.1
	carver.bed_dip_turn = 0.0
	carver.make_noises()
	var spot := Vector3(20.0, -50.0, 30.0)
	assert_almost_eq(
		carver.layer_height(spot + Vector3(10.0, 0.0, 0.0)) - carver.layer_height(spot), 1.0, 0.001
	)
	carver.bed_dip = 0.0
	carver.make_noises()
	assert_almost_eq(carver.layer_height(spot), -50.0, 0.001, "flat layers: the height itself")


## Air columns over a grid, at a few depths through the tunnels.
func _air(carver: CaveCarver) -> int:
	var air: int = 0
	for step_x: int in 30:
		for step_z: int in 30:
			for depth: float in [20.0, 26.0, 32.0]:
				var spot := Vector3(step_x * 8.0 - 120.0, -depth, step_z * 8.0 - 120.0)
				if carver.air(spot, depth) > 0.0:
					air += 1
	return air


func test_canyons_add_air_and_rooms_open_only_beside_a_passage() -> void:
	var carver: CaveCarver = _carver()
	carver.zone_share = 1.0
	carver.canyon_share = 1.0
	carver.canyon_depth = 0.0
	carver.make_noises()
	var without: int = _air(carver)
	carver.canyon_depth = 8.0
	assert_gt(_air(carver), without, "canyons cut more air under the tunnels")
	carver.canyon_depth = 0.0
	carver.room_reach = 0.0
	var rooms_anywhere: int = _air(carver)
	carver.room_reach = 3.0
	assert_lt(_air(carver), rooms_anywhere, "rooms kept beside the passages")


func test_shafts_wander_as_they_go_down() -> void:
	var carver: CaveCarver = _carver()
	carver.tunnel_threshold = 0.0
	carver.cavern_cutoff = 2.0
	carver.hall_cutoff = 2.0
	carver.sinkhole_threshold = 2.0
	carver.ravine_width = 0.0
	carver.zone_share = 1.0
	carver.shaft_share = -1.0
	carver.shaft_wander = 0.0
	carver.make_noises()
	var straight: Array[float] = []
	for step: int in 40:
		straight.append(carver.air(Vector3(step * 5.0 - 100.0, -100.0, 7.0), 100.0))
	carver.shaft_wander = 6.0
	var moved: int = 0
	for step: int in 40:
		if (
			absf(carver.air(Vector3(step * 5.0 - 100.0, -100.0, 7.0), 100.0) - straight[step])
			> 0.01
		):
			moved += 1
	assert_gt(moved, 30, "the wander moves the shafts")


func test_the_underground_is_mostly_rock() -> void:
	var shares: float = 0.0
	for value: int in range(1, 9):
		var carver: CaveCarver = CaveCarver.from_seed(value, -500.0)
		var air: int = 0
		var total: int = 0
		for step_x: int in 24:
			for step_z: int in 24:
				for depth: float in [30.0, 70.0, 130.0, 200.0]:
					var spot := Vector3(step_x * 21.0 - 250.0, -depth, step_z * 21.0 - 250.0)
					total += 1
					if carver.air(spot, depth) > 0.0:
						air += 1
		assert_lt(float(air) / total, 0.25, "seed %d: never a honeycomb" % value)
		shares += float(air) / total
	assert_between(shares / 8.0, 0.04, 0.16, "about a tenth air over the seeds")
