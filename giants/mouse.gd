class_name Mouse
extends CharacterBody3D
## A house mouse, a giant at the bugs' scale (the backyard's 1:80: seven metres from nose to
## rump, its tail as long again), living in a nest at the foot of the house. By day it sleeps
## there and mends. At night it goes out for food: the crumbs, seeds and sugar lying about (the
## nearest it smells, eaten where they lie) and, once there are none, the colony's store,
## nibbled at the entrance (it is far too big for a tunnel, so the store is all of the burrow it
## can reach), until it has had its fill (appetite) and goes home.
##
## It pays bugs no mind until one hurts it. Away from home a bug that hurts it from close by is
## bitten back for a moment, and enough hurt in a short while sends it running for the nest,
## where it hides for a while. At the nest it is cornered: it fights whoever hurts it there and
## chases them round the nest. Killed, it lies where it fell (slain: the mode turns the carcass
## into food).
##
## The mode tells it whether it is night and where the store is (store: INF for nothing to
## raid) and hears what it does through its signals. Where the map's ground is not built (far
## from every player on a map that streams its surface) it walks on the terrain's own heights
## without physics, and settles onto the built ground once that stands round it.

## It ate a piece of food from the colony's store (the mode takes it off the store).
signal nibbled
## It ate a piece of food lying on the ground.
signal ate
## Hurt too much away from home, it runs for the nest.
signal fled
## Killed.
signal slain

enum Task { SLEEP, HOME, WANDER, EAT, RAID, FIGHT, FLEE, DEAD }

## Every giant is in this group.
const GROUP: StringName = &"giant"
## A team of its own: no bug's shot is friendly fire to it, and its bite hurts every bug.
const TEAM: int = 950
## Its kind among the characters every player sees (CharacterReplicas).
const REPLICA_KIND: StringName = &"mouse"

## Its body, in world metres (forward is -Z, its feet at the origin): the collision capsule
## lying along it, and its mouth.
const BODY_RADIUS: float = 1.5
const BODY_LENGTH: float = 7.0
const BODY_HEIGHT: float = 1.6
const MOUTH := Vector3(0.0, 1.7, -4.4)

const MAX_HEALTH: float = 900.0
## How fast it mends asleep in the nest.
const MEND_PER_SECOND: float = 4.0
const WALK_SPEED: float = 9.0
const RUN_SPEED: float = 16.0
const TURN_PER_SECOND: float = 3.5
## How hard it hops (over a wall lower than HOP_CLEAR, out of a raised bed, or when stuck), and
## how near a low wall must be before it hops it.
const HOP_SPEED: float = 12.5
const HOP_CLEAR: float = 6.5
const HOP_NEAR: float = 4.0
## How far off it smells food on the ground, how near its mouth comes to eat a piece, and how
## long a piece takes.
const SMELL_RADIUS: float = 220.0
const EAT_REACH: float = 3.0
const EAT_SECONDS: float = 2.0
## How near the store's entrance it stands to nibble, and how long a piece takes.
const RAID_REACH: float = 5.0
const NIBBLE_SECONDS: float = 6.0
## Pieces it eats in a night (from the ground and the store) before it goes home.
const APPETITE: int = 6
## Within this of the nest it is home: asleep there by day, cornered when hurt.
const HOME_RADIUS: float = 25.0
## Where it sniffs about at night with nothing to eat in reach.
const WANDER_RADIUS: float = 45.0
## Its bite: damage, seconds between bites, reach from its mouth.
const BITE_DAMAGE: float = 30.0
const BITE_SECONDS: float = 1.3
const BITE_REACH: float = 3.5
## Away from home, a bug that hurts it from within SNAP_RADIUS is bitten back for SNAP_SECONDS;
## at home whoever hurts it is fought for ANGER_SECONDS, but not chased past GUARD_RADIUS of
## the nest.
const SNAP_RADIUS: float = 10.0
const SNAP_SECONDS: float = 4.0
const ANGER_SECONDS: float = 15.0
const GUARD_RADIUS: float = 60.0
## This much hurt within about FLEE_WINDOW_SECONDS, away from home, sends it running for the
## nest, where it hides for HIDE_SECONDS.
const FLEE_DAMAGE: float = 120.0
const FLEE_WINDOW_SECONDS: float = 8.0
const HIDE_SECONDS: float = 40.0
## No STUCK_DISTANCE of headway in STUCK_SECONDS is stuck: it hops, and after STUCK_HOPS hops it
## goes round (a detour to one side for DETOUR_SECONDS) and leaves that food or store alone for
## GIVE_UP_SECONDS.
const STUCK_SECONDS: float = 2.0
const STUCK_DISTANCE: float = 1.5
const STUCK_HOPS: int = 3
const DETOUR_SECONDS: float = 4.0
const GIVE_UP_SECONDS: float = 30.0
## Whiskers: how far ahead it feels for walls, and the side ones' angle.
const FEEL_AHEAD: float = 7.0
const FEEL_ANGLE: float = 0.7
## Ground steeper than this (the normal's up share) is a wall to go round.
const WALL_UP_SHARE: float = 0.5
## How long it keeps to one side going round a wall.
const SIDE_SECONDS: float = 1.5
## How far round itself the ground must be built for physics.
const GROUND_RADIUS: float = 6.0

## The map (ground probes, bounds) and the terrain (whether its ground is built, and its own
## heights where not); either may be null (a test's flat floor).
var map: MapInfo
var terrain: Node3D
var nest: Vector3 = Vector3.ZERO
## The mode's word: night, when it goes out; the colony's store (INF: nothing to raid).
var night: bool = false
var store: Vector3 = Vector3.INF
var appetite: int = APPETITE
var health: Damageable
var task: Task = Task.SLEEP
## Pieces eaten this night.
var eaten: int = 0
## A copy of the host's mouse on another machine (CharacterReplicas): it goes where the host's
## goes, posed as it is, and decides nothing.
var replica: bool = false

var _model: MouseModel
var _shape: CollisionShape3D
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _yaw: float = 0.0
var _was_night: bool = false
var _attacker: Node3D
var _anger_left: float = 0.0
var _hurt: float = 0.0
var _fleeing: bool = false
var _hide_left: float = 0.0
var _bite_cooldown: float = 0.0
## What it eats now, and how long it has chewed.
var _food: Node3D
var _chew: float = 0.0
## Food (instance id -> seconds left) and the store left alone after getting stuck on the way.
var _given_up: Dictionary = {}
var _store_given_up: float = 0.0
var _wander_point: Vector3 = Vector3.INF
var _wander_left: float = 0.0
var _detour: Vector3 = Vector3.INF
var _detour_left: float = 0.0
var _side: float = 0.0
var _side_left: float = 0.0
var _stuck_check: float = STUCK_SECONDS
var _stuck_from: Vector3 = Vector3.ZERO
var _hops: int = 0
## Walking on the terrain's own heights (its ground not built).
var _ghost: bool = false
## How it is shown (every machine draws it from these): its pose, its pace, and how many bites
## it has made (a copy lunges when the count goes up).
var _shown_pose: MouseModel.Pose = MouseModel.Pose.SLEEP
var _shown_speed: float = 0.0
var _bites: int = 0
var _last_position: Vector3 = Vector3.ZERO
var _replica_transform: Transform3D = Transform3D.IDENTITY
var _replica_glide: bool = true


## A mouse at its nest under parent (in the tree).
static func spawn(parent: Node, at_nest: Vector3, map_info: MapInfo, terrain_node: Node3D) -> Mouse:
	var mouse := Mouse.new()
	mouse.name = "Mouse"
	mouse.map = map_info
	mouse.terrain = terrain_node
	mouse.nest = at_nest
	parent.add_child(mouse)
	mouse.global_position = at_nest
	return mouse


func _init() -> void:
	collision_layer = MapInfo.FIGHTER_LAYER
	# The ground and the house's structure; bugs do not stop it (it steps over them).
	collision_mask = MapInfo.TERRAIN_LAYER | MapInfo.STRUCTURE_LAYER
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 1.5
	_shape = CollisionShape3D.new()
	_shape.name = "Shape"
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_LENGTH
	_shape.shape = capsule
	_shape.rotation.x = PI * 0.5
	_shape.position = Vector3(0.0, BODY_HEIGHT, -0.4)
	add_child(_shape)
	health = Damageable.new()
	health.name = "Damageable"
	health.max_health = MAX_HEALTH
	health.team = TEAM
	add_child(health)
	_model = MouseModel.new()
	_model.name = "Model"
	add_child(_model)


func _ready() -> void:
	add_to_group(GROUP)
	if replica:
		_shape.disabled = true
		return
	add_to_group(CharacterReplicas.GROUP)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_yaw = randf() * TAU
	rotation.y = _yaw
	_stuck_from = global_position
	_last_position = global_position


func is_alive() -> bool:
	return health.is_alive()


## Where its mouth is.
func mouth() -> Vector3:
	return global_transform * MOUTH


## Whether it is within reach of a point (x/z) of the nest.
func is_home(radius: float = HOME_RADIUS) -> bool:
	return _flat(global_position - nest).length() <= radius


func _physics_process(delta: float) -> void:
	if replica:
		global_transform = CharacterReplicas.glide_toward(
			global_transform, _replica_transform, delta, _replica_glide
		)
		_model.pose(delta, _shown_speed, _shown_pose)
		return
	if not Authority.is_host():
		return
	if task == Task.DEAD:
		_shown_pose = MouseModel.Pose.DEAD
		_shown_speed = 0.0
		_model.pose(delta, 0.0, _shown_pose)
		return
	if map != null and map.is_out_of_bounds(global_position):
		global_position = nest
		velocity = Vector3.ZERO
	_tick_timers(delta)
	task = _choose()
	var goal: Vector3 = Vector3.INF
	var pace: float = 0.0
	match task:
		Task.SLEEP:
			health.heal(MEND_PER_SECOND * delta)
		Task.HOME:
			goal = nest
			pace = WALK_SPEED
		Task.FLEE:
			goal = nest
			pace = RUN_SPEED
		Task.WANDER:
			goal = _wander_goal()
			pace = WALK_SPEED
		Task.EAT:
			if mouth().distance_to(_food.global_position) <= EAT_REACH:
				_eat(delta)
			else:
				goal = _food.global_position
				pace = WALK_SPEED
		Task.RAID:
			if _flat(global_position - store).length() <= RAID_REACH:
				_nibble(delta)
			else:
				goal = store
				pace = WALK_SPEED
		Task.FIGHT:
			if mouth().distance_to(_attacker.global_position) <= BITE_REACH:
				_face(_attacker.global_position, delta)
				_bite(_attacker)
			else:
				goal = _attacker.global_position
				pace = RUN_SPEED
	if _detour_left > 0.0 and goal != Vector3.INF:
		goal = _detour
	_move(delta, goal, pace)
	var pose: MouseModel.Pose = (
		MouseModel.Pose.SLEEP if task == Task.SLEEP else MouseModel.Pose.AWAKE
	)
	if (task == Task.EAT and _chew > 0.0) or (task == Task.RAID and goal == Vector3.INF):
		pose = MouseModel.Pose.EAT
	_shown_pose = pose
	# Measured, so a walk on the terrain's own heights (no velocity) shows its stride too.
	_shown_speed = _flat(global_position - _last_position).length() / maxf(delta, 0.0001)
	_last_position = global_position
	_model.pose(delta, _shown_speed, _shown_pose)


## What to do now, from the night, its hunger, its hurt and what it smells.
func _choose() -> Task:
	if _fleeing:
		if not is_home(HOME_RADIUS * 0.4):
			return Task.FLEE
		_fleeing = false
		_hide_left = HIDE_SECONDS
	if _attacker_valid():
		return Task.FIGHT
	if not night or eaten >= appetite or _hide_left > 0.0:
		return Task.SLEEP if is_home(HOME_RADIUS * 0.4) else Task.HOME
	if _food != null and not _food_valid(_food):
		_food = null
	if _food == null:
		_food = _nearest_food()
		if _food != null:
			_chew = 0.0
	if _food != null:
		return Task.EAT
	if store != Vector3.INF and _store_given_up <= 0.0:
		return Task.RAID
	return Task.WANDER


func _tick_timers(delta: float) -> void:
	if night and not _was_night:
		eaten = 0
	_was_night = night
	_anger_left -= delta
	_hide_left -= delta
	_bite_cooldown -= delta
	_store_given_up -= delta
	_detour_left -= delta
	_side_left -= delta
	_wander_left -= delta
	_hurt = maxf(_hurt - FLEE_DAMAGE / FLEE_WINDOW_SECONDS * delta, 0.0)
	for food_id: int in _given_up.keys():
		_given_up[food_id] = float(_given_up[food_id]) - delta
		if float(_given_up[food_id]) <= 0.0:
			_given_up.erase(food_id)


func _attacker_valid() -> bool:
	if _anger_left <= 0.0 or _attacker == null or not is_instance_valid(_attacker):
		return false
	var attacker_health: Damageable = _attacker.get_node_or_null("Damageable") as Damageable
	if attacker_health != null and not attacker_health.is_alive():
		return false
	if _attacker is FighterBody and not (_attacker as FighterBody).is_in_play():
		return false
	# Fought at home, chased no farther than the nest's guard.
	if is_home() and _flat(_attacker.global_position - nest).length() > GUARD_RADIUS:
		return false
	return true


func _food_valid(food: Node3D) -> bool:
	if not is_instance_valid(food) or food.is_queued_for_deletion():
		return false
	if food.has_method("is_taken") and bool(food.call("is_taken")):
		return false
	return not _given_up.has(food.get_instance_id())


## The nearest food on the ground it smells and has not given up on.
func _nearest_food() -> Node3D:
	var best: Node3D = null
	var best_distance: float = SMELL_RADIUS
	for node: Node in get_tree().get_nodes_in_group(ForageMaterial.GROUP):
		var food: Node3D = node as Node3D
		if food == null or not _food_valid(food):
			continue
		var distance: float = food.global_position.distance_to(global_position)
		if distance < best_distance:
			best_distance = distance
			best = food
	return best


func _eat(delta: float) -> void:
	_face(_food.global_position, delta)
	_chew += delta
	if _chew < EAT_SECONDS:
		return
	_chew = 0.0
	if _food.has_method("take"):
		_food.call("take")
	else:
		_food.queue_free()
	_food = null
	eaten += 1
	ate.emit()


func _nibble(delta: float) -> void:
	_face(store, delta)
	_chew += delta
	if _chew < NIBBLE_SECONDS:
		return
	_chew = 0.0
	eaten += 1
	nibbled.emit()


func _bite(target: Node3D) -> void:
	if _bite_cooldown > 0.0:
		return
	_bite_cooldown = BITE_SECONDS
	_bites += 1
	_model.snap()
	var target_health: Damageable = target.get_node_or_null("Damageable") as Damageable
	if target_health != null:
		target_health.apply_damage(BITE_DAMAGE, self)


func _wander_goal() -> Vector3:
	if (
		_wander_point == Vector3.INF
		or _wander_left <= 0.0
		or _flat(global_position - _wander_point).length() < 3.0
	):
		var turn: float = randf() * TAU
		var out_by: float = sqrt(randf()) * WANDER_RADIUS
		_wander_point = nest + Vector3(cos(turn), 0.0, sin(turn)) * out_by
		_wander_left = randf_range(6.0, 10.0)
	return _wander_point


func _on_damaged(amount: float, source: Node) -> void:
	_hurt += amount
	var attacker: Node3D = CreatureBrain._body_of(source)
	if attacker == null or attacker == self:
		return
	if is_home():
		# Cornered at the nest: it fights.
		_fleeing = false
		_attacker = attacker
		_anger_left = ANGER_SECONDS
		return
	if _fleeing:
		return
	if _hurt >= FLEE_DAMAGE:
		_fleeing = true
		_attacker = null
		_anger_left = 0.0
		_food = null
		fled.emit()
		return
	if _flat(attacker.global_position - global_position).length() <= SNAP_RADIUS:
		_attacker = attacker
		_anger_left = SNAP_SECONDS


func _on_died() -> void:
	task = Task.DEAD
	velocity = Vector3.ZERO
	_shape.disabled = true
	slain.emit()


# --- Seen by every player (CharacterReplicas) ------------------------------------------------


## A copy of a host's mouse (unparented).
static func make_replica(_spawn: Dictionary) -> Mouse:
	var mouse := Mouse.new()
	mouse.replica = true
	return mouse


func replica_kind() -> StringName:
	return REPLICA_KIND


func replica_spawn() -> Dictionary:
	return {}


func replica_state() -> Dictionary:
	return {
		"transform": global_transform,
		"pose": int(_shown_pose),
		"speed": _shown_speed,
		"bites": _bites,
		"health": health.health,
	}


func apply_replica_state(shown: Dictionary, glide: bool) -> void:
	_replica_glide = glide
	_replica_transform = shown.get("transform", global_transform)
	if not glide or not is_inside_tree():
		global_transform = _replica_transform
	_shown_pose = int(shown.get("pose", _shown_pose)) as MouseModel.Pose
	_shown_speed = float(shown.get("speed", _shown_speed))
	var bites: int = int(shown.get("bites", _bites))
	if bites > _bites:
		_model.snap()
	_bites = bites
	health.show_health(float(shown.get("health", health.health)))
	if _shown_pose == MouseModel.Pose.DEAD:
		task = Task.DEAD


# --- Moving -------------------------------------------------------------------------------------


func _face(point: Vector3, delta: float) -> void:
	var toward: Vector3 = _flat(point - global_position)
	if toward.length() < 0.1:
		return
	_turn_to(toward.normalized(), delta)


func _turn_to(direction: Vector3, delta: float) -> void:
	var wanted_yaw: float = atan2(-direction.x, -direction.z)
	_yaw = rotate_toward(_yaw, wanted_yaw, TURN_PER_SECOND * delta)
	rotation.y = _yaw


func _forward() -> Vector3:
	return Vector3(-sin(_yaw), 0.0, -cos(_yaw))


## Walks (or runs) toward a goal at a pace, round what stands in the way; stands still for none.
func _move(delta: float, goal: Vector3, pace: float) -> void:
	var wanted: Vector3 = Vector3.ZERO
	if goal != Vector3.INF and pace > 0.0:
		var toward: Vector3 = _flat(goal - global_position)
		if toward.length() > 0.5:
			wanted = toward.normalized()
	var speed: float = 0.0
	if wanted != Vector3.ZERO:
		wanted = _round_walls(wanted)
		_turn_to(wanted, delta)
		# Slow in a hard turn.
		speed = pace * clampf(_forward().dot(wanted), 0.25, 1.0)
	_watch_headway(delta, speed, goal)
	if not _ground_built():
		_walk_unbuilt(delta, speed)
		return
	if _ghost:
		_ghost = false
		_seat_on_ground()
	var forward: Vector3 = _forward()
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	if is_on_floor():
		velocity.y = minf(velocity.y, 0.0)
	else:
		velocity.y -= _gravity * delta
	move_and_slide()


## Whiskers: a wall ahead turns it along the wall, to the side that is clear, kept a moment so
## it goes round rather than dithering. A low wall close by (a bed's rim from inside) it hops.
func _round_walls(wanted: Vector3) -> Vector3:
	if not _wall_ahead(wanted):
		if _side_left <= 0.0:
			_side = 0.0
		return wanted
	if _side == 0.0 or _side_left <= 0.0:
		var left_clear: bool = not _wall_ahead(wanted.rotated(Vector3.UP, FEEL_ANGLE))
		var right_clear: bool = not _wall_ahead(wanted.rotated(Vector3.UP, -FEEL_ANGLE))
		if left_clear == right_clear:
			_side = 1.0 if randf() < 0.5 else -1.0
		else:
			_side = 1.0 if left_clear else -1.0
	_side_left = SIDE_SECONDS
	for step: int in range(1, 5):
		var turned: Vector3 = wanted.rotated(Vector3.UP, _side * FEEL_ANGLE * step)
		if not _wall_ahead(turned):
			return turned
	return wanted.rotated(Vector3.UP, _side * PI * 0.5)


## A wall within FEEL_AHEAD along a direction at its body's height: a steep face of the built
## ground, or (where the ground is not built) solid in the terrain's own density. A low wall
## close by is hopped instead (true only for one too high, or not yet close enough to hop).
func _wall_ahead(direction: Vector3) -> bool:
	if _ghost:
		return _solid_ahead(direction)
	var hit: Dictionary = _feel(direction, BODY_HEIGHT)
	if hit.is_empty() or (hit.normal as Vector3).y >= WALL_UP_SHARE:
		return false
	if not _feel(direction, HOP_CLEAR).is_empty():
		return true
	var near: float = _flat(hit.position - global_position).length()
	if near > HOP_NEAR + BODY_LENGTH * 0.5:
		return false
	if is_on_floor():
		velocity.y = HOP_SPEED
	return false


func _feel(direction: Vector3, height: float) -> Dictionary:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var from: Vector3 = global_position + Vector3.UP * height
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * FEEL_AHEAD)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return space.intersect_ray(query)


## Where the ground is not built: whether the terrain's density is solid ahead at its body's
## height (a raised bed, the house).
func _solid_ahead(direction: Vector3) -> bool:
	if terrain == null:
		return false
	var solid_terrain: Node3D = _density_terrain()
	if solid_terrain == null:
		return false
	for share: float in [0.5, 1.0]:
		var point: Vector3 = global_position + direction * FEEL_AHEAD * share
		point.y = global_position.y + BODY_HEIGHT
		if bool(solid_terrain.call("is_solid_at", point)):
			return true
	return false


## The terrain that answers is_solid_at (the map's world, or its editable terrain).
func _density_terrain() -> Node3D:
	if terrain.has_method("is_solid_at"):
		return terrain
	if map != null and map.editable_terrain() != null:
		return map.editable_terrain()
	return null


## No headway toward a goal: a hop, then a detour, and the food or store it was after is left
## alone for a while.
func _watch_headway(delta: float, speed: float, goal: Vector3) -> void:
	_stuck_check -= delta
	if _stuck_check > 0.0:
		return
	_stuck_check = STUCK_SECONDS
	var moved: float = _flat(global_position - _stuck_from).length()
	_stuck_from = global_position
	if speed <= 0.0 or goal == Vector3.INF or moved >= STUCK_DISTANCE or _ghost:
		_hops = 0
		return
	_hops += 1
	if _hops < STUCK_HOPS:
		if is_on_floor():
			velocity.y = HOP_SPEED
		return
	_hops = 0
	var aside: Vector3 = _forward().rotated(Vector3.UP, (1.0 if randf() < 0.5 else -1.0) * PI * 0.6)
	_detour = global_position + aside * 15.0 - _forward() * 5.0
	_detour_left = DETOUR_SECONDS
	match task:
		Task.EAT:
			if _food != null:
				_given_up[_food.get_instance_id()] = GIVE_UP_SECONDS
			_food = null
		Task.RAID:
			_store_given_up = GIVE_UP_SECONDS
		Task.FIGHT:
			# Out of reach (down a tunnel): let it go.
			_anger_left = 0.0


## Whether the ground round it is built (always, without a terrain that streams).
func _ground_built() -> bool:
	if terrain == null or not terrain.has_method("is_ground_ready_around"):
		return true
	return bool(terrain.call("is_ground_ready_around", global_position, GROUND_RADIUS))


## Far from every player: along the terrain's own heights, no physics.
func _walk_unbuilt(delta: float, speed: float) -> void:
	_ghost = true
	velocity = Vector3.ZERO
	var next: Vector3 = global_position + _forward() * speed * delta
	if terrain != null and terrain.has_method("get_surface_height_at"):
		next.y = float(terrain.call("get_surface_height_at", next))
	global_position = next


## Back on built ground: onto whatever stands under it (a bed's top, say).
func _seat_on_ground() -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * 60.0, global_position + Vector3.DOWN * 60.0
	)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit.position + Vector3.UP * 0.1
	velocity = Vector3.ZERO


## Where a nest goes in a yard beside a house: on the yard's side nearest the house (the side
## whose middle is nearest the house's), `inset` metres into the yard, `along` (0 to 1) of the
## way down that side, kept off its corners.
static func nest_column(yard: Rect2, house: Rect2, inset: float, along: float) -> Vector2:
	var middle: Vector2 = house.get_center()
	var yard_middle: Vector2 = yard.get_center()
	var sides: Array[Vector2] = [
		Vector2(yard.position.x, yard_middle.y),
		Vector2(yard.end.x, yard_middle.y),
		Vector2(yard_middle.x, yard.position.y),
		Vector2(yard_middle.x, yard.end.y),
	]
	var nearest: int = 0
	for index: int in sides.size():
		if sides[index].distance_to(middle) < sides[nearest].distance_to(middle):
			nearest = index
	var share: float = lerpf(0.15, 0.85, along)
	var across_x: float = lerpf(yard.position.x, yard.end.x, share)
	var across_z: float = lerpf(yard.position.y, yard.end.y, share)
	match nearest:
		0:
			return Vector2(yard.position.x + inset, across_z)
		1:
			return Vector2(yard.end.x - inset, across_z)
		2:
			return Vector2(across_x, yard.position.y + inset)
	return Vector2(across_x, yard.end.y - inset)


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
