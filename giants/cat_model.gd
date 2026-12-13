class_name CatModel
extends GiantModel
## A house cat's look, built from rounded shapes until it has a modelled one: a tabby body,
## a round head with pointed ears, green eyes and a pink nose, four legs with round paws and a
## long tail held up in a curve. Facing -Z, feet at the origin, world metres (about forty from
## nose to rump at 1:80). pose() moves it each frame: legs walking with its pace, the tail
## swaying (twitching when it stalks), crouched flat with its rump up wiggling before a pounce
## (CROUCH), stretched out in the air (FLY), sat (SLEEP), on its side dead. strike() brings its
## forepaws down.

const FUR_COLOR := Color(0.62, 0.46, 0.3)
const STRIPE_COLOR := Color(0.36, 0.25, 0.16)
const PALE_COLOR := Color(0.9, 0.84, 0.74)
const EYE_COLOR := Color(0.45, 0.75, 0.3)
const NOSE_COLOR := Color(0.85, 0.5, 0.52)
const SHOULDER_HEIGHT: float = 18.0
const TAIL_PIECES: int = 8
const TAIL_PIECE_LENGTH: float = 3.2
## A swipe: how long the paws take to come down and up.
const SWIPE_SECONDS: float = 0.4

var _body: Node3D
var _head: Node3D
var _legs: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _time: float = 0.0
var _stride: float = 0.0
var _crouch: float = 0.0
var _sit: float = 0.0
var _stretch: float = 0.0
var _roll: float = 0.0
var _swipe: float = -1.0


func _init() -> void:
	var fur: StandardMaterial3D = _material(FUR_COLOR, 0.95)
	var stripes: StandardMaterial3D = _material(STRIPE_COLOR, 0.95)
	var pale: StandardMaterial3D = _material(PALE_COLOR, 0.95)
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	_part(_body, "Chest", Vector3(7.0, 7.5, 9.0), Vector3(0.0, 21.0, -8.0), fur)
	_part(_body, "Belly", Vector3(6.5, 6.5, 12.0), Vector3(0.0, 20.0, 2.0), fur)
	_part(_body, "Haunch", Vector3(7.0, 7.5, 7.5), Vector3(0.0, 21.0, 11.0), fur)
	_part(_body, "Bib", Vector3(5.0, 5.0, 5.0), Vector3(0.0, 18.5, -13.0), pale)
	for index: int in 5:
		var stripe: MeshInstance3D = _part(
			_body, "Stripe", Vector3(6.8, 1.0, 1.4), Vector3(0.0, 25.5, -6.0 + index * 4.5), stripes
		)
		stripe.rotation.z = 0.0
	_head = _joint(_body, "Head", Vector3(0.0, 30.0, -16.0))
	_part(_head, "Skull", Vector3(6.0, 5.4, 5.4), Vector3.ZERO, fur)
	_part(_head, "Muzzle", Vector3(3.2, 2.4, 2.4), Vector3(0.0, -1.8, -4.4), pale)
	_part(
		_head, "Nose", Vector3(0.8, 0.6, 0.5), Vector3(0.0, -0.8, -6.6), _material(NOSE_COLOR, 0.6)
	)
	var eye: StandardMaterial3D = _material(EYE_COLOR, 0.1)
	var pupil: StandardMaterial3D = _material(Color(0.02, 0.02, 0.02), 0.1)
	for side: float in [-1.0, 1.0]:
		_part(_head, "Eye", Vector3(1.3, 1.1, 0.8), Vector3(2.4 * side, 0.6, -4.5), eye)
		_part(_head, "Pupil", Vector3(0.35, 0.95, 0.4), Vector3(2.5 * side, 0.6, -5.1), pupil)
		var ear: MeshInstance3D = _part(
			_head, "Ear", Vector3(1.8, 3.2, 0.8), Vector3(3.4 * side, 5.0, -0.5), fur
		)
		ear.rotation.z = -0.35 * side
	var hips: Array[Vector3] = [
		Vector3(-4.0, 16.0, -10.0),
		Vector3(4.0, 16.0, -10.0),
		Vector3(-4.2, 17.0, 11.0),
		Vector3(4.2, 17.0, 11.0),
	]
	for hip: Vector3 in hips:
		var leg: Node3D = _joint(_body, "Leg", hip)
		_limb(leg, "Limb", 2.2, hip.y + 1.0, fur)
		_part(leg, "Paw", Vector3(2.6, 1.4, 3.0), Vector3(0.0, -hip.y + 1.2, -0.8), pale)
		_legs.append(leg)
	var parent: Node3D = _body
	var at := Vector3(0.0, 24.0, 17.0)
	for index: int in TAIL_PIECES:
		var joint: Node3D = _joint(parent, "Tail", at)
		var piece: MeshInstance3D = _part(
			joint,
			"Piece",
			Vector3(1.4, 1.4, TAIL_PIECE_LENGTH * 0.62),
			Vector3(0.0, 0.0, TAIL_PIECE_LENGTH * 0.5),
			stripes if index % 2 == 1 else fur
		)
		piece.scale *= lerpf(1.0, 0.7, float(index) / TAIL_PIECES)
		_tail.append(joint)
		parent = joint
		at = Vector3(0.0, 0.0, TAIL_PIECE_LENGTH)


## Moves it for a frame: going at speed (metres a second) in a pose.
func pose(delta: float, speed: float, how: GiantModel.Pose) -> void:
	_time += delta
	var blend: float = minf(delta * 6.0, 1.0)
	_crouch = lerpf(_crouch, 1.0 if how == GiantModel.Pose.CROUCH else 0.0, blend)
	_sit = lerpf(_sit, 1.0 if how == GiantModel.Pose.SLEEP else 0.0, minf(delta * 2.0, 1.0))
	_stretch = lerpf(_stretch, 1.0 if how == GiantModel.Pose.FLY else 0.0, minf(delta * 10.0, 1.0))
	_roll = lerpf(_roll, PI * 0.5 if how == GiantModel.Pose.DEAD else 0.0, minf(delta * 3.0, 1.0))
	var wiggle: float = sin(_time * 14.0) * 0.06 * _crouch
	_body.position.y = -_crouch * 8.0 - _sit * 4.0 - _roll / (PI * 0.5) * 12.0
	_body.rotation = Vector3(-_sit * 0.45 + _crouch * 0.06 + _stretch * 0.1, wiggle, _roll)
	_stride += delta * speed * 0.12
	var swing: float = 0.5 * clampf(speed / 6.0, 0.0, 1.0)
	var paws_down: float = 0.0
	if _swipe >= 0.0:
		_swipe += delta
		paws_down = sin(clampf(_swipe / SWIPE_SECONDS, 0.0, 1.0) * PI)
		if _swipe >= SWIPE_SECONDS:
			_swipe = -1.0
	for index: int in _legs.size():
		var front: bool = index < 2
		var phase: float = _stride + (PI if index in [1, 2] else 0.0)
		var angle: float = sin(phase) * swing
		if _stretch > 0.01:
			angle = lerpf(angle, -0.9 if front else 0.9, _stretch)
		if front:
			angle += _crouch * -0.6 - paws_down * 1.1 + _sit * 0.45
		else:
			angle += _crouch * 0.9 + _sit * 1.3
		_legs[index].rotation.x = angle
	_head.rotation.x = _crouch * 0.25 + paws_down * 0.3
	var lash: float = 3.0 if how == GiantModel.Pose.CROUCH else 1.0
	for index: int in _tail.size():
		var sway: float = sin(_time * 1.6 * lash - index * 0.5) * 0.12
		_tail[index].rotation = Vector3(0.28 if index > 0 else -0.6, sway, 0.0)


## The forepaws come down.
func strike(_at: Vector3 = Vector3.INF) -> void:
	_swipe = 0.0
