class_name MouseModel
extends Node3D
## A mouse's look, built from rounded shapes until it has a modelled one: a grey-brown body and
## rump, a pointed head with a pink nose, black eyes, round ears, whiskers, four legs and a
## long tail of tapering pieces. Facing -Z, feet at the origin, world metres (seven from nose
## to rump). pose() moves it each frame: legs swinging with its pace, tail swaying, the head
## dipping while it eats, curled low and breathing asleep, on its side dead. snap() lunges the
## head for a bite. Also its nest (build_nest): a heap of shredded grass and paper.

enum Pose { AWAKE, SLEEP, EAT, DEAD }

const FUR_COLOR := Color(0.55, 0.48, 0.41)
const BELLY_COLOR := Color(0.66, 0.6, 0.53)
const SKIN_COLOR := Color(0.86, 0.6, 0.58)
const EYE_COLOR := Color(0.03, 0.03, 0.03)
const WHISKER_COLOR := Color(0.85, 0.83, 0.8)
## The tail: pieces, each this long, tapering from the first radius to the last.
const TAIL_PIECES: int = 10
const TAIL_PIECE_LENGTH: float = 0.7
const TAIL_RADII := Vector2(0.32, 0.09)
## Legs: hip height, and the stride's swing (radians) and pace (swings a metre walked).
const HIP_HEIGHT: float = 1.1
const STRIDE_SWING: float = 0.7
const STRIDE_PER_METRE: float = 1.6
## A bite: how far the head lunges and how fast it comes back.
const SNAP_REACH: float = 0.9
const SNAP_RECOVER_PER_SECOND: float = 4.0
## The nest's heap: pieces, its radius and height (world metres).
const NEST_PIECES: int = 22
const NEST_RADIUS: float = 6.0
const NEST_HEIGHT: float = 2.6
const NEST_COLORS: Array[Color] = [
	Color(0.78, 0.7, 0.48), Color(0.9, 0.88, 0.82), Color(0.62, 0.55, 0.38), Color(0.7, 0.66, 0.6)
]

var _body: Node3D
var _head: Node3D
var _legs: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _time: float = 0.0
var _stride: float = 0.0
var _snap: float = 0.0
var _lean: float = 0.0
var _fur: StandardMaterial3D
var _belly: StandardMaterial3D
var _skin: StandardMaterial3D


func _init() -> void:
	_fur = _material(FUR_COLOR, 1.0)
	_belly = _material(BELLY_COLOR, 1.0)
	_skin = _material(SKIN_COLOR, 0.8)
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	_part(_body, "Trunk", Vector3(1.55, 1.35, 3.0), Vector3(0.0, 1.85, 0.2), _fur)
	_part(_body, "Rump", Vector3(1.7, 1.5, 1.8), Vector3(0.0, 1.8, 1.7), _fur)
	_part(_body, "Belly", Vector3(1.3, 0.9, 2.6), Vector3(0.0, 1.35, 0.1), _belly)
	_build_head()
	_build_legs()
	_build_tail()


func _build_head() -> void:
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, 2.15, -2.4)
	_body.add_child(_head)
	_part(_head, "Skull", Vector3(1.15, 1.05, 1.6), Vector3(0.0, 0.0, -0.8), _fur)
	_part(_head, "Snout", Vector3(0.65, 0.6, 0.95), Vector3(0.0, -0.3, -1.95), _fur)
	_part(_head, "Nose", Vector3(0.28, 0.24, 0.24), Vector3(0.0, -0.3, -2.85), _skin)
	var eye_material: StandardMaterial3D = _material(EYE_COLOR, 0.15)
	for side: float in [-1.0, 1.0]:
		_part(_head, "Eye", Vector3.ONE * 0.27, Vector3(0.62 * side, 0.3, -1.25), eye_material)
		var ear: MeshInstance3D = _part(
			_head, "Ear", Vector3(0.95, 0.95, 0.18), Vector3(0.85 * side, 1.0, -0.2), _fur
		)
		ear.rotation = Vector3(-0.2, 0.45 * side, 0.35 * side)
		_part(ear, "Inner", Vector3(0.8, 0.8, 0.5), Vector3(0.0, 0.0, -0.4), _skin)
		for index: int in 3:
			var whisker := MeshInstance3D.new()
			whisker.name = "Whisker"
			var strand := CylinderMesh.new()
			strand.top_radius = 0.02
			strand.bottom_radius = 0.035
			strand.height = 2.8
			strand.radial_segments = 4
			strand.rings = 1
			strand.material = _material(WHISKER_COLOR, 0.6)
			whisker.mesh = strand
			whisker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			whisker.position = Vector3(0.35 * side, -0.35, -2.45)
			whisker.rotation = Vector3(0.0, 0.0, side * (PI * 0.5 - 0.25 + index * 0.18))
			whisker.rotate_y(side * -0.35)
			whisker.translate_object_local(Vector3(0.0, -1.3 * side, 0.0))
			_head.add_child(whisker)


func _build_legs() -> void:
	var hips: Array[Vector3] = [
		Vector3(-0.95, HIP_HEIGHT, -1.5),
		Vector3(0.95, HIP_HEIGHT, -1.5),
		Vector3(-1.1, HIP_HEIGHT, 1.8),
		Vector3(1.1, HIP_HEIGHT, 1.8),
	]
	for hip: Vector3 in hips:
		var leg := Node3D.new()
		leg.name = "Leg"
		leg.position = hip
		_body.add_child(leg)
		var limb := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.38
		capsule.height = 1.5
		capsule.material = _fur
		limb.mesh = capsule
		limb.position = Vector3(0.0, -0.45, 0.0)
		leg.add_child(limb)
		_part(leg, "Foot", Vector3(0.42, 0.18, 0.7), Vector3(0.0, -HIP_HEIGHT + 0.12, -0.3), _skin)
		_legs.append(leg)


func _build_tail() -> void:
	var parent: Node3D = _body
	var at := Vector3(0.0, 1.55, 3.3)
	for index: int in TAIL_PIECES:
		var joint := Node3D.new()
		joint.name = "Tail"
		joint.position = at
		parent.add_child(joint)
		var share: float = float(index) / float(TAIL_PIECES - 1)
		var piece := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = lerpf(TAIL_RADII.x, TAIL_RADII.y, share)
		capsule.height = maxf(TAIL_PIECE_LENGTH + capsule.radius * 2.0, capsule.radius * 2.0)
		capsule.radial_segments = 8
		capsule.rings = 2
		capsule.material = _skin
		piece.mesh = capsule
		piece.rotation.x = PI * 0.5
		piece.position = Vector3(0.0, 0.0, TAIL_PIECE_LENGTH * 0.5)
		joint.add_child(piece)
		_tail.append(joint)
		parent = joint
		at = Vector3(0.0, 0.0, TAIL_PIECE_LENGTH)


## Moves it for a frame: walking at speed (metres a second) in a pose.
func pose(delta: float, speed: float, how: Pose) -> void:
	_time += delta
	_snap = maxf(_snap - SNAP_RECOVER_PER_SECOND * delta, 0.0)
	var low: float = 0.0
	var roll: float = 0.0
	var head_dip: float = 0.0
	match how:
		Pose.SLEEP:
			low = -0.55 + sin(_time * 1.6) * 0.06
			head_dip = 0.35
		Pose.EAT:
			head_dip = 0.4 + sin(_time * 9.0) * 0.08
		Pose.DEAD:
			roll = PI * 0.5
			low = -0.6
	_lean = lerpf(_lean, roll, minf(delta * 3.0, 1.0))
	_body.rotation.z = _lean
	_body.position.y = low
	_stride += speed * delta * STRIDE_PER_METRE
	var swing: float = STRIDE_SWING * clampf(speed / 4.0, 0.0, 1.0)
	for index: int in _legs.size():
		var phase: float = _stride + (PI if index in [1, 2] else 0.0)
		_legs[index].rotation.x = sin(phase) * swing if how != Pose.SLEEP else -0.9
	if speed > 0.1 and how == Pose.AWAKE:
		_body.position.y += absf(sin(_stride)) * 0.12
	_head.rotation.x = -head_dip
	_head.position.z = -2.4 - _snap * SNAP_REACH
	var sway_speed: float = 2.0 + speed * 0.4
	for index: int in _tail.size():
		var sway: float = sin(_time * sway_speed - index * 0.55) * 0.13
		if how == Pose.SLEEP:
			sway = 0.28
		elif how == Pose.DEAD:
			sway = 0.05
		_tail[index].rotation = Vector3(0.05 if index > 0 else -0.25, sway, 0.0)


## The head lunges for a bite.
func snap() -> void:
	_snap = 1.0


## A mouse's nest at a spot under parent: shredded grass and paper heaped round a hollow, with no
## collision (bugs walk through it, the mouse sleeps in it). The seed lays the pieces out.
static func build_nest(parent: Node, at: Vector3, seed_value: int) -> Node3D:
	var nest := Node3D.new()
	nest.name = "MouseNest"
	parent.add_child(nest)
	nest.global_position = at
	var roll := RandomNumberGenerator.new()
	roll.seed = seed_value
	var materials: Array[StandardMaterial3D] = []
	for color: Color in NEST_COLORS:
		materials.append(_material(color, 1.0))
	for index: int in NEST_PIECES:
		var turn: float = TAU * float(index) / NEST_PIECES + roll.randf_range(-0.2, 0.2)
		var out_by: float = NEST_RADIUS * roll.randf_range(0.55, 1.0)
		var piece := MeshInstance3D.new()
		piece.name = "Shred"
		var strip := CapsuleMesh.new()
		strip.radius = roll.randf_range(0.35, 0.7)
		strip.height = roll.randf_range(3.0, 6.0)
		strip.radial_segments = 6
		strip.rings = 2
		strip.material = materials[roll.randi() % materials.size()]
		piece.mesh = strip
		piece.position = Vector3(
			cos(turn) * out_by, roll.randf_range(0.2, NEST_HEIGHT * 0.7), sin(turn) * out_by
		)
		piece.rotation = Vector3(
			roll.randf_range(1.0, 2.0),
			-turn + roll.randf_range(-0.6, 0.6),
			roll.randf_range(-0.5, 0.5)
		)
		piece.scale = Vector3(1.0, 1.0, roll.randf_range(0.35, 0.6))
		nest.add_child(piece)
	return nest


func _part(
	parent: Node3D, part_name: String, size: Vector3, at: Vector3, material: Material
) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	sphere.material = material
	part.mesh = sphere
	part.scale = size
	part.position = at
	parent.add_child(part)
	return part


static func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
