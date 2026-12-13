class_name MoleModel
extends GiantModel
## A mole's look, built from rounded shapes until it has a modelled one: a long velvet-black
## body with no neck, a pink pointed snout, eyes too small to see, short pink tail, and two
## great pink spade hands turned outward at its shoulders. Facing -Z, its belly at the origin,
## world metres (twelve from snout to rump at 1:80). pose() moves it each frame: the hands
## sweeping earth aside while it digs (DIG) or paddling as it goes, the snout twitching, on its
## back dead. strike() thrusts the snout for a bite.

const FUR_COLOR := Color(0.12, 0.11, 0.12)
const SKIN_COLOR := Color(0.88, 0.62, 0.6)
## A bite: how far the head thrusts and how fast it comes back.
const SNAP_REACH: float = 1.4
const SNAP_RECOVER_PER_SECOND: float = 3.5

var _body: Node3D
var _head: Node3D
var _hands: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _time: float = 0.0
var _stroke: float = 0.0
var _snap: float = 0.0
var _roll: float = 0.0


func _init() -> void:
	var fur: StandardMaterial3D = _material(FUR_COLOR, 0.95)
	var skin: StandardMaterial3D = _material(SKIN_COLOR, 0.7)
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	_part(_body, "Trunk", Vector3(2.6, 2.3, 4.6), Vector3(0.0, 2.4, 0.6), fur)
	_part(_body, "Shoulders", Vector3(2.7, 2.2, 2.2), Vector3(0.0, 2.5, -2.4), fur)
	_head = _joint(_body, "Head", Vector3(0.0, 2.3, -4.0))
	_part(_head, "Face", Vector3(1.6, 1.4, 2.0), Vector3(0.0, 0.0, -0.8), fur)
	_part(_head, "Snout", Vector3(0.55, 0.5, 1.6), Vector3(0.0, -0.25, -2.5), skin)
	_part(_head, "Nose", Vector3(0.45, 0.4, 0.3), Vector3(0.0, -0.25, -4.0), skin)
	for side: float in [-1.0, 1.0]:
		var hand: Node3D = _joint(_body, "Arm", Vector3(2.1 * side, 1.6, -2.8))
		_part(hand, "Palm", Vector3(1.5, 0.35, 1.3), Vector3(0.9 * side, -0.2, -0.6), skin)
		for claw: int in 5:
			var nail: MeshInstance3D = _part(
				hand,
				"Claw",
				Vector3(0.16, 0.12, 0.55),
				Vector3((0.4 + claw * 0.32) * side, -0.25, -1.75),
				_material(Color(0.92, 0.88, 0.8), 0.4)
			)
			nail.rotation.y = 0.15 * side
		hand.rotation = Vector3(0.0, 0.0, -0.9 * side)
		_hands.append(hand)
		var foot: Node3D = _joint(_body, "Leg", Vector3(1.7 * side, 0.9, 3.2))
		_part(foot, "Foot", Vector3(0.55, 0.25, 1.1), Vector3(0.0, -0.6, -0.2), skin)
		_feet.append(foot)
	var tail: Node3D = _joint(_body, "Tail", Vector3(0.0, 2.6, 5.0))
	_part(tail, "Stub", Vector3(0.25, 0.25, 1.2), Vector3(0.0, 0.2, 0.9), skin)
	tail.rotation.x = 0.4


## Moves it for a frame: going at speed (metres a second) in a pose.
func pose(delta: float, speed: float, how: GiantModel.Pose) -> void:
	_time += delta
	_snap = maxf(_snap - SNAP_RECOVER_PER_SECOND * delta, 0.0)
	var roll: float = PI if how == GiantModel.Pose.DEAD else 0.0
	_roll = lerpf(_roll, roll, minf(delta * 3.0, 1.0))
	_body.rotation.z = _roll
	_body.position.y = 4.6 * (_roll / PI)
	var digging: bool = how == GiantModel.Pose.DIG
	var pace: float = 7.0 if digging else 2.0 + speed * 0.8
	if how != GiantModel.Pose.DEAD:
		_stroke += delta * pace
	for index: int in _hands.size():
		var side: float = -1.0 if index == 0 else 1.0
		var sweep: float = sin(_stroke + index * PI) * (0.75 if digging else 0.35)
		_hands[index].rotation = Vector3(0.0, sweep * side, -0.9 * side)
		_feet[index].rotation.x = sin(_stroke + index * PI) * 0.5 if speed > 0.2 else 0.0
	_head.rotation.y = sin(_time * 7.0) * 0.06
	_head.rotation.x = sin(_time * 11.0) * 0.04
	_head.position.z = -4.0 - _snap * SNAP_REACH


## The snout thrusts for a bite.
func strike(_at: Vector3 = Vector3.INF) -> void:
	_snap = 1.0
