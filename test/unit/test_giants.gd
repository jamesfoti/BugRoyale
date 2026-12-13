extends GutTest
## The giants besides the mouse (test_mouse): the frog's tongue (by day only what comes near, at
## night a hunt; a bug gone out of reach is missed), the rat's boldness and its range, the mole
## digging to the den and eating the eggs, the robin flying in and pecking what it sees (not what
## is under a roof), the cat stalking what moves and pouncing on it, and the visitors' days.

var _spawner: PlayerSpawner


func before_each() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = MapInfo.TERRAIN_LAYER
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400.0, 1.0, 400.0)
	floor_shape.shape = box
	floor_shape.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(floor_shape)
	add_child_autofree(floor_body)
	_spawner = PlayerSpawner.new()
	autofree(_spawner)


# --- The frog ------------------------------------------------------------------------------------


func test_by_day_the_frog_sits_and_tongues_a_bug_that_comes_near() -> void:
	var frog: Frog = _frog()
	var bug: FighterBody = await _bug(frog.mouth() + Vector3(0.0, -1.8, -6.0))
	var before: float = _health(bug)
	watch_signals(frog)
	await wait_until(func() -> bool: return frog.eaten > 0, 3.0)
	assert_eq(frog.task, Frog.Task.SIT, "by day it stays home")
	assert_signal_emitted(frog, "caught")
	assert_almost_eq(_health(bug), before - Frog.TONGUE_DAMAGE, 0.01, "the tongue hurts")


func test_the_frog_misses_a_bug_gone_out_of_reach() -> void:
	var frog: Frog = _frog()
	var bug: FighterBody = await _bug(frog.mouth() + Vector3(0.0, -1.8, -6.0))
	var before: float = _health(bug)
	frog.set_physics_process(false)
	frog._prey = bug
	bug.global_position = frog.mouth() + Vector3(0.0, -1.8, -30.0)
	frog._flick()
	assert_eq(_health(bug), before, "missed")
	assert_eq(frog._strikes, 1, "the tongue still went out")
	assert_eq(frog.eaten, 0)


func test_at_night_the_frog_hops_after_a_bug_it_sees() -> void:
	var frog: Frog = _frog()
	var bug: FighterBody = await _bug(Vector3(0.0, 0.5, -34.0))
	frog.night = true
	await wait_physics_frames(2)
	assert_eq(frog.task, Frog.Task.HUNT)
	var gap: float = frog.global_position.distance_to(bug.global_position)
	await wait_physics_frames(200)
	assert_lt(frog.global_position.distance_to(bug.global_position), gap - 8.0, "hopped closer")


func test_hurt_enough_the_frog_goes_home_and_hides() -> void:
	var frog: Frog = _frog()
	frog.set_physics_process(false)
	frog.night = true
	frog.global_position = Vector3(40.0, 0.0, 0.0)
	watch_signals(frog)
	frog.health.apply_damage(Frog.FLEE_DAMAGE, null)
	assert_signal_emitted(frog, "fled")
	assert_eq(frog._choose(), Frog.Task.FLEE)
	frog.global_position = frog.home
	assert_eq(frog._choose(), Frog.Task.HIDE, "sunk at the pond, night or not")


func test_a_full_frog_goes_home() -> void:
	var frog: Frog = _frog()
	frog.set_physics_process(false)
	frog.night = true
	frog._choose()
	frog.eaten = frog.appetite
	frog.global_position = Vector3(50.0, 0.0, 0.0)
	assert_eq(frog._choose(), Frog.Task.HOME)


# --- The rat -------------------------------------------------------------------------------------


func test_the_rat_is_a_bigger_mouse_that_bites_unasked() -> void:
	var rat: Rat = Rat.spawn_rat(self, Vector3.ZERO, null, null)
	autofree(rat)
	rat.set_physics_process(false)
	assert_eq(rat.health.max_health, Rat.RAT_HEALTH)
	var shapes: int = 0
	for child: Node in rat.get_children():
		if child is CollisionShape3D:
			shapes += 1
	assert_eq(shapes, 1, "built once")
	assert_eq(rat._choose(), Mouse.Task.SLEEP, "by day, nobody near: asleep")
	await _bug(rat.mouth() + Vector3(0.0, -rat.mouth().y + 0.5, -2.0))
	assert_eq(rat._choose(), Mouse.Task.FIGHT, "a bug at its nose is bitten, day or not")


func test_the_rat_leaves_food_outside_its_range_alone() -> void:
	var rat: Rat = Rat.spawn_rat(self, Vector3.ZERO, null, null)
	autofree(rat)
	rat.set_physics_process(false)
	rat.range_rect = Rect2(-50.0, -50.0, 100.0, 100.0)
	ForageMaterial.spawn(self, Vector3(80.0, 0.4, 0.0), ForageMaterial.Kind.CRUMB, Vector3.UP)
	assert_null(rat._nearest_food(), "out of its crawlspace")
	ForageMaterial.spawn(self, Vector3(30.0, 0.4, 0.0), ForageMaterial.Kind.CRUMB, Vector3.UP)
	assert_not_null(rat._nearest_food())


# --- The mole ------------------------------------------------------------------------------------


func test_the_mole_goes_for_the_den() -> void:
	var den := Vector3(0.0, -10.0, 0.0)
	var mole: Mole = Mole.spawn(self, Vector3(0.0, -10.0, 60.0), den, null, null)
	autofree(mole)
	mole.set_physics_process(false)
	for _step: int in 20:
		mole._live(0.1)
	var gone_by: float = 60.0 - mole.global_position.distance_to(den)
	assert_almost_eq(gone_by, Mole.OPEN_SPEED * 2.0, 0.5, "through open ground at its open pace")


func test_the_mole_eats_an_egg_by_the_den() -> void:
	var egg: AntEgg = AntEgg.spawn(self, Vector3(0.0, -10.0, 0.0), Vector3.UP, 0)
	autofree(egg)
	var mole: Mole = Mole.spawn(
		self, egg.global_position - Mole.SNOUT, egg.global_position, null, null
	)
	autofree(mole)
	mole.set_physics_process(false)
	watch_signals(mole)
	mole._live(0.1)
	assert_false(egg.is_alive(), "eaten")
	assert_signal_emitted(mole, "ate_egg")
	assert_eq(mole.eaten, 1)


func test_the_mole_digs_away_and_is_gone() -> void:
	var mole: Mole = Mole.spawn(
		self, Vector3(0.0, -10.0, 20.0), Vector3(0.0, -10.0, 0.0), null, null
	)
	autofree(mole)
	mole.set_physics_process(false)
	watch_signals(mole)
	mole.health.apply_damage(Mole.FLEE_DAMAGE, null)
	assert_signal_emitted(mole, "fled")
	assert_true(mole.is_leaving())
	for _step: int in 200:
		mole._live(0.25)
	assert_signal_emitted(mole, "gone")
	assert_gt(mole.global_position.distance_to(Vector3(0.0, -10.0, 0.0)), 20.0, "away from the den")


# --- The robin -----------------------------------------------------------------------------------


func test_the_robin_flies_in_and_lands() -> void:
	var robin: Robin = Robin.spawn(self, Vector3(0.0, 140.0, 400.0), Vector3.ZERO, null, null)
	autofree(robin)
	robin.set_physics_process(false)
	for _step: int in 200:
		robin._live(0.1)
	assert_ne(robin.task, Robin.Task.ARRIVE)
	assert_lt(absf(robin.global_position.y), 1.0, "on the ground")


func test_the_robin_pecks_a_bug_it_sees() -> void:
	var robin: Robin = _landed_robin()
	var bug: FighterBody = await _bug(robin.beak() + Vector3(0.0, 0.5, 0.0))
	var before: float = _health(bug)
	for _step: int in 30:
		robin._live(0.05)
	assert_almost_eq(_health(bug), before - Robin.PECK_DAMAGE, 0.01)
	assert_eq(robin.eaten, 1)


func test_the_robin_does_not_see_a_bug_under_a_roof() -> void:
	var robin: Robin = _landed_robin()
	var bug: FighterBody = await _bug(Vector3(0.0, 0.5, -25.0))
	var roof := StaticBody3D.new()
	roof.collision_layer = MapInfo.TERRAIN_LAYER
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(12.0, 1.0, 12.0)
	shape.shape = box
	roof.add_child(shape)
	add_child_autofree(roof)
	roof.global_position = bug.global_position + Vector3(0.0, 2.0, 0.0)
	await wait_physics_frames(2)
	assert_null(robin._spot_bug(robin.global_position, Robin.SIGHT_RADIUS))
	roof.global_position += Vector3(0.0, -200.0, 0.0)
	await wait_physics_frames(2)
	assert_eq(robin._spot_bug(robin.global_position, Robin.SIGHT_RADIUS), bug, "in the open")


func test_the_robin_leaves_when_its_time_is_up() -> void:
	var robin: Robin = _landed_robin()
	watch_signals(robin)
	robin._stay_left = 0.0
	for _step: int in 300:
		robin._live(0.1)
	assert_signal_emitted(robin, "gone")


# --- The cat -------------------------------------------------------------------------------------


func test_the_cat_stalks_a_bug_that_moves_and_pounces_on_it() -> void:
	var cat: Cat = Cat.spawn(self, Vector3.ZERO, null, null)
	autofree(cat)
	cat.set_physics_process(false)
	var bug: FighterBody = await _bug(Vector3(0.0, 0.5, -26.0))
	var before: float = _health(bug)
	cat._notice()
	cat._look_left = 0.0
	assert_eq(cat.task, Cat.Task.PROWL, "still: not noticed")
	bug.global_position += Vector3(1.0, 0.0, 0.0)
	cat._notice()
	assert_eq(cat.task, Cat.Task.STALK, "moving: noticed")
	bug.set_physics_process(false)
	for _step: int in 80:
		cat._live(0.05)
	assert_almost_eq(_health(bug), before - Cat.SLAM_DAMAGE, 0.01, "pounced on")


func test_the_cat_keeps_out_of_the_house() -> void:
	var cat: Cat = Cat.spawn(self, Vector3.ZERO, null, null)
	autofree(cat)
	cat.set_physics_process(false)
	cat.keep_out = Rect2(-20.0, -60.0, 40.0, 30.0)
	for _step: int in 100:
		cat._stride(0.1, Vector3(0.0, 0.0, -45.0), Cat.WALK_SPEED)
		assert_false(cat._inside_keep_out(cat.global_position))


# --- Visits --------------------------------------------------------------------------------------


func test_visits_come_on_the_seeds_days() -> void:
	var giants := BurrowGiants.new()
	autofree(giants)
	assert_false(giants._due("robin", BurrowGiants.ROBIN_FROM_DAY - 1, 1.0), "not yet")
	assert_false(giants._due("mole", 1, 1.0))
	var comes: int = 0
	for day: int in range(BurrowGiants.ROBIN_FROM_DAY, BurrowGiants.ROBIN_FROM_DAY + 40):
		var due: bool = giants._due("robin", day, 1.0)
		assert_eq(giants._due("robin", day, 1.0), due, "the same day rolls the same")
		assert_false(giants._due("robin", day, 0.0), "not before its hour")
		comes += 1 if due else 0
	assert_between(comes, 10, 38, "most days, not every day")
	giants.visited.append("robin")
	for day: int in range(BurrowGiants.ROBIN_FROM_DAY, BurrowGiants.ROBIN_FROM_DAY + 40):
		assert_false(giants._due("robin", day, 1.0), "once a day")


# --- Helpers -------------------------------------------------------------------------------------


func _frog() -> Frog:
	var frog: Frog = Frog.spawn(self, Vector3.ZERO, null, null)
	autofree(frog)
	frog._yaw = 0.0
	frog.rotation.y = 0.0
	return frog


func _landed_robin() -> Robin:
	var robin: Robin = Robin.spawn(self, Vector3.ZERO, Vector3.ZERO, null, null)
	autofree(robin)
	robin.set_physics_process(false)
	robin.task = Robin.Task.FORAGE
	robin._yaw = 0.0
	robin.rotation.y = 0.0
	return robin


func _bug(at: Vector3) -> FighterBody:
	var bug: FighterBody = _spawner.create_fighter_body(
		LoadingScreen.PlayerCharacter.ANT_WARRIOR,
		FighterController.new(),
		CharacterSkin.BLACK_ANT_BOT_SCENE_PATH
	)
	add_child_autofree(bug)
	# As the game puts a bug in play: on the fighters' layer, not the ground's.
	bug.set_in_play(true)
	bug.global_position = at
	await wait_physics_frames(2)
	return bug


func _health(bug: Node) -> float:
	return (bug.get_node("Damageable") as Damageable).health
