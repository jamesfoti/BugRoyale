class_name Giant
extends CharacterBody3D
## An animal that is a giant at the bugs' scale (the backyard's 1:80): a mouse, a rat, a frog, a
## mole, a robin, a cat. Each is its own body with its own mind (not a FighterBody with a
## BotBrain), on a team of its own (no bug's shot is friendly fire to it, and its attack hurts
## every bug), hurt like anything else through its Damageable. This holds what they share:
##
## - Walking on the ground (_move): toward a goal at a pace, turning at turn_rate, round walls
##   felt ahead (a low wall close by is hopped), and where the map's ground is not built (far
##   from every player on a map that streams its surface) along the terrain's own heights
##   without physics, feeling for structures in the terrain's density, settling onto the built
##   ground once it stands round it. Giants that fly or dig move themselves and use the ground
##   probes here (_ground_y, _clear_between).
## - Bugs about it (_bugs_within) and its attack on one (_strike_at), which every machine shows.
## - Being seen by every player (CharacterReplicas): its transform, pose, pace, attacks and
##   health. A copy (replica) only shows them; it decides nothing.
##
## Each giant sets its body's numbers in _init (after this one's), builds its model into _model,
## and lives in _live(delta) on the host, setting _shown_pose and _shown_speed as it goes.

## Hurt enough, it runs for home (or leaves the map).
signal fled
## Killed.
signal slain

## Every giant is in this group.
const GROUP: StringName = &"giant"
## A team of their own.
const TEAM: int = 950
## Ground steeper than this (the normal's up share) is a wall to go round.
const WALL_UP_SHARE: float = 0.5
## Feelers: the side ones' angle, and how long it keeps to one side going round a wall.
const FEEL_ANGLE: float = 0.7
const SIDE_SECONDS: float = 1.5

## The map (ground probes, bounds) and the terrain (whether its ground is built, and its own
## heights where not); either may be null (a test's flat floor).
var map: MapInfo
var terrain: Node3D
var health: Damageable
## A copy of the host's giant on another machine (CharacterReplicas): it goes where the host's
## goes, posed as it is, and decides nothing.
var replica: bool = false

## Its body, set by each giant: its height (where it feels for walls), its length, how fast it
## turns, how far ahead it feels, how hard it hops a low wall (no higher than hop_clear, within
## hop_near of its front), and how far round itself the ground must be built for physics.
var body_height: float = 1.6
var body_length: float = 7.0
var turn_rate: float = 3.5
var feel_ahead: float = 7.0
var hop_speed: float = 12.5
var hop_clear: float = 6.5
var hop_near: float = 4.0
var ground_radius: float = 6.0

var _model: GiantModel
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _yaw: float = 0.0
## Walking on the terrain's own heights (its ground not built).
var _ghost: bool = false
var _side: float = 0.0
var _side_left: float = 0.0
## How it is shown (every machine draws it from these): its pose, its pace, how many attacks it
## has made (a copy plays one when the count goes up) and where the last was aimed.
var _shown_pose: GiantModel.Pose = GiantModel.Pose.AWAKE
var _shown_speed: float = 0.0
var _strikes: int = 0
var _aim: Vector3 = Vector3.INF
var _last_position: Vector3 = Vector3.ZERO
## A hop began this step: the floor does not take its lift back.
var _jumped: bool = false
var _replica_transform: Transform3D = Transform3D.IDENTITY
var _replica_glide: bool = true


func _init() -> void:
	# Once, though a subclass's _init calls it too.
	if health != null:
		return
	collision_layer = MapInfo.FIGHTER_LAYER
	# The ground and the house's structure; bugs do not stop it (it steps over them).
	collision_mask = MapInfo.TERRAIN_LAYER | MapInfo.STRUCTURE_LAYER
	health = Damageable.new()
	health.name = "Damageable"
	health.team = TEAM
	add_child(health)


func _ready() -> void:
	add_to_group(GROUP)
	if replica:
		for child: Node in get_children():
			if child is CollisionShape3D:
				(child as CollisionShape3D).disabled = true
		return
	add_to_group(CharacterReplicas.GROUP)
	health.damaged.connect(_on_damaged)
	health.died.connect(_die)
	_last_position = global_position


func is_alive() -> bool:
	return health.is_alive()


func _physics_process(delta: float) -> void:
	if replica:
		global_transform = CharacterReplicas.glide_toward(
			global_transform, _replica_transform, delta, _replica_glide
		)
		_model.pose(delta, _shown_speed, _shown_pose)
		return
	if not Authority.is_host():
		return
	_live(delta)
	_model.pose(delta, _shown_speed, _shown_pose)


## Its life for a frame, on the host.
func _live(_delta: float) -> void:
	pass


func _on_damaged(_amount: float, _source: Node) -> void:
	pass


func _on_died() -> void:
	pass


## Dead: shown so at once (the next snapshot has it), then its own end.
func _die() -> void:
	_shown_pose = GiantModel.Pose.DEAD
	_shown_speed = 0.0
	_on_died()


## Its pace as shown, measured from how far it went, so a walk on the terrain's own heights
## (no velocity) shows its stride too.
func _measure_speed(delta: float) -> void:
	_shown_speed = _flat(global_position - _last_position).length() / maxf(delta, 0.0001)
	_last_position = global_position


# --- Bugs ------------------------------------------------------------------------------------


## Every bug in play and alive within radius of a point, nearest first.
func _bugs_within(point: Vector3, radius: float) -> Array[FighterBody]:
	var found: Array[FighterBody] = []
	var distances: Array[float] = []
	for node: Node in get_tree().get_nodes_in_group(&"fighter"):
		var bug: FighterBody = node as FighterBody
		if bug == null or bug.replica or not bug.is_in_play():
			continue
		var bug_health: Damageable = bug.get_node_or_null("Damageable") as Damageable
		if bug_health != null and not bug_health.is_alive():
			continue
		var distance: float = bug.global_position.distance_to(point)
		if distance > radius:
			continue
		var at: int = distances.bsearch(distance)
		distances.insert(at, distance)
		found.insert(at, bug)
	return found


## Its attack lands on a target (a bug, the queen, an egg): every machine sees it played.
func _strike_at(target: Node3D, damage: float) -> void:
	_strikes += 1
	_aim = target.global_position if target != null else Vector3.INF
	_model.strike(_aim)
	if target == null:
		return
	var target_health: Damageable = target.get_node_or_null("Damageable") as Damageable
	if target_health != null:
		target_health.apply_damage(damage, self)


## Its attack played with nothing hit (a miss).
func _strike_miss(at: Vector3) -> void:
	_strikes += 1
	_aim = at
	_model.strike(at)


# --- Seen by every player (CharacterReplicas) ------------------------------------------------


func replica_spawn() -> Dictionary:
	return {}


func replica_state() -> Dictionary:
	return {
		"transform": global_transform,
		"pose": int(_shown_pose),
		"speed": _shown_speed,
		"strikes": _strikes,
		"aim": _aim,
		"health": health.health,
	}


func apply_replica_state(shown: Dictionary, glide: bool) -> void:
	_replica_glide = glide
	_replica_transform = shown.get("transform", global_transform)
	if not glide or not is_inside_tree():
		global_transform = _replica_transform
	_shown_pose = int(shown.get("pose", _shown_pose)) as GiantModel.Pose
	_shown_speed = float(shown.get("speed", _shown_speed))
	_aim = shown.get("aim", _aim)
	var strikes: int = int(shown.get("strikes", _strikes))
	if strikes > _strikes:
		_model.strike(_aim)
	_strikes = strikes
	health.show_health(float(shown.get("health", health.health)))
	if _shown_pose == GiantModel.Pose.DEAD:
		_show_dead()


## A copy shows its giant dead (the host's has died).
func _show_dead() -> void:
	pass


# --- Moving on the ground ----------------------------------------------------------------------


func _face(point: Vector3, delta: float) -> void:
	var toward: Vector3 = _flat(point - global_position)
	if toward.length() < 0.1:
		return
	_turn_to(toward.normalized(), delta)


func _turn_to(direction: Vector3, delta: float) -> void:
	var wanted_yaw: float = atan2(-direction.x, -direction.z)
	_yaw = rotate_toward(_yaw, wanted_yaw, turn_rate * delta)
	rotation.y = _yaw


func _forward() -> Vector3:
	return Vector3(-sin(_yaw), 0.0, -cos(_yaw))


## Whether it faces a point (x/z) to within an angle.
func _facing(point: Vector3, angle: float) -> bool:
	var toward: Vector3 = _flat(point - global_position)
	if toward.length() < 0.1:
		return true
	return _forward().angle_to(toward.normalized()) <= angle


## The way toward a goal round what stands in the way (ZERO: there already, or no goal).
func _heading(goal: Vector3) -> Vector3:
	if goal == Vector3.INF:
		return Vector3.ZERO
	var toward: Vector3 = _flat(goal - global_position)
	if toward.length() <= 0.5:
		return Vector3.ZERO
	return _round_walls(toward.normalized())


## Walks (or runs) toward a goal at a pace, round what stands in the way; stands still for none.
func _move(delta: float, goal: Vector3, pace: float) -> void:
	var wanted: Vector3 = _heading(goal) if pace > 0.0 else Vector3.ZERO
	var speed: float = 0.0
	if wanted != Vector3.ZERO:
		_turn_to(wanted, delta)
		# Slow in a hard turn.
		speed = pace * clampf(_forward().dot(wanted), 0.25, 1.0)
	_on_headway(delta, speed, goal)
	if not _ground_built():
		_walk_unbuilt(delta, speed)
		return
	_off_ghost()
	var forward: Vector3 = _forward()
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	_fall(delta)
	move_and_slide()


## Off the ground, up at a speed (kept through this step's fall).
func _jump(speed: float) -> void:
	velocity.y = speed
	_jumped = true


## Gravity, or none while it stands (but for a hop just begun).
func _fall(delta: float) -> void:
	if _jumped:
		_jumped = false
		return
	if is_on_floor():
		velocity.y = minf(velocity.y, 0.0)
	else:
		velocity.y -= _gravity * delta


## Called every step of a walk: the speed it goes at toward a goal, to watch it is getting on.
func _on_headway(_delta: float, _speed: float, _goal: Vector3) -> void:
	pass


## Back on built ground after a walk on the terrain's own heights.
func _off_ghost() -> void:
	if _ghost:
		_ghost = false
		_seat_on_ground()


## Feelers: a wall ahead turns it along the wall, to the side that is clear, kept a moment so
## it goes round rather than dithering. A low wall close by it hops.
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


## A wall within feel_ahead along a direction at its body's height: a steep face of the built
## ground, or (where the ground is not built) solid in the terrain's own density. A low wall
## close by is hopped instead (true only for one too high, or not yet close enough to hop).
func _wall_ahead(direction: Vector3) -> bool:
	if _ghost or not is_inside_tree():
		return _solid_ahead(direction)
	var hit: Dictionary = _feel(direction, body_height)
	if hit.is_empty() or (hit.normal as Vector3).y >= WALL_UP_SHARE:
		return false
	if not _feel(direction, hop_clear).is_empty():
		return true
	var near: float = _flat(hit.position - global_position).length()
	if near > hop_near + body_length * 0.5:
		return false
	if is_on_floor():
		_jump(hop_speed)
	return false


func _feel(direction: Vector3, height: float) -> Dictionary:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var from: Vector3 = global_position + Vector3.UP * height
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * feel_ahead)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return space.intersect_ray(query)


## Where the ground is not built: whether the terrain's density is solid ahead at its body's
## height (a raised bed, the house).
func _solid_ahead(direction: Vector3) -> bool:
	var solid_terrain: Node3D = _density_terrain()
	if solid_terrain == null:
		return false
	for share: float in [0.5, 1.0]:
		var point: Vector3 = global_position + direction * feel_ahead * share
		point.y = global_position.y + body_height
		if bool(solid_terrain.call("is_solid_at", point)):
			return true
	return false


## The terrain that answers is_solid_at (the map's world, or its editable terrain).
func _density_terrain() -> Node3D:
	if terrain == null:
		return null
	if terrain.has_method("is_solid_at"):
		return terrain
	if map != null and map.editable_terrain() != null:
		return map.editable_terrain()
	return null


## Whether the ground round it is built (always, without a terrain that streams).
func _ground_built() -> bool:
	if terrain == null or not terrain.has_method("is_ground_ready_around"):
		return true
	return bool(terrain.call("is_ground_ready_around", global_position, ground_radius))


## Far from every player: along the terrain's own heights, no physics.
func _walk_unbuilt(delta: float, speed: float) -> void:
	_ghost = true
	velocity = Vector3.ZERO
	var next: Vector3 = global_position + _forward() * speed * delta
	next.y = _surface_y(next)
	global_position = next


## Back on built ground: onto whatever stands under it (a bed's top, say).
func _seat_on_ground() -> void:
	var hit: Dictionary = _ray(
		global_position + Vector3.UP * 60.0, global_position + Vector3.DOWN * 60.0
	)
	if not hit.is_empty():
		global_position = hit.position + Vector3.UP * 0.1
	velocity = Vector3.ZERO


# --- Probes ----------------------------------------------------------------------------------


## The ground's height under a point: the built ground (or structure) highest under reach
## above it, else the terrain's own heights, else the point's own.
func _ground_y(point: Vector3, reach: float = 30.0) -> float:
	if is_inside_tree():
		var hit: Dictionary = _ray(point + Vector3.UP * reach, point + Vector3.DOWN * reach * 3.0)
		if not hit.is_empty():
			return (hit.position as Vector3).y
	return _surface_y(point)


## The terrain's own surface height at a point (its height function), or the point's own.
func _surface_y(point: Vector3) -> float:
	if terrain != null and terrain.has_method("get_surface_height_at"):
		return float(terrain.call("get_surface_height_at", point))
	return point.y


## Nothing of the ground or the structures between two points.
func _clear_between(from: Vector3, to: Vector3) -> bool:
	return _ray(from, to).is_empty()


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	if not is_inside_tree():
		return {}
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = MapInfo.TERRAIN_LAYER | MapInfo.STRUCTURE_LAYER
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
