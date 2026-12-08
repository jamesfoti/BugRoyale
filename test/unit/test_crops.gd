extends GutTest
## Seeds and plants in Burrow (Crops, CropPlant, BurrowFarm): every kind has its numbers, a seed
## and both looks; a plant grows over its days and its solid part grows with it; plants keep their
## spacing; wild seeds suit the land; every plant of the maps may leave a seed when destroyed, and
## its loss reaches the listeners; a grown clover patch hides a bug from the hornets while it
## is in it; a grown cactus pricks an enemy at its foot and spares the colony.

const PREY: StringName = &"test_prey"


func test_every_kind_has_its_numbers_a_seed_and_both_looks() -> void:
	for kind: Crops.Kind in Crops.Kind.values():
		var info: Dictionary = Crops.info(kind)
		for key: String in ["name", "seed", "days", "spacing", "height", "job"]:
			assert_true(info.has(key), "%s has %s" % [Crops.name_of(kind), key])
		assert_gt(Crops.grow_seconds(kind), 0.0, "%s takes time to grow" % Crops.name_of(kind))
		var seed_box: AABB = CropMeshes.seed_mesh(kind).get_aabb()
		assert_between(seed_box.get_longest_axis_size(), 0.8, 1.8, "a seed is about a bug long")
		var grown_box: AABB = CropMeshes.plant_mesh(kind, true).get_aabb()
		assert_gt(CropMeshes.plant_mesh(kind, false).get_surface_count(), 0, "a young look")
		if float(info["cover"]) <= 0.0:
			assert_almost_eq(
				grown_box.end.y,
				float(info["height"]),
				float(info["height"]) * 0.35,
				"a grown %s stands about its height" % Crops.name_of(kind)
			)


func test_a_plant_grows_over_its_days_and_its_stalk_with_it() -> void:
	var plant: CropPlant = CropPlant.spawn(self, Vector3.ZERO, Crops.Kind.SUNFLOWER, Vector3.UP)
	autofree(plant)
	var days: float = Crops.grow_seconds(Crops.Kind.SUNFLOWER)
	assert_false(plant.grow(days * 0.5), "half way is not grown")
	assert_almost_eq(plant.growth, 0.5, 0.001)
	var half: float = _stalk_height(plant)
	assert_true(plant.grow(days * 0.6), "the rest of its days grow it")
	assert_false(plant.grow(10.0), "and it says so once")
	assert_true(plant.is_grown())
	assert_gt(_stalk_height(plant), half * 1.4, "the stalk grew with it")
	assert_almost_eq(
		_stalk_height(plant), Crops.info(Crops.Kind.SUNFLOWER)["height"] * 0.96, 0.5, "full height"
	)


func test_plants_keep_their_spacing() -> void:
	var bean: CropPlant = CropPlant.spawn(self, Vector3.ZERO, Crops.Kind.BEAN, Vector3.UP)
	autofree(bean)
	var plants: Array = [bean]
	assert_eq(Crops.crowding(Crops.Kind.BEAN, Vector3(3.0, 0.0, 0.0), plants), bean, "too close")
	assert_null(Crops.crowding(Crops.Kind.BEAN, Vector3(5.0, 0.0, 0.0), plants), "room enough")
	assert_eq(
		Crops.crowding(Crops.Kind.PUMPKIN, Vector3(7.0, 0.0, 0.0), plants),
		bean,
		"the wider of the two spacings counts"
	)


func test_wild_seeds_suit_the_land() -> void:
	var dry: Array[Crops.Kind] = Crops.wild_kinds("desert")
	assert_true(dry.has(Crops.Kind.CACTUS) and not dry.has(Crops.Kind.CLOVER), "cactus on dry land")
	var green: Array[Crops.Kind] = Crops.wild_kinds("grassland")
	assert_true(
		green.has(Crops.Kind.CLOVER) and not green.has(Crops.Kind.CACTUS), "clover on green"
	)


func test_every_plant_of_the_maps_leaves_a_seed_of_its_kin() -> void:
	var garden_plants: Array = GardenBuilder.Plant.keys()
	for plant_name: String in garden_plants:
		assert_true(
			Crops.SOURCES.has(StringName(plant_name.to_lower())), "the garden's %s" % plant_name
		)
	for terrarium_plant: String in ["Ferns", "NervePlants", "Moss"]:
		assert_true(
			Crops.SOURCES.has(StringName(terrarium_plant.to_snake_case())),
			"the terrarium's %s" % terrarium_plant
		)
	for source: StringName in Crops.SOURCES:
		var chance: float = Crops.SOURCES[source]["chance"]
		assert_between(chance, 0.01, 1.0, "%s leaves a seed now and then" % source)
	assert_eq(Crops.source_seed(&"bean", "grassland"), Crops.Kind.BEAN, "a bean leaves a bean")
	assert_eq(Crops.source_seed(&"grass", "grassland"), Crops.Kind.CLOVER)
	assert_eq(Crops.source_seed(&"grass", "desert"), Crops.Kind.CACTUS, "no clover on dry land")


func test_a_destroyed_plant_is_reported_to_the_listeners() -> void:
	var listener := _DestroyedListener.new()
	add_child_autofree(listener)
	listener.add_to_group(Crops.DESTROYED_GROUP)
	Crops.report_destroyed(get_tree(), &"marigold", Vector3(1.0, 2.0, 3.0))
	Crops.report_destroyed(get_tree(), &"toadstools", Vector3.ZERO)
	assert_eq(listener.heard, [[&"marigold", Vector3(1.0, 2.0, 3.0)]], "plants only, not fungi")


func test_grown_clover_hides_a_bug_from_the_hornets_while_it_is_in_it() -> void:
	var farm: BurrowFarm = _farm()
	var clover: CropPlant = farm.plants()[0]
	var bug := Node3D.new()
	add_child_autofree(bug)
	bug.add_to_group(PREY)
	bug.global_position = Vector3(3.0, 0.5, 0.0)
	farm._update_cover()
	assert_true(bug.is_in_group(PREY), "a young patch hides nobody")
	clover.set_growth(1.0)
	farm._update_cover()
	assert_false(bug.is_in_group(PREY), "in a grown patch the hornets cannot see it")
	bug.global_position = Vector3(20.0, 0.5, 0.0)
	farm._update_cover()
	assert_true(bug.is_in_group(PREY), "out of it, it is prey again")


func test_a_grown_cactus_pricks_an_enemy_and_spares_the_colony() -> void:
	var farm: BurrowFarm = _farm(Crops.Kind.CACTUS)
	farm.plants()[0].set_growth(1.0)
	var enemy: Damageable = _fighter_at(Vector3(1.5, 0.5, 0.0), 99)
	var friend: Damageable = _fighter_at(Vector3(-1.5, 0.5, 0.0), 0)
	var far: Damageable = _fighter_at(Vector3(10.0, 0.5, 0.0), 99)
	farm._prick()
	assert_lt(enemy.health, enemy.max_health, "the enemy at its foot is hurt")
	assert_eq(friend.health, friend.max_health, "the colony is spared")
	assert_eq(far.health, far.max_health, "nobody out of reach")


## A farm with one plant of a kind at the origin, run without a mode.
func _farm(kind: Crops.Kind = Crops.Kind.CLOVER) -> BurrowFarm:
	var farm := BurrowFarm.new()
	farm.prey_group = PREY
	farm.team = 0
	add_child_autofree(farm)
	farm._thorns = Damageable.new()
	farm._thorns.team = 0
	var plant: CropPlant = CropPlant.spawn(self, Vector3.ZERO, kind, Vector3.UP)
	autofree(plant)
	farm._plants.append(plant)
	return farm


## A stand-in for a fighter's body: in the fighter group, with its health on a team.
func _fighter_at(at: Vector3, team: int) -> Damageable:
	var body := Node3D.new()
	add_child_autofree(body)
	body.add_to_group(LiquidHazards.FIGHTER_GROUP)
	body.global_position = at
	var damageable := Damageable.new()
	damageable.name = "Damageable"
	damageable.team = team
	damageable.max_health = 100.0
	body.add_child(damageable)
	damageable.health = damageable.max_health
	return damageable


class _DestroyedListener:
	extends Node
	var heard: Array = []

	func on_plant_destroyed(source: StringName, at: Vector3) -> void:
		heard.append([source, at])


func _stalk_height(plant: CropPlant) -> float:
	var shape: CollisionShape3D = plant.find_children("*", "CollisionShape3D", true, false)[0]
	return (shape.shape as CylinderShape3D).height
