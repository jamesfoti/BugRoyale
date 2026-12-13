class_name Weather
extends Node
## Rain and storms over a map under the open sky. The forecast comes from the world's seed
## and the clock alone (forecast_at): time is cut into SPELL_SECONDS spells, and each spell,
## by its own draw, is dry or brings one shower that builds, peaks and dies away inside it;
## some of the showers are storms, with lightning. Every machine works out the same weather
## from the same clock, so nothing about it is sent. The wind comes the same way (wind_at): it
## drifts round and rises and falls, gusts, and blows hard in a storm; it leans the rain and
## drives fire (FireSystem) in the open.
##
## What it looks like: cloud greys the sky and dims the sun and the light (the DayCycle's
## overcast), rain streaks fall round the camera and stop on whatever they hit, the air
## thickens to a grey haze (the Atmosphere asks get_haze()), and in a storm lightning flashes.
## Under a roof (a lighting zone: the house, the crawlspace) or underground the rain is not
## shown.
##
## What it does (on the host): the rain falls as water in the terrain's liquids, in the open
## part of the map round the player. Each drop runs downhill over the ground's shape to where
## it would settle (downhill_from) and is poured there, so puddles gather in the dips, ponds
## in the hollows and the lakes rise; rain over a dug hole falls into it, and runs on down
## any tunnel from there. Where the water was poured is kept (as pools), and once the rain
## has stopped they dry up a little at a time. The pools are saved with the world and poured
## back when it loads, as the terrain does not keep its liquids.

signal rain_began(storm: bool)
signal rain_ended

## One spell of weather, the share of spells with a shower, the share of showers that are
## storms, and how long a shower takes to build and to die away. The first spell of a world
## is always dry.
const SPELL_SECONDS: float = 240.0
const RAIN_CHANCE: float = 0.45
const STORM_CHANCE: float = 0.4
const RAMP_SECONDS: float = 30.0
## The cloud comes this many seconds before the rain and goes this long after it.
const CLOUD_LEAD: float = 25.0
## Rain from this strength on counts as raining (rain_began, the status line).
const RAINING: float = 0.05
## The rain streaks: how many at the heaviest, how far round the camera and how high over it
## they start, their size and speed in real metres (times the map's scale), how fast the
## rain shows or hides, and frames between looks for a roof.
const STREAKS: int = 6000
const STREAK_REACH: float = 45.0
const STREAK_HEIGHT: float = 40.0
## (Thinner or fainter than this, they did not show from the camera behind a bug, by night least
## of all.)
const STREAK_SIZE := Vector3(0.0025, 0.03, 0.0025)
const STREAK_COLOR := Color(0.78, 0.82, 0.9, 0.75)
const STREAK_SPEED: float = 0.5
const SHELTER_RATE: float = 2.0
const SHELTER_EVERY: int = 10
## Lightning in a storm: seconds between strikes, and how fast a flash fades.
const STRIKE_GAP_MIN: float = 4.0
const STRIKE_GAP_MAX: float = 14.0
const FLASH_FADE: float = 4.0
## The water: drops a second at the heaviest, each this many cubic metres, falling within
## RAIN_REACH metres of the player. A drop runs downhill in DOWNHILL_STEP metre steps,
## DOWNHILL_STEPS at most. Pools closer than POOL_MERGE metres are one; at most POOLS are
## kept, and the oldest beyond that are left to the ground. Dry weather takes a pool's water
## back over DRY_SECONDS (a share each POOL_DRY_EVERY seconds), from within POOL_REACH metres.
const DROPS_PER_SECOND: float = 10.0
const DROP_VOLUME: float = 1.0
const RAIN_REACH: float = 140.0
const DOWNHILL_STEP: float = 2.0
const DOWNHILL_STEPS: int = 40
const POOL_MERGE: float = 4.0
const POOLS: int = 400
const DRY_SECONDS: float = 420.0
const POOL_DRY_EVERY: float = 1.0
const POOL_REACH: float = 6.0
## The least a pool dries by each time, so the last of a puddle does not linger for ever.
const POOL_DRY_LEAST: float = 0.01
## A drop that hits ground this far under the surface's shape fell into a dug hole.
const HOLE_DEPTH: float = 2.0
## The wind (wind_at), 0 (still) to 1 (a gale), across the ground: its way drifts round over
## WIND_TURN_SECONDS, its strength rises and falls over WIND_SPELL_SECONDS (calm more often
## than not), and gusts of up to GUST come and go over GUST_SECONDS. A shower brings wind of
## at least RAIN_WIND times its rain, a storm STORM_WIND times. From WINDY on the status line
## says so. The rain streaks lean WIND_SLANT of the way over in a gale.
const WIND_TURN_SECONDS: float = 300.0
const WIND_SPELL_SECONDS: float = 90.0
const GUST_SECONDS: float = 5.0
const GUST: float = 0.25
const RAIN_WIND: float = 0.5
const STORM_WIND: float = 0.95
const WINDY: float = 0.55
const WIND_SLANT: float = 0.4
## The visual layer of what the rain falls through (tree canopies): the drops' heightfield
## leaves it out, so streaks show under a tree. Cameras and lights see every layer.
const RAIN_THROUGH_LAYER: int = 1 << 11
## The most add_liquid places in one call.
const POUR_MAX: float = 5.0
## Ground that has never held liquid has no cells for it until they are asked for (the first
## pour asks and places nothing): water not placed yet is tried again each frame for this
## many frames, at most POURS_WAITING lots at once.
const POUR_WAIT_FRAMES: int = 240
const POURS_WAITING: int = 300

## The world's seed, and seconds since the world began (the mode sets it from its clock).
var world_seed: int = 0
var elapsed: float = 0.0
## Rain to show and pour whatever the forecast (0 to 1), or -1 to follow the forecast. For
## probes and tests.
var forced: float = -1.0
## Wind to blow whatever the forecast (across the ground, 0 to 1 long), or INF to follow it.
## For probes and tests.
var forced_wind: Vector3 = Vector3.INF
## Real metres to world metres for the streaks (the map's structure scale).
var structure_scale: float = 80.0
## Whether this machine pours and dries the water (the host).
var pours: bool = true

var _map: MapInfo
var _cycle: DayCycle
var _rain: float = 0.0
var _cloud: float = 0.0
var _storm: bool = false
var _raining: bool = false
var _wind: Vector3 = Vector3.ZERO
var _streak_process: ParticleProcessMaterial
## How much of the rain the camera sees (0 under a roof or underground), eased.
var _exposure: float = 1.0
var _exposure_target: float = 1.0
var _frame: int = 0
## The rain is to be shown full at once (out from shelter, or the camera jumped): the streaks
## are born at the top of their column and would take their lifetime to fill down to the view.
var _refill: bool = false
var _last_camera: Vector3 = Vector3.INF
var _streaks: GPUParticles3D
var _streak_field: GPUParticlesCollisionHeightField3D
var _next_strike: float = 0.0
var _flash: float = 0.0
var _rng := RandomNumberGenerator.new()
var _drops_owed: float = 0.0
var _dry_left: float = 0.0
## Where rain water was poured: [{"at": Vector3, "volume": float}], oldest first.
var _pools: Array[Dictionary] = []
## Pools from a save, poured back once the ground under each is built.
var _to_pour_back: Array[Dictionary] = []
## Water not placed yet: [{"at": Vector3, "volume": float, "frames": int left}].
var _waiting: Array[Dictionary] = []


## Puts the weather over a map: the day cycle it greys (or none), the world's seed, the map's
## structure scale (real metres to world metres), and the streaks.
func setup(map: MapInfo, cycle: DayCycle, seed_value: int, map_scale: float) -> void:
	structure_scale = map_scale
	_map = map
	_cycle = cycle
	world_seed = seed_value
	_rng.seed = seed_value
	add_to_group(Atmosphere.WEATHER_GROUP)
	_build_streaks()


# --- The forecast --------------------------------------------------------------------------------


## The weather at a moment of a world: {"rain": 0 to 1, "storm": bool}. The spell the moment
## falls in draws, from the seed and its number alone, whether it rains, how hard, when in
## the spell and for how long.
static func forecast_at(seed_value: int, seconds: float) -> Dictionary:
	var spell: int = floori(seconds / SPELL_SECONDS)
	if spell <= 0:
		return {"rain": 0.0, "storm": false}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, spell])
	if rng.randf() >= RAIN_CHANCE:
		return {"rain": 0.0, "storm": false}
	var storm: bool = rng.randf() < STORM_CHANCE
	var peak: float = rng.randf_range(0.75, 1.0) if storm else rng.randf_range(0.3, 0.8)
	var length: float = rng.randf_range(SPELL_SECONDS * 0.35, SPELL_SECONDS * 0.6)
	# Room for the cloud before and after, inside the spell.
	var start: float = rng.randf_range(CLOUD_LEAD, SPELL_SECONDS - length - CLOUD_LEAD)
	var into: float = seconds - spell * SPELL_SECONDS - start
	var ramp: float = minf(RAMP_SECONDS, length * 0.5)
	var strength: float = minf(
		smoothstep(0.0, ramp, into), 1.0 - smoothstep(length - ramp, length, into)
	)
	return {"rain": peak * maxf(strength, 0.0), "storm": storm and strength > 0.0}


## The wind at a moment of a world, across the ground (y 0): its length is its strength, 0
## (still) to 1 (a gale). From the seed and the clock alone, and it changes smoothly.
static func wind_at(seed_value: int, seconds: float) -> Vector3:
	var turn: float = _smooth_draw(seed_value, 1, seconds / WIND_TURN_SECONDS) * TAU * 1.5
	var strength: float = pow(_smooth_draw(seed_value, 2, seconds / WIND_SPELL_SECONDS), 1.6)
	var gust: float = _smooth_draw(seed_value, 3, seconds / GUST_SECONDS) * 2.0 - 1.0
	strength += GUST * maxf(gust, 0.0) * (0.4 + strength)
	var weather: Dictionary = forecast_at(seed_value, seconds)
	var rain: float = float(weather["rain"])
	strength = maxf(strength, rain * (STORM_WIND if bool(weather["storm"]) else RAIN_WIND))
	return Vector3(cos(turn), 0.0, sin(turn)) * clampf(strength, 0.0, 1.0)


## A value from 0 to 1 that wanders smoothly along `along`: a draw at each whole number (from
## the seed and a channel), eased between.
static func _smooth_draw(seed_value: int, channel: int, along: float) -> float:
	var step: int = floori(along)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, channel, step])
	var from: float = rng.randf()
	rng.seed = hash([seed_value, channel, step + 1])
	var to: float = rng.randf()
	return lerpf(from, to, smoothstep(0.0, 1.0, along - step))


## The wind now, across the ground; its length is its strength (0 to 1).
func get_wind() -> Vector3:
	return _wind


## Whether a point is out of the rain and the wind: off the map's open area (in the house,
## under it), or down in the ground.
func is_sheltered(at: Vector3) -> bool:
	if not _in_the_open(at):
		return true
	var terrain: ChunkedTerrainWorld = _map.editable_terrain() if _map != null else null
	if terrain == null or not terrain.has_method("get_surface_height_at"):
		return false
	return at.y < float(terrain.call("get_surface_height_at", at)) - Atmosphere.UNDER_DEPTH


## How heavy the rain is now (0 to 1).
func get_rain() -> float:
	return _rain


## The haze the rain lays over the air outside (0 to 1), for the Atmosphere.
func get_haze() -> float:
	return _rain * _exposure


func is_raining() -> bool:
	return _raining


func is_storm() -> bool:
	return _raining and _storm


## "Rain", "Storm", "Windy" or "" for the status line.
func label() -> String:
	if not _raining:
		return "Windy" if _wind.length() >= WINDY else ""
	return "Storm" if _storm else "Rain"


func _process(delta: float) -> void:
	var now: Dictionary = forecast_at(world_seed, elapsed)
	_rain = float(now["rain"]) if forced < 0.0 else forced
	_storm = bool(now["storm"]) if forced < 0.0 else forced >= 0.75
	_wind = wind_at(world_seed, elapsed) if forced_wind == Vector3.INF else forced_wind
	var ahead: float = float(forecast_at(world_seed, elapsed + CLOUD_LEAD)["rain"])
	var behind: float = float(forecast_at(world_seed, elapsed - CLOUD_LEAD)["rain"])
	var cloud_target: float = clampf(maxf(_rain, maxf(ahead, behind)) * 1.25, 0.0, 1.0)
	_cloud = move_toward(_cloud, cloud_target, delta / CLOUD_LEAD)
	var raining: bool = _rain >= RAINING
	if raining != _raining:
		_raining = raining
		if raining:
			rain_began.emit(_storm)
		else:
			rain_ended.emit()
	_look_for_shelter(delta)
	_show(delta)
	if pours:
		_pour_waiting()
		_pour(delta)
		_dry(delta)
		_pour_back()


# --- What it looks like --------------------------------------------------------------------------


func _build_streaks() -> void:
	_streaks = GPUParticles3D.new()
	_streaks.name = "Rain"
	_streaks.top_level = true
	_streaks.amount = STREAKS
	_streaks.amount_ratio = 0.0
	var fall_speed: float = STREAK_SPEED * structure_scale
	_streaks.lifetime = STREAK_HEIGHT * 2.0 / fall_speed
	# A start (and a refill) runs a whole lifetime at once: the column full, not filling.
	_streaks.preprocess = _streaks.lifetime
	_streaks.local_coords = false
	_streaks.visibility_aabb = AABB(
		Vector3(-STREAK_REACH, -STREAK_HEIGHT * 1.5, -STREAK_REACH),
		Vector3(STREAK_REACH * 2.0, STREAK_HEIGHT * 2.5, STREAK_REACH * 2.0)
	)
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(STREAK_REACH, 1.0, STREAK_REACH)
	process.direction = Vector3.DOWN
	process.spread = 2.0
	process.initial_velocity_min = fall_speed
	process.initial_velocity_max = fall_speed * 1.2
	process.gravity = Vector3.ZERO
	process.color = STREAK_COLOR
	process.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	# The streaks point the way they fall, so they lean with the wind.
	process.particle_flag_align_y = true
	_streak_process = process
	_streaks.process_material = process
	_streaks.collision_base_size = STREAK_SIZE.y * structure_scale * 0.5
	var streak := BoxMesh.new()
	streak.size = STREAK_SIZE * structure_scale
	_streaks.draw_pass_1 = streak
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_streaks.material_override = material
	add_child(_streaks)
	# The drops stop on whatever is under them: the ground, a bed, the roof, a leaf.
	_streak_field = GPUParticlesCollisionHeightField3D.new()
	_streak_field.name = "RainStops"
	_streak_field.top_level = true
	_streak_field.size = Vector3(STREAK_REACH * 2.4, STREAK_HEIGHT * 3.0, STREAK_REACH * 2.4)
	_streak_field.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_256
	_streak_field.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	_streak_field.heightfield_mask = 0xFFFFF & ~RAIN_THROUGH_LAYER
	add_child(_streak_field)


## Under a roof (a lighting zone) or underground, the rain is not shown.
func _look_for_shelter(delta: float) -> void:
	_frame += 1
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera != null and _frame % SHELTER_EVERY == 1:
		var target: float = 0.0 if _sheltered(camera.global_position) else 1.0
		if target > _exposure_target:
			# Out into the rain: all of it at once, as stepping out from a roof.
			_exposure = target
			_refill = true
		_exposure_target = target
	_exposure = move_toward(_exposure, _exposure_target, delta * SHELTER_RATE)


func _sheltered(at: Vector3) -> bool:
	for node: Node in get_tree().get_nodes_in_group(Atmosphere.ZONE_GROUP):
		var zone: Dictionary = node.call("get_zone")
		if not zone.is_empty() and (zone["box"] as AABB).has_point(at):
			return true
	var worlds: Array[ChunkedTerrainWorld] = MapInfo.terrain_worlds(get_tree())
	if worlds.is_empty():
		return false
	var space: PhysicsDirectSpaceState3D = worlds[0].get_world_3d().direct_space_state
	return Atmosphere.is_underground_at(worlds[0], space, at)


func _show(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera != null:
		var above: Vector3 = camera.global_position + Vector3.UP * STREAK_HEIGHT
		_streaks.global_position = above
		_streak_field.global_position = camera.global_position + Vector3.UP * STREAK_HEIGHT * 0.5
		# A jump (a respawn, a teleport) leaves the falling streaks behind.
		if (
			_last_camera != Vector3.INF
			and camera.global_position.distance_to(_last_camera) > STREAK_REACH
		):
			_refill = true
		_last_camera = camera.global_position
	_streaks.amount_ratio = clampf(_rain * _exposure, 0.0, 1.0)
	_streaks.emitting = _streaks.amount_ratio > 0.0
	if _refill and _streaks.emitting:
		_refill = false
		_streaks.restart()
	if _streaks.emitting:
		_streak_process.direction = (Vector3.DOWN + _wind * WIND_SLANT).normalized()
	if _raining and _storm:
		_next_strike -= delta
		if _next_strike <= 0.0:
			_next_strike = _rng.randf_range(STRIKE_GAP_MIN, STRIKE_GAP_MAX)
			_flash = 1.0
	# A strike flickers: bright, a dip, bright again, then fades.
	_flash = maxf(_flash - delta * FLASH_FADE, 0.0)
	var flicker: float = _flash * (0.35 if _flash > 0.55 and _flash < 0.75 else 1.0)
	if _cycle != null:
		_cycle.overcast = _cloud
		_cycle.flash = flicker * maxf(_exposure, 0.3)


# --- What it does --------------------------------------------------------------------------------


## The rain's water: drops owed this frame, each poured where it would settle.
func _pour(delta: float) -> void:
	_drops_owed += _rain * DROPS_PER_SECOND * delta
	var terrain: ChunkedTerrainWorld = _map.editable_terrain() if _map != null else null
	var center: Vector3 = _rain_center()
	while _drops_owed >= 1.0:
		_drops_owed -= 1.0
		if terrain == null or center == Vector3.INF:
			continue
		var turn: float = _rng.randf() * TAU
		var out: float = sqrt(_rng.randf()) * RAIN_REACH
		var spot: Vector3 = center + Vector3(cos(turn), 0.0, sin(turn)) * out
		_drop(terrain, spot)


## Where the rain falls round: the local player (the host's own bug), or nowhere yet.
func _rain_center() -> Vector3:
	var mode: GameMode = get_parent() as GameMode
	if mode == null or mode.local_fighter == null or mode.local_fighter.body == null:
		return Vector3.INF
	return mode.local_fighter.body.global_position


## One drop at a spot: on the ground it hits, or, on open ground, run downhill first.
func _drop(terrain: ChunkedTerrainWorld, spot: Vector3) -> void:
	if not _in_the_open(spot):
		return
	var ground: Vector3 = _ground_under(terrain, spot)
	if ground == Vector3.INF:
		return
	var shape: float = terrain.call("get_surface_height_at", ground)
	if ground.y > shape - HOLE_DEPTH:
		var height_at := func(point: Vector2) -> float:
			return float(terrain.call("get_surface_height_at", Vector3(point.x, 0.0, point.y)))
		var settled: Vector2 = downhill_from(
			height_at, Vector2(ground.x, ground.z), DOWNHILL_STEP, DOWNHILL_STEPS
		)
		var low := Vector3(settled.x, ground.y, settled.y)
		if not _in_the_open(low):
			return
		ground = _ground_under(terrain, low)
		if ground == Vector3.INF:
			return
	_pour_at(terrain, ground, DROP_VOLUME)


## Pours water on the ground at a point, as much as fits now; the rest waits (POUR_WAIT_FRAMES)
## for the ground's liquid cells.
func _pour_at(terrain: ChunkedTerrainWorld, ground: Vector3, volume: float) -> void:
	var fitted: float = terrain.add_liquid(
		ground + Vector3.UP * 0.3, minf(volume, POUR_MAX), TerrainLiquids.KIND_WATER
	)
	if fitted > 0.0:
		_keep_pool(ground, fitted)
	var left: float = volume - fitted
	if left > 0.01 and _waiting.size() < POURS_WAITING:
		_waiting.append({"at": ground, "volume": left, "frames": POUR_WAIT_FRAMES})


## Tries the water still waiting again: placed, or given up on once its frames run out.
func _pour_waiting() -> void:
	if _waiting.is_empty() or _map == null:
		return
	var terrain: ChunkedTerrainWorld = _map.editable_terrain()
	if terrain == null:
		return
	var still: Array[Dictionary] = []
	for lot: Dictionary in _waiting:
		var at: Vector3 = lot["at"]
		var fitted: float = terrain.add_liquid(
			at + Vector3.UP * 0.3, minf(float(lot["volume"]), POUR_MAX), TerrainLiquids.KIND_WATER
		)
		if fitted > 0.0:
			_keep_pool(at, fitted)
		lot["volume"] = float(lot["volume"]) - fitted
		lot["frames"] = int(lot["frames"]) - 1
		if float(lot["volume"]) > 0.01 and int(lot["frames"]) > 0:
			still.append(lot)
	_waiting = still


## The point a drop on a ground shape runs down to: from a start, step by step to the lowest
## of the eight neighbours a step away while one is lower, at most a number of steps.
## `height_at` takes a Vector2 (x, z) and gives the ground's height there.
static func downhill_from(height_at: Callable, start: Vector2, step: float, steps: int) -> Vector2:
	var at: Vector2 = start
	var height: float = float(height_at.call(at))
	for _step: int in steps:
		var lowest: Vector2 = at
		var lowest_height: float = height
		for offset: Vector2 in [
			Vector2(1, 0),
			Vector2(-1, 0),
			Vector2(0, 1),
			Vector2(0, -1),
			Vector2(1, 1),
			Vector2(1, -1),
			Vector2(-1, 1),
			Vector2(-1, -1)
		]:
			var next: Vector2 = at + offset.normalized() * step
			var next_height: float = float(height_at.call(next))
			if next_height < lowest_height - 0.001:
				lowest = next
				lowest_height = next_height
		if lowest == at:
			break
		at = lowest
		height = lowest_height
	return at


## Whether a spot is under the open sky the rain falls from: anywhere but over or under a roof
## (a lighting zone's footprint: the house, the crawlspace under it), so the yard and the ground
## round the house both.
func _in_the_open(spot: Vector3) -> bool:
	if _map == null or not is_inside_tree():
		return false
	for node: Node in get_tree().get_nodes_in_group(Atmosphere.ZONE_GROUP):
		var zone: Dictionary = node.call("get_zone")
		if zone.is_empty():
			continue
		var box: AABB = zone["box"]
		if (
			spot.x >= box.position.x
			and spot.x <= box.end.x
			and spot.z >= box.position.z
			and spot.z <= box.end.z
		):
			return false
	return true


## The first ground a drop falling on a spot hits (the terrain, a bed's soil or its rim), or
## INF when it hits nothing.
func _ground_under(terrain: ChunkedTerrainWorld, spot: Vector3) -> Vector3:
	var shape: float = terrain.call("get_surface_height_at", spot)
	var top := Vector3(spot.x, shape + 120.0, spot.z)
	var bottom := Vector3(spot.x, shape - 60.0, spot.z)
	var query := PhysicsRayQueryParameters3D.create(top, bottom, MapInfo.TERRAIN_LAYER)
	var hit: Dictionary = terrain.get_world_3d().direct_space_state.intersect_ray(query)
	return hit["position"] if not hit.is_empty() else Vector3.INF


## Notes rain water poured at a point: added to a pool within POOL_MERGE, or a new pool.
func _keep_pool(at: Vector3, volume: float) -> void:
	for pool: Dictionary in _pools:
		if (pool["at"] as Vector3).distance_to(at) < POOL_MERGE:
			pool["volume"] = float(pool["volume"]) + volume
			return
	_pools.append({"at": at, "volume": volume})
	if _pools.size() > POOLS:
		_pools.pop_front()


## Once the rain has stopped, a share of every pool's water goes each POOL_DRY_EVERY seconds.
func _dry(delta: float) -> void:
	if _raining or _pools.is_empty():
		return
	_dry_left -= delta
	if _dry_left > 0.0:
		return
	_dry_left = POOL_DRY_EVERY
	var terrain: ChunkedTerrainWorld = _map.editable_terrain() if _map != null else null
	if terrain == null:
		return
	var kept: Array[Dictionary] = []
	for pool: Dictionary in _pools:
		var volume: float = float(pool["volume"])
		var share: float = maxf(volume * POOL_DRY_EVERY / DRY_SECONDS, POOL_DRY_LEAST)
		terrain.take_liquid(pool["at"], POOL_REACH, share, TerrainLiquids.KIND_WATER)
		# What could not be taken ran off somewhere (a cave, a lake): it is the ground's now.
		volume -= share
		if volume > 0.05:
			pool["volume"] = volume
			kept.append(pool)
	_pools = kept


## The pools as they are, for the world's save: [[Vector3, volume], ...].
func export_state() -> Dictionary:
	var pools: Array = []
	for pool: Dictionary in _pools:
		pools.append([pool["at"], pool["volume"]])
	return {"pools": pools}


## Pools from a save: each is poured back once the ground round it is built.
func import_state(state: Dictionary) -> void:
	_to_pour_back.clear()
	for entry: Variant in state.get("pools", []):
		var pair: Array = entry as Array
		if pair.size() == 2 and pair[0] is Vector3:
			_to_pour_back.append({"at": pair[0], "volume": float(pair[1])})


func _pour_back() -> void:
	if _to_pour_back.is_empty() or _map == null:
		return
	var terrain: ChunkedTerrainWorld = _map.editable_terrain()
	if terrain == null:
		return
	var waiting: Array[Dictionary] = []
	for pool: Dictionary in _to_pour_back:
		var at: Vector3 = pool["at"]
		if not terrain.is_ground_ready_around(at, POOL_REACH):
			waiting.append(pool)
			continue
		var left: float = float(pool["volume"])
		while left > 0.01:
			var lot: float = minf(left, POUR_MAX)
			_pour_at(terrain, at, lot)
			left -= lot
	_to_pour_back = waiting
