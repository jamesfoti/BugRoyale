extends GutTest
## Fire in the vegetation: the fuel grid finds what is in reach and forgets what is spent, a fire
## runs through plants standing close and stops where they stand apart, nothing catches in the
## rain and the rain puts out what burns (but not under a roof), the wind drives a fire
## downwind, and what burnt comes back from a save.


class Plants:
	extends Node
	var grid := FuelGrid.new(4.0)
	var burnt: Array = []

	func _ready() -> void:
		add_to_group(FireSystem.FUEL_GROUP)

	func fuel_name() -> String:
		return "plants"

	func is_fuel_ready() -> bool:
		return true

	func fuel_near(at: Vector3, reach: float) -> Array[Dictionary]:
		return grid.near(at, reach)

	func burn_fuel(key: Variant) -> void:
		if grid.spend(key):
			burnt.append(key)

	func burnt_fuel() -> Array:
		return burnt.duplicate()


class FakeWeather:
	extends Node
	var raining: bool = false
	var wind: Vector3 = Vector3.ZERO
	var sheltered: bool = false

	func _ready() -> void:
		add_to_group(Atmosphere.WEATHER_GROUP)

	func is_raining() -> bool:
		return raining

	func get_wind() -> Vector3:
		return wind

	func is_sheltered(_at: Vector3) -> bool:
		return sheltered

	func get_haze() -> float:
		return 0.0


func _plants_in_a_row(count: int, apart: float) -> Plants:
	var plants := Plants.new()
	for index: int in count:
		plants.grid.add(index, Vector3(index * apart, 0.0, 0.0), 1.0)
	add_child_autofree(plants)
	return plants


func _burn_for(fires: FireSystem, seconds: float) -> void:
	for _step: int in int(seconds * 20.0):
		fires._process(0.05)


func test_the_fuel_grid_finds_what_is_in_reach_and_forgets_what_is_spent() -> void:
	var grid := FuelGrid.new(4.0)
	grid.add(&"near", Vector3(1.0, 0.0, 0.0), 0.5)
	grid.add(&"across_a_cell", Vector3(-3.5, 0.0, 0.0), 1.0)
	grid.add(&"far", Vector3(30.0, 0.0, 0.0), 1.0)
	var found: Array = grid.near(Vector3.ZERO, 3.0).map(
		func(entry: Dictionary) -> Variant: return entry["key"]
	)
	assert_true(found.has(&"near"))
	assert_true(found.has(&"across_a_cell"), "its own size brings it in reach")
	assert_false(found.has(&"far"))
	assert_true(grid.spend(&"near"))
	assert_false(grid.spend(&"near"), "spent once")
	assert_eq(grid.near(Vector3.ZERO, 3.0).size(), 1, "a spent plant is found no more")


func _plants_in_a_grid(columns: int, rows: int, apart: float) -> Plants:
	var plants := Plants.new()
	for column: int in columns:
		for row: int in rows:
			plants.grid.add(Vector2i(column, row), Vector3(column * apart, 0.0, row * apart), 1.0)
	add_child_autofree(plants)
	return plants


func test_a_fire_walks_through_plants_close_together_and_stops_at_a_gap() -> void:
	# A strip three plants wide, their flames a metre apart.
	var plants: Plants = _plants_in_a_grid(12, 3, 3.0)
	# Past the strip's end, a plant whose flame is three and a half metres from the last one's:
	# in still air a flame a metre in radius does not reach it. Then far off, more plants.
	plants.grid.add(&"past_a_gap", Vector3(38.5, 0.0, 3.0), 1.0)
	for index: int in 5:
		plants.grid.add(100 + index, Vector3(200.0 + index * 2.0, 0.0, 0.0), 1.0)
	var fires: FireSystem = autofree(FireSystem.new())
	add_child(fires)
	fires._rng.seed = 5
	assert_eq(fires.ignite(Vector3(0.0, 0.0, 3.0), 0.0), 1, "the first plant catches")
	_burn_for(fires, 5.0)
	assert_lt(plants.burnt.size(), 12, "it takes its time")
	_burn_for(fires, 80.0)
	assert_gt(plants.burnt.size(), 30, "most of the strip burnt")
	assert_false(plants.burnt.has(&"past_a_gap"), "no jump across a gap")
	for index: int in 5:
		assert_false(plants.burnt.has(100 + index), "nothing far off")
	assert_eq(fires.burning_count(), 0, "and the fire burnt out")


func test_the_wind_drives_a_fire_downwind() -> void:
	# Flames a metre and a half apart: in a strong wind, too far to reach straight upwind.
	var plants: Plants = _plants_in_a_grid(21, 21, 3.5)
	var sky := FakeWeather.new()
	sky.wind = Vector3(0.8, 0.0, 0.0)
	add_child_autofree(sky)
	var fires: FireSystem = autofree(FireSystem.new())
	add_child(fires)
	fires._rng.seed = 11
	fires.ignite(Vector3(35.0, 0.0, 35.0), 0.0)
	_burn_for(fires, 40.0)
	var downwind: int = 0
	var upwind: int = 0
	for key: Variant in plants.burnt:
		var column: int = (key as Vector2i).x
		if column > 10:
			downwind += 1
		elif column < 10:
			upwind += 1
	assert_gt(downwind, 10, "it ran downwind")
	assert_gt(downwind, upwind * 3, "far more than upwind (%d to %d)" % [downwind, upwind])


func test_nothing_catches_in_the_rain_and_the_rain_puts_a_fire_out() -> void:
	var plants: Plants = _plants_in_a_row(40, 2.5)
	var sky := FakeWeather.new()
	add_child_autofree(sky)
	var fires: FireSystem = autofree(FireSystem.new())
	add_child(fires)
	sky.raining = true
	assert_eq(fires.ignite(Vector3.ZERO, 10.0), 0, "nothing catches in the rain")
	sky.raining = false
	fires.ignite(Vector3.ZERO, 0.5)
	_burn_for(fires, 3.0)
	assert_gt(fires.burning_count(), 0)
	sky.raining = true
	var burnt_when_it_rained: int = plants.burnt.size()
	_burn_for(fires, FireSystem.BURN_SECONDS_MAX / FireSystem.RAIN_QUENCH + 0.5)
	assert_eq(fires.burning_count(), 0, "out within a second or two")
	assert_eq(plants.burnt.size(), burnt_when_it_rained, "and it spread no further")


func test_under_a_roof_a_fire_burns_on_in_the_rain() -> void:
	var plants: Plants = _plants_in_a_row(4, 2.5)
	var sky := FakeWeather.new()
	sky.raining = true
	sky.sheltered = true
	add_child_autofree(sky)
	var fires: FireSystem = autofree(FireSystem.new())
	add_child(fires)
	assert_eq(fires.ignite(Vector3.ZERO, 0.0), 1, "it catches out of the rain")
	_burn_for(fires, 2.0)
	assert_eq(fires.burning_count(), plants.burnt.size(), "and the rain does not put it out")


func test_what_burnt_comes_back_from_a_save() -> void:
	var plants: Plants = _plants_in_a_row(6, 50.0)
	var fires: FireSystem = autofree(FireSystem.new())
	add_child(fires)
	fires.ignite(Vector3(100.0, 0.0, 0.0), 0.5)
	var saved: Dictionary = fires.export_state()
	assert_eq(saved["burnt"], {"plants": [2]})
	var fresh: Plants = _plants_in_a_row(6, 50.0)
	plants.remove_from_group(FireSystem.FUEL_GROUP)
	fires.import_state(saved)
	fires._process(0.05)
	assert_eq(fresh.burnt, [2], "charred again once its owner is ready")
