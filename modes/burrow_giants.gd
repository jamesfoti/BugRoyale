class_name BurrowGiants
extends Node
## The giants of Burrow's backyard besides the mouse (the mode keeps that one itself): who lives
## where, who visits when, and what comes of them. Two live here, each from the seed the first
## time and saved after:
##
## - A rat (Rat) nests in the crawlspace under the house: a mouse's ways, twice its size, and it
##   bites any bug that comes near. It never leaves the crawlspace for the colony's store.
## - A frog (Frog) lives on the yard's water: a lake's shore, or the yard's lowest ground where
##   the rain gathers. Out hunting bugs at night and in the rain; by day it sits there and only
##   takes what comes near.
##
## Killed, either is a feast where it fell, and another moves in a few dusks later. Three visit,
## each on days the seed rolls (the same seed rolls the same days), from a day on:
##
## - A robin flies in by day (from day ROBIN_FROM_DAY) and lands by the colony to peck the bugs
##   in the open, and flies off a while later or at dusk.
## - The house cat is let out by day (from day CAT_FROM_DAY) at the foot of the house, pounces
##   on bugs it sees moving, and goes back in a while later or at dusk.
## - A mole digs in from the yard at night (from night MOLE_FROM_NIGHT, once the colony is
##   founded) toward the queen's chamber, eats the eggs and bites the queen until driven off,
##   and digs away at dawn.
##
## The host runs all of it (begin, tick, dusk, dawn); every machine draws the rat's nest from the
## state (present). The mode asks the mode's own things through `mode` (the clock, the weather,
## the colony, announcements, food).

const RAT_FEAST: int = 30
const RAT_RETURN_NIGHTS: int = 3
## The rat's nest: this share of the way in from the crawlspace's walls, at most.
const RAT_NEST_INSET := Vector2(0.12, 0.3)
const FROG_FEAST: int = 14
const FROG_RETURN_NIGHTS: int = 2
## The frog's home: the yard's ground sampled this far apart, kept this far from the house.
const POND_GRID: float = 6.0
const POND_HOUSE_MARGIN: float = 30.0
## Every visitor may come from the first day or night while the game is prototyped (they were
## day 2, day 3 and night 3); later starts may come back once the days are balanced.
const ROBIN_FROM_DAY: int = 1
const ROBIN_CHANCE: float = 0.6
const ROBIN_FEAST: int = 30
## It lands this far from the colony's middle, coming in from this far off.
const ROBIN_LANDING := Vector2(25.0, 70.0)
const ROBIN_FROM: float = 450.0
const CAT_FROM_DAY: int = 1
const CAT_CHANCE: float = 0.45
const CAT_FEAST: int = 60
## It comes out this far from the house's wall.
const CAT_DOOR_OUT: float = 14.0
const MOLE_FROM_NIGHT: int = 1
const MOLE_CHANCE: float = 0.5
const MOLE_FEAST: int = 24
## It starts this far off (across) and this deep under the surface at least.
const MOLE_FROM: float = 90.0
const MOLE_DEPTH: float = 12.0
## Visits come between these shares of the day (or the night, for the mole).
const VISIT_WINDOW := Vector2(0.12, 0.55)
## Debug (the pause menu's Summon): the giants that can be called in, and how far ahead of the
## player each comes (clear of its body); a summoned robin flies in from this far off.
const SUMMONS: Array[String] = ["mouse", "rat", "frog", "robin", "cat", "mole"]
const SUMMON_AHEAD: Dictionary = {
	"mouse": 18.0, "rat": 25.0, "frog": 15.0, "robin": 30.0, "cat": 55.0, "mole": 25.0
}
const SUMMON_ROBIN_FROM: float = 150.0

## Whether any of these giants may come at all (a smoke run's giants=0 keeps them off).
static var allowed: bool = true

## The mode (Burrow) and its map.
var mode: GameMode
var map: MapInfo
var rat_enabled: bool = true
var frog_enabled: bool = true
var mole_enabled: bool = true
var robin_enabled: bool = true
var cat_enabled: bool = true

## Saved: the rat's nest and the frog's home (INF before they are placed), their health as last
## seen, and how many more dusks each place stands empty; the visitors that came this day (or
## night) already.
var rat_nest: Vector3 = Vector3.INF
var rat_health: float = Rat.RAT_HEALTH
var rat_away: int = 0
var frog_home: Vector3 = Vector3.INF
var frog_health: float = Frog.MAX_HEALTH
var frog_away: int = 0
var visited: Array[String] = []

var rat: Rat
var frog: Frog
var mole: Mole
var robin: Robin
var cat: Cat

var _rat_nest_node: Node3D
var _told: Dictionary = {}


## The host's start: places the homes (the first time), moves the residents in.
func begin(burrow: GameMode, state: Dictionary) -> void:
	mode = burrow
	map = burrow.map
	import_state(state)
	if not allowed:
		rat_enabled = false
		frog_enabled = false
		mole_enabled = false
		robin_enabled = false
		cat_enabled = false
	if rat_enabled:
		if rat_nest == Vector3.INF:
			rat_nest = _rat_nest_spot()
		if rat_away <= 0:
			_spawn_rat()
	if frog_enabled:
		if frog_home == Vector3.INF:
			frog_home = _frog_home_spot()
		if frog_away <= 0:
			_spawn_frog()
	present()


## Every machine: the rat's nest where the state says, once.
func present() -> void:
	if _rat_nest_node == null and rat_nest != Vector3.INF and is_inside_tree():
		_rat_nest_node = MouseModel.build_nest(
			_parent(), rat_nest, hash([LoadingScreen.last_terrain_seed, "rat_nest"])
		)
		_rat_nest_node.name = "RatNest"
		_rat_nest_node.scale = Vector3.ONE * Rat.SIZE


func tick(_delta: float) -> void:
	var cycle: DayCycle = mode.get("cycle") as DayCycle
	var night: bool = cycle.is_night()
	var wet: bool = false
	var weather: Weather = mode.get("weather") as Weather
	if weather != null:
		wet = weather.is_raining()
	if _alive(rat):
		rat.night = night
		rat_health = rat.health.health
	if _alive(frog):
		frog.night = night
		frog.wet = wet
		frog_health = frog.health.health
	if _alive(mole):
		# A mole summoned with no queen about keeps the den it was given.
		var den: Vector3 = _den()
		if den != Vector3.INF:
			mole.den = den
		mole.queen = mode.get("queen") as Node3D
	_visit(cycle)


## The visitors due now (each once a day or night): the seed's roll and its hour.
func _visit(cycle: DayCycle) -> void:
	var day: int = int(mode.get("nights")) + 1
	var night: bool = cycle.is_night()
	var share: float = (
		(cycle.time - DayCycle.DAY_SECONDS) / DayCycle.NIGHT_SECONDS
		if night
		else cycle.time / DayCycle.DAY_SECONDS
	)
	if not night:
		if robin_enabled and robin == null and _due("robin", day, share):
			_send_robin()
		if cat_enabled and cat == null and _due("cat", day, share):
			_send_cat()
	elif mole_enabled and mole == null and bool(mode.get("founded")) and _due("mole", day, share):
		_send_mole()


## Whether a visitor comes this day (or night) and its hour has come, and it has not yet.
func _due(kind: String, day: int, share: float) -> bool:
	if visited.has(kind):
		return false
	var from: int = {"robin": ROBIN_FROM_DAY, "cat": CAT_FROM_DAY, "mole": MOLE_FROM_NIGHT}[kind]
	var chance: float = {"robin": ROBIN_CHANCE, "cat": CAT_CHANCE, "mole": MOLE_CHANCE}[kind]
	if day < from:
		return false
	var roll := RandomNumberGenerator.new()
	roll.seed = hash([LoadingScreen.last_terrain_seed, kind, day])
	if roll.randf() >= chance:
		return false
	return share >= roll.randf_range(VISIT_WINDOW.x, VISIT_WINDOW.y)


## Dusk: the day's visitors go; the residents' empty homes count down.
func dusk() -> void:
	visited.erase("robin")
	visited.erase("cat")
	if _alive(robin):
		robin.leave()
	if _alive(cat):
		cat.leave()
	if rat_enabled and rat_nest != Vector3.INF and not _alive(rat):
		rat_away -= 1
		if rat_away <= 0:
			_spawn_rat()
			_announce("A rat has moved into the crawlspace.", 4.0)
	if frog_enabled and frog_home != Vector3.INF and not _alive(frog):
		frog_away -= 1
		if frog_away <= 0:
			_spawn_frog()
			_announce("A new frog has come to the water.", 4.0)


## Dawn: the night's mole digs away, carcasses are gone.
func dawn() -> void:
	visited.erase("mole")
	if _alive(mole):
		mole.leave()
	if _carcass(rat):
		rat.queue_free()
		rat = null
	if _carcass(frog):
		frog.queue_free()
		frog = null
	if _carcass(mole):
		mole.queue_free()
		mole = null
	if _carcass(robin):
		robin.queue_free()
		robin = null
	if _carcass(cat):
		cat.queue_free()
		cat = null


func export_state() -> Dictionary:
	return {
		"rat": {"nest": rat_nest, "health": rat_health, "away": rat_away},
		"frog": {"home": frog_home, "health": frog_health, "away": frog_away},
		"visited": visited.duplicate(),
	}


func import_state(state: Dictionary) -> void:
	var rat_state: Dictionary = state.get("rat", {})
	rat_nest = rat_state.get("nest", rat_nest)
	rat_health = float(rat_state.get("health", rat_health))
	rat_away = int(rat_state.get("away", rat_away))
	var frog_state: Dictionary = state.get("frog", {})
	frog_home = frog_state.get("home", frog_home)
	frog_health = float(frog_state.get("health", frog_health))
	frog_away = int(frog_state.get("away", frog_away))
	visited.assign(state.get("visited", visited))


# --- The rat -----------------------------------------------------------------------------------


func _spawn_rat() -> void:
	if rat_nest == Vector3.INF:
		return
	_rat_at(rat_nest, _house_rect())
	rat.health.health = clampf(rat_health, 1.0, Rat.RAT_HEALTH)
	rat_away = 0


func _rat_at(nest_at: Vector3, range_rect: Rect2) -> void:
	rat = Rat.spawn_rat(_parent(), nest_at, map, _terrain())
	rat.store = Vector3.INF
	rat.range_rect = range_rect
	rat.slain.connect(_on_rat_slain)


func _on_rat_slain() -> void:
	_feast(rat.global_position, RAT_FEAST, 9.0)
	rat_away = RAT_RETURN_NIGHTS
	rat_health = Rat.RAT_HEALTH
	_announce("The rat is dead: %d food lies in the crawlspace." % RAT_FEAST, 5.0)


## The rat's nest, from the seed: in the crawlspace, toward one of its corners, on its floor
## and clear of the piers. INF on a map without a crawlspace.
func _rat_nest_spot() -> Vector3:
	var house: Rect2 = _house_rect()
	if not house.has_area():
		return Vector3.INF
	var roll := RandomNumberGenerator.new()
	roll.seed = hash([LoadingScreen.last_terrain_seed, "rat_nest"])
	var solid: ChunkedTerrainWorld = map.editable_terrain()
	for attempt: int in 16:
		var across := Vector2(
			roll.randf_range(RAT_NEST_INSET.x, RAT_NEST_INSET.y),
			roll.randf_range(RAT_NEST_INSET.x, RAT_NEST_INSET.y)
		)
		if roll.randf() < 0.5:
			across.x = 1.0 - across.x
		if roll.randf() < 0.5:
			across.y = 1.0 - across.y
		var column: Vector2 = house.position + house.size * across
		var ground: Dictionary = map.ground_hit(Vector3(column.x, 0.0, column.y))
		if ground.is_empty():
			continue
		var spot: Vector3 = ground.position
		if solid != null and solid.is_solid_at(spot + Vector3.UP * 4.0):
			continue
		return spot
	return Vector3.INF


# --- The frog ----------------------------------------------------------------------------------


func _spawn_frog() -> void:
	if frog_home == Vector3.INF:
		return
	_frog_at(frog_home)
	frog.health.health = clampf(frog_health, 1.0, Frog.MAX_HEALTH)
	frog_away = 0


func _frog_at(home_at: Vector3) -> void:
	frog = Frog.spawn(_parent(), home_at, map, _terrain())
	frog.slain.connect(_on_frog_slain)
	frog.caught.connect(func() -> void: _tell("frog", "The frog's tongue took a bug.", 2.5, 25.0))


func _on_frog_slain() -> void:
	_feast(frog.global_position, FROG_FEAST, 6.0)
	frog_away = FROG_RETURN_NIGHTS
	frog_health = Frog.MAX_HEALTH
	_announce("The frog is dead: %d food lies by the water." % FROG_FEAST, 5.0)


## The frog's home, from the seed: a spot of dry ground on the shore of the yard's lakes or
## rivers, away from the house; with none, the yard's lowest ground (where the rain gathers).
## INF on a map without a yard's ground to sample.
func _frog_home_spot() -> Vector3:
	var yard: Rect2 = _yard()
	var height_terrain: Node3D = map.world
	if height_terrain == null or not height_terrain.has_method("get_surface_height_at"):
		return Vector3.INF
	var water_terrain: ChunkedTerrainWorld = map.editable_terrain()
	var keep_off: Rect2 = _house_rect().grow(POND_HOUSE_MARGIN)
	var columns_x: int = int(yard.size.x / POND_GRID)
	var columns_z: int = int(yard.size.y / POND_GRID)
	var wet: Dictionary = {}
	var heights: Dictionary = {}
	for column_x: int in columns_x:
		for column_z: int in columns_z:
			var at := Vector3(
				yard.position.x + (column_x + 0.5) * POND_GRID,
				0.0,
				yard.position.y + (column_z + 0.5) * POND_GRID
			)
			at.y = float(height_terrain.call("get_surface_height_at", at))
			var cell := Vector2i(column_x, column_z)
			heights[cell] = at
			wet[cell] = MapInfo.in_generated_water(water_terrain, at)
	var shore: Array[Vector3] = []
	var lowest: Vector3 = Vector3.INF
	for cell: Vector2i in heights:
		var at: Vector3 = heights[cell]
		if bool(wet[cell]) or (keep_off.has_area() and keep_off.has_point(Vector2(at.x, at.z))):
			continue
		if lowest == Vector3.INF or at.y < lowest.y:
			lowest = at
		for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if bool(wet.get(cell + step, false)):
				shore.append(at)
				break
	if shore.is_empty():
		return lowest
	var roll := RandomNumberGenerator.new()
	roll.seed = hash([LoadingScreen.last_terrain_seed, "frog_home"])
	return shore[roll.randi() % shore.size()]


# --- The visitors ------------------------------------------------------------------------------


func _send_robin() -> void:
	visited.append("robin")
	var middle: Vector3 = _colony_middle()
	if middle == Vector3.INF:
		return
	var turn: float = randf() * TAU
	var landing: Vector3 = Vector3.INF
	for attempt: int in 8:
		var spot: Vector3 = (
			middle
			+ Vector3(cos(turn), 0.0, sin(turn)) * randf_range(ROBIN_LANDING.x, ROBIN_LANDING.y)
		)
		turn += 0.8
		if _house_rect().grow(10.0).has_point(Vector2(spot.x, spot.z)):
			continue
		var ground: Dictionary = map.ground_hit(spot)
		landing = ground.position if not ground.is_empty() else _surface(spot)
		break
	if landing == Vector3.INF:
		return
	# In from the side away from the house, so it never flies through it.
	var away: Vector3 = Vector3(cos(turn), 0.0, sin(turn))
	var house: Rect2 = _house_rect()
	if house.has_area():
		var middle_2d: Vector2 = house.get_center()
		var out: Vector3 = Vector3(landing.x - middle_2d.x, 0.0, landing.z - middle_2d.y)
		if out.length() > 1.0:
			away = out.normalized().rotated(Vector3.UP, randf_range(-0.6, 0.6))
	_robin_in(landing + away * ROBIN_FROM + Vector3.UP * Robin.SKY_HEIGHT, landing)
	_announce("A robin is coming down by the colony. Get under earth!", 4.0)


func _robin_in(from: Vector3, landing: Vector3) -> void:
	robin = Robin.spawn(_parent(), from, landing, map, _terrain())
	robin.keep_out = _house_rect()
	robin.slain.connect(_on_robin_slain)
	robin.gone.connect(_on_gone.bind("robin"))
	robin.fled.connect(func() -> void: _announce("The robin takes fright and flies off.", 3.0))


func _on_robin_slain() -> void:
	_feast(robin.global_position, ROBIN_FEAST, 14.0)
	_announce("The robin is down: %d food lies where it fell." % ROBIN_FEAST, 5.0)


func _send_cat() -> void:
	visited.append("cat")
	var house: Rect2 = _house_rect()
	var middle: Vector3 = _colony_middle()
	if not house.has_area() or middle == Vector3.INF:
		return
	_cat_out(_door(house, middle), middle)
	_announce("The cat has been let out. It hunts what moves.", 4.0)


func _cat_out(door: Vector3, lure: Vector3) -> void:
	cat = Cat.spawn(_parent(), door, map, _terrain())
	cat.keep_out = _house_rect()
	cat.lure = lure
	cat.slain.connect(_on_cat_slain)
	cat.gone.connect(_on_gone.bind("cat"))
	cat.fled.connect(func() -> void: _announce("The cat has had enough and goes in.", 3.0))


## Where the cat comes out: the foot of the house's wall nearest the colony, out from it.
func _door(house: Rect2, toward: Vector3) -> Vector3:
	var near := Vector2(
		clampf(toward.x, house.position.x, house.end.x),
		clampf(toward.z, house.position.y, house.end.y)
	)
	var middle: Vector2 = house.get_center()
	var out: Vector2 = near - middle
	# Out through the nearest wall, square to it.
	var to_x: float = minf(absf(near.x - house.position.x), absf(near.x - house.end.x))
	var to_z: float = minf(absf(near.y - house.position.y), absf(near.y - house.end.y))
	if to_x < to_z:
		near.x = house.position.x if out.x < 0.0 else house.end.x
		near.x += -CAT_DOOR_OUT if out.x < 0.0 else CAT_DOOR_OUT
	else:
		near.y = house.position.y if out.y < 0.0 else house.end.y
		near.y += -CAT_DOOR_OUT if out.y < 0.0 else CAT_DOOR_OUT
	var spot := Vector3(near.x, 0.0, near.y)
	var ground: Dictionary = map.ground_hit(spot)
	return ground.position if not ground.is_empty() else _surface(spot)


func _on_cat_slain() -> void:
	_feast(cat.global_position, CAT_FEAST, 20.0)
	_announce("The cat is dead: %d food lies where it fell." % CAT_FEAST, 5.0)


func _send_mole() -> void:
	visited.append("mole")
	var den: Vector3 = _den()
	if den == Vector3.INF:
		return
	var roll := RandomNumberGenerator.new()
	roll.seed = hash([LoadingScreen.last_terrain_seed, "mole", int(mode.get("nights"))])
	var turn: float = roll.randf() * TAU
	var start: Vector3 = den + Vector3(cos(turn), 0.0, sin(turn)) * MOLE_FROM
	start.y = minf(_surface(start).y - MOLE_DEPTH, den.y)
	_mole_in(start, den)
	_announce("The ground trembles: a mole is digging toward the queen.", 5.0)


func _mole_in(start: Vector3, den: Vector3) -> void:
	mole = Mole.spawn(_parent(), start, den, map, _terrain())
	mole.queen = mode.get("queen") as Node3D
	mole.slain.connect(_on_mole_slain)
	mole.gone.connect(_on_gone.bind("mole"))
	mole.fled.connect(func() -> void: _announce("The mole turns and digs away.", 3.0))
	mole.ate_egg.connect(func() -> void: _announce("The mole is eating the queen's eggs!", 3.0))


func _on_mole_slain() -> void:
	# Its tunnel's floor, not the surface over it.
	for index: int in MOLE_FEAST:
		var offset := Vector3(randf_range(-4.0, 4.0), 0.6, randf_range(-4.0, 4.0))
		mode.call("drop_food", mole.global_position + offset)
	_announce("The mole is dead: %d food lies in its tunnel." % MOLE_FEAST, 5.0)


func _on_gone(kind: String) -> void:
	match kind:
		"robin":
			if robin != null:
				robin.queue_free()
			robin = null
		"cat":
			if cat != null:
				cat.queue_free()
			cat = null
		"mole":
			if mole != null:
				mole.queue_free()
			mole = null


# --- Summoned (debug) --------------------------------------------------------------------------


## Debug, from the pause menu (the host's): a giant of a kind (SUMMONS, but the mouse, which the
## mode keeps) brought in now, ahead of `from` along `facing`, whatever the day, the seed's roll
## or the switches. One of the kind already here goes. A summoned rat or frog makes its home
## where it came (the saved home stays as it was, for the next one); a robin lands there, the
## cat comes out there and prowls round `from`, and a mole digs up from under it toward the
## queen (or `from`, with no queen). Nothing is marked visited, so the day's visits still come.
func summon(kind: String, from: Vector3, facing: Vector3) -> void:
	var spot: Vector3 = summon_spot(from, facing, float(SUMMON_AHEAD.get(kind, 20.0)))
	match kind:
		"rat":
			_dismiss(rat)
			var house: Rect2 = _house_rect()
			_rat_at(spot, house if house.has_point(Vector2(spot.x, spot.z)) else Rect2())
			rat_away = 0
		"frog":
			_dismiss(frog)
			_frog_at(spot)
			frog_away = 0
		"robin":
			_dismiss(robin)
			var away: Vector3 = _flat_direction(spot - from, facing)
			_robin_in(spot + away * SUMMON_ROBIN_FROM + Vector3.UP * Robin.SKY_HEIGHT, spot)
		"cat":
			_dismiss(cat)
			_cat_out(spot, from)
		"mole":
			_dismiss(mole)
			var den: Vector3 = _den()
			if den == Vector3.INF:
				den = from
			_mole_in(Vector3(spot.x, minf(spot.y - MOLE_DEPTH, den.y), spot.z), den)
		_:
			return
	_announce("Summoned: the %s." % kind, 3.0)


## The ground `ahead` metres from `from` along `facing` (flattened).
func summon_spot(from: Vector3, facing: Vector3, ahead: float) -> Vector3:
	var spot: Vector3 = from + _flat_direction(facing, Vector3.FORWARD) * ahead
	var ground: Dictionary = map.ground_hit(spot)
	return ground.position if not ground.is_empty() else _surface(spot)


static func _flat_direction(direction: Vector3, fallback: Vector3) -> Vector3:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length() < 0.01:
		flat = Vector3(fallback.x, 0.0, fallback.z)
	return flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD


static func _dismiss(giant: Variant) -> void:
	if giant != null and is_instance_valid(giant):
		(giant as Node).queue_free()


# --- Shared ------------------------------------------------------------------------------------


## Where the queen is (or her egg): the mole's den. INF with no queen.
func _den() -> Vector3:
	var queen: Node3D = mode.get("queen") as Node3D
	if queen != null and is_instance_valid(queen):
		return queen.global_position
	return Vector3.INF


func _colony_middle() -> Vector3:
	if bool(mode.get("founded")):
		return mode.get("home")
	return mode.get("queen_position")


func _feast(spot: Vector3, count: int, spread: float) -> void:
	for index: int in count:
		mode.call("drop_food", map.ground_point_near(spot, 1.0, spread, 0.4))


func _announce(text: String, seconds: float) -> void:
	mode.announce(text, seconds)


## An announcement at most every `every` seconds of a kind.
func _tell(kind: String, text: String, seconds: float, every: float) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - float(_told.get(kind, -INF)) < every:
		return
	_told[kind] = now
	_announce(text, seconds)


func _house_rect() -> Rect2:
	if not is_inside_tree():
		return Rect2()
	for node: Node in get_tree().get_nodes_in_group(&"map_ceiling"):
		if node.has_method("get_house_rect"):
			return node.call("get_house_rect")
	return Rect2()


func _yard() -> Rect2:
	if map.open_area.has_area():
		return map.open_area
	return Rect2(map.bounds.position.x, map.bounds.position.z, map.bounds.size.x, map.bounds.size.z)


func _surface(spot: Vector3) -> Vector3:
	if map.world != null and map.world.has_method("get_surface_height_at"):
		spot.y = float(map.world.call("get_surface_height_at", spot))
	return spot


func _terrain() -> Node3D:
	return map.world if map.world != null else map.editable_terrain()


func _parent() -> Node:
	return mode.get_parent() if mode != null else get_parent()


static func _alive(giant: Variant) -> bool:
	return giant != null and is_instance_valid(giant) and (giant as Giant).is_alive()


static func _carcass(giant: Variant) -> bool:
	return giant != null and is_instance_valid(giant) and not (giant as Giant).is_alive()
