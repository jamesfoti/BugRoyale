extends GutTest
## Pools (a solid marked "water": WorldDensity's pools, a garden's pond or paddling pool): no
## ground of their own, and a chunk's seed (LiquidSeed.from_field) fills the open cells inside
## them with still water up to their top, never a cell of their wall or one outside them.

const STEP: float = 1.0
const CELLS: int = 16
const SAMPLES: Vector3i = Vector3i(CELLS + 1, CELLS + 1, CELLS + 1)
const ORIGIN: Vector3 = Vector3.ZERO
## A round tub in the chunk's middle: its wall, its floor, and the water to just under its rim.
const MIDDLE := Vector3(8.0, 0.0, 8.0)
const RADIUS: float = 5.0
const SHELL: float = 1.5
const FLOOR_TOP: float = 2.0
const WATER_TOP: float = 6.5


func _tub() -> WorldDensity:
	var density: WorldDensity = WorldDensity.new()
	density.noise_enabled = false
	var round_shape: Dictionary = {"half_length": RADIUS, "radius": RADIUS, "along_z": false}
	var wall: Dictionary = round_shape.duplicate()
	wall.merge({"center": MIDDLE, "height": 8.0, "shell": SHELL})
	var floor_piece: Dictionary = round_shape.duplicate()
	floor_piece.merge({"center": MIDDLE, "height": FLOOR_TOP})
	var inside: float = RADIUS - SHELL + 0.5
	var water: Dictionary = {
		"center": MIDDLE + Vector3.UP * FLOOR_TOP,
		"half_length": inside,
		"radius": inside,
		"height": WATER_TOP - FLOOR_TOP,
		"along_z": false,
		"water": true,
	}
	density.solids = [wall, floor_piece, water]
	return density


func test_a_pool_is_no_ground() -> void:
	var density: WorldDensity = _tub()
	assert_eq(density.get_solids().size(), 3, "all three kept as given")
	assert_true(density.solid_at(MIDDLE + Vector3.UP * 4.0).is_empty(), "no solid in the water")
	assert_false(density.solid_at(MIDDLE + Vector3.UP * 1.0).is_empty(), "the floor is solid")


func test_a_seed_fills_the_pool_and_nothing_else() -> void:
	var density: WorldDensity = _tub()
	var field: SignedDensityField = DensitySampler.build_chunk_field(
		density, SAMPLES, ORIGIN, Vector3i.ZERO, STEP
	)
	var seed: LiquidSeed = LiquidSeed.from_field(
		field, density, Vector3i.ZERO, CELLS, ORIGIN, STEP, 0.0
	)
	assert_false(seed.is_dry(), "the chunk holds the pool's water")
	var wet: int = 0
	for z: int in CELLS:
		for y: int in CELLS:
			for x: int in CELLS:
				var cell := Vector3i(x, y, z)
				var mass: float = seed.get_mass_at(cell)
				var across: float = Vector2(x - MIDDLE.x, z - MIDDLE.z).length()
				if seed.is_solid_at(cell):
					assert_eq(mass, 0.0, "none in the wall or the floor at %s" % cell)
				elif across > RADIUS or y * STEP - STEP * 0.5 >= WATER_TOP:
					assert_eq(mass, 0.0, "dry outside and over the pool at %s" % cell)
				if mass > 0.0:
					wet += 1
	assert_gt(wet, 40, "the tub is full of water")
	var middle_cell := Vector3i(int(MIDDLE.x), 4, int(MIDDLE.z))
	assert_almost_eq(seed.get_mass_at(middle_cell), 1.0, 0.001, "full in the middle")
