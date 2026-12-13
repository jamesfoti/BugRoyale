class_name Rat
extends Mouse
## A brown rat, a mouse's bigger, bolder cousin (at 1:80 sixteen metres from nose to rump), living
## in the crawlspace under the house. It keeps a mouse's hours and habits (Mouse: asleep in its
## nest by day, out at night for the food lying about and then the colony's store, home when it
## has had its fill or is hurt enough), but it is twice the size, slower to tire of a fight, and
## bold: a bug that comes within reach of its mouth is bitten, asked or not.

const RAT_KIND: StringName = &"rat"
## How much bigger than a mouse it is.
const SIZE: float = 2.2
const RAT_HEALTH: float = 2200.0
const RAT_BITE: float = 45.0
const RAT_WALK: float = 11.0
const RAT_RUN: float = 19.0
## A bug this near its mouth is bitten unprovoked.
const BOLD_RADIUS: float = 10.0
const RAT_FUR := Color(0.33, 0.27, 0.22)
const RAT_BELLY := Color(0.52, 0.46, 0.4)


func _init() -> void:
	super()
	body_height = BODY_HEIGHT * SIZE
	body_length = BODY_LENGTH * SIZE
	feel_ahead = FEEL_AHEAD * SIZE
	hop_speed = HOP_SPEED * 1.2
	hop_clear = HOP_CLEAR * SIZE
	hop_near = HOP_NEAR * SIZE
	ground_radius = GROUND_RADIUS * SIZE
	floor_snap_length = 1.5 * SIZE
	var capsule: CapsuleShape3D = _shape.shape as CapsuleShape3D
	capsule.radius = BODY_RADIUS * SIZE
	capsule.height = BODY_LENGTH * SIZE
	_shape.position = Vector3(0.0, BODY_HEIGHT * SIZE, -0.4 * SIZE)
	_model.scale = Vector3.ONE * SIZE
	health.max_health = RAT_HEALTH
	mouth_at = MOUTH * SIZE
	bite_damage = RAT_BITE
	walk_speed = RAT_WALK
	run_speed = RAT_RUN
	bold_radius = BOLD_RADIUS


func _build_model() -> GiantModel:
	return MouseModel.new(RAT_FUR, RAT_BELLY)


## A rat at its nest under parent (in the tree).
static func spawn_rat(
	parent: Node, at_nest: Vector3, map_info: MapInfo, terrain_node: Node3D
) -> Rat:
	var rat := Rat.new()
	rat.name = "Rat"
	rat.map = map_info
	rat.terrain = terrain_node
	rat.nest = at_nest
	parent.add_child(rat)
	rat.global_position = at_nest
	return rat


## A copy of a host's rat (unparented).
static func make_rat_replica(_spawn: Dictionary) -> Rat:
	var rat := Rat.new()
	rat.replica = true
	return rat


func replica_kind() -> StringName:
	return RAT_KIND
