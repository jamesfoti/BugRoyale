class_name BurrowFarm
extends Node
## Seeds and the plants grown from them in Burrow (Crops). Wild seeds lie about the map, by the
## garden's beds where there is a garden; a bug walking over one with nothing on its back picks
## it up, and R plants it in open ground under the sky. A plant grows over its days of the day
## cycle and then does its job: drops at dawn (food, its own seeds), clover's cover from the
## hornets, a cactus's thorns. None of it waits on the colony: seeds lie about, are carried
## (over the queen's egg when that is on the same back), planted and grown, and drop their food,
## whether or not the egg is ever set down. The mode (Burrow) makes one and hands it the day
## cycle, its team, the hornets' prey group and how to drop food; the farm's state goes into the
## mode's save. Decisions are the host's, as everywhere (Authority).

signal grown(plant: CropPlant)

const PLANT_ACTION: StringName = &"plant_seed"
## Wild seeds on a new map, and how many lie about at least after each dawn.
const START_SEEDS: int = 10
const LEAST_SEEDS: int = 5
## How far from the colony (or the queen's egg) wild seeds lie, and from a bed's side.
const WILD_REACH := Vector2(14.0, 70.0)
const BED_REACH := Vector2(2.5, 7.0)
## How far from a plant its drops land, and how many of its own seeds may lie near it before it
## drops no more.
const DROP_REACH := Vector2(2.5, 6.0)
const OWN_SEEDS_NEAR: int = 2
const OWN_SEEDS_RADIUS: float = 12.0
## Seconds between the looks for clover's cover and cactus's thorns, and the steepest ground a
## seed goes into.
const PULSE_SECONDS: float = 0.5
const MAX_SLOPE_DEGREES: float = 35.0
## A body hidden in clover is in this group instead of the hornets' prey group.
const COVER_GROUP: StringName = &"crop_cover"
## How far over a clover patch or a cactus's foot a body still counts as in it.
const REACH_UP: float = 4.0
## Seeds the map's own plants may leave in one frame (a blast clears dozens of grass tufts at
## once), and how many seeds may lie about before a destroyed plant of the map leaves none.
const DROPS_PER_FRAME: int = 3
const MOST_LYING: int = 40
## How far under a planted crop's foot its ground is looked for after a dig, and how many
## seeds a crop leaves when it is dug out: young, and grown.
const GROUND_PROBE: float = 0.3
const DUG_OUT_SEEDS := Vector2i(1, 2)

## The colony's team (thorns spare it) and the group hornets hunt in (clover hides bugs from it).
var team: int = 0
var prey_group: StringName = &"burrow_dwellers"
## Drops a piece of food for the colony at a spot (the mode's own; empty: no food).
var drop_food: Callable

var _mode: GameMode
var _cycle: DayCycle
var _plants: Array[CropPlant] = []
var _seeds: Array[CropSeed] = []
## Fighter id -> the seed on its back.
var _carried: Dictionary = {}
## Bodies taken out of the prey group by clover: body -> true.
var _hidden: Dictionary = {}
var _pulse: float = 0.0
## Damage from thorns comes from the colony's side, so the colony is spared and the kill is its.
var _thorns: Damageable
## The frame the last seed of a destroyed plant was dropped in, and how many were that frame.
var _drop_frame: int = -1
var _drops_in_frame: int = 0


## Starts the farm on a mode's map: a restored state's plants and seeds, or fresh wild seeds.
func begin(mode: GameMode, cycle: DayCycle, state: Dictionary) -> void:
	_mode = mode
	_cycle = cycle
	_thorns = Damageable.new()
	_thorns.team = team
	if _cycle != null:
		_cycle.dawn.connect(_on_dawn)
	add_to_group(Crops.DESTROYED_GROUP)
	add_to_group(FireSystem.FUEL_GROUP)
	var terrain: ChunkedTerrainWorld = _mode.map.editable_terrain() if _mode.map != null else null
	if terrain != null:
		terrain.brush_applied.connect(_on_brush_applied)
	if state.has("seeds") or state.has("plants"):
		_restore(state)
	else:
		_scatter_wild(START_SEEDS)


func _exit_tree() -> void:
	if _thorns != null:
		_thorns.free()
		_thorns = null


func plants() -> Array[CropPlant]:
	return _plants


# --- Fire (FireSystem) ---------------------------------------------------------------------------


func fuel_name() -> String:
	return "farm"


func is_fuel_ready() -> bool:
	return true


## The crops whose flame would reach within `reach` of a point: a flame as wide as a quarter of
## the plant's height (or its stalk), keyed by the plant's instance id.
func fuel_near(at: Vector3, reach: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for crop_plant: CropPlant in _plants:
		if not is_instance_valid(crop_plant):
			continue
		var info: Dictionary = Crops.info(crop_plant.kind)
		var size: float = (
			maxf(float(info["radius"]), float(info["height"]) * 0.25)
			* maxf(crop_plant.size_share(), 0.2)
		)
		var centre: Vector3 = crop_plant.centre()
		if centre.distance_to(at) <= reach + size:
			found.append({"key": crop_plant.get_instance_id(), "at": centre, "size": size})
	return found


## A crop that catches burns down (the host's to decide, as every crop's end is).
func burn_fuel(key: Variant) -> void:
	if not Authority.is_host() or _mode == null or _mode.match_over:
		return
	for crop_plant: CropPlant in _plants:
		if is_instance_valid(crop_plant) and crop_plant.get_instance_id() == key:
			destroy(crop_plant, true)
			return


## Burnt crops are gone from the farm's own state: nothing more to save.
func burnt_fuel() -> Array:
	return []


func seeds() -> Array[CropSeed]:
	return _seeds


## The seed on a fighter's back, or null.
func seed_of(fighter: Fighter) -> CropSeed:
	if fighter == null:
		return null
	return _carried.get(fighter.id) as CropSeed


## A line for the status bar while the local player carries a seed.
func status_hint(fighter: Fighter) -> String:
	var carried_seed: CropSeed = seed_of(fighter)
	if carried_seed == null:
		return ""
	return "  ·  %s: R to plant" % Crops.seed_name(carried_seed.kind).capitalize()


# --- Each frame ----------------------------------------------------------------------------------


func _process(_delta: float) -> void:
	if _mode == null or _mode.local_fighter == null:
		return
	if Input.is_action_just_pressed(PLANT_ACTION):
		request_plant(_mode.local_fighter)


func _physics_process(delta: float) -> void:
	if _mode == null or _mode.match_over or not Authority.is_host():
		return
	_drop_from_the_fallen()
	for plant: CropPlant in _plants.duplicate():
		if is_instance_valid(plant) and plant.grow(delta * DayCycle.speed):
			_mode.announce(
				(
					"Your %s has grown: %s."
					% [Crops.name_of(plant.kind), Crops.info(plant.kind)["job"]]
				),
				4.0
			)
			grown.emit(plant)
	_pulse += delta
	if _pulse < PULSE_SECONDS:
		return
	_pulse = 0.0
	for crop_seed: CropSeed in _seeds.duplicate():
		if is_instance_valid(crop_seed):
			for body: FighterBody in crop_seed.bodies_on_it():
				_on_seed_touched(crop_seed, body)
	_update_cover()
	_prick()


# --- Seeds ---------------------------------------------------------------------------------------


func _spawn_seed(at_ground: Vector3, kind: Crops.Kind) -> CropSeed:
	var up: Vector3 = _up_at(at_ground)
	var crop_seed: CropSeed = CropSeed.spawn(
		_mode.get_parent(), at_ground + up * CropSeed.REST_HEIGHT, kind, up
	)
	crop_seed.touched.connect(_on_seed_touched)
	_seeds.append(crop_seed)
	return crop_seed


func _on_seed_touched(crop_seed: CropSeed, body: FighterBody) -> void:
	if not Authority.is_host() or _mode == null or _mode.match_over or crop_seed.is_carried():
		return
	var fighter: Fighter = _mode.fighter_by_id(body.fighter_id)
	if fighter == null or not fighter.is_alive() or not _mode.humans().has(fighter):
		return
	if _carried.has(fighter.id):
		return
	crop_seed.carried_by(fighter)
	crop_seed.stacked = _has_the_egg(fighter)
	_carried[fighter.id] = crop_seed
	_mode.announce_to(
		fighter,
		(
			"%s on your back. R: plant it in open ground (%s)."
			% [Crops.seed_name(crop_seed.kind).capitalize(), Crops.info(crop_seed.kind)["job"]]
		),
		4.0
	)


## Whether the queen's egg rides on a fighter's back too (a seed then rides on top of it).
func _has_the_egg(fighter: Fighter) -> bool:
	var queen: QueenAnt = _mode.get("queen") as QueenAnt if _mode != null else null
	return (
		queen != null
		and is_instance_valid(queen)
		and queen.state == QueenAnt.State.CARRIED
		and queen.bearer == fighter
	)


## A seed on a fallen bug's back lands where it fell; one on a living back rides over the egg
## while the egg is there too.
func _drop_from_the_fallen() -> void:
	for fighter_id: int in _carried.keys():
		var crop_seed: CropSeed = _carried[fighter_id]
		var fighter: Fighter = crop_seed.bearer
		if fighter != null and fighter.is_valid() and fighter.is_alive():
			crop_seed.stacked = _has_the_egg(fighter)
			continue
		_carried.erase(fighter_id)
		var at: Vector3 = crop_seed.global_position
		if _mode.map != null:
			var ground: Dictionary = _mode.map.ground_below(at, 8.0)
			if not ground.is_empty():
				at = ground.position
		crop_seed.set_down(at)


## Wild seeds: by the garden's beds where there is a garden, else about the burrow (or the
## players, where there is none).
func _scatter_wild(count: int) -> void:
	if _mode == null or _mode.map == null:
		return
	var garden: GardenBuilder = get_tree().get_first_node_in_group("garden") as GardenBuilder
	var beds: Array[Dictionary] = []
	if garden != null:
		beds = garden.bed_footprints()
	for index: int in count:
		for attempt: int in 6:
			var spot: Vector3 = (
				_beside_a_bed(beds)
				if not beds.is_empty() and index % 2 == 0
				else _near_the_colony()
			)
			if spot == Vector3.INF or _mode.map.is_underwater(spot + _up_at(spot) * 0.3):
				continue
			var kinds: Array[Crops.Kind] = Crops.wild_kinds(_land_at(spot))
			_spawn_seed(spot, kinds[randi() % kinds.size()])
			break


## Where wild seeds gather round: the burrow's entrance, else a living player, else the map's
## middle.
func _anchor() -> Vector3:
	var home: Variant = _mode.get("home")
	if home is Vector3 and home != Vector3.INF:
		return home
	for human: Fighter in _mode.humans():
		if human.is_valid() and human.is_alive():
			return human.get_position()
	return _mode.map.center()


## A spot on the ground about the burrow (or the players), or INF.
func _near_the_colony() -> Vector3:
	var point: Vector3 = _mode.map.ground_point_near(_anchor(), WILD_REACH.x, WILD_REACH.y, 0.0)
	return point


## A spot on the ground a few metres out from a bed's side, or INF.
func _beside_a_bed(beds: Array[Dictionary]) -> Vector3:
	var bed: Dictionary = beds[randi() % beds.size()]
	var along_z: bool = bool(bed["along_z"])
	var along: Vector3 = Vector3.BACK if along_z else Vector3.RIGHT
	var across: Vector3 = Vector3.RIGHT if along_z else Vector3.BACK
	var length: float = float(bed["length"])
	var width: float = float(bed["width"])
	var out: float = width * 0.5 + randf_range(BED_REACH.x, BED_REACH.y)
	var column: Vector3 = (
		(bed["center"] as Vector3)
		+ along * randf_range(-length * 0.5, length * 0.5)
		+ across * out * (1.0 if randf() < 0.5 else -1.0)
	)
	# Through ground_point_near: where the ground's collision is not in yet it reads the
	# terrain's own heights.
	return _mode.map.ground_point_near(column, 0.0, 0.5, 0.0)


## The land kind at a spot ("" where the map has none).
func _land_at(spot: Vector3) -> String:
	if _mode == null or _mode.map == null:
		return ""
	var terrain: ChunkedTerrainWorld = _mode.map.editable_terrain()
	if terrain == null or not terrain.has_method("_get_bake_density"):
		return ""
	var density: WorldDensity = terrain._get_bake_density()
	if density == null:
		return ""
	return str(density.land_biome(spot.x, spot.z).get("name", ""))


func _up_at(spot: Vector3) -> Vector3:
	return _mode.map.up_at(spot) if _mode != null and _mode.map != null else Vector3.UP


## How many seeds of a kind lie near a point.
func _seeds_near(at: Vector3, kind: Crops.Kind) -> int:
	var count: int = 0
	for crop_seed: CropSeed in _seeds:
		if (
			is_instance_valid(crop_seed)
			and not crop_seed.is_carried()
			and crop_seed.kind == kind
			and crop_seed.global_position.distance_to(at) < OWN_SEEDS_RADIUS
		):
			count += 1
	return count


func _lying_seeds() -> int:
	var count: int = 0
	for crop_seed: CropSeed in _seeds:
		if is_instance_valid(crop_seed) and not crop_seed.is_carried():
			count += 1
	return count


# --- Planting ------------------------------------------------------------------------------------


## Plants the seed on a fighter's back where it stands. False (and the fighter is told why)
## when it has none or the ground there will not take it.
func request_plant(fighter: Fighter) -> bool:
	if not Authority.is_host() or _mode == null or _mode.match_over or fighter == null:
		return false
	var crop_seed: CropSeed = seed_of(fighter)
	if crop_seed == null:
		_mode.announce_to(fighter, "Nothing to plant: walk over a seed to pick it up.", 2.5)
		return false
	var spot: Dictionary = plant_spot(fighter.get_position(), crop_seed.kind)
	if spot.has("problem"):
		_mode.announce_to(fighter, str(spot["problem"]), 2.5)
		return false
	_carried.erase(fighter.id)
	_seeds.erase(crop_seed)
	crop_seed.queue_free()
	plant(crop_seed.kind, spot["position"])
	_mode.announce_to(
		fighter,
		(
			"%s planted. In %s: %s."
			% [
				Crops.name_of(crop_seed.kind).capitalize(),
				_days_text(float(Crops.info(crop_seed.kind)["days"])),
				Crops.info(crop_seed.kind)["job"]
			]
		),
		4.0
	)
	return true


## Where a seed of a kind would go in at a bug's feet: {"position"} on open ground (the
## terrain's own, under the sky, level enough, dry, clear of other plants) or {"problem"}.
func plant_spot(feet: Vector3, kind: Crops.Kind) -> Dictionary:
	var up: Vector3 = _up_at(feet)
	var from: Vector3 = feet + up * 0.8
	var query := PhysicsRayQueryParameters3D.create(from, feet - up * 3.0, MapInfo.TERRAIN_LAYER)
	var hit: Dictionary = _mode.get_viewport().world_3d.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return {"problem": "Plant it in the ground: stand on the dirt."}
	var at: Vector3 = hit["position"]
	if (hit["normal"] as Vector3).dot(up) < cos(deg_to_rad(MAX_SLOPE_DEGREES)):
		return {"problem": "Too steep to plant here."}
	if _mode.map.is_underwater(at + up * 0.3):
		return {"problem": "Not under water."}
	if _mode.map.is_under_ground(at, 25.0):
		return {"problem": "Plants need the open sky."}
	var crowd: Node3D = Crops.crowding(kind, at, _plants)
	if crowd != null:
		var room: float = maxf(
			float(Crops.info(kind)["spacing"]), float(Crops.info(crowd.get("kind"))["spacing"])
		)
		return {
			"problem":
			"Too close to the %s: give it %d m." % [Crops.name_of(crowd.get("kind")), ceili(room)]
		}
	return {"position": at}


## A plant of a kind at a spot on the ground, just planted.
func plant(kind: Crops.Kind, at: Vector3) -> CropPlant:
	var crop_plant: CropPlant = CropPlant.spawn(_mode.get_parent(), at, kind, _up_at(at))
	_plants.append(crop_plant)
	return crop_plant


static func _days_text(days: float) -> String:
	return "a day" if is_equal_approx(days, 1.0) else "%d days" % roundi(days)


# --- Dawn ----------------------------------------------------------------------------------------


func _on_dawn() -> void:
	if not Authority.is_host() or _mode == null or _mode.match_over:
		return
	for crop_plant: CropPlant in _plants.duplicate():
		if is_instance_valid(crop_plant) and crop_plant.is_grown():
			crop_plant.dawns_grown += 1
			_morning(crop_plant)
	if _lying_seeds() < LEAST_SEEDS:
		_scatter_wild(LEAST_SEEDS - _lying_seeds())


## What a grown plant gives at dawn: food, its own seeds, and a pumpkin spent its last.
func _morning(crop_plant: CropPlant) -> void:
	var info: Dictionary = Crops.info(crop_plant.kind)
	var food: int = int(info["food"])
	if int(info["store"]) > 0:
		food = mini(food, crop_plant.store)
		crop_plant.store -= food
	for piece: int in food:
		_drop_food_near(crop_plant)
	var every: int = int(info["seed_every"])
	if (
		every > 0
		and crop_plant.dawns_grown % every == 0
		and _seeds_near(crop_plant.global_position, crop_plant.kind) < OWN_SEEDS_NEAR
	):
		_drop_seed_near(crop_plant, crop_plant.kind)
	if int(info["store"]) > 0 and crop_plant.store <= 0:
		for index: int in int(info["spent_seeds"]):
			_drop_seed_near(crop_plant, crop_plant.kind)
		_mode.announce(
			"The %s is eaten through; it left its seeds." % Crops.name_of(crop_plant.kind), 3.0
		)
		_plants.erase(crop_plant)
		crop_plant.queue_free()


func _drop_spot(crop_plant: CropPlant) -> Vector3:
	var reach: float = float(Crops.info(crop_plant.kind)["radius"])
	return _mode.map.ground_point_near(
		crop_plant.global_position, reach + DROP_REACH.x, reach + DROP_REACH.y, 0.0
	)


func _drop_food_near(crop_plant: CropPlant) -> void:
	if not drop_food.is_valid():
		return
	var spot: Vector3 = _drop_spot(crop_plant)
	drop_food.call(spot + _up_at(spot) * ForageMaterial.REST_HEIGHT)


func _drop_seed_near(crop_plant: CropPlant, kind: Crops.Kind) -> void:
	_spawn_seed(_drop_spot(crop_plant), kind)


# --- Destroyed plants ----------------------------------------------------------------------------


## A plant of the map was destroyed (Crops.report_destroyed): it may leave a seed of its kin
## where it stood.
func on_plant_destroyed(source: StringName, at: Vector3) -> void:
	if not Authority.is_host() or _mode == null or _mode.match_over:
		return
	if not Crops.SOURCES.has(source) or randf() >= float(Crops.SOURCES[source]["chance"]):
		return
	var frame: int = Engine.get_process_frames()
	if frame != _drop_frame:
		_drop_frame = frame
		_drops_in_frame = 0
	if _drops_in_frame >= DROPS_PER_FRAME or _lying_seeds() >= MOST_LYING:
		return
	_drops_in_frame += 1
	_drop_seed_at(at, Crops.source_seed(source, _land_at(at)))


## A planted crop whose ground a dig or a blast took is destroyed, and leaves its seeds.
func _on_brush_applied(world_position: Vector3, radius: float) -> void:
	if not Authority.is_host() or _mode == null or _mode.match_over:
		return
	var terrain: ChunkedTerrainWorld = _mode.map.editable_terrain()
	if terrain == null:
		return
	for crop_plant: CropPlant in _plants.duplicate():
		if not is_instance_valid(crop_plant):
			continue
		var foot: Vector3 = crop_plant.global_position
		if foot.distance_to(world_position) > radius + 1.0:
			continue
		if terrain.is_solid_at(foot - crop_plant.up * GROUND_PROBE):
			continue
		destroy(crop_plant)


## Destroys a planted crop (dug out, blasted, or burnt): it leaves its seeds where it stood
## (more once grown).
func destroy(crop_plant: CropPlant, burnt: bool = false) -> void:
	var count: int = DUG_OUT_SEEDS.y if crop_plant.is_grown() else DUG_OUT_SEEDS.x
	for index: int in count:
		var beside := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
		_drop_seed_at(crop_plant.global_position + beside, crop_plant.kind)
	_mode.announce(
		(
			"A %s %s; it left %s."
			% [
				Crops.name_of(crop_plant.kind),
				"burnt down" if burnt else "was destroyed",
				"its seeds" if count > 1 else "a seed"
			]
		),
		3.0
	)
	_plants.erase(crop_plant)
	crop_plant.queue_free()


## A seed set down where a plant stood: it drops onto whatever ground is under it now.
func _drop_seed_at(at: Vector3, kind: Crops.Kind) -> void:
	var crop_seed: CropSeed = _spawn_seed(at, kind)
	crop_seed.set_down(at)


# --- Clover and cactus ---------------------------------------------------------------------------


## Bugs in a grown clover patch leave the hornets' prey group while they are in it.
func _update_cover() -> void:
	var patches: Array[CropPlant] = _grown()
	var candidates: Array[Node] = get_tree().get_nodes_in_group(prey_group)
	for body: Node in _hidden.keys():
		if is_instance_valid(body) and not candidates.has(body):
			candidates.append(body)
	for node: Node in candidates:
		var body: Node3D = node as Node3D
		if body == null or body is QueenAnt:
			continue
		var inside: bool = _in_cover(body.global_position, patches)
		if inside and body.is_in_group(prey_group):
			body.remove_from_group(prey_group)
			body.add_to_group(COVER_GROUP)
			_hidden[body] = true
		elif not inside and _hidden.has(body):
			_hidden.erase(body)
			body.remove_from_group(COVER_GROUP)
			body.add_to_group(prey_group)
	for body: Node in _hidden.keys():
		if not is_instance_valid(body):
			_hidden.erase(body)


## Whether a point is in a grown plant's cover.
func _in_cover(at: Vector3, patches: Array[CropPlant]) -> bool:
	for crop_plant: CropPlant in patches:
		var radius: float = float(Crops.info(crop_plant.kind)["cover"])
		if radius > 0.0 and _within(crop_plant, at, radius):
			return true
	return false


## Grown cactuses prick every enemy at their feet.
func _prick() -> void:
	for crop_plant: CropPlant in _grown():
		var info: Dictionary = Crops.info(crop_plant.kind)
		var radius: float = float(info["thorns"])
		if radius <= 0.0:
			continue
		for node: Node in get_tree().get_nodes_in_group(LiquidHazards.FIGHTER_GROUP):
			var body: Node3D = node as Node3D
			if body == null or not _within(crop_plant, body.global_position, radius):
				continue
			var damageable: Damageable = body.get_node_or_null("Damageable") as Damageable
			if damageable == null or not damageable.is_alive() or damageable.team == team:
				continue
			damageable.apply_damage(float(info["thorn_damage"]) * PULSE_SECONDS, _thorns)


func _grown() -> Array[CropPlant]:
	var out: Array[CropPlant] = []
	for crop_plant: CropPlant in _plants:
		if is_instance_valid(crop_plant) and crop_plant.is_grown():
			out.append(crop_plant)
	return out


## Whether a point is within a radius of a plant's foot across, and over it up to its reach.
func _within(crop_plant: CropPlant, at: Vector3, radius: float) -> bool:
	var offset: Vector3 = at - crop_plant.global_position
	var rise: float = offset.dot(crop_plant.up)
	var across: Vector3 = offset - crop_plant.up * rise
	return across.length() <= radius and rise >= -1.0 and rise <= REACH_UP + 1.0


# --- Saving --------------------------------------------------------------------------------------


## The plants and the seeds as plain data for the mode's save (a seed on a back lies where its
## bearer stands).
func export_state() -> Dictionary:
	var plant_states: Array = []
	for crop_plant: CropPlant in _plants:
		if not is_instance_valid(crop_plant):
			continue
		(
			plant_states
			. append(
				{
					"kind": int(crop_plant.kind),
					"at": _saved_position(crop_plant),
					"growth": crop_plant.growth,
					"dawns": crop_plant.dawns_grown,
					"store": crop_plant.store,
				}
			)
		)
	var seed_states: Array = []
	for crop_seed: CropSeed in _seeds:
		if not is_instance_valid(crop_seed):
			continue
		var at: Vector3 = _saved_position(crop_seed) - crop_seed.up * CropSeed.REST_HEIGHT
		if crop_seed.is_carried() and crop_seed.bearer.is_valid():
			at = crop_seed.bearer.get_position()
		seed_states.append({"kind": int(crop_seed.kind), "at": at})
	return {"plants": plant_states, "seeds": seed_states}


## Where a plant or seed stands, also while the map is being freed on quit: then it may already be
## out of the tree, and its place under the map's root is the same spot.
func _saved_position(node: Node3D) -> Vector3:
	return node.global_position if node.is_inside_tree() else node.position


func _restore(state: Dictionary) -> void:
	for entry: Variant in state.get("plants", []):
		var data: Dictionary = entry as Dictionary
		var kind: Crops.Kind = int(data.get("kind", 0)) as Crops.Kind
		var crop_plant: CropPlant = plant(kind, data.get("at", Vector3.ZERO))
		crop_plant.set_growth(float(data.get("growth", 0.0)))
		crop_plant.dawns_grown = int(data.get("dawns", 0))
		crop_plant.store = int(data.get("store", crop_plant.store))
	for entry: Variant in state.get("seeds", []):
		var data: Dictionary = entry as Dictionary
		_spawn_seed(data.get("at", Vector3.ZERO), int(data.get("kind", 0)) as Crops.Kind)
