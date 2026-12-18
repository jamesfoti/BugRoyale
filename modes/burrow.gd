extends GameMode
## Burrow: survival on a map that keeps what is dug into it, played from the ground as the colony's
## soldier. It opens with you alone, the queen still in her egg (a big egg with a crown) riding on
## your back while you fight as usual. Wherever you choose, on fairly level ground, you set it down
## for good (found_colony, G). Then it wants feeding: bring six food to it and it hatches at the
## next dawn (or the first dawn after it has them), and from then on the queen lays, an egg a day
## from the food. There are no workers until her first egg hatches. Nothing is dug for her: in the
## open she is the hornets' prey, egg or queen, and under earth (a burrow you dug first, or one you
## dig over her) she is out of their reach and mends. Fall with the egg and it lies where you fell
## until a bug picks it up again. Days are for digging (a carve pays out what it removed, building
## with the pickaxe spends it) and for food: crumbs, seeds and sugar lie about the surface, you
## carry them to where the egg was set down, and once there are workers they do too, one at a time.
## None of that waits on the egg being set down: food lies about from the first day, round the
## egg (or whoever carries it) until there is an entrance, with its spiders and the raiders.
## Every six food the hatched queen lays an egg, one a day, which lies by her and hatches a worker
## at the next dawn if it is still there. The colony can only be as big as the room dug for it: four
## to start with, plus one more for every forty cubic metres dug below the surface once it is
## founded. Hornets hunt by day and by night: a few now and then through the day, more when the
## colony is loud, and more often after dark. They drift about the colony's patch and only dive at a
## bug that comes close; a forager carrying food is what they want most. Nights belong to the map
## besides: husks (bugs the fungus took) shambling for the burrow, and from the second night a
## raiding party of black ants from a rival colony, all gone at dawn. Days have their own danger:
## trapdoor spiders lurk where the food lies, more of them as the days
## pass, and strike at whatever comes near, gone to ground at dusk. The other bugs of the map
## (Bestiary) keep their own hours once the colony is founded: by day mantises lurk among the
## food and leap at what comes near, with butterflies over the lurkers mending them; after dark
## cockroaches and centipedes come for the burrow, moths go for whoever carries a lit torch,
## and from the fourth night a beetle rams its way in. A worker that falls is gone for
## good, and its food lies where it fell; you are back at the burrow after a few seconds. A
## mouse (Mouse) lives in a nest at the foot of the house: asleep there by day, out at night for
## the food lying about and then the colony's store at the entrance, which it nibbles until it
## has had its fill. Hurt enough it runs home; cornered at the nest it fights; killed, it is a
## feast of food where it fell, and another moves in a few nights later. The other giants
## (BurrowGiants): a rat in the crawlspace and a frog on the yard's water live here; a robin and
## the house cat visit by day, a mole digs in toward the queen by night. The burrow
## is saved to disk with the ground it stands in (WorldSave) and is there, as left, next time. If
## the queen dies the colony is over.

enum Carry { NOBODY, YOU }

const MODE_ID: String = "burrow"
const TEAM: int = 0
const ENEMY_TEAM: int = 99
const PREY_GROUP: StringName = &"burrow_dwellers"
## A bug carrying food: the hornets' favourite.
const LADEN_GROUP: StringName = &"burrow_laden"
## The word to set the queen's egg down for good.
const FOUND_ACTION: StringName = &"found_colony"
## How far round the spot the ground is looked at for being level enough for the egg.
const EGG_FOOTING: float = 0.5

## Everything from here down is tuned from the editor: open modes/burrow.tscn, select the
## root and change what you like. These are the defaults; the scene saves only what differs.
@export_group("Match")
## Seconds a fallen soldier waits before it is back at the burrow, and how often the world is
## saved to disk.
@export var respawn_seconds: float = 4.0
@export var autosave_seconds: float = 30.0
@export_group("Hornets")
## Hornets come this often through a night (the director's finale timer), and this often
## through a day when nothing has stirred them (the director's lull), at this share of a
## night's number. Kept small for now: a few hornets, not a horde.
@export var night_horde_seconds: float = 90.0
@export var day_horde_seconds: float = 150.0
@export var day_horde_share: float = 0.5
## The first hornets of a day are out this soon after dawn (or the start), not a whole lull
## later.
@export var first_hornets_seconds: float = 40.0
## How many hornets a horde brings on the first night, how many more each night, and the most.
@export var horde_base: int = 2
@export var horde_growth: int = 1
@export var horde_max: int = 6
## How a Burrow hornet behaves, gentler than the director's defaults: it dives only at a bug
## within this distance, pulled this hard, at this speed, stinging for this much this often.
@export var hornet_detection: float = 14.0
@export var hornet_attack_weight: float = 1.4
@export var hornet_attack_speed: float = 14.0
@export var hornet_sting: float = 5.0
@export var hornet_sting_seconds: float = 2.0
@export_group("Husks")
## A husk's pace as a share of a soldier's, the most up at once, and how many come with each
## horde after dark.
@export var husk_speed: float = 0.8
@export var max_husks: int = 14
@export var husks_per_horde: int = 2
## Enemies set out at least this far from the burrow.
@export var spawn_min_distance: float = 30.0
@export_group("Raiders")
## The rival colony's raiders: from which night they come, how many on that night, how many
## more each night after, and the most at once. They come for the entrance with the colony's
## own guns.
@export var raiders_from_night: int = 2
@export var raider_base: int = 3
@export var raider_growth: int = 1
@export var raider_max: int = 10
@export_group("Spiders")
## Trapdoor spiders: from which day they lurk (one more every other day after), the most at
## once, how far off one notices a bug (it sits still at its spot until then), and its bite:
## an ambusher that lunges at what comes close, not the class's sniper rifle, so a forager
## that keeps its distance lives.
@export var spiders_from_day: int = 1
@export var spider_max: int = 4
@export var spider_detection: float = 8.0
@export var spider_bite_damage: float = 18.0
@export var spider_bite_cooldown: float = 1.5
@export var spider_bite_range: float = 2.5
@export_group("Prowlers")
## The other bugs of the map (mantises and butterflies by day; cockroaches, centipedes, moths
## and beetles by night): which come when, and how many, is the Bestiary's schedule; this
## multiplies every number in it (0 for none).
@export_range(0.0, 4.0, 0.05) var prowler_scale: float = 1.0
@export_group("Colony")
## The colony: the food the queen's egg must have to hatch at dawn, how many workers it has
## room for before any digging, and a worker's share of a soldier's pace. The rest is the
## brood's arithmetic (ColonyBrood): food per egg, eggs a day at most, and the room dug below
## the surface that each worker past the first ones needs.
@export var queen_food: int = ColonyBrood.QUEEN_FOOD
@export var starting_workers: int = ColonyBrood.STARTING_WORKERS
@export var worker_speed: float = 0.8
@export var food_per_egg: int = ColonyBrood.FOOD_PER_EGG
@export var eggs_per_day: int = ColonyBrood.EGGS_PER_DAY
@export var room_per_worker_m3: float = ColonyBrood.ROOM_PER_WORKER_M3
@export_group("Founding")
## A bug this close to the queen's egg on the ground picks it up, and this often the mode looks
## whether earth stands over her.
@export var pickup_radius: float = 1.6
@export var shelter_check_seconds: float = 0.5
## The steepest ground the egg may be set down on, in degrees from level: the ground under it
## and EGG_FOOTING metres round it must all be at most this steep.
@export_range(5.0, 60.0) var egg_max_slope_degrees: float = 25.0
@export_group("Food")
## Food: how many pieces lie on the surface at most (topped up at founding and every dawn),
## how near the entrance they start, how far out the workers forage on the first day and how
## much farther each day survived, how often the workers think about it, how close to the
## entrance a bug must come to hand its food in, how much a soldier can carry at once (a
## worker carries one), and the pace of a laden worker.
@export var food_on_map: int = 12
@export var food_min_distance: float = 12.0
@export var first_day_forage_radius: float = 35.0
@export var forage_radius_per_day: float = 10.0
@export var forage_think_seconds: float = 0.5
@export var deliver_radius: float = 3.5
@export var soldier_carry: int = 3
@export var laden_speed: float = 0.75
@export_group("Mouse")
## The mouse: whether one lives here, how many pieces of food it eats in a night, how much food
## it leaves when killed, and how many nights its nest stands empty before another moves in.
@export var mouse_enabled: bool = true
@export var mouse_appetite: int = Mouse.APPETITE
@export var mouse_feast: int = 18
@export var mouse_return_nights: int = 2
## How far its nest sits inside the yard from the house's wall.
@export var mouse_nest_inset: float = 10.0
@export_group("Giants")
## Which of the other giants (BurrowGiants) live here and visit.
@export var rat_enabled: bool = true
@export var frog_enabled: bool = true
@export var mole_enabled: bool = true
@export var robin_enabled: bool = true
@export var cat_enabled: bool = true
@export_group("Eggs")
## Eggs lie this far from the queen on the chamber floor. (How many hornet hits one takes is
## AntEgg.MAX_HEALTH.)
@export var egg_spread: float = 1.4
@export_group("")

var cycle: DayCycle
## Rain and storms over the world (Weather), and its pools while it is not running.
var weather: Weather
var weather_state: Dictionary = {}
## What burnt (FireSystem), kept for the save while the fire system is not there.
var fire_state: Dictionary = {}
var director: HordeDirector
var stock: MaterialStock = MaterialStock.new()
var brood: ColonyBrood = ColonyBrood.new()
## Seeds and the plants grown from them (BurrowFarm), and its state while it is not running.
var farm: BurrowFarm
var farm_state: Dictionary = {}
## The burrow's entrance (where the queen's egg was set down), once the colony is founded; INF
## before.
var home: Vector3 = Vector3.INF
var founded: bool = false
## Nights survived so far; the day shown is one more.
var nights: int = 0
var deaths: int = 0
var swatted: int = 0
var husks_down: int = 0
## Seconds into the day cycle, mirrored from the clock for the snapshot and the status line.
var time: float = DayCycle.DAY_SECONDS * 0.25
var play_seconds: float = 0.0
## Enemies still up, as last counted by the host.
var husks_left: int = 0
var hornets_left: int = 0
var raiders_left: int = 0
var spiders_left: int = 0
var prowlers_left: int = 0
## The queen as the host last saw her, for the snapshot, the status line and the save: where
## she is (before the founding: wherever her egg is; after: the spot it was set down on), her
## state, her health, whether somebody carries the egg and how many workers are up.
var queen_position: Vector3 = Vector3.INF
var queen_state: int = QueenAnt.State.CARRIED
var queen_health: float = QueenAnt.MAX_HEALTH
var queen_carry: int = Carry.YOU
var workers_alive: int = 0
## Food in hand, by fighter id (a worker carries one at most).
var carried: Dictionary = {}
## The mouse's nest (INF before it is placed), its health as last seen, and how many more dusks
## its nest stands empty (0: a mouse lives there).
var mouse_nest: Vector3 = Vector3.INF
var mouse_health: float = Mouse.MAX_HEALTH
var mouse_away: int = 0
## The other giants (BurrowGiants), and their state while they are not running.
var giants: BurrowGiants
var giants_state: Dictionary = {}

var queen: QueenAnt

var _map_id: String = ""
var _dwellers: Array[Fighter] = []
var _workers: Array[Fighter] = []
var _husks: Array[Fighter] = []
var _raiders: Array[Fighter] = []
var _spiders: Array[Fighter] = []
## The Bestiary's bugs, alive and spent, by kind (kind -> Array[Fighter]).
var _prowlers: Dictionary = {}
## Fighter -> seconds until it is back at the burrow.
var _respawn_timers: Dictionary = {}
var _home_beacon: Beacon
var _autosave_left: float = 0.0
var _restored: bool = false
## The bug carrying the queen's egg (null when it lies on the ground or is set down).
var _bearer: Fighter
var _shelter_timer: float = 0.0
## Food on the map that a worker has set out for (material -> fighter id), and the think timer.
var _claims: Dictionary = {}
var _forage_timer: float = 0.0
var _eggs: Array[AntEgg] = []
var _mouse: Mouse
## The mouse's nest as drawn here: the host builds it with the mouse, a client from mouse_nest.
var _mouse_nest_node: Node3D
## When the mouse was last announced at the store (play_seconds), so it is not every bite.
var _mouse_told: float = -INF


## The editor's numbers reach the brood and the counters here: an exported value is set after the
## script's own initialisers ran, so nothing above may be copied from one until now.
func _ready() -> void:
	super()
	brood.starting_workers = starting_workers
	brood.queen_food = queen_food
	brood.food_per_egg = food_per_egg
	brood.eggs_per_day = eggs_per_day
	brood.room_per_worker_m3 = room_per_worker_m3
	_autosave_left = autosave_seconds


# --- Deciding ---------------------------------------------------------------------------------


func _start_match() -> void:
	_map_id = ModeCatalog.map_id_for_scene(LoadingScreen.current_scene_path)
	var terrain: ChunkedTerrainWorld = map.editable_terrain()
	cycle = DayCycle.new()
	cycle.name = "DayCycle"
	add_child(cycle)
	cycle.attach(get_parent())
	cycle.set_time(time)
	cycle.dusk.connect(_on_dusk)
	cycle.dawn.connect(_on_dawn)
	weather = Weather.new()
	weather.name = "Weather"
	weather.pours = Authority.is_host()
	add_child(weather)
	var garden: Node = get_tree().get_first_node_in_group(&"garden")
	weather.setup(
		map,
		cycle,
		LoadingScreen.last_terrain_seed,
		float(garden.get("structure_scale")) if garden != null else 80.0
	)
	weather.rain_began.connect(_on_rain_began)
	weather.rain_ended.connect(_on_rain_ended)

	var saved: Dictionary = WorldSave.load_world(MODE_ID, _map_id)
	if saved.is_empty():
		# In the open: the backyard's yard, not the dark under the house.
		queen_position = map.random_surface_point(0.0, 0.0, -INF, map.open_area)
	else:
		_restored = true
		_apply_state(saved.get("mode", {}))
		if terrain != null:
			terrain.import_edit_state(saved.get("terrain", {}))
	var anchor: Vector3 = home if founded else queen_position
	for human: Fighter in humans():
		human.set_team(TEAM)
		human.body.add_to_group(PREY_GROUP)
		_dwellers.append(human)
		carried[human.id] = 0
		# Straight onto the saved spot: the restored ground's collision is still being rebuilt,
		# so a probe for the floor here would find yesterday's.
		human.respawn_at(anchor + map.up_at(anchor) * 1.0)
	stock.attach(terrain)
	if terrain != null:
		terrain.edit_applied.connect(_on_edit_applied)
	_spawn_queen(anchor)
	if founded:
		_spawn_workers(anchor)
		for _index: int in brood.eggs:
			_place_egg()
	_scatter_food()
	_settle_mouse()
	_settle_giants()
	farm = BurrowFarm.new()
	farm.name = "BurrowFarm"
	farm.team = TEAM
	farm.prey_group = PREY_GROUP
	farm.drop_food = drop_food
	add_child(farm)
	farm.begin(self, cycle, farm_state)

	director = HordeDirector.new()
	director.name = "HordeDirector"
	director.setup(map, get_parent(), PREY_GROUP, ENEMY_TEAM)
	director.lull_seconds = day_horde_seconds
	director.lull_share = day_horde_share
	director.finale_seconds = night_horde_seconds
	director.horde_base = horde_base
	director.horde_growth = horde_growth
	director.horde_max = horde_max
	director.hordes = nights
	add_child(director)
	for dweller: Fighter in _dwellers:
		director.listen_to(dweller)
	director.listen_to_terrain()
	director.build_horde_flock()
	var flock: BirdFlock = director.horde_flock()
	flock.lure_group = LADEN_GROUP
	flock.attack_detection_radius = hornet_detection
	flock.attack_weight = hornet_attack_weight
	flock.max_attack_speed = hornet_attack_speed
	flock.attack_damage = hornet_sting
	flock.attack_cooldown = hornet_sting_seconds
	flock.bird_died.connect(func(_bird: Bird) -> void: swatted += 1)
	director.horde_sent.connect(_on_horde_sent)
	if cycle.is_night():
		director.start_finale()
	else:
		director.hasten_lull(first_hornets_seconds)
		_send_day_spiders()
	if founded:
		_send_prowlers(cycle.is_night())
	for dweller: Fighter in _dwellers:
		StatusEffects.on(dweller.body).afflicted.connect(_on_afflicted.bind(dweller))
	if _restored and founded:
		announce(
			(
				"Burrow\nWelcome back: day %d, %s. The ground is as you left it."
				% [nights + 1, "night is on" if cycle.is_night() else "the sun is up"]
			),
			6.0
		)
	elif _restored:
		announce(
			"Burrow\nThe queen's egg is still to be set down. Choose the spot and press G.", 6.0
		)
	else:
		announce(
			(
				"Burrow\nThe queen's egg is on your back. Choose where the colony starts, on "
				+ "level ground, and press G to set it down there.\nIn the open, hornets go for her; "
				+ "under earth she is safe. The husks come after dark."
			),
			8.0
		)


func _update_match(delta: float) -> void:
	if match_over:
		return
	play_seconds += delta
	time = cycle.time
	director.tick(delta, _dwellers)
	for fighter: Fighter in _respawn_timers.keys():
		var remaining: float = float(_respawn_timers[fighter]) - delta
		if remaining > 0.0:
			_respawn_timers[fighter] = remaining
			continue
		_respawn_timers.erase(fighter)
		fighter.respawn_at(_respawn_point())
	_tend_queen(delta)
	_tend_mouse()
	giants.tick(delta)
	if founded:
		_forage_tick(delta)
		_tend_brood()
	else:
		_poll_found()
		for attacker: Fighter in _husks + _raiders:
			attacker.brain.objective = queen_position
	husks_left = _count_alive(_husks)
	raiders_left = _count_alive(_raiders)
	spiders_left = _count_alive(_spiders)
	prowlers_left = 0
	for kind: StringName in _prowlers:
		prowlers_left += _count_alive(_prowlers[kind])
	hornets_left = director.horde_flock().alive_count()
	_autosave_left -= delta
	if _autosave_left <= 0.0:
		_autosave_left = autosave_seconds
		save_world()


func _on_fighter_died(fighter: Fighter) -> void:
	fighter.kill()
	if match_over:
		return
	_drop_food(fighter)
	if _dwellers.has(fighter):
		deaths += 1
		var where: String = "the burrow" if founded else "the colony"
		announce_to(fighter, "You're down. Back with %s in a moment..." % where, respawn_seconds)
		_respawn_timers[fighter] = respawn_seconds
	elif _workers.has(fighter):
		_release_claims(fighter)
		announce("A worker is down for good. %d left." % _alive_workers().size(), 3.0)
	elif _husks.has(fighter):
		husks_down += 1


func _exit_tree() -> void:
	if _started and Authority.is_host():
		save_world()


# --- The colony ---------------------------------------------------------------------------------


## The queen: a saved colony's where it left her (still in her egg if it was saved while the
## egg cracked), a new game's egg on the first human's back. She starts out as prey; the
## shelter check takes her out of the hornets' reach once earth stands over her.
func _spawn_queen(anchor: Vector3) -> void:
	var at: Vector3 = queen_position if founded else anchor
	queen = QueenAnt.spawn(get_parent(), at, map.up_at(anchor), TEAM)
	queen.health.health = clampf(queen_health, 1.0, QueenAnt.MAX_HEALTH)
	queen.health.died.connect(_on_queen_died)
	queen.hatched.connect(_on_queen_hatched)
	queen.add_to_group(PREY_GROUP)
	if founded and queen_state == QueenAnt.State.HATCHING:
		queen.place(queen_position)
	elif founded:
		queen.rest_at(queen_position)
	elif queen_state == QueenAnt.State.DOWN or _dwellers.is_empty():
		queen.set_down(_resting_spot(anchor))
	else:
		_bearer = _dwellers[0]
		queen.carried_by(_bearer)
	_check_shelter()


## The workers a saved colony had: unarmed ants foraging by day from the entrance.
func _spawn_workers(anchor: Vector3) -> void:
	for _index: int in workers_alive:
		if _spawn_worker(anchor) == null:
			return
	workers_alive = _alive_workers().size()


func _spawn_worker(anchor: Vector3) -> Fighter:
	var spot: Vector3 = map.ground_point_near(anchor, 1.5, 3.5, 1.2)
	var worker: Fighter = spawn_bot(
		LoadingScreen.PlayerCharacter.ANT_WARRIOR,
		TEAM,
		spot,
		CharacterSkin.BLACK_ANT_BOT_SCENE_PATH
	)
	if worker == null:
		return null
	worker.body.apply_hand_item(PlayerItems.Item.NONE)
	worker.body.scale_speed(worker_speed)
	worker.body.add_to_group(PREY_GROUP)
	worker.brain.weapon = {}
	worker.brain.detection_range = 0.0
	worker.brain.runs_to_keep_up = true
	carried[worker.id] = 0
	_send_home(worker)
	_workers.append(worker)
	return worker


func _alive_workers() -> Array[Fighter]:
	var result: Array[Fighter] = []
	for worker: Fighter in _workers:
		if worker.is_alive():
			result.append(worker)
	return result


## Once a frame: whether the egg's bearer still has it, whether a bug picks a dropped one up,
## whether earth stands over her (every shelter_check_seconds), and the numbers the snapshot
## and the status line show.
func _tend_queen(delta: float) -> void:
	if queen == null or not is_instance_valid(queen):
		return
	workers_alive = _alive_workers().size()
	queen_health = queen.health.health
	if not founded:
		_tend_egg()
	_shelter_timer -= delta
	if _shelter_timer <= 0.0:
		_shelter_timer = shelter_check_seconds
		_check_shelter()
	queen_position = queen.global_position
	queen_state = queen.state
	queen_carry = Carry.YOU if queen.state == QueenAnt.State.CARRIED else Carry.NOBODY
	queen.fed = brood.can_hatch_queen()


## Before the founding: a fallen bearer drops the egg where it fell, and a bug that comes to a
## dropped egg picks it up.
func _tend_egg() -> void:
	if queen.state == QueenAnt.State.CARRIED:
		if _bearer != null and _bearer.is_alive():
			return
		_bearer = null
		queen.set_down(_resting_spot(queen.global_position))
		announce("The queen's egg is down! Get to it.", 4.0)
		return
	for human: Fighter in _dwellers:
		if (
			human.is_alive()
			and human.get_position().distance_to(queen.global_position) < pickup_radius
		):
			_bearer = human
			queen.carried_by(human)
			announce_to(human, "You have the queen's egg. Press G where the colony starts.", 4.0)
			return


## Earth over her: out of the hornets' reach (and a hatched queen mends). In the open: prey.
func _check_shelter() -> void:
	var sheltered: bool = map.is_under_ground(queen.global_position)
	queen.sheltered = sheltered
	if sheltered and queen.is_in_group(PREY_GROUP):
		queen.remove_from_group(PREY_GROUP)
	elif not sheltered and not queen.is_in_group(PREY_GROUP):
		queen.add_to_group(PREY_GROUP)


## The ground under a point, or the point itself when there is none in reach.
func _resting_spot(point: Vector3) -> Vector3:
	var ground: Dictionary = map.ground_below(point, 8.0)
	return ground.position if not ground.is_empty() else point


func _poll_found() -> void:
	if local_fighter == null or not local_fighter.is_alive():
		return
	if not InputMap.has_action(FOUND_ACTION) or not Input.is_action_just_pressed(FOUND_ACTION):
		return
	request_found(local_fighter)


## The bug carrying the queen's egg sets it down for good where it stands, anywhere it likes
## that is level enough (level_for_egg): the colony is founded there. True when it was.
func request_found(fighter: Fighter) -> bool:
	if founded or match_over or queen == null or fighter == null or not fighter.is_alive():
		return false
	if _bearer != fighter or queen.state != QueenAnt.State.CARRIED:
		announce_to(fighter, "Pick up the queen's egg first.", 3.0)
		return false
	var ground: Dictionary = map.ground_below(fighter.get_position())
	if ground.is_empty():
		announce_to(fighter, "There is no ground to set the egg on here.", 3.0)
		return false
	if not level_for_egg(ground.position):
		announce_to(fighter, "Too steep for the egg here. Find flatter ground.", 3.0)
		return false
	_found(ground.position)
	return true


## Whether the ground at a spot is level enough for the queen's egg: there is ground under it
## and at EGG_FOOTING metres round it, within a step that slope allows, and none of it is
## steeper than egg_max_slope_degrees.
func level_for_egg(spot: Vector3) -> bool:
	var up: Vector3 = map.up_at(spot)
	var steepest: float = deg_to_rad(egg_max_slope_degrees)
	var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT)
	side = side.normalized()
	var across: Vector3 = up.cross(side)
	var step: float = EGG_FOOTING * tan(steepest) + 0.1
	for offset: Vector3 in [Vector3.ZERO, side, -side, across, -across]:
		var foot: Vector3 = spot + offset * EGG_FOOTING
		var ground: Dictionary = map.ground_below(foot + up * step, step * 2.0)
		if ground.is_empty():
			return false
		if (ground.normal as Vector3).angle_to(up) > steepest:
			return false
	return true


## The colony starts at a spot: the egg waits there for its food, and the food and the day's
## spiders come out round it.
func _found(spot: Vector3) -> void:
	founded = true
	home = spot
	queen_position = spot
	_bearer = null
	queen.place(spot)
	_check_shelter()
	_scatter_food()
	if not cycle.is_night():
		# The day's spiders were round the egg: they dig in round the entrance instead.
		_retire(_spiders)
		_send_day_spiders()
	_send_prowlers(cycle.is_night())
	announce(
		(
			"The colony starts here. Bring the egg %d food and the queen hatches at dawn."
			% brood.queen_food
		),
		6.0
	)
	save_world()


## Dawn on a set-down egg: it hatches if it has had its food, and waits another day if not.
func _dawn_on_the_egg() -> void:
	if queen == null or not queen.is_alive() or queen.state != QueenAnt.State.HATCHING:
		return
	if brood.hatch_queen():
		queen.hatch()
		return
	announce(
		(
			"The queen's egg did not hatch: it needs %d more food by the next dawn."
			% (brood.queen_food - brood.food)
		),
		5.0
	)


## Out of her egg, the queen starts laying: an egg a day for every food_per_egg food.
func _on_queen_hatched() -> void:
	if match_over:
		return
	queen_state = queen.state
	announce(
		(
			"The queen has hatched! From now on every %d food is an egg, one a day."
			% brood.food_per_egg
		),
		6.0
	)
	save_world()


## Ground dug below the surface once the colony is founded is room for it to grow into.
func _on_edit_applied(edit: Dictionary) -> void:
	if not founded or bool(edit.get("add", false)):
		return
	if str(edit.get("tool", "")) != TerrainBrush.PICKAXE_TOOL:
		return
	var position: Vector3 = edit.get("position", Vector3.INF)
	if position == Vector3.INF or map.altitude(position) > -0.5:
		return
	var voxels: int = 0
	var removed: Dictionary = edit.get("removed", {})
	for kind: int in removed:
		voxels += int(removed[kind])
	var terrain: ChunkedTerrainWorld = map.editable_terrain()
	var voxel_size: float = terrain.get_voxel_size() if terrain != null else 1.0
	brood.add_room(float(voxels) * voxel_size * voxel_size * voxel_size)


func _on_queen_died() -> void:
	if match_over:
		return
	queen.remove_from_group(PREY_GROUP)
	queen_health = 0.0
	WorldSave.delete(MODE_ID, _map_id)
	end_match(
		"The queen is dead.",
		(
			"The colony died with her on day %d. The next game on this map starts a new one."
			% (nights + 1)
		)
	)


## Where a fallen bug comes back: by the burrow, or by the queen's egg before the founding.
func _respawn_point() -> Vector3:
	var anchor: Vector3 = home if founded else queen_position
	return map.ground_point_near(anchor, 1.0, 3.0, 1.2)


# --- Food and eggs -------------------------------------------------------------------------------


## How far from the entrance the workers forage today.
func forage_radius() -> float:
	return first_day_forage_radius + forage_radius_per_day * float(nights)


## Tops the surface up to food_on_map pieces, scattered within today's reach of the entrance
## (of the queen's egg, before the founding).
func _scatter_food() -> void:
	var center: Vector3 = _colony_center()
	if center == Vector3.INF:
		return
	var present: int = 0
	for node: Node in get_tree().get_nodes_in_group(ForageMaterial.GROUP):
		if node is ForageMaterial and not (node as ForageMaterial).is_taken():
			present += 1
	for index: int in food_on_map - present:
		var spot: Vector3 = map.ground_point_near(center, food_min_distance, forage_radius(), 0.4)
		_place_food(spot, index)


## The colony's middle: the entrance once founded, the queen's egg before (on a back or down).
func _colony_center() -> Vector3:
	return home if founded else queen_position


## A piece of food for the colony at a spot (a grown plant's morning drop).
func drop_food(spot: Vector3) -> void:
	_place_food(spot, randi())


func _place_food(spot: Vector3, index: int) -> void:
	var kind: ForageMaterial.Kind = (index % ForageMaterial.Kind.size()) as ForageMaterial.Kind
	var food: ForageMaterial = ForageMaterial.spawn(get_parent(), spot, kind, map.up_at(spot))
	food.picked_up.connect(_on_food_picked_up)


func _on_food_picked_up(food: ForageMaterial, body: FighterBody) -> void:
	# Food lies about before the founding too: a bug may carry it then and hand it in once
	# there is an entrance.
	if not Authority.is_host() or food.is_taken() or match_over:
		return
	var fighter: Fighter = fighter_by_id(body.fighter_id)
	if fighter == null:
		return
	var in_hand: int = int(carried.get(fighter.id, 0))
	if _workers.has(fighter):
		if in_hand > 0:
			return
		food.take()
		_claims.erase(food)
		_set_carried(fighter, 1)
		_send_home(fighter, deliver_radius - 1.5)
	elif _dwellers.has(fighter):
		if in_hand >= soldier_carry:
			announce_to(fighter, "Your hands are full. Bring it to the entrance.", 2.0)
			return
		food.take()
		_claims.erase(food)
		_set_carried(fighter, in_hand + 1)
		announce_to(
			fighter,
			(
				"Food %d/%d in hand. %s"
				% [
					in_hand + 1,
					soldier_carry,
					(
						"Bring it to the entrance."
						if founded
						else "Set the egg down to start a colony, then bring it there."
					)
				]
			),
			2.0
		)


## Food in hand: a laden bug is slower (a worker) and what the hornets go for (anyone).
func _set_carried(fighter: Fighter, count: int) -> void:
	var before: int = int(carried.get(fighter.id, 0))
	carried[fighter.id] = count
	if not fighter.is_valid():
		return
	if count > 0 and not fighter.body.is_in_group(LADEN_GROUP):
		fighter.body.add_to_group(LADEN_GROUP)
	elif count == 0 and fighter.body.is_in_group(LADEN_GROUP):
		fighter.body.remove_from_group(LADEN_GROUP)
	if _workers.has(fighter):
		if before == 0 and count > 0:
			fighter.body.scale_speed(laden_speed)
		elif before > 0 and count == 0:
			fighter.body.scale_speed(1.0 / laden_speed)


## A fallen bug's food lands beside it for someone else to pick up.
func _drop_food(fighter: Fighter) -> void:
	var count: int = int(carried.get(fighter.id, 0))
	if count <= 0:
		return
	_set_carried(fighter, 0)
	for index: int in count:
		_place_food(map.ground_point_near(fighter.get_position(), 1.0, 2.5, 0.4), index)


## Twice a second: hands in the food of whoever is at the entrance, and gives each idle worker
## something to fetch (by day, within reach, one worker per piece) or sends it home.
func _forage_tick(delta: float) -> void:
	for fighter: Fighter in _dwellers + _workers:
		if int(carried.get(fighter.id, 0)) > 0 and fighter.is_alive() and _at_entrance(fighter):
			_hand_in(fighter)
	_forage_timer -= delta
	if _forage_timer > 0.0:
		return
	_forage_timer = forage_think_seconds
	for food: Variant in _claims.keys():
		if not is_instance_valid(food) or (food as ForageMaterial).is_taken():
			_claims.erase(food)
	var night: bool = cycle.is_night()
	for worker: Fighter in _alive_workers():
		if int(carried.get(worker.id, 0)) > 0:
			_send_home(worker, deliver_radius - 1.5)
			continue
		var claimed: ForageMaterial = _claim_of(worker)
		if night:
			if claimed != null:
				_claims.erase(claimed)
			_send_home(worker)
			continue
		if claimed == null:
			claimed = _nearest_free_food(worker)
			if claimed != null:
				_claims[claimed] = worker.id
		if claimed == null:
			_send_home(worker)
		else:
			worker.brain.objective = claimed.global_position
			worker.brain.objective_radius = 0.6


func _at_entrance(fighter: Fighter) -> bool:
	return fighter.get_position().distance_to(home) <= deliver_radius


func _hand_in(fighter: Fighter) -> void:
	var count: int = int(carried.get(fighter.id, 0))
	brood.deliver(count)
	_set_carried(fighter, 0)
	if _dwellers.has(fighter):
		announce_to(fighter, "%d food handed in. %s" % [count, _brood_text()], 2.5)


## Idle workers keep to the entrance; a laden one comes right up to it to hand in.
func _send_home(worker: Fighter, radius: float = 5.0) -> void:
	worker.brain.objective = home
	worker.brain.objective_radius = radius


func _claim_of(worker: Fighter) -> ForageMaterial:
	for food: Variant in _claims:
		if int(_claims[food]) == worker.id:
			return food as ForageMaterial
	return null


func _release_claims(worker: Fighter) -> void:
	for food: Variant in _claims.keys():
		if int(_claims[food]) == worker.id:
			_claims.erase(food)


## The nearest food within today's reach of the entrance that no other worker is fetching.
func _nearest_free_food(worker: Fighter) -> ForageMaterial:
	var best: ForageMaterial = null
	var best_distance: float = INF
	var reach: float = forage_radius()
	var from: Vector3 = worker.get_position()
	for node: Node in get_tree().get_nodes_in_group(ForageMaterial.GROUP):
		var food: ForageMaterial = node as ForageMaterial
		if food == null or food.is_taken() or _claims.has(food):
			continue
		if food.global_position.distance_to(home) > reach:
			continue
		var distance: float = from.distance_to(food.global_position)
		if distance < best_distance:
			best_distance = distance
			best = food
	return best


## The queen lays when the food is there, the day's egg is not yet laid and the room allows.
func _tend_brood() -> void:
	if queen == null or queen.state != QueenAnt.State.SETTLED:
		return
	if brood.lay(workers_alive):
		_place_egg()
		announce("The queen has laid an egg. It hatches at dawn.", 4.0)


func _place_egg() -> void:
	if queen_position == Vector3.INF:
		return
	var up: Vector3 = map.up_at(queen_position)
	var side: Vector3 = up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD)
	side = side.normalized().rotated(up, randf_range(0.0, TAU))
	var at: Vector3 = _resting_spot(queen_position + side * egg_spread + up * 0.5)
	var egg: AntEgg = AntEgg.spawn(get_parent(), at, up, TEAM)
	egg.add_to_group(PREY_GROUP)
	egg.health.died.connect(_on_egg_died.bind(egg))
	_eggs.append(egg)


func _on_egg_died(egg: AntEgg) -> void:
	if match_over or not _eggs.has(egg):
		return
	_eggs.erase(egg)
	egg.queue_free()
	brood.lose_egg()
	announce("An egg was destroyed.", 3.0)


## Dawn: the eggs hatch into workers at the entrance.
func _hatch() -> void:
	var hatched: int = brood.dawn()
	for egg: AntEgg in _eggs:
		if is_instance_valid(egg):
			egg.queue_free()
	_eggs.clear()
	for _index: int in hatched:
		_spawn_worker(home)
	workers_alive = _alive_workers().size()
	if hatched == 1:
		announce("An egg hatched: a new worker joins the colony.", 4.0)
	elif hatched > 1:
		announce("%d eggs hatched: new workers join the colony." % hatched, 4.0)


# --- The mouse ---------------------------------------------------------------------------------


## The mouse's nest (placed by the seed the first time) and, unless it stands empty, the mouse in
## it with the health it had.
func _settle_mouse() -> void:
	if not mouse_enabled:
		return
	if mouse_nest == Vector3.INF:
		mouse_nest = _mouse_nest_spot()
	if mouse_nest == Vector3.INF:
		return
	_show_mouse_nest()
	if mouse_away <= 0:
		_spawn_mouse()


## The nest where mouse_nest says, once (a client's comes from the host's snapshot).
func _show_mouse_nest() -> void:
	if _mouse_nest_node != null or mouse_nest == Vector3.INF:
		return
	_mouse_nest_node = MouseModel.build_nest(
		get_parent(), mouse_nest, hash([LoadingScreen.last_terrain_seed, "nest"])
	)


func _spawn_mouse() -> void:
	_mouse_at(mouse_nest)
	_mouse.health.health = clampf(mouse_health, 1.0, Mouse.MAX_HEALTH)


func _mouse_at(nest_at: Vector3) -> void:
	var terrain: Node3D = map.world if map.world != null else map.editable_terrain()
	_mouse = Mouse.spawn(get_parent(), nest_at, map, terrain)
	_mouse.appetite = mouse_appetite
	_mouse.nibbled.connect(_on_mouse_nibbled)
	_mouse.fled.connect(func() -> void: announce("The mouse bolts for its nest.", 3.0))
	_mouse.slain.connect(_on_mouse_slain)


## Where the mouse nests, from the seed: in the yard at the foot of the house (the yard's edge
## nearest the house's middle, mouse_nest_inset in), anywhere along it; on a map without a
## house, anywhere in the yard. INF when there is no ground for it.
func _mouse_nest_spot() -> Vector3:
	var roll := RandomNumberGenerator.new()
	roll.seed = hash([LoadingScreen.last_terrain_seed, "mouse_nest"])
	var yard: Rect2 = map.open_area
	if not yard.has_area():
		yard = Rect2(
			map.bounds.position.x, map.bounds.position.z, map.bounds.size.x, map.bounds.size.z
		)
	var house: Rect2 = Rect2()
	for node: Node in get_tree().get_nodes_in_group(&"map_ceiling"):
		if node.has_method("get_house_rect"):
			house = node.call("get_house_rect")
	for attempt: int in 12:
		var column: Vector2 = Mouse.nest_column(yard, house, mouse_nest_inset, roll.randf())
		if not house.has_area():
			column = Vector2(
				lerpf(yard.position.x, yard.end.x, roll.randf_range(0.15, 0.85)),
				lerpf(yard.position.y, yard.end.y, roll.randf_range(0.15, 0.85))
			)
		var spot := Vector3(column.x, 0.0, column.y)
		var ground: Dictionary = map.ground_hit(spot)
		if not ground.is_empty():
			spot = ground.position
		elif map.world != null and map.world.has_method("get_surface_height_at"):
			spot.y = float(map.world.call("get_surface_height_at", spot))
		else:
			continue
		if not map.is_underwater(spot + Vector3.UP * 0.5):
			return spot
	return Vector3.INF


## The mouse's word each frame: night or not, and the store at the entrance while it holds food.
func _tend_mouse() -> void:
	if _mouse == null or not is_instance_valid(_mouse):
		return
	_mouse.night = cycle.is_night()
	_mouse.store = home if founded and brood.food > 0 else Vector3.INF
	if _mouse.is_alive():
		mouse_health = _mouse.health.health


func _on_mouse_nibbled() -> void:
	brood.take_food(1)
	if play_seconds - _mouse_told > 20.0:
		_mouse_told = play_seconds
		announce("The mouse is at the entrance, eating the colony's food. %s" % brood.text(), 3.0)


## A feast where it fell; the nest stands empty a few nights.
func _on_mouse_slain() -> void:
	var spot: Vector3 = _mouse.global_position
	for index: int in mouse_feast:
		_place_food(map.ground_point_near(spot, 1.0, 7.0, 0.4), index)
	mouse_away = mouse_return_nights
	mouse_health = Mouse.MAX_HEALTH
	announce("The mouse is dead: %d food lies where it fell." % mouse_feast, 5.0)


func _mouse_dusk() -> void:
	if not mouse_enabled or mouse_nest == Vector3.INF:
		return
	if _mouse != null and is_instance_valid(_mouse) and _mouse.is_alive():
		if nights == 0:
			announce("A mouse comes out of its nest by the house, hungry for your food.", 4.0)
		return
	if mouse_away > 0:
		mouse_away -= 1
	if mouse_away <= 0:
		_spawn_mouse()
		announce("A new mouse has moved into the nest by the house.", 4.0)


## The night's carcass is gone by morning.
func _mouse_dawn() -> void:
	if _mouse != null and is_instance_valid(_mouse) and not _mouse.is_alive():
		_mouse.queue_free()
		_mouse = null


## Debug, from the pause menu's Summon (the host's only): a giant of a kind
## (BurrowGiants.SUMMONS) brought in ahead of `from` along `facing`. A summoned mouse makes its
## nest where it came (the saved nest stays as it was); the rest are BurrowGiants.summon.
func summon_giant(kind: String, from: Vector3, facing: Vector3) -> void:
	if not Authority.is_host() or map == null:
		return
	_make_giants()
	if kind != "mouse":
		giants.summon(kind, from, facing)
		return
	if _mouse != null and is_instance_valid(_mouse):
		_mouse.queue_free()
	_mouse_at(giants.summon_spot(from, facing, BurrowGiants.SUMMON_AHEAD["mouse"]))
	mouse_away = 0
	announce("Summoned: the mouse.", 3.0)


func _settle_giants() -> void:
	_make_giants()
	giants.rat_enabled = rat_enabled
	giants.frog_enabled = frog_enabled
	giants.mole_enabled = mole_enabled
	giants.robin_enabled = robin_enabled
	giants.cat_enabled = cat_enabled
	giants.begin(self, giants_state)


func _make_giants() -> void:
	if giants != null:
		return
	giants = BurrowGiants.new()
	giants.name = "BurrowGiants"
	giants.mode = self
	giants.map = map
	add_child(giants)


# --- Night and day -----------------------------------------------------------------------------


func _on_dusk() -> void:
	director.start_finale()
	for _index: int in mini(2 + nights * 2, max_husks):
		_send_husk()
	_retire(_spiders)
	_retire_prowlers()
	_send_prowlers(true)
	if nights + 1 >= raiders_from_night:
		var party: int = mini(
			raider_base + raider_growth * (nights + 1 - raiders_from_night), raider_max
		)
		var from: Vector3 = _far_point()
		for _index: int in party:
			_send_raider(from)
		announce(
			"Night %d falls. A raiding party from the black colony is out." % (nights + 1), 4.0
		)
	else:
		announce("Night %d falls. They're coming." % (nights + 1), 4.0)
	_mouse_dusk()
	giants.dusk()


func _on_rain_began(storm: bool) -> void:
	if storm:
		announce("A storm breaks. Water runs to the low ground: mind the burrow's mouth.", 4.0)
	else:
		announce("Rain. Puddles gather in the dips and the hollows fill.", 4.0)


func _on_rain_ended() -> void:
	announce("The rain has passed. The puddles will dry.", 3.0)


func _on_dawn() -> void:
	nights += 1
	director.stop_finale()
	director.disperse_hordes()
	for husk: Fighter in _husks:
		if husk.is_alive():
			husk.health.apply_damage(husk.health.max_health * 10.0)
	_retire(_raiders)
	_retire_prowlers()
	announce("Dawn. Night %d survived; the husks crumble in the light." % nights, 4.0)
	director.hasten_lull(first_hornets_seconds)
	_scatter_food()
	_send_day_spiders()
	_mouse_dawn()
	giants.dawn()
	if founded:
		_hatch()
		_dawn_on_the_egg()
		_send_prowlers(false)
	save_world()


## The day's spiders dig in among the food: one from the first day, one more every other
## day after, up to spider_max.
func _send_day_spiders() -> void:
	if nights + 1 < spiders_from_day:
		return
	for _index: int in mini(1 + floori((nights + 1 - spiders_from_day) / 2.0), spider_max):
		_send_spider()
	announce("Trapdoor spiders have dug in among the food. Watch the foragers.", 4.0)


func _on_horde_sent(_count: int, reason: HordeDirector.Reason) -> void:
	match reason:
		HordeDirector.Reason.NOISE:
			announce("They heard you!", 3.0)
		HordeDirector.Reason.FINALE:
			announce("Hornets in the dark!", 3.0)
			for _index: int in husks_per_horde:
				if husks_left < max_husks:
					_send_husk()
		_:
			announce("Hornets overhead!", 3.0)


## A husk sets out from far off for the burrow (or the queen's egg, before the founding); a dead
## one from earlier is sent back out before a new body is made.
func _send_husk() -> void:
	var spot: Vector3 = map.ground_point_near(_far_point(), 0.0, 4.0, 1.2)
	var husk: Fighter = null
	for candidate: Fighter in _husks:
		if not candidate.is_alive() and candidate.is_valid():
			husk = candidate
			break
	if husk == null:
		var classes: Array = LoadingScreen.PlayerCharacter.values()
		husk = spawn_bot(classes[randi() % classes.size()], ENEMY_TEAM, spot)
		if husk == null:
			return
		husk.brain.target_group = &"fighter"
		husk.brain.become_husk(ENEMY_TEAM, husk_speed)
		_husks.append(husk)
	else:
		husk.respawn_at(spot)
		husk.brain.become_husk(ENEMY_TEAM, husk_speed)
	husk.brain.detection_range = 120.0
	husk.brain.objective = home if founded else queen_position
	husk.brain.objective_radius = 4.0
	husk.hold_fire(2.0)
	husks_left += 1


## A black ant from the rival colony, armed like a soldier, setting out from one point with the
## rest of its party for the entrance (the queen's egg, before the founding); a dead one from an
## earlier night is sent back out first.
func _send_raider(from: Vector3) -> void:
	var spot: Vector3 = map.ground_point_near(from, 0.0, 6.0, 1.2)
	var raider: Fighter = _retired_one(_raiders)
	if raider == null:
		raider = spawn_bot(
			LoadingScreen.PlayerCharacter.ANT_WARRIOR,
			ENEMY_TEAM,
			spot,
			CharacterSkin.BLACK_ANT_BOT_SCENE_PATH
		)
		if raider == null:
			return
		raider.brain.target_group = &"fighter"
		_raiders.append(raider)
	else:
		raider.respawn_at(spot)
	raider.brain.detection_range = 60.0
	raider.brain.objective = _colony_center()
	raider.brain.objective_radius = 6.0
	raider.brain.objective_focus = 30.0
	raider.hold_fire(2.0)


## A trapdoor spider dug in among the food: it sits at its spot and strikes at whatever comes
## within spider_detection, and bites.
func _send_spider() -> void:
	var spot: Vector3 = map.ground_point_near(
		_colony_center(), food_min_distance, forage_radius(), 1.2
	)
	var spider: Fighter = _retired_one(_spiders)
	if spider == null:
		spider = spawn_bot(LoadingScreen.PlayerCharacter.TRAPDOOR_SPIDER, ENEMY_TEAM, spot)
		if spider == null:
			return
		spider.brain.target_group = &"fighter"
		_spiders.append(spider)
	else:
		spider.respawn_at(spot)
	spider.brain.detection_range = spider_detection
	spider.brain.weapon = {
		"melee": true,
		"damage": spider_bite_damage,
		"cooldown": spider_bite_cooldown,
		"range": spider_bite_range,
	}
	spider.brain.objective = spot
	spider.brain.objective_radius = 1.5
	spider.brain.objective_focus = spider_detection


## The Bestiary's bugs for this day or night set out, once the colony is founded: the raiders
## of a night from one far point together, the lurkers of a day each to a spot among the food.
## The first time a kind comes, the colony is told what it does.
func _send_prowlers(night: bool) -> void:
	if not founded or prowler_scale <= 0.0:
		return
	var counts: Dictionary = Bestiary.burrow_counts(nights + 1, night, prowler_scale)
	if counts.is_empty():
		return
	var from: Vector3 = _far_point()
	var newcomers: Array[StringName] = []
	for kind: StringName in counts:
		if not _prowlers.has(kind):
			newcomers.append(kind)
		for _index: int in int(counts[kind]):
			_send_prowler(kind, from)
	if not newcomers.is_empty():
		announce(
			"%s: %s." % ["Out tonight" if night else "Out today", Bestiary.describe(newcomers)], 5.0
		)


## One bug of a Bestiary kind in its Burrow role; a dead one of its kind is sent back out
## before a new body is made.
func _send_prowler(kind: StringName, from: Vector3) -> void:
	var schedule: Dictionary = Bestiary.KINDS[kind]["burrow"]
	var role: StringName = schedule.get("role", &"raid")
	var spot: Vector3 = (
		map.ground_point_near(home, food_min_distance, forage_radius(), 1.2)
		if role == &"lurk"
		else map.ground_point_near(from, 0.0, 6.0, 1.2)
	)
	if not _prowlers.has(kind):
		var fresh: Array[Fighter] = []
		_prowlers[kind] = fresh
	var pool: Array[Fighter] = _prowlers[kind]
	var prowler: Fighter = _retired_one(pool)
	if prowler == null:
		prowler = Bestiary.spawn(self, kind, ENEMY_TEAM, spot)
		if prowler == null:
			return
		pool.append(prowler)
	else:
		prowler.respawn_at(spot)
	match role:
		&"lurk":
			# Sits at its spot and strikes at what comes near, as the spiders do.
			var reach: float = float(schedule.get("lurk_detection", 10.0))
			prowler.brain.detection_range = reach
			prowler.brain.objective = spot
			prowler.brain.objective_radius = 1.5
			prowler.brain.objective_focus = reach
		&"raid":
			prowler.brain.objective = home
			prowler.brain.objective_radius = 5.0
		_:
			# An escort finds its own side and keeps by it.
			prowler.brain.objective = Vector3.INF
	prowler.hold_fire(2.0)


func _retire_prowlers() -> void:
	for kind: StringName in _prowlers:
		var pool: Array[Fighter] = _prowlers[kind]
		_retire(pool)


## Venom or a web took hold of a dweller: say so on that screen.
func _on_afflicted(kind: StringName, fighter: Fighter) -> void:
	if kind == StatusEffects.VENOM:
		announce_to(fighter, "Venom! It wears off in a few seconds.", 2.5)
	elif kind == StatusEffects.SLOW:
		announce_to(fighter, "Webbed! You're slowed.", 2.5)


## A dead body in a pool, ready to be sent out again (null when every one is up).
func _retired_one(pool: Array[Fighter]) -> Fighter:
	for candidate: Fighter in pool:
		if not candidate.is_alive() and candidate.is_valid():
			return candidate
	return null


## The enemies of a pool leave the map (dawn for the raiders, dusk for the spiders).
func _retire(pool: Array[Fighter]) -> void:
	for fighter: Fighter in pool:
		if fighter.is_alive():
			fighter.kill()


func _count_alive(pool: Array[Fighter]) -> int:
	var count: int = 0
	for fighter: Fighter in pool:
		if fighter.is_alive():
			count += 1
	return count


## A ground point well away from the colony (the first of several tries that manages it).
func _far_point() -> Vector3:
	var anchor: Vector3 = home if founded else queen_position
	var best: Vector3 = map.random_surface_point(0.0)
	var best_distance: float = best.distance_to(anchor)
	for _attempt: int in 10:
		var candidate: Vector3 = map.random_surface_point(0.0)
		var distance: float = candidate.distance_to(anchor)
		if distance >= spawn_min_distance:
			return candidate
		if distance > best_distance:
			best_distance = distance
			best = candidate
	return best


# --- Saving -------------------------------------------------------------------------------------


## Writes the burrow to disk: the ground as it stands and this mode's numbers. A dead colony
## is not written (its save was deleted).
func save_world() -> void:
	if not Authority.is_host() or map == null or _map_id.is_empty() or match_over:
		return
	var terrain: ChunkedTerrainWorld = map.editable_terrain()
	var terrain_state: Dictionary = (
		terrain.export_edit_state() if terrain != null and is_instance_valid(terrain) else {}
	)
	var summary: String = (
		"Day %d  ·  %d night%s survived" % [nights + 1, nights, "" if nights == 1 else "s"]
	)
	if not founded:
		summary += "  ·  the queen's egg is not yet set down"
	else:
		summary += "  ·  %d worker%s" % [workers_alive, "" if workers_alive == 1 else "s"]
	WorldSave.save(
		MODE_ID, _map_id, LoadingScreen.last_terrain_seed, terrain_state, _snapshot_state(), summary
	)


# --- Showing ----------------------------------------------------------------------------------


func _status_text() -> String:
	var text: String = _colony_status_text()
	if farm != null:
		text += farm.status_hint(local_fighter)
	return text


func _colony_status_text() -> String:
	var change: String = DayCycle.clock_text(DayCycle.seconds_to_change_at(time))
	var night: bool = DayCycle.is_night_at(time)
	var sky: String = weather.label() if weather != null else ""
	var sky_text: String = "" if sky.is_empty() else "  ·  " + sky
	if not founded:
		var carry: String = "The queen's egg is down"
		if queen_carry == Carry.YOU:
			carry = "You carry the queen's egg"
		return (
			"%s  ·  %s to %s%s  ·  Egg %d%%  ·  G: start the colony here"
			% [
				carry,
				change,
				"dawn" if night else "dusk",
				sky_text,
				roundi(queen_health / QueenAnt.MAX_HEALTH * 100.0)
			]
		)
	var workers_text: String = "Workers %d/%d" % [workers_alive, brood.capacity()]
	if night:
		var enemies: String = "Husks %d  ·  Hornets %d" % [husks_left, hornets_left]
		if raiders_left > 0:
			enemies += "  ·  Raiders %d" % raiders_left
		if prowlers_left > 0:
			enemies += "  ·  Prowlers %d" % prowlers_left
		return (
			"Night %d  ·  %s to dawn%s  ·  %s  ·  %s  ·  %s  ·  Deaths %d"
			% [nights + 1, change, sky_text, enemies, _brood_text(), workers_text, deaths]
		)
	var day_text: String = "Day %d  ·  %s to dusk%s" % [nights + 1, change, sky_text]
	if hornets_left > 0:
		day_text += "  ·  Hornets %d" % hornets_left
	if spiders_left > 0:
		day_text += "  ·  Spiders %d" % spiders_left
	if prowlers_left > 0:
		day_text += "  ·  Prowlers %d" % prowlers_left
	return (
		"%s  ·  %s  ·  %s  ·  %s  ·  Deaths %d"
		% [day_text, _brood_text(), stock.text(), workers_text, deaths]
	)


## The brood for the status line: while the queen is still in her egg, how far it is fed.
func _brood_text() -> String:
	if queen_state != QueenAnt.State.HATCHING:
		return brood.text()
	var fed: int = mini(brood.food, brood.queen_food)
	if fed >= brood.queen_food:
		return "Queen's egg fed %d/%d: hatches at dawn" % [fed, brood.queen_food]
	return "Queen's egg fed %d/%d" % [fed, brood.queen_food]


func _present() -> void:
	super()
	if weather != null:
		weather.elapsed = nights * DayCycle.CYCLE_SECONDS + time
	hud.set_stock(stock.counts)
	_show_mouse_nest()
	if map != null:
		_make_giants()
		if not Authority.is_host():
			giants.import_state(giants_state)
		giants.present()
	if map == null or home == Vector3.INF:
		return
	if _home_beacon == null:
		_home_beacon = Beacon.build(get_parent(), map, home, Color(0.3, 1.0, 0.5), 1.0, 40.0)


func _snapshot_state() -> Dictionary:
	return {
		"home": home,
		"founded": founded,
		"stock": stock.export_counts(),
		"brood": brood.export_state(),
		"nights": nights,
		"deaths": deaths,
		"swatted": swatted,
		"husks_down": husks_down,
		"time": time,
		"play_seconds": play_seconds,
		"husks_left": husks_left,
		"hornets_left": hornets_left,
		"raiders_left": raiders_left,
		"spiders_left": spiders_left,
		"prowlers_left": prowlers_left,
		"queen_position": queen_position,
		"queen_state": queen_state,
		"queen_health": queen_health,
		"queen_carry": queen_carry,
		"workers_alive": workers_alive,
		"carried": carried.duplicate(),
		"mouse": {"nest": mouse_nest, "health": mouse_health, "away": mouse_away},
		"giants": giants.export_state() if giants != null else giants_state,
		"farm": farm.export_state() if farm != null else farm_state,
		"weather": weather.export_state() if weather != null else weather_state,
		"fire": _fire_state(),
	}


func _fire_state() -> Dictionary:
	var fires: FireSystem = FireSystem.find(get_tree()) if is_inside_tree() else null
	return fires.export_state() if fires != null else fire_state


func _apply_state(state: Dictionary) -> void:
	home = state.get("home", home)
	founded = bool(state.get("founded", founded))
	if state.has("stock"):
		stock.import_counts(state["stock"])
	if state.has("brood"):
		brood.import_state(state["brood"])
	nights = int(state.get("nights", nights))
	deaths = int(state.get("deaths", deaths))
	swatted = int(state.get("swatted", swatted))
	husks_down = int(state.get("husks_down", husks_down))
	time = float(state.get("time", time))
	play_seconds = float(state.get("play_seconds", play_seconds))
	husks_left = int(state.get("husks_left", husks_left))
	hornets_left = int(state.get("hornets_left", hornets_left))
	raiders_left = int(state.get("raiders_left", raiders_left))
	spiders_left = int(state.get("spiders_left", spiders_left))
	prowlers_left = int(state.get("prowlers_left", prowlers_left))
	queen_position = state.get("queen_position", queen_position)
	queen_state = int(state.get("queen_state", queen_state))
	queen_health = float(state.get("queen_health", queen_health))
	queen_carry = int(state.get("queen_carry", queen_carry))
	workers_alive = int(state.get("workers_alive", workers_alive))
	if state.has("carried"):
		carried = {}
		for fighter_id: Variant in state["carried"]:
			carried[int(fighter_id)] = int(state["carried"][fighter_id])
	var mouse_state: Dictionary = state.get("mouse", {})
	mouse_nest = mouse_state.get("nest", mouse_nest)
	mouse_health = float(mouse_state.get("health", mouse_health))
	mouse_away = int(mouse_state.get("away", mouse_away))
	giants_state = state.get("giants", giants_state)
	farm_state = state.get("farm", farm_state)
	weather_state = state.get("weather", weather_state)
	if weather != null and state.has("weather"):
		weather.import_state(weather_state)
	fire_state = state.get("fire", fire_state)
	var fires: FireSystem = FireSystem.find(get_tree()) if is_inside_tree() else null
	if fires != null and state.has("fire"):
		fires.import_state(fire_state)
	if cycle != null:
		cycle.set_time(time)
