class_name Cat
extends OpenGroundGiant
## The house cat, a giant among giants at the bugs' scale (about forty metres from nose to rump
## at 1:80). Some days it is let out (the mode sends it): it comes out at the foot of the house
## and prowls the yard, now and then sitting a while in the sun. Bugs are a game to it: a bug it
## sees moving within NOTICE_RADIUS it stalks, slow and low, to POUNCE_RANGE, crouches with its
## rump wiggling (the warning), and pounces: a leap that comes down where the bug was, its
## forepaws slamming every bug within SLAM_RADIUS of where it lands and throwing them. Then it
## watches a moment and goes again, a few times, before it tires of that bug. Under earth a bug
## is out of its sight.
##
## It goes back in (to where it came out, and is gone) after STAY_SECONDS, at dusk, or hurt
## enough in a short while (fled). Killed, it lies on its side (slain: the mode turns the carcass
## into food).

enum Task { PROWL, LOAF, STALK, CROUCH, POUNCE, WATCH, LEAVE, GONE, DEAD }

const REPLICA_KIND: StringName = &"cat"

## Its body: the capsule lying along it, its eyes, its paws' reach in front of its feet.
const BODY_RADIUS: float = 9.0
const BODY_LENGTH: float = 38.0
const BODY_MIDDLE: float = 20.0
const EYES_HIGH: float = 30.0
const PAWS := Vector3(0.0, 0.0, -14.0)

const MAX_HEALTH: float = 6000.0
const WALK_SPEED: float = 9.0
const STALK_SPEED: float = 4.0
const TURN_PER_SECOND: float = 2.2
## How far round where it came out it prowls (or round the lure, LURE_SHARE of the time), and
## its sits in the sun (seconds).
const PROWL_RADIUS: float = 180.0
const LURE_RADIUS: float = 60.0
const LURE_SHARE: float = 0.65
const LOAF_SECONDS := Vector2(12.0, 25.0)
const LOAF_CHANCE: float = 0.25
## Noticing: how far it sees a bug, and how fast a bug must go for it to be noticed.
const NOTICE_RADIUS: float = 75.0
const NOTICE_SPEED: float = 0.6
## The pounce: from how far, the crouch before, the leap's time, the slam's reach, damage and
## throw, the watch after, and how many pounces before it tires of a bug (and for how long).
const POUNCE_RANGE: float = 34.0
const CROUCH_SECONDS: float = 1.3
const POUNCE_SECONDS: float = 0.9
const POUNCE_HEIGHT: float = 12.0
const SLAM_RADIUS: float = 7.0
const SLAM_DAMAGE: float = 50.0
const SLAM_THROW: float = 14.0
const WATCH_SECONDS: float = 2.5
const POUNCES_PER_BUG: int = 3
const BORED_SECONDS: float = 25.0
## Seconds it stays out, and the hurt within about FLEE_WINDOW_SECONDS that sends it in.
const STAY_SECONDS: float = 150.0
const FLEE_DAMAGE: float = 800.0
const FLEE_WINDOW_SECONDS: float = 10.0

var task: Task = Task.PROWL
## Where the bugs are (the colony): it prowls toward there more often than not; INF for none.
var lure: Vector3 = Vector3.INF

var _shape: CollisionShape3D
var _stay_left: float = STAY_SECONDS
var _prowl_point: Vector3 = Vector3.INF
var _loaf_left: float = 0.0
var _prey: FighterBody
var _pounces: int = 0
var _timer: float = 0.0
var _leap_from: Vector3 = Vector3.ZERO
var _leap_to: Vector3 = Vector3.ZERO
var _hurt: float = 0.0
var _look_left: float = 0.0
## Bugs it has tired of (instance id -> seconds left).
var _bored: Dictionary = {}
var _last_seen: Dictionary = {}


## A cat let out of the house at a spot (where it goes back in), under parent.
static func spawn(parent: Node, at: Vector3, map_info: MapInfo, terrain_node: Node3D) -> Cat:
	var cat := Cat.new()
	cat.name = "Cat"
	cat.map = map_info
	cat.terrain = terrain_node
	cat.entrance = at
	parent.add_child(cat)
	cat.global_position = at
	return cat


func _init() -> void:
	super()
	body_height = BODY_MIDDLE
	body_length = BODY_LENGTH
	turn_rate = TURN_PER_SECOND
	eye_height = EYES_HIGH
	foot_reach = 90.0
	_shape = CollisionShape3D.new()
	_shape.name = "Shape"
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_LENGTH
	_shape.shape = capsule
	_shape.rotation.x = PI * 0.5
	_shape.position = Vector3(0.0, BODY_MIDDLE, 0.0)
	add_child(_shape)
	health.max_health = MAX_HEALTH
	_model = CatModel.new()
	_model.name = "Model"
	add_child(_model)


func _ready() -> void:
	super()
	if replica:
		return
	if keep_out.has_area():
		# Facing out of the house.
		var out: Vector3 = _flat(global_position - _keep_out_middle())
		if out.length() > 0.1:
			_yaw = atan2(-out.x, -out.z)
			rotation.y = _yaw


func paws() -> Vector3:
	return global_transform * PAWS


func is_leaving() -> bool:
	return task == Task.LEAVE or task == Task.GONE


## In it goes.
func leave() -> void:
	if task != Task.DEAD and task != Task.GONE and task != Task.POUNCE:
		task = Task.LEAVE


func _live(delta: float) -> void:
	_shown_speed = 0.0
	if task == Task.DEAD:
		_shown_pose = GiantModel.Pose.DEAD
		return
	if task == Task.GONE:
		return
	_tick_timers(delta)
	if _stay_left <= 0.0 and task != Task.POUNCE:
		leave()
	var went: float = 0.0
	_shown_pose = GiantModel.Pose.AWAKE
	match task:
		Task.LEAVE:
			went = _stride(delta, entrance, WALK_SPEED)
			if _flat(global_position - entrance).length() < 3.0:
				task = Task.GONE
				gone.emit()
		Task.POUNCE:
			_leap(delta)
			_shown_pose = GiantModel.Pose.FLY
		Task.CROUCH:
			_shown_pose = GiantModel.Pose.CROUCH
			if _prey_valid(_prey):
				_face(_prey.global_position, delta)
			_timer -= delta
			if _timer <= 0.0:
				_pounce()
		Task.WATCH:
			_timer -= delta
			if _timer <= 0.0:
				task = Task.STALK if _prey_valid(_prey) else Task.PROWL
		Task.STALK:
			if not _prey_valid(_prey):
				task = Task.PROWL
			else:
				_shown_pose = GiantModel.Pose.CROUCH
				var gap: float = _flat(_prey.global_position - global_position).length()
				if gap <= POUNCE_RANGE:
					_face(_prey.global_position, delta)
					if _facing(_prey.global_position, 0.3):
						task = Task.CROUCH
						_timer = CROUCH_SECONDS
				else:
					went = _stride(delta, _prey.global_position, STALK_SPEED)
		Task.LOAF:
			_shown_pose = GiantModel.Pose.SLEEP
			_loaf_left -= delta
			_notice()
			if _loaf_left <= 0.0:
				task = Task.PROWL
		Task.PROWL:
			_notice()
			if task == Task.PROWL:
				went = _stride(delta, _prowl_goal(), WALK_SPEED)
	if task != Task.POUNCE and went <= 0.0 and task != Task.LEAVE:
		_stride(delta, Vector3.INF, 0.0)
	_shown_speed = went / maxf(delta, 0.0001)


func _tick_timers(delta: float) -> void:
	_stay_left -= delta
	_look_left -= delta
	_hurt = maxf(_hurt - FLEE_DAMAGE / FLEE_WINDOW_SECONDS * delta, 0.0)
	for bug_id: int in _bored.keys():
		_bored[bug_id] = float(_bored[bug_id]) - delta
		if float(_bored[bug_id]) <= 0.0:
			_bored.erase(bug_id)


## A bug moving in sight catches its eye: it stalks it.
func _notice() -> void:
	if _look_left > 0.0:
		return
	_look_left = 0.35
	var seen: Dictionary = {}
	for bug: FighterBody in _bugs_within(global_position, NOTICE_RADIUS):
		var bug_id: int = bug.get_instance_id()
		seen[bug_id] = bug.global_position
		if _bored.has(bug_id) or _inside_keep_out(bug.global_position):
			continue
		var before: Variant = _last_seen.get(bug_id)
		if before == null:
			continue
		var moved: float = _flat(bug.global_position - (before as Vector3)).length()
		if moved / 0.35 < NOTICE_SPEED or not _sees(bug):
			continue
		_prey = bug
		_pounces = 0
		task = Task.STALK
		break
	_last_seen = seen


func _prey_valid(bug: FighterBody) -> bool:
	if bug == null or not is_instance_valid(bug) or not bug.is_in_play():
		return false
	if _bored.has(bug.get_instance_id()):
		return false
	var bug_health: Damageable = bug.get_node_or_null("Damageable") as Damageable
	if bug_health != null and not bug_health.is_alive():
		return false
	if bug.global_position.distance_to(global_position) > NOTICE_RADIUS * 1.4:
		return false
	return not _inside_keep_out(bug.global_position) and _sees(bug)


func _prowl_goal() -> Vector3:
	if _prowl_point == Vector3.INF or _flat(global_position - _prowl_point).length() < 6.0:
		if _prowl_point != Vector3.INF and randf() < LOAF_CHANCE:
			task = Task.LOAF
			_loaf_left = randf_range(LOAF_SECONDS.x, LOAF_SECONDS.y)
		var turn: float = randf() * TAU
		var out_by: float = lerpf(30.0, PROWL_RADIUS, sqrt(randf()))
		_prowl_point = entrance + Vector3(cos(turn), 0.0, sin(turn)) * out_by
		if lure != Vector3.INF and randf() < LURE_SHARE:
			out_by = sqrt(randf()) * LURE_RADIUS
			_prowl_point = lure + Vector3(cos(turn), 0.0, sin(turn)) * out_by
		if _inside_keep_out(_prowl_point):
			_prowl_point = entrance + _flat(entrance - _keep_out_middle()).normalized() * out_by
	return _prowl_point


## Off the ground toward where the bug is now: its paws land there.
func _pounce() -> void:
	if not _prey_valid(_prey):
		task = Task.PROWL
		return
	task = Task.POUNCE
	_timer = 0.0
	_leap_from = global_position
	var paws_offset: Vector3 = paws() - global_position
	_leap_to = _prey.global_position - _flat(paws_offset)
	_leap_to.y = _ground_y(_leap_to, foot_reach)
	_pounces += 1


func _leap(delta: float) -> void:
	_timer += delta
	var share: float = clampf(_timer / POUNCE_SECONDS, 0.0, 1.0)
	var at: Vector3 = _leap_from.lerp(_leap_to, share)
	at.y += sin(share * PI) * POUNCE_HEIGHT
	global_position = at
	_shown_speed = _flat(_leap_to - _leap_from).length() / POUNCE_SECONDS
	if share < 1.0:
		return
	_slam()
	task = Task.WATCH
	_timer = WATCH_SECONDS
	if _pounces >= POUNCES_PER_BUG and _prey != null and is_instance_valid(_prey):
		_bored[_prey.get_instance_id()] = BORED_SECONDS
		_prey = null


## Its forepaws come down: every bug within SLAM_RADIUS is hurt and thrown.
func _slam() -> void:
	var landed: Vector3 = paws()
	var hit: Array[FighterBody] = _bugs_within(landed, SLAM_RADIUS)
	if hit.is_empty():
		_strike_miss(landed)
		return
	for bug: FighterBody in hit:
		_strike_at(bug, SLAM_DAMAGE)
		var away: Vector3 = _flat(bug.global_position - landed)
		away = away.normalized() if away.length() > 0.1 else _forward()
		if bug.has_method("launch"):
			bug.call("launch", away * SLAM_THROW + Vector3.UP * 8.0)


func _keep_out_middle() -> Vector3:
	var middle: Vector2 = keep_out.get_center()
	return Vector3(middle.x, global_position.y, middle.y)


func _on_damaged(amount: float, _source: Node) -> void:
	_hurt += amount
	if _hurt >= FLEE_DAMAGE and not is_leaving():
		leave()
		fled.emit()


func _on_died() -> void:
	task = Task.DEAD
	_shape.disabled = true
	slain.emit()


# --- Seen by every player (CharacterReplicas) ------------------------------------------------


## A copy of a host's cat (unparented).
static func make_replica(_spawn: Dictionary) -> Cat:
	var cat := Cat.new()
	cat.replica = true
	return cat


func replica_kind() -> StringName:
	return REPLICA_KIND


func _show_dead() -> void:
	task = Task.DEAD
