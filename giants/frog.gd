class_name Frog
extends Giant
## A common frog, a giant at the bugs' scale (about five and a half metres sitting, at 1:80),
## living at the edge of the yard's water (its pond: a lake's shore, or the low ground the rain
## fills). It hunts bugs, any bug, with its tongue: a bug within TONGUE_REACH of its mouth that
## it can see, once it has turned to face it, gets a moment's warning (it crouches) and then the
## tongue, which hurts and yanks the bug toward its mouth; a bug that has moved out of reach by
## then is missed. Under earth a bug is out of its sight.
##
## By day, dry, it sits at the pond and only takes what comes near. At night, and whenever it
## rains, it goes out hunting: hopping after a bug it sees within SIGHT_RADIUS, or about the
## pond's ground when it sees none, never farther than ROAM_RADIUS from home, until it has caught
## its fill (appetite) and goes home. Hurt enough in a short while it hops back to the pond and
## sinks to its eyes there a while (hiding: it takes nothing). Killed, it lies on its back
## (slain: the mode turns the carcass into food).
##
## It moves in hops: a rest on the ground, turned the way it means to go, then a leap that
## carries it HOP_LENGTH at most (shorter to land in reach of its prey). The mode tells it
## whether it is night and whether it rains, and hears what it does through its signals.

## Its tongue caught a bug.
signal caught

enum Task { SIT, HOME, PROWL, HUNT, FLEE, HIDE, DEAD }

const REPLICA_KIND: StringName = &"frog"

## Its body, in world metres (forward is -Z, its feet at the origin): the capsule lying along
## it, its mouth and its eyes.
const BODY_RADIUS: float = 1.7
const BODY_LENGTH: float = 5.6
const BODY_HEIGHT: float = 2.0
const MOUTH := FrogModel.MOUTH
const EYES := Vector3(0.0, 3.1, -1.85)

const MAX_HEALTH: float = 800.0
## How fast it mends sitting at the pond.
const MEND_PER_SECOND: float = 3.0
const TURN_PER_SECOND: float = 3.0
## A hop: up and forward (metres a second; forward less for a shorter hop), and the rest
## between hops (seconds, rolled in this range); hunting, it rests the shortest.
const HOP_UP: float = 11.0
const HOP_FORWARD: float = 9.0
const REST_SECONDS := Vector2(0.7, 1.6)
## Walls: a wall it can hop this high it hops; higher, it goes round.
const HOP_CLEAR: float = 5.5
## Its pace across ground that is not built (the hops' average).
const GHOST_SPEED: float = 6.0
## Its tongue: reach from its mouth, the warning before it (crouched), the wait between, how
## much it hurts and how hard it yanks the bug toward its mouth.
const TONGUE_REACH: float = 11.0
const TONGUE_WINDUP: float = 0.45
const TONGUE_COOLDOWN: float = 2.2
const TONGUE_DAMAGE: float = 40.0
const TONGUE_PULL: float = 12.0
## How far it sees a bug to hunt, and how far from the pond it hunts.
const SIGHT_RADIUS: float = 40.0
const ROAM_RADIUS: float = 120.0
## Within this of the pond it is home.
const HOME_RADIUS: float = 10.0
## Bugs caught in a night (or a rain) before it goes home.
const APPETITE: int = 4
## This much hurt within about FLEE_WINDOW_SECONDS sends it home to hide for HIDE_SECONDS.
const FLEE_DAMAGE: float = 150.0
const FLEE_WINDOW_SECONDS: float = 8.0
const HIDE_SECONDS: float = 35.0
## Prowling with nothing in sight: it hops toward a spot this far round the pond.
const PROWL_RADIUS: float = 60.0

var home: Vector3 = Vector3.ZERO
## The mode's word: night, and rain.
var night: bool = false
var wet: bool = false
var appetite: int = APPETITE
var task: Task = Task.SIT
## Bugs caught since it last went out.
var eaten: int = 0

var _shape: CollisionShape3D
var _was_out: bool = false
var _prey: FighterBody
var _windup: float = -1.0
var _cooldown: float = 0.0
var _rest_left: float = 0.0
var _airborne: bool = false
var _hurt: float = 0.0
var _fleeing: bool = false
var _hide_left: float = 0.0
var _prowl_point: Vector3 = Vector3.INF
var _look_left: float = 0.0


## A frog at its pond under parent (in the tree).
static func spawn(parent: Node, at_home: Vector3, map_info: MapInfo, terrain_node: Node3D) -> Frog:
	var frog := Frog.new()
	frog.name = "Frog"
	frog.map = map_info
	frog.terrain = terrain_node
	frog.home = at_home
	parent.add_child(frog)
	frog.global_position = at_home
	return frog


func _init() -> void:
	super()
	body_height = BODY_HEIGHT
	body_length = BODY_LENGTH
	turn_rate = TURN_PER_SECOND
	feel_ahead = 8.0
	hop_speed = HOP_UP
	hop_clear = HOP_CLEAR
	hop_near = 3.0
	ground_radius = 6.0
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.5
	_shape = CollisionShape3D.new()
	_shape.name = "Shape"
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_LENGTH
	_shape.shape = capsule
	_shape.rotation.x = PI * 0.5
	_shape.position = Vector3(0.0, BODY_HEIGHT, 0.0)
	add_child(_shape)
	health.max_health = MAX_HEALTH
	_model = FrogModel.new()
	_model.name = "Model"
	add_child(_model)


func _ready() -> void:
	super()
	if replica:
		return
	_yaw = randf() * TAU
	rotation.y = _yaw


## Where its mouth is.
func mouth() -> Vector3:
	return global_transform * MOUTH


func is_home(radius: float = HOME_RADIUS) -> bool:
	return _flat(global_position - home).length() <= radius


func _live(delta: float) -> void:
	if task == Task.DEAD:
		_shown_pose = GiantModel.Pose.DEAD
		_shown_speed = 0.0
		return
	if map != null and map.is_out_of_bounds(global_position):
		global_position = home
		velocity = Vector3.ZERO
	_tick_timers(delta)
	task = _choose()
	var goal: Vector3 = Vector3.INF
	var length: float = HOP_FORWARD
	match task:
		Task.SIT, Task.HIDE:
			if task == Task.SIT:
				health.heal(MEND_PER_SECOND * delta)
				_ambush(delta)
		Task.HOME, Task.FLEE:
			goal = home
		Task.PROWL:
			goal = _prowl_goal()
		Task.HUNT:
			if not _ambush(delta):
				goal = _prey.global_position
				# Land with the bug in reach, not on it.
				length = _flat(goal - global_position).length() - TONGUE_REACH * 0.6
	_hop(delta, goal, length)
	_shown_pose = GiantModel.Pose.AWAKE
	if task == Task.HIDE:
		_shown_pose = GiantModel.Pose.HIDE
	elif _airborne:
		_shown_pose = GiantModel.Pose.FLY
	elif _windup >= 0.0:
		_shown_pose = GiantModel.Pose.CROUCH
	_measure_speed(delta)


## What to do now, from the night, the rain, its hunger, its hurt and what it sees.
func _choose() -> Task:
	if _fleeing:
		if not is_home():
			return Task.FLEE
		_fleeing = false
		_hide_left = HIDE_SECONDS
	if _hide_left > 0.0:
		return Task.HIDE if is_home() else Task.HOME
	var out: bool = night or wet
	if out and not _was_out:
		eaten = 0
	_was_out = out
	if not out or eaten >= appetite:
		_prey = _prey if _prey_valid(_prey, TONGUE_REACH) else null
		return Task.SIT if is_home() else Task.HOME
	if not _prey_valid(_prey, SIGHT_RADIUS * 1.25):
		_prey = null
		_look_left = 0.0
	if _prey == null and _look_left <= 0.0:
		_look_left = 0.3
		_prey = _spot_prey(SIGHT_RADIUS)
	if _prey != null:
		return Task.HUNT
	return Task.PROWL


func _tick_timers(delta: float) -> void:
	_cooldown -= delta
	_hide_left -= delta
	_look_left -= delta
	_hurt = maxf(_hurt - FLEE_DAMAGE / FLEE_WINDOW_SECONDS * delta, 0.0)


## A bug still worth going for: alive, in play, in sight within reach of its eyes, and on the
## pond's ground.
func _prey_valid(bug: FighterBody, reach: float) -> bool:
	if bug == null or not is_instance_valid(bug) or not bug.is_in_play():
		return false
	var bug_health: Damageable = bug.get_node_or_null("Damageable") as Damageable
	if bug_health != null and not bug_health.is_alive():
		return false
	if bug.global_position.distance_to(global_position) > reach:
		return false
	if _flat(bug.global_position - home).length() > ROAM_RADIUS:
		return false
	return _sees(bug)


## The nearest bug it sees within reach of where it sits.
func _spot_prey(reach: float) -> FighterBody:
	for bug: FighterBody in _bugs_within(global_position, reach):
		if _flat(bug.global_position - home).length() <= ROAM_RADIUS and _sees(bug):
			return bug
	return null


func _sees(bug: Node3D) -> bool:
	return _clear_between(global_transform * EYES, bug.global_position + Vector3.UP * 0.4)


## The tongue for a bug in reach (the prey, or sitting, whatever comes near): turned to face it,
## a crouch, then the tongue. True while it is about that (it keeps still).
func _ambush(delta: float) -> bool:
	if _airborne:
		return false
	if _windup >= 0.0:
		if _prey != null and is_instance_valid(_prey):
			_face(_prey.global_position, delta)
		_windup -= delta
		if _windup < 0.0:
			_flick()
		return true
	if not _prey_valid(_prey, TONGUE_REACH + BODY_LENGTH * 0.5):
		var near: FighterBody = _spot_prey(TONGUE_REACH + BODY_LENGTH * 0.5)
		if near == null:
			return false
		_prey = near
	if mouth().distance_to(_prey.global_position) > TONGUE_REACH:
		return false
	_face(_prey.global_position, delta)
	if _cooldown <= 0.0 and _facing(_prey.global_position, 0.35):
		_windup = TONGUE_WINDUP
	return true


## The tongue: it catches the bug still in reach and in sight, and pulls it in; else a miss.
func _flick() -> void:
	_windup = -1.0
	_cooldown = TONGUE_COOLDOWN
	if _prey == null or not is_instance_valid(_prey):
		_strike_miss(mouth() + _forward() * TONGUE_REACH)
		return
	var target: Vector3 = _prey.global_position + Vector3.UP * 0.3
	if mouth().distance_to(target) > TONGUE_REACH * 1.15 or not _sees(_prey):
		_strike_miss(mouth() + (target - mouth()).normalized() * TONGUE_REACH)
		return
	_strike_at(_prey, TONGUE_DAMAGE)
	var toward: Vector3 = (mouth() - _prey.global_position).normalized()
	if _prey.has_method("launch"):
		_prey.call("launch", toward * TONGUE_PULL + Vector3.UP * 4.0)
	eaten += 1
	caught.emit()


func _prowl_goal() -> Vector3:
	if _prowl_point == Vector3.INF or _flat(global_position - _prowl_point).length() < 4.0:
		var turn: float = randf() * TAU
		var out_by: float = sqrt(randf()) * PROWL_RADIUS
		_prowl_point = home + Vector3(cos(turn), 0.0, sin(turn)) * out_by
	return _prowl_point


## Hops toward a goal (none: sits where it is), each hop no longer than length.
func _hop(delta: float, goal: Vector3, length: float) -> void:
	if not _ground_built():
		_airborne = false
		var wanted: Vector3 = _heading(goal)
		if wanted != Vector3.ZERO:
			_turn_to(wanted, delta)
		_walk_unbuilt(delta, GHOST_SPEED if wanted != Vector3.ZERO else 0.0)
		return
	_off_ghost()
	if is_on_floor() and velocity.y <= 0.0:
		if _airborne:
			_airborne = false
			_rest_left = randf_range(REST_SECONDS.x, REST_SECONDS.y)
			if task == Task.HUNT or task == Task.FLEE:
				_rest_left = REST_SECONDS.x
		velocity.x = 0.0
		velocity.z = 0.0
		_rest_left -= delta
		var wanted: Vector3 = _heading(goal)
		if wanted != Vector3.ZERO:
			_turn_to(wanted, delta)
			if _rest_left <= 0.0 and _forward().dot(wanted) > 0.9 and length > 1.0:
				_leap(minf(length, HOP_FORWARD * 2.0 * HOP_UP / _gravity))
	_fall(delta)
	move_and_slide()


func _leap(length: float) -> void:
	var airtime: float = 2.0 * HOP_UP / _gravity
	var forward: Vector3 = _forward() * clampf(length / airtime, 2.0, HOP_FORWARD)
	velocity.x = forward.x
	velocity.z = forward.z
	_jump(HOP_UP)
	_airborne = true


func _on_damaged(amount: float, _source: Node) -> void:
	_hurt += amount
	_windup = -1.0
	if _fleeing or _hurt < FLEE_DAMAGE:
		return
	_fleeing = true
	_prey = null
	fled.emit()


func _on_died() -> void:
	task = Task.DEAD
	velocity = Vector3.ZERO
	_shape.disabled = true
	slain.emit()


# --- Seen by every player (CharacterReplicas) ------------------------------------------------


## A copy of a host's frog (unparented).
static func make_replica(_spawn: Dictionary) -> Frog:
	var frog := Frog.new()
	frog.replica = true
	return frog


func replica_kind() -> StringName:
	return REPLICA_KIND


func _show_dead() -> void:
	task = Task.DEAD
