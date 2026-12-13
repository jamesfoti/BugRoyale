class_name Mole
extends Giant
## A mole, a giant at the bugs' scale (twelve metres from snout to rump at 1:80), the one giant
## that comes for the colony under earth. It is sent at night (the mode chooses which) from out
## in the yard's ground and digs its way through the earth toward the queen's chamber (its den:
## where the queen is), carving a tunnel as wide as itself as it goes: earth slows it, an open
## tunnel or cave does not. Near the den it smells out the brood: an egg within SMELL_RADIUS is
## eaten (a bite each), then the queen is bitten (lightly: QUEEN_BITE, so a visit nobody stops
## hurts her but does not end her) until it has had its fill, and any bug that comes within
## reach of its snout is bitten too. Finding nothing at the den, it goes.
##
## It leaves at dawn, or once it has eaten its fill (appetite), or hurt enough in a short while
## (fled): it digs away from the den and down, and is gone (gone) LEAVE_DISTANCE on. Killed, it
## lies where it fell (slain: the mode turns the carcass into food).
##
## It moves itself, through solid and open alike (no physics: it carves what stands in its
## way); its body can be shot, in its tunnel or where it breaks out.

## Gone: dug away out of reach.
signal gone
## It ate an egg.
signal ate_egg

enum Task { DIG, FEED, LEAVE, GONE, DEAD }

const REPLICA_KIND: StringName = &"mole"

## Its body, in world metres (forward is -Z, its belly at the origin): the capsule lying along
## it, and its snout.
const BODY_RADIUS: float = 2.6
const BODY_LENGTH: float = 12.0
const BODY_MIDDLE: float = 2.4
const SNOUT := Vector3(0.0, 2.1, -8.0)

const MAX_HEALTH: float = 1600.0
## How fast it goes through earth and through open ground, and how fast it turns.
const DIG_SPEED: float = 2.5
const OPEN_SPEED: float = 6.0
const TURN_PER_SECOND: float = 1.6
## The tunnel: as wide as this round its middle, carved every CARVE_STEP metres it goes.
const DIG_RADIUS: float = 3.2
const CARVE_STEP: float = 1.6
## Its bite: reach from its snout, damage, and the wait between bites.
const BITE_REACH: float = 4.5
const BITE_DAMAGE: float = 45.0
const BITE_SECONDS: float = 1.6
## A bite at the queen.
const QUEEN_BITE: float = 15.0
## How near the den it smells the brood, and bites at the brood (eggs, the queen) before it has
## had its fill.
const SMELL_RADIUS: float = 35.0
const APPETITE: int = 6
## This much hurt within about FLEE_WINDOW_SECONDS sends it away.
const FLEE_DAMAGE: float = 320.0
const FLEE_WINDOW_SECONDS: float = 10.0
## Leaving: it digs this far away (and down at this slope) and is gone.
const LEAVE_DISTANCE: float = 60.0
const LEAVE_SLOPE: float = 0.35

## Where it digs to (the queen's chamber), and the queen herself (null: none).
var den: Vector3 = Vector3.INF
var queen: Node3D
var appetite: int = APPETITE
var task: Task = Task.DIG
## Eggs eaten and bites at the queen this visit.
var eaten: int = 0

var _shape: CollisionShape3D
var _carved_at: Vector3 = Vector3.INF
var _bite_cooldown: float = 0.0
var _hurt: float = 0.0
var _left_from: Vector3 = Vector3.INF
var _away: Vector3 = Vector3.FORWARD
var _digging: bool = false


## A mole under parent at a point under earth, digging for a den.
static func spawn(
	parent: Node, at: Vector3, den_at: Vector3, map_info: MapInfo, terrain_node: Node3D
) -> Mole:
	var mole := Mole.new()
	mole.name = "Mole"
	mole.map = map_info
	mole.terrain = terrain_node
	mole.den = den_at
	parent.add_child(mole)
	mole.global_position = at
	var toward: Vector3 = _flat(den_at - at)
	if toward.length() > 0.1:
		mole._yaw = atan2(-toward.x, -toward.z)
		mole.rotation.y = mole._yaw
	return mole


func _init() -> void:
	super()
	body_height = BODY_MIDDLE
	body_length = BODY_LENGTH
	turn_rate = TURN_PER_SECOND
	# It carves its own way: nothing stops it.
	collision_mask = 0
	_shape = CollisionShape3D.new()
	_shape.name = "Shape"
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_LENGTH
	_shape.shape = capsule
	_shape.rotation.x = PI * 0.5
	_shape.position = Vector3(0.0, BODY_MIDDLE, -1.0)
	add_child(_shape)
	health.max_health = MAX_HEALTH
	_model = MoleModel.new()
	_model.name = "Model"
	add_child(_model)


func snout() -> Vector3:
	return global_transform * SNOUT


## Whether it is on its way out (or gone).
func is_leaving() -> bool:
	return task == Task.LEAVE or task == Task.GONE


## Off it goes, as at dawn.
func leave() -> void:
	if task == Task.DIG or task == Task.FEED:
		task = Task.LEAVE
		_left_from = global_position
		_away = _flat(global_position - den).normalized() if den != Vector3.INF else _forward()
		if _away == Vector3.ZERO:
			_away = -_forward()


func _live(delta: float) -> void:
	_shown_speed = 0.0
	if task == Task.DEAD or task == Task.GONE:
		_shown_pose = GiantModel.Pose.DEAD if task == Task.DEAD else GiantModel.Pose.DIG
		return
	_bite_cooldown -= delta
	_hurt = maxf(_hurt - FLEE_DAMAGE / FLEE_WINDOW_SECONDS * delta, 0.0)
	if task != Task.LEAVE and eaten >= appetite:
		leave()
	var goal: Vector3 = Vector3.INF
	match task:
		Task.DIG, Task.FEED:
			var food: Node3D = _brood_near()
			task = Task.FEED if food != null else Task.DIG
			if food != null:
				goal = _mouth_spot(food)
				if snout().distance_to(food.global_position) <= BITE_REACH:
					_face(food.global_position, delta)
					_bite(food)
					goal = Vector3.INF
			else:
				goal = den
				if global_position.distance_to(den) < 3.0:
					# Nothing to eat here.
					leave()
		Task.LEAVE:
			goal = _left_from + _away * (LEAVE_DISTANCE + 10.0)
			goal.y = _left_from.y - LEAVE_DISTANCE * LEAVE_SLOPE
			if _flat(global_position - _left_from).length() >= LEAVE_DISTANCE:
				task = Task.GONE
				gone.emit()
				return
	var bug: FighterBody = _bug_at_snout()
	if bug != null:
		_bite(bug)
	_burrow(delta, goal)
	_shown_pose = GiantModel.Pose.DIG if _digging else GiantModel.Pose.AWAKE


## The nearest egg within smell of the den (or of it), else the queen once it is at the den.
func _brood_near() -> Node3D:
	if den == Vector3.INF or global_position.distance_to(den) > SMELL_RADIUS * 2.0:
		return null
	var best: Node3D = null
	var best_distance: float = SMELL_RADIUS
	for node: Node in get_tree().get_nodes_in_group(AntEgg.GROUP):
		var egg: AntEgg = node as AntEgg
		if egg == null or egg.replica or not egg.is_alive():
			continue
		var distance: float = egg.global_position.distance_to(global_position)
		if distance < best_distance:
			best_distance = distance
			best = egg
	if best != null:
		return best
	if queen != null and is_instance_valid(queen) and bool(queen.call("is_alive")):
		if queen.global_position.distance_to(global_position) <= SMELL_RADIUS:
			return queen
	return null


## Where its body goes to bite a target: its snout on it.
func _mouth_spot(target: Node3D) -> Vector3:
	return target.global_position - Vector3.UP * SNOUT.y


func _bug_at_snout() -> FighterBody:
	var near: Array[FighterBody] = _bugs_within(snout(), BITE_REACH)
	return near[0] if not near.is_empty() else null


func _bite(target: Node3D) -> void:
	if _bite_cooldown > 0.0:
		return
	_bite_cooldown = BITE_SECONDS
	var egg: AntEgg = target as AntEgg
	_strike_at(target, QUEEN_BITE if target == queen else BITE_DAMAGE)
	if egg != null and not egg.is_alive():
		eaten += 1
		ate_egg.emit()
	elif target == queen:
		eaten += 1


## Through the earth toward a goal (none: it stays), carving as it goes.
func _burrow(delta: float, goal: Vector3) -> void:
	_digging = false
	if goal == Vector3.INF:
		return
	var toward: Vector3 = goal - global_position
	if toward.length() < 0.3:
		return
	_face(goal, delta)
	var solid: bool = _solid_at(snout())
	_digging = solid
	var speed: float = DIG_SPEED if solid else OPEN_SPEED
	# Its body follows its heading across, and the goal's height up and down.
	var step: Vector3 = _forward() * _flat(toward).length()
	step.y = toward.y
	var move: Vector3 = step.normalized() * minf(speed * delta, toward.length())
	global_position += move
	_shown_speed = move.length() / maxf(delta, 0.0001)
	if _carved_at == Vector3.INF or global_position.distance_to(_carved_at) >= CARVE_STEP:
		_carve()


func _carve() -> void:
	_carved_at = global_position
	var world: ChunkedTerrainWorld = _carving_terrain()
	if world == null:
		return
	var middle: Vector3 = global_position + Vector3.UP * BODY_MIDDLE
	var ahead: Vector3 = middle + _forward() * (BODY_LENGTH * 0.5 - 1.0)
	for spot: Vector3 in [ahead, middle]:
		if _solid_near(spot):
			world.apply_brush(spot, DIG_RADIUS, false)


func _solid_at(point: Vector3) -> bool:
	var solid_terrain: Node3D = _density_terrain()
	return solid_terrain != null and bool(solid_terrain.call("is_solid_at", point))


## Any earth left round a spot within the tunnel's width (nothing to carve otherwise).
func _solid_near(spot: Vector3) -> bool:
	if _solid_at(spot):
		return true
	for offset: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT]:
		if _solid_at(spot + offset * DIG_RADIUS * 0.8):
			return true
	return false


func _carving_terrain() -> ChunkedTerrainWorld:
	if terrain is ChunkedTerrainWorld:
		return terrain as ChunkedTerrainWorld
	return map.editable_terrain() if map != null else null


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


## A copy of a host's mole (unparented).
static func make_replica(_spawn: Dictionary) -> Mole:
	var mole := Mole.new()
	mole.replica = true
	return mole


func replica_kind() -> StringName:
	return REPLICA_KIND


func _show_dead() -> void:
	task = Task.DEAD
