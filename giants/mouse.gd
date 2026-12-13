class_name Mouse
extends Giant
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
## raid) and hears what it does through its signals. It walks as every giant does (Giant). A
## rat (Rat) is a bigger, bolder mouse.

## It ate a piece of food from the colony's store (the mode takes it off the store).
signal nibbled
## It ate a piece of food lying on the ground.
signal ate
enum Task { SLEEP, HOME, WANDER, EAT, RAID, FIGHT, FLEE, DEAD }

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
## Whiskers: how far ahead it feels for walls.
const FEEL_AHEAD: float = 7.0
## How far round itself the ground must be built for physics.
const GROUND_RADIUS: float = 6.0

var nest: Vector3 = Vector3.ZERO
## The mode's word: night, when it goes out; the colony's store (INF: nothing to raid).
var night: bool = false
var store: Vector3 = Vector3.INF
var appetite: int = APPETITE
var task: Task = Task.SLEEP
## Pieces eaten this night.
var eaten: int = 0
## Its tuning (a rat's differs): its mouth, its bite, its pace, and how near a bug may come
## before it bites unprovoked (0: never).
var mouth_at: Vector3 = MOUTH
var bite_damage: float = BITE_DAMAGE
var walk_speed: float = WALK_SPEED
var run_speed: float = RUN_SPEED
var bold_radius: float = 0.0
## Where it keeps to (x/z): food outside is not for it, and it sniffs about inside; empty for
## anywhere.
var range_rect: Rect2 = Rect2()

var _shape: CollisionShape3D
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
var _stuck_check: float = STUCK_SECONDS
var _stuck_from: Vector3 = Vector3.ZERO
var _hops: int = 0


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
	super()
	body_height = BODY_HEIGHT
	body_length = BODY_LENGTH
	turn_rate = TURN_PER_SECOND
	feel_ahead = FEEL_AHEAD
	hop_speed = HOP_SPEED
	hop_clear = HOP_CLEAR
	hop_near = HOP_NEAR
	ground_radius = GROUND_RADIUS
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
	health.max_health = MAX_HEALTH
	_shown_pose = GiantModel.Pose.SLEEP
	_model = _build_model()
	_model.name = "Model"
	add_child(_model)


func _build_model() -> GiantModel:
	return MouseModel.new()


func _ready() -> void:
	super()
	if replica:
		return
	_yaw = randf() * TAU
	rotation.y = _yaw
	_stuck_from = global_position


## Where its mouth is.
func mouth() -> Vector3:
	return global_transform * mouth_at


## Whether it is within reach of a point (x/z) of the nest.
func is_home(radius: float = HOME_RADIUS) -> bool:
	return _flat(global_position - nest).length() <= radius


func _live(delta: float) -> void:
	if task == Task.DEAD:
		_shown_pose = GiantModel.Pose.DEAD
		_shown_speed = 0.0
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
			pace = walk_speed
		Task.FLEE:
			goal = nest
			pace = run_speed
		Task.WANDER:
			goal = _wander_goal()
			pace = walk_speed
		Task.EAT:
			if _within_reach(_food.global_position, EAT_REACH):
				_eat(delta)
			else:
				goal = _food.global_position
				pace = walk_speed
		Task.RAID:
			if _flat(global_position - store).length() <= RAID_REACH:
				_nibble(delta)
			else:
				goal = store
				pace = walk_speed
		Task.FIGHT:
			if _within_reach(_attacker.global_position, BITE_REACH):
				_face(_attacker.global_position, delta)
				_bite(_attacker)
			else:
				goal = _attacker.global_position
				pace = run_speed
	if _detour_left > 0.0 and goal != Vector3.INF:
		goal = _detour
	_move(delta, goal, pace)
	var pose: GiantModel.Pose = (
		GiantModel.Pose.SLEEP if task == Task.SLEEP else GiantModel.Pose.AWAKE
	)
	if (task == Task.EAT and _chew > 0.0) or (task == Task.RAID and goal == Vector3.INF):
		pose = GiantModel.Pose.EAT
	_shown_pose = pose
	_measure_speed(delta)


## Whether a point is within reach of its mouth, or under its body (landed on after a hop: it
## reaches down for it).
func _within_reach(point: Vector3, reach: float) -> bool:
	if mouth().distance_to(point) <= reach:
		return true
	return _flat(point - global_position).length() <= body_length * 0.4


## What to do now, from the night, its hunger, its hurt and what it smells.
func _choose() -> Task:
	if _fleeing:
		if not is_home(HOME_RADIUS * 0.4):
			return Task.FLEE
		_fleeing = false
		_hide_left = HIDE_SECONDS
	if _attacker_valid():
		return Task.FIGHT
	if bold_radius > 0.0 and _hide_left <= 0.0:
		var near: Array[FighterBody] = _bugs_within(mouth(), bold_radius)
		if not near.is_empty():
			# Bold: a bug that comes close is bitten, asked or not.
			_attacker = near[0]
			_anger_left = SNAP_SECONDS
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
	if range_rect.has_area() and not range_rect.has_point(_column(food.global_position)):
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
	_strike_at(target, bite_damage)


func _wander_goal() -> Vector3:
	if (
		_wander_point == Vector3.INF
		or _wander_left <= 0.0
		or _flat(global_position - _wander_point).length() < 3.0
	):
		var turn: float = randf() * TAU
		var out_by: float = sqrt(randf()) * WANDER_RADIUS
		_wander_point = nest + Vector3(cos(turn), 0.0, sin(turn)) * out_by
		if range_rect.has_area() and not range_rect.has_point(_column(_wander_point)):
			_wander_point = nest.lerp(_wander_point, 0.3)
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


func _show_dead() -> void:
	task = Task.DEAD


# --- Moving -------------------------------------------------------------------------------------


## No headway toward a goal: a hop, then a detour, and the food or store it was after is left
## alone for a while.
func _on_headway(delta: float, speed: float, goal: Vector3) -> void:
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
			_jump(hop_speed)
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


static func _column(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)
