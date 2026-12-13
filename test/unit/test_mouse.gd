extends GutTest
## The mouse: asleep at its nest by day, out at night for food on the ground (walking to it and
## eating it) and then the colony's store, home once it has had its fill. Hurt away from home
## it bolts for the nest; cornered there it fights and bites; killed, it says so once. Its nest
## goes at the foot of the house, on the yard's side nearest it.

const NEST := Vector3(0.0, 0.0, 0.0)

var _mouse: Mouse


func before_each() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = MapInfo.TERRAIN_LAYER
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200.0, 1.0, 200.0)
	floor_shape.shape = box
	floor_shape.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(floor_shape)
	add_child_autofree(floor_body)
	_mouse = Mouse.spawn(self, NEST, null, null)
	autofree(_mouse)
	watch_signals(_mouse)


func test_by_day_it_sleeps_at_the_nest_and_mends() -> void:
	_mouse.health.health = 500.0
	await wait_physics_frames(30)
	assert_eq(_mouse.task, Mouse.Task.SLEEP)
	assert_lt(
		Vector2(_mouse.global_position.x, _mouse.global_position.z).length(), 0.5, "stays put"
	)
	assert_gt(_mouse.health.health, 500.0, "mends asleep")


func test_at_night_it_walks_to_food_and_eats_it() -> void:
	var food: ForageMaterial = ForageMaterial.spawn(
		self, Vector3(14.0, 0.4, 0.0), ForageMaterial.Kind.CRUMB, Vector3.UP
	)
	_mouse.night = true
	await wait_physics_frames(2)
	assert_eq(_mouse.task, Mouse.Task.EAT, "goes for the food it smells")
	await wait_until(func() -> bool: return _mouse.eaten > 0, 12.0)
	assert_eq(_mouse.eaten, 1, "ate it")
	assert_true(not is_instance_valid(food) or food.is_taken(), "the piece is gone")
	assert_signal_emitted(_mouse, "ate")


func test_with_nothing_on_the_ground_it_raids_the_store_until_full() -> void:
	_mouse.night = true
	_mouse.store = Vector3(30.0, 0.0, 0.0)
	assert_eq(_mouse._choose(), Mouse.Task.RAID, "nothing lying about: the store")
	_mouse._nibble(Mouse.NIBBLE_SECONDS)
	assert_signal_emit_count(_mouse, "nibbled", 1)
	_mouse.eaten = _mouse.appetite
	_mouse.global_position = Vector3(30.0, 0.0, 0.0)
	assert_eq(_mouse._choose(), Mouse.Task.HOME, "full: home")
	_mouse.store = Vector3.INF
	_mouse.eaten = 0
	assert_eq(_mouse._choose(), Mouse.Task.WANDER, "no store and nothing to eat: sniffs about")


func test_at_the_store_it_nibbles_as_the_seconds_pass() -> void:
	_mouse.night = true
	_mouse.store = _mouse.global_position + Vector3(0.0, 0.0, 2.0)
	for _step: int in ceili(Mouse.NIBBLE_SECONDS * 2.0) + 1:
		_mouse._physics_process(0.5)
	assert_eq(_mouse.task, Mouse.Task.RAID)
	assert_signal_emit_count(_mouse, "nibbled", 1, "a piece a NIBBLE_SECONDS")
	assert_eq(_mouse.eaten, 1)


func test_a_new_night_brings_its_appetite_back() -> void:
	_mouse.night = true
	_mouse._tick_timers(0.1)
	_mouse.eaten = _mouse.appetite
	_mouse.night = false
	_mouse._tick_timers(0.1)
	_mouse.night = true
	_mouse._tick_timers(0.1)
	assert_eq(_mouse.eaten, 0)


func test_hurt_enough_away_from_home_it_bolts_for_the_nest() -> void:
	var bug: Node3D = _bug(Vector3(60.0, 0.0, 0.0))
	_mouse.global_position = Vector3(50.0, 0.0, 0.0)
	_mouse.night = true
	_mouse.health.apply_damage(Mouse.FLEE_DAMAGE * 0.5, bug)
	assert_eq(_mouse._choose(), Mouse.Task.FIGHT, "a bug close by gets bitten back")
	_mouse.health.apply_damage(Mouse.FLEE_DAMAGE * 0.6, bug)
	assert_signal_emitted(_mouse, "fled")
	assert_eq(_mouse._choose(), Mouse.Task.FLEE)
	_mouse.global_position = NEST
	assert_eq(_mouse._choose(), Mouse.Task.SLEEP, "home: it hides, though it is night")


func test_a_far_shooter_is_ignored_until_it_hurts_enough() -> void:
	var bug: Node3D = _bug(Vector3(90.0, 0.0, 0.0))
	_mouse.global_position = Vector3(50.0, 0.0, 0.0)
	_mouse.night = true
	_mouse.health.apply_damage(30.0, bug)
	assert_ne(_mouse._choose(), Mouse.Task.FIGHT, "too far to bite back: it gets on with eating")


func test_cornered_at_the_nest_it_fights_and_bites() -> void:
	var bug: Node3D = _bug(_mouse.mouth() + Vector3(0.0, 0.0, -0.5))
	_mouse.health.apply_damage(10.0, bug)
	assert_eq(_mouse._choose(), Mouse.Task.FIGHT, "at home it fights")
	var bug_health: Damageable = bug.get_node("Damageable")
	_mouse._bite(bug)
	assert_eq(bug_health.health, 100.0 - Mouse.BITE_DAMAGE)
	_mouse._bite(bug)
	assert_eq(bug_health.health, 100.0 - Mouse.BITE_DAMAGE, "one bite a cooldown")


func test_killed_it_says_so_and_lies_still() -> void:
	_mouse.health.apply_damage(Mouse.MAX_HEALTH * 2.0, _bug(Vector3(5.0, 0.0, 0.0)))
	assert_signal_emit_count(_mouse, "slain", 1)
	assert_eq(_mouse.task, Mouse.Task.DEAD)
	assert_false(_mouse.is_alive())
	var before: Vector3 = _mouse.global_position
	_mouse.night = true
	await wait_physics_frames(10)
	assert_eq(_mouse.global_position, before)


func test_the_nest_goes_on_the_yards_side_nearest_the_house() -> void:
	var yard := Rect2(0.0, 0.0, 200.0, 100.0)
	var house_west := Rect2(-120.0, 10.0, 100.0, 80.0)
	var column: Vector2 = Mouse.nest_column(yard, house_west, 10.0, 0.5)
	assert_eq(column, Vector2(10.0, 50.0), "west side, ten in, halfway down")
	var house_south := Rect2(50.0, 110.0, 100.0, 60.0)
	column = Mouse.nest_column(yard, house_south, 10.0, 0.0)
	assert_eq(column, Vector2(30.0, 90.0), "south side, off the corner")


func test_the_store_gives_up_at_most_what_it_holds() -> void:
	var brood := ColonyBrood.new()
	brood.deliver(2)
	assert_eq(brood.take_food(1), 1)
	assert_eq(brood.take_food(5), 1, "only what is left")
	assert_eq(brood.food, 0)
	assert_eq(brood.take_food(1), 0)


func _bug(at: Vector3) -> Node3D:
	var bug := Node3D.new()
	var health := Damageable.new()
	health.name = "Damageable"
	health.team = 1
	bug.add_child(health)
	add_child_autofree(bug)
	bug.global_position = at
	return bug
