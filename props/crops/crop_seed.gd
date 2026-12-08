class_name CropSeed
extends Area3D
## A seed lying on the ground in Burrow, about the size of a bug (Crops), or riding on a bug's
## back once picked up, the way the queen's egg is carried. A bug walking into a lying seed
## reports it (`touched`); the farm (BurrowFarm, on the host) decides who takes it.

signal touched(crop_seed: CropSeed, body: FighterBody)

const GROUP: StringName = &"crop_seed"
const PICKUP_RADIUS: float = 1.3
## Metres it lies over the ground, and how far down it looks for the ground when the ground
## under it changes.
const REST_HEIGHT: float = 0.45
const FALL_REACH: float = 200.0
const SETTLE_STEPS: int = 2
## Where it rides on a bearer: over its back and a little behind, as the queen's egg does.
const CARRY_HEIGHT: float = 0.55
const CARRY_BEHIND: float = 0.5
## How much higher it rides when the queen's egg is on the same back: on top of the egg.
const STACK_LIFT: float = 0.6

var kind: Crops.Kind = Crops.Kind.SUNFLOWER
## Up at this spot.
var up: Vector3 = Vector3.UP
## The bug carrying it (null while it lies on the ground).
var bearer: Fighter
## Whether it rides on top of something else on its bearer's back (the farm says).
var stacked: bool = false

var _mesh: MeshInstance3D
var _time: float = 0.0
var _settle_in: int = 0


static func spawn(parent: Node, at: Vector3, kind: Crops.Kind, up_here: Vector3) -> CropSeed:
	var seed_node := CropSeed.new()
	seed_node.kind = kind
	seed_node.up = up_here
	seed_node._time = randf() * TAU
	parent.add_child(seed_node)
	seed_node.global_position = at
	return seed_node


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = 0
	collision_mask = MapInfo.FIGHTER_LAYER
	monitorable = false
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = PICKUP_RADIUS
	shape.shape = sphere
	add_child(shape)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = CropMeshes.seed_mesh(kind)
	add_child(_mesh)
	body_entered.connect(_on_body_entered)
	for terrain: ChunkedTerrainWorld in MapInfo.terrain_worlds(get_tree()):
		terrain.chunk_rebuilt.connect(_on_ground_changed)
		terrain.ground_placed.connect(_on_ground_changed)


func is_carried() -> bool:
	return bearer != null


## Onto a bug's back.
func carried_by(fighter: Fighter) -> void:
	bearer = fighter
	set_deferred("monitoring", false)


## Off a bug's back onto the ground at a point.
func set_down(at: Vector3) -> void:
	bearer = null
	stacked = false
	global_position = at + up * REST_HEIGHT
	_mesh.transform = Transform3D()
	set_deferred("monitoring", true)
	_settle_in = SETTLE_STEPS


func _process(delta: float) -> void:
	_time += delta
	if bearer != null:
		if not bearer.is_valid():
			return
		var forward: Vector3 = bearer.body.get_view_flat_forward()
		global_position = (
			bearer.get_position()
			- forward * CARRY_BEHIND
			+ up * (CARRY_HEIGHT + (STACK_LIFT if stacked else 0.0) + 0.04 * sin(_time * 6.0))
		)
		_mesh.global_basis = Basis.looking_at(forward, up)
		return
	# Lying: a slow rock, so it catches the eye among the grass.
	_mesh.rotation = Vector3(0.0, _time * 0.4, 0.12 * sin(_time * 1.7))


func _physics_process(_delta: float) -> void:
	if _settle_in <= 0 or bearer != null:
		return
	_settle_in -= 1
	if _settle_in == 0:
		_settle()


func _on_ground_changed(box: AABB) -> void:
	if bearer == null and box.grow(1.0).has_point(global_position):
		_settle_in = SETTLE_STEPS


## Seats it on the ground under it now.
func _settle() -> void:
	if not is_inside_tree():
		return
	var from: Vector3 = global_position + up * 1.0
	var query := PhysicsRayQueryParameters3D.create(
		from, from - up * FALL_REACH, MapInfo.TERRAIN_LAYER
	)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = (hit["position"] as Vector3) + up * REST_HEIGHT


func _on_body_entered(body: Node3D) -> void:
	if bearer != null:
		return
	var fighter_body: FighterBody = body as FighterBody
	if fighter_body == null or not fighter_body.is_in_play():
		return
	touched.emit(self, fighter_body)


## Bodies already standing on it when it was put down never "enter": the farm asks again.
func bodies_on_it() -> Array[FighterBody]:
	var out: Array[FighterBody] = []
	if bearer != null or not monitoring:
		return out
	for body: Node3D in get_overlapping_bodies():
		var fighter_body: FighterBody = body as FighterBody
		if fighter_body != null and fighter_body.is_in_play():
			out.append(fighter_body)
	return out
