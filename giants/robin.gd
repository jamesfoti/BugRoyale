class_name Robin
extends OpenGroundGiant
## A robin, a giant at the bugs' scale (about eighteen metres tall at 1:80), and a day's danger
## for whatever is out in the open. It flies in over the yard (the mode sends it by day), lands
## by the bugs and forages as a robin does: a short run, a stop with its head cocked, another
## run. A bug it sees within SIGHT_RADIUS it runs at, and once the bug is under its beak it draws
## its head back (the warning) and stabs: the peck hurts badly, and a bug that has moved out of
## reach by then is missed. A bug under earth, or the house, is out of its sight and reach.
##
## It leaves (flying off the way it came) after STAY_SECONDS, once it has eaten its fill
## (appetite), or hurt enough in a short while (fled), and is gone once off the map. Killed, it
## drops where it stood (slain: the mode turns the carcass into food).

enum Task { ARRIVE, FORAGE, HUNT, LEAVE, GONE, DEAD }

const REPLICA_KIND: StringName = &"robin"

## Its body: the capsule standing in it, its eyes, and where its beak strikes (in front of its
## feet, on the ground).
const BODY_RADIUS: float = 5.0
const BODY_HEIGHT: float = 13.0
const EYES_HIGH: float = 15.0
const BEAK_REACH := Vector3(0.0, 0.0, -9.0)

const MAX_HEALTH: float = 1500.0
const RUN_SPEED: float = 14.0
const FLY_SPEED: float = 32.0
const TURN_PER_SECOND: float = 4.0
## Foraging: a run of this long, then a stop of this long (seconds, rolled in these ranges).
const RUN_SECONDS := Vector2(0.8, 1.8)
const STOP_SECONDS := Vector2(1.0, 2.2)
## How far it sees a bug, and how far round the landing it forages.
const SIGHT_RADIUS: float = 55.0
const FORAGE_RADIUS: float = 70.0
## The peck: reach round the beak's spot, the warning before it, the wait between, and damage.
const PECK_REACH: float = 4.0
const PECK_WINDUP: float = 0.35
const PECK_COOLDOWN: float = 1.4
const PECK_DAMAGE: float = 50.0
## Seconds it stays, bugs pecked before it has had its fill, and the hurt within about
## FLEE_WINDOW_SECONDS that sends it off.
const STAY_SECONDS: float = 110.0
const APPETITE: int = 5
const FLEE_DAMAGE: float = 260.0
const FLEE_WINDOW_SECONDS: float = 10.0
## Flying in and out: how high over the ground it comes and goes.
const SKY_HEIGHT: float = 140.0

var landing: Vector3 = Vector3.INF
var appetite: int = APPETITE
var task: Task = Task.ARRIVE
var eaten: int = 0

var _shape: CollisionShape3D
var _stay_left: float = STAY_SECONDS
var _gait_left: float = 0.0
var _running: bool = false
var _forage_point: Vector3 = Vector3.INF
var _prey: FighterBody
var _windup: float = -1.0
var _cooldown: float = 0.0
var _hurt: float = 0.0
var _look_left: float = 0.0
var _falling: bool = false


## A robin flying in from entrance (high over the map's edge) to land at a spot, under parent.
static func spawn(
	parent: Node, from: Vector3, land_at: Vector3, map_info: MapInfo, terrain_node: Node3D
) -> Robin:
	var robin := Robin.new()
	robin.name = "Robin"
	robin.map = map_info
	robin.terrain = terrain_node
	robin.entrance = from
	robin.landing = land_at
	parent.add_child(robin)
	robin.global_position = from
	return robin


func _init() -> void:
	super()
	body_height = BODY_HEIGHT
	body_length = 16.0
	turn_rate = TURN_PER_SECOND
	eye_height = EYES_HIGH
	_shape = CollisionShape3D.new()
	_shape.name = "Shape"
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_HEIGHT
	_shape.shape = capsule
	_shape.position = Vector3(0.0, 4.0 + BODY_HEIGHT * 0.5, 0.0)
	add_child(_shape)
	health.max_health = MAX_HEALTH
	_model = RobinModel.new()
	_model.name = "Model"
	add_child(_model)


## Where its beak strikes.
func beak() -> Vector3:
	return global_transform * BEAK_REACH


func is_leaving() -> bool:
	return task == Task.LEAVE or task == Task.GONE


## Off it flies.
func leave() -> void:
	if task != Task.DEAD and task != Task.GONE:
		task = Task.LEAVE
		_windup = -1.0


func _live(delta: float) -> void:
	_shown_speed = 0.0
	match task:
		Task.DEAD:
			_shown_pose = GiantModel.Pose.DEAD
			if _falling:
				var ground: float = _ground_y(global_position, foot_reach)
				global_position.y = move_toward(global_position.y, ground, 25.0 * delta)
				_falling = global_position.y > ground + 0.05
			return
		Task.GONE:
			return
		Task.ARRIVE:
			_shown_pose = GiantModel.Pose.FLY
			_shown_speed = FLY_SPEED
			var approach: Vector3 = landing + Vector3.UP * 3.0
			if _fly_to(delta, approach, FLY_SPEED):
				task = Task.FORAGE
				_forage_point = landing
			return
		Task.LEAVE:
			_shown_pose = GiantModel.Pose.FLY
			_shown_speed = FLY_SPEED
			if _fly_to(delta, entrance, FLY_SPEED):
				task = Task.GONE
				gone.emit()
			return
	_cooldown -= delta
	_look_left -= delta
	_stay_left -= delta
	_hurt = maxf(_hurt - FLEE_DAMAGE / FLEE_WINDOW_SECONDS * delta, 0.0)
	if _stay_left <= 0.0 or eaten >= appetite:
		leave()
		return
	if not _prey_valid(_prey):
		_prey = null
	if _prey == null and _look_left <= 0.0 and not _running:
		_look_left = 0.4
		_prey = _spot_bug(global_position, SIGHT_RADIUS)
	task = Task.HUNT if _prey != null else Task.FORAGE
	_shown_pose = GiantModel.Pose.AWAKE
	if task == Task.HUNT:
		_hunt(delta)
	else:
		_forage(delta)
	if _windup >= 0.0:
		_shown_pose = GiantModel.Pose.CROUCH


func _prey_valid(bug: FighterBody) -> bool:
	if bug == null or not is_instance_valid(bug) or not bug.is_in_play():
		return false
	var bug_health: Damageable = bug.get_node_or_null("Damageable") as Damageable
	if bug_health != null and not bug_health.is_alive():
		return false
	if bug.global_position.distance_to(global_position) > SIGHT_RADIUS * 1.3:
		return false
	return not _inside_keep_out(bug.global_position) and _sees(bug)


## A run, a stop, a run, about the landing.
func _forage(delta: float) -> void:
	_gait_left -= delta
	if _gait_left <= 0.0:
		_running = not _running
		if _running:
			_gait_left = randf_range(RUN_SECONDS.x, RUN_SECONDS.y)
			var turn: float = randf() * TAU
			_forage_point = landing + Vector3(cos(turn), 0.0, sin(turn)) * randf() * FORAGE_RADIUS
		else:
			_gait_left = randf_range(STOP_SECONDS.x, STOP_SECONDS.y)
	var went: float = _stride(delta, _forage_point if _running else Vector3.INF, RUN_SPEED)
	_shown_speed = went / maxf(delta, 0.0001)


## At a bug: run till it is under the beak, draw back, stab.
func _hunt(delta: float) -> void:
	_running = false
	if _windup >= 0.0:
		_face(_prey.global_position, delta)
		_stride(delta, Vector3.INF, 0.0)
		_windup -= delta
		if _windup < 0.0:
			_peck()
		return
	var gap: float = _flat(_prey.global_position - beak()).length()
	if gap > PECK_REACH:
		# Its feet go where its beak should be.
		var goal: Vector3 = _prey.global_position - _forward() * BEAK_REACH.length()
		var went: float = _stride(delta, goal, RUN_SPEED)
		_shown_speed = went / maxf(delta, 0.0001)
		if went <= 0.0:
			_face(_prey.global_position, delta)
		return
	_face(_prey.global_position, delta)
	_stride(delta, Vector3.INF, 0.0)
	if _cooldown <= 0.0:
		_windup = PECK_WINDUP


func _peck() -> void:
	_windup = -1.0
	_cooldown = PECK_COOLDOWN
	if _prey == null or not is_instance_valid(_prey):
		_strike_miss(beak())
		return
	var gap: float = _flat(_prey.global_position - beak()).length()
	if gap > PECK_REACH * 1.25 or not _sees(_prey):
		_strike_miss(beak())
		return
	_strike_at(_prey, PECK_DAMAGE)
	eaten += 1


func _on_damaged(amount: float, _source: Node) -> void:
	_hurt += amount
	if _hurt >= FLEE_DAMAGE and not is_leaving() and task != Task.ARRIVE:
		leave()
		fled.emit()


func _on_died() -> void:
	task = Task.DEAD
	_falling = true
	_shape.disabled = true
	slain.emit()


# --- Seen by every player (CharacterReplicas) ------------------------------------------------


## A copy of a host's robin (unparented).
static func make_replica(_spawn: Dictionary) -> Robin:
	var robin := Robin.new()
	robin.replica = true
	return robin


func replica_kind() -> StringName:
	return REPLICA_KIND


func _show_dead() -> void:
	task = Task.DEAD
