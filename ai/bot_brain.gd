class_name BotBrain
extends FighterController
## AI pilot for a FighterBody: the bot stands in for another player on the same body a human
## would use, so it walks, climbs, animates and shoots exactly as a player does. It hunts the
## nearest enemy, keeps to its weapon's preferred range, strafes, and fires with its own cadence
## and spread. Modes can make it follow a squad leader or hold an objective. A bug of the
## Bestiary also has what sets its kind apart (ability): a leap, a charge, a web, venom, a hide
## that mends, a cloud of dust, or mending its own side; and the winged ones fly (flies).
## Bot shots never dig terrain or spawn impact effects (dozens of bots would wreck the map and
## the frame rate); the body's weapon is set up that way by the spawner.

const _EYE_HEIGHT: float = 0.9
const _RETARGET_SECONDS: float = 0.4
const _REACTION_SECONDS: float = 0.55
## A husk's bite: melee, so no projectile, just a short reach.
const HUSK_WEAPON: Dictionary = {
	"damage": 9.0, "cooldown": 0.8, "range": 2.4, "spread_degrees": 0.0, "melee": true
}
## How far behind the leader a bot that keeps up (runs_to_keep_up) breaks into a run.
const KEEP_UP_DISTANCE: float = 10.0
## A contact this close to level with up, or closer, is a wall (not ground or a ceiling).
const WALL_UP_MAX: float = 0.7
## Auras (a butterfly's mending, a moth's dust) act in pulses this far apart.
const AURA_SECONDS: float = 0.5
## A bite lands this much harder for this long after a leap or during a charge.
const POUNCE_SECONDS: float = 1.5

## Group whose members this bot hunts: "fighter" (players and bots of other teams) or "bird".
var target_group: StringName = &"fighter"
## A second group hunted alongside the first (Hold Out squadmates fight hornets and husks).
var secondary_target_group: StringName = &""
## Where the mode wants the bot (the entrance, a crumb, the fort); INF for none. The bot heads there
## and holds within objective_radius, fighting whatever comes within objective_focus on the way.
var objective: Vector3 = Vector3.INF
var objective_radius: float = 2.5
var objective_focus: float = 14.0
## Optional squad leader to stay near when nothing is in range (Hold Out).
var leader: Node3D
## Runs when the leader gets far ahead (Burrow's workers), instead of trailing at a walk.
var runs_to_keep_up: bool = false
## Taken by the fungus: slow, unarmed, and bites anything clean.
var husk: bool = false
var detection_range: float = 70.0
var map: MapInfo
## Cadence, range and spread of the class's gun as a bot fires it (CharacterSkin.bot_weapon_for);
## the damage comes from the body's weapon like a player's shot. A melee weapon ("melee": true)
## bites instead, and its bite may carry venom ("venom_per_second", "venom_seconds") and throw
## what it hits ("knockback", metres a second).
var weapon: Dictionary = {}
## What sets this bug's kind apart (Bestiary); empty for a plain bot. Any of:
## "lunge_range", "lunge_min", "lunge_speed", "lunge_hop", "lunge_cooldown": leaps at a target
## in that band of distances; "charge_range", "charge_seconds", "charge_cooldown": breaks into a
## run at one; "pounce_scale": its bite after either lands this much harder;
## "web_range", "web_share", "web_seconds", "web_cooldown": slows a target it can see;
## "regen_per_second", "regen_delay": mends itself once left alone that long;
## "flee_seconds": scuttles off for that long when hurt;
## "mend_per_second", "mend_radius": mends its own side round it, and "escort": keeps by them
## instead of hunting; "dust_per_second", "dust_radius": hurts every enemy round it;
## "light_drawn": goes for whoever carries a lit torch first.
var ability: Dictionary = {}
## Flies to its goal (a body whose class can fly), keeping this high over the ground.
var flies: bool = false
var fly_height: float = 3.5

var _body: FighterBody
var _damageable: Damageable
var _target: Node3D
## Whether the current target was visible at the last check (hills hide it).
var _target_in_sight: bool = false
var _retarget_timer: float = 0.0
var _reaction_timer: float = 0.0
var _cooldown: float = 0.0
var _wander_point: Vector3 = Vector3.INF
var _wander_timer: float = 0.0
## A path through the map's ductwork, followed point by point whenever the bot and its goal are
## on different sides of the sheet metal (or the bot just feels like wandering the ducts).
var _route: PackedVector3Array = PackedVector3Array()
var _route_index: int = 0
var _route_destination: Vector3 = Vector3.INF
var _route_check_timer: float = 0.0
var _route_check_position: Vector3 = Vector3.ZERO
## After abandoning a stuck route, no duct wandering for a while.
var _duct_cooldown: float = 0.0
var _duct_network: DuctNetwork
var _duct_network_checked: bool = false
var _strafe_sign: float = 1.0
var _strafe_timer: float = 0.0
## Until the leap, charge or web is ready again.
var _ability_cooldown: float = 0.0
var _charge_left: float = 0.0
var _pounce_left: float = 0.0
## Scuttling away from where it was hurt, and until it may bolt again.
var _flee_left: float = 0.0
var _flee_cooldown: float = 0.0
var _flee_from: Vector3 = Vector3.ZERO
## Seconds since it was last hurt (a hide that mends waits for this).
var _calm_seconds: float = 0.0
var _aura_timer: float = 0.0
## The one of its own side an escort keeps by.
var _ward: Node3D


func _ready() -> void:
	_body = get_parent() as FighterBody
	_damageable = get_parent().get_node_or_null("Damageable") as Damageable
	_strafe_sign = 1.0 if randf() < 0.5 else -1.0
	# Spread the bots' target searches (and sight rays) over the frames, not all on one.
	_retarget_timer = randf() * _RETARGET_SECONDS
	_aura_timer = randf() * AURA_SECONDS
	if _damageable != null:
		_damageable.damaged.connect(_on_hurt)


## Stops the bot firing for a while (e.g. a royale's drop-in grace period).
func hold_fire(seconds: float) -> void:
	_cooldown = maxf(_cooldown, seconds)


## Forgets the last life's target and wander point.
func on_respawn() -> void:
	_target = null
	_ward = null
	_wander_point = Vector3.INF
	_charge_left = 0.0
	_pounce_left = 0.0
	_flee_left = 0.0
	_clear_route()


## The fungus takes the bot (the night enemy of Burrow and Hold Out): it rises again on the
## fungus team at a fraction of its speed, drops its gun for a bite, and senses the clean from
## far off. Works on a bot that just died as well as a live one.
func become_husk(fungus_team: int, speed_scale: float) -> void:
	# The shamble is taken on once: a husk sent out again is no slower than it was.
	if not husk:
		_body.scale_speed(speed_scale)
	husk = true
	ability = {}
	flies = false
	_damageable.team = fungus_team
	_body.set_in_play(true)
	_damageable.revive()
	weapon = HUSK_WEAPON
	_body.apply_hand_item(PlayerItems.Item.NONE)
	leader = null
	detection_range = maxf(detection_range, 60.0)
	_target = null
	_ward = null
	_wander_point = Vector3.INF
	_clear_route()
	# A moment of stillness as it gets back up.
	_cooldown = maxf(_cooldown, 1.5)
	_body.add_to_group("husk")


func sample(body: CharacterBody3D, delta: float) -> FighterInput:
	var input: FighterInput = FighterInput.new()
	input.tick = Engine.get_physics_frames()
	if not enabled or map == null or _body == null or not _body.is_in_play():
		return input
	var position_now: Vector3 = body.global_position
	var up: Vector3 = map.up_at(position_now)
	input.view_up = up

	_retarget_timer -= delta
	_reaction_timer -= delta
	_cooldown -= delta
	_strafe_timer -= delta
	_wander_timer -= delta
	_duct_cooldown -= delta
	_watch_route_progress(delta)
	_tick_ability(delta)
	if _retarget_timer <= 0.0:
		_retarget_timer = _RETARGET_SECONDS
		var previous: Node3D = _target
		_target = _find_target()
		if bool(ability.get("escort", false)):
			_ward = _find_ward()
		_target_in_sight = _target != null and _can_see(_target)
		if _target != previous:
			_reaction_timer = _REACTION_SECONDS
	if _target != null and not _is_valid_target(_target):
		_target = null

	var goal: Vector3 = _choose_goal(up)
	# Landed on another bug (a worker dropping off a ledge after its leader comes down on the
	# leader's back): off it first, whatever the goal was, or it rides there for good.
	var perch: Node3D = _standing_on(body, up)
	if perch != null:
		goal = _step_off_goal(perch, position_now, up)
	var to_goal: Vector3 = goal - position_now
	var planar: Vector3 = to_goal.slide(up)
	var move_direction: Vector3 = Vector3.ZERO
	# A flyer is over its goal, not at it: only the ground between them counts.
	if (planar.length() if flies else to_goal.length()) > 0.6:
		# Walk along the ground toward the goal (a goal straight overhead or underfoot projects
		# to nothing on the ground, so any direction does).
		if planar.length_squared() < 0.0001:
			planar = up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD)
		move_direction = planar.normalized()

	# Facing: the target when there is one, else the way the legs go. With a target the body
	# squares up to it (aiming) and the legs strafe relative to that view.
	var facing: Vector3 = move_direction
	if _target != null:
		facing = (_target.global_position - position_now).slide(up)
	if facing.length_squared() < 0.0001:
		facing = (-body.global_basis.z).slide(up)
	if facing.length_squared() < 0.0001:
		facing = up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD)
	facing = facing.normalized()
	input.view_forward = facing
	if move_direction != Vector3.ZERO:
		var right: Vector3 = facing.cross(up).normalized()
		input.move = Vector2(move_direction.dot(right), move_direction.dot(facing))
	input.aiming = _target != null
	input.run = (
		_charge_left > 0.0
		or _flee_left > 0.0
		or (
			runs_to_keep_up
			and leader != null
			and is_instance_valid(leader)
			and position_now.distance_to(leader.global_position) > KEEP_UP_DISTANCE
		)
	)
	# A wall in the way: hop. Only from the ground, so a flyer never takes off by accident, and
	# never over another bug, which would land it on that bug's back.
	input.jump_pressed = (
		move_direction != Vector3.ZERO and body.is_on_floor() and _is_on_world_wall(body)
	)
	_fly(input, body)

	_try_ability(body, up)
	_try_shoot(input, up)
	return input


## The fighter this body stands on, or null: the floor contact of the last slide, when the
## thing under it is another bug rather than the ground.
func _standing_on(body: CharacterBody3D, up: Vector3) -> Node3D:
	if not body.is_on_floor():
		return null
	for index: int in body.get_slide_collision_count():
		var collision: KinematicCollision3D = body.get_slide_collision(index)
		var collider: Node3D = collision.get_collider() as Node3D
		if (
			collider != null
			and collider != body
			and collider.is_in_group("fighter")
			and collision.get_normal().dot(up) > 0.5
		):
			return collider
	return null


## Two metres off the perch's back, straight away from its middle (sideways when dead centre).
func _step_off_goal(perch: Node3D, position_now: Vector3, up: Vector3) -> Vector3:
	var away: Vector3 = (position_now - perch.global_position).slide(up)
	if away.length_squared() < 0.01:
		away = up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD) * _strafe_sign
	return position_now + away.normalized() * 2.0


# --- Abilities --------------------------------------------------------------------------------


## The clocks of the ability, and what acts on its own: a hide that mends, and the auras.
func _tick_ability(delta: float) -> void:
	_ability_cooldown -= delta
	_charge_left -= delta
	_pounce_left -= delta
	_flee_left -= delta
	_flee_cooldown -= delta
	_calm_seconds += delta
	if ability.is_empty() or _damageable == null or not _damageable.is_alive():
		return
	var regen: float = float(ability.get("regen_per_second", 0.0))
	if (
		regen > 0.0
		and _damageable.health < _damageable.max_health
		and _calm_seconds >= float(ability.get("regen_delay", 2.0))
	):
		_damageable.heal(regen * delta)
	_aura_timer -= delta
	if _aura_timer > 0.0:
		return
	_aura_timer = AURA_SECONDS
	var mend: float = float(ability.get("mend_per_second", 0.0))
	var dust: float = float(ability.get("dust_per_second", 0.0))
	if mend <= 0.0 and dust <= 0.0:
		return
	var mend_radius: float = float(ability.get("mend_radius", 6.0))
	var dust_radius: float = float(ability.get("dust_radius", 3.5))
	for node: Node in get_tree().get_nodes_in_group(FighterRegistry.FIGHTER_GROUP):
		var other: FighterBody = node as FighterBody
		if other == null or other == _body or not other.is_in_play():
			continue
		var health: Damageable = other.get_node_or_null("Damageable") as Damageable
		if health == null or not health.is_alive():
			continue
		var distance: float = other.global_position.distance_to(_body.global_position)
		if _is_ally(health):
			if mend > 0.0 and distance <= mend_radius and health.health < health.max_health:
				health.heal(mend * AURA_SECONDS)
		elif dust > 0.0 and distance <= dust_radius:
			health.apply_damage(dust * AURA_SECONDS, _body)


func _is_ally(health: Damageable) -> bool:
	return _damageable.team != Damageable.NO_TEAM and health.team == _damageable.team


## What the bug does to a target it can see when the ability is ready: a web from range, a leap
## from the middle distance, or a charge.
func _try_ability(body: CharacterBody3D, up: Vector3) -> void:
	if ability.is_empty() or _target == null or not _target_in_sight:
		return
	if _ability_cooldown > 0.0 or _reaction_timer > 0.0 or _cooldown > 1.0:
		return
	var to_target: Vector3 = _target.global_position - _body.global_position
	var distance: float = to_target.length()
	var effects: StatusEffects = StatusEffects.on(_target)
	if ability.has("web_range") and effects != null and distance <= float(ability["web_range"]):
		if not effects.is_slowed():
			_ability_cooldown = float(ability.get("web_cooldown", 6.0)) * randf_range(0.9, 1.3)
			effects.slow(
				float(ability.get("web_share", 0.5)), float(ability.get("web_seconds", 3.0))
			)
			AbilityFx.strand(
				_body.get_parent(),
				_body.global_position + up * _EYE_HEIGHT,
				_aim_point(_target),
				Color(0.95, 0.95, 0.9, 0.9),
				0.4
			)
			return
	if (
		ability.has("lunge_range")
		and body.is_on_floor()
		and distance <= float(ability["lunge_range"])
		and distance >= float(ability.get("lunge_min", 3.5))
	):
		var flat: Vector3 = to_target.slide(up)
		if flat.length_squared() > 0.01:
			_ability_cooldown = float(ability.get("lunge_cooldown", 5.0)) * randf_range(0.9, 1.3)
			_pounce_left = POUNCE_SECONDS
			_body.launch(
				(
					flat.normalized() * float(ability.get("lunge_speed", 12.0))
					+ up * float(ability.get("lunge_hop", 4.0))
				)
			)
			return
	if ability.has("charge_range") and distance <= float(ability["charge_range"]):
		_ability_cooldown = float(ability.get("charge_cooldown", 7.0)) * randf_range(0.9, 1.3)
		_charge_left = float(ability.get("charge_seconds", 2.5))
		_pounce_left = _charge_left + 0.5


func _on_hurt(_amount: float, source: Node) -> void:
	_calm_seconds = 0.0
	var seconds: float = float(ability.get("flee_seconds", 0.0))
	if seconds <= 0.0 or _flee_cooldown > 0.0 or _body == null:
		return
	_flee_left = seconds
	_flee_cooldown = seconds + 3.0
	var from: Node3D = source as Node3D
	_flee_from = (
		from.global_position
		if from != null and is_instance_valid(from) and from.is_inside_tree()
		else _body.global_position - _body.global_basis.z
	)


## Whether the body is pressed against a wall of the world, not just against another bug.
static func _is_on_world_wall(body: CharacterBody3D) -> bool:
	if not body.is_on_wall():
		return false
	for collision_index: int in body.get_slide_collision_count():
		var collision: KinematicCollision3D = body.get_slide_collision(collision_index)
		var steep: bool = absf(collision.get_normal().dot(body.up_direction)) < WALL_UP_MAX
		if steep and not collision.get_collider() is FighterBody:
			return true
	return false


## Takes off and keeps fly_height over the ground: a hop, a second press of jump in the air
## (how a flying class takes off), then up or down toward the height, up over whatever stands
## in the way, and level across a hole too deep to see the bottom of.
func _fly(input: FighterInput, body: CharacterBody3D) -> void:
	var flyer: GroundPlayer = body as GroundPlayer
	if not flies or flyer == null or not flyer.can_fly:
		return
	if not flyer.is_flying():
		input.jump_pressed = true
		return
	input.jump_pressed = false
	if body.is_on_wall():
		# A bank or a trunk in the way: over it.
		input.jump_held = true
		return
	# No ground within reach is a hole (a sinkhole, a ravine): straight across, not down into it.
	var ground: Dictionary = map.ground_below(body.global_position, fly_height + 8.0)
	if ground.is_empty():
		return
	var height: float = body.global_position.y - float(ground.position.y)
	input.jump_held = height < fly_height - 0.4
	input.descend_held = height > fly_height + 0.6


## The one of its own side an escort keeps by: the nearest, the hurt ones first (a missing
## share of health counts as 20 m nearer). Other escorts do not count, or two would circle
## each other.
func _find_ward() -> Node3D:
	var best: Node3D = null
	var best_score: float = INF
	for node: Node in get_tree().get_nodes_in_group(FighterRegistry.FIGHTER_GROUP):
		var other: FighterBody = node as FighterBody
		if other == null or other == _body or not other.is_in_play():
			continue
		var health: Damageable = other.get_node_or_null("Damageable") as Damageable
		if health == null or not health.is_alive() or not _is_ally(health):
			continue
		var other_brain: BotBrain = other.controller as BotBrain
		if other_brain != null and bool(other_brain.ability.get("escort", false)):
			continue
		var score: float = (
			other.global_position.distance_to(_body.global_position)
			- (1.0 - health.health / maxf(health.max_health, 1.0)) * 20.0
		)
		if score < best_score:
			best_score = score
			best = other
	return best


## Whoever of the enemy carries a lit torch, nearest first (a moth's first choice), within one
## and a half times its usual range.
func _nearest_torch_bearer() -> Node3D:
	var best: Node3D = null
	var best_distance: float = detection_range * 1.5
	for node: Node in get_tree().get_nodes_in_group(FighterRegistry.FIGHTER_GROUP):
		var other: FighterBody = node as FighterBody
		if other == null or not _is_valid_target(other):
			continue
		var skin: CharacterSkin = other.get_skin()
		if skin == null or not skin.is_torch_equipped():
			continue
		var distance: float = other.global_position.distance_to(_body.global_position)
		if distance < best_distance:
			best_distance = distance
			best = other
	return best


# --- Targeting --------------------------------------------------------------------------------


## The nearest enemy in range, from the frame's shared registry (built once for every bot).
func _find_target() -> Node3D:
	if bool(ability.get("light_drawn", false)):
		var lit: Node3D = _nearest_torch_bearer()
		if lit != null:
			return lit
	var groups: Array[StringName] = [target_group]
	if secondary_target_group != &"":
		groups.append(secondary_target_group)
	return FighterRegistry.nearest_enemy(
		get_tree(), _body.global_position, _damageable.team, groups, detection_range, _body
	)


## The nearest member of a group within a distance (a pickup to walk over), or null.
func _nearest_in_group(group: StringName, max_distance: float) -> Node3D:
	var best: Node3D = null
	var best_distance: float = max_distance
	for node: Node in get_tree().get_nodes_in_group(group):
		var candidate: Node3D = node as Node3D
		if candidate == null or not candidate.is_inside_tree():
			continue
		var distance: float = _body.global_position.distance_to(candidate.global_position)
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best


func _is_valid_target(candidate: Node3D) -> bool:
	if candidate == _body or not is_instance_valid(candidate) or not candidate.is_inside_tree():
		return false
	if candidate is FighterBody and not (candidate as FighterBody).is_in_play():
		return false
	var health: Damageable = candidate.get_node_or_null("Damageable") as Damageable
	if health == null or not health.is_alive():
		return false
	return _damageable.team == Damageable.NO_TEAM or health.team != _damageable.team


# --- Movement ---------------------------------------------------------------------------------


func _choose_goal(up: Vector3) -> Vector3:
	var position_now: Vector3 = _body.global_position
	if _flee_left > 0.0:
		# Hurt: straight away from where it came from.
		var away: Vector3 = (position_now - _flee_from).slide(up)
		if away.length_squared() < 0.01:
			away = up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD) * _strafe_sign
		return position_now + away.normalized() * 8.0
	if _ward != null and is_instance_valid(_ward) and _ward.is_inside_tree():
		# An escort keeps over its own side whatever the enemy does.
		if (_ward.global_position - position_now).slide(up).length() > 2.5:
			return _ward.global_position
		return position_now
	if objective != Vector3.INF:
		var target_close: bool = (
			_target != null and position_now.distance_to(_target.global_position) < objective_focus
		)
		if not target_close:
			if position_now.distance_to(objective) > objective_radius:
				return _via_ducts(objective)
			return position_now
	if _target != null:
		var to_target: Vector3 = (_target.global_position - position_now).slide(up)
		var distance: float = to_target.length()
		var melee: bool = bool(weapon.get("melee", false))
		var preferred: float = (
			float(weapon.get("range", 2.0)) * 0.6
			if melee
			else clampf(float(weapon.get("range", 40.0)) * 0.45, 6.0, 25.0)
		)
		if distance > preferred * 1.3 or not _target_in_sight:
			return _via_ducts(_target.global_position)
		if melee:
			# Keep pressing in; a bite has no standoff range.
			return _target.global_position
		if distance < preferred * 0.6:
			return position_now - to_target
		if _strafe_timer <= 0.0:
			_strafe_timer = randf_range(1.2, 2.8)
			_strafe_sign = -_strafe_sign
		return position_now + to_target.cross(up).normalized() * 4.0 * _strafe_sign
	if leader != null and is_instance_valid(leader) and leader.visible:
		# "Close enough" only counts on the same side of the ductwork; 5 m through sheet metal
		# is not with the leader.
		if (
			position_now.distance_to(leader.global_position) > 7.0
			or _separated_by_ducts(leader.global_position)
		):
			return _via_ducts(leader.global_position)
		return position_now
	return _wander_goal()


## True when the bot and a point are on different sides of the ductwork (one inside, one out).
func _separated_by_ducts(point: Vector3) -> bool:
	var network: DuctNetwork = _find_duct_network()
	if network == null:
		return false
	var probe: Vector3 = Vector3.UP * 0.6
	return network.is_inside(_body.global_position + probe) != network.is_inside(point + probe)


## The way to a destination: straight at it when neither end is inside the ductwork, otherwise
## along a route through the ducts' waypoint graph (recomputed when the destination moves).
func _via_ducts(destination: Vector3) -> Vector3:
	var network: DuctNetwork = _find_duct_network()
	if network == null:
		return destination
	var probe: Vector3 = Vector3.UP * 0.6
	if (
		not network.is_inside(_body.global_position + probe)
		and not network.is_inside(destination + probe)
	):
		_clear_route()
		return destination
	if _route.is_empty() or _route_destination.distance_to(destination) > 4.0:
		_start_route(network.route(_body.global_position, destination), destination)
		if _route.is_empty():
			return destination
	return _follow_route()


func _start_route(route: PackedVector3Array, destination: Vector3) -> void:
	_route = route
	_route_index = 0
	_route_destination = destination
	_route_check_timer = 0.0
	_route_check_position = _body.global_position


func _clear_route() -> void:
	_route = PackedVector3Array()
	_route_destination = Vector3.INF


## A route that makes no progress for a few seconds is abandoned (something is in the way).
func _watch_route_progress(delta: float) -> void:
	if _route.is_empty():
		return
	_route_check_timer += delta
	if _route_check_timer < 2.5:
		return
	_route_check_timer = 0.0
	if _body.global_position.distance_to(_route_check_position) < 1.0:
		_clear_route()
		_wander_point = Vector3.INF
		_duct_cooldown = 12.0
	_route_check_position = _body.global_position


func _wander_goal() -> Vector3:
	if not _route.is_empty():
		return _follow_route()
	var position_now: Vector3 = _body.global_position
	var reached: bool = (
		_wander_point != Vector3.INF and position_now.distance_to(_wander_point) < 2.0
	)
	if _wander_point == Vector3.INF or reached or _wander_timer <= 0.0:
		var network: DuctNetwork = _find_duct_network()
		# Now and then, wander into the ductwork instead (not through a flooded entry).
		if network != null and _duct_cooldown <= 0.0 and randf() < 0.35:
			var inside_spot: Vector3 = network.random_interior_point()
			if inside_spot != Vector3.INF:
				var route: PackedVector3Array = network.route(position_now, inside_spot)
				if not route.is_empty() and not map.is_underwater(route[0] + Vector3.UP * 0.5):
					_wander_point = inside_spot
					_wander_timer = randf_range(12.0, 20.0)
					_start_route(route, inside_spot)
					return _follow_route()
		_wander_point = map.random_surface_point(0.0)
		_wander_timer = randf_range(6.0, 11.0)
		# Leaving the ducts means walking out the way in, not through a wall.
		if network != null and network.is_inside(position_now + Vector3.UP * 0.6):
			_start_route(network.route(position_now, _wander_point), _wander_point)
	if not _route.is_empty():
		return _follow_route()
	return _wander_point


## The next route point, advancing when the bot gets close (measured flat, since waypoints sit
## at feet height on floors the bot may be above or below while climbing a ramp).
func _follow_route() -> Vector3:
	var position_now: Vector3 = _body.global_position
	var point: Vector3 = _route[_route_index]
	if Vector2(point.x - position_now.x, point.z - position_now.z).length() < 1.3:
		_route_index += 1
		if _route_index >= _route.size():
			# Off the graph: head straight for wherever the route was taking us.
			var destination: Vector3 = _route_destination
			_clear_route()
			return destination if destination != Vector3.INF else position_now
		point = _route[_route_index]
	return point


func _find_duct_network() -> DuctNetwork:
	if not _duct_network_checked:
		_duct_network_checked = true
		_duct_network = get_tree().get_first_node_in_group("duct_network") as DuctNetwork
	return _duct_network if _duct_network != null and is_instance_valid(_duct_network) else null


# --- Shooting ---------------------------------------------------------------------------------


## Decides whether to pull the trigger this frame and, if so, where the shot goes. A gun fires
## through the body's weapon (damage from its profile); a husk's bite lands straight away.
func _try_shoot(input: FighterInput, up: Vector3) -> void:
	if _target == null or _cooldown > 0.0 or _reaction_timer > 0.0 or weapon.is_empty():
		return
	var eye: Vector3 = _body.global_position + up * _EYE_HEIGHT
	var aim_point: Vector3 = _aim_point(_target)
	var weapon_range: float = weapon.get("range", 40.0)
	if eye.distance_to(aim_point) > weapon_range:
		return
	var sight: Dictionary = _cast(eye, aim_point)
	if not sight.is_empty() and sight.collider != _target:
		return
	_cooldown = float(weapon.get("cooldown", 0.3)) * randf_range(0.9, 1.25)
	if bool(weapon.get("melee", false)):
		var damage: float = float(weapon.get("damage", 6.0))
		if _pounce_left > 0.0:
			# Landing a leap or a charge: the one bite hits harder.
			damage *= float(ability.get("pounce_scale", 1.0))
			_pounce_left = 0.0
			_charge_left = 0.0
		_apply_bite(_target, damage)
		return
	var direction: Vector3 = _spread(
		(aim_point - eye).normalized(), float(weapon.get("spread_degrees", 3.0))
	)
	input.shoot_pressed = true
	input.shoot_held = true
	input.has_aim = true
	input.aim_origin = eye
	input.aim_direction = direction


func _spread(direction: Vector3, degrees: float) -> Vector3:
	if degrees <= 0.0:
		return direction
	var side: Vector3 = (
		direction.cross(Vector3.UP if absf(direction.y) < 0.95 else Vector3.RIGHT).normalized()
	)
	var spun: Vector3 = side.rotated(direction, randf() * TAU)
	return direction.rotated(spun, deg_to_rad(randf() * degrees)).normalized()


func _apply_bite(target: Node3D, damage: float) -> void:
	if not is_instance_valid(target):
		return
	var health: Damageable = target.get_node_or_null("Damageable") as Damageable
	if health == null or not health.apply_damage(damage, _body):
		return
	var venom: float = float(weapon.get("venom_per_second", 0.0))
	var effects: StatusEffects = StatusEffects.on(target) if venom > 0.0 else null
	if effects != null:
		effects.poison(venom, float(weapon.get("venom_seconds", 4.0)), _body)
	var knockback: float = float(weapon.get("knockback", 0.0))
	var victim: FighterBody = target as FighterBody
	if knockback > 0.0 and victim != null and health.is_alive():
		var up: Vector3 = map.up_at(victim.global_position)
		var push: Vector3 = (victim.global_position - _body.global_position).slide(up)
		if push.length_squared() < 0.01:
			push = -_body.global_basis.z
		victim.launch(push.normalized() * knockback + up * knockback * 0.5)


func _cast(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [_body.get_rid()]
	query.collide_with_areas = false
	return _body.get_world_3d().direct_space_state.intersect_ray(query)


func _aim_point(target: Node3D) -> Vector3:
	var lift: float = 0.6 if target is CharacterBody3D else 0.0
	return target.global_position + map.up_at(target.global_position) * lift


func _can_see(target: Node3D) -> bool:
	var eye: Vector3 = _body.global_position + map.up_at(_body.global_position) * _EYE_HEIGHT
	var sight: Dictionary = _cast(eye, _aim_point(target))
	return sight.is_empty() or sight.collider == target
