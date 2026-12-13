class_name OpenGroundGiant
extends Giant
## A giant too big for the walls the others go round (a robin, a cat): it strides over the
## yard's ground and up onto the beds (its feet follow the highest built ground under it, or the
## terrain's own heights where the ground is not built), never into the house (keep_out), and
## turns from a rise steeper than it can step. It moves itself (no physics), comes for a visit
## and goes (gone), and takes bugs it can see from its eyes (a bug under earth is out of sight).

## Gone: it left the map.
signal gone

## How high a rise it steps up in one stride (metres per metre across), and how fast its feet
## rise and fall to the ground.
const STEP_SLOPE: float = 2.5
const CLIMB_SPEED: float = 30.0

## The house's footprint (x/z) it keeps out of; empty for none.
var keep_out: Rect2 = Rect2()
## Where it came onto the map and leaves by.
var entrance: Vector3 = Vector3.INF
## Its eyes above its feet, and how far round it looks for its feet's ground.
var eye_height: float = 10.0
var foot_reach: float = 80.0


func _init() -> void:
	super()
	collision_mask = 0


## Whether it sees a bug from its eyes.
func _sees(bug: Node3D) -> bool:
	return _clear_between(
		global_position + Vector3.UP * eye_height, bug.global_position + Vector3.UP * 0.4
	)


## The nearest bug in play it sees within reach of a point, outside the house.
func _spot_bug(point: Vector3, reach: float) -> FighterBody:
	for bug: FighterBody in _bugs_within(point, reach):
		if _inside_keep_out(bug.global_position):
			continue
		if _sees(bug):
			return bug
	return null


func _inside_keep_out(point: Vector3) -> bool:
	return keep_out.has_area() and keep_out.grow(2.0).has_point(Vector2(point.x, point.z))


## Strides toward a goal at a pace over the ground (none: stands), round the house and rises too
## steep to step. Returns how far it went.
func _stride(delta: float, goal: Vector3, pace: float) -> float:
	var target_y: float = _ground_y(global_position, foot_reach)
	if goal == Vector3.INF or pace <= 0.0:
		global_position.y = move_toward(global_position.y, target_y, CLIMB_SPEED * delta)
		return 0.0
	var toward: Vector3 = _flat(goal - global_position)
	if toward.length() < 0.5:
		global_position.y = move_toward(global_position.y, target_y, CLIMB_SPEED * delta)
		return 0.0
	var wanted: Vector3 = _open_way(toward.normalized(), pace * delta)
	_turn_to(wanted, delta)
	var step: float = minf(pace * delta * clampf(_forward().dot(wanted), 0.2, 1.0), toward.length())
	var next: Vector3 = global_position + _forward() * step
	if _inside_keep_out(next) or not _steppable(global_position, next):
		return 0.0
	next.y = move_toward(global_position.y, _ground_y(next, foot_reach), CLIMB_SPEED * delta)
	global_position = next
	return step


## The way toward wanted, turned aside from the house or a rise too steep to step.
func _open_way(wanted: Vector3, step: float) -> Vector3:
	var probe: float = maxf(step * 6.0, body_length * 0.5)
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4]:
		var way: Vector3 = wanted.rotated(Vector3.UP, turn)
		var ahead: Vector3 = global_position + way * probe
		if not _inside_keep_out(ahead) and _steppable(global_position, ahead):
			return way
	return -wanted


func _steppable(from: Vector3, to: Vector3) -> bool:
	var across: float = _flat(to - from).length()
	var rise: float = _ground_y(to, foot_reach) - from.y
	return rise <= maxf(across * STEP_SLOPE, 3.0)


## Flies straight toward a point at a speed; true once there.
func _fly_to(delta: float, point: Vector3, speed: float) -> bool:
	var toward: Vector3 = point - global_position
	if _flat(toward).length() > 1.0:
		_turn_to(_flat(toward).normalized(), delta)
	if toward.length() <= speed * delta:
		global_position = point
		return true
	global_position += toward.normalized() * speed * delta
	return false
