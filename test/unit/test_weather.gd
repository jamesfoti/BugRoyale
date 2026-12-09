extends GutTest
## The weather: a world's forecast comes from its seed and clock alone, its showers build and
## die away inside their spells, some are storms, and rain water runs downhill to where it
## would settle.


func test_the_forecast_is_the_same_for_the_same_world_and_moment() -> void:
	for seconds: float in [300.0, 777.7, 5000.0]:
		assert_eq(Weather.forecast_at(42, seconds), Weather.forecast_at(42, seconds))
	assert_eq(float(Weather.forecast_at(42, 100.0)["rain"]), 0.0, "a new world starts dry")


func test_showers_come_and_go_inside_their_spells_and_some_are_storms() -> void:
	var rainy: int = 0
	var storms: int = 0
	var spells: int = 200
	for spell: int in range(1, spells + 1):
		var start: float = spell * Weather.SPELL_SECONDS
		assert_eq(
			float(Weather.forecast_at(7, start)["rain"]), 0.0, "dry where spell %d starts" % spell
		)
		var wettest: float = 0.0
		var stormy: bool = false
		var last: float = 0.0
		for second: int in int(Weather.SPELL_SECONDS):
			var now: Dictionary = Weather.forecast_at(7, start + second)
			var rain: float = float(now["rain"])
			assert_between(rain, 0.0, 1.0)
			# Builds and fades over RAMP_SECONDS: no sudden downpour.
			assert_lt(absf(rain - last), 0.08, "spell %d at %d s" % [spell, second])
			last = rain
			wettest = maxf(wettest, rain)
			stormy = stormy or bool(now["storm"])
		if wettest > 0.0:
			rainy += 1
		if stormy:
			storms += 1
			assert_gt(wettest, 0.7, "a storm rains hard")
	assert_between(float(rainy) / spells, 0.3, 0.6, "it rains in about half the spells")
	assert_between(float(storms) / rainy, 0.2, 0.6, "some showers are storms")


func test_rain_water_runs_downhill_to_where_it_settles() -> void:
	var bowl := func(point: Vector2) -> float: return (point - Vector2(10.0, -4.0)).length_squared()
	var settled: Vector2 = Weather.downhill_from(bowl, Vector2(-20.0, 16.0), 2.0, 40)
	assert_lt(settled.distance_to(Vector2(10.0, -4.0)), 2.0, "to the bottom of a hollow")
	var flat := func(_point: Vector2) -> float: return 3.0
	assert_eq(Weather.downhill_from(flat, Vector2(5.0, 5.0), 2.0, 40), Vector2(5.0, 5.0), "stays")
	var slope := func(point: Vector2) -> float: return point.x * 0.2
	var run: Vector2 = Weather.downhill_from(slope, Vector2.ZERO, 2.0, 10)
	assert_almost_eq(run.x, -20.0, 0.01, "down a slope as far as it is let")


func test_the_wind_changes_smoothly_is_mostly_light_and_blows_hard_in_a_storm() -> void:
	assert_eq(
		Weather.wind_at(42, 1234.5), Weather.wind_at(42, 1234.5), "the same for the same moment"
	)
	var last: Vector3 = Weather.wind_at(9, 0.0)
	var windy: int = 0
	var seconds: int = 20000
	for second: int in range(1, seconds):
		var wind: Vector3 = Weather.wind_at(9, second)
		assert_eq(wind.y, 0.0)
		assert_between(wind.length(), 0.0, 1.0001)
		assert_lt(wind.distance_to(last), 0.2, "no sudden change at %d s" % second)
		last = wind
		if wind.length() >= Weather.WINDY:
			windy += 1
		var weather: Dictionary = Weather.forecast_at(9, second)
		if bool(weather["storm"]):
			assert_gte(
				wind.length(), float(weather["rain"]) * Weather.STORM_WIND - 0.0001, "storm wind"
			)
	assert_between(float(windy) / seconds, 0.05, 0.45, "windy now and then, not mostly")
