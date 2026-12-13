class_name GroundPlayer
extends FighterBody
## Shared third-person bug controller for flat worlds (open, boxed-in and terrarium terrain).
## View-relative movement. Walking is always upright (steep slopes act as walls); holding forward
## into a steep wall for a moment (or pressing Climb) grabs it: the body's up becomes the surface
## normal and gravity sticks it on, ledges wrap, and cresting onto flat ground pulls up and walks
## on. Jump (or Climb) lets go. Flying classes (see CharacterSkin) take off with Jump in mid-air.
## Every intent comes from the FighterController (keyboard, bot or network); subclasses supply the
## terrain lookup and spawn point.

const _INPUT_DEADZONE: float = 0.01
const _SPAWN_ATTEMPTS: int = 12
## Metres round a spawn spot whose ground must stand before the body is let go.
const GROUND_WAIT_RADIUS: float = 6.0
const _SPAWN_RAY_HEIGHT: float = 80.0
## Metres over a body released from its hold that the probe seating it starts from: just
## over its head, since the first ground under the sky over a body in a cave is the roof.
const _SETTLE_REACH_UP: float = 4.0
## Height of the collision capsule's center above the feet.
const _BODY_CENTER_HEIGHT: float = 0.6
## Pushing but going nowhere for this long means wedged; the bug gets shoved free.
const _STUCK_SECONDS: float = 0.75

## Debug flight (F4, see TerrainHud): any bug flies the way a winged one does, at once and much
## faster, and stays up when it touches the ground until it is switched off.
const DEBUG_FLY_SPEED: float = 35.0
const DEBUG_FLY_RUN_SPEED: float = 140.0
const DEBUG_FLY_VERTICAL_SPEED: float = 25.0
const DEBUG_FLY_RUN_VERTICAL_SPEED: float = 90.0

@export var terrain: Node3D
@export var speed: float = 5.0
@export var run_speed: float = 8.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.0025
@export var spawn_clearance: float = 1.2

@export_group("Climbing")
## Surfaces at least this steep (degrees from straight up) can be climbed.
@export_range(10.0, 90.0, 1.0) var climb_min_angle_degrees: float = 40.0
## Climbing ends (the bug pulls up and walks) on ground within this angle of flat.
@export_range(0.0, 45.0, 1.0) var upright_ground_angle_degrees: float = 25.0
## How quickly the body turns to match a new surface.
@export var surface_align_speed: float = 9.0
## How far in front of the bug the Climb key (optional shortcut) looks for a surface to grab.
@export var climb_reach: float = 1.2
## Seconds of holding forward against a steep wall before the bug starts climbing it.
@export var climb_push_seconds: float = 0.3
@export var climb_speed: float = 3.5
## Climbing speed while holding Run.
@export var climb_run_speed: float = 5.0
## Gravity multiplier pulling the bug into the surface it is climbing.
@export var climb_stick_strength: float = 2.0
## Seconds a climber may lose contact (e.g. cresting a ledge) before it falls off.
@export var climb_grace_seconds: float = 0.25
## How quickly the surface up eases toward the ground under the bug (higher = snappier).
@export var surface_follow_speed: float = 8.0
## Spread of the rays that average the ground normal.
@export var surface_sample_radius: float = 0.3

@export_group("Swimming")
## The bug swims once its feet are this deep in the terrain's water (or sewage, or hot water),
## and floats with them this deep; it wades, slowed, from the shallower depth.
@export var swim_depth: float = 0.55
@export var float_depth: float = 0.7
@export var wade_depth: float = 0.15
## Shares of its walking speed in the water, and how fast it swims up (Jump) or dives (Descend).
@export_range(0.1, 1.0, 0.05) var swim_speed_share: float = 0.55
@export_range(0.1, 1.0, 0.05) var wade_speed_share: float = 0.75
@export var swim_vertical_speed: float = 2.5
## How quickly the water takes the bug's speed toward what it is swimming at.
@export var swim_drag: float = 4.0

@export_group("Flight")
## Set by the class stats (CharacterSkin.apply_class_stats) for flying bugs.
@export var can_fly: bool = false
@export var fly_speed: float = 7.0
@export var fly_run_speed: float = 11.0
@export var fly_vertical_speed: float = 5.0

## Cordyceps Royale: an infected bug reels. 0 = steady, 1 = staggering drunkenly off course.
var control_wobble: float = 0.0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _visual_rest_basis: Basis = Basis.IDENTITY
## Up of the surface the bug is attached to (world up on normal ground).
var _surface_up: Vector3 = Vector3.UP
var _climbing: bool = false
var _detached_time: float = 0.0
var _last_move_direction: Vector3 = Vector3.ZERO
var _flying: bool = false
var _debug_fly: bool = false
## A throw waiting for this step (INF for none), and whether the body is still in the air from
## one: until it lands its legs steer nothing.
var _launch: Vector3 = Vector3.INF
var _tossed: bool = false
## How deep the feet are in the terrain's liquid this frame (below 0 out of it).
var _water_depth: float = -INF
var _wall_push_time: float = 0.0
var _stuck_time: float = 0.0
var _last_position: Vector3 = Vector3.INF
## Put down where the map's build has not reached yet: still, no physics, until it has.
var _held_for_ground: bool = false
var _ground_hold: int = 0

@onready var _orbit_camera: OrbitCamera = get_node_or_null("OrbitCamera") as OrbitCamera


func is_climbing() -> bool:
	return _climbing


func is_flying() -> bool:
	return _flying


func is_debug_flying() -> bool:
	return _debug_fly


## Debug flight on or off: on takes off at once; off lets the bug fall.
func set_debug_fly(enabled: bool) -> void:
	_debug_fly = enabled
	if enabled:
		_start_flight()
	else:
		_flying = false


func get_surface_up() -> Vector3:
	return _surface_up


func launch(launch_velocity: Vector3) -> void:
	_launch = launch_velocity


func _ready() -> void:
	super()
	_visual_rest_basis = _visual_root.transform.basis
	_cache_terrain_refs()
	if auto_spawn:
		call_deferred("_spawn_on_terrain")


func _unhandled_input(event: InputEvent) -> void:
	_handle_ui_input(event)


func _physics_process(delta: float) -> void:
	if replica or terrain == null or not _spawned or not _in_play or _held_for_ground:
		return
	delta = begin_physics_frame(delta)
	if delta < 0.0:
		return
	sample_input(delta)
	if _terrain_focus or is_ui_blocking():
		_apply_idle_physics(delta)
		if _terrain_focus:
			_align_visual_to_facing(delta, _get_flat_forward())
		_finish_physics_step(delta)
		_update_animation(Vector3.ZERO)
		return

	var movement_direction: Vector3 = _get_movement_direction()
	if _debug_fly and not _flying:
		# Back up after a respawn or "Stuck?".
		_start_flight()
	if _intent.climb_pressed and not _debug_fly:
		_toggle_climb()
		if _climbing:
			# Grabbing a wall mid-flight ends the flight.
			_flying = false
	_water_depth = _measure_water_depth()
	if _flying:
		_apply_flight(delta, movement_direction)
	elif _water_depth > swim_depth:
		_apply_swim(delta, movement_direction)
	else:
		_update_surface(delta, movement_direction)
		_apply_movement(delta, movement_direction)
		if _launch != Vector3.INF:
			# Thrown: off any wall, and in the air with the throw's speed.
			if _climbing:
				_detach()
			velocity = _launch
			_tossed = true
	_launch = Vector3.INF

	if movement_direction.length_squared() > _MIN_DIR_LEN_SQ:
		_last_move_direction = movement_direction
	if _is_aiming_or_firing():
		# Shooter stance: the body squares up to the view so the gun points where the crosshair
		# does, whichever way the legs are going.
		_align_visual_to_facing(delta, get_view_flat_forward())
	elif movement_direction.length_squared() > _MIN_DIR_LEN_SQ:
		_align_visual_to_facing(delta, movement_direction)
	_finish_physics_step(delta)
	_watch_for_stuck(delta, movement_direction)
	_update_animation(movement_direction)


func _is_aiming_or_firing() -> bool:
	if _intent.aiming:
		return true
	return _shooter != null and _shooter.has_method("is_firing") and _shooter.call("is_firing")


## Turns the body toward the current surface up, then moves.
func _finish_physics_step(delta: float) -> void:
	up_direction = _surface_up
	_align_body_to_surface(delta)
	slide_step()


# --- Surface tracking (climbing) -------------------------------------------------------------


func _update_surface(delta: float, movement_direction: Vector3) -> void:
	if not _climbing:
		# Walking is always upright; steep slopes act as walls. Holding forward into one for a
		# moment (no key needed) starts climbing it.
		_surface_up = Vector3.UP
		var pushed_wall: Vector3 = _find_wall_pushed_forward(movement_direction)
		if pushed_wall == Vector3.ZERO:
			_wall_push_time = 0.0
			return
		_wall_push_time += delta
		if _wall_push_time >= climb_push_seconds:
			_start_climb(pushed_wall)
		return

	var target_up: Vector3 = _surface_up
	if is_on_floor():
		_detached_time = 0.0
		var ground_normal: Vector3 = _sample_surface_normal(get_floor_normal())
		if _angle_degrees(ground_normal, Vector3.UP) <= upright_ground_angle_degrees:
			# Reached walkable ground (e.g. crested the top of a wall): pull up and walk on.
			# The climb's upward momentum ends at the edge; it must not become a hop.
			_detach()
			velocity.y = minf(velocity.y, 0.0)
			target_up = Vector3.UP
		else:
			target_up = ground_normal
			# Pushing into a connecting surface (inside corner, overhang) transfers onto it.
			var wall_normal: Vector3 = _find_wall_to_climb(movement_direction)
			if wall_normal != Vector3.ZERO:
				target_up = wall_normal
	else:
		# Lost contact while climbing: follow a curving surface or wrap over a ledge.
		var surface_hit: Dictionary = _probe_surface(movement_direction)
		if not surface_hit.is_empty():
			_detached_time = 0.0
			target_up = surface_hit.normal
		else:
			_detached_time += delta
			if _detached_time > climb_grace_seconds:
				_detach()
	# Ease toward the target so bumpy surfaces don't jerk the body (and camera) around.
	_surface_up = _ease_direction(_surface_up, target_up, surface_follow_speed * delta)


## Climb key: grab a steep surface within reach (works mid-jump too), or let go if climbing.
func _toggle_climb() -> void:
	if _climbing:
		_detach()
		return
	var center: Vector3 = global_position + _surface_up * _BODY_CENTER_HEIGHT
	var directions: Array[Vector3] = [_get_flat_forward(), get_view_flat_forward()]
	if _last_move_direction.length_squared() > _MIN_DIR_LEN_SQ:
		directions.push_front(_last_move_direction.normalized())
	for direction: Vector3 in directions:
		for height: float in [0.0, 0.4, -0.3]:
			var from: Vector3 = center + _surface_up * height
			var hit: Dictionary = _cast(from, from + direction * climb_reach)
			if hit.is_empty() or _angle_degrees(hit.normal, Vector3.UP) < climb_min_angle_degrees:
				continue
			_start_climb(hit.normal)
			return


func _start_climb(surface_normal: Vector3) -> void:
	_climbing = true
	_detached_time = 0.0
	_wall_push_time = 0.0
	# Snap the movement frame to the wall now; the body and camera turn to it smoothly.
	_surface_up = surface_normal
	velocity = -surface_normal * 2.0


## Normal of a steep wall the bug is holding forward into (Vector3.ZERO if none).
func _find_wall_pushed_forward(movement_direction: Vector3) -> Vector3:
	if _intent.move.y < 0.5:
		return Vector3.ZERO
	for collision_index: int in get_slide_collision_count():
		var collision: KinematicCollision3D = get_slide_collision(collision_index)
		# Pushing into another bug is a fight or a crowd, not a wall to climb over it.
		if collision.get_collider() is FighterBody:
			continue
		var normal: Vector3 = collision.get_normal()
		if _angle_degrees(normal, Vector3.UP) < climb_min_angle_degrees:
			continue
		# Bumping a head into something overhead (a mushroom cap, a joist) is not a wish to
		# climb along its underside; ceilings take the climb key.
		if normal.y < -0.25:
			continue
		if movement_direction.dot(-normal) < 0.5:
			continue
		return normal
	return Vector3.ZERO


## Averages the ground normal under five points around the body, so small bumps on rough terrain
## don't each swing the body's up.
func _sample_surface_normal(contact_normal: Vector3) -> Vector3:
	var up: Vector3 = _surface_up
	var tangent: Vector3 = up.cross(Vector3.RIGHT)
	if tangent.length_squared() < 0.01:
		tangent = up.cross(Vector3.FORWARD)
	tangent = tangent.normalized()
	var bitangent: Vector3 = up.cross(tangent).normalized()
	var center: Vector3 = global_position + up * _BODY_CENTER_HEIGHT
	var normal_sum: Vector3 = contact_normal
	for offset: Vector3 in [Vector3.ZERO, tangent, -tangent, bitangent, -bitangent]:
		var from: Vector3 = center + offset * surface_sample_radius
		var hit: Dictionary = _cast(from, from - up * (_BODY_CENTER_HEIGHT + 0.6))
		if not hit.is_empty():
			normal_sum += hit.normal
	return (
		normal_sum.normalized() if normal_sum.length_squared() > _MIN_DIR_LEN_SQ else contact_normal
	)


## Normal of a steep surface the bug is pushing into (Vector3.ZERO if none).
func _find_wall_to_climb(movement_direction: Vector3) -> Vector3:
	if movement_direction.length_squared() < _MIN_DIR_LEN_SQ:
		return Vector3.ZERO
	for collision_index: int in get_slide_collision_count():
		var collision: KinematicCollision3D = get_slide_collision(collision_index)
		if collision.get_collider() is FighterBody:
			continue
		var normal: Vector3 = collision.get_normal()
		if _angle_degrees(normal, _surface_up) < climb_min_angle_degrees:
			continue
		if movement_direction.dot(-normal) < 0.3:
			continue
		return normal
	return Vector3.ZERO


func _probe_surface(movement_direction: Vector3) -> Dictionary:
	var center: Vector3 = global_position + _surface_up * _BODY_CENTER_HEIGHT
	# Straight "down" relative to the surface (follows gentle curves).
	var hit: Dictionary = _cast(center, center - _surface_up * (_BODY_CENTER_HEIGHT + 0.5))
	if not hit.is_empty():
		return hit
	# Ledge wrap: from just past the old surface plane, look back the way we came.
	var travel: Vector3 = (
		movement_direction
		if movement_direction.length_squared() > _MIN_DIR_LEN_SQ
		else _last_move_direction
	)
	if travel.length_squared() < _MIN_DIR_LEN_SQ:
		return {}
	var past_edge: Vector3 = center - _surface_up * (_BODY_CENTER_HEIGHT + 0.25)
	return _cast(past_edge, past_edge - travel.normalized() * 1.2)


## A ray against the world, not other bugs: no bug is ground to stand on or a wall to climb.
func _cast(from: Vector3, to: Vector3) -> Dictionary:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, to, ~MapInfo.FIGHTER_LAYER
	)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	return get_world_3d().direct_space_state.intersect_ray(query)


## A bug wedged between colliders (an inside corner, under a cap, between a log and the dirt)
## pushes but goes nowhere. After a moment it lets go of any climb and gets a nudge out along
## whatever it is pressed against, plus a small hop, so no pinch holds it for good.
func _watch_for_stuck(delta: float, movement_direction: Vector3) -> void:
	var moved: float = (
		global_position.distance_to(_last_position) if _last_position != Vector3.INF else INF
	)
	_last_position = global_position
	# Only the world pinches. A bug held up by another bug (a fight, a crowd) is not stuck: a
	# hop out of that would land it on the other's back.
	var against_fighter: bool = false
	var push: Vector3 = Vector3.ZERO
	for collision_index: int in get_slide_collision_count():
		var collision: KinematicCollision3D = get_slide_collision(collision_index)
		against_fighter = against_fighter or collision.get_collider() is FighterBody
		push += collision.get_normal()
	var pushing: bool = movement_direction.length_squared() > _MIN_DIR_LEN_SQ and not _flying
	if not pushing or moved > 0.3 * delta or get_slide_collision_count() == 0 or against_fighter:
		_stuck_time = 0.0
		return
	_stuck_time += delta
	if _stuck_time < _STUCK_SECONDS:
		return
	_stuck_time = 0.0
	push = push.normalized() if push.length_squared() > _MIN_DIR_LEN_SQ else Vector3.UP
	if _climbing:
		_detach()
	_wall_push_time = 0.0
	global_position += push * 0.05
	velocity = push * 2.5 + Vector3.UP * 2.0


func _detach() -> void:
	_climbing = false
	_detached_time = 0.0
	# Back to the world frame at once. Movement, gravity and jumps are all measured against the
	# surface up, so easing it toward world up would let a bug that just let go (or jumped) keep
	# moving along the old wall plane and sail into the air. The body still turns upright
	# smoothly in _align_body_to_surface.
	_surface_up = Vector3.UP


func _align_body_to_surface(delta: float) -> void:
	var current_up: Vector3 = global_basis.y.normalized()
	if current_up.is_equal_approx(_surface_up):
		return
	# Shortest rotation from the body's up to the surface up keeps the facing (and camera) stable.
	var full_turn: Quaternion = Quaternion(current_up, _surface_up.normalized())
	var step: Quaternion = Quaternion.IDENTITY.slerp(
		full_turn, minf(1.0, surface_align_speed * delta)
	)
	global_basis = (Basis(step) * global_basis).orthonormalized()


## Rotates unit vector `from` toward `to` by a fraction of the way (weight clamped to 0..1).
## Avoids Vector3.slerp on (nearly) equal or opposite vectors, where its rotation axis degenerates.
static func _ease_direction(from: Vector3, to: Vector3, weight: float) -> Vector3:
	var t: float = clampf(weight, 0.0, 1.0)
	var alignment: float = from.dot(to)
	if alignment > 0.99999 or t >= 1.0:
		return to.normalized()
	if alignment < -0.999:
		return from.lerp(to, t).normalized() if not from.lerp(to, t).is_zero_approx() else from
	return from.slerp(to, t).normalized()


static func _angle_degrees(a: Vector3, b: Vector3) -> float:
	return rad_to_deg(a.angle_to(b))


# --- Movement ---------------------------------------------------------------------------------


func _apply_movement(delta: float, movement_direction: Vector3) -> void:
	var running: bool = _intent.run
	var move_speed: float = run_speed if running else speed
	if _climbing:
		move_speed = climb_run_speed if running else climb_speed
	elif _water_depth > wade_depth:
		move_speed *= wade_speed_share
	var up: Vector3 = _surface_up
	var vertical_speed: float = velocity.dot(up)
	var planar: Vector3 = Vector3.ZERO
	# The input direction was read against the surface up from the start of the frame; keep it
	# in the current surface plane so a wall that was just let go of cannot steer upward.
	var along_surface: Vector3 = movement_direction.slide(up)
	if _tossed:
		# Thrown and still in the air: it goes where it was thrown. Landing ends it.
		if is_on_floor() and vertical_speed <= 0.0:
			_tossed = false
		else:
			along_surface = Vector3.ZERO
	if along_surface.length_squared() > _MIN_DIR_LEN_SQ:
		planar = along_surface.normalized() * move_speed
	elif not is_on_floor():
		planar = velocity - up * vertical_speed
	if is_on_floor() and vertical_speed < 0.0:
		vertical_speed = 0.0
	if _climbing and vertical_speed > 0.0:
		# A climber never leaves its surface on its own (cresting a slope would otherwise launch
		# it like a ramp); only a jump detaches it.
		vertical_speed = 0.0
	if _climbing and not is_on_floor():
		# Briefly lost contact (bump, ledge): pull firmly back onto the surface.
		vertical_speed = minf(vertical_speed, -3.0)

	velocity = planar + up * vertical_speed
	if not is_on_floor():
		if _climbing:
			velocity -= up * _gravity * climb_stick_strength * delta
		else:
			velocity += Vector3.DOWN * _gravity * delta

	if _intent.jump_pressed and not _skin.is_waving():
		if is_on_floor():
			velocity += up * jump_velocity
			if _climbing:
				_detach()
		elif can_fly:
			_start_flight()
	floor_snap_length = 0.45 if _climbing else 0.1


func _apply_idle_physics(delta: float) -> void:
	if _flying:
		velocity = Vector3.ZERO
		return
	if is_on_floor():
		velocity = Vector3.ZERO
	elif _climbing:
		velocity -= _surface_up * _gravity * climb_stick_strength * delta
	else:
		velocity += Vector3.DOWN * _gravity * delta


# --- Swimming ---------------------------------------------------------------------------------


## How far under the terrain's liquid the feet are (-INF out of it). Asked half a metre up, so the
## cell asked is the water over the bed, not the bed.
func _measure_water_depth() -> float:
	var world: ChunkedTerrainWorld = terrain as ChunkedTerrainWorld
	if world == null:
		return -INF
	return world.liquid_depth_at(global_position + Vector3.UP * 0.5) + 0.5


## Floats with the feet `float_depth` under the surface, swims along it slowed, up with Jump (and
## out over the edge with a jump at the surface) and down with Descend.
func _apply_swim(delta: float, movement_direction: Vector3) -> void:
	if _climbing:
		_detach()
	_surface_up = Vector3.UP
	var move_speed: float = (run_speed if _intent.run else speed) * swim_speed_share
	var planar: Vector3 = movement_direction.slide(Vector3.UP)
	if planar.length_squared() > _MIN_DIR_LEN_SQ:
		planar = planar.normalized() * move_speed
	else:
		planar = Vector3.ZERO
	var rise: float = clampf(
		(_water_depth - float_depth) * 3.0, -swim_vertical_speed, swim_vertical_speed
	)
	if _intent.jump_held:
		rise = swim_vertical_speed
	if _intent.descend_held:
		rise = -swim_vertical_speed
	var weight: float = 1.0 - exp(-swim_drag * delta)
	velocity.x = lerpf(velocity.x, planar.x, weight)
	velocity.z = lerpf(velocity.z, planar.z, weight)
	velocity.y = lerpf(velocity.y, rise, weight)
	if _intent.jump_pressed and _water_depth < float_depth + 0.25:
		velocity.y = jump_velocity
	floor_snap_length = 0.0


## True while the bug is swimming in the terrain's liquid.
func is_swimming() -> bool:
	return not _flying and _water_depth > swim_depth


# --- Flight -----------------------------------------------------------------------------------


func _start_flight() -> void:
	_flying = true
	_climbing = false
	_surface_up = Vector3.UP
	velocity.y = maxf(velocity.y, 0.0)


func _apply_flight(_delta: float, movement_direction: Vector3) -> void:
	_surface_up = Vector3.UP
	var horizontal_speed: float = fly_run_speed if _intent.run else fly_speed
	var vertical_speed: float = fly_vertical_speed
	if _debug_fly:
		horizontal_speed = DEBUG_FLY_RUN_SPEED if _intent.run else DEBUG_FLY_SPEED
		vertical_speed = DEBUG_FLY_RUN_VERTICAL_SPEED if _intent.run else DEBUG_FLY_VERTICAL_SPEED
	var vertical: float = 0.0
	if _intent.jump_held:
		vertical += vertical_speed
	if _intent.descend_held:
		vertical -= vertical_speed
	velocity = movement_direction * horizontal_speed + Vector3.UP * vertical
	# Touching down without climbing lands the wasp (not in debug flight).
	if is_on_floor() and vertical <= 0.0 and not _debug_fly:
		_flying = false


# --- Directions -------------------------------------------------------------------------------


## Where the bug's model faces. VisualRoot carries a rest rotation (the skins face +Z, so the
## scenes turn the root 180 degrees); undo it first, or this returns the direction behind the bug
## and feeding it back into _align_visual_to_facing makes the model twitch every frame.
func _get_flat_forward() -> Vector3:
	var facing_basis: Basis = _visual_root.global_basis * _visual_rest_basis.inverse()
	var forward: Vector3 = (-facing_basis.z).slide(_surface_up)
	if forward.length_squared() < _MIN_DIR_LEN_SQ:
		forward = facing_basis.x.slide(_surface_up)
	if forward.length_squared() < _MIN_DIR_LEN_SQ:
		return Vector3.FORWARD
	return forward.normalized()


func _get_movement_direction() -> Vector3:
	var forward_backward_input: float = _intent.move.y
	var left_right_input: float = _intent.move.x
	if absf(forward_backward_input) < _INPUT_DEADZONE and absf(left_right_input) < _INPUT_DEADZONE:
		return Vector3.ZERO
	var forward: Vector3 = get_view_flat_forward()
	var right: Vector3 = get_view_flat_right()
	if forward.length_squared() < _MIN_DIR_LEN_SQ and right.length_squared() < _MIN_DIR_LEN_SQ:
		return Vector3.ZERO
	var direction: Vector3 = forward * forward_backward_input + right * left_right_input
	if direction.length_squared() < _MIN_DIR_LEN_SQ:
		return Vector3.ZERO
	if control_wobble > 0.0:
		# The fungus has the legs: the heading sways with two overlapping rhythms.
		var seconds: float = Time.get_ticks_msec() * 0.001
		var reel: float = (
			(sin(seconds * 2.9) * 0.7 + sin(seconds * 7.3) * 0.3) * control_wobble * 1.1
		)
		direction = direction.rotated(_surface_up.normalized(), reel)
	return direction.normalized()


## Turns the visual model (not the body) to face a direction lying in the surface plane.
func _align_visual_to_facing(delta: float, facing_direction: Vector3) -> void:
	if facing_direction.length_squared() < _MIN_DIR_LEN_SQ:
		return
	var local_facing: Vector3 = (global_basis.inverse() * facing_direction).slide(Vector3.UP)
	if local_facing.length_squared() < _MIN_DIR_LEN_SQ:
		return
	var target_basis: Basis = (
		Basis.looking_at(local_facing.normalized(), Vector3.UP).orthonormalized()
	)
	var alignment_blend: float = minf(1.0, 10.0 * delta)
	var current_rotation: Quaternion = _visual_root.basis.get_rotation_quaternion()
	var target_rotation: Quaternion = (target_basis * _visual_rest_basis).get_rotation_quaternion()
	if current_rotation.dot(target_rotation) < 0.0:
		target_rotation = -target_rotation
	_visual_root.basis = Basis(current_rotation.slerp(target_rotation, alignment_blend))


func _is_camera_orbiting() -> bool:
	return _intent.orbiting


# --- Terrain and spawning (subclasses override the terrain-specific parts) -------------------


func _cache_terrain_refs() -> void:
	pass


## Returns {"position": Vector3, "from_raycast_hit": bool}: a random spot on the ground,
## or the ground under a given column (at) when one is passed.
func _find_random_surface_spawn(_at: Vector3 = Vector3.INF) -> Dictionary:
	return {"position": Vector3(0.0, spawn_clearance, 0.0), "from_raycast_hit": false}


func _is_terrain_collider(collider: Variant) -> bool:
	if terrain == null or not (collider is Node):
		return false
	var node: Node = collider as Node
	if terrain == node or terrain.is_ancestor_of(node):
		return true
	# Built ground on the terrain layer (a raised bed's soil, a big mushroom's cap) counts too,
	# or a spawn over it would fall back to the dirt height and land inside it.
	return (
		node is CollisionObject3D
		and ((node as CollisionObject3D).collision_layer & MapInfo.TERRAIN_LAYER) != 0
	)


## Random spawn on a surface node that provides get_world_extents() and get_surface_height_at():
## raycasts down at a random spot, falling back to the surface height function. The probe is
## laid about the surface's height there, not the node's: on a deep map the node's centre is
## hundreds of metres underground, and a probe about it finds nothing, so a body put inside
## a raised bed baked into the map stayed in it and fell through.
func _raycast_spawn_over(surface: Node3D, at: Vector3 = Vector3.INF) -> Dictionary:
	var spawn_data: Dictionary = {
		"position": Vector3(0.0, spawn_clearance, 0.0), "from_raycast_hit": false
	}
	if surface == null:
		return spawn_data
	var column: Vector3 = Vector3(at.x, 0.0, at.z)
	if at == Vector3.INF:
		var world_extents: Vector3 = surface.get_world_extents()
		var random_offset: Vector3 = Vector3(
			randf_range(-world_extents.x * 0.4, world_extents.x * 0.4),
			0.0,
			randf_range(-world_extents.z * 0.4, world_extents.z * 0.4)
		)
		column = surface.global_position + random_offset
	column.y = surface.get_surface_height_at(column)
	var raycast_hit: Dictionary = _cast(
		column + Vector3.UP * _SPAWN_RAY_HEIGHT, column - Vector3.UP * _SPAWN_RAY_HEIGHT
	)
	if raycast_hit.is_empty() or not _is_terrain_collider(raycast_hit.get("collider")):
		spawn_data.position = Vector3(column.x, column.y + spawn_clearance, column.z)
		return spawn_data
	spawn_data.position = raycast_hit.position + Vector3.UP * spawn_clearance
	spawn_data.from_raycast_hit = true
	return spawn_data


func respawn_random() -> void:
	_cache_terrain_refs()
	_apply_spawn(_find_random_surface_spawn(), is_local)


func _place_at(position_on_map: Vector3) -> void:
	_cache_terrain_refs()
	_apply_spawn({"position": position_on_map, "from_raycast_hit": true}, is_local)


## "Stuck?" from the pause menu: drops the bug at a clear spot nearby, upright and still, with
## any climb or flight forgotten. Health, items and the match carry on as they were.
func unstick(spot: Vector3) -> void:
	_climbing = false
	_flying = false
	_surface_up = Vector3.UP
	_detached_time = 0.0
	_wall_push_time = 0.0
	_stuck_time = 0.0
	_last_position = Vector3.INF
	global_position = spot
	global_basis = Basis.IDENTITY
	velocity = Vector3.ZERO


func _spawn_on_terrain() -> void:
	_cache_terrain_refs()
	if terrain == null:
		push_warning("[%s] No terrain assigned." % get_class())
		return

	var spawn_data: Dictionary = _find_random_surface_spawn()
	if terrain.has_method("is_building") and terrain.call("is_building"):
		# The map is still building: the spot comes from the ground's own heights, the
		# build is pointed at it, and the ground there is waited for before the raycasts
		# refine the landing.
		var spot: Vector3 = spawn_data["position"]
		terrain.call("focus_build_at", spot, GROUND_WAIT_RADIUS)
		while (
			is_inside_tree()
			and not terrain.call("is_ground_ready_around", spot, GROUND_WAIT_RADIUS)
		):
			await get_tree().physics_frame
		for _attempt: int in _SPAWN_ATTEMPTS:
			await get_tree().physics_frame
			spawn_data = _find_random_surface_spawn(spot)
			if spawn_data.get("from_raycast_hit", false):
				break
	else:
		for _attempt: int in _SPAWN_ATTEMPTS:
			await get_tree().physics_frame
			spawn_data = _find_random_surface_spawn()
			if spawn_data.get("from_raycast_hit", false):
				break

	_apply_spawn(spawn_data)


## primary_focus: this is the local player's placement by the mode, the spot the map's
## build is ordered round and play waits for (not the body's own first spawn, which the
## mode moves).
func _apply_spawn(spawn_data: Dictionary, primary_focus: bool = false) -> void:
	global_position = spawn_data.get("position", Vector3.ZERO)
	global_rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	_surface_up = Vector3.UP
	up_direction = Vector3.UP
	_climbing = false
	_flying = false
	_tossed = false
	_launch = Vector3.INF
	_terrain_focus = false
	_anim_state = ""
	_last_position = Vector3.INF
	if _orbit_camera != null:
		_orbit_camera.rotation = Vector3(_orbit_camera.rotation.x, 0.0, _orbit_camera.rotation.z)
	_skin.set_state("idle")
	_spawned = true
	_hold_for_ground(global_position, primary_focus)


## A body put down while the map builds (placed from the terrain's height function, since
## no chunk may stand there yet, or at a saved spot) stands still, no physics, until the
## ground round it stands, then seats itself on that ground; walking on toward ground not
## built yet holds it again (hold_for_ground). The spot is a focus of the build: the local
## player's is the primary one, which the build is ordered round and play waits for.
func _hold_for_ground(spot: Vector3, primary_focus: bool = false) -> void:
	_ground_hold += 1
	_held_for_ground = false
	if terrain == null or not terrain.has_method("is_ground_ready_around"):
		return
	if terrain.has_method("is_building") and terrain.call("is_building"):
		terrain.call("focus_build_at", spot, GROUND_WAIT_RADIUS, primary_focus)
	elif _ground_stands(spot):
		# Built, and (on a map that streams its underground) the chunks there stand.
		return
	var hold: int = _ground_hold
	_held_for_ground = true
	while is_inside_tree() and not _ground_stands(spot):
		await get_tree().physics_frame
		if hold != _ground_hold:
			return
	_held_for_ground = false
	_settle_on_ground()


## Stops the body where it is, its velocity kept, until the ground round it is built
## (ChunkedTerrainWorld.ground_missing_under: it walked toward ground the map's build has
## not laid yet, or fell into reach of underground chunks no body had near it), then lets it
## go on as it was. A respawn or a placement meanwhile takes over.
func hold_for_ground() -> void:
	if _held_for_ground or terrain == null:
		return
	if not terrain.has_method("ground_missing_under"):
		return
	_ground_hold += 1
	var hold: int = _ground_hold
	_held_for_ground = true
	while is_inside_tree() and terrain.call("ground_missing_under", self):
		await get_tree().physics_frame
		if hold != _ground_hold:
			return
	_held_for_ground = false


## Whether a held body may move: the ground round the spot stands chunk by chunk (for a
## spot underground, the chunks it stands in as well as the surface band over them).
func _ground_stands(spot: Vector3) -> bool:
	return terrain.call("is_ground_ready_around", spot, GROUND_WAIT_RADIUS)


## Seats a body released from its hold on the ground that now stands under it, which can
## sit above or below the height it was put down at. The probe starts just over the body,
## not up in the sky, since over a body in a cave the first ground under the sky is the
## roof. A body with no ground under it at all is inside the ground (a raised bed baked
## into the map, which the height it was put down from knows nothing of), and the first
## ground under the sky is the place for it, as it was before.
func _settle_on_ground() -> void:
	var hit: Dictionary = _cast(
		global_position + Vector3.UP * _SETTLE_REACH_UP,
		global_position - Vector3.UP * _SPAWN_RAY_HEIGHT
	)
	var seat: Vector3 = Vector3.INF
	if not hit.is_empty() and _is_terrain_collider(hit.get("collider")):
		seat = (hit["position"] as Vector3) + Vector3.UP * spawn_clearance
	else:
		var spawn_data: Dictionary = _find_random_surface_spawn(global_position)
		if spawn_data.get("from_raycast_hit", false):
			seat = spawn_data["position"]
	if seat == Vector3.INF:
		return
	global_position = seat
	velocity = Vector3.ZERO


# --- Animation --------------------------------------------------------------------------------


func _update_animation(movement_direction: Vector3) -> void:
	var skin: CharacterSkin = _skin
	if skin.is_waving():
		return

	if _flying:
		_set_anim_state(skin, "fly")
	elif not is_on_floor():
		_set_anim_state(skin, "jump" if velocity.dot(_surface_up) > 0.05 else "fall")
	elif movement_direction.length_squared() > _MIN_DIR_LEN_SQ:
		_set_anim_state(skin, "run" if _intent.run else "walk")
	else:
		_set_anim_state(skin, "idle")
