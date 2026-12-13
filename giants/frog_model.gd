class_name FrogModel
extends GiantModel
## A common frog's look, built from rounded shapes until it has a modelled one: a squat green
## body, mottled, with a pale belly, a wide flat head with a long mouth, big gold eyes bulging on
## top, small front legs and big folded hind legs. Facing -Z, feet at the origin, world metres
## (about five and a half from snout to rump, sitting). pose() moves it each frame: breathing
## (the throat pulsing), hind legs kicking out straight while it is in the air (FLY), crouched
## low before its tongue goes (CROUCH), sunk to its eyes in the water (HIDE), on its back dead.
## strike() shoots the tongue out to a point and back.

const SKIN_COLOR := Color(0.36, 0.5, 0.22)
const SPOT_COLOR := Color(0.2, 0.3, 0.13)
const BELLY_COLOR := Color(0.85, 0.82, 0.62)
const EYE_COLOR := Color(0.85, 0.66, 0.2)
const PUPIL_COLOR := Color(0.02, 0.02, 0.02)
const TONGUE_COLOR := Color(0.88, 0.45, 0.48)
## Where the tongue leaves the mouth (model space), how thick it is, and how long it takes to go
## out and to come back.
const MOUTH := Vector3(0.0, 2.15, -2.7)
const TONGUE_RADIUS: float = 0.32
const TONGUE_OUT_SECONDS: float = 0.1
const TONGUE_BACK_SECONDS: float = 0.22
## Sunk this far in the water, hiding.
const HIDE_DEPTH: float = 2.3

var _body: Node3D
var _throat: MeshInstance3D
var _hind: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _front: Array[Node3D] = []
var _tongue: MeshInstance3D
var _tongue_to: Vector3 = Vector3.ZERO
var _tongue_time: float = -1.0
var _time: float = 0.0
var _low: float = 0.0
var _roll: float = 0.0
var _crouch: float = 0.0
var _kick: float = 0.0


func _init() -> void:
	var skin: StandardMaterial3D = _material(SKIN_COLOR, 0.45)
	var spots: StandardMaterial3D = _material(SPOT_COLOR, 0.5)
	var belly: StandardMaterial3D = _material(BELLY_COLOR, 0.6)
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	_part(_body, "Back", Vector3(2.0, 1.25, 2.6), Vector3(0.0, 2.0, 0.3), skin)
	_part(_body, "Belly", Vector3(1.75, 0.9, 2.3), Vector3(0.0, 1.45, 0.1), belly)
	_part(_body, "Head", Vector3(1.75, 0.95, 1.5), Vector3(0.0, 2.25, -1.6), skin)
	_part(_body, "Jaw", Vector3(1.6, 0.55, 1.35), Vector3(0.0, 1.75, -1.75), belly)
	_throat = _part(_body, "Throat", Vector3(1.1, 0.5, 0.8), Vector3(0.0, 1.55, -1.9), belly)
	var lips: StandardMaterial3D = _material(SPOT_COLOR, 0.4)
	_part(_body, "Mouth", Vector3(1.62, 0.06, 1.2), Vector3(0.0, 2.0, -1.95), lips)
	var roll := RandomNumberGenerator.new()
	roll.seed = 11
	for index: int in 9:
		var spot_at := Vector3(
			roll.randf_range(-1.4, 1.4),
			2.0 + roll.randf_range(0.6, 1.1),
			roll.randf_range(-1.6, 2.2)
		)
		_part(_body, "Spot", Vector3(0.38, 0.12, 0.45) * roll.randf_range(0.7, 1.3), spot_at, spots)
	var eye: StandardMaterial3D = _material(EYE_COLOR, 0.15)
	var pupil: StandardMaterial3D = _material(PUPIL_COLOR, 0.1)
	for side: float in [-1.0, 1.0]:
		_part(_body, "Lid", Vector3(0.62, 0.55, 0.62), Vector3(0.95 * side, 2.95, -1.75), skin)
		_part(_body, "Eye", Vector3(0.5, 0.5, 0.5), Vector3(1.05 * side, 3.1, -1.85), eye)
		_part(_body, "Pupil", Vector3(0.12, 0.2, 0.3), Vector3(1.5 * side, 3.12, -1.95), pupil)
		_build_hind_leg(side, skin, belly)
		var front: Node3D = _joint(_body, "Arm", Vector3(1.15 * side, 1.6, -1.2))
		front.rotation.z = 0.25 * side
		_limb(front, "Forearm", 0.3, 1.6, skin)
		_part(front, "Hand", Vector3(0.45, 0.12, 0.55), Vector3(0.1 * side, -1.4, -0.25), skin)
		_front.append(front)
	_tongue = MeshInstance3D.new()
	_tongue.name = "Tongue"
	var strand := CylinderMesh.new()
	strand.top_radius = TONGUE_RADIUS
	strand.bottom_radius = TONGUE_RADIUS
	strand.height = 1.0
	strand.radial_segments = 8
	strand.rings = 1
	strand.material = _material(TONGUE_COLOR, 0.3)
	_tongue.mesh = strand
	_tongue.visible = false
	_tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tongue)


## A hind leg folded beside the body: a thigh forward, a shin back, a long webbed foot.
func _build_hind_leg(side: float, skin: Material, belly: Material) -> void:
	var hip: Node3D = _joint(_body, "Hip", Vector3(1.35 * side, 1.7, 1.6))
	_part(hip, "Thigh", Vector3(0.75, 0.7, 1.55), Vector3(0.25 * side, 0.0, -0.6), skin)
	var knee: Node3D = _joint(hip, "Knee", Vector3(0.4 * side, -0.35, -1.7))
	_part(knee, "Shin", Vector3(0.5, 0.5, 1.5), Vector3(0.1 * side, -0.4, 1.1), belly)
	_part(knee, "Foot", Vector3(0.65, 0.14, 1.5), Vector3(0.2 * side, -1.15, 1.2), skin)
	_hind.append(hip)
	_shins.append(knee)


## Moves it for a frame: going at speed (metres a second) in a pose.
func pose(delta: float, _speed: float, how: GiantModel.Pose) -> void:
	_time += delta
	var low: float = 0.0
	var roll: float = 0.0
	var crouch: float = 0.0
	var kick: float = 0.0
	match how:
		GiantModel.Pose.FLY:
			kick = 1.0
		GiantModel.Pose.CROUCH:
			crouch = 1.0
		GiantModel.Pose.HIDE:
			low = -HIDE_DEPTH
		GiantModel.Pose.SLEEP:
			low = -0.25
		GiantModel.Pose.DEAD:
			roll = PI
			low = 3.4
	var blend: float = minf(delta * 8.0, 1.0)
	_low = lerpf(_low, low, minf(delta * 3.0, 1.0))
	_roll = lerpf(_roll, roll, minf(delta * 3.0, 1.0))
	_crouch = lerpf(_crouch, crouch, blend)
	_kick = lerpf(_kick, kick, minf(delta * 14.0, 1.0))
	_body.position.y = _low - _crouch * 0.45 + _kick * 0.6
	_body.rotation.z = _roll
	_body.rotation.x = -_kick * 0.35 + _crouch * 0.12
	var breath: float = 1.0 + (sin(_time * 5.0) * 0.18 if how != GiantModel.Pose.DEAD else 0.0)
	_throat.scale = Vector3(1.1, 0.5 * breath, 0.8)
	for index: int in _hind.size():
		var side: float = -1.0 if index == 0 else 1.0
		_hind[index].rotation = Vector3(-_kick * 1.1, 0.0, 0.0)
		_shins[index].rotation = Vector3(_kick * 1.9, -side * _kick * 0.2, 0.0)
	for arm: Node3D in _front:
		arm.rotation.x = -_kick * 0.9 + _crouch * 0.3
	_move_tongue(delta)


## Shoots the tongue out to a point (in the world) and back.
func strike(at: Vector3 = Vector3.INF) -> void:
	if at == Vector3.INF or not is_inside_tree():
		_tongue_to = MOUTH + Vector3(0.0, -0.5, -9.0)
	else:
		_tongue_to = to_local(at)
	_tongue_time = 0.0


func _move_tongue(delta: float) -> void:
	if _tongue_time < 0.0:
		_tongue.visible = false
		return
	_tongue_time += delta
	var out: float = 0.0
	if _tongue_time < TONGUE_OUT_SECONDS:
		out = _tongue_time / TONGUE_OUT_SECONDS
	elif _tongue_time < TONGUE_OUT_SECONDS + TONGUE_BACK_SECONDS:
		out = 1.0 - (_tongue_time - TONGUE_OUT_SECONDS) / TONGUE_BACK_SECONDS
	else:
		_tongue_time = -1.0
		_tongue.visible = false
		return
	var from: Vector3 = MOUTH + _body.position
	var reach: Vector3 = (_tongue_to - from) * out
	if reach.length() < 0.05:
		_tongue.visible = false
		return
	_tongue.visible = true
	var along: Vector3 = reach.normalized()
	var side: Vector3 = along.cross(Vector3.UP if absf(along.y) < 0.95 else Vector3.RIGHT)
	side = side.normalized()
	var basis := Basis(side, along, side.cross(along)).orthonormalized()
	_tongue.transform = Transform3D(
		basis * Basis.from_scale(Vector3(1.0, reach.length(), 1.0)), from + reach * 0.5
	)
