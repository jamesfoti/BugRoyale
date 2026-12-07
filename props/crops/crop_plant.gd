class_name CropPlant
extends Node3D
## A plant growing from a planted seed in Burrow (Crops). It grows from a sprout to its full
## size over its days, changes to its grown look (flower or fruit) near the end, and once grown
## does its job through the farm (BurrowFarm): drops, cover, thorns. Its stalk, vine, fruit or
## body is solid (on the structure layer, as a wall is), so a bug can climb it.

const GROUP: StringName = &"crop_plant"
## Its size as a share of grown when just planted, and the growth it shows its grown look from.
const SPROUT_SCALE: float = 0.06
const BLOOM_AT: float = 0.8
## The solid part's size changes in steps of this share, not every frame.
const SHAPE_STEP: float = 0.04

## Meshes shared by every plant of a kind: [kind, grown] -> ArrayMesh.
static var _meshes: Dictionary = {}

var kind: Crops.Kind = Crops.Kind.SUNFLOWER
## 0 just planted, 1 grown.
var growth: float = 0.0
## Mornings seen since it was grown.
var dawns_grown: int = 0
## Food a pumpkin still holds.
var store: int = 0
## Up at this spot.
var up: Vector3 = Vector3.UP

var _look: MeshInstance3D
var _shown_grown: bool = false
var _body: StaticBody3D
var _shape: CollisionShape3D
var _shape_scale: float = -1.0


static func spawn(parent: Node, at: Vector3, kind: Crops.Kind, up_here: Vector3) -> CropPlant:
	var plant := CropPlant.new()
	plant.kind = kind
	plant.up = up_here
	plant.store = int(Crops.info(kind)["store"])
	parent.add_child(plant)
	plant.global_position = at
	return plant


static func mesh_for(kind: Crops.Kind, grown: bool) -> ArrayMesh:
	var key: Array = [kind, grown]
	if not _meshes.has(key):
		_meshes[key] = CropMeshes.plant_mesh(kind, grown)
	return _meshes[key]


func _ready() -> void:
	add_to_group(GROUP)
	if up != Vector3.UP:
		global_basis = Basis(Quaternion(Vector3.UP, up))
	_look = MeshInstance3D.new()
	add_child(_look)
	if float(Crops.info(kind)["radius"]) > 0.0:
		_body = StaticBody3D.new()
		_body.collision_layer = MapInfo.STRUCTURE_LAYER
		_body.collision_mask = 0
		_shape = CollisionShape3D.new()
		_body.add_child(_shape)
		add_child(_body)
	_refresh()


func is_grown() -> bool:
	return growth >= 1.0


## Grows by some seconds of the day cycle. True when this made it grown.
func grow(seconds: float) -> bool:
	if is_grown():
		return false
	growth = minf(growth + seconds / Crops.grow_seconds(kind), 1.0)
	_refresh()
	return is_grown()


## Sets its growth outright (a restored plant).
func set_growth(value: float) -> void:
	growth = clampf(value, 0.0, 1.0)
	_refresh()


## Its size now as a share of grown.
func size_share() -> float:
	return lerpf(SPROUT_SCALE, 1.0, ease(growth, 0.7))


## Where its job reaches from: the foot, or a pumpkin's fruit.
func centre() -> Vector3:
	return global_position + up * float(Crops.info(kind)["height"]) * 0.3 * size_share()


func _refresh() -> void:
	if _look == null:
		return
	var grown_look: bool = growth >= BLOOM_AT
	if _look.mesh == null or grown_look != _shown_grown:
		_look.mesh = mesh_for(kind, grown_look)
		_shown_grown = grown_look
	var share: float = size_share()
	_look.scale = Vector3.ONE * share
	var stepped: bool = absf(share - _shape_scale) >= SHAPE_STEP
	if _body != null and (stepped or (is_grown() and _shape_scale < 1.0)):
		_shape_scale = share
		_fit_shape(share)


## The solid part at a size: a stalk, a vine or a body as an upright cylinder; a pumpkin's
## fruit as a ball once it has one.
func _fit_shape(share: float) -> void:
	if _body == null:
		return
	var info: Dictionary = Crops.info(kind)
	var radius: float = float(info["radius"]) * share
	var height: float = float(info["height"]) * share
	if kind == Crops.Kind.PUMPKIN:
		_shape.disabled = growth < BLOOM_AT
		var ball := SphereShape3D.new()
		ball.radius = maxf(radius, 0.2)
		_shape.shape = ball
		_shape.position = Vector3(0.0, 2.0 * share, 0.0)
		return
	var cylinder := CylinderShape3D.new()
	cylinder.radius = maxf(radius, 0.1)
	cylinder.height = maxf(height * 0.96, 0.2)
	_shape.shape = cylinder
	_shape.position = Vector3(0.0, cylinder.height * 0.5, 0.0)
	_shape.disabled = share < 0.15
